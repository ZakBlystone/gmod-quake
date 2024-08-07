module("quake2", package.seeall)

model_cache = model_cache or {}
model_meta = model_meta or {}

--model_cache = {}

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

MD2.Triangle = Struct({
    INT16.index_xyz[3],
    INT16.index_st[3],
})

MD2.TriVertex = Struct({
    UINT8.v[3],
    UINT8.lightnormalindex,
})

MD2.AliasFrame = Struct({
    FLOAT.scale[3],
    FLOAT.translate[3],
    CHAR.name[16],
})

MD2.Model = Struct({
    CHAR.ident[4],
    INT32.version,

    INT32.skinwidth,
    INT32.skinheight,
    INT32.framesize,

    INT32.num_skins,
    INT32.num_xyz,
    INT32.num_st,
    INT32.num_tris,
    INT32.num_glcmds,
    INT32.num_frames,

    INT32.ofs_skins,
    INT32.ofs_st,
    INT32.ofs_tris,
    INT32.ofs_frames,
    INT32.ofs_glcmds,
    INT32.ofs_end,
})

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

    function meta:Draw( pos, angles, skin_num, old_frame, frame, frac, color, shell )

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
        local ff0 = self.frames[f0]
        local ff1 = self.frames[f1]
        local tris, st = self.tris, self.st

        if ff0 == nil or ff1 == nil then print("Frame index out of bounds") return end

        rmatrix:Identity()
        rmatrix:SetTranslation(pos)
        rmatrix:SetAngles(angles)

        --render.SetLightingOrigin( pos )
        cam.PushModelMatrix(rmatrix)

        local lverts = LERP_VERTS
        local lnormals = LERP_NORMALS
        local vl0, vl1 = ff0.verts, ff1.verts
        local nl0, nl1 = ff0.normals, ff1.normals
        for i=1, self.num_verts do
            Lerp( vl0[i], vl1[i], frac, lverts[i] )
            Lerp( nl0[i], nl1[i], frac, lnormals[i] )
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
        
        local b,e = pcall(function()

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

        end)

        mesh.End()

        if unfilter then
            render.PopFilterMag()
            render.PopFilterMin()
        end

        cam.PopModelMatrix()

        if not b then print(e) end

    end

end

