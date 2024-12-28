module("gmod", package.seeall)

local band = bit.band
local bor = bit.bor
local lshift = bit.lshift
local rshift = bit.rshift

COLLIDE_POLY = 0
COLLIDE_MOPP = 1

PHY = {}
PHY.PhysCollideHeader_t = Struct({
	CHAR.vphysicsid[4],
	INT16.version,
	INT16.modelType,
})
PHY.CompactSurfaceHeader_t = Struct({
	INT32.surfaceSize,
	VECTOR.dragAxisAreas,
	INT32.axisMapSize,
})
PHY.IVPCompactSurface_t = Struct({
	VECTOR.mass_center,
	VECTOR.rotation_intertia,
	FLOAT.upper_limit_radius,
	INT32.size_and_max_surface_deviation,
	INT32.offset_ledgetree_root,
	INT32.dummy[3]
})
PHY.IVPCompactPolyPoint_t = VECTOR4
PHY.IVPCompactEdge_t = Struct({
	UINT32.indices, --start_point_index:16, opposite_index:15, is_virtual:1
})
PHY.IVPCompactTriangle_t = Struct({
	UINT32.indices, --tri_index:12, pierce_index:12, material_index:7, is_virtual:1
	PHY.IVPCompactEdge_t.c_three_edges[3],
})
PHY.IVPCompactLedge_t = Struct({
	INT32.c_point_offset,
	INT32.ledgetree_node_offset,
	UINT32.data,  --has_chilren_flag:2, is_compact_flag:2, dummy:4, size_div_16:24
	INT16.n_triangles,
	INT16.unknown,
})
PHY.IVPCompactLedgeTreeNode_t = Struct({
	INT32.offset_right_node,
	INT32.offset_compact_ledge,
	VECTOR.center,
	FLOAT.radius,
	UINT8.box_sizes[3],
	UINT8.free_0,
})

--[[
	dragAreaEpsilon = 0.25f; // 0.5in x 0.5in square
	buildOuterConvexHull = false;
	buildDragAxisAreas = false;
	buildOptimizedTraceTables = false;
	pForcedOuterHull = NULL;
]]

--[[
	IVV_Sphere: the unit of the BVH tree:
	has radius, center, box_sizes, number, compact_ledge*, child_1*, child_2*

	IVP_SurfaceBuilder_Ledge_Soup: takes a set of ledges (convexes) and 
	builds an IVPCompactSurface_t

	(rec_spheres is only set when the build_root_convex_hull option is selected)
	- ledges_to_boxes_and_spheres: creates IVV_Spheres for each ledge
	- cluster_spheres_topdown_mediancut_recursively: builds BVH from IVV_Spheres
	- allocate_compact_surface: estimates data size and allocates it
	- create_compact_ledgetree: serializes sphere working-data
	- insert_radius_in_compact_surface:
	  computes rotational inertia, center of mass, radius, deviation, etc.


	IVP_SurfaceBuilder_Pointsoup: takes a list of points and builds a mesh
	calls IVP_SurfaceBuilder_Polygon_Convex with mesh triangles

	IVP_SurfaceBuilder_Polygon_Convex: takes a list of PLAIN triangles and
	builds an IVP_Compact_Ledge, calls IVP_Compact_Ledge_Generator to
	create the compact ledge

	IVP_Compact_Ledge_Generator: takes a list of IVP_Triangles and builds
	an IVP_Compact_Ledge
]]

