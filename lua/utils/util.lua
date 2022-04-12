module("util", package.seeall)

function IsPowerOfTwo(x)

    return bit.band(x, (x-1)) == 0

end

function NextPowerOfTwo(x)

    x = x - 1
    x = bit.bor( x, bit.rshift(x, 1) )
    x = bit.bor( x, bit.rshift(x, 2) )
    x = bit.bor( x, bit.rshift(x, 4) )
    x = bit.bor( x, bit.rshift(x, 8) )
    x = bit.bor( x, bit.rshift(x, 16) )
    return x + 1

end

local function IndexPixI(x, y, width, height)

    x = math.min(math.max(x, 0), width-1)
    y = math.min(math.max(y, 0), height-1)
    return 1 + (y * width + x) * 4

end

local function IndexPix(pix, x, y, width, height)

    x = math.min(math.max(x, 0), width-1)
    y = math.min(math.max(y, 0), height-1)
    local k = 1 + (y * width + x) * 4
    return pix[k], pix[k+1], pix[k+2], pix[k+3]

end

function ResampleTex(pix, width, height, out_width, out_height)

    local out_pix = {}
    for y=0, out_height-1 do
        for x=0, out_width-1 do
            
            local vcx = (x / out_width) * width
            local vcy = (y / out_height) * height
            local frx = 1-math.fmod(vcx,1)
            local fry = 1-math.fmod(vcy,1)
            local r0,g0,b0,a0 = IndexPix( pix, math.floor(vcx), math.floor(vcy), width, height )
            local r1,g1,b1,a1 = IndexPix( pix, math.ceil(vcx), math.floor(vcy), width, height )
            local r2,g2,b2,a2 = IndexPix( pix, math.floor(vcx), math.ceil(vcy), width, height )
            local r3,g3,b3,a3 = IndexPix( pix, math.ceil(vcx), math.ceil(vcy), width, height )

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

            out_pix[#out_pix+1] = r
            out_pix[#out_pix+1] = g
            out_pix[#out_pix+1] = b
            out_pix[#out_pix+1] = a

        end
    end

    return out_pix

end

function PadTex(pix, width, height, out_width, out_height)

    local out_pix = {}
    for y=0, out_height-1 do
        for x=0, out_width-1 do

            local r,g,b,a = IndexPix( pix, x, y, width, height )
            if x < width and y < height then
                out_pix[#out_pix+1] = r
                out_pix[#out_pix+1] = g
                out_pix[#out_pix+1] = b
                out_pix[#out_pix+1] = a
            else
                out_pix[#out_pix+1] = 0
                out_pix[#out_pix+1] = 0
                out_pix[#out_pix+1] = 0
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
        pix[#pix+1] = 0
        pix[#pix+1] = 0
        pix[#pix+1] = 0
    end
    return pix

end

function BlitTex(src, src_width, src_height, dst, dst_width, dst_height, tx, ty)

    for y=0, src_height-1 do
        for x=0, src_width-1 do

            local dst_i = IndexPixI( x + tx, y + ty, dst_width, dst_height )
            local r,g,b,a = IndexPix( src, x, y, src_width, src_height )
            dst[dst_i] = r
            dst[dst_i+1] = g
            dst[dst_i+2] = b
            dst[dst_i+3] = a

        end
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