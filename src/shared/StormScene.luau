--!strict
-- Finisher Palu Petir: petir menyambar palu, palu dilempar dan menyeret musuh ke awan badai,
-- musuh disambar bertubi-tubi, lalu dihantamkan ke bumi. Penyerang tidak pernah beranjak.

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local CameraFX = require(script.Parent.CameraFX)
local Config = require(script.Parent.SwordConfig)
local SwordFX = require(script.Parent.SwordFX)
local ThrowFX = require(script.Parent.ThrowFX)

local StormScene = {}

local CHEST = Vector3.new(0, 0.5, 0)
local TURN = CFrame.Angles(0, math.pi, 0)

function StormScene.direct(ctx: any): any
	local at, ult, root, poses = ctx.at, ctx.ult, ctx.root, ctx.poses
	local home, theme, body = ctx.frame, ctx.theme, ctx.body
	local start = ult.startDistance
	local lift = home:ToObjectSpace(ctx.base).Y
	local tool = ctx.character:FindFirstChild("Palu Petir")
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart
	local grabbed, landed = ult.hits[1], ult.impactTime
	local top = Vector3.new(0, ult.height, -5)
	local random = Random.new(9)
	local hammer: any = nil

	local function shake(amount: number)
		if ctx.involved then
			CameraFX.shake(amount)
		end
	end
	local function headOf(cframe: CFrame): Vector3
		return (cframe * CFrame.new(0, 1.85, 0)).Position
	end
	local function near(position: Vector3, spread: number): Vector3
		return position + Vector3.new(random:NextNumber(-spread, spread), random:NextNumber(-spread, spread), random:NextNumber(-spread, spread))
	end

	local dark: ColorCorrectionEffect? = nil
	local function sky(seconds: number, goal: { [string]: any })
		if dark then
			TweenService:Create(dark, TweenInfo.new(seconds), goal):Play()
		end
	end
	if ctx.involved then
		dark = Instance.new("ColorCorrectionEffect");
		(dark :: any).Parent = Lighting
	end

	-- Awan badai di atas arena.
	local cloud = SwordFX.neon(Vector3.new(64, 2, 64), home * CFrame.new(top + Vector3.new(0, 20, 0)), Color3.new())
	cloud.Transparency = 1
	local fog = Instance.new("ParticleEmitter")
	fog.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fog.Color = ColorSequence.new(Color3.fromRGB(116, 132, 168), Color3.fromRGB(58, 70, 100))
	fog.LightInfluence = 0
	fog.Size = NumberSequence.new(20, 30)
	fog.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.45), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) })
	fog.Lifetime = NumberRange.new(2, 3)
	fog.Speed = NumberRange.new(0, 3)
	fog.Rotation = NumberRange.new(0, 360)
	fog.RotSpeed = NumberRange.new(-14, 14)
	fog.Rate = 34
	fog.Parent = cloud
	fog:Emit(36)

	-- Lintasan korban, relatif ke kerangka adegan.
	local function victimAt(t: number): CFrame
		if t < grabbed then
			return TURN
		elseif t < ult.skyAt then
			local a = (t - grabbed) / (ult.skyAt - grabbed)
			return CFrame.new(Vector3.zero:Lerp(top, 1 - (1 - a) ^ 1.7)) * TURN * CFrame.Angles(math.rad(-28 * a), 0, 0)
		elseif t < ult.diveAt then
			local a = (t - ult.skyAt) / (ult.diveAt - ult.skyAt)
			return CFrame.new(top + Vector3.new(0, math.sin(a * math.pi) * 1.4, 0)) * TURN * CFrame.Angles(math.rad(-28 - 34 * a), math.rad(40 * a), 0)
		end
		local a = math.clamp((t - ult.diveAt) / (landed - ult.diveAt), 0, 1)
		return CFrame.new(top:Lerp(Vector3.zero, a ^ 1.6)) * TURN * CFrame.Angles(math.rad(-80 * (1 - a) ^ 0.5), 0, 0)
	end

	-- CFrame gagang palu selama lepas dari tangan (koordinat dunia).
	local spin = 0
	local function hammerAt(t: number): CFrame
		local hand = handle.CFrame
		local victim = (home * victimAt(t)).Position
		local toward = home:VectorToWorldSpace(Vector3.new(0, 0, -1))
		if t < ult.releaseAt then
			return CFrame.new(hand.Position) * root.CFrame.Rotation * CFrame.Angles(-spin, 0, 0)
		elseif t < grabbed then
			local a = (t - ult.releaseAt) / (grabbed - ult.releaseAt)
			local from = (ctx.base * CFrame.new(0.5, 0.9, start - 1.8)).Position
			return ThrowFX.tumble(from:Lerp(victim + Vector3.new(0, 0.3, 0) - toward * 1.5, a), toward, spin)
		elseif t < ult.skyAt then
			-- Kepala palu menekan dada korban ke atas.
			return ThrowFX.tumble(victim + Vector3.new(0, -0.9, 0) - toward * 1.2, Vector3.new(0, 1, 0) + toward * 0.4, 0)
		elseif t < ult.diveAt then
			local a = (t - ult.skyAt) / (ult.diveAt - ult.skyAt)
			return ThrowFX.tumble(victim + Vector3.new(0, -0.9 + 6.4 * math.min(1, a * 3), 0) - toward * 1.2 * (1 - a), toward, spin * 0.35)
		elseif t < landed then
			-- Turun seperti komet, muka palu ke bawah.
			return ThrowFX.tumble(victim + Vector3.new(0, 2.3, 0), Vector3.new(0, -1, 0) + toward * 0.001, 0)
		end
		local a = math.clamp((t - landed - 0.12) / (ult.catchAt - landed - 0.12), 0, 1)
		local from = (home * CFrame.new(0, 2.2, 0)).Position
		return ThrowFX.tumble(from:Lerp(headOf(hand), a) + Vector3.new(0, math.sin(a * math.pi) * 4, 0), toward, spin)
	end

	local eyes = {}
	for _ = 1, 2 do
		local eye = SwordFX.neon(Vector3.new(0.26, 0.13, 0.08), CFrame.new(0, -500, 0), theme.hot)
		eye.Transparency = 1
		table.insert(eyes, eye)
	end

	-- 1. Memanggil badai.
	at(0.04, function()
		sky(0.7, { TintColor = Color3.fromRGB(142, 164, 208), Brightness = -0.06, Contrast = 0.12 })
		SwordFX.play("StormRumble", root)
		ctx.targetPoses:Play(ult.fearClip)
	end)
	for i = 0, 3 do
		at(0.3 + i * 0.13, function()
			local head = headOf(handle.CFrame)
			SwordFX.bolt(head, near(head, 2.2), 4, 0.06, 0.4, 0.2, theme)
		end)
	end
	at(ult.boltAt, function()
		SwordFX.skyBolt(headOf(handle.CFrame), theme)
		SwordFX.shockwave(ctx.ground * CFrame.new(0, 0, start), 0.45, theme)
		for _, eye in eyes do
			eye.Transparency = 0
		end
		shake(0.8)
	end)

	-- 2. Palu diputar pada talinya, lalu dilempar.
	at(ult.whirlAt, function()
		poses:Play(ult.whirlClip)
		if tool then
			hammer = ThrowFX.projectile(tool, theme)
			hammer.trail.Enabled = false
		end
		SwordFX.play("HammerWhirl", root)
	end)
	at(ult.releaseAt - 0.1, function()
		poses:Play(ult.throwClip)
	end)
	at(ult.releaseAt, function()
		SwordFX.play("HammerLaunch", root)
		if hammer then
			hammer.trail.Enabled = true
		end
		shake(0.3)
	end)

	-- Cahaya petir supaya korban terbaca di dalam badai.
	local glow = Instance.new("PointLight")
	glow.Color = theme.main
	glow.Range = 26
	glow.Brightness = 0
	glow.Parent = body

	-- 3. Terseret ke awan.
	at(grabbed, function()
		ctx.targetPoses:Play(ult.draggedClip)
		glow.Brightness = 2.5
		SwordFX.hit(ctx.target, home * CHEST, true, theme)
		SwordFX.play("HammerHeavyHit", body)
		SwordFX.shockwave(ctx.ground, 0.5, theme)
		shake(0.7)
	end)
	for i = 2, #ult.hits do
		at(ult.hits[i], function()
			local victim = body.Position
			ctx.targetPoses:Play(ult.shockedClip)
			glow.Brightness = 9
			TweenService:Create(glow, TweenInfo.new(0.3), { Brightness = 2.5 }):Play()
			local above = victim + Vector3.new(random:NextNumber(-7, 7), 13, random:NextNumber(-7, 7))
			SwordFX.bolt(above, victim, 7, 0.34, 1.3, 0.34, theme)
			SwordFX.bolt(victim, near(victim - Vector3.new(0, 14, 0), 6), 7, 0.2, 1.5, 0.3, theme)
			for _ = 1, 3 do
				SwordFX.bolt(victim, near(victim, 4), 4, 0.08, 0.6, 0.24, theme)
			end
			SwordFX.hit(ctx.target, victim, false, theme)
			SwordFX.play(if i % 2 == 0 then "Lightning1" else "Lightning2", body)
			shake(0.5)
		end)
	end

	-- 4. Ditarik kembali ke bumi.
	at(ult.recallAt, function()
		poses:Play(ult.recallClip)
		SwordFX.play("Arc", root)
	end)
	at(ult.diveAt, function()
		ctx.targetPoses:Play(ult.fallClip)
		SwordFX.play("HammerFall", body)
	end)
	at(landed, function()
		local ground = ctx.ground.Position
		local pillar = SwordFX.neon(Vector3.new(90, 5, 5), CFrame.new(ground + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.pi / 2), theme.hot)
		pillar.Shape = Enum.PartType.Cylinder
		pillar.Transparency = 0.2
		SwordFX.fade(pillar, 0.55, { Size = Vector3.new(90, 0.2, 0.2), Color = theme.main, Transparency = 0.6 })
		for _ = 1, 4 do
			SwordFX.bolt(ground + Vector3.new(random:NextNumber(-12, 12), 52, random:NextNumber(-12, 12)), ground, 11, 0.4, 2.4, 0.5, theme)
		end
		SwordFX.arcs(ground, 14, 16, theme)
		SwordFX.play("Thunder", body)
		SwordFX.play("HammerQuake", body)
		if ctx.victim.Health > 0 then
			ctx.targetPoses:Play(Config.FlinchHeavy)
		end
		fog.Enabled = false
		sky(1.1, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Contrast = 0 })
	end)
	at(landed + 0.3, function()
		SwordFX.arcs(ctx.ground.Position, 8, 10, theme)
	end)

	-- 5. Palu pulang ke tangan.
	at(ult.catchAt, function()
		if hammer then
			hammer.destroy()
			hammer = nil
		end
		poses:Play(ult.endClip)
		SwordFX.play("HammerCatch", root)
		SwordFX.burst(headOf(handle.CFrame), theme.main, 34, 28, 0.3)
		shake(0.35)
	end)
	for i = 0, 3 do
		at(ult.catchAt + 0.12 + i * 0.17, function()
			local center = near(root.Position, 1.2)
			SwordFX.bolt(center, near(center, 1.6), 4, 0.05, 0.35, 0.2, theme)
		end)
	end

	local sparkAt, last = 0, nil :: Vector3?
	return {
		attacker = function(): CFrame
			return CFrame.new(0, 0, start)
		end,
		update = function(t: number, dt: number)
			spin += dt * 34
			if t < landed + 0.05 and body.Parent and body.Anchored and ctx.victim.Health > 0 then
				body.CFrame = home * victimAt(t)
			end
			if hammer then
				local cframe = hammerAt(t)
				hammer.move(cframe)
				local head = headOf(cframe)
				if last and t > sparkAt and t > ult.releaseAt then
					sparkAt = t + 0.04
					SwordFX.bolt(last, head, 3, 0.1, 0.6, 0.24, theme)
					last = head
				end
				last = last or head
			end
			local skull = ctx.character:FindFirstChild("Head") :: BasePart?
			for i, eye in eyes do
				if skull then
					eye.CFrame = skull.CFrame * CFrame.new(if i == 1 then -0.23 else 0.23, 0.1, -skull.Size.Z / 2 - 0.02)
				end
			end
		end,
		camera = function(t: number): (CFrame?, number?)
			local from, to, fov
			local victim = victimAt(t).Position
			if t < ult.whirlAt then
				local a = t / ult.whirlAt
				from, to, fov = Vector3.new(3.2 - 0.5 * a, -1.7, start - 5 - 0.6 * a), Vector3.new(0, lift + 1.4 + 0.9 * a, start), 66
			elseif t < ult.releaseAt - 0.06 then
				from, to, fov = Vector3.new(6, lift + 0.9, start - 3), Vector3.new(0.6, lift + 0.6, start), 54
			elseif t < grabbed + 0.06 then
				from, to, fov = Vector3.new(3, lift + 1.8, start + 5.5), Vector3.new(0, 0.6, 0), 60
			elseif t < ult.skyAt then
				from, to, fov = Vector3.new(6, -1.7, 3.5), victim, 62
			elseif t < ult.recallAt - 0.02 then
				local a = (t - ult.skyAt) / (ult.recallAt - ult.skyAt)
				local angle = math.rad(25 + 50 * a)
				from, to, fov = top + Vector3.new(math.sin(angle) * 11, -2.5 + 2 * a, math.cos(angle) * 11), top + Vector3.new(0, 1.4, 0), 62
			elseif t < ult.diveAt + 0.05 then
				from, to, fov = Vector3.new(-2.6, -1.6, start - 4.8), Vector3.new(0, lift + 1.7, start), 64
			elseif t < ult.catchAt - 0.1 then
				from, to, fov = Vector3.new(20, 4.5, 10), Vector3.new(0, 3 + victim.Y * 0.4, 2.5), 68
			else
				local a = math.clamp((t - ult.catchAt) / (ult.length - ult.catchAt), 0, 1)
				from, to, fov = Vector3.new(-3 + 0.8 * a, lift - 0.5, start - 5.6 + 0.5 * a), Vector3.new(0, lift + 0.7, start), 56 - 5 * a
			end
			return CFrame.lookAt(home * from, home * to), fov
		end,
		stop = function()
			if hammer then
				hammer.destroy()
			end
			for _, eye in eyes do
				eye:Destroy()
			end
			glow:Destroy()
			fog.Enabled = false
			Debris:AddItem(cloud, 3)
			if dark then
				dark:Destroy()
			end
			if body.Parent and body.Anchored and ctx.victim.Health > 0 then
				body.CFrame = home * TURN
			end
		end,
	}
end

return StormScene
