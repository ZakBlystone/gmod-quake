module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Generic Brush"
ENT.Author = "Zak"
ENT.IsBrush = true
ENT.DebugColor = Color(255,0,0)
ENT.DebugAsTranslucent = false
ENT.UseDoorHack = false

function ENT:UpdateTransmitState()
    if cvar_ent_show_names and cvar_ent_show_names:GetInt() ~= 0 and not self.NeverTransmitEventInDebug then
        return TRANSMIT_ALWAYS
    end
    if self:HasFlagSV( SVF_NOCLIENT ) then return TRANSMIT_NEVER end

    return TRANSMIT_ALWAYS
end

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.q2_angles = self:GetAngles()
        
        if not self.UseDoorHack then
            if self.model ~= nil then
                self:SetModel( self.model )
                self:SetAngles(Angle(0,0,0))
                self:SetSolid(SOLID_BSP)
                self:SetMoveType(MOVETYPE_NONE)
            end
        else
            self:SetSolid(SOLID_NONE)
            self:SetMoveType(MOVETYPE_NONE)

            -- brush SENTS don't really like being physical moving objects
            -- the player tends to get stuck or phase through them

            -- But by making a func_door and opening it VERY slowly,
            -- we can manipulate its velocity to control it like a SENT
            self.analog = ents.Create("func_door")
            self.analog:SetKeyValue("model", self.model)
            self.analog:Spawn()
            self.analog:SetSaveValue("speed", 0.00001)
            self.analog:SetSaveValue("m_vecPosition1", Vector(0,0,0))
            self.analog:SetSaveValue("m_vecPosition2", Vector(0,0,1000))
            self.analog:Fire("open")
            self.analog:SetLocalVelocity(Vector(0,0,0))
            self.analog:SetLocalAngularVelocity(Angle(0,0,0))
        end

    end

    local mins, maxs = self:GetCollisionBounds()
    self.size = (maxs - mins)

end

function ENT:Draw()

    if not self.UseDoorHack then self:DrawModel() end

end

function ENT:DoSound( )

end

--TODO: Temporary
function ENT:Touch( ent )

    if self.touch then self.touch(self, ent, {}) end

end

function ENT:GetBrushPos()

    local mins, maxs = self:GetCollisionBounds()
    return (mins + maxs) / 2

end

function ENT:GetLocalBounds()

    local mins, maxs = self:GetCollisionBounds()
    local pos = (mins + maxs) / 2
    return mins - pos, maxs - pos

end

function ENT:DoSound( snd, chan, atten )

    if snd == nil then return end
    if type(snd) == "table" then
        snd = snd[math.random(1, #snd)]
    end

    local mins, maxs = self:GetCollisionBounds()
    EmitSound( snd, (mins + maxs) / 2, self:EntIndex(), chan or CHAN_AUTO, 1, atten or 75, 0, 100, 0 )
    --self:EmitSound(snd, atten or 75, 100, 1, chan or CHAN_VOICE)

end

if CLIENT then

    cvar_brush_dbg_color = CreateConVar("q2_cl_show_brushents", "0", FCVAR_NONE, "Show debug coloring on brush entities")

    local matcolor = CreateMaterial("brushdbg_mat", "LightmappedGeneric", {})

    local matcolor_trans = CreateMaterial("brushdbg_mat2", "LightmappedGeneric", {
        ["$translucent"] = "1",
        ["$alpha"] = "0.5",
    })

    hook.Add("PreDrawOpaqueRenderables", "q2_draw_brushes", function()
    
        local colorize = cvar_brush_dbg_color:GetInt() ~= 0
        local names = cvar_ent_show_names:GetInt() ~= 0
        for _,v in ipairs(ents.GetAll()) do
            if v.IsBrush and v.transmit_state and not v.UseDoorHack then
                
                if colorize then
                    local c = v.DebugColor
                    local m = v.DebugAsTranslucent and matcolor_trans or matcolor
                    m:SetVector("$color", Vector(c.r/255,c.g/255,c.b/255))
                    render.BrushMaterialOverride(m) 
                end
                v:Draw()
                if colorize then render.BrushMaterialOverride(nil) end

            end
        end

    end)

end


if SERVER then

    local temp_angle = Angle()
    function ENT:Think()
    
        if self.PhysVirtual then

            self:NextThink(CurTime())
            return true

        else

            BaseClass.Think(self)

        end
    
    end
    
    function ENT:QPreFrame()
    
        if self.PhysVirtual and self.PhysVirtualSync then

            local target = self
            if self.UseDoorHack then target = self.analog end

            local ax,ay,az = self.angles:Unpack()
            temp_angle:SetUnpacked(ax,ay,az)
            if self.UseDoorHack then
                target:SetPos( self.origin )
            else
                target:QSetPos( self.origin )
            end
            target:SetAngles( temp_angle )

        else

            if BaseClass.QPreFrame then BaseClass.QPreFrame(self) end

        end
    
    end
    
    function ENT:QPostFrame()
    
        if self.PhysVirtual then

            local target = self
            if self.UseDoorHack then target = self.analog end

            local ax,ay,az = self.avelocity:Unpack()
            temp_angle:SetUnpacked(ax,ay,az)
            temp_angle:Mul(level.relative_time_correction)
            target:SetLocalVelocity( self.velocity * level.relative_time_correction )
            target:SetLocalAngularVelocity( temp_angle)
            target:SetMoveType(_G.MOVETYPE_PUSH)
            target:SetSaveValue("m_flMoveDoneTime", CurTime() + 10)

            --[[if self:EntIndex() == 594 then
                print(self:QGetPos() - self.origin)
            end]]
    
        else

            BaseClass.QPostFrame(self)

        end

    end
    
end