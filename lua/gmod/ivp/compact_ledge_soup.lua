module("ivp", package.seeall)

local lshift = bit.lshift
local rshift = bit.rshift
local bor = bit.bor
local bnot = bit.bnot
local band = bit.band
local cvar_strict_vphys_compile = CreateConVar(
    "ivp_compile_strict", "0", bit.bor(FCVAR_REPLICATED, FCVAR_ARCHIVE))

COMPACT_SURFACE_SIZE = 48
COMPACT_EDGE_SIZE = 4
COMPACT_LEDGE_SIZE = 16
COMPACT_TRIANGLE_SIZE = 16
COMPACT_LEDGE_NODE_SIZE = 28
COMPACT_POINT_SIZE = 16

IVP_COMPACT_BOUNDINGBOX_STEP_SIZE = 1.0 / 250.0
P_FLOAT_RES = 1e-6

function WriteCompactSurface( stream, surf )

    local base = stream:Tell()

    stream:WriteFloat( surf.mass_center.x )
    stream:WriteFloat( surf.mass_center.y )
    stream:WriteFloat( surf.mass_center.z )
    stream:WriteFloat( surf.rotation_inertia.x )
    stream:WriteFloat( surf.rotation_inertia.y )
    stream:WriteFloat( surf.rotation_inertia.z )
    stream:WriteFloat( surf.upper_limit_radius )
    stream:WriteULong( bor( 
        lshift(surf.size, 8), 
        band(surf.max_factor_surface_deviation, 0xFF) 
    ) )
    stream:WriteULong( surf.offset_ledgetree_root )
    stream:Write("\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00")

    for _, ledge in ipairs(surf.ledges) do

        --print( ("W: ledge: %x"):format( (stream:Tell() - base) ) )

        --print("W: ledge " .. (stream:Tell() - base) .. " : " .. ledge.tmp_addr .. " (" .. ledge.tmp_addr+ledge.ofs_points .. ")")
        WriteCompactLedge( stream, ledge )
    end

    for _, point in ipairs(surf.points) do

        --print( ("W: point: %x"):format( (stream:Tell() - base) ) )

        local v = point.v
        --print("W: point " .. v.x .. " : " .. v.y .. " : " .. v.z .. " " .. (stream:Tell() - base))
        stream:WriteFloat(v.x)
        stream:WriteFloat(v.y)
        stream:WriteFloat(v.z)
        stream:WriteFloat(0)
    end

    for _, node in ipairs(surf.nodes) do
        local addr = (stream:Tell() - base)
        --print( ("W: node: %x"):format( addr ) )
        --print("W: node " .. addr .. " " .. tostring(node.center) .. " : " .. node.tmp_addr .. " (" .. (node.tmp_addr-addr) .. ")")
        stream:WriteLong( node.offset_right_node )
        stream:WriteLong( node.offset_compact_ledge )
        stream:WriteFloat( node.center.x )
        stream:WriteFloat( node.center.y )
        stream:WriteFloat( node.center.z )
        stream:WriteFloat( node.radius )
        stream:WriteByte( node.box_sizes.x )
        stream:WriteByte( node.box_sizes.y )
        stream:WriteByte( node.box_sizes.z )
        stream:WriteByte( 0 )
    end

    assert( ((stream:Tell() - base) - surf.size) == 0, "Size mismatch!" )

end

local function LedgesToSpheres(ledges)

    local num_ledges = #ledges
    local spheres = {}
    for i=1, num_ledges+1 do spheres[i] = {next = i+1} end
    spheres[num_ledges+1].next = 1

    for k, compact_ledge in ipairs(ledges) do

        assert(compact_ledge.n_triangles > 0)

        local sphere = {}
        local min, max = compact_ledge.tmp_mins, compact_ledge.tmp_maxs
        sphere.center = (min + max) / 2
        local rad = max - sphere.center
        sphere.radius = rad:Length()

        --print("SPHERE CENTER: " .. tostring(sphere.center))

        local work = sphere.radius * IVP_COMPACT_BOUNDINGBOX_STEP_SIZE
        sphere.box_sizes = Vector(
           math.floor( (max.x - sphere.center.x) / work ) + 1,
           math.floor( (max.y - sphere.center.y) / work ) + 1,
           math.floor( (max.z - sphere.center.z) / work ) + 1)

        sphere.compact_ledge = compact_ledge
        sphere.child_1 = nil
        sphere.child_2 = nil

        spheres[k+1].sphere = sphere

    end

    return spheres

end

