--!strict
-- Finisher Pedang Raksasa: Berserker Armor merambat menutup tubuh, lalu mengamuk:
-- menyeruduk, mencongkel musuh ke udara, menggilas, membanting, dan menancapkan pedang ke tubuhnya.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local CameraFX = require(script.Parent.CameraFX)
local Config = require(script.Parent.SwordConfig)
local BerserkerArmor = require(script.Parent.BerserkerArmor)
local SwordFX = require(script.Parent.SwordFX)

local BLOOD = Color3.fromRGB(255, 36, 30)
local CRASH = 0.14 -- lama musuh jatuh setelah dibanting

local BerserkScene = {}

local function smoke(parent: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(38, 8, 12), Color3.fromRGB(8, 6, 10))
	emitter.LightInfluence = 0
	emitter.Size = NumberSequence.new(1.2, 3.6)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Speed = NumberRange.new(2, 5)
	emitter.Acceleration = Vector3.new(0, 7, 0)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 26
	emitter.Parent = parent
	return emitter
end

local function shockRing(position: Vector3, size: number)
	local ring = SwordFX.neon(Vector3.one * 2, CFrame.new(position), BLOOD)
	ring.Shape = Enum.PartType.Ball
	ring.Material = Enum.Material.ForceField
	SwordFX.fade(ring, 0.6, { Size = Vector3.one * size, Transparency = 1 })
end

