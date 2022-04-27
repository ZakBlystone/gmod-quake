module("gmod", package.seeall)

if true then return end

local array = Struct({
	INT32.num,
	INT32.index,
})

local fmeta = FindMetaTable("File")
fmeta.WriteVector = function(s, v)
    local x,y,z = v:Unpack()
    s:WriteFloat(x)
    s:WriteFloat(y)
    s:WriteFloat(z)
end

fmeta.WriteArrayHead = function(s, num, offset)
    s:WriteULong(num)
    s:WriteULong(offset or 0)
end

function MakeHitboxMDL()

    local mins = Vector(-16, -16, 0)
    local maxs = Vector(16, 16, 16)
    local name = ("hitbox_%d_%d_%d_%d_%d_%d"):format(mins.x, mins.y, mins.z, maxs.x, maxs.y, maxs.z)
    local eyepos = Vector(0,0,0)
    local illumpos = Vector(0,0,0)

    local checksum = math.random(0xFFFFFFFF)
    print(checksum)

    local _mdl = file.Open("mdl_temp.dat", "wb", "DATA")

    _mdl:Write("IDST\x30\x00\x00\x00")
    _mdl:WriteULong(checksum)

    for i=1, 64 do
        if i <= #name then 
            _mdl:WriteByte( string.byte(name[i]) ) 
        else
            _mdl:WriteByte(0)
        end
    end

    local length_ptr = _mdl:Tell()
    _mdl:WriteULong(0)

    _mdl:WriteVector( eyepos )
    _mdl:WriteVector( illumpos )
    _mdl:WriteVector( mins )
    _mdl:WriteVector( maxs )
    _mdl:WriteVector( Vector(0,0,0) )
    _mdl:WriteVector( Vector(0,0,0) )
    _mdl:WriteLong(1) --flags
    _mdl:WriteArrayHead(1, 664) --bones
    _mdl:WriteArrayHead(0, 880) --bone controllers
    _mdl:WriteArrayHead(1, 880) --hitbox sets
    _mdl:WriteArrayHead(1, 964) --local_anims
    _mdl:WriteArrayHead(1, 1088) --local_sequences
    _mdl:WriteLong(0) --activitylistversion
    _mdl:WriteLong(0) --eventsindexed
    _mdl:WriteArrayHead(1, 1588) --textures
    _mdl:WriteArrayHead(1, 1652) --cd_textures
    _mdl:WriteLong(1) --numskinref
    _mdl:WriteLong(1) --numskinfamilies
    _mdl:WriteLong(1656) --skinindex
    _mdl:WriteArrayHead(1, 1308) --body_parts
    _mdl:WriteArrayHead(0, 880) --local_attachments
    _mdl:WriteArrayHead(0, 1308) --localnodes
    _mdl:WriteLong(1308) --localnodenameindex
    _mdl:WriteArrayHead(0, 1472) --flexes
    _mdl:WriteArrayHead(0, 1472) --flex_controllers
    _mdl:WriteArrayHead(0, 1472) --flex_rules
    _mdl:WriteArrayHead(0, 1472) --ik_chains
    _mdl:WriteArrayHead(0, 1472) --mouths
    _mdl:WriteArrayHead(0, 1472) --local_pose_parameters
    _mdl:WriteLong(1687) --surfacepropindex
    _mdl:WriteLong(1660) --keyvalueindex
    _mdl:WriteLong(0) --keyvaluesize
    _mdl:WriteArrayHead(0, 1472) --local_ik_autoplay_locks
    _mdl:WriteFloat(1) --mass
    _mdl:WriteLong(1) --contents
    _mdl:WriteArrayHead(0, 1588) --include_models
    _mdl:WriteLong(0) --szanimblockindex
    _mdl:WriteArrayHead(1660, 0) --anim_blocks
    _mdl:WriteLong(1588) --bonetablebynameindex
    _mdl:WriteLong(0)
    _mdl:WriteLong(960)
    --constdirectionallightdot
    --rootLOD
    --numAllowedRootLODs
    --unused
    --unused4
    _mdl:WriteArrayHead(0,0) --flex_controller_ui
    _mdl:WriteFloat(0) --flVertAnimFixedPointScale
    _mdl:WriteLong(0) --unused3
    _mdl:WriteLong(0) --studiohdr2index
    _mdl:WriteLong(1253) --unused2
    _mdl:WriteLong(0)
    _mdl:WriteLong(0)
    _mdl:WriteLong(408)
    _mdl:WriteLong(0)
    _mdl:WriteLong(0)
    _mdl:WriteLong(1660)
    _mdl:WriteLong(0)
    _mdl:WriteLong(0)
    _mdl:WriteLong(0)
    _mdl:WriteLong(1253)
    _mdl:Write(("\x00"):rep(232))
    _mdl:WriteLong(1029) -- bone.nameindex
    _mdl:WriteULong(0xFFFFFFFF) --bone.parent
    for i=1,6 do _mdl:WriteULong(0xFFFFFFFF) end --controllerindices
    _mdl:WriteVector(Vector(0,0,0)) --pos
    _mdl:WriteVector(Vector(0,0,0)) --quat
    _mdl:WriteFloat(1)
    _mdl:WriteVector(Vector(0,0,0)) --rot
    _mdl:Write("\x00\x01\x80\x3B\x00\x01\x80\x3B\x00\x01\x80\x3B") --compression
    _mdl:Write("\x6D\x11\x49\x37\x6D\x11\x49\x37\x6D\x11\x49\x38") --compression

    --poseToBone / qAlignment
    _mdl:Write("\x00\x00\x80\x3F\x00\x00\x00\x00\x00\x00\x00\x80\x00\x00\x00\x80\x00\x00\x00\x00\x00\x00\x80\x3F\x00\x00\x00\x00\x00\x00\x00\x80\x00\x00\x00\x00\x00\x00\x00\x00")
    _mdl:Write("\x00\x00\x80\x3F\x00\x00\x00\x80\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x05\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00")
    _mdl:WriteLong(1023) --flags
    _mdl:WriteLong(1) --proctype
    _mdl:WriteLong(0) --procindex
    _mdl:WriteLong(0) --surfacepropidx
    _mdl:WriteLong(0) --contents
    for i=1, 5 do _mdl:WriteLong(0) end --unused
    
    _mdl:WriteLong(818) --hitboxset.sznameindex
    _mdl:WriteLong(1) --numhitboxes
    _mdl:WriteLong(12) --hitboxindex


    _mdl:WriteLong(0) --bitbox.bone
    _mdl:WriteLong(0) --group
    _mdl:WriteVector(mins) --bbmin
    _mdl:WriteVector(maxs) --bbmax
    _mdl:WriteLong(768) --name index
    for i=1, 8 do _mdl:WriteLong(0) end --unused

    _mdl:WriteLong(0)
    _mdl:WriteLong(-964) --animdesc.baseptr
    _mdl:WriteLong(742) --sznameindex
    _mdl:WriteFloat(30) --fps
    _mdl:WriteLong(0) --flags
    _mdl:WriteLong(1) --frames
    _mdl:WriteArrayHead(0, 0) --movements
    for i=1, 6 do _mdl:WriteLong(0) end --unused
    _mdl:WriteLong(0) --animblock
    _mdl:WriteLong(108) --animindex
    _mdl:WriteArrayHead(0, 0) --ikrules
    _mdl:WriteLong(0) --animblockikruleindex
    _mdl:WriteArrayHead(0, 0) --localhierarchy
    _mdl:WriteLong(0) --sectionindex
    _mdl:WriteLong(0) --sectionframes
    _mdl:WriteShort(0) --zeroframespan
    _mdl:WriteShort(0) --zeroframecount
    _mdl:WriteLong(0) --zeroframeindex
    _mdl:WriteLong(0) --zeroframestalltime

    -- bone index
    
    _mdl:Write("\x00\x00\x00\x00\x00\x00\x00\x00")
    _mdl:WriteByte(0) --bone
    _mdl:WriteByte(0x20) --flags
    _mdl:WriteShort(0) --nextoffset
    _mdl:WriteShort(0) --valueptr.offset0
    _mdl:WriteShort(16) --valueptr.offset1
    --_mdl:WriteShort(0) --valueptr.offset2

    -- lost track, just writing data for now
    _mdl:Write("\x00\x3E\x41\x6D\x00\x00\x00\x00\xC0\xFB\xFF\xFF\x70\x02\x00\x00\x3C\x02\x00\x00\x00\x00\x00\x00\xFF\xFF\xFF\xFF\x00\x00\x00\x00\x00\x00\x00\x00\xD4\x00\x00\x00")
    _mdl:WriteVector(mins) --something that needs mins
    _mdl:WriteVector(maxs) --something that needs maxs

    _mdl:WriteLong(1) --we're somewhere
    _mdl:WriteLong(216)
    _mdl:WriteLong(0)
    _mdl:WriteLong(1)
    _mdl:WriteLong(1)
    _mdl:WriteULong(0xFFFFFFFF)
    _mdl:WriteULong(0xFFFFFFFF)
    _mdl:Write("\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00")
    _mdl:WriteFloat(0.2)
    _mdl:WriteFloat(0.2)
    _mdl:Write(("\x00"):rep(40))
    _mdl:WriteLong(212)
    _mdl:WriteLong(212)
    _mdl:WriteLong(0)
    _mdl:WriteLong(0)
    _mdl:WriteLong(216)
    _mdl:WriteLong(220)
    _mdl:Write(("\x00"):rep(36))
    _mdl:WriteFloat(1)
    _mdl:WriteLong(0)
    _mdl:WriteLong(409)
    _mdl:WriteLong(1)
    _mdl:WriteLong(1)
    _mdl:WriteLong(16)
    _mdl:Write("\x72\x65\x66\x65\x72\x65\x6E\x63\x65\x2E\x73\x6D\x64")
    _mdl:Write(("\x00"):rep(59))
    _mdl:WriteLong(1)
    _mdl:WriteLong(148)
    _mdl:WriteLong(24)
    _mdl:Write(("\x00"):rep(20))
    _mdl:WriteLong(264)
    _mdl:Write("\x40\x15\xEA\x0F\xC0\x19\xEA\x0F")
    _mdl:Write(("\x00"):rep(36))
    _mdl:WriteLong(-148)
    _mdl:WriteLong(24)
    _mdl:Write(("\x00"):rep(36))
    _mdl:WriteLong(0x1A191798)
    for i=1, 8 do _mdl:WriteLong(24) end
    _mdl:Write(("\x00"):rep(32))
    _mdl:WriteLong(139)
    _mdl:Write(("\x00"):rep(12))
    _mdl:WriteLong(0x044D2EBC)
    _mdl:Write(("\x00"):rep(44))
    _mdl:WriteLong(1736)
    _mdl:Write(("\x00"):rep(5))
    _mdl:Write("quake2/" .. name .. ".mdl flesh root default @idle idle reference hitbox_mat materials\\models\\quake2\\\x00\x00")

    _mdl:Close()

end

if SERVER then

    MakeHitboxMDL( "my_hitbox" )

end