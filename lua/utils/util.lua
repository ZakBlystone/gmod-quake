module("util", package.seeall)

local band = bit.band
local bor = bit.bor
local lshift = bit.lshift
local rshift = bit.rshift

function TruncateNull(str)

    for i=1, #str do
        if str[i] == '\0' then
            str = str:sub(1, i-1)
            break
        end
    end
    return str

end

function IsPowerOfTwo(x)

    return band(x, (x-1)) == 0

end

function NextPowerOfTwo(x)

    x = x - 1
    x = bor( x, rshift(x, 1) )
    x = bor( x, rshift(x, 2) )
    x = bor( x, rshift(x, 4) )
    x = bor( x, rshift(x, 8) )
    x = bor( x, rshift(x, 16) )
    return x + 1

end

function UnpackPix(pixel)

    local r = band(pixel, 0xFF)
    local g = band(rshift(pixel, 8), 0xFF)
    local b = band(rshift(pixel, 16), 0xFF)
    local a = band(rshift(pixel, 24), 0xFF)
    return r,g,b,a

end

function PackPix(r,g,b,a)

    return lshift(a, 24) + lshift(b, 16) + lshift(g, 8) + r

end

local function IndexPixI(x, y, width, height)

    x = math.min(math.max(x, 0), width-1)
    y = math.min(math.max(y, 0), height-1)
    return 1 + (y * width + x)

end

local function IndexPix(pix, x, y, width, height)

    x = math.min(math.max(x, 0), width-1)
    y = math.min(math.max(y, 0), height-1)
    local k = 1 + (y * width + x)
    return pix[k]

end

