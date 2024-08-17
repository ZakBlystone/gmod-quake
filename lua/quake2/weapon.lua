module("quake2", package.seeall)

PLAYER_NOISE_SELF = 0
PLAYER_NOISE_IMPACT = 1

function PlayerNoise(who, where, type)

	if not IsValid(who) or not who.client then return end
	local session = session_get()

	if type == PNOISE_WEAPON then

		if who.client.silencer_shots ~= 0 then
			who.client.silencer_shots = who.client.silencer_shots - 1
			return
		end

	end

	if session.deathmatch ~= 0 then return end
	if HasFlag(who, FL_NOTARGET) then return end

	local noise = nil
	if type == PNOISE_SELF or type == PNOISE_WEAPON then

		if level.framenum <= (level.sound_entity_framenum + 3) then return end
		if not IsValid(who.mynoise) then return end

		noise = who.mynoise
		level.sound_entity = noise
		level.sound_entity_framenum = level.framenum

	else

		if level.framenum <= (level.sound2_entity_framenum + 3) then return end
		if not IsValid(who.mynoise2) then return end

		noise = who.mynoise2
		level.sound2_entity = noise
		level.sound2_entity_framenum = level.framenum

	end

	noise:SetPos( where )
	noise.last_sound_time = level.time

end

function weapon_fire_grenade(self, start, aimdir, damage, speed, timer, damage_radius)

	local ent = ents.Create("q2_grenade")

	local ang = aimdir:Angle()
	local forward = ang:Forward()
	local right = ang:Right()
	local up = ang:Up()

	ent.velocity = aimdir * speed + up * (200 + util.crandom() * 10) + right * (util.crandom() * 10)
	ent.avelocity = Vector(300,300,300)
	ent.movetype = MOVETYPE_BOUNCE
	ent.clipmask = MASK_SHOT
	ent:SetFlagFX(EF_GRENADE)

	ent:SetOwner(self)
	ent.owner = self
	ent.delay = timer
	ent.speed = speed
	ent.aimdir = aimdir
	ent.dmg = damage
	ent.dmg_radius = damage_radius

	ent:SetPos(start)
	ent:Spawn()

end

function weapon_fire_grenade2(self, start, aimdir, damage, speed, timer, damage_radius, held)

	local ent = ents.Create("q2_grenade2")

	local ang = aimdir:Angle()
	local forward = ang:Forward()
	local right = ang:Right()
	local up = ang:Up()

	ent.velocity = aimdir * speed + up * (200 + util.crandom() * 10) + right * (util.crandom() * 10)
	ent.avelocity = Vector(300,300,300)
	ent.movetype = MOVETYPE_BOUNCE
	ent.clipmask = MASK_SHOT
	ent:SetFlagFX(EF_GRENADE)

	ent:SetOwner(self)
	ent.owner = self
	ent.delay = timer
	ent.speed = speed
	ent.aimdir = aimdir
	ent.dmg = damage
	ent.dmg_radius = damage_radius

	if held then
		ent.spawnflags = 3
	else
		ent.spawnflags = 1
	end

	ent:SetPos(start)
	ent:Spawn()

end

function weapon_fire_shotgun(self, start, aimdir, damage, kick, hspread, vspread, count, mod)

	for i=1, count do
		weapon_fire_lead(self, start, aimdir, damage, kick, TE_SHOTGUN, hspread, vspread, mod)
	end

end

function weapon_fire_bullet(self, start, aimdir, damage, kick, hspread, vspread, mod)
	
    weapon_fire_lead(self, start, aimdir, damage, kick, TE_GUNSHOT, hspread, vspread, mod)

end