local function AABBForSpheres(spheres)

    local ext_min = Vector(math.huge, math.huge, math.huge)
    local ext_max = Vector(-math.huge, -math.huge, -math.huge)

    if #spheres == 0 then
        ext_min:SetUnpacked(0,0,0)
        ext_max:SetUnpacked(0,0,0)
        return ext_min, ext_max
    end

    for _, sphere in ipairs(spheres) do
        local step = sphere.radius * IVP_COMPACT_BOUNDINGBOX_STEP_SIZE
        local min = sphere.center - sphere.box_sizes * step
        local max = sphere.center + sphere.box_sizes * step
        util.v_min(ext_min, min)
        util.v_max(ext_max, max)
    end

    return ext_min, ext_max

end

local function ClusterSpheresRecursively(terminals, count, depth)

    depth = depth or 0

    --print("RECURSE AT: " .. depth)

    if depth > 20 then error("MAXXED OUT DEPTH!!!!") end

    assert(#terminals > 0)

    if #terminals == 1 then return terminals[1] end

    local ext_min, ext_max = AABBForSpheres(terminals)
    --print("bounds", ext_min, ext_max)
    local new_center = (ext_min + ext_max) / 2
    local new_radius = (ext_max - new_center):Length()
    local step = new_radius * IVP_COMPACT_BOUNDINGBOX_STEP_SIZE
    local new_sphere = {
        radius = new_radius,
        center = new_center,
        compact_ledge = nil,
    }

    --PrintTable(new_sphere, 2)

    new_sphere.box_sizes = Vector(
        math.floor( (ext_max.x - new_center.x) / step ) + 1,
        math.floor( (ext_max.y - new_center.y) / step ) + 1,
        math.floor( (ext_max.z - new_center.z) / step ) + 1)

    if #terminals == 2 then
        new_sphere.child_1 = ClusterSpheresRecursively( { terminals[1] }, count, depth+1 )
        new_sphere.child_2 = ClusterSpheresRecursively( { terminals[2] }, count, depth+1 )
        assert(new_sphere.child_1 ~= nil)
        assert(new_sphere.child_2 ~= nil)
        count[1] = count[1] + 1
        return new_sphere
    end

    local left_terminals = {{}, {}, {}}
    local right_terminals = {{}, {}, {}}
    local bounding_difference = {}

    -- Split on each axis
    local exts = ext_max - ext_min
    local axes_order = util.v_orderaxes( exts )
    for _, axis in ipairs(axes_order) do
        local left, right = left_terminals[axis], right_terminals[axis]
        local median = 0
        for _, sphere in ipairs(terminals) do
            median = median + sphere.center[axis]
        end
        median = median / #terminals
       
        local toggle = true

        for k, terminal_sphere in ipairs(terminals) do

            if terminal_sphere.center[axis] < median - P_FLOAT_RES then
                left[#left+1] = terminal_sphere
            elseif terminal_sphere.center[axis] > median + P_FLOAT_RES then
                right[#right+1] = terminal_sphere
            else
                local reference = nil
                if k == #terminals then
                    reference = terminals[k-1]
                else
                    reference = terminals[k+1]
                end

                if reference.center[axis] < median - P_FLOAT_RES then
                    right[#right+1] = terminal_sphere
                    continue
                end

                if reference.center[axis] > median + P_FLOAT_RES then
                    left[#left+1] = terminal_sphere
                    continue
                end

                -- reference on median
                if #left == 0 then left[1] = terminal_sphere continue end
                if #right == 0 then right[1] = terminal_sphere continue end

                if toggle then
                    left[#left+1] = terminal_sphere
                else
                    right[#right+1] = terminal_sphere
                end

                toggle = not toggle

            end

        end

        local left_min, left_max = AABBForSpheres(left)
        local right_min, right_max = AABBForSpheres(right)
        local left_ext = util.v_abs(left_max - left_min)
        local right_ext = util.v_abs(right_max - right_min)
        local left_vol = left_ext.x * left_ext.y * left_ext.z
        local right_vol = right_ext.x * right_ext.y * right_ext.z
        bounding_difference[axis] = left_vol + right_vol

    end

    -- Find the best split
    local chosen = 0
    local max_diff = math.huge
    for i=1, 3 do
        if bounding_difference[i] < max_diff then
            if #left_terminals ~= 0 and #right_terminals ~= 0 then
                chosen = i
            end
            max_diff = bounding_difference[i]
        end
    end

    new_sphere.child_1 = ClusterSpheresRecursively( left_terminals[chosen], count, depth+1 )
    new_sphere.child_2 = ClusterSpheresRecursively( right_terminals[chosen], count, depth+1 )

    assert(new_sphere.child_1 ~= nil)
    assert(new_sphere.child_2 ~= nil)

    count[1] = count[1] + 1

    return new_sphere

end

local function ClusterSpheresTopDown(spheres_cluster)

    local terminals = {}
    local next_sphere = spheres_cluster[1].next
    while next_sphere ~= 1 do
        terminals[#terminals+1] = spheres_cluster[next_sphere].sphere
        next_sphere = spheres_cluster[next_sphere].next
    end

    local count = {0}
    local sphere = ClusterSpheresRecursively(terminals, count)

    spheres_cluster[spheres_cluster[1].next].sphere = sphere
    return count[1]

end

local function LayoutCompactSurface(ledges, spheres_cluster, num_nodes)

    local surf = {
        mass_center = Vector(),
        rotation_inertia = Vector(0.1, 0.1, 0.1),
        upper_limit_radius = 0,
        max_factor_surface_deviation = 0,
        size = 0,
        offset_ledgetree_root = 0,
        ledges = ledges,
        nodes = {},
        points = {},
    }

    local cs_header_size = COMPACT_SURFACE_SIZE
    local cs_estimated_ledgelist = 0
    local cs_ledge_tree_size = num_nodes * COMPACT_LEDGE_NODE_SIZE
    local num_triangles = 0
    local num_ledges = 0
    local num_points = 0
    local ptr = 0
    local lookup = {}
    
    lookup[surf] = 0
    ptr = ptr + cs_header_size

    local s = SysTime()

    local old_num_points = 0
    local point_hash = PointHash()
    for _, source in ipairs(ledges) do

        local source_points = TakePointsFromLedge(source)
        for k, point in ipairs(source_points) do

            local p, idx = point_hash:FindPoint(point)
            if p == nil then
                point.compact_index = point_hash:Len()
                point_hash:AddPoint(point)
                num_points = num_points + 1
            else
                point.compact_index = idx-1
            end
            old_num_points = old_num_points + 1

        end

        for _, v in ipairs(source.tmp_triangles) do

            for i=1, 3 do
                local edge = v.edges[i]
                local ipoint = edge.idx_start
                local p_in = source_points[ipoint+1]
                local remap = p_in.compact_index
                assert(remap >= 0 and remap < 0x1p16)
                edge.idx_start = remap
                --print( ipoint, remap )
            end

        end

        num_triangles = num_triangles + source.n_triangles
        num_ledges = num_ledges + 1

    end

    --print("  Build point-list took: " .. (SysTime() - s) * 1000 .. "ms " .. old_num_points .. " -> " .. num_points )

    local cs_point_addr = cs_header_size +
        num_triangles * COMPACT_TRIANGLE_SIZE +
        num_ledges * COMPACT_LEDGE_SIZE

    local cs_ledgelist_size = 
        num_triangles * COMPACT_TRIANGLE_SIZE +
        num_ledges * COMPACT_LEDGE_SIZE +
        num_points * COMPACT_POINT_SIZE

    for _, source in ipairs(ledges) do

        local ledge_size = GetCompactLedgeSize(source)
        local offset = cs_point_addr - ptr
        assert(band(offset, 0xF) == 0)
        --print("LEDGE SIZE: " .. ledge_size)
        source.ofs_points = offset
        source.tmp_addr = ptr
        lookup[source] = ptr
        ptr = ptr + COMPACT_LEDGE_SIZE
        for _, v in ipairs(source.tmp_triangles) do

            lookup[v] = ptr
            ptr = ptr + 4
            for i=1, 3 do
                lookup[v.edges[i]] = ptr
                ptr = ptr + COMPACT_EDGE_SIZE
            end

        end
        --ptr = ptr + ledge_size
        cs_estimated_ledgelist = cs_estimated_ledgelist + ledge_size

    end

    assert(#point_hash.points == num_points)


    ptr = cs_header_size + cs_ledgelist_size
    --print("NODES START AT: " .. ptr)

    local cs_real_size = cs_header_size + cs_ledgelist_size + cs_ledge_tree_size

    surf.size = cs_real_size
    surf.offset_ledgetree_root = cs_header_size + cs_ledgelist_size
    surf.points = point_hash.points

    for k, point in ipairs(surf.points) do
        lookup[point] = cs_point_addr + (k-1) * COMPACT_POINT_SIZE
    end

    for i=1, num_nodes do

        local node = {
            offset_right_node = 0,
            offset_compact_ledge = 0,
            center = Vector(),
            radius = 0,
            box_sizes = Vector(),
            tmp_addr = ptr,
        }
        lookup[node] = ptr
        ptr = ptr + COMPACT_LEDGE_NODE_SIZE
        surf.nodes[i] = node

    end

    local i_node = 1
    local nodes = surf.nodes
    local function build_tree(node)

        local current_node = nodes[i_node]
        i_node = i_node + 1

        current_node.center:Set( node.center )
        current_node.radius = node.radius
        current_node.box_sizes = node.box_sizes

        if node.child_1 ~= nil then
            
            assert(node.child_2 ~= nil)
            if node.compact_ledge ~= nil then
                assert(false, "COMPACT LEDGE HAS CHILDREN?")
                current_node.tmp_compact_ledge = node.compact_ledge
                current_node.offset_compact_ledge = lookup[node.compact_ledge] - lookup[current_node]
                node.compact_ledge.ofs_treenode = lookup[current_node] - lookup[node.compact_ledge]
                node.compact_ledge.has_children_flag = true
            else
                current_node.offset_compact_ledge = 0
            end

            build_tree(node.child_1)
            local right = build_tree(node.child_2)

            current_node.offset_right_node = lookup[right] - lookup[current_node]

        else

            node.compact_ledge.has_children_flag = false

            current_node.tmp_compact_ledge = node.compact_ledge
            current_node.offset_compact_ledge = lookup[node.compact_ledge] - lookup[current_node]
            current_node.offset_right_node = 0

        end

        return current_node

    end

    local s = SysTime()
    local root = spheres_cluster[ spheres_cluster[1].next ].sphere
    build_tree(root)

    local center = root.center
    local radius = root.radius
    surf.mass_center = center
    surf.upper_limit_radius = radius
    --print("  Build node-tree took: " .. (SysTime() - s) * 1000 .. "ms")

    --print("EMIT NODES: " .. (i_node-1))

    -- VALIDATE
    local pointaddr = cs_point_addr
    local size_tri = COMPACT_TRIANGLE_SIZE
    local size_ledge = COMPACT_LEDGE_SIZE
    local size_edge = COMPACT_EDGE_SIZE
    local strict = cvar_strict_vphys_compile:GetBool()
    for ledgenum, ledge in ipairs(surf.ledges) do

        local ledgeptr = lookup[ledge]
        assert( bit.band(ledgeptr, 0xF) == 0, "Invalid ledge address " .. ledgenum .. " " .. ledgeptr )
        assert( ledgeptr + ledge.ofs_points == pointaddr, "Ledge does not index into point-array" )
        assert( ledge.n_triangles == #ledge.tmp_triangles, "Triangle count incorrect" )

        if not strict then continue end
        for k, tri in ipairs(ledge.tmp_triangles) do

            local idx_toledge = (lookup[tri] - tri.idx_tri * size_tri) - size_ledge
            local idx_off = idx_toledge - ledgeptr
            assert( idx_off == 0, "Triangle does not index properly: " .. k .. " on ledge# " .. ledgenum .. " (" .. idx_off .. ")" )
            assert( tri.idx_tri == k-1, "Triangle with invalid index: " .. tri.idx_tri .. " ~= " .. (k-1) .. " on ledge# " .. ledgenum )
            assert( tri.idx_pierce == ledge.tmp_triangles[tri.idx_pierce+1].idx_tri, "Triangle pierce index invalid" )

            for _, edge in ipairs(tri.edges) do
                local idx_off = lookup[edge] + edge.idx_opposite * size_edge - lookup[edge.opposite]
                assert( bit.band( lookup[edge], 0xFFFFFFF0 ) == lookup[tri], "Edge does not index to its triangle" )
                assert( idx_off == 0, "Edge does not index to opposite: " .. idx_off )
            end

        end

    end

    assert(surf.offset_ledgetree_root == lookup[surf.nodes[1]], "Root is not first node.")

    if not strict then return surf end
    for nodenum, node in ipairs(surf.nodes) do

        if node.offset_compact_ledge ~= 0 then
            assert(lookup[node] + node.offset_compact_ledge == lookup[node.tmp_compact_ledge], "Node does not point to child")
        end

    end

    return surf

end

function BuildCompactSurface(ledges)

    local s = SysTime()
    local spheres_cluster = LedgesToSpheres(ledges)
    --print(" Ledges to box spheres took: " .. (SysTime() - s) * 1000 .. "ms")

    local s = SysTime()
    local nodes_added = ClusterSpheresTopDown(spheres_cluster)
    local num_nodes = nodes_added + #ledges+1
    --print(" Cluster spheres top-down took: " .. (SysTime() - s) * 1000 .. "ms")

    local s = SysTime()
    local surf = LayoutCompactSurface(ledges, spheres_cluster, num_nodes)
    --print(" Layout compact surface took: " .. (SysTime() - s) * 1000 .. "ms")

    return surf

end