function DownsampleX(pix, width, height)

    local out_pix = {}
    for y=0, height-1 do
        for x=0, (width/2)-1 do
            local r0,g0,b0,a0 = UnpackPix(IndexPix( pix, x*2, y, width, height ))
            local r1,g1,b1,a1 = UnpackPix(IndexPix( pix, 1+x*2, y, width, height ))
            out_pix[#out_pix+1] = PackPix((r0+r1)*.5,(g0+g1)*.5,(b0+b1)*.5,(a0+a1)*.5)
        end
    end
    return out_pix

end

function DownsampleY(pix, width, height)

    local out_pix = {}
    for y=0, (height/2)-1 do
        for x=0, width-1 do
            local r0,g0,b0,a0 = UnpackPix(IndexPix( pix, x, y*2, width, height ))
            local r1,g1,b1,a1 = UnpackPix(IndexPix( pix, x, 1+y*2, width, height ))
            out_pix[#out_pix+1] = PackPix((r0+r1)*.5,(g0+g1)*.5,(b0+b1)*.5,(a0+a1)*.5)
        end
    end
    return out_pix

end

function Downsample(pix, width, height)

    local out_pix = {}
    for y=0, (height/2)-1 do
        for x=0, (width/2)-1 do
            local r0,g0,b0,a0 = UnpackPix(IndexPix( pix, x*2, y*2, width, height ))
            local r1,g1,b1,a1 = UnpackPix(IndexPix( pix, 1+x*2, y*2, width, height ))
            local r2,g2,b2,a2 = UnpackPix(IndexPix( pix, x*2, 1+y*2, width, height ))
            local r3,g3,b3,a3 = UnpackPix(IndexPix( pix, 1+x*2, 1+y*2, width, height ))
            out_pix[#out_pix+1] = PackPix(
                (r0+r1+r2+r3)*.25,
                (g0+g1+g2+g3)*.25,
                (b0+b1+b2+b3)*.25,
                (a0+a1+a2+a3)*.25
            )
        end
    end
    return out_pix

end

function ResampleTex(pix, width, height, out_width, out_height)

    local out_pix = {}
    for y=0, out_height-1 do
        for x=0, out_width-1 do
            
            local vcx = (x / out_width) * width
            local vcy = (y / out_height) * height
            local frx = 1-math.fmod(vcx,1)
            local fry = 1-math.fmod(vcy,1)
            local r0,g0,b0,a0 = UnpackPix( IndexPix( pix, math.floor(vcx), math.floor(vcy), width, height ) )
            local r1,g1,b1,a1 = UnpackPix( IndexPix( pix, math.ceil(vcx), math.floor(vcy), width, height ) )
            local r2,g2,b2,a2 = UnpackPix( IndexPix( pix, math.floor(vcx), math.ceil(vcy), width, height ) )
            local r3,g3,b3,a3 = UnpackPix( IndexPix( pix, math.ceil(vcx), math.ceil(vcy), width, height ) )

            local rx0,gx0,bx0,ax0 = 
                r0*frx + r1*(1-frx),
                g0*frx + g1*(1-frx),
                b0*frx + b1*(1-frx),
                a0*frx + a1*(1-frx)

            local rx1,gx1,bx1,ax1 = 
                r2*frx + r3*(1-frx),
                g2*frx + g3*(1-frx),
                b2*frx + b3*(1-frx),
                a2*frx + a3*(1-frx)

            local r,g,b,a = 
                rx0*fry + rx1*(1-fry),
                gx0*fry + gx1*(1-fry),
                bx0*fry + bx1*(1-fry),
                ax0*fry + ax1*(1-fry)

            out_pix[#out_pix+1] = PackPix(r,g,b,a)

        end
    end

    return out_pix

end

function PadTex(pix, width, height, out_width, out_height)

    local out_pix = {}
    for y=0, out_height-1 do
        for x=0, out_width-1 do

            local p = IndexPix( pix, x, y, width, height )
            if x < width and y < height then
                out_pix[#out_pix+1] = p
            else
                out_pix[#out_pix+1] = 0
            end

        end
    end

    return out_pix

end

function AllocTex(width, height)

    local pix = {}
    for i=1, width*height do
        pix[#pix+1] = 0
    end
    return pix

end

function BlitTex(src, src_width, src_height, dst, dst_width, dst_height, tx, ty)

    for y=0, src_height-1 do
        for x=0, src_width-1 do

            local dst_i = IndexPixI( x + tx, y + ty, dst_width, dst_height )
            local p = IndexPix( src, x, y, src_width, src_height )
            dst[dst_i] = p

        end
    end

end

function PaintTex(src, src_width, src_height, func)

    for y=0, src_height-1 do
        for x=0, src_width-1 do

            local i = IndexPixI( x, y, src_width, src_height )
            src[i] = func(x,y)

        end
    end

end

local function LerpPixels(a,b,f)

    local r0,g0,b0,a0 = util.UnpackPix(a)
    local r1,g1,b1,a1 = util.UnpackPix(b)
    local r,g,b,a = 
        r0*(1-f) + r1*f, 
        g0*(1-f) + g1*f, 
        b0*(1-f) + b1*f,
        a0*(1-f) + a1*f
    return util.PackPix(r,g,b,a)

end

function TapTexBilinear(x, y, src, src_width, src_height)

    local xi,xf = math.modf(x)
    local yi,yf = math.modf(y)
    if x < 0 then xf = 1+xf xi = xi - 1 end
    if y < 0 then yf = 1+yf yi = yi - 1 end

    local w,h = src_width, src_height
    local a = src[1 + band(yi  , h-1) * w + band(xi  , w-1)]
    local b = src[1 + band(yi  , h-1) * w + band(xi+1, w-1)]
    local c = src[1 + band(yi+1, h-1) * w + band(xi  , w-1)]
    local d = src[1 + band(yi+1, h-1) * w + band(xi+1, w-1)]

    local bx0 = LerpPixels(a, b, xf)
    local bx1 = LerpPixels(c, d, xf)
    return LerpPixels(bx0, bx1, yf)

end

if CLIENT then

    local surf_color = surface.SetDrawColor
    local surf_rect = surface.DrawRect
    local mesh_pos = mesh.Position
    local mesh_color = mesh.Color
    local mesh_advance = mesh.AdvanceVertex
    local max_pix = 32768
    local vmeta = FindMetaTable("Vector")
    local vsetunpacked = vmeta.SetUnpacked
    local vec = Vector()
    function DrawPixels(pixels, x, y, width, height, pix_scale)

        pix_scale = pix_scale or 1
        render.SetColorMaterialIgnoreZ()

        local to_draw = width * height
        local batch = 0

        local pix = util.UnpackPix
        for py = 0, height-1 do

            for px = 0, width-1 do

                if to_draw > 0 and batch == 0 then
                    batch = math.min(max_pix, to_draw)
                    to_draw = to_draw - batch
                    mesh.Begin(MATERIAL_POINTS, batch)
                end

                local r,g,b,a = pix(pixels[1 + py * width + px] or 0)
                vsetunpacked(vec,0.5+x+px,0.5+y+py,0)
                mesh_pos( vec )
                mesh_color(r,g,b,a)
                mesh_advance()

                batch = batch - 1
                if batch == 0 then mesh.End() end

            end

        end

        if batch ~= 0 then mesh.End() end

    end

end

function AtlasPacker(w, h)

    local free = { x=0, y=0, w=w, h=h }
    return function(width, height)

        local node, prev = free, nil
        while node ~= nil do
            if width <= node.w and height <= node.h then break end
            prev, node = node, node.next
        end
        if node == nil then return end
    
        local rwidth = node.w - width
        local rheight = node.h - height
        local left, right
    
        if rwidth >= rheight then
            left = { x=node.x, y=node.y + height, w=width, h=rheight }
            right = { x=node.x + width, y=node.y, w=rwidth, h=node.h }
        else
            left = { x=node.x + width, y=node.y, w=rwidth, h=height }
            right = { x=node.x, y=node.y + height, w=node.w, h=rheight }
        end
    
        if prev then prev.next = left else free = left end
        left.next = right
        right.next = node.next
        node.w, node.h, node.next = width, height, nil
        return node

    end

end

function DumpFlags(flags, list)
    for i=0, 31 do
        local v = bit.lshift(1, i)
        if bit.band(flags, v) == v then
            local entry = list[v]
            if entry then
                print(" -" .. entry .. " (" .. v .. ")")
            else
                print(" -UNKNOWN (" .. v .. ")")
            end
        end
    end
end

local world_entity = nil
timer.Simple(0, function() 
    world_entity = Entity(0) 
end)

function IsValidOrWorld(ent)
    return IsValid(ent) or ent == world_entity
end

local p = {{1,2,3},{4,2,3},{1,5,3},{4,5,3},{1,2,6},{4,2,6},{1,5,6},{4,5,6}}
local txaabb_mtx = Matrix()
local txaabb_mtx2 = Matrix()
local txaabb_t = {0,0,0,0,0,0}
function TransformAABB(mins, maxs, mtx)

    local x0,y0,z0 = mins:Unpack()
    local x1,y1,z1 = maxs:Unpack()
    local t = txaabb_t
    t[1] = x0; t[2] = y0; t[3] = z0
    t[4] = x1; t[5] = y1; t[6] = z1
    mins:SetUnpacked(math.huge, math.huge, math.huge)
    maxs:SetUnpacked(-math.huge, -math.huge, -math.huge)
    for k, v in ipairs(p) do
        txaabb_mtx:SetUnpacked(1,0,0,t[v[1]],0,1,0,t[v[2]],0,0,1,t[v[3]],0,0,0,1)
        txaabb_mtx2:Set(mtx)
        txaabb_mtx2:Mul(txaabb_mtx)
        local _,_,_,x,_,_,_,y,_,_,_,z = txaabb_mtx2:Unpack()
        mins:SetUnpacked( math.min(mins.x, x), math.min(mins.y, y), math.min(mins.z, z) )
        maxs:SetUnpacked( math.max(maxs.x, x), math.max(maxs.y, y), math.max(maxs.z, z) )
    end

end

function ll_insert(first, elem)
	elem.next = first
	if first ~= nil then
		first.prev = elem
	end
	elem.prev = nil
	first = elem
	return first
end

function ll_remove(first, elem)
	local e, h = elem, elem.prev
	if h ~= nil then
		h.next = e.next
	else
		first = e.next
	end
	h = e.next
	if h ~= nil then
		h.prev = e.prev
	end
	e.next = nil
	return first
end

local min = math.min
function v_min(vec, test, pad)
    pad = pad or 0
    local x0,y0,z0 = vec:Unpack()
    local x1,y1,z1 = test:Unpack()

    x0 = min(x0, x1-pad)
    y0 = min(y0, y1-pad)
    z0 = min(z0, z1-pad)
    vec:SetUnpacked(x0,y0,z0)
end

local max = math.max
function v_max(vec, test, pad)
    pad = pad or 0
    local x0,y0,z0 = vec:Unpack()
    local x1,y1,z1 = test:Unpack()

    x0 = max(x0, x1+pad)
    y0 = max(y0, y1+pad)
    z0 = max(z0, z1+pad)
    vec:SetUnpacked(x0,y0,z0)
end

-- Axis indexing major -> minor
function v_orderaxes(v)
    local x,y,z = v:Unpack()
    if x < y then
        if y < z then
            return {3,2,1}
        elseif x < z then
            return {2,3,1}
        else
            return {2,1,3}
        end
    else
        if x < z then
            return {3,1,2}
        elseif y < z then
            return {1,3,2}
        else
            return {1,2,3}
        end
    end
end

local abs = math.abs
function v_abs(v)
    local x,y,z = v:Unpack()
    v:SetUnpacked(abs(x), abs(y), abs(z))
    return v
end

function v_to_yaw(vec)

    local yaw = 0
    if vec.x == 0 then
        yaw = 0
        if vec.y > 0 then
            yaw = 90
        elseif vec.y < 0 then
            yaw = -90
        end
    else
        yaw = math.atan2( vec.y, vec.x ) * 180 / math.pi
        if yaw < 0 then yaw = yaw + 360 end
    end

    return yaw

end

function v_project_source(point, distance, forward, right, res)

    res = res or Vector()
    res:Set( point + forward * distance.x + right * distance.y )
    res.z = res.z + distance.z
    return res

end

function p_project_source(ent, distance, forward, right, res)

    res = res or Vector()
    if not IsValid(ent) or not ent.client then return res end

    v_project_source( ent:GetPos(), distance, forward, right, res )

    local starter = util.TraceLine({
        start = ent:GetShootPos(),
        endpos = res,
        filter = ent,
        mask = MASK_SOLID,
    })
    res = starter.HitPos

    local new_forward = forward
    local tr = util.TraceLine({
        start = ent:GetShootPos(),
        endpos = ent:GetShootPos() + ent:GetAimVector() * 10000,
        filter = ent,
        mask = MASK_SOLID,
    })

    if tr.Hit then
        local p = tr.HitPos
        local dir = (p - res)
        dir:Normalize()

        local deflect = dir:Dot(forward)
        -- print(deflect)

        -- TODO: blend this?
        if deflect > 0.9 then
            new_forward = dir
        else
            res = ent:GetShootPos()
        end
    end

    return res, new_forward

end

function v_perpendicular(v)

    local pos = 1
    local minelem = 1
    local temp = Vector(0,0,0)
    for i=1, 3 do
        local d = math.abs(v[i])
        if d < minelem then
            pos = i
            minelem = d
        end
    end

    temp[pos] = 1

    local id = 1 / v:Dot(v)
    local d = v:Dot(temp) * id

    local vec = v * id
    return (temp - vec * d):GetNormal()

end

function crandom()

    return 2 * (math.random() - 0.5)

end

if SERVER then 
    local vecs = {
        Vector(10,2,6),
        Vector(10,6,2),
        Vector(2,10,6),
        Vector(6,10,2),
        Vector(6,2,10),
        Vector(2,6,10),
    }
    
    for _,v in ipairs(vecs) do
        local order = v_orderaxes(v)
        print(v[order[1]], v[order[2]], v[order[3]] )
    end
end

local rshift = bit.rshift
local frexp, ldexp, floor, abs = math.frexp, math.ldexp, math.floor, math.abs
local strchar = string.char
local __vmeta = FindMetaTable("Vector")
local __vunpack = __vmeta.Unpack
local __vpack = __vmeta.SetUnpacked
function hash_vec(v)

    local x,y,z = __vunpack(v)
    local frx,expx = frexp(abs(x)) expx,frx = expx + 126, floor(ldexp(frx, 24))
    local fry,expy = frexp(abs(y)) expy,fry = expy + 126, floor(ldexp(fry, 24))
    local frz,expz = frexp(abs(z)) expz,frz = expz + 126, floor(ldexp(frz, 24))
    if x == 0.0 then frx,expx = 0,0 end
    if y == 0.0 then fry,expy = 0,0 end
    if z == 0.0 then frz,expz = 0,0 end
    return strchar(
        frx%256, rshift(frx,8)%256, (expx%2)*128+rshift(frx,16)%128, (x<0 and 128 or 0)+rshift(expx,1),
        fry%256, rshift(fry,8)%256, (expy%2)*128+rshift(fry,16)%128, (y<0 and 128 or 0)+rshift(expy,1),
        frz%256, rshift(frz,8)%256, (expz%2)*128+rshift(frz,16)%128, (z<0 and 128 or 0)+rshift(expz,1)
    )

end

local contents_list =  {
	{CONTENTS_SOLID, "CONTENTS_SOLID"},
	{CONTENTS_WINDOW, "CONTENTS_WINDOW"},
	{CONTENTS_AUX, "CONTENTS_AUX"},
	{CONTENTS_GRATE, "CONTENTS_GRATE"},
	{CONTENTS_SLIME, "CONTENTS_SLIME"},
	{CONTENTS_WATER, "CONTENTS_WATER"},
	{CONTENTS_BLOCKLOS, "CONTENTS_BLOCKLOS"},
	{CONTENTS_OPAQUE, "CONTENTS_OPAQUE"},
	{CONTENTS_TESTFOGVOLUME, "CONTENTS_TESTFOGVOLUME"},
	{CONTENTS_TEAM4, "CONTENTS_TEAM4"},
	{CONTENTS_TEAM3, "CONTENTS_TEAM3"},
	{CONTENTS_TEAM1, "CONTENTS_TEAM1"},
	{CONTENTS_TEAM2, "CONTENTS_TEAM2"},
	{CONTENTS_IGNORE_NODRAW_OPAQUE, "CONTENTS_IGNORE_NODRAW_OPAQUE"},
	{CONTENTS_MOVEABLE, "CONTENTS_MOVEABLE"},
	{CONTENTS_AREAPORTAL, "CONTENTS_AREAPORTAL"},
	{CONTENTS_PLAYERCLIP, "CONTENTS_PLAYERCLIP"},
	{CONTENTS_MONSTERCLIP, "CONTENTS_MONSTERCLIP"},
	{CONTENTS_CURRENT_0, "CONTENTS_CURRENT_0"},
	{CONTENTS_CURRENT_180, "CONTENTS_CURRENT_180"},
	{CONTENTS_CURRENT_270, "CONTENTS_CURRENT_270"},
	{CONTENTS_CURRENT_90, "CONTENTS_CURRENT_90"},
	{CONTENTS_CURRENT_DOWN, "CONTENTS_CURRENT_DOWN"},
	{CONTENTS_CURRENT_UP, "CONTENTS_CURRENT_UP"},
	{CONTENTS_DEBRIS, "CONTENTS_DEBRIS"},
	{CONTENTS_DETAIL, "CONTENTS_DETAIL"},
	{CONTENTS_HITBOX, "CONTENTS_HITBOX"},
	{CONTENTS_LADDER, "CONTENTS_LADDER"},
	{CONTENTS_MONSTER, "CONTENTS_MONSTER"},
	{CONTENTS_ORIGIN, "CONTENTS_ORIGIN"},
	{CONTENTS_TRANSLUCENT, "CONTENTS_TRANSLUCENT"},
}

function GetContentsList(contents, strings)

    local out = {}
    for _,v in ipairs(contents_list) do
		if bit.band(contents, v[1]) ~= 0 then
			out[#out+1] = strings and v[2] or v
		end
	end
    return out

end

function ContentsToString(contents)

    return table.concat(GetContentsList(contents, true), " | ")

end

function PrintContents(contents)

	for _,v in ipairs(contents_list) do
		if bit.band(contents, v[1]) ~= 0 then
			print(" -" .. v[2])
		end
	end

end

function BaseEncode(number, lut)

    assert(number >= 0, "only works with positive numbers")
    local str = ""
    local len = #lut
    for i=1, 100 do
        str = lut[1 + number % len] .. str
        number = math.floor(number / len)
        if number == 0 then break end
    end
    return str

end

function BaseDecode(str, lut)

    local n, r = 0, 1
    for i=#str, 1, -1 do
        n = n + (lut:find(str[i]) - 1) * r
        r = r * #lut
    end
    return n

end

LUT_ALPHANUMAC = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
LUT_ALPHANUMLC = "0123456789abcdefghijklmnopqrstuvwxyz"