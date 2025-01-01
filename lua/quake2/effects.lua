module("quake2", package.seeall)

local dlight_next = 0
function alloc_dlight()

    dlight_next = (dlight_next+1) % 1024
    local idx = dlight_next + 4096
    return DynamicLight(idx)

end

local dlight_org = Vector()
local function make_dlight(r, g, b)

    local dlight = alloc_dlight()
    if not dlight then return end
    dlight.pos = dlight_org
    dlight.r = 255 * r
    dlight.g = 255 * g
    dlight.b = 255 * b
    dlight.brightness = 5
    dlight.decay = 1000
    dlight.size = 256
    dlight.dietime = CurTime() + 1

    return dlight

end

local functors = {
    {
        frames = {
            MZ2_INFANTRY_MACHINEGUN_1,
            MZ2_INFANTRY_MACHINEGUN_2,
            MZ2_INFANTRY_MACHINEGUN_3,
            MZ2_INFANTRY_MACHINEGUN_4,
            MZ2_INFANTRY_MACHINEGUN_5,
            MZ2_INFANTRY_MACHINEGUN_6,
            MZ2_INFANTRY_MACHINEGUN_7,
            MZ2_INFANTRY_MACHINEGUN_8,
            MZ2_INFANTRY_MACHINEGUN_9,
            MZ2_INFANTRY_MACHINEGUN_10,
            MZ2_INFANTRY_MACHINEGUN_11,
            MZ2_INFANTRY_MACHINEGUN_12,
            MZ2_INFANTRY_MACHINEGUN_13,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
            ent:DoSound( Sound("quake2/infantry/infatck1.wav") )
        end,
    },
    {
        frames = {
            MZ2_SOLDIER_MACHINEGUN_1,
            MZ2_SOLDIER_MACHINEGUN_2,
            MZ2_SOLDIER_MACHINEGUN_3,
            MZ2_SOLDIER_MACHINEGUN_4,
            MZ2_SOLDIER_MACHINEGUN_5,
            MZ2_SOLDIER_MACHINEGUN_6,
            MZ2_SOLDIER_MACHINEGUN_7,
            MZ2_SOLDIER_MACHINEGUN_8,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
            ent:DoSound( Sound("quake2/soldier/solatck3.wav") )
        end,
    },
    {
        frames = {
            MZ2_GUNNER_MACHINEGUN_1,
            MZ2_GUNNER_MACHINEGUN_2,
            MZ2_GUNNER_MACHINEGUN_3,
            MZ2_GUNNER_MACHINEGUN_4,
            MZ2_GUNNER_MACHINEGUN_5,
            MZ2_GUNNER_MACHINEGUN_6,
            MZ2_GUNNER_MACHINEGUN_7,
            MZ2_GUNNER_MACHINEGUN_8,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
            ent:DoSound( Sound("quake2/gunner/gunatck2.wav") )
        end,
    },
    {
        frames = {
            MZ2_ACTOR_MACHINEGUN_1,
            MZ2_SUPERTANK_MACHINEGUN_1,
            MZ2_SUPERTANK_MACHINEGUN_2,
            MZ2_SUPERTANK_MACHINEGUN_3,
            MZ2_SUPERTANK_MACHINEGUN_4,
            MZ2_SUPERTANK_MACHINEGUN_5,
            MZ2_SUPERTANK_MACHINEGUN_6,
            MZ2_TURRET_MACHINEGUN,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
            ent:DoSound( Sound("quake2/infantry/infatck1.wav") )
        end,
    },
    {
        frames = {
            MZ2_BOSS2_MACHINEGUN_L1,
            MZ2_BOSS2_MACHINEGUN_L2,
            MZ2_BOSS2_MACHINEGUN_L3,
            MZ2_BOSS2_MACHINEGUN_L4,
            MZ2_BOSS2_MACHINEGUN_L5,
            MZ2_CARRIER_MACHINEGUN_L1,
            MZ2_CARRIER_MACHINEGUN_L2,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
            ent:DoSound( Sound("quake2/infantry/infatck1.wav") )
        end,
    },
    {
        frames = {
            MZ2_SOLDIER_BLASTER_1,
            MZ2_SOLDIER_BLASTER_2,
            MZ2_SOLDIER_BLASTER_3,
            MZ2_SOLDIER_BLASTER_4,
            MZ2_SOLDIER_BLASTER_5,
            MZ2_SOLDIER_BLASTER_6,
            MZ2_SOLDIER_BLASTER_7,
            MZ2_SOLDIER_BLASTER_8,
            MZ2_TURRET_BLASTER,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            ent:DoSound( Sound("quake2/soldier/solatck2.wav") )
        end,
    },
    {
        frames = {
            MZ2_FLYER_BLASTER_1,
            MZ2_FLYER_BLASTER_2,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            ent:DoSound( Sound("quake2/flyer/flyatck3.wav") )
        end,
    },
    {
        frames = {
            MZ2_MEDIC_BLASTER_1,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            ent:DoSound( Sound("quake2/medic/medatck1.wav") )
        end,
    },
    {
        frames = {
            MZ2_HOVER_BLASTER_1,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            ent:DoSound( Sound("quake2/hover/hovatck1.wav") )
        end,
    },
    {
        frames = {
            MZ2_FLOAT_BLASTER_1,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            ent:DoSound( Sound("quake2/floater/fltatck1.wav") )
        end,
    },
    {
        frames = {
            MZ2_SOLDIER_SHOTGUN_1,
            MZ2_SOLDIER_SHOTGUN_2,
            MZ2_SOLDIER_SHOTGUN_3,
            MZ2_SOLDIER_SHOTGUN_4,
            MZ2_SOLDIER_SHOTGUN_5,
            MZ2_SOLDIER_SHOTGUN_6,
            MZ2_SOLDIER_SHOTGUN_7,
            MZ2_SOLDIER_SHOTGUN_8,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_SmokeAndFlash(origin)
            ent:DoSound( Sound("quake2/soldier/solatck1.wav") )
        end,
    },
    {
        frames = {
            MZ2_TANK_BLASTER_1,
            MZ2_TANK_BLASTER_2,
            MZ2_TANK_BLASTER_3,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            ent:DoSound( Sound("quake2/tank/tnkatck3.wav") )
        end
    },
    {
        frames = {
            MZ2_TANK_MACHINEGUN_1,
            MZ2_TANK_MACHINEGUN_2,
            MZ2_TANK_MACHINEGUN_3,
            MZ2_TANK_MACHINEGUN_4,
            MZ2_TANK_MACHINEGUN_5,
            MZ2_TANK_MACHINEGUN_6,
            MZ2_TANK_MACHINEGUN_7,
            MZ2_TANK_MACHINEGUN_8,
            MZ2_TANK_MACHINEGUN_9,
            MZ2_TANK_MACHINEGUN_10,
            MZ2_TANK_MACHINEGUN_11,
            MZ2_TANK_MACHINEGUN_12,
            MZ2_TANK_MACHINEGUN_13,
            MZ2_TANK_MACHINEGUN_14,
            MZ2_TANK_MACHINEGUN_15,
            MZ2_TANK_MACHINEGUN_16,
            MZ2_TANK_MACHINEGUN_17,
            MZ2_TANK_MACHINEGUN_18,
            MZ2_TANK_MACHINEGUN_19,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            local k = "abcde"
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
            ent:DoSound( Sound("quake2/tank/tnkatk2" .. k[math.random(1,5)] .. ".wav") )
        end,
    },
    {
        frames = {
            MZ2_CHICK_ROCKET_1,
            MZ2_TURRET_ROCKET,
        },
        func = function(ent, dl, origin)
            make_dlight(1,0.5,0.2)
            ent:DoSound( Sound("quake2/chick/chkatck2.wav") )
        end,
    },
    {
        frames = {
            MZ2_TANK_ROCKET_1,
            MZ2_TANK_ROCKET_2,
            MZ2_TANK_ROCKET_3,
        },
        func = function(ent, dl, origin)
            make_dlight(1,0.5,0.2)
            ent:DoSound( Sound("quake2/tank/tnkatck1.wav") )
        end,
    },
    {
        frames = {
            MZ2_SUPERTANK_ROCKET_1,
            MZ2_SUPERTANK_ROCKET_2,
            MZ2_SUPERTANK_ROCKET_3,
            MZ2_BOSS2_ROCKET_1,
            MZ2_BOSS2_ROCKET_2,
            MZ2_BOSS2_ROCKET_3,
            MZ2_BOSS2_ROCKET_4,
            MZ2_CARRIER_ROCKET_1,
        },
        func = function(ent, dl, origin)
            make_dlight(1,0.5,0.2)
            ent:DoSound( Sound("quake2/tank/rocket.wav") )
        end,
    },
    {
        frames = {
            MZ2_GUNNER_GRENADE_1,
            MZ2_GUNNER_GRENADE_2,
            MZ2_GUNNER_GRENADE_3,
            MZ2_GUNNER_GRENADE_4,
        },
        func = function(ent, dl, origin)
            make_dlight(1,0.5,0.2)
            ent:DoSound( Sound("quake2/gunner/gunatck3.wav") )
        end,
    },
    {
        frames = {
            MZ2_GLADIATOR_RAILGUN_1,
            MZ2_CARRIER_RAILGUN,
            MZ2_MAKRON_RAILGUN_1,
            MZ2_WIDOW_RAIL,
        },
        func = function(ent, dl, origin)
            -- 0.5, 0.5, 1.0
            make_dlight(0.5,0.5,1.0)
        end,
    },
    {
        frames = {
            MZ2_MAKRON_BFG,
        },
        func = function(ent, dl, origin)
            -- 0.5, 1.0, 0.5
            make_dlight(0.5,1.0,0.5)
        end,
    },
    {
        frames = {
            MZ2_MAKRON_BLASTER_1,
            MZ2_MAKRON_BLASTER_2,
            MZ2_MAKRON_BLASTER_3,
            MZ2_MAKRON_BLASTER_4,
            MZ2_MAKRON_BLASTER_5,
            MZ2_MAKRON_BLASTER_6,
            MZ2_MAKRON_BLASTER_7,
            MZ2_MAKRON_BLASTER_8,
            MZ2_MAKRON_BLASTER_9,
            MZ2_MAKRON_BLASTER_10,
            MZ2_MAKRON_BLASTER_11,
            MZ2_MAKRON_BLASTER_12,
            MZ2_MAKRON_BLASTER_13,
            MZ2_MAKRON_BLASTER_14,
            MZ2_MAKRON_BLASTER_15,
            MZ2_MAKRON_BLASTER_16,
            MZ2_MAKRON_BLASTER_17,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            ent:DoSound( Sound("quake2/makron/blaster.wav") )
        end,
    },
    {
        frames = {
            MZ2_JORG_MACHINEGUN_L1,
            MZ2_JORG_MACHINEGUN_L2,
            MZ2_JORG_MACHINEGUN_L3,
            MZ2_JORG_MACHINEGUN_L4,
            MZ2_JORG_MACHINEGUN_L5,
            MZ2_JORG_MACHINEGUN_L6,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
            ent:DoSound( Sound("quake2/boss3/xfire.wav") )
        end,
    },
    {
        frames = {
            MZ2_JORG_MACHINEGUN_R1,
            MZ2_JORG_MACHINEGUN_R2,
            MZ2_JORG_MACHINEGUN_R3,
            MZ2_JORG_MACHINEGUN_R4,
            MZ2_JORG_MACHINEGUN_R5,
            MZ2_JORG_MACHINEGUN_R6,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
        end,
    },
    {
        frames = {
            MZ2_JORG_BFG_1,
        },
        func = function(ent, dl, origin)
            make_dlight(0.5,1,0.5)
        end,
    },
    {
        frames = {
            MZ2_BOSS2_MACHINEGUN_R1,
            MZ2_BOSS2_MACHINEGUN_R2,
            MZ2_BOSS2_MACHINEGUN_R3,
            MZ2_BOSS2_MACHINEGUN_R4,
            MZ2_BOSS2_MACHINEGUN_R5,
            MZ2_CARRIER_MACHINEGUN_R1,
            MZ2_CARRIER_MACHINEGUN_R2,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            CL_ParticleEffect(origin, vec3_origin, 0, 40)
            CL_SmokeAndFlash(origin)
        end,
    },
    {
        frames = {
            MZ2_STALKER_BLASTER,
            MZ2_DAEDALUS_BLASTER,
            MZ2_MEDIC_BLASTER_2,
            MZ2_WIDOW_BLASTER,
            MZ2_WIDOW_BLASTER_SWEEP1,
            MZ2_WIDOW_BLASTER_SWEEP2,
            MZ2_WIDOW_BLASTER_SWEEP3,
            MZ2_WIDOW_BLASTER_SWEEP4,
            MZ2_WIDOW_BLASTER_SWEEP5,
            MZ2_WIDOW_BLASTER_SWEEP6,
            MZ2_WIDOW_BLASTER_SWEEP7,
            MZ2_WIDOW_BLASTER_SWEEP8,
            MZ2_WIDOW_BLASTER_SWEEP9,
            MZ2_WIDOW_BLASTER_100,
            MZ2_WIDOW_BLASTER_90,
            MZ2_WIDOW_BLASTER_80,
            MZ2_WIDOW_BLASTER_70,
            MZ2_WIDOW_BLASTER_60,
            MZ2_WIDOW_BLASTER_50,
            MZ2_WIDOW_BLASTER_40,
            MZ2_WIDOW_BLASTER_30,
            MZ2_WIDOW_BLASTER_20,
            MZ2_WIDOW_BLASTER_10,
            MZ2_WIDOW_BLASTER_0,
            MZ2_WIDOW_BLASTER_10L,
            MZ2_WIDOW_BLASTER_20L,
            MZ2_WIDOW_BLASTER_30L,
            MZ2_WIDOW_BLASTER_40L,
            MZ2_WIDOW_BLASTER_50L,
            MZ2_WIDOW_BLASTER_60L,
            MZ2_WIDOW_BLASTER_70L,
            MZ2_WIDOW_RUN_1,
            MZ2_WIDOW_RUN_2,
            MZ2_WIDOW_RUN_3,
            MZ2_WIDOW_RUN_4,
            MZ2_WIDOW_RUN_5,
            MZ2_WIDOW_RUN_6,
            MZ2_WIDOW_RUN_7,
            MZ2_WIDOW_RUN_8,
        },
        func = function(ent, dl, origin)
            make_dlight(0,1,0)
            ent:DoSound( Sound("quake2/tank/tnkatck3.wav") )
        end,
    },
    {
        frames = {
            MZ2_WIDOW_DISRUPTOR,
        },
        func = function(ent, dl, origin)
            make_dlight(-1,-1,-1)
            ent:DoSound( Sound("quake2/weapons/disint2.wav") )
        end,
    },
    {
        frames = {
            MZ2_WIDOW_PLASMABEAM,
            MZ2_WIDOW2_BEAMER_1,
            MZ2_WIDOW2_BEAMER_2,
            MZ2_WIDOW2_BEAMER_3,
            MZ2_WIDOW2_BEAMER_4,
            MZ2_WIDOW2_BEAMER_5,
            MZ2_WIDOW2_BEAM_SWEEP_1,
            MZ2_WIDOW2_BEAM_SWEEP_2,
            MZ2_WIDOW2_BEAM_SWEEP_3,
            MZ2_WIDOW2_BEAM_SWEEP_4,
            MZ2_WIDOW2_BEAM_SWEEP_5,
            MZ2_WIDOW2_BEAM_SWEEP_6,
            MZ2_WIDOW2_BEAM_SWEEP_7,
            MZ2_WIDOW2_BEAM_SWEEP_8,
            MZ2_WIDOW2_BEAM_SWEEP_9,
            MZ2_WIDOW2_BEAM_SWEEP_10,
            MZ2_WIDOW2_BEAM_SWEEP_11,
        },
        func = function(ent, dl, origin)
            make_dlight(1,1,0)
            -- (dl.radius = 300 + randk() & 100)
            -- dl.die = cl.time + 200
        end,
    }
}

local functor_lookup = {}

for _,v in ipairs(functors) do
    for _,f in ipairs(v.frames) do
        functor_lookup[f] = v.func
    end
end

function CL_AddMuzzleFlash()

    local idx = MSG_ReadShort()
    local ent = Entity(idx)

    local weapon = MSG_ReadByte()
    local silenced = bit.band(weapon, MZ_SILENCED) ~= 0
    weapon = bit.band(weapon, bit.bnot(MZ_SILENCED))

    local volume = 1
    if silenced then volume = 0.2 end
    if not IsValid(ent) then return end

    if weapon == MZ_CHAINGUN1 then
        ent:EmitSound(("quake2/weapons/machgf%ib.wav"):format( math.random(1,5) ), 75, 100, volume)
    elseif weapon == MZ_CHAINGUN2 then
        ent:EmitSound(("quake2/weapons/machgf%ib.wav"):format( math.random(1,5) ), 75, 100, volume)
    elseif weapon == MZ_CHAINGUN3 then
        ent:EmitSound(("quake2/weapons/machgf%ib.wav"):format( math.random(1,5) ), 75, 100, volume)
    elseif weapon == MZ_RAILGUN then
        ent:EmitSound("quake2/weapons/railgf1a.wav", 75, 100, volume)
    elseif weapon == MZ_GRENADE then
        ent:EmitSound("quake2/weapons/grenlf1a.wav", 75, 100, volume, CHAN_WEAPON)
        timer.Simple(0.1, function()
            ent:EmitSound("quake2/weapons/grenlr1b.wav", 75, 100, volume, CHAN_AUTO)
        end)
    elseif weapon == MZ_HYPERBLASTER then
        ent:EmitSound("quake2/weapons/hyprbf1a.wav", 75, 100, volume, CHAN_WEAPON)
    else
        print("Unknown weapon type for AddMuzzleFlash: " .. tostring(weapon))
    end

end

function CL_AddMuzzleFlash2()

    local idx = MSG_ReadShort()
    local ent = Entity(idx)
    if not IsValid(ent) then print("Flash on invalid entity: " .. idx) return end

    local ed = level_get_edict_data(idx)
    local flash_number = MSG_ReadByte()

    --print("recv flash: " .. tostring(flash_number) .. " : " .. tostring(ent))

    local angles = ed.new_angles
    local pos = ed.new_origin

    local forward = angles:Forward()
    local right = angles:Right()
    local up = angles:Up()

    local flash = monster_flash_offset[flash_number] * QUAKE2_SCALE

    local origin = Vector(pos)
    origin.x = origin.x + forward.x * flash.x + right.x * flash.y
    origin.y = origin.y + forward.y * flash.x + right.y * flash.y
    origin.z = origin.z + forward.z * flash.x + right.z * flash.y + flash.z

    dlight_org = origin

    local functor = functor_lookup[flash_number]
    if functor then 
        functor(ent, nil, origin) 
    else
        print("No functor for flash type: " .. tostring(flash_number))
    end

end