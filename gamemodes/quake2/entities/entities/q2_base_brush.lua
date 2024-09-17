module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Generic Brush"
ENT.Author = "Zak"
ENT.IsBrush = true
ENT.DebugColor = Color(255,0,0)
ENT.DebugAsTranslucent = false
ENT.UseSourceAnalog = false
ENT.SourceAnalogClass = "func_door"
ENT.ShouldCreateClientPhysics = false
ENT.IsRotating = false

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
        self.q2_angles = self.q2_angles or self:GetAngles()
        
        if not self.UseSourceAnalog then
            if self.model ~= nil then
                self:SetModel( self.model )
                self:QSetAngles(Angle(0,0,0))
                self:SetSolid(SOLID_VPHYSICS)
                self:SetMoveType(MOVETYPE_NONE)
                self.mins, self.maxs = self:GetCollisionBounds()
                self.size = self.maxs - self.mins
                self.center = (self.mins + self.maxs) / 2
            end
        else
            self:SetSolid(SOLID_NONE)
            self:SetMoveType(MOVETYPE_NONE)

            -- brush SENTS don't really like being physical moving objects
            -- the player tends to get stuck or phase through them

            -- But by making a func_door and opening it VERY slowly,
            -- we can manipulate its velocity to control it like a SENT
            self.analog = ents.Create(self.SourceAnalogClass)
            self.analog:SetKeyValue("model", self.model)
            self:PreInitAnalog(self.analog)
            self.analog:SetPos( self.origin )
            self.analog:SetOwner( self )
            self.analog:Spawn()

            self:SetAnalogEntity(self.analog)
            
            self.mins, self.maxs = self.analog:GetCollisionBounds()
            self.size = self.maxs - self.mins
            self.center = (self.mins + self.maxs) / 2

            self:PostInitAnalog(self.analog)
        end

    end

    if CLIENT then

        if not self.UseSourceAnalog then
            self:InitClientPhysics(self)
        end

    end

end

function ENT:OnRemove()

    if IsValid(self.analog) then
        self.analog:Remove()
    end
    BaseClass.OnRemove(self)

end

function ENT:InitClientPhysics(target)

    local mins, maxs = target:GetCollisionBounds()
    self.size = (maxs - mins)

    if not self.ShouldCreateClientPhysics then return end

    local contents = target:GetModelContents()
    if bit.band(contents, CONTENTS_SOLID) ~= 0 then

        target:PhysicsInitShadow(true, true)
        local phys = target:GetPhysicsObject()
        if IsValid(phys) then
            self.has_client_physics = true
            self.client_physics_target = target
            phys:EnableMotion(false)
            --print("INITIALIZED CL_PHYSICS ON: " .. tostring(self))
        else
            --print("FAILED CL_PHYSICS ON: " .. tostring(self))
        end

    end

end

function ENT:SetupDataTables()

    BaseClass.SetupDataTables(self)
    self:NetworkVar( "Entity", 0, "AnalogEntity" )

end

function ENT:PreInitAnalog(analog)

end

function ENT:PostInitAnalog(analog)

    analog:SetSaveValue("speed", 0.00001)
    analog:SetSaveValue("m_bForceClosed", true)
    analog:SetSaveValue("m_flBlockDamage", 0)
    analog:SetSaveValue("m_vecPosition1", Vector(0,0,0))
    analog:SetSaveValue("m_vecPosition2", Vector(0,0,1000))
    analog:Fire("open")
    analog:SetLocalVelocity(Vector(0,0,0))
    analog:SetLocalAngularVelocity(Angle(0,0,0))

end

function ENT:Draw()

    local autoanim = math.floor(2 * (level.time / 1000))
    local ed = level_get_edict_data(self:EntIndex())
    if self:HasFlagFX(EF_ANIM01) then
        ed.new_frame = bit.band(autoanim, 1)
    elseif self:HasFlagFX(EF_ANIM23) then
        ed.new_frame = 2 + bit.band(autoanim, 1)
    elseif self:HasFlagFX(EF_ANIM_ALL) then
        ed.new_frame = autoanim
    elseif self:HasFlagFX(EF_ANIM_ALLFAST) then
        ed.new_frame = math.floor(level.time / 100)
    end

    if not self.UseSourceAnalog then self:DrawModel() end

    if cvar_ent_show_boxes:GetBool() then
        local mins, maxs = self:GetCollisionBounds()
        render.DrawWireframeBox(self:GetPos(), Angle(0,0,0), mins, maxs, Color(255,100,100))
    end

end

