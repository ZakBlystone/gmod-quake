module("quake2", package.seeall)

sp2_cache = {}
sp2_meta = sp2_meta or {}

----------------
-- SP2 LOADER --
----------------
SP2 = {}

SP2.Header = Struct({
    INT32.ident,
    INT32.version,
    INT32.numframes,
})

SP2.Frame = Struct({
    INT32.width,
    INT32.height,
    INT32.origin_x,
    INT32.origin_y,
    CHAR.name[64],
})

local meta = sp2_meta 
meta.__index = meta

if CLIENT then

    local __vtab = FindMetaTable("Vector")
    local __vset = __vtab.Set
    local __vadd = __vtab.Add
    local __vsub = __vtab.Sub
    local __vdot = __vtab.Dot
    local __vmul = __vtab.Mul
    local __vlen = __vtab.Length
    local __vlensqr = __vtab.LengthSqr
    local __vdistsqr = __vtab.DistToSqr
    local __vnorm = __vtab.Normalize
    local __vunpack = __vtab.Unpack
    local __vsetunpacked = __vtab.SetUnpacked
    
    local __mtab = FindMetaTable("VMatrix")
    local __msetforward = __mtab.SetForward
    local __msetright = __mtab.SetRight
    local __msetup = __mtab.SetUp
    local __msettranslation = __mtab.SetTranslation
    local __msetscale = __mtab.SetScale
    local __mrotate = __mtab.Rotate
    
    local __atab = FindMetaTable("Angle")
    local __asetunpacked = __atab.SetUnpacked

    local sprite_mtx = Matrix()
    
    local base_verts = {
        { pos = Vector(-0.5,-0.5,0), u = 0, v = 0 },
        { pos = Vector(0.5,0.5,0), u = 1, v = 1 },
        { pos = Vector(0.5,-0.5,0), u = 1, v = 0 },
    
        { pos = Vector(-0.5,-0.5,0), u = 0, v = 0 },
        { pos = Vector(-0.5,0.5,0), u = 0, v = 1 },
        { pos = Vector(0.5,0.5,0), u = 1, v = 1 },
    }
    
    for _,v in ipairs(base_verts) do
        v.normal = Vector(0,0,1)
        v.binormal = Vector(1,0,0)
        v.tangent = Vector(0,1,0)
        v.userdata = {1,0,0,1}
    end
    
    local cam_forward = Vector()
    local cam_right = Vector()
    local spr_scale = Vector()
    local rot_ang = Angle()
    local function ComputeSpriteMtx(mtx, pos, rot, size, cam_pos, cam_up)
        __vset(cam_forward, pos)
        __vsub(cam_forward, cam_pos)
        __vnorm(cam_forward)
    
        local a1,a2,a3 = __vunpack(cam_forward)
        local b1,b2,b3 = __vunpack(cam_up)
        __vsetunpacked(cam_right,
            a2 * b3 - a3 * b2,
            a3 * b1 - a1 * b3,
            a1 * b2 - a2 * b1
        )
    
        __vsetunpacked(spr_scale, size,size,size)
    
        __asetunpacked(rot_ang, 0, rot, 0)
        __msettranslation(mtx, pos)
        __msetforward(mtx, cam_up)
        __msetright(mtx, cam_right)
        __msetup(mtx, cam_forward)
        __mrotate(mtx, rot_ang)
        __msetscale(mtx, spr_scale)
    end

    local def_color = Color(255,255,255)
    function meta:Draw( pos, angles, skin_num, old_frame, frame, frac, color, shell )

        local num = 1 + (frame % #self.frames)
        local frame = self.frames[num]
        if frame == nil or not frame.mesh then return end

        local cam_pos = EyePos()
        local cam_up = -EyeAngles():Up()

        render.SetMaterial( self.material )
        ComputeSpriteMtx(sprite_mtx, pos, 90, frame.width, cam_pos, cam_up)
        cam.PushModelMatrix(sprite_mtx)
        frame.mesh:Draw()
        cam.PopModelMatrix()

    end

    function SP2_Load( path )

        if sp2_cache[path] then return sp2_cache[path] end

        print("LOADING SP2: " .. tostring(path))

        local stream, base, size = FS_Open( path )
        if not stream then error(path .. ": does not exist") end

        local sprite = {}

        local head = SP2.Header.read(stream)
        if head.version ~= 2 then 
            error(path .. ": Not a valid SP2 file.") end
        if head.numframes > MAX_MD2SKINS then 
            error(path .. ": Has too many frames.") end

        sprite.frames = {}
        sprite.mins = Vector(-2,-2,-2)
        sprite.maxs = Vector(-2,-2,-2)
        sprite.material = PCX_GetUnlitMaterial("q2_pics")

        for i=1, head.numframes do
            local frame = SP2.Frame.read(stream)
            sprite.frames[#sprite.frames+1] = frame

            frame.coords = {
                PCX_AtlasCoords( "q2_pics", frame.name:gsub("%.pcx", "") )
            }

            local m = Mesh()
            local verts = table.Copy(base_verts)
            for _,v in ipairs(verts) do
                v.u = (frame.coords[1] * v.u) + (frame.coords[3] * (1-v.u))
                v.v = (frame.coords[2] * v.v) + (frame.coords[4] * (1-v.v))
            end
            m:BuildFromTriangles(verts)

            frame.mesh = m

        end

        sprite = setmetatable(sprite, meta)

        --PrintTable(sprite)

        stream:Close()
        sp2_cache[path] = sprite

        return sprite

    end

end