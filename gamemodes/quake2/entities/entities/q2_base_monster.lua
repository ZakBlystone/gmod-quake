module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.m_iClass = CLASS_COMBINE
ENT.Type = "ai"
ENT.Base = "q2_base_model"
ENT.Skin_Num = 0
ENT.Animated = true
ENT.ShouldGib = true
ENT.UseGeneratedHitboxModel = true

-- FRAME_ regex: #define FRAME_(\w+) (\d+)
-- mframe_t (\w+).*
-- ENT.$1 = mframes{