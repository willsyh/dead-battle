--!strict
-- Finisher Double Dagger: bom asap, gelap, lima bayangan bermata hijau mengeroyok dari segala arah,
-- lalu penyerang yang asli muncul di belakang musuh.

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local CameraFX = require(script.Parent.CameraFX)
local Config = require(script.Parent.SwordConfig)
local Ghost = require(script.Parent.Ghost)
local SwordFX = require(script.Parent.SwordFX)

local ShadowScene = {}

local COUNT = 5
local FAR = 9
local NEAR = 5.5
local DASH = 0.11 -- setengah waktu melintas
local HIDDEN = CFrame.new(0, 400, 0)
local INK = Color3.fromRGB(10, 16, 15)

type Shadow = Ghost.Ghost & { watch: (boolean) -> () }

local function shadowOf(character: Model, color: Color3): Shadow?
	local ghost = Ghost.create(character, "Bayangan", function(part)
		if part.Material ~= Enum.Material.Neon then
			part.Color = INK
			part.Material = Enum.Material.SmoothPlastic
		end
	end)
	if not ghost then
		return nil
	end
	local eyes = {}
	for _ = 1, 2 do
		local eye = SwordFX.neon(Vector3.new(0.32, 0.15, 0.08), HIDDEN, color)
		eye.Transparency = 1
		table.insert(eyes, eye)
	end
	local shadow = ghost :: any
	shadow.watch = function(open: boolean)
		for i, eye in eyes do
			eye.Transparency = if open then 0 else 1
			eye.CFrame = ghost.head.CFrame * CFrame.new(if i == 1 then -0.24 else 0.24, 0.12, -ghost.head.Size.Z / 2 - 0.03) * CFrame.Angles(0, 0, math.rad(if i == 1 then -14 else 14))
		end
	end
	shadow.destroy = function()
		ghost.model:Destroy()
		for _, eye in eyes do
			eye:Destroy()
		end
	end
	return shadow
end

local function smoke(position: Vector3, count: number, size: number, life: number?)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = workspace.Terrain
	local puff = Instance.new("ParticleEmitter")
	puff.Enabled = false
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Color3.fromRGB(34, 62, 52), Color3.fromRGB(8, 12, 12))
	puff.Size = NumberSequence.new(size * 0.5, size * 1.5)
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) })
	puff.Lifetime = if life then NumberRange.new(life * 0.6, life) else NumberRange.new(0.5, 1.1)
	puff.Speed = NumberRange.new(3, 11)
	puff.SpreadAngle = Vector2.new(180, 180)
	puff.Rotation = NumberRange.new(0, 360)
	puff.RotSpeed = NumberRange.new(-60, 60)
	puff.Drag = 3
	puff.Parent = anchor
	puff:Emit(count)
	Debris:AddItem(anchor, 1.3)
end

