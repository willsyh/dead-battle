--!strict
-- Koreografi ultimate di client: gerakan, efek, suara, dan kamera sinematik.

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.SwordConfig)
local PoseAnimator = require(script.Parent.PoseAnimator)
local CameraFX = require(script.Parent.CameraFX)
local Stage = require(script.Parent.Stage)
local SwordFX = require(script.Parent.SwordFX)

-- Setiap senjata punya sutradara finisher sendiri (Ultimate.scene di konfigurasinya).
local SCENES = {
	Lightning = require(script.Parent.LightningScene),
	Berserk = require(script.Parent.BerserkScene),
	RoundTable = require(script.Parent.RoundTableScene),
	Flash = require(script.Parent.FlashScene),
	Shadow = require(script.Parent.ShadowScene),
	Storm = require(script.Parent.StormScene),
	Titan = require(script.Parent.TitanScene),
}

local BLOOD = Color3.fromRGB(255, 40, 46)
local HOT = Color3.fromRGB(255, 214, 200)

local UltimateScene = {}

local function slashLine(center: Vector3, direction: Vector3, tilt: number)
	local cframe = CFrame.lookAt(center, center + direction) * CFrame.Angles(math.rad(tilt), 0, 0)
	local line = SwordFX.neon(Vector3.new(0.16, 0.9, 15), cframe, HOT)
	SwordFX.fade(line, 0.5, { Size = Vector3.new(0.04, 0.05, 21), Color = BLOOD, Transparency = 0.3 })
end

local function aura(character: Model, handle: Instance?, theme: SwordFX.Theme): () -> ()
	local glow = Instance.new("Highlight")
	glow.FillColor = theme.main
	glow.FillTransparency = 0.93
	glow.OutlineColor = theme.main
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = character
	local light = Instance.new("PointLight")
	light.Color = theme.main
	light.Brightness = 2.5
	light.Range = 12
	light.Parent = handle or character
	local embers = Instance.new("ParticleEmitter")
	embers.Color = ColorSequence.new(theme.hot, theme.main)
	embers.LightEmission = 1
	embers.Size = NumberSequence.new(0.28, 0)
	embers.Lifetime = NumberRange.new(0.3, 0.7)
	embers.Speed = NumberRange.new(3, 9)
	embers.SpreadAngle = Vector2.new(180, 180)
	embers.Rate = 90
	embers.Parent = handle and handle:FindFirstChild("TrailMid") or character:FindFirstChild("HumanoidRootPart")
	return function()
		glow:Destroy()
		light:Destroy()
		embers.Enabled = false
		Debris:AddItem(embers, 1)
	end
end

-- Posisi penyerang pada waktu t, relatif ke kerangka adegan.
local function attackerAt(ult: any, t: number): CFrame
	local current = CFrame.new(0, 0, ult.startDistance)
	for _, dash in ult.dashes or {} do
		if t < dash.at then
			break
		end
		local alpha = math.clamp((t - dash.at - ult.dashWindup) / ult.dashTime, 0, 1)
		current = CFrame.lookAt(dash.from, dash.to) - dash.from + dash.from:Lerp(dash.to, alpha)
	end
	return current
end

local function cameraAt(ult: any, t: number, attacker: Vector3): (CFrame, number)
	if t < ult.dashes[1].at then
		local a = t / ult.dashes[1].at
		return CFrame.lookAt(Vector3.new(2.6 - a * 0.7, -1.4, 0.4 + a * 0.8), attacker + Vector3.new(0, 1.3, 0)), 62 - 10 * a
	end
	local a = (t - ult.dashes[1].at) / (ult.stillAt - ult.dashes[1].at)
	local angle = math.rad(50 + 75 * a)
	return CFrame.lookAt(Vector3.new(math.sin(angle) * 11, 2.4, math.cos(angle) * 11), Vector3.zero), 58
end

local function cinematic(theme: SwordFX.Theme, staged: boolean): (() -> (), () -> ())
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Parent = Lighting
	TweenService:Create(grade, TweenInfo.new(0.3), {
		Saturation = -0.55, Contrast = 0.22, TintColor = Color3.new(1, 1, 1):Lerp(theme.main, 0.12),
	}):Play()
	grade.Enabled = not staged -- panggung mengatur warnanya sendiri

	local gui = Instance.new("ScreenGui")
	gui.Name = "UltimateBars"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	local bars = {}
	for i = 0, 1 do
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0, i)
		bar.Position = UDim2.fromScale(0, i)
		bar.Size = UDim2.fromScale(1, 0)
		bar.Parent = gui
		table.insert(bars, bar)
		TweenService:Create(bar, TweenInfo.new(0.25), { Size = UDim2.fromScale(1, if staged then 0.07 else 0.11) }):Play()
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function impact()
		if not GuiService.ReducedMotionEnabled then
			grade.Brightness = 0.5
		end
		TweenService:Create(grade, TweenInfo.new(0.4), { Brightness = 0, Saturation = 0, Contrast = 0.1 }):Play()
	end
	local function finish()
		grade:Destroy()
		for _, bar in bars do
			TweenService:Create(bar, TweenInfo.new(0.2), { Size = UDim2.fromScale(1, 0) }):Play()
		end
		Debris:AddItem(gui, 0.25)
	end
	return impact, finish