function MD2_Load( path, model_scale, skip_tris )

    if model_cache[path] then return model_cache[path] end

    local s = SysTime()

    local stream, base, size = PAK_Open( path )
    local model = {}

    local head = MD2.Model.read(stream)
    if head.ident ~= "IDP2" then 
        error(path .. ": Not a valid MD2 file.") end
    if head.version ~= 8 then 
        error(path .. ": MD2 file not correct version.") end
    if head.skinheight > MAX_LBM_HEIGHT then 
        error(path .. ": MD2 has a skin taller than " .. MAX_LBM_HEIGHT) end
    if head.num_xyz <= 0 then
        error(path .. ": MD2 has no vertices.") end
    if head.num_xyz > MAX_VERTS then
        error(path .. ": MD2 has too many vertices.") end
    if head.num_st <= 0 then
        error(path .. ": MD2 has no st vertices.") end
    if head.num_tris <= 0 then
        error(path .. ": MD2 has no st triangles.") end
    if head.num_frames <= 0 then
        error(path .. ": MD2 has no frames.") end

    model.skip_faces = {}
    model.st = {}
    model.tris = {}
    model.frames = {}
    model.skinwidth = head.skinwidth
    model.skinheight = head.skinheight
    model.num_verts = head.num_xyz
    model.num_tris = head.num_tris
    model.num_frames = head.num_frames
    model.num_skins = head.num_skins
    model.path = path
    --PrintTable(head)

    local minx, miny, minz = 9999,9999,9999
    local maxx, maxy, maxz = -9999,-9999,-9999
    local texcoords = {}

    stream:Seek( base + head.ofs_st )
    for i=1, head.num_st do
        local s,t = stream:ReadShort(), stream:ReadShort()
        s = (s / model.skinwidth)
        t = (t / model.skinheight)
        texcoords[i] = {s,t}
    end

    stream:Seek( base + head.ofs_tris )
    for i=1, head.num_tris do
        local should_skip = false
        if skip_tris then
            for _,v in ipairs(skip_tris) do
                if i >= v.first and i <= v.last then
                    should_skip = true
                end
            end
        end

        local v = {stream:ReadShort(), stream:ReadShort(), stream:ReadShort()}
        local st = {stream:ReadShort(), stream:ReadShort(), stream:ReadShort()}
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

    local tobyte = string.byte
    local min, max = math.min, math.max
    stream:Seek( base + head.ofs_frames )
    for i=1, head.num_frames do
        local frame = MD2.AliasFrame.read( stream )
        model.frames[i] = frame
        frame.verts = {}
        frame.normals = {}

        local fminx, fminy, fminz = 9999,9999,9999
        local fmaxx, fmaxy, fmaxz = -9999,-9999,-9999

        local data = stream:Read(head.num_xyz * 4)
        local idx = 1
        for j=1, head.num_xyz*4, 4 do
            local x,y,z = 
                tobyte(data[j]) * frame.scale[1] + frame.translate[1], 
                tobyte(data[j+1]) * frame.scale[2] + frame.translate[2], 
                tobyte(data[j+2]) * frame.scale[3] + frame.translate[3]

            x = x * (model_scale or QUAKE2_SCALE)
            y = y * (model_scale or QUAKE2_SCALE)
            z = z * (model_scale or QUAKE2_SCALE)

            fminx, fminy, fminz = min(x, fminx), min(y, fminy), min(z, fminz)
            fmaxx, fmaxy, fmaxz = max(x, fmaxx), max(y, fmaxy), max(z, fmaxz)
            local v = Vector(x,y,z)
            local n = VERTEX_NORMALS[ tobyte(data[j+3]) + 1 ]
            frame.verts[idx] = v
            frame.normals[idx] = n
            idx = idx + 1
        end

        minx, miny, minz = min(minx, fminx), min(miny, fminy), min(minz, fminz)
        maxx, maxy, maxz = max(maxx, fmaxx), max(maxy, fmaxy), max(maxz, fmaxz)

        frame.mins = Vector(fminx, fminy, fminz)
        frame.maxs = Vector(fmaxx, fmaxy, fmaxz)
    end

    model.mins = Vector(minx, miny, minz)
    model.maxs = Vector(maxx, maxy, maxz)
    model.skins = {}

    stream:Seek( base + head.ofs_skins )
    for i=1, head.num_skins do
        model.skins[#model.skins+1] = 
        util.TruncateNull(stream:Read(MAX_SKINNAME)):gsub("%.pcx","")
    end

    model = setmetatable(model, meta)

    stream:Close()
	model_cache[path] = model
    
    print("Loaded " .. path .. " in " .. (SysTime() - s) * 1000 .. "ms")

    return model

end

VERTEX_NORMALS = {
    Vector(-0.525731, 0.000000, 0.850651), 
    Vector(-0.442863, 0.238856, 0.864188), 
    Vector(-0.295242, 0.000000, 0.955423), 
    Vector(-0.309017, 0.500000, 0.809017), 
    Vector(-0.162460, 0.262866, 0.951056), 
    Vector(0.000000, 0.000000, 1.000000), 
    Vector(0.000000, 0.850651, 0.525731), 
    Vector(-0.147621, 0.716567, 0.681718), 
    Vector(0.147621, 0.716567, 0.681718), 
    Vector(0.000000, 0.525731, 0.850651), 
    Vector(0.309017, 0.500000, 0.809017), 
    Vector(0.525731, 0.000000, 0.850651), 
    Vector(0.295242, 0.000000, 0.955423), 
    Vector(0.442863, 0.238856, 0.864188), 
    Vector(0.162460, 0.262866, 0.951056), 
    Vector(-0.681718, 0.147621, 0.716567), 
    Vector(-0.809017, 0.309017, 0.500000), 
    Vector(-0.587785, 0.425325, 0.688191), 
    Vector(-0.850651, 0.525731, 0.000000), 
    Vector(-0.864188, 0.442863, 0.238856), 
    Vector(-0.716567, 0.681718, 0.147621), 
    Vector(-0.688191, 0.587785, 0.425325), 
    Vector(-0.500000, 0.809017, 0.309017), 
    Vector(-0.238856, 0.864188, 0.442863), 
    Vector(-0.425325, 0.688191, 0.587785), 
    Vector(-0.716567, 0.681718, -0.147621), 
    Vector(-0.500000, 0.809017, -0.309017), 
    Vector(-0.525731, 0.850651, 0.000000), 
    Vector(0.000000, 0.850651, -0.525731), 
    Vector(-0.238856, 0.864188, -0.442863), 
    Vector(0.000000, 0.955423, -0.295242), 
    Vector(-0.262866, 0.951056, -0.162460), 
    Vector(0.000000, 1.000000, 0.000000), 
    Vector(0.000000, 0.955423, 0.295242), 
    Vector(-0.262866, 0.951056, 0.162460), 
    Vector(0.238856, 0.864188, 0.442863), 
    Vector(0.262866, 0.951056, 0.162460), 
    Vector(0.500000, 0.809017, 0.309017), 
    Vector(0.238856, 0.864188, -0.442863), 
    Vector(0.262866, 0.951056, -0.162460), 
    Vector(0.500000, 0.809017, -0.309017), 
    Vector(0.850651, 0.525731, 0.000000), 
    Vector(0.716567, 0.681718, 0.147621), 
    Vector(0.716567, 0.681718, -0.147621), 
    Vector(0.525731, 0.850651, 0.000000), 
    Vector(0.425325, 0.688191, 0.587785), 
    Vector(0.864188, 0.442863, 0.238856), 
    Vector(0.688191, 0.587785, 0.425325), 
    Vector(0.809017, 0.309017, 0.500000), 
    Vector(0.681718, 0.147621, 0.716567), 
    Vector(0.587785, 0.425325, 0.688191), 
    Vector(0.955423, 0.295242, 0.000000), 
    Vector(1.000000, 0.000000, 0.000000), 
    Vector(0.951056, 0.162460, 0.262866), 
    Vector(0.850651, -0.525731, 0.000000), 
    Vector(0.955423, -0.295242, 0.000000), 
    Vector(0.864188, -0.442863, 0.238856), 
    Vector(0.951056, -0.162460, 0.262866), 
    Vector(0.809017, -0.309017, 0.500000), 
    Vector(0.681718, -0.147621, 0.716567), 
    Vector(0.850651, 0.000000, 0.525731), 
    Vector(0.864188, 0.442863, -0.238856), 
    Vector(0.809017, 0.309017, -0.500000), 
    Vector(0.951056, 0.162460, -0.262866), 
    Vector(0.525731, 0.000000, -0.850651), 
    Vector(0.681718, 0.147621, -0.716567), 
    Vector(0.681718, -0.147621, -0.716567), 
    Vector(0.850651, 0.000000, -0.525731), 
    Vector(0.809017, -0.309017, -0.500000), 
    Vector(0.864188, -0.442863, -0.238856), 
    Vector(0.951056, -0.162460, -0.262866), 
    Vector(0.147621, 0.716567, -0.681718), 
    Vector(0.309017, 0.500000, -0.809017), 
    Vector(0.425325, 0.688191, -0.587785), 
    Vector(0.442863, 0.238856, -0.864188), 
    Vector(0.587785, 0.425325, -0.688191), 
    Vector(0.688191, 0.587785, -0.425325), 
    Vector(-0.147621, 0.716567, -0.681718), 
    Vector(-0.309017, 0.500000, -0.809017), 
    Vector(0.000000, 0.525731, -0.850651), 
    Vector(-0.525731, 0.000000, -0.850651), 
    Vector(-0.442863, 0.238856, -0.864188), 
    Vector(-0.295242, 0.000000, -0.955423), 
    Vector(-0.162460, 0.262866, -0.951056), 
    Vector(0.000000, 0.000000, -1.000000), 
    Vector(0.295242, 0.000000, -0.955423), 
    Vector(0.162460, 0.262866, -0.951056), 
    Vector(-0.442863, -0.238856, -0.864188), 
    Vector(-0.309017, -0.500000, -0.809017), 
    Vector(-0.162460, -0.262866, -0.951056), 
    Vector(0.000000, -0.850651, -0.525731), 
    Vector(-0.147621, -0.716567, -0.681718), 
    Vector(0.147621, -0.716567, -0.681718), 
    Vector(0.000000, -0.525731, -0.850651), 
    Vector(0.309017, -0.500000, -0.809017), 
    Vector(0.442863, -0.238856, -0.864188), 
    Vector(0.162460, -0.262866, -0.951056), 
    Vector(0.238856, -0.864188, -0.442863), 
    Vector(0.500000, -0.809017, -0.309017), 
    Vector(0.425325, -0.688191, -0.587785), 
    Vector(0.716567, -0.681718, -0.147621), 
    Vector(0.688191, -0.587785, -0.425325), 
    Vector(0.587785, -0.425325, -0.688191), 
    Vector(0.000000, -0.955423, -0.295242), 
    Vector(0.000000, -1.000000, 0.000000), 
    Vector(0.262866, -0.951056, -0.162460), 
    Vector(0.000000, -0.850651, 0.525731), 
    Vector(0.000000, -0.955423, 0.295242), 
    Vector(0.238856, -0.864188, 0.442863), 
    Vector(0.262866, -0.951056, 0.162460), 
    Vector(0.500000, -0.809017, 0.309017), 
    Vector(0.716567, -0.681718, 0.147621), 
    Vector(0.525731, -0.850651, 0.000000), 
    Vector(-0.238856, -0.864188, -0.442863), 
    Vector(-0.500000, -0.809017, -0.309017), 
    Vector(-0.262866, -0.951056, -0.162460), 
    Vector(-0.850651, -0.525731, 0.000000), 
    Vector(-0.716567, -0.681718, -0.147621), 
    Vector(-0.716567, -0.681718, 0.147621), 
    Vector(-0.525731, -0.850651, 0.000000), 
    Vector(-0.500000, -0.809017, 0.309017), 
    Vector(-0.238856, -0.864188, 0.442863), 
    Vector(-0.262866, -0.951056, 0.162460), 
    Vector(-0.864188, -0.442863, 0.238856), 
    Vector(-0.809017, -0.309017, 0.500000), 
    Vector(-0.688191, -0.587785, 0.425325), 
    Vector(-0.681718, -0.147621, 0.716567), 
    Vector(-0.442863, -0.238856, 0.864188), 
    Vector(-0.587785, -0.425325, 0.688191), 
    Vector(-0.309017, -0.500000, 0.809017), 
    Vector(-0.147621, -0.716567, 0.681718), 
    Vector(-0.425325, -0.688191, 0.587785), 
    Vector(-0.162460, -0.262866, 0.951056), 
    Vector(0.442863, -0.238856, 0.864188), 
    Vector(0.162460, -0.262866, 0.951056), 
    Vector(0.309017, -0.500000, 0.809017), 
    Vector(0.147621, -0.716567, 0.681718), 
    Vector(0.000000, -0.525731, 0.850651), 
    Vector(0.425325, -0.688191, 0.587785), 
    Vector(0.587785, -0.425325, 0.688191), 
    Vector(0.688191, -0.587785, 0.425325), 
    Vector(-0.955423, 0.295242, 0.000000), 
    Vector(-0.951056, 0.162460, 0.262866), 
    Vector(-1.000000, 0.000000, 0.000000), 
    Vector(-0.850651, 0.000000, 0.525731), 
    Vector(-0.955423, -0.295242, 0.000000), 
    Vector(-0.951056, -0.162460, 0.262866), 
    Vector(-0.864188, 0.442863, -0.238856), 
    Vector(-0.951056, 0.162460, -0.262866), 
    Vector(-0.809017, 0.309017, -0.500000), 
    Vector(-0.864188, -0.442863, -0.238856), 
    Vector(-0.951056, -0.162460, -0.262866), 
    Vector(-0.809017, -0.309017, -0.500000), 
    Vector(-0.681718, 0.147621, -0.716567), 
    Vector(-0.681718, -0.147621, -0.716567), 
    Vector(-0.850651, 0.000000, -0.525731), 
    Vector(-0.688191, 0.587785, -0.425325), 
    Vector(-0.587785, 0.425325, -0.688191), 
    Vector(-0.425325, 0.688191, -0.587785), 
    Vector(-0.425325, -0.688191, -0.587785), 
    Vector(-0.587785, -0.425325, -0.688191), 
    Vector(-0.688191, -0.587785, -0.425325), 
}