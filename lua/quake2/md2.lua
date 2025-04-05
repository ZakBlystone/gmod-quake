module("quake2", package.seeall)

model_cache = model_cache or {}
model_meta = model_meta or {}

cvar_debug_md2loading = CreateConVar("q2_debug_md2load", "0", FCVAR_ARCHIVE)
cvar_precache_md2 = CreateConVar("q2_md2precache", "0", FCVAR_ARCHIVE)

if CLIENT then
    concommand.Add("q2_cl_clearmd2cache", function()
        model_cache = {}
    end)
end

----------------
-- MD2 LOADER --
----------------
MD2 = {}

MAX_LBM_HEIGHT = 480

MAX_TRIANGLES = 4096
MAX_VERTS = 2048
MAX_FRAMES = 512
MAX_MD2SKINS = 32
MAX_SKINNAME = 64

TRIVERT_V0 = 0
TRIVERT_V1 = 1
TRIVERT_V2 = 2
TRIVERT_LNI = 3
TRIVERT_SIZE = 4

VERTEX_NORMALS = nil

local meta = model_meta 
meta.__index = meta

if CLIENT then

    local rmatrix = Matrix()
    local vmeta = FindMetaTable("Vector")
    local vdot = vmeta.Dot
    local vset = vmeta.Set
    local vmul = vmeta.Mul
    local vadd = vmeta.Add
    local vsub = vmeta.Sub
    local vsetunpacked = vmeta.SetUnpacked
    local mesh_pos = mesh.Position
    local mesh_normal = mesh.Normal
    local mesh_texcoord = mesh.TexCoord
    local mesh_color = mesh.Color
    local mesh_advance = mesh.AdvanceVertex
    local models_material = nil
    local models_material_unlit = nil
    local filter_textures = GetConVar("mat_filtertextures")

    local function Lerp(a, b, frac, out)
        vset(out, b)
        vsub(out, a)
        vmul(out, frac)
        vadd(out, a)
    end

    local LERP_VERTS = {}
    local LERP_NORMALS = {}
    local shell_vec = Vector()
    
    for i=1, MAX_VERTS do
        LERP_VERTS[i] = Vector()
        LERP_NORMALS[i] = Vector()
    end

    local line_color = Color(255,255,255)
    local text_color = Color(255,0,0)
    function meta:DrawDebugWire( pos, angles, skin_num, old_frame, frame, frac )

        skin_num = skin_num or 0
        local sk = self.skins[skin_num+1]
        if not sk then return end
        old_frame = old_frame or 0

        local skip = self.skip_faces
        --print(sk)

        local num = self.num_frames
        local f0 = math.Clamp(math.floor(old_frame+1), 0, num)
        local f1 = math.Clamp(math.floor(frame+1), 0, num)
        local ff0 = self.frames[f0]
        local ff1 = self.frames[f1]
        local tris, st = self.tris, self.st

        if ff0 == nil or ff1 == nil then print("Frame index out of bounds") return end

        rmatrix:Identity()
        rmatrix:SetTranslation(pos)
        rmatrix:SetAngles(angles)

        --render.SetLightingOrigin( pos )
        --cam.PushModelMatrix(rmatrix)

        local lverts = LERP_VERTS
        local lnormals = LERP_NORMALS
        local vl0, vl1 = ff0.verts, ff1.verts
        local nl0, nl1 = ff0.normals, ff1.normals
        for i=1, self.num_verts do
            Lerp( vl0[i], vl1[i], frac, lverts[i] )
            Lerp( nl0[i], nl1[i], frac, lnormals[i] )
        end

        --cam.PopModelMatrix()

        for k,t in ipairs(tris) do

            if skip[k] then continue end
            local i0, i1, i2 = t.v[1], t.v[2], t.v[3]
            local v0, n0 = lverts[i0], lnormals[i0]
            local v1, n1 = lverts[i1], lnormals[i1]
            local v2, n2 = lverts[i2], lnormals[i2]
            local st = t.st

            local centroid = (v0 + v1 + v2) / 3

            render.DrawLine( v0, v1, line_color, true )
            render.DrawLine( v1, v2, line_color, true )
            render.DrawLine( v2, v0, line_color, true )

            local scr = centroid:ToScreen()
            cam.Start2D()

            draw.SimpleText("t:" .. k, "DermaDefault", scr.x, scr.y, text_color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            cam.End2D()

        end


    end

    function meta:Draw( pos, angles, skin_num, old_frame, frame, frac, color, shell, mtx )

        skin_num = skin_num or 0
        local sk = self.skins[skin_num+1]
        if not sk then return end
        old_frame = old_frame or 0

        if not models_material or models_material:IsError() then
            models_material = Material("quake2/q2_models") 
        end

        if not models_material_unlit or models_material_unlit:IsError() then
            models_material_unlit = Material("quake2/q2_models_unlit")
        end

        if color ~= nil then
            if shell == nil then
                render.SetMaterial( models_material_unlit )
            else
                render.SetColorMaterial()
            end
        else
            render.SetMaterial( models_material )
        end
        local u0,w0,u1,w1 = quake2.PCX_AtlasCoords("q2_models", sk)
        --print(sk)

        local num = self.num_frames
        local f0 = math.Clamp(math.floor(old_frame+1), 0, num)
        local f1 = math.Clamp(math.floor(frame+1), 0, num)
        local ff0 = MD2_LoadFrame( self, f0 )
        local ff1 = MD2_LoadFrame( self, f1 )
        local tris, st = self.tris, self.st

        if ff0 == nil or ff1 == nil then print("Frame index out of bounds") return end

        rmatrix:Identity()
        rmatrix:SetTranslation(pos)
        rmatrix:SetAngles(angles)

        --render.SetLightingOrigin( pos )
        cam.PushModelMatrix(mtx or rmatrix)

        local lverts = LERP_VERTS
        local lnormals = LERP_NORMALS
        local vl0, vl1 = ff0.verts, ff1.verts
        local nl0, nl1 = ff0.normals, ff1.normals
        local vn = VERTEX_NORMALS
        local ifrac = 1-frac
        for i=1, self.num_verts do

            local x0,y0,z0 = unpack(vl0[i])
            local x1,y1,z1 = unpack(vl1[i])
            vsetunpacked(lverts[i],
            x0 * ifrac + x1 * frac,
            y0 * ifrac + y1 * frac,
            z0 * ifrac + z1 * frac)

            local nx0,ny0,nz0 = unpack(vn[nl0[i]])
            local nx1,ny1,nz1 = unpack(vn[nl1[i]])
            vsetunpacked(lnormals[i],
            nx0 * ifrac + nx1 * frac,
            ny0 * ifrac + ny1 * frac,
            nz0 * ifrac + nz1 * frac)

            if shell then
                vset(shell_vec, lnormals[i])
                vmul(shell_vec, shell)
                lverts[i]:Add(shell_vec)
            end
        end

        local unfilter = false
        if not filter_textures:GetBool() then
            unfilter = true
            render.PushFilterMin(TEXFILTER.POINT)
            render.PushFilterMag(TEXFILTER.POINT)
        end

        mesh.Begin( MATERIAL_TRIANGLES, #tris )

        for k,t in ipairs(tris) do

            if t.skip then continue end
            local i0, i1, i2 = t.v[1], t.v[2], t.v[3]
            local v0, n0 = lverts[i0], lnormals[i0]
            local v1, n1 = lverts[i1], lnormals[i1]
            local v2, n2 = lverts[i2], lnormals[i2]
            local st = t.st

            mesh_pos( v0 )
            mesh_texcoord( 0, u0 + st[1] * (u1 - u0), w0 + st[2] * (w1 - w0) ) 
            mesh_normal( n0 )
            if color then mesh_color(color.r, color.g, color.b, color.a) end
            mesh_advance()

            mesh_pos( v1 )
            mesh_texcoord( 0, u0 + st[3] * (u1 - u0), w0 + st[4] * (w1 - w0) ) 
            mesh_normal( n1 )
            if color then mesh_color(color.r, color.g, color.b, color.a) end
            mesh_advance()

            mesh_pos( v2 )
            mesh_texcoord( 0, u0 + st[5] * (u1 - u0), w0 + st[6] * (w1 - w0) ) 
            mesh_normal( n2 )
            if color then mesh_color(color.r, color.g, color.b, color.a) end
            mesh_advance()
            
        end

        mesh.End()

        if unfilter then
            render.PopFilterMag()
            render.PopFilterMin()
        end

        cam.PopModelMatrix()

    end

end

local v_unpack = Vector().Unpack
local v_setunpacked = Vector().SetUnpacked

function MD2_LoadFrame( model, idx )

    local frame = model.frames[idx]
    if frame.loaded then return frame end
    frame.loaded = true

    local dbg = cvar_debug_md2loading:GetBool()
    local s = dbg and SysTime() or 0
    local min, max = math.min, math.max
    local uint8 = binread.uint8
    local stream = model.stream
    stream:Seek( model.addr_frames + model.frame_size * (idx-1) )
    local bytes = stream:Read( model.frame_size )
    if not bytes then
        -- file stream may have closed, re-open it
        stream = FS_Open( model.path )
        assert(stream, "Failed to re-open stream: " .. model.path)
        stream:Seek( model.addr_frames + model.frame_size * (idx-1) )
        bytes = stream:Read( model.frame_size )

        print("Re-open model stream: " .. model.path)
        model.stream = stream
    end
    assert(bytes, "Failed to load frame " .. idx .. " on " .. model.path)

    binread.begin_str( bytes )
    local scale_x = binread.float32()
    local scale_y = binread.float32()
    local scale_z = binread.float32()
    local pos_x = binread.float32()
    local pos_y = binread.float32()
    local pos_z = binread.float32()
    local name = dbg and binread.vcharstr(16) or binread.skip_data(16)
    frame.name = name

    local minx, miny, minz = v_unpack(model.mins)
    local maxx, maxy, maxz = v_unpack(model.maxs)
    local fminx, fminy, fminz = 9999,9999,9999
    local fmaxx, fmaxy, fmaxz = -9999,-9999,-9999

    local scale = model.model_scale or QUAKE2_SCALE
    for i=1, model.num_verts do

        local x = (uint8() * scale_x + pos_x) * scale
        local y = (uint8() * scale_y + pos_y) * scale
        local z = (uint8() * scale_z + pos_z) * scale

        fminx, fminy, fminz = min(x, fminx), min(y, fminy), min(z, fminz)
        fmaxx, fmaxy, fmaxz = max(x, fmaxx), max(y, fmaxy), max(z, fmaxz)

        frame.normals[i] = uint8() + 1
        local v = frame.verts[i]
        v[1], v[2], v[3] = x, y, z

    end

    binread.finish()

    minx, miny, minz = min(minx, fminx), min(miny, fminy), min(minz, fminz)
    maxx, maxy, maxz = max(maxx, fmaxx), max(maxy, fmaxy), max(maxz, fmaxz)

    v_setunpacked(frame.mins, fminx, fminy, fminz)
    v_setunpacked(frame.maxs, fmaxx, fmaxy, fmaxz)
    v_setunpacked(model.mins, minx, miny, minz)
    v_setunpacked(model.maxs, maxx, maxy, maxz)

    model.frames_loaded = model.frames_loaded + 1
    if model.frames_loaded == model.num_frames then
        model.stream:Close()
    end

    if dbg then
        print("Load frame: " .. 
            tostring(model.path) .. " -> " .. 
            idx .. " -> " .. 
            tostring(frame.name) .. " " .. 
            (SysTime() - s) * 1000 .. "ms")
    end

    return frame

end

function MD2_Load( path, model_scale, skip_tris, precache_all_frames, force_recache )

    if model_cache[path] and not force_recache then return model_cache[path] end
    if cvar_precache_md2:GetBool() then precache_all_frames = true end

    local int16 = binread.int16
    local int32 = binread.int32
    local s = SysTime()

    local stream, base, size = FS_Open( path )
    if stream == nil then return nil end

    local model = {}

    binread.begin_str( stream:Read(68) )
    local ident = binread.vcharstr(4)
    local version = int32()
    local skinwidth = int32()
    local skinheight = int32()
    local framesize = int32()
    local num_skins = int32()
    local num_xyz = int32()
    local num_st = int32()
    local num_tris = int32()
    local num_glcmds = int32()
    local num_frames = int32()

    local ofs_skins = int32()
    local ofs_st = int32()
    local ofs_tris = int32()
    local ofs_frames = int32()
    local ofs_glcmds = int32()
    local ofs_end = int32()
    binread.finish()
    
    if ident ~= "IDP2" then 
        error(path .. ": Not a valid MD2 file.") end
    if version ~= 8 then 
        error(path .. ": MD2 file not correct version.") end
    if skinheight > MAX_LBM_HEIGHT then 
        error(path .. ": MD2 has a skin taller than " .. MAX_LBM_HEIGHT) end
    if num_xyz <= 0 then
        error(path .. ": MD2 has no vertices.") end
    if num_xyz > MAX_VERTS then
        error(path .. ": MD2 has too many vertices.") end
    if num_st <= 0 then
        error(path .. ": MD2 has no st vertices.") end
    if num_tris <= 0 then
        error(path .. ": MD2 has no st triangles.") end
    if num_frames <= 0 then
        error(path .. ": MD2 has no frames.") end

    model.skip_faces = {}
    model.st = {}
    model.tris = {}
    model.frames = {}
    model.skinwidth = skinwidth
    model.skinheight = skinheight
    model.num_verts = num_xyz
    model.num_tris = num_tris
    model.num_frames = num_frames
    model.num_skins = num_skins
    model.path = path
    model.stream = stream
    model.addr_frames = base + ofs_frames
    model.frame_size = 12+12+16 + model.num_verts * 4
    model.frames_loaded = 0
    model.model_scale = model_scale

    local minx, miny, minz = 9999,9999,9999
    local maxx, maxy, maxz = -9999,-9999,-9999
    local texcoords = {}

    model.mins = Vector(minx, miny, minz)
    model.maxs = Vector(maxx, maxy, maxz)

    stream:Seek( base + ofs_st )
    binread.begin_str( stream:Read(num_st * 4) )
    for i=1, num_st do
        local s,t = int16(), int16()
        s = (s / model.skinwidth)
        t = (t / model.skinheight)
        texcoords[i] = {s,t}
    end
    binread.finish()

    stream:Seek( base + ofs_tris )
    binread.begin_str( stream:Read(num_tris * 12) )
    for i=1, num_tris do
        local should_skip = false
        if skip_tris then
            for _,v in ipairs(skip_tris) do
                if i >= v.first and i <= v.last then
                    should_skip = true
                end
            end
        end

        local v = {int16(), int16(), int16()}
        local st = {int16(), int16(), int16()}
        model.tris[i] = { 
            v={
                v[1]+1,
                v[2]+1,
                v[3]+1,
            }, 
            st={
                texcoords[ st[1]+1 ][1],
                texcoords[ st[1]+1 ][2],
                texcoords[ st[2]+1 ][1],
                texcoords[ st[2]+1 ][2],
                texcoords[ st[3]+1 ][1],
                texcoords[ st[3]+1 ][2],
            },
            skip = should_skip,
        }
    end
    binread.finish()

    model.skins = {}

    stream:Seek( base + ofs_skins )
    for i=1, num_skins do
        model.skins[#model.skins+1] = 
        util.TruncateNull(stream:Read(MAX_SKINNAME)):gsub("%.pcx","")
    end

    for i=1, num_frames do
        local verts = {}
        local normals = {}
        for j=1, num_xyz do 
            verts[j] = {0,0,0}
            normals[j] = 0
        end
        model.frames[i] = { 
            loaded = false, 
            verts = verts,
            normals = normals,
            mins = Vector(),
            maxs = Vector(),
        }
    end

    if precache_all_frames then
        for i=1, num_frames do
            MD2_LoadFrame(model, i)
        end
        stream:Close()
    else
        MD2_LoadFrame(model, 1)
    end

    model = setmetatable(model, meta)
	model_cache[path] = model
    
    --print("Loaded " .. path .. " in " .. (SysTime() - s) * 1000 .. "ms")

    return model

end

VERTEX_NORMALS = {
    {-0.525731, 0.000000, 0.850651}, 
    {-0.442863, 0.238856, 0.864188}, 
    {-0.295242, 0.000000, 0.955423}, 
    {-0.309017, 0.500000, 0.809017}, 
    {-0.162460, 0.262866, 0.951056}, 
    {0.000000, 0.000000, 1.000000}, 
    {0.000000, 0.850651, 0.525731}, 
    {-0.147621, 0.716567, 0.681718}, 
    {0.147621, 0.716567, 0.681718}, 
    {0.000000, 0.525731, 0.850651}, 
    {0.309017, 0.500000, 0.809017}, 
    {0.525731, 0.000000, 0.850651}, 
    {0.295242, 0.000000, 0.955423}, 
    {0.442863, 0.238856, 0.864188}, 
    {0.162460, 0.262866, 0.951056}, 
    {-0.681718, 0.147621, 0.716567}, 
    {-0.809017, 0.309017, 0.500000}, 
    {-0.587785, 0.425325, 0.688191}, 
    {-0.850651, 0.525731, 0.000000}, 
    {-0.864188, 0.442863, 0.238856}, 
    {-0.716567, 0.681718, 0.147621}, 
    {-0.688191, 0.587785, 0.425325}, 
    {-0.500000, 0.809017, 0.309017}, 
    {-0.238856, 0.864188, 0.442863}, 
    {-0.425325, 0.688191, 0.587785}, 
    {-0.716567, 0.681718, -0.147621}, 
    {-0.500000, 0.809017, -0.309017}, 
    {-0.525731, 0.850651, 0.000000}, 
    {0.000000, 0.850651, -0.525731}, 
    {-0.238856, 0.864188, -0.442863}, 
    {0.000000, 0.955423, -0.295242}, 
    {-0.262866, 0.951056, -0.162460}, 
    {0.000000, 1.000000, 0.000000}, 
    {0.000000, 0.955423, 0.295242}, 
    {-0.262866, 0.951056, 0.162460}, 
    {0.238856, 0.864188, 0.442863}, 
    {0.262866, 0.951056, 0.162460}, 
    {0.500000, 0.809017, 0.309017}, 
    {0.238856, 0.864188, -0.442863}, 
    {0.262866, 0.951056, -0.162460}, 
    {0.500000, 0.809017, -0.309017}, 
    {0.850651, 0.525731, 0.000000}, 
    {0.716567, 0.681718, 0.147621}, 
    {0.716567, 0.681718, -0.147621}, 
    {0.525731, 0.850651, 0.000000}, 
    {0.425325, 0.688191, 0.587785}, 
    {0.864188, 0.442863, 0.238856}, 
    {0.688191, 0.587785, 0.425325}, 
    {0.809017, 0.309017, 0.500000}, 
    {0.681718, 0.147621, 0.716567}, 
    {0.587785, 0.425325, 0.688191}, 
    {0.955423, 0.295242, 0.000000}, 
    {1.000000, 0.000000, 0.000000}, 
    {0.951056, 0.162460, 0.262866}, 
    {0.850651, -0.525731, 0.000000}, 
    {0.955423, -0.295242, 0.000000}, 
    {0.864188, -0.442863, 0.238856}, 
    {0.951056, -0.162460, 0.262866}, 
    {0.809017, -0.309017, 0.500000}, 
    {0.681718, -0.147621, 0.716567}, 
    {0.850651, 0.000000, 0.525731}, 
    {0.864188, 0.442863, -0.238856}, 
    {0.809017, 0.309017, -0.500000}, 
    {0.951056, 0.162460, -0.262866}, 
    {0.525731, 0.000000, -0.850651}, 
    {0.681718, 0.147621, -0.716567}, 
    {0.681718, -0.147621, -0.716567}, 
    {0.850651, 0.000000, -0.525731}, 
    {0.809017, -0.309017, -0.500000}, 
    {0.864188, -0.442863, -0.238856}, 
    {0.951056, -0.162460, -0.262866}, 
    {0.147621, 0.716567, -0.681718}, 
    {0.309017, 0.500000, -0.809017}, 
    {0.425325, 0.688191, -0.587785}, 
    {0.442863, 0.238856, -0.864188}, 
    {0.587785, 0.425325, -0.688191}, 
    {0.688191, 0.587785, -0.425325}, 
    {-0.147621, 0.716567, -0.681718}, 
    {-0.309017, 0.500000, -0.809017}, 
    {0.000000, 0.525731, -0.850651}, 
    {-0.525731, 0.000000, -0.850651}, 
    {-0.442863, 0.238856, -0.864188}, 
    {-0.295242, 0.000000, -0.955423}, 
    {-0.162460, 0.262866, -0.951056}, 
    {0.000000, 0.000000, -1.000000}, 
    {0.295242, 0.000000, -0.955423}, 
    {0.162460, 0.262866, -0.951056}, 
    {-0.442863, -0.238856, -0.864188}, 
    {-0.309017, -0.500000, -0.809017}, 
    {-0.162460, -0.262866, -0.951056}, 
    {0.000000, -0.850651, -0.525731}, 
    {-0.147621, -0.716567, -0.681718}, 
    {0.147621, -0.716567, -0.681718}, 
    {0.000000, -0.525731, -0.850651}, 
    {0.309017, -0.500000, -0.809017}, 
    {0.442863, -0.238856, -0.864188}, 
    {0.162460, -0.262866, -0.951056}, 
    {0.238856, -0.864188, -0.442863}, 
    {0.500000, -0.809017, -0.309017}, 
    {0.425325, -0.688191, -0.587785}, 
    {0.716567, -0.681718, -0.147621}, 
    {0.688191, -0.587785, -0.425325}, 
    {0.587785, -0.425325, -0.688191}, 
    {0.000000, -0.955423, -0.295242}, 
    {0.000000, -1.000000, 0.000000}, 
    {0.262866, -0.951056, -0.162460}, 
    {0.000000, -0.850651, 0.525731}, 
    {0.000000, -0.955423, 0.295242}, 
    {0.238856, -0.864188, 0.442863}, 
    {0.262866, -0.951056, 0.162460}, 
    {0.500000, -0.809017, 0.309017}, 
    {0.716567, -0.681718, 0.147621}, 
    {0.525731, -0.850651, 0.000000}, 
    {-0.238856, -0.864188, -0.442863}, 
    {-0.500000, -0.809017, -0.309017}, 
    {-0.262866, -0.951056, -0.162460}, 
    {-0.850651, -0.525731, 0.000000}, 
    {-0.716567, -0.681718, -0.147621}, 
    {-0.716567, -0.681718, 0.147621}, 
    {-0.525731, -0.850651, 0.000000}, 
    {-0.500000, -0.809017, 0.309017}, 
    {-0.238856, -0.864188, 0.442863}, 
    {-0.262866, -0.951056, 0.162460}, 
    {-0.864188, -0.442863, 0.238856}, 
    {-0.809017, -0.309017, 0.500000}, 
    {-0.688191, -0.587785, 0.425325}, 
    {-0.681718, -0.147621, 0.716567}, 
    {-0.442863, -0.238856, 0.864188}, 
    {-0.587785, -0.425325, 0.688191}, 
    {-0.309017, -0.500000, 0.809017}, 
    {-0.147621, -0.716567, 0.681718}, 
    {-0.425325, -0.688191, 0.587785}, 
    {-0.162460, -0.262866, 0.951056}, 
    {0.442863, -0.238856, 0.864188}, 
    {0.162460, -0.262866, 0.951056}, 
    {0.309017, -0.500000, 0.809017}, 
    {0.147621, -0.716567, 0.681718}, 
    {0.000000, -0.525731, 0.850651}, 
    {0.425325, -0.688191, 0.587785}, 
    {0.587785, -0.425325, 0.688191}, 
    {0.688191, -0.587785, 0.425325}, 
    {-0.955423, 0.295242, 0.000000}, 
    {-0.951056, 0.162460, 0.262866}, 
    {-1.000000, 0.000000, 0.000000}, 
    {-0.850651, 0.000000, 0.525731}, 
    {-0.955423, -0.295242, 0.000000}, 
    {-0.951056, -0.162460, 0.262866}, 
    {-0.864188, 0.442863, -0.238856}, 
    {-0.951056, 0.162460, -0.262866}, 
    {-0.809017, 0.309017, -0.500000}, 
    {-0.864188, -0.442863, -0.238856}, 
    {-0.951056, -0.162460, -0.262866}, 
    {-0.809017, -0.309017, -0.500000}, 
    {-0.681718, 0.147621, -0.716567}, 
    {-0.681718, -0.147621, -0.716567}, 
    {-0.850651, 0.000000, -0.525731}, 
    {-0.688191, 0.587785, -0.425325}, 
    {-0.587785, 0.425325, -0.688191}, 
    {-0.425325, 0.688191, -0.587785}, 
    {-0.425325, -0.688191, -0.587785}, 
    {-0.587785, -0.425325, -0.688191}, 
    {-0.688191, -0.587785, -0.425325}, 
}