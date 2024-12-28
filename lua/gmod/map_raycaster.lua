module("gmod", package.seeall)

local meta = {}
meta.__index = meta

local vmeta = FindMetaTable("Vector")
local vdot = vmeta.Dot
local vset = vmeta.Set
local vmul = vmeta.Mul
local vadd = vmeta.Add
local vunpack = vmeta.Unpack
local vsetunpacked = vmeta.SetUnpacked
local vnormalize = vmeta.Normalize
local band = bit.band
local bor = bit.bor

function meta:Init()

    local min, max = math.min, math.max
    local bsp = self.bsp
    local rplanes = {}
    local rbrushsides = {}
    local rplanefaces = {}
    for _,v in ipairs(bsp.planes) do
        local n = v.normal
        local d = v.dist
        rplanes[#rplanes+1] = {
            x = n.x,
            y = n.y,
            z = n.z,
            d = d,
        }
    end

    for _,leaf in ipairs(bsp.leafs) do
        local sides = {}
        rbrushsides[leaf] = sides

        for i=leaf.first_leaf_brush, leaf.first_leaf_brush + leaf.num_leaf_brushes - 1 do
            local brush = bsp.brushes[ bsp.leafbrushes[i+1] + 1 ]
            if band( brush.contents, leaf.contents ) == 0 then continue end
            for j=brush.first_brushside, brush.first_brushside + brush.num_brushsides-1 do
                sides[#sides+1] = {
                    brush = brush,
                    side = bsp.brushsides[j+1],
                }
            end
        end
    end

    local tex = function(face, v)

        local ti = bsp.texinfo[face.tex_info+1]
		local ua = ti.u_axis
		local va = ti.v_axis
		local uo = ti.u_offset
		local vo = ti.v_offset
		return (v:Dot(ua) + uo), (v:Dot(va) + vo)

	end

    for _,face in ipairs(bsp.faces) do

        local pid = bit.band(face.plane, 0xFFFFFFFE)
        rplanefaces[pid] = rplanefaces[pid] or {}
        local t = rplanefaces[pid]
        t[#t+1] = face

        local minu, minv = 9999,9999
        local maxu, maxv = -9999,-9999

        for j=face.first_edge+1, face.first_edge+face.num_edges do
            local e = bsp.faceedges[j]
            local edge = e > 0 and bsp.edges[e+1][1] or bsp.edges[-e+1][2]
            local v0 = bsp.verts[edge+1]
            local tu, tv = tex(face, v0)
            minu, maxu = min(minu, tu), max(maxu, tu)
            minv, maxv = min(minv, tv), max(maxv, tv)
        end

        local lminu = math.floor(minu / 16)
        local lminv = math.floor(minv / 16)
        local lmaxu = math.ceil(maxu / 16)
        local lmaxv = math.ceil(maxv / 16)

        face.lminu = lminu * 16
        face.lminv = lminv * 16
        face.lw = (lmaxu - lminu) * 16
        face.lh = (lmaxv - lminv) * 16

    end

    self.rplanes = rplanes
    self.rbrushsides = rbrushsides
    self.rplanefaces = rplanefaces

    return self

end

function meta:FindBrushSide(leaf, px, py, pz)

    local bsp = self.bsp
    local rplanes = self.rplanes
    local rbrushsides = self.rbrushsides[leaf]

    if #rbrushsides == 0 then return end

    local g = -math.huge
    local inside = true
    local bside = nil
    local current_brush = rbrushsides[1].brush
    for _, brushside in ipairs(rbrushsides) do

        -- reset
        if brushside.brush ~= current_brush then
            if inside then return bside, current_brush end
            current_brush = brushside.brush
            g = -math.huge
            inside = true
            bside = nil
        end

        local side = brushside.side
        local plane = rplanes[side.plane + 1]
        local d = (px * plane.x + py * plane.y + pz * plane.z) - plane.d
        if d > 0.01 then inside = false end
        if d > g then bside, g = side, d end

    end

    if inside then return bside, current_brush end

end

local empty = {}
local node_stack = {}
local node_stack_num = 0
for i=1, 1000 do node_stack[i] = {} end
local temp_vector = Vector()
function meta:Trace(tdata)

    local pos = tdata.start
    local dir = tdata.dir
    local bsp = self.bsp
    local nodes = bsp.nodes
    local rplanes = self.rplanes
    local planes = bsp.planes
    local leafs = bsp.leafs
    local node = nodes[ bsp.models[tdata.model].head + 1 ]
    local tmax = tdata.tmax
    local tmin = tdata.tmin

    local dx,dy,dz = vunpack(dir)
    local px,py,pz = vunpack(pos)

    node_stack_num = 0
    tdata.hit = false
    tdata.t = tmax

    for i=1, 1000 do

        if node.contents == nil then

            local plane = rplanes[ node.plane + 1 ]
            local nx,ny,nz,d = plane.x, plane.y, plane.z, plane.d

            local denom = nx * dx + ny * dy + nz * dz
            local dist = d - (nx * px + ny * py + nz * pz)
            local near = dist <= 0
            local child0 = node.back >= 0 and nodes[ node.back+1 ] or leafs[ -node.back ]
            local child1 = node.front >= 0 and nodes[ node.front+1 ] or leafs[ -node.front ]

            local t = denom ~= 0 and dist / denom or math.huge
            if 0 <= t and t <= tmax then

                if t >= tmin then

                    node_stack_num = node_stack_num + 1
                    local st = node_stack[node_stack_num]
                    st.node = near and child0 or child1
                    st.tmax = tmax
                    tmax = t

                else

                    near = not near

                end

            end

            node = near and child1 or child0

        else

            if not tdata.hit and band( node.contents, tdata.mask ) ~= 0 then

                tdata.hit = true
                tdata.leaf = node
                tdata.t = tmin
                tdata.steps = i
                tdata.x = px + dx * tmin
                tdata.y = py + dy * tmin
                tdata.z = pz + dz * tmin
                tdata.side, tdata.brush = self:FindBrushSide(node,
                    tdata.x,
                    tdata.y,
                    tdata.z
                )
                if tdata.side then
                    tdata.texinfo = bsp.texinfo[ tdata.side.texinfo + 1 ]
                    tdata.plane = planes[ tdata.side.plane + 1 ]
                    tdata.faces = self.rplanefaces[ bit.band(tdata.side.plane, 0xFFFFFFFE) ] or empty
                end
                return

            end

            if node_stack_num == 0 then return end

            local st = node_stack[node_stack_num]
            node_stack_num = node_stack_num - 1

            tmin = tmax
            node = st.node
            tmax = st.tmax

        end

    end

end

local wal_cache = {}
local function resolve_uv(x, y, z, texinfo, wal)

    local uaxis = texinfo.u_axis
    local uoffset = texinfo.u_offset
    local vaxis = texinfo.v_axis
    local voffset = texinfo.v_offset

    local u = x * uaxis[1] + y * uaxis[2] + z * uaxis[3] + uoffset
    local v = x * vaxis[1] + y * vaxis[2] + z * vaxis[3] + voffset
    return math.floor(u % wal.width), math.floor(v % wal.height), u, v

end

local function boost(x)
    return math.pow(x/255, 1/quake2.GAMMA_CORRECTION) * 255
end

local function resolve_color(tr, lightmaps)

    if tr.hit then

        local pal = quake2.PCX_GetPalette()
        if not tr.texinfo then return 255,0,255,255 end
        local fullbrt = bit.band(tr.texinfo.flags, quake2.SURF_SKY + quake2.SURF_WARP) ~= 0
        local x, y, z = tr.x, tr.y, tr.z
        local wal = wal_cache[tr.texinfo.name]
        if not wal then
            wal = quake2.WAL_Load( "textures/" .. tr.texinfo.name .. ".wal" )
            wal = wal or {
                width = 1,
                height = 1,
                data = {0},
            }
            wal_cache[tr.texinfo.name] = wal
        end

        local u0,v0,ru,rv = resolve_uv(x, y, z, tr.texinfo, wal)
        local wd = wal.data[ 1 + u0 + v0 * wal.width ]
        if not wd then return 255,0,255,255 end
        local pel = pal[ wd + 1 ]
        local r,g,b,a = util.UnpackPix(pel)

        local face = nil
        for i=1, #tr.faces do
            local f = tr.faces[i]
            if ru > f.lminu and ru < (f.lminu + f.lw) then
                if rv > f.lminv and rv < (f.lminv + f.lh) then
                    face = f
                    break
                end
            end
        end

        if face and not fullbrt then
            local off = face.light_offset / 3
            local lw = math.floor(face.lw / 16)
            local lh = math.floor(face.lh / 16)
            local lu = (ru - face.lminu) / face.lw
            local lv = (rv - face.lminv) / face.lh
            local x = math.floor(lw * lu)
            local y = math.floor(lh * lv)
            local base = (off + x + y * (lw+1)) * 3
            local pr,pg,pb = string.byte(lightmaps, 1+base, 4+base)
            r,g,b,a = r*pr/255,g*pg/255,b*pb/255,255
            r = boost(r)
            g = boost(g)
            b = boost(b)
        end

        return r,g,b,a

    end

    return 255,0,255,255

end

function meta:SetupCamera()

    local entities = quake2.BSP_ParseEntities(self.bsp)
    local camera_entity = nil
    local worldspawn = nil

    for _,v in ipairs(entities) do
        if v.classname == "info_player_intermission" then
            camera_entity = v
        end
    end

    if camera_entity == nil then print("NO CAMERA FOUND!") end
    if not camera_entity then
        for _,v in ipairs(entities) do
            if v.targetname ~= nil then continue end
            if v.classname == "info_player_start" then
                camera_entity = v
                break
            end
        end
    end

    self.camera_entity = camera_entity
    if camera_entity then 
        print("FOUND CAMERA!")
        self.camera_angles = self.camera_entity.angles or self.camera_entity.angle
        self.camera_origin = Vector(self.camera_entity.origin)

        -- cool idea; what if some of the level intermission cameras were
        -- placed inside walls n shit. >:(
        if self.bsp.name == "fact1" then
            self.camera_origin:SetUnpacked(1037, 1100, 222)
        elseif self.bsp.name == "jail5" then
            self.camera_origin:SetUnpacked(-859, 1900, -232)
        elseif self.bsp.name == "space" then
            self.camera_angles:SetUnpacked(0, 160, 0)
        end

        local tr = {
            start = Vector(self.camera_origin),
            dir = Vector(0,0,1),
            tmin = 0,
            tmax = 8,
            mask = bit.bor(CONTENTS_SOLID, CONTENTS_WINDOW),
            model = 1,
        }

        -- fix most cases where camera is in floor or ceiling
        local ok = false
        for i=1, 8 do
            self:Trace(tr)
            if not tr.hit then ok = true break end
            tr.start:Add( tr.dir * 8 )
        end

        if not ok then
            tr.start = Vector(self.camera_origin)
            tr.dir.z = -1
            for i=1, 8 do
                self:Trace(tr)
                if not tr.hit then ok = true break end
                tr.start:Add( tr.dir * 8 )
            end
        end

        self.camera_origin = tr.start + tr.dir * tr.t
        --print(self.camera_entity.origin.z - self.camera_origin.z)

    end
    return self

end

function meta:RenderMapIcon(ox,oy,w,h,pixels)

    local lightmaps = self.bsp.lightmaps
    local tr = {
        start = Vector(0,0,0),
        dir = Vector(1,0,0),
        tmin = 0,
        tmax = 10000,
        mask = bit.bor(CONTENTS_SOLID, CONTENTS_WINDOW, quake2.CONTENTS_LAVA),
        model = 1,
    }

    local rc = self
    local ang = Angle(0,0,0)

    if CLIENT then
        ang = EyeAngles()
        tr.start = EyePos() / quake2.QUAKE2_SCALE
    end

    if self.camera_entity then
        tr.start = self.camera_origin
        ang = self.camera_angles
    end

    tr.dir = ang:Forward()

    local right = ang:Right()
    local up = ang:Up()

    tr.dir:Mul(1)
    local vec = Vector()
    local px,py,pz = tr.start:Unpack()
    local dx,dy,dz = tr.dir:Unpack()
    local ux,uy,uz = up:Unpack()
    local rx,ry,rz = right:Unpack()
    local fov = 45
    local tan_fov = math.tan(math.rad(fov/2))
    local hw, hh = w/2, h/2

    if not pixels then

        local mesh_pos = mesh.Position
        local mesh_color = mesh.Color
        local mesh_advance = mesh.AdvanceVertex

        render.SetColorMaterialIgnoreZ()
        mesh.Begin(MATERIAL_POINTS, w*h)

        local b,e = pcall( function()

        for y = 1, w do

            for x = 1, h do

                local u,v = (x - hw) / hw, -(y - hh) / hh
                u = u * tan_fov
                v = v * tan_fov

                vsetunpacked( tr.dir,
                    dx + ux * v + rx * u,
                    dy + uy * v + ry * u,
                    dz + uz * v + rz * u
                )
                vnormalize(tr.dir)
                rc:Trace(tr)

                local r,g,b,a = resolve_color(tr, lightmaps)
                vsetunpacked(vec,x+ox,y+oy,0)
                mesh_pos( vec )
                mesh_color(r,g,b,255)
                mesh_advance()

            end

        end

        end)

        mesh.End()

        if not b then print(e) end

    else

        for y = 1, w do

            for x = 1, h do

                local u,v = (x - hw) / hw, -(y - hh) / hh
                u = u * tan_fov
                v = v * tan_fov

                vsetunpacked( tr.dir,
                    dx + ux * v + rx * u,
                    dy + uy * v + ry * u,
                    dz + uz * v + rz * u
                )
                vnormalize(tr.dir)
                rc:Trace(tr)

                local r,g,b,a = resolve_color(tr, lightmaps)
                pixels[#pixels+1] = util.PackPix(r,g,b,a)

            end

        end

    end

end

function MapRaycaster(bsp_data)

    return setmetatable({bsp = bsp_data}, meta):Init()

end

--[[RAYCASTER_TEST_MAP = nil
RAYCASTER_TEST_MAP = RAYCASTER_TEST_MAP or quake2.BSP_Load("maps/city3.bsp")
local rc = MapRaycaster(RAYCASTER_TEST_MAP)
rc:SetupCamera()

hook.Add("HUDPaint", "raycaster_test", function()

    rc:RenderMapIcon(250,250,128,128)

end)]]