--[[
Things to figure out:
1. how to lay out node / ledge tree (how does it get built)
  - BVH of spheres
  - Top-down recursive generation approach
  - Look at IVP_SurfaceBuilder_Ledge_Soup
2. edges have virtual, opposite members, what do these mean and how to generate
  - opposite seems to be an edge on another triangle that shares the same verts
    but is wound in reverse (edge a->b opposite is an edge that is b->a)
  - an edge is virtual if it is preceeded by an opposite edge which 
    contains the same pair of vertices
3. triangles have a pierce_index, what is this and how do we generate
  - the pierce index points to the opposite-most triangle on the convex shape
    simply take minimum dot product of all other triangles via their plane
4. do the points have to be in a particular order
  - probably not, but the triangles do need to be wound correctly
	edge start points wind clockwise
5. are triangles ever virtual, are edges ever not virtual?
  - triangles are always non-virtual
  - edges are sometimes vitual sometimes not (but we can solve those now)

*** Fake values below if possible, these are non-trivial to calculate ***

6. IVPCompactSurface_t max surface deviation? 250 (identity)
7. IVPCompactSurface_t upper limit radius? try 0
8. IVPCompactSurface_t rotation_intertia? let's go with {EPSILON}
9. IVPCompactSurface_t mass_center? probably safe to emit {0,0,0}
10. CompactSurfaceHeader_t dragAxisAreas? {1,1,1}
11. CompactSurfaceHeader_t axisMapSize? 0
]]

--[[
Memory Layout:
- Surface
 - Ledges
  - Triangles
   - Edges
 - Points
 - Nodes
]]