function ShadowScene.direct(ctx: any): any
	local at, ult, root, poses = ctx.at, ctx.ult, ctx.root, ctx.poses
	local home, theme = ctx.frame, ctx.theme
	local start = ult.startDistance
	local lift = home:ToObjectSpace(ctx.base).Y
	local low = home:ToObjectSpace(ctx.ground).Y
	local CHEST = Vector3.new(0, 0.6, 0)
	local random = Random.new(5)

	local shadows: { Shadow } = {}
	for _ = 1, COUNT do
		local shadow = shadowOf(ctx.character, theme.main)
		if shadow then
			shadow.root.CFrame = home * HIDDEN
			shadow.poses:Play(ult.waitClip)
			table.insert(shadows, shadow)
		end
	end
	local open: { [number]: boolean } = {}

	local dark: ColorCorrectionEffect? = nil
	local function darken(seconds: number, goal: { [string]: any })
		if dark then
			TweenService:Create(dark, TweenInfo.new(seconds), goal):Play()
		end
	end
	if ctx.involved then
		dark = Instance.new("ColorCorrectionEffect");
		(dark :: any).Parent = Lighting
	end
	local function shake(amount: number)
		if ctx.involved then
			CameraFX.shake(amount)
		end
	end
	local function trails(enabled: boolean)
		local tool = ctx.character:FindFirstChild("Double Dagger")
		for _, d in if tool then tool:GetDescendants() else {} do
			if d:IsA("Trail") then
				d.Enabled = enabled
			end
		end
	end
	local function cut(center: CFrame, length: number, width: number, seconds: number)
		local line = SwordFX.neon(Vector3.new(0.08, width, length), center, theme.hot)
		SwordFX.fade(line, seconds, { Size = Vector3.new(0.01, 0.02, length * 1.7), Color = theme.main, Transparency = 0.3 })
	end

	-- Lintasan bayangan: menunggu di lingkaran luar, menembus musuh, lalu berbalik di sisi seberang.
	local leapAt = ult.hits[COUNT + 1] - 0.22
	local function around(i: number, radius: number): Vector3
		local angle = math.rad(30 + 144 * i)
		return Vector3.new(math.sin(angle) * radius, 0, math.cos(angle) * radius)
	end
	local function shadowAt(i: number, t: number): CFrame
		local hit = ult.hits[i]
		local from, to = around(i, FAR), -around(i, NEAR)
		local up = Vector3.new(0, lift, 0)
		if t < hit + DASH then
			local a = math.clamp((t - hit + DASH) / (DASH * 2), 0, 1)
			local place = from:Lerp(to, a)
			return CFrame.lookAt(place, place - from) + up
		elseif t < leapAt then
			return CFrame.lookAt(to, Vector3.zero) + up
		end
		local a = math.clamp((t - leapAt) / 0.22, 0, 1)
		local place = to:Lerp(to.Unit * 2, a)
		return CFrame.lookAt(place, Vector3.zero) + up + Vector3.new(0, math.sin(a * math.pi) * 3.4, 0)
	end

	-- 1. Bom asap.
	at(0.02, function()
		SwordFX.play("DaggerParry", root)
	end)
	at(ult.vanishAt - 0.03, function()
		local spot = (home * CFrame.new(0, lift, start)).Position
		SwordFX.play("Smoke", ctx.body)
		smoke(spot, 34, 5)
		smoke(spot + Vector3.new(0, 1.8, 0), 20, 4)
		SwordFX.burst(spot, theme.main, 24, 22, 0.25)
		shake(0.3)
	end)
	at(ult.vanishAt + 0.08, function()
		darken(0.35, { TintColor = Color3.fromRGB(132, 172, 158), Brightness = -0.02, Contrast = 0.08 })
		SwordFX.play("ShadowHum", ctx.body)
		ctx.targetPoses:Play(ult.waryClip)
	end)

	-- 2. Mata menyala satu per satu di kegelapan.
	for i, shadow in shadows do
		at(ult.eyesAt + (i - 1) * 0.11, function()
			open[i] = true
			shadow.show(0.55)
			smoke(shadow.root.Position, 5, 3)
			SwordFX.play("EyeOpen", shadow.root)
		end)
		-- 3. Serbuan bergantian.
		at(ult.hits[i] - DASH, function()
			shadow.show(0)
			shadow.poses:Play(ult.shadowClips[i % 2 + 1])
			SwordFX.play("ShadowDash", ctx.body)
		end)
		at(ult.hits[i], function()
			local direction = around(i, 1)
			cut(home * CFrame.lookAt(CHEST, CHEST + direction) * CFrame.Angles(0, 0, 0) * CFrame.Angles(math.rad(if i % 2 == 0 then 28 else -28), 0, 0), 8, 0.4, 0.3)
			SwordFX.hit(ctx.target, home * CHEST, false, theme)
			SwordFX.play(if i % 2 == 0 then "DaggerSlash1" else "DaggerSlash2", ctx.body)
			ctx.targetPoses:Play(Config.Flinch)
			shake(0.32)
		end)
		at(leapAt, function()
			shadow.poses:Play(ult.leapClip)
		end)
		at(ult.hits[COUNT + 1] + 0.05, function()
			smoke(shadow.root.Position, 5, 2, 0.4)
			open[i] = false
			shadow.show(1)
		end)
	end

	-- 4. Semua bayangan menghunjam bersamaan.
	at(ult.hits[COUNT + 1], function()
		for i = 1, COUNT do
			local direction = around(i, 1) + Vector3.new(0, 0.7, 0)
			cut(home * CFrame.lookAt(CHEST, CHEST + direction), 7, 0.35, 0.35)
		end
		SwordFX.hit(ctx.target, home * CHEST, true, theme)
		SwordFX.play("DaggerStab", ctx.body)
		ctx.targetPoses:Play(Config.FlinchHeavy)
		shake(0.6)
	end)

	-- 5. Hening. Yang asli sudah berdiri di belakangnya.
	at(ult.behindAt, function()
		poses:Play(ult.behindClip)
		ctx.targetPoses:Play(ult.chillClip)
		smoke((home * CFrame.new(0, -1.6, -4)).Position, 7, 2.2, 0.6)
		SwordFX.play("ShadowReveal", ctx.body)
	end)
	at(ult.impactTime - 0.07, function()
		trails(true)
		SwordFX.play("DaggerSwing1", root)
	end)
	at(ult.impactTime, function()
		local center = home * CFrame.new(CHEST)
		for _, tilt in { 48, -48 } do
			cut(center * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.rad(tilt), 0, 0), 15, 1.1, 0.8)
		end
		SwordFX.play("DaggerStab", ctx.body)
		SwordFX.burst(home * CHEST, theme.main, 70, 46, 0.4)
		darken(0.25, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Contrast = 0 })
		if ctx.victim.Health > 0 then
			ctx.targetPoses:Play(Config.FlinchHeavy)
		end
	end)

	-- 6. Salto menjauh.
	local FLIP = ult.impactTime + 0.18
	at(FLIP, function()
		trails(false)
		poses:Play(ult.flipClip)
		SwordFX.play("DaggerSpin", root)
	end)
	at(FLIP + 0.5, function()
		smoke((home * CFrame.new(0, low + 0.4, ult.endDistance)).Position, 7, 2.4)
	end)
	at(FLIP + 0.9, function()
		SwordFX.play("DaggerEquip", root)
	end)

	local FACING = CFrame.Angles(0, math.pi, 0)
	return {
		attacker = function(t: number): CFrame
			if t < ult.vanishAt then
				return CFrame.new(0, 0, start)
			elseif t < ult.behindAt then
				return HIDDEN
			end
			local a = math.clamp((t - FLIP) / 0.5, 0, 1)
			local behind = Vector3.new(0, 0, -2.5):Lerp(Vector3.new(0, 0, ult.endDistance), a)
			return CFrame.new(behind + Vector3.new(0, math.sin(a * math.pi) * 3.6, 0)) * FACING
		end,
		update = function(t: number)
			for i, shadow in shadows do
				if t < ult.hits[COUNT + 1] + 0.3 then
					shadow.root.CFrame = home * shadowAt(i, t)
				end
				shadow.watch(open[i] == true)
			end
		end,
		camera = function(t: number): (CFrame?, number?)
			local from, to, fov
			if t < ult.vanishAt + 0.1 then
				local a = t / ult.vanishAt
				from, to, fov = Vector3.new(-1.9 + 0.4 * a, lift + 0.7, start - 4.3 + 0.3 * a), Vector3.new(0, lift + 0.6, start), 54 - 4 * a
			elseif t < ult.hits[1] - 0.16 then
				-- Berputar pelan di sekitar musuh yang kebingungan; mata menyala di belakangnya.
				local a = (t - ult.vanishAt) / (ult.hits[1] - ult.vanishAt)
				local angle = math.rad(116 + 44 * a) -- menjauhi sisi bom asap
				from, to, fov = Vector3.new(math.sin(angle) * 6, 1.6, math.cos(angle) * 6), Vector3.new(0, 0.7, 0), 68
			elseif t < leapAt - 0.05 then
				local angle = math.rad(28 + 26 * (t - ult.hits[1]))
				from, to, fov = Vector3.new(math.sin(angle) * 14, 6, math.cos(angle) * 14), Vector3.new(0, 0, 0), 56
			elseif t < ult.behindAt - 0.02 then
				from, to, fov = Vector3.new(2, 15, 9), Vector3.new(0, 0.5, 0), 52
			elseif t < ult.impactTime + 0.05 then
				-- Wajah musuh, dan sosok yang mengangkat belati di belakangnya.
				local a = (t - ult.behindAt) / (ult.impactTime - ult.behindAt)
				from, to, fov = Vector3.new(6 - 0.8 * a, 1.2, 3.7 - 0.5 * a), Vector3.new(0, 1, -1.3), 48 - 4 * a
			elseif t < FLIP + 0.52 then
				from, to, fov = Vector3.new(-13, 1.4, -1), Vector3.new(0, 1.4, -3), 62
			else
				local a = math.clamp((t - FLIP - 0.52) / (ult.length - FLIP - 0.52), 0, 1)
				from, to, fov = Vector3.new(3 - 0.8 * a, lift - 0.2, ult.endDistance + 6 - 0.4 * a), Vector3.new(0, lift + 0.1, ult.endDistance), 54 - 5 * a
			end
			return CFrame.lookAt(home * from, home * to), fov
		end,
		stop = function()
			trails(false)
			for _, shadow in shadows do
				shadow.destroy()
			end
			if dark then
				dark:Destroy()
			end
		end,
	}
end

return ShadowScene