--TODO: Temporary
function ENT:Touch( ent )

    if self.touch then
        self._pending_touches = self._pending_touches or {}
        if not table.HasValue(self._pending_touches, ent) then
            self._pending_touches[#self._pending_touches+1] = ent
        end
    end

end

function ENT:QThink()

    if self.touch then
        self._pending_touches = self._pending_touches or {}
        for i=#self._pending_touches, 1, -1 do
            self.touch(self, self._pending_touches[i], {})
            table.remove(self._pending_touches, i)
        end
    end

    BaseClass.QThink(self)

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

    EmitSound(snd, self.center, (self.analog or self):EntIndex(), chan or CHAN_AUTO, 1, atten or 75, 0, 100, 0)

end

if CLIENT then

    function ENT:Think()

        BaseClass.Think(self)

        local analog = self:GetAnalogEntity()
        if IsValid(analog) and not IsValid(self.client_physics_target) then
            if not self.tried_init_client_physics then
                self:InitClientPhysics(analog)
                self.tried_init_client_physics = true
            end
        end

        if self.has_client_physics then

            local phys = self.client_physics_target:GetPhysicsObject()
            if IsValid(phys) then

                phys:UpdateShadow(self.client_physics_target:GetPos(), self.client_physics_target:GetAngles(), FrameTime())
                --phys:SetPos(self.client_physics_target:GetPos())
                --phys:SetAngles(self.client_physics_target:GetAngles())

            end
        end

    end

    cvar_brush_dbg_color = CreateConVar("q2_cl_show_brushents", "0", FCVAR_NONE, "Show debug coloring on brush entities")
    cvar_brush_dbg_unlit = CreateConVar("q2_cl_unlit_brushents", "0", FCVAR_NONE, "Color brush entities as unlit")
    cvar_brush_dbg_filter = CreateConVar("q2_cl_filter_brushents", "", FCVAR_NONE, "Only draw specific brush entities of this class or targetname")
    cvar_brush_dbg_showbounds = CreateConVar("q2_cl_show_brushbounds", "0", FCVAR_NONE, "Show bounding boxes on brush entities")

    local matcolor = CreateMaterial("brushdbg_mat", "LightmappedGeneric", {})
    local matcolorunlit = CreateMaterial("brushdbg_matunlit", "UnlitGeneric", {})

    local matcolor_trans = CreateMaterial("brushdbg_mat2", "LightmappedGeneric", {
        ["$translucent"] = "1",
        ["$alpha"] = "0.5",
    })

    matproxy.Add({
        name = "BrushAnimate",
        init = function( self, mat, values )
            self.ResultTo = values.resultvar
        end,
        bind = function( self, mat, ent )
            if IsValid(ent) then
                local owner = ent:GetOwner()
                if IsValid(owner) then ent = owner end
            end
            local ed = level_get_edict_data( ent:EntIndex() )
            if ed.new_frame then
                local num_frames = mat:GetInt("$numframes")
                mat:SetInt(self.ResultTo, ed.new_frame % num_frames )
            end
        end,
    })

    function draw_brush_entities()
    
        local colorize = cvar_brush_dbg_color:GetInt() ~= 0
        local names = cvar_ent_show_names:GetInt() ~= 0
        local unlit = cvar_brush_dbg_unlit:GetInt() ~= 0
        local filter = cvar_brush_dbg_filter:GetString()
        local showbounds = cvar_brush_dbg_showbounds:GetInt() ~= 0
        for _,v in ipairs(ents.GetAll()) do
            if v.IsBrush and v.transmit_state and not v.UseSourceAnalog then
                
                if filter ~= "" then
                    if v:GetClass() ~= filter then continue end
                end
                if colorize then
                    local c = v.DebugColor
                    local m = v.DebugAsTranslucent and matcolor_trans or matcolor
                    if unlit then m = matcolorunlit end
                    m:SetVector("$color", Vector(c.r/255,c.g/255,c.b/255))
                    render.BrushMaterialOverride(m) 
                end
                if showbounds then
                    local mins, maxs = v:GetCollisionBounds()
                    render.SetMaterial(matcolorunlit)
                    render.DrawBox(Vector(0,0,0), Angle(0,0,0), mins, maxs, v.DebugColor)
                end
                v:Draw()
                v.flashlight_func = v.flashlight_func or function() v:Draw() end
                render.RenderFlashlights( v.flashlight_func )
                if colorize then render.BrushMaterialOverride(nil) end

            end
        end

    end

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

    function ENT:QPostFrame()

        self:RunPhysics()

    end

    function ENT:RunPhysics()

        -- So the approach here is to move the brush to where it was
        -- at the beginning of the virtual tick, and give it velocity to 
        -- move in realtime to the current origin.
        if self.PhysVirtual and self.PhysVirtualSync then

            local ed = level.edict_data[self.index]
            local target = self
            if self.UseSourceAnalog then target = self.analog end

            local ax,ay,az = self.angles:Unpack()
            temp_angle:SetUnpacked(ax,ay,az)
            if self.UseSourceAnalog then
                if not self.IsRotating then target:SetPos( ed.prev_origin ) end
                --self.origin = self.analog:GetPos()
                --[[if self:GetClass() == "q2_func_water" then
                    print("WATER: [" .. self:EntIndex() ..  "] pos: " .. tostring(self.origin) .. " vel: " .. tostring(self.velocity))
                end]]
            else
                target:QSetPos( ed.prev_origin )
            end
            target:SetAngles( temp_angle )
        
        end

        if self.PhysVirtual then

            local ed = level.edict_data[self.index]
            local target = self
            if self.UseSourceAnalog then target = self.analog end

            local vel = ed.prev_velocity
            if ed.prev_origin == self.origin then
                vel = vec3_origin
            end

            local ax,ay,az = self.avelocity:Unpack()
            temp_angle:SetUnpacked(ax,ay,az)
            temp_angle:Mul(level.relative_time_correction)
            target:SetLocalVelocity( vel * level.relative_time_correction )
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