end

function UltimateScene.play(character: Model, target: Model, frame: CFrame, lift: number, weaponName: string)
	local weapon = Config.Weapons[weaponName]
	local ult = weapon.Ultimate
	local own = ult.theme or weapon.theme
	local theme = own or { main = BLOOD, hot = HOT }
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local body = target:FindFirstChild("HumanoidRootPart") :: BasePart?
	local victim = target:FindFirstChildOfClass("Humanoid")
	if not root or not body or not victim then
		return
	end
	local involved = character == Players.LocalPlayer.Character or target == Players.LocalPlayer.Character
	local owner = character
	local below = victim.HipHeight + body.Size.Y / 2
	-- Pemain yang terlibat menonton tiruannya di panggung; penonton lain melihat badan yang asli.
	local stage = if ult.stage and involved then Stage.create(character, target, frame, -below) else nil
	if stage then
		character, root = stage.attacker.model, stage.attacker.root
		target, body = stage.victim.model, stage.victim.root
		frame = stage.frame
	end
	local tool = character:FindFirstChild(weaponName)
	local handle = tool and tool:FindFirstChild("Handle")
	local trail = handle and handle:FindFirstChild("SlashTrail") :: Trail?
	local poses = PoseAnimator.get(character)
	local targetPoses = PoseAnimator.get(target)
	local ground = frame * CFrame.new(0, -below, 0)
	local stopAura = aura(character, handle, theme)
	local base = frame * CFrame.new(0, lift, 0)

	local events: { { t: number, run: () -> () } } = {}
	local function at(t: number, run: () -> ())
		table.insert(events, { t = t, run = run })
	end
	at(0, function()
		poses:Play(ult.chargeClip)
	end)
	local scene = SCENES[ult.scene].direct({
		at = at, character = character, root = root, frame = frame, base = base, ground = ground,
		target = target, body = body, victim = victim, trail = trail,
		poses = poses, targetPoses = targetPoses, ult = ult, involved = involved, theme = theme, stage = stage,
	})
	for _, dash in ult.dashes or {} do
		at(dash.at, function()
			local clip = table.clone(weapon.Combo[dash.clip])
			clip.fullBody = true
			poses:Play(clip)
			poses.time = ult.dashSkip or 0
		end)
		at(dash.at + ult.dashWindup, function()
			if trail then
				trail.Enabled = true
			end
			SwordFX.play(weapon.Combo[dash.clip].swing, root)
		end)
		at(dash.at + ult.dashWindup + ult.dashTime * 0.5, function()
			slashLine(frame.Position, frame:VectorToWorldSpace(dash.to - dash.from), dash.tilt)
			SwordFX.hit(target, frame.Position + Vector3.new(0, 0.6, 0), false)
			SwordFX.play(ult.dashSound or "UltSlash", root)
			targetPoses:Play(Config.Flinch)
			if involved then
				CameraFX.shake(0.4)
			end
		end)
		at(dash.at + ult.dashWindup + ult.dashTime, function()
			if trail then
				trail.Enabled = false
			end
		end)
	end
	local impactCamera, finishCamera
	if involved then
		impactCamera, finishCamera = cinematic(theme, stage ~= nil)
	end
	at(ult.impactTime, function()
		SwordFX.hit(target, frame.Position, true, own)
		SwordFX.play("UltBoom", root)
		SwordFX.play("UltGore", root)
		SwordFX.shockwave(ground, ult.shockwave or 1, own)
		if impactCamera then
			impactCamera()
			CameraFX.shake(1)
		end
	end)
	at(ult.impactTime + 0.12, function()
		if trail then
			trail.Enabled = false
		end
	end)
	table.sort(events, function(a, b)
		return a.t < b.t
	end)

	local camera = workspace.CurrentCamera
	CameraFX.reset()
	local oldFov = camera.FieldOfView
	local started = os.clock()
	local nextEvent = 1
	root.Anchored = true

	-- Pose dihitung di PreSimulation, jadi posisi badan digerakkan tepat sebelum render.
	local bindName = "Ultimate" .. owner.Name .. tostring(started)
	local function stop()
		RunService:UnbindFromRenderStep(bindName)
		stopAura()
		scene.stop()
		if stage then
			stage.destroy()
		end
		if trail then
			trail.Enabled = false
		end
		if involved then
			finishCamera()
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = oldFov
		end
	end
	RunService:BindToRenderStep(bindName, Enum.RenderPriority.Camera.Value + 5, function(dt: number)
		local t = os.clock() - started
		if t >= ult.length or not owner:IsDescendantOf(workspace) then
			stop()
			return
		end
		while events[nextEvent] and events[nextEvent].t <= t do
			local event = events[nextEvent]
			nextEvent += 1
			event.run()
		end
		local offset = if scene.attacker then scene.attacker(t) else attackerAt(ult, t)
		root.CFrame = base * offset
		scene.update(t, dt)
		if involved then
			local view, fov = scene.camera(t)
			if not view then
				local default, defaultFov = cameraAt(ult, t, offset.Position + Vector3.new(0, lift, 0))
				view, fov = frame * default, defaultFov
			end
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = view
			camera.FieldOfView = fov
		end
	end)
end

return UltimateScene
