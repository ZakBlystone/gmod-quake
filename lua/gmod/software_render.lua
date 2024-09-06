module("gmod", package.seeall)

if true then return end

if SERVER then return end

-- build the source-engine perspective matrix
local function build_perspective( near, far, fov, width, height, mtx )

	local aspect = (width / height)
	local wscale = 1 / (math.tan( fov * math.pi / 360 ) * aspect * 0.75)
	local hscale = aspect * wscale

    mtx:SetUnpacked(
        wscale, 0, 0, 0,
        0, hscale, 0, 0,
        0, 0, far / (near - far), near * far / (near - far),
        0, 0, -1, 0
    )
	return m

end

local path = "models/items/healing/large/"
path = "models/weapons/g_shotg2/"
path = "models/monsters/gunner/"
local md2 = quake2.MD2_Load( path .. "tris.md2", 1 )
local pcx = quake2.PCX_Load( path .. "skin.pcx")
local frame = quake2.MD2_LoadFrame( md2, 1 )
local tris, st = md2.tris, md2.st
local width, height = 128, 256
local pix = util.AllocTex(width, height)
local pdepth = {}
local pal = quake2.PCX_GetPalette()
local abs = math.abs
local min, max = math.min, math.max
local floor, ceil = math.floor, math.ceil
local round = math.Round
local tnear = 10
local tfar = 10000
local tverts = {}

local function wcleardepth(d)
    d = d or 0
    for i=0, width * height do pdepth[i] = d end
end
wcleardepth()

local torient_x = Matrix({
    {0,0,1,0},
    {-1,0,0,0},
    {0,1,0,0},
    {0,0,0,1},
})

local tscale = 1 / math.tan(math.rad(90 * 0.5))
local tperspective = Matrix()
local tcamera = Matrix()
local tfinal = Matrix()
build_perspective(tnear, tfar, 90, width, height, tperspective)

for i=1, quake2.MAX_VERTS do tverts[i] = {0,0,0} end

local function transform_verts()

    local tang = Angle(0,CurTime() * 90,0)
    tcamera:Identity()
    tcamera:SetAngles( tang )
    tcamera:SetTranslation( tang:Forward() * -70 + Vector(0,0,10) )
    tcamera:Mul(torient_x)
    tcamera:Invert()

    tfinal:Identity()
    tfinal:Mul(tperspective)
    tfinal:Mul(tcamera)

    local m00, m01, m02, m03, 
        m10, m11, m12, m13,
        m20, m21, m22, m23,
        m30, m31, m32, m33 = tfinal:Unpack()

    for i=1, #frame.verts do
        local x,y,z = unpack(frame.verts[i])

        local tx = m00 * x + m01 * y + m02 * z + m03
        local ty = m10 * x + m11 * y + m12 * z + m13
        local tz = m20 * x + m21 * y + m22 * z + m23
        local tw = m30 * x + m31 * y + m32 * z + m33
        local iw = 1/tw

        tverts[i][1] = ((tx * iw) * width + width) / 2
        tverts[i][2] = ((ty * iw) * height + height) / 2
        tverts[i][3] = tz * iw
        tverts[i][4] = iw
    end

end

local function tedge(a,b,c)

    return (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])

end

local function wpx(px,py,pz,r,g,b,a)

    local d = pdepth[py * width + px]
    if d > pz then return end
    pix[py * width + px] = util.PackPix(r,g,b,a)
    pdepth[py * width + px] = pz

end

local function wline(x0,y0,x1,y1,r,g,b,a)

    x0 = math.Round(x0)
    y0 = math.Round(y0)
    x1 = math.Round(x1)
    y1 = math.Round(y1)

    x0 = min(max(x0, 0), width-1)
    y0 = min(max(y0, 0), height-1)
    x1 = min(max(x1, 0), width-1)
    y1 = min(max(y1, 0), height-1)

    local dx = abs( x1 - x0 )
    local dy = abs( y1 - y0 ) * -1
    local sx = x0 < x1 and 1 or -1
    local sy = y0 < y1 and 1 or -1
    local e = dx + dy

    for i=1, 1000 do

        wpx(x0,y0,2,r,g,b,a)
        if x0 == x1 and y0 == y1 then return end
        local e2 = 2 * e
        if e2 > dy then
            e = e + dy
            x0 = x0 + sx
        end
        if e2 < dx then
            e = e + dx
            y0 = y0 + sy
        end

    end

end

local rt_softrender_buffer = irt.New("q2_softrender", width, height)
:EnablePointSample(true)
:EnableDepth(false)
:SetAlphaBits(8)

hook.Add("HUDPaint", "softrender_test", function()

    wcleardepth(-1)
    for py = 0, height-1 do
        for px = 0, width-1 do
            wpx(px,py,-1,255*px/width,255*py/height,255,255)
        end
    end

    transform_verts()
    local p = {0,0}
    local pcx_index = quake2.PCX_Index
    local pix_unpack = util.UnpackPix
    for k,t in ipairs(tris) do

        local v0, v1, v2 = tverts[t.v[1]], tverts[t.v[3]], tverts[t.v[2]]
        local abc = tedge(v0, v1, v2)
        if abc <= 0 then continue end
        abc = 1/abc

        local st = t.st
        local r0,r1,r2 = v0[4], v1[4], v2[4]
        local d0,d1,d2 = v0[3], v1[3], v2[3]
        local s0,t0 = st[1]*r0, st[2]*r0
        local s1,t1 = st[5]*r1, st[6]*r1
        local s2,t2 = st[3]*r2, st[4]*r2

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
                local s = r * (s0 * wa + s1 * wb + s2 * wc)
                local t = r * (t0 * wa + t1 * wb + t2 * wc)
                local d = (d0 * wa + d1 * wb + d2 * wc)

                s = round(s * pcx.width)
                t = round(t * pcx.height)

                local tex = pcx_index( pcx, s, t )
                local pr,pg,pb,pa = pix_unpack( pal[tex+1] )

                wpx(px,py,d,pr,pg,pb,255)
            end
        end

        --wline(v0[1],v0[2],v1[1],v1[2],0,255,255,255)
        --wline(v1[1],v1[2],v2[1],v2[2],0,255,255,255)
        --wline(v2[1],v2[2],v0[1],v0[2],0,255,255,255)

    end

    render.PushRenderTarget(rt_softrender_buffer:GetTarget())
    cam.Start2D()
    util.DrawPixels(pix,0,0,width,height)
    cam.End2D()
    render.PopRenderTarget()

    surface.SetDrawColor(255,255,255,255)
    surface.SetMaterial( rt_softrender_buffer:GetUnlitMaterial() )
    surface.DrawTexturedRect(320,50,width*3,height*3)

end)