function weapon_fire_lead(self, start, aimdir, damage, kick, te_impact, hspread, vspread, mod)

	local content_mask = bit.bor(MASK_SHOT, MASK_WATER)
	local water = false
	local water_start = start

	local tr = gi.trace(self:GetPos(), nil, nil, start, self, MASK_SHOT)

	if tr.fraction >= 1.0 then --tr.fraction >= 1.0

		local ang = aimdir:Angle()
		local forward = ang:Forward()
		local right = ang:Right()
		local up = ang:Up()

		local r = util.crandom() * hspread
		local u = util.crandom() * vspread
		local endpos = start + forward * 8192
		endpos = endpos + r * right
		endpos = endpos + u * up

		if bit.band(util.PointContents(start), MASK_WATER) ~= 0 then
			water = true
			content_mask = bit.band(content_mask, bit.bnot(MASK_WATER))
		end

		tr = gi.trace(start, nil, nil, endpos, self, content_mask)

		if bit.band(tr.contents, MASK_WATER) ~= 0 then

			local color = 0
			water_start = tr.endpos

			if start ~= tr.endpos then

				if bit.band(tr.contents, CONTENTS_WATER) ~= 0 then

					--TODO:
					--tr.surface->name == "*brwater"
					--SPLASH_BROWN_WATER
					color = SPLASH_BLUE_WATER

				elseif bit.band(tr.contents, CONTENTS_SLIME) ~= 0 then

					color = SPLASH_SLIME

				elseif bit.band(tr.contents, CONTENTS_AUX) ~= 0 then

					color = SPLASH_LAVA

				else

					color = SPLASH_UNKNOWN

				end

				if color ~= SPLASH_UNKNOWN then

					--TODO: send splash effect

				end

				--TODO: change bullet's course when it enters water

			end

			tr = gi.trace(water_start, nil, nil, endpos, self, MASK_SHOT)

		end

	end

	if tr.fraction < 1.0 then


		if IsValid(tr.ent) and (tr.ent.takedamage or true) then

			local dir = (tr.endpos - start):GetNormalized()
			T_Damage(tr.ent, self, self, dir, tr.endpos, tr.plane.normal, damage, kick, DAMAGE_BULLET, mod )

		else

			--TODO: sky check
			gi.WriteByte(svc_temp_entity)
			gi.WriteByte(te_impact)
			gi.WritePosition(tr.endpos)
			gi.WriteDir(tr.plane.normal)
			gi.multicast(tr.endpos, MULTICAST_PVS)

		end

	end

	-- TODO: Placeholder
    --[[self:FireBullets({
        Src = start,
        Attacker = self:GetOwner(),
        Damage = damage,
        Force = kick,
        Dir = (tr.endpos - start):GetNormalized(),
        Spread = Vector(0,0),
        IgnoreEntity = self:GetOwner(),
        Tracer = 0,
    })]]

	--TODO: Bubble trail : g_weapon.c : 306

end

function weapon_fire_rail(self, start, aimdir, damage, kick)

	local endpos = start + aimdir * 8192
	local from = start
	local ignore = self
	local water = false
	local mask = bit.bor(MASK_SHOT, CONTENTS_SLIME)
	local tr = nil

	for i=1, 1000 do
		if not IsValid(ignore) then break end

		tr = gi.trace(from, nil, nil, endpos, ignore, mask)

		if bit.band(tr.contents, CONTENTS_SLIME) ~= 0 then
			mask = bit.band(mask, bit.bnot(CONTENTS_SLIME))
			water = true
		else
			if IsValid(tr.ent) then
				if HasFlagSV(tr.ent, SVF_MONSTER) or tr.ent.client or tr.ent:GetSolid() == SOLID_BBOX then
					ignore = tr.ent
				else
					ignore = nil
				end

				if tr.ent ~= self and tr.ent.takedamage ~= 0 then
					T_Damage(tr.ent, self, self, aimdir, tr.endpos, tr.plane.normal, damage, kick, 0, MOD_RAILGUN)
				else
					ignore = nil
				end
			end
		end

		from = tr.endpos
	end

	gi.WriteByte(svc_temp_entity)
	gi.WriteByte(TE_RAILTRAIL)
	gi.WritePosition(start)
	gi.WritePosition(tr.endpos)
	gi.multicast(self.origin, MULTICAST_PHS)

	if water then
		gi.WriteByte(svc_temp_entity)
		gi.WriteByte(TE_RAILTRAIL)
		gi.WritePosition(start)
		gi.WritePosition(tr.endpos)
		gi.multicast(self.origin, MULTICAST_PHS)
	end

	if self.client then
		PlayerNoise(self, tr.endpos, PNOISE_IMPACT)
	end

end

function weapon_fire_rocket(self, start, dir, damage, speed, damage_radius, radius_damage)

	local ent = ents.Create("q2_rocket")
	ent:SetOwner(self)
	ent.delay = 2.5
	ent.aimdir = dir
	ent.movedir = dir
	ent.velocity = speed * dir
	ent.radius_dmg = radius_damage
	ent.dmg_radius = damage_radius
	ent.dmg = damage
	ent:SetPos(start)
	ent:Spawn()

end

function weapon_fire_bfg(self, start, dir, damage, speed, damage_radius)

	local ent = ents.Create("q2_bfg_shot")
	ent:SetOwner(self)
	ent.aimdir = dir
	ent.movedir = dir
	ent.velocity = speed * dir
	ent.radius_dmg = damage
	ent.dmg_radius = damage_radius
	ent.dmg = damage
	ent:SetPos(start)
	ent:Spawn()

end

function weapon_fire_blaster(self, start, dir, damage, speed, effect, hyper)

	local ent = ents.Create("q2_bolt")
	ent:SetOwner(self)
	ent.effect = effect
	ent.dmg = damage
	ent.speed = speed
	ent.aimdir = dir

	if hyper then ent.spawnflags = 1 end

	ent:SetPos(start)
	ent:Spawn()

end