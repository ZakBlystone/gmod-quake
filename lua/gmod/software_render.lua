module("gmod", package.seeall)

--if true then return end

local abs = math.abs
local min, max = math.min, math.max
local floor, ceil = math.floor, math.ceil
local round = math.Round
local pow = math.pow

local meta = {}

-- build the source-engine perspective matrix
local function build_perspective( near, far, fov, width, height, mtx )

	local aspect = (width / height)
	local wscale = 1 / (math.tan( fov * math.pi / 360 ) * aspect * 0.75)
	local hscale = aspect * wscale

    mtx:SetUnpacked(
        wscale, 0, 0, 0,
        0, hscale, 0, 0,
        0, 0, -far / (far - near), -near * far / (far - near),
        0, 0, -1, 0
    )

	return mtx

end

-- triangle edge function
local function tedge(a,b,c)

    return (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])

end

-- geometry buffers
local meta = {}
meta.__index = meta

function meta:Init( num_verts, num_indices )

    self.indices = {}
    self.normals = {}       -- indirect
    self.positions = {}     -- indirect
    self.texcoords0 = {}    -- direct
    self.texcoords1 = {}    -- direct
    self.material_ids = {}  -- direct
    self.num_verts = 0
    self.num_indices = 0
    self:Alloc( num_verts, num_indices )
    return self

end

function meta:Alloc( num_verts, num_indices )

    if num_verts and num_verts > self.num_verts then

        local pos = self.positions
        local nrm = self.normals
        for i=self.num_verts + 1, num_verts do
            pos[i] = {0,0,0}
            nrm[i] = {0,0,0}
        end

    end

    if num_indices and num_indices > self.num_indices then

        local ind = self.indices
        local mid = self.material_ids
        local tc0 = self.texcoords0
        local tc1 = self.texcoords1
        for i=self.num_indices + 1, num_indices do 
            ind[i] = 0
            mid[i] = 0
            tc0[i] = {0,0}
            tc1[i] = {0,0}
        end

    end

    self.num_verts = num_verts or 0
    self.num_indices = num_indices or 0

end