function BerserkScene.direct(ctx: any): any
	local at, root, poses, ult, involved = ctx.at, ctx.root, ctx.poses, ctx.ult, ctx.involved
	local torso = ctx.character:FindFirstChild("UpperTorso") or root
	local head = ctx.character:FindFirstChild("Head") or root
	local armor = BerserkerArmor.new(ctx.character)
	local fog = smoke(torso)
	-- Lampu depan memperlihatkan detail zirah, lampu merah di belakang membentuk siluetnya.
	local lights = {}
	for _, info in {
		{ Vector3.new(-2.6, 2.4, -4.2), Color3.fromRGB(226, 230, 255), 1.5, 14 },
		{ Vector3.new(2.5, 2.8, 3), BLOOD, 3, 12 },
	} do
		local point = Instance.new("Attachment")
		point.Position = info[1]
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range = info[2], 0, info[4]
		light.Parent = point
		point.Parent = root
		TweenService:Create(light, TweenInfo.new(0.4), { Brightness = info[3] }):Play()
		table.insert(lights, point)
	end
	local wind = 0
	local calm = GuiService.ReducedMotionEnabled
	local start = ctx.base * CFrame.new(0, 0, ult.startDistance)
	local feet = ctx.ground * CFrame.new(0, 0, ult.startDistance)

	local grade: ColorCorrectionEffect?
	if involved then
		local effect = Instance.new("ColorCorrectionEffect")
		effect.Parent = Lighting
		TweenService:Create(effect, TweenInfo.new(0.5), {
			Brightness = -0.05, Contrast = 0.16, TintColor = Color3.fromRGB(255, 230, 226),
		}):Play()
		grade = effect
	end
	local function shake(amount: number)
		if involved then
			CameraFX.shake(amount)
		end
	end

	-- 1. Pedang ditancapkan, jantung berdegup.
	at(0.28, function()
		SwordFX.shockwave(feet * CFrame.new(0, 0, -1.6), 0.35)
		SwordFX.play("GreatSlam", root)
		shake(0.4)
	end)
	for _, t in { 0.05, 0.62, 1.05 } do
		at(t, function()
			SwordFX.play("Heartbeat", root)
		end)
	end

	-- 2. Zirah merambat dari kaki ke kepala.
	at(0.42, function()
		SwordFX.play("ArmorGrow", root)
	end)
	for i, group in { { "Foot", "Shin" }, { "Thigh" }, { "Pelvis" }, { "Chest", "ChestGlow" }, { "Pauldron" }, { "Gauntlet", "Hand" }, { "Cape" } } do
		at(0.36 + i * 0.12, function()
			for _, name in group do
				armor:attach(name)
			end
			SwordFX.play("ArmorSnap", torso)
			SwordFX.play("ArmorCrack", torso)
			shake(0.2)
		end)
	end

	-- 3. Helm menutup, rahang mengatup, mata menyala.
	at(1.3, function()
		armor:attach("Helm")
		armor:attach("Jaw")
		SwordFX.play("ArmorSnap", head)
		shake(0.25)
	end)
	at(1.62, function()
		armor:setJaw(4)
		SwordFX.play("ArmorHelm", head)
		shake(0.45)
	end)
	at(1.7, function()
		armor:attach("HelmGlow")
		SwordFX.glint(head, true)
	end)

	-- 4. Auman.
	at(ult.roarAt, function()
		poses:Play(ult.roarClip)
		armor:setJaw(-34)
		wind = 1
		SwordFX.play("Roar", head)
		SwordFX.play("RoarLow", root)
		SwordFX.shockwave(feet, 0.8)
		shockRing(torso.Position, 26)
		fog.Rate = 34
		ctx.targetPoses:Play(Config.FlinchHeavy)
		shake(0.9)
		if grade and not calm then
			grade.Brightness = 0.25
			TweenService:Create(grade, TweenInfo.new(0.35), { Brightness = 0 }):Play()
		end
	end)
	for i = 1, 3 do
		at(ult.roarAt + i * 0.13, function()
			shake(0.45)
			shockRing(torso.Position, 16)
		end)
	end

	local body, target = ctx.body, ctx.target
	local low = ctx.frame:ToObjectSpace(ctx.ground).Y
	local function setTrail(enabled: boolean)
		if ctx.trail then
			ctx.trail.Enabled = enabled
		end
	end
	local function strike(heavy: boolean)
		SwordFX.hit(target, body.Position, heavy)
		SwordFX.play("GreatHit", body)
		SwordFX.burst(body.Position, BLOOD, 26, 34, 0.4)
	end

	-- 5. Menyeruduk; pedang yang diseret merobek tanah.
	at(ult.rushAt, function()
		poses:Play(ult.rushClip)
		armor:setEyeTrails(true)
		armor:setJaw(-16)
		SwordFX.play("RoarLow", root)
		SwordFX.play("ArmorGrow", root)
	end)
	for i = 0, 7 do
		at(ult.rushAt + 0.1 + i * 0.05, function()
			local tip = root.CFrame * CFrame.new(3.2, 0, 8.2)
			local point = Vector3.new(tip.X, ctx.ground.Y + 0.1, tip.Z)
			SwordFX.burst(point, Color3.fromRGB(255, 170, 90), 12, 24, 0.24)
			local scar = SwordFX.neon(Vector3.new(0.3, 0.06, 1.4), CFrame.new(point) * root.CFrame.Rotation, BLOOD)
			SwordFX.fade(scar, 1.4, { Size = Vector3.new(0.02, 0.06, 1.4), Transparency = 1 })
			shake(0.14)
		end)
	end

	-- 6. Congkelan ke udara.
	at(ult.launchAt - 0.15, function()
		poses:Play(ult.launchClip)
		setTrail(true)
		SwordFX.play("GreatSwing2", root)
	end)
	at(ult.launchAt, function()
		strike(true)
		SwordFX.shockwave(ctx.ground * CFrame.new(0, 0, 1), 0.7)
		ctx.targetPoses:Play(ult.limpClip)
		shake(0.8)
	end)

	-- 7. Roda gergaji di udara.
	at(ult.leapAt, function()
		poses:Play(ult.wheelClip)
		SwordFX.play("UltLeap", root)
	end)
	for _, t in ult.wheelHits do
		at(t - 0.05, function()
			SwordFX.play("GreatSpin", root)
			armor:afterimage()
		end)
		at(t, function()
			strike(false)
			shockRing(body.Position, 9)
			shake(0.45)
		end)
	end

	-- 8. Bantingan: musuh melesat ke tanah dan meninggalkan kawah.
	at(ult.hammerAt - 0.22, function()
		poses:Play(ult.hammerClip)
		armor:setJaw(-34)
		SwordFX.play("GreatSwing1", root)
	end)
	at(ult.hammerAt, function()
		strike(true)
		shake(0.7)
	end)
	at(ult.hammerAt + CRASH, function()
		SwordFX.shockwave(ctx.ground, 1.1)
		SwordFX.play("GreatSlam", body)
		shake(0.75)
	end)

	-- 9. Menukik dan menancapkan pedang (pukulan akhir ditangani UltimateScene di impactTime).
	at(ult.impactTime - 0.43, function()
		poses:Play(ult.impaleClip)
		SwordFX.play("Roar", head)
	end)
	at(ult.diveAt, function()
		SwordFX.play("GreatSpin", root)
		armor:afterimage()
	end)
	at(ult.diveAt + 0.12, function()
		armor:afterimage()
	end)
	at(ult.impactTime, function()
		setTrail(false)
		shockRing(ctx.ground.Position, 30)
		wind = 0.3
		if grade then
			TweenService:Create(grade, TweenInfo.new(0.6), { Brightness = 0, Contrast = 0.08 }):Play()
		end
	end)
	at(ult.impactTime + 0.42, function()
		SwordFX.play("RoarLow", head)
		shake(0.4)
	end)

	-- 10. Zirah pecah menjadi bara.
	at(ult.shatterAt, function()
		armor:setEyeTrails(false)
		armor:shatter()
		fog.Enabled = false
		SwordFX.play("ArmorBreak", root)
		shake(0.35)
		if grade then
			TweenService:Create(grade, TweenInfo.new(0.4), { Contrast = 0, TintColor = Color3.new(1, 1, 1) }):Play()
		end
	end)

	-- Ketinggian musuh di atas posisi berdirinya; di tanah ia terbaring.
	local lying = low + 0.6
	local function victimAt(t: number): CFrame
		if t < ult.launchAt then
			return CFrame.identity
		elseif t < ult.hammerAt then
			local a = math.clamp((t - ult.launchAt) / 0.5, 0, 1)
			local spin = -110 * (1 - (1 - a) ^ 2)
			for _, hit in ult.wheelHits do
				spin -= 55 * math.clamp((t - hit) / 0.16, 0, 1)
			end
			return CFrame.new(0, 10 * (1 - (1 - a) ^ 3), -0.4 * a) * CFrame.Angles(math.rad(spin), 0, 0)
		elseif t < ult.hammerAt + CRASH then
			local a = ((t - ult.hammerAt) / CRASH) ^ 1.5
			return CFrame.new(0, 10 + (lying - 10) * a, -0.4 * (1 - a)) * CFrame.Angles(math.rad(-275 + 185 * a), 0, 0)
		end
		local bounce = math.max(0, math.sin(math.clamp((t - ult.hammerAt - CRASH) / 0.3, 0, 1) * math.pi)) * 0.9
		-- Musuh yang selamat bangkit lagi sebelum adegan selesai.
		local rise = math.clamp((t - ult.shatterAt) / 0.45, 0, 1)
		return CFrame.new(0, (lying + bounce) * (1 - rise), 0) * CFrame.Angles(math.rad(-90 * (1 - rise)), 0, 0)
	end
	local function attackerAt(t: number): CFrame
		if t < ult.rushAt + 0.08 then
			return CFrame.new(0, 0, ult.startDistance)
		elseif t < ult.leapAt then
			local a = math.clamp((t - ult.rushAt - 0.08) / 0.42, 0, 1) ^ 1.6
			return CFrame.new(0, 0, ult.startDistance + (3.4 - ult.startDistance) * a)
		elseif t < ult.hammerAt + 0.06 then
			local a = 1 - (1 - math.clamp((t - ult.leapAt) / 0.36, 0, 1)) ^ 3
			local lift = 1.6 * math.clamp((t - ult.wheelHits[3]) / 0.25, 0, 1)
			return CFrame.new(0, 10.2 * a + lift, 3.4)
		elseif t < ult.diveAt then
			local a = 1 - (1 - (t - ult.hammerAt - 0.06) / (ult.diveAt - ult.hammerAt - 0.06)) ^ 2
			return CFrame.new(0, 11.8 + 2.4 * a, 3.4 - 1.8 * a)
		end
		local a = math.clamp((t - ult.diveAt) / (ult.impactTime - ult.diveAt), 0, 1) ^ 1.8
		local back = math.clamp((t - ult.shatterAt - 0.1) / 0.4, 0, 1)
		return CFrame.new(0, 14.2 * (1 - a), 1.6 + (ult.endDistance - 1.6) * back)
	end
	-- Kamera serangan, relatif ke posisi berdiri musuh.
	local function attackView(t: number): (Vector3, Vector3, number)
		local me, foe = attackerAt(t).Position, victimAt(t).Position
		if t < ult.launchAt - 0.14 then
			local a = (t - ult.rushAt) / 0.5
			return Vector3.new(-5 + a, -1.9, -2.5 + a), me + Vector3.new(0, -0.4, 0), 60 + 8 * a
		elseif t < ult.leapAt + 0.12 then
			return Vector3.new(-6.5, -2.2, 3.5), Vector3.new(0, foe.Y * 0.62 + 0.6, 1.4), 74
		elseif t < ult.hammerAt - 0.12 then
			local angle = math.rad(-70 - 75 * (t - ult.leapAt))
			return Vector3.new(math.sin(angle) * 14, 8.2, 1.5 + math.cos(angle) * 14), Vector3.new(0, 10.4, 1.6), 64
		elseif t < ult.diveAt - 0.08 then
			return Vector3.new(-17, 3, 5), Vector3.new(0, 6.6, 1.4), 74
		elseif t < ult.impactTime then
			return Vector3.new(-3.4, -2, -4.6), me * Vector3.new(1, 0.85, 1) + Vector3.new(0, 0.6, 0), 60
		end
		local a = 1 - (1 - math.clamp((t - ult.impactTime) / 1.2, 0, 1)) ^ 2
		return Vector3.new(-8.6 + 1.6 * a, -0.9 + 0.7 * a, 0.4 - 1.6 * a), Vector3.new(0, -0.6, 0.5), 60 - 8 * a
	end

	local home = ctx.frame
	local turned = CFrame.Angles(0, math.pi, 0)
	local roll = 0
	return {
		attacker = attackerAt,
		update = function(t: number, dt: number)
			armor:update(dt, wind)
			-- Badan musuh tetap diam di server; hanya tampilannya yang digerakkan selama ia masih hidup.
			if body.Parent and body.Anchored and ctx.victim.Health > 0 then
				body.CFrame = home * victimAt(t) * turned
			end
		end,
		camera = function(t: number): (CFrame?, number?)
			if t >= ult.rushAt then
				local from, to, fov = attackView(t)
				return CFrame.lookAt(home * from, home * to), fov
			end
			local eye = head.Position
			if t < 0.42 then
				local a = t / 0.42
				return CFrame.lookAt((start * CFrame.new(2.6, -1.4, -6 + a)).Position, start.Position + Vector3.new(0, 0.2, 0)), 58
			elseif t < 1.28 then
				-- Naik dari kaki ke dada mengikuti zirah yang tumbuh.
				local a = (t - 0.42) / 0.86
				local angle = math.rad(-38 + 80 * a)
				local from = start * CFrame.Angles(0, angle, 0) * CFrame.new(0, -1.9 + 2.3 * a, -5.7)
				return CFrame.lookAt(from.Position, start.Position + Vector3.new(0, -1.7 + 1.5 * a, 0)), 56
			elseif t < ult.roarAt then
				local a = (t - 1.28) / (ult.roarAt - 1.28)
				local from = eye + start:VectorToWorldSpace(Vector3.new(1.5 - 0.5 * a, -0.25, -4.6 + 0.7 * a))
				return CFrame.lookAt(from, eye + Vector3.new(0, 0.1, 0)), 48 - 6 * a
			end
			local a = math.clamp((t - ult.roarAt) / 0.5, 0, 1)
			local ease = 1 - (1 - a) ^ 3
			roll = math.sin(t * 38) * 1.2 * (1 - a)
			local from = start * CFrame.new(-2.6 - 1.4 * ease, -0.5, -4.2 - 1.2 * ease)
			return CFrame.lookAt(from.Position, start.Position + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(if calm then 0 else roll)), 62 + 14 * ease
		end,
		stop = function()
			if body.Parent and body.Anchored and ctx.victim.Health > 0 then
				body.CFrame = home * turned
			end
			armor:shatter()
			for _, point in lights do
				point:Destroy()
			end
			fog.Enabled = false
			game:GetService("Debris"):AddItem(fog, 1.2)
			if grade then
				local effect = grade
				TweenService:Create(effect, TweenInfo.new(0.25), { Brightness = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }):Play()
				game:GetService("Debris"):AddItem(effect, 0.3)
			end
		end,
	}
end

return BerserkScene