function LoadCompactLedge( f, ptr, load_points )

	local ledge = PHY.IVPCompactLedge_t.read(f)
	ledge.has_children_flag = band( ledge.data, 0x00000003 ) ~= 0
	ledge.is_compact_flag = rshift( band( ledge.data, 0x0000000C ), 2 ) ~= 0
	ledge.size = rshift( band( ledge.data, 0xFFFFFF00 ), 8 ) * 16
	ledge.num_points = (ledge.size / 16) - ledge.n_triangles - 1
	ledge.triangles = {}
	ledge.edge_lookup = {}

	--PrintTable(ledge)

	--print("Size: " .. ledge.size)
	--print("Offset to points: " .. ledge.c_point_offset .. " | " .. ledge.num_points)

	--print(ledge.n_triangles .. " TRIANGLES")

	assert(ledge.is_compact_flag, 
	"Ledges are expected to be compact")

	assert(not ledge.has_children_flag, 
	"Ledges are expected to not have children")

	f:Seek(ptr + ivp.COMPACT_LEDGE_SIZE)
	--print("TRIS: " .. ledge.n_triangles, ledge.n_triangles * 3)
	local tri_base = f:Tell()
	for i=1, ledge.n_triangles do

		local edge_base = f:Tell() - tri_base
		local tri = PHY.IVPCompactTriangle_t.read(f)
		tri.tri_index = band( tri.indices, 0x00000FFF )
		tri.pierce_index = rshift( band( tri.indices, 0x00FFF000 ), 12 )
		tri.material_index = rshift( band( tri.indices, 0x7F000000 ), 24 )
		tri.is_virtual = band( tri.indices, 0x80000000 ) ~= 0
		tri.indices = nil
		--print("VIRTUAL: " .. tostring(tri.is_virtual))

		assert(not tri.is_virtual,
		"Triangles are expected to not be virtual")

		for j=1, 3 do
			local edge = tri.c_three_edges[j]
			edge.addr = edge_base
			edge.start = band( edge.indices, 0x0000FFFF )
			edge.opposite = rshift( band( edge.indices, 0x7FFF0000 ), 16 )

			if band( edge.opposite, 0x4000 ) ~= 0 then
				edge.opposite = -(32768 - edge.opposite)
			end
			--print("EDGE: " .. edge.start .. " -> " .. edge.opposite)

			edge.opposite = edge.addr + edge.opposite * ivp.COMPACT_EDGE_SIZE

			--print("\t", i, j, edge.opposite, edge.addr)

			edge.is_virtual = band( edge.indices, 0x80000000 ) ~= 0
			edge.indices = nil
			edge_base = edge_base + ivp.COMPACT_EDGE_SIZE
			ledge.edge_lookup[edge.addr] = edge
			
		end

		tri.edges, tri.c_three_edges = tri.c_three_edges, nil
		ledge.triangles[#ledge.triangles+1] = tri

	end

	if load_points then
		ledge.points = {}
		f:Seek(ptr + ledge.c_point_offset)
		for i=1, ledge.num_points do
			local point = PHY.IVPCompactPolyPoint_t.read(f)
			local v = Vector(point.x, point.y, point.z)
			ledge.points[#ledge.points+1] = vphys.Pos2HL(v)
			print(v)
		end
	end

	return ledge

end

local function LoadPhysCollideCompactSurface( f, header, index )

	local out_surface = {}

	local base = f:Tell()
	local ptr = base
	local size = header.surfaceSize
	local surf = PHY.IVPCompactSurface_t.read(f)
	local num_ledges = 0
	local num_tris = 0
	local num_nodes = 0

	surf.max_factor_surface_deviation = bit.band( surf.size_and_max_surface_deviation, 0xFF )
	surf.byte_size = bit.rshift( bit.band( surf.size_and_max_surface_deviation, 0xFFFFFF00 ), 8 )
	surf.size_and_max_surface_deviation = nil

	--print("MASS CENTER: " .. tostring(surf.mass_center))
	--print("ROTATION INTERTIA: " .. tostring(surf.rotation_intertia))
	--print("SIZE: " .. surf.byte_size)
	--print("SURFACE SIZE: " .. size)
	--print("MAX SURFACE DEV: " .. surf.max_factor_surface_deviation)
	--print("UPPER RADIUS: " .. surf.upper_limit_radius)
	--print("ROOT OFFSET: " .. surf.offset_ledgetree_root)

	local radius_deviation = surf.max_factor_surface_deviation * (1/250) * surf.upper_limit_radius
	--print("RADIUS DEVIATION: " .. radius_deviation)

	local function WalkTo( ptr, is_node )

		--print("WALK " .. (is_node and "NODE" or "LEDGE") .. " " .. (ptr-base))
		f:Seek( ptr )
		if is_node then

			local out_node = {}

			num_nodes = num_nodes + 1

			local node = PHY.IVPCompactLedgeTreeNode_t.read(f)
			--PrintTable(node)
			if node.offset_compact_ledge ~= 0 then
				out_node.leaf = WalkTo( ptr + node.offset_compact_ledge, false )
			end
			if node.offset_right_node ~= 0 then
				out_node.left = WalkTo( ptr + ivp.COMPACT_LEDGE_NODE_SIZE, true )
				out_node.right = WalkTo( ptr + node.offset_right_node, true )
			end
			return out_node

		else

			local ledge = LoadCompactLedge(f, ptr)
			num_ledges = num_ledges + 1
			num_tris = num_tris + ledge.n_triangles
			return ledge

		end

	end

	local root = WalkTo( ptr + surf.offset_ledgetree_root, true )
	out_surface.root = root
	out_surface.points = {}

	local point_addr = base + ivp.COMPACT_SURFACE_SIZE +
	num_ledges * ivp.COMPACT_LEDGE_SIZE +
	num_tris * ivp.COMPACT_TRIANGLE_SIZE

	local point_bytes = (surf.byte_size - (point_addr - base)) - 
	num_nodes * ivp.COMPACT_LEDGE_NODE_SIZE

	local num_points = point_bytes / ivp.COMPACT_POINT_SIZE

	f:Seek(point_addr)

	for i=1, num_points do
		local point = PHY.IVPCompactPolyPoint_t.read(f)
		local v = Vector(point.x, point.y, point.z)
		out_surface.points[#out_surface.points+1] = vphys.Pos2HL(v)
	end

	return out_surface

end

local function LoadPhysCollide( f, size, index )

	local ptr = f:Tell()
	local header = PHY.PhysCollideHeader_t.read(f)
	if header.vphysicsid == "VPHY" then
		assert( header.version == 0x100, "Invalid version in PhysCollide" )
		if header.modelType == COLLIDE_POLY then
			header = PHY.CompactSurfaceHeader_t.read(f)
			return LoadPhysCollideCompactSurface( f, header, index )
		elseif header.modelType == COLLIDE_MOPP then
			assert(false, "MOPP not supported")
		else
			assert(false, "Invalid modelType: " .. header.modelType)
		end

	else
		assert(false, "Unsupported data in PhysCollide")
	end


	assert(false, "Something went wrong")

end

function LoadVCollide( solidCount, f, offset, size )

	print("LOAD " .. solidCount .. " SOLIDS")

	local solids = {}
	local ptr = offset
	for i=1, solidCount do

		f:Seek(ptr)

		local size = INT32.read(f)
		ptr = ptr + INT32.sizeof

		solids[#solids+1] = LoadPhysCollide( f, size, i )
		print("SOLID: " .. i .. " " .. size .. " bytes")

		ptr = ptr + size

	end

	--PrintTable(solids)

	return solids

end

if SERVER then return end

vcollide_mat = CreateMaterial( "vcollide_test", "UnLitGeneric", {
	["$basetexture"] = "color/white",
	["$model"] = 1,
	["$translucent"] = 1,
	["$ignorez"] = 0,
	["$vertexcolor"] = 1,
	["$vertexalpha"] = 1,
})

function DrawCompactLedge( ledge, points )

	points = ledge.points or points
	local c = ColorRand()
	 
	local ok = true
	mesh.Begin( MATERIAL_TRIANGLES, #ledge.triangles )

	local b,e = pcall( function()

		for _, tri in ipairs(ledge.triangles) do

			--c = HSVToColor( tri.material_index*30, 1, 1 )

			for i=#tri.edges, 1, -1 do
				
				local p = points[tri.edges[i].start+1]
				if p then

					mesh.Position(p) 
					mesh.Color(c.r,c.g,c.b,c.a) 
					mesh.TexCoord( 0, 0, 1 ) 
					mesh.AdvanceVertex()

				else

					ok = false

				end

			end
		
		end

	end)

	mesh.End()
	if not b then print(e) end

	--[[if ok then num_ledges = num_ledges + 1 end

	local n = 1 + math.floor(CurTime()) % (#ledge.triangles-1)
	for k, tri in ipairs(ledge.triangles) do

		if k == n then DrawTri(ledge, tri) end
		--break

	end

	for k, p in ipairs( points ) do
		
		debugoverlay.Text(p, tostring(k), 0.1)

	end]]

end

function DrawVCollide( vcollide )

	local num_ledges = 0
	local points = nil

	local function DrawTri( ledge, tri, d )
		d = d or 0
		if d > 1 then return end
		for i=1, 3 do

			local edge = tri.edges[i]
			
			local opposite = ledge.edge_lookup[ edge.opposite ]

			local p0 = points[edge.start+1]
			local p1 = points[opposite.start+1]

			if d == 1 then

				render.DrawLine(p0, p1, Color(100,80,255))

			else

				if edge.is_virtual then

					render.DrawLine(p0, p1, Color(255,0,0))

				else

					render.DrawLine(p0, p1, Color(i*70,255,0))
					debugoverlay.Text((p0+p1)/2, edge.addr .. "<->" .. opposite.addr, 0.1)

				end

			end

			local pierce = ledge.triangles[ tri.pierce_index+1 ]
			DrawTri( ledge, pierce, d+1 )

		end

	end

	local function DrawNode( node )

		if node.leaf then DrawCompactLedge( node.leaf, points ) end
		if node.left then DrawNode( node.left ) end
		if node.right then DrawNode( node.right ) end

	end

	render.SetMaterial(vcollide_mat)
	render.OverrideDepthEnable(true, true)

	for k,solid in ipairs(vcollide) do
		--if k == 1 then continue end
		points = solid.points
		DrawNode( solid.root )
	end

	render.OverrideDepthEnable(false, false)

end