function meta:StoreMD2( md2, material_id )

    local frame = quake2.MD2_LoadFrame( md2, 1 )
    local tris, st = md2.tris, md2.st
    local const_id = material_id or 1
    local qn = quake2.VERTEX_NORMALS

    self:Alloc( #frame.verts, #tris * 3 )
    local ind = self.indices
    local mid = self.material_ids
    local tc0 = self.texcoords0
    local pos = self.positions
    local nrm = self.normals
    for i=0, (#tris - 1) * 3, 3 do

        local t = tris[(i/3)+1]
        local v, st = t.v, t.st
        ind[i+1], ind[i+2], ind[i+3] = v[1], v[2], v[3]
        mid[i+1], mid[i+2], mid[i+3] = const_id, const_id, const_id
        tc0[i+1][1], tc0[i+1][2] = st[1],st[2]
        tc0[i+2][1], tc0[i+2][2] = st[3],st[4]
        tc0[i+3][1], tc0[i+3][2] = st[5],st[6]

    end
    for i=1, #frame.verts do

        pos[i][1], pos[i][2], pos[i][3] = unpack(frame.verts[i])
        nrm[i][1], nrm[i][2], nrm[i][3] = unpack(qn[frame.normals[i]])

    end

    return self

end

function NewGeoBuffer( num_verts, num_indices )

    return setmetatable({}, meta):Init( num_verts, num_indices )

end

-- software renderer
local meta = {}
meta.__index = meta

function meta:Init( width, height )

    self.m_model = Matrix()
    self.m_projection = Matrix()
    self.m_camera = Matrix()
    self.m_final = Matrix()
    self.verts = {}
    self.normals = {}
    self.materials = {}
    self.num_verts = 0
    self.dirty_mtx = true
    self.width, self.height = width, height
    self.pix = util.AllocTex(width, height)
    self.depth = util.AllocTex(width, height)

    local pix = self.pix
    local pdepth = self.depth
    local pack = util.PackPix
    self.write = function(px,py,pz,r,g,b,a)

        local d = pdepth[py * width + px]
        if d > pz then return end
        pix[py * width + px] = pack(r,g,b,a)
        pdepth[py * width + px] = pz

    end

    return self

end

function meta:SetMaterial( id, material_func )

    self.materials[id] = material_func

end

function meta:SetupPerspective( near, far, fov )

    local w,h = self.width, self.height
    build_perspective(near, far, fov, w, h, self.m_projection)
    self.dirty_mtx = true
    return self

end

local torient_x = Matrix({
    {0,0,1,0},
    {-1,0,0,0},
    {0,1,0,0},
    {0,0,0,1},
})

function meta:SetupModel( position, angles, scale )

    self.m_model:Identity()
    if position then self.m_model:SetTranslation( position ) end
    if angles then self.m_model:SetAngles( angles ) end
    if scale then self.m_model:SetScale( scale ) end
    self.dirty_mtx = true
    return self

end

function meta:SetupCamera( position, angles )

    self.m_camera:Identity()
    self.m_camera:SetAngles( angles )
    self.m_camera:SetTranslation( position )
    self.m_camera:Mul( torient_x )
    self.m_camera:Invert()
    self.dirty_mtx = true
    return self

end

function meta:ComputeMatrices()

    if self.dirty_mtx then
        self.m_final:Identity()
        self.m_final:Mul(self.m_projection)
        self.m_final:Mul(self.m_camera)
        self.m_final:Mul(self.m_model)
        self.dirty_mtx = false
    end
    return self

end

function meta:ClearColor( r,g,b,a )

    local col = util.PackPix(r,g,b,a)
    local pix = self.pix
    for i=0, self.width * self.height do pix[i] = col end

end

function meta:ClearDepth( depth )

    depth = depth or -1
    local pdepth = self.depth
    for i=0, self.width * self.height do pdepth[i] = depth end

end

function meta:Blit( x,y )

    util.DrawPixels(self.pix, x or 0, y or 0, self.width, self.height)

end

local dbg = {}

function meta:DrawModel( geo )

    self:ComputeMatrices()

    -- allocate transformed vertices
    local vtx = self.verts
    local nrm = self.normals
    if self.num_verts < geo.num_verts then
        for i=self.num_verts + 1, geo.num_verts do
            vtx[i] = {0,0,0,0}
            nrm[i] = {0,0,0}
        end
    end

    -- transform normals to view-space
    local m00, m01, m02, m03, 
        m10, m11, m12, m13,
        m20, m21, m22, m23,
        m30, m31, m32, m33 = self.m_camera:Unpack()

    local in_normals = geo.normals
    for i=1, geo.num_verts do

        local nx,ny,nz = unpack(in_normals[i])
        nrm[i][1] = m00 * nx + m01 * ny + m02 * nz
        nrm[i][2] = m10 * nx + m11 * ny + m12 * nz
        nrm[i][3] = m20 * nx + m21 * ny + m22 * nz

    end

    -- transform vertices to screen
    local m00, m01, m02, m03, 
        m10, m11, m12, m13,
        m20, m21, m22, m23,
        m30, m31, m32, m33 = self.m_final:Unpack()

    local width, height = self.width, self.height
    local in_positions = geo.positions
    for i=1, geo.num_verts do

        local x,y,z = unpack(in_positions[i])

        local tx = m00 * x + m01 * y + m02 * z + m03
        local ty = m10 * x + m11 * y + m12 * z + m13
        local tz = m20 * x + m21 * y + m22 * z + m23
        local tw = m30 * x + m31 * y + m32 * z + m33
        local iw = 1/tw

        vtx[i][1] = ((-tx * iw) * width + width) / 2
        vtx[i][2] = ((ty * iw) * height + height) / 2
        vtx[i][3] = tz * iw
        vtx[i][4] = iw

        --dbg[i] = ("%0.2f, %0.2f, %0.6f"):format(-tx * iw, ty * iw, tz * iw)

    end

    -- draw triangles
    local p = {0,0}
    local pcx_index = quake2.PCX_Index
    local pix_unpack = util.UnpackPix
    local materials = self.materials
    local ind = geo.indices
    local mid = geo.material_ids
    local tc0 = geo.texcoords0
    local tc1 = geo.texcoords1
    local mtl_data = { s=0, t=0, d=0 }
    local write = self.write
    for i=1, #ind, 3 do

        local i0, i1, i2 = ind[i], ind[i+1], ind[i+2]
        local v0, v1, v2 = vtx[i0], vtx[i1], vtx[i2]
        local abc = tedge(v0, v1, v2)
        if abc <= 0 then continue end
        abc = 1/abc

        local n0, n1, n2 = nrm[i0], nrm[i1], nrm[i2]
        local st00, st01, st02 = tc0[i], tc0[i+1], tc0[i+2]
        local st10, st11, st12 = tc1[i], tc1[i+1], tc1[i+2]
        local r0,r1,r2 = v0[4], v1[4], v2[4]
        local d0,d1,d2 = v0[3], v1[3], v2[3]
        local s00,t00 = st00[1]*r0, st00[2]*r0
        local s01,t01 = st01[1]*r1, st01[2]*r1
        local s02,t02 = st02[1]*r2, st02[2]*r2
        local s10,t10 = st10[1]*r0, st10[2]*r0
        local s11,t11 = st11[1]*r1, st11[2]*r1
        local s12,t12 = st12[1]*r2, st12[2]*r2
        local nx0,nx1,nx2 = n0[1], n1[1], n2[1]
        local ny0,ny1,ny2 = n0[2], n1[2], n2[2]
        local nz0,nz1,nz2 = n0[3], n1[3], n2[3]
        local mtl = materials[mid[i]]

        local minx = max( floor( min(v0[1], v1[1], v2[1]) ), 0 )
        local miny = max( floor( min(v0[2], v1[2], v2[2]) ), 0 )
        local maxx = min( ceil( max(v0[1], v1[1], v2[1]) ), width - 1 )
        local maxy = min( ceil( max(v0[2], v1[2], v2[2]) ), height - 1 )

        for py = miny, maxy do
            for px = minx, maxx do
                p[1], p[2] = px, py
                local abp = tedge(v0, v1, p) if abp < 0 then continue end
                local bcp = tedge(v1, v2, p) if bcp < 0 then continue end
                local cap = tedge(v2, v0, p) if cap < 0 then continue end
                local wa = bcp * abc
                local wb = cap * abc
                local wc = abp * abc

                local r = 1 / (r0 * wa + r1 * wb + r2 * wc)
                local d = (d0 * wa + d1 * wb + d2 * wc)
                if d >= 2 or d < 1 then continue end

                mtl_data.depth = d
                mtl_data.s0 = r * (s00 * wa + s01 * wb + s02 * wc)
                mtl_data.t0 = r * (t00 * wa + t01 * wb + t02 * wc)
                mtl_data.s1 = r * (s10 * wa + s11 * wb + s12 * wc)
                mtl_data.t1 = r * (t10 * wa + t11 * wb + t12 * wc)
                mtl_data.nx = (nx0 * wa + nx1 * wb + nx2 * wc)
                mtl_data.ny = (ny0 * wa + ny1 * wb + ny2 * wc)
                mtl_data.nz = (nz0 * wa + nz1 * wb + nz2 * wc)

                local pr,pg,pb,pa = mtl( mtl_data )
                write(px,py,d,pr,pg,pb,pa)
            end
        end

    end

end

function NewSoftwareRenderer( width, height )

    return setmetatable({}, meta):Init( width, height )

end

function SMTL_BlendMult( a, b )

    local bdiv = 1/255
    return function(data)

        local r0,g0,b0,a0 = a(data)
        local r1,g1,b1,a1 = b(data)
        return r0*r1*bdiv, g0*g1*bdiv, b0*b1*bdiv, a0*a1*bdiv

    end

end

function SMTL_Normal()

    amb = amb or 0
    power = power or 1
    return function(data)

        local r = 127 + 127 * data.nx
        local g = 127 + 127 * data.ny
        local b = 127 + 127 * data.nz
        return r, g, b, 255

    end

end

function SMTL_ShadeTopDown( power, amb )

    amb = amb or 0
    power = power or 1
    return function(data)

        local shade = (data.ny + 1) * 0.5
        shade = max(pow(shade, power),amb) * 255
        return shade, shade, shade, 255

    end

end

function SMTL_PCX( pcx )

    local w,h = pcx.width, pcx.height
    local pcx_index = quake2.PCX_Index
    local pix_unpack = util.UnpackPix
    local pal = quake2.PCX_GetPalette()
    return function(data)

        local s,t = round(data.s0 * w), round(data.t0 * h)
        local r,g,b = pix_unpack(pal[pcx_index(pcx, s, t)+1] or 0)
        return r,g,b,255

    end

end

if SERVER then return end

if true then return end

local path = "models/items/healing/large/"
--path = "models/weapons/g_shotg2/"
path = "models/monsters/gunner/"
local md2 = quake2.MD2_Load( path .. "tris.md2", 1 )
local pcx = quake2.PCX_Load( md2.skins[1] .. ".pcx" )

local width, height = 128, 256
width, height = ScrW()/4, ScrH()/4
local rt_softrender_buffer = irt.New("q2_softrender", width, height)
:EnablePointSample(true)
:EnableDepth(false)
:SetAlphaBits(8)

local soft = NewSoftwareRenderer( width, height )
local geo = NewGeoBuffer():StoreMD2( md2 )

soft:SetupModel( Vector(0,0,0), Angle(0,0,0) )
soft:SetupPerspective(10, 100, 90)
soft:ClearDepth()
soft:SetMaterial(1,
    SMTL_BlendMult(
        SMTL_PCX(pcx),
        SMTL_ShadeTopDown(0.75, 0.2)
    )
)
soft:SetMaterial(1, SMTL_PCX(pcx))
--soft:SetMaterial(1, SMTL_Normal())

hook.Add("PostDrawOpaqueRenderables", "softrender_mark", function()

    render.DrawBox(Vector(0,0,0), Angle(0,0,0), Vector(0,-4,-4), Vector(100,4,4), Color(255,0,0))
    render.DrawBox(Vector(0,0,0), Angle(0,0,0), Vector(-4,0,-4), Vector(4,100,4), Color(0,255,0))
    render.DrawBox(Vector(0,0,0), Angle(0,0,0), Vector(-4,-4,0), Vector(4,4,100), Color(0,0,255))

end)

hook.Add("HUDPaint", "softrender_test", function()

    local dist = math.cos(CurTime() * 2) * 130
    local tang = Angle(0,CurTime() * 90,0)
    soft:SetupCamera( tang:Forward() * -70 + Vector(0,0,10), tang )
    soft:SetupCamera( EyePos(), EyeAngles() )
    soft:SetupModel( Vector(0,0,-md2.mins.z) )
    soft:ClearColor(45,60,50,0)
    soft:ClearDepth()
    soft:DrawModel( geo )
    --soft:SetupModel( Vector(0,100,-md2.mins.z) )
    --soft:DrawModel( geo )
    --soft:SetupModel( Vector(0,-100,-md2.mins.z) )
    --soft:DrawModel( geo )

    render.PushRenderTarget(rt_softrender_buffer:GetTarget())
    cam.Start2D()
    render.Clear(0,0,0,0)
    --util.DrawPixels(pix,0,0,width,height)
    soft:Blit()
    cam.End2D()
    render.PopRenderTarget()

    surface.SetDrawColor(255,255,255,255)
    surface.SetMaterial( rt_softrender_buffer:GetUnlitMaterial() )
    --surface.DrawTexturedRect(320,50,width*3,height*3)
    surface.DrawTexturedRect(0,0,ScrW(),ScrH())

    --[[local col = Color(0,255,180)
    for k,v in ipairs(dbg) do

        draw.SimpleText(tostring(v), "DermaDefault", 300, 200 + k * 10, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    end]]

end)