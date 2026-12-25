--!strict
-- Suasana Pulau Badai: langit gelap, hujan, petir, laut di cakrawala, dan hiu yang digerakkan
-- mengikuti keadaan dari StormServer. Semuanya hanya hidup selama pemain berada di pulau.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Island = require(folder:WaitForChild("StormIsland"))
local status = folder:WaitForChild("Matches"):WaitForChild(Island.ID)
local player = Players.LocalPlayer
local random = Random.new()

local RANGE = 260 -- jarak dari tengah pulau tempat badai mulai terlihat
local FOAM = Color3.fromRGB(214, 232, 236)

local STORM: { [string]: any } = {
	ClockTime = 14, Brightness = 1.5, ColorShift_Top = Color3.fromRGB(120, 150, 170),
	Ambient = Color3.fromRGB(88, 100, 112), OutdoorAmbient = Color3.fromRGB(128, 144, 156),
}
local STORM_AIR: { [string]: any } = {
	Density = 0.42, Offset = 0, Glare = 0, Haze = 2.6,
	Color = Color3.fromRGB(128, 146, 158), Decay = Color3.fromRGB(70, 86, 100),
}

local function sequence(...: { number }): NumberSequence
	local keys = {}
	for _, key in { ... } do
		table.insert(keys, NumberSequenceKeypoint.new(key[1], key[2]))
	end
	return NumberSequence.new(keys)
end

local function sound(name: string, id: number, volume: number, looped: boolean): Sound
	local item = Instance.new("Sound")
	item.Name = name
	item.SoundId = "rbxassetid://" .. id
	item.Volume = volume
	item.Looped = looped
	item.Parent = SoundService
	return item
end
local rainSound = sound("HujanBadai", 138911277964858, 0.55, true)
local waveSound = sound("OmbakBadai", 126761084927046, 0.3, true)
local thunder = sound("Guntur", 127971380132284, 0.7, false)

-- Benda milik badai; dipasang ke dunia hanya saat pemain ada di pulau.
local storm = Instance.new("Folder")
storm.Name = "Badai"

local function hidden(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = storm
	return part
end

-- ===== Hujan =====
local cloud = hidden("AwanHujan", Vector3.new(80, 1, 80))
local rain = Instance.new("ParticleEmitter")
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.Color = ColorSequence.new(Color3.fromRGB(196, 216, 228))
rain.LightInfluence = 0.4
rain.Size = NumberSequence.new(1.1)
rain.Squash = NumberSequence.new(-3)
rain.Transparency = sequence({ 0, 1 }, { 0.1, 0.45 }, { 1, 0.55 })
rain.Speed = NumberRange.new(88, 104)
rain.Lifetime = NumberRange.new(0.55, 0.62)
rain.Rate = 620
rain.Parent = cloud

-- Percikan di tanah dan air sekitar kamera.
local drips: { { at: Attachment, emitter: ParticleEmitter } } = {}
local dripHost = hidden("PercikHujan", Vector3.one)
for _ = 1, 20 do
	local attachment = Instance.new("Attachment")
	attachment.Parent = dripHost
	local drip = Instance.new("ParticleEmitter")
	drip.Enabled = false
	drip.Color = ColorSequence.new(FOAM)
	drip.LightInfluence = 0.6
	drip.Size = NumberSequence.new(0.16, 0.05)
	drip.Transparency = NumberSequence.new(0.3, 1)
	drip.Speed = NumberRange.new(4, 8)
	drip.SpreadAngle = Vector2.new(48, 48)
	drip.Acceleration = Vector3.new(0, -40, 0)
	drip.Lifetime = NumberRange.new(0.18, 0.3)
	drip.Parent = attachment
	table.insert(drips, { at = attachment, emitter = drip })
end
local dripIndex = 0

-- ===== Laut di luar terrain =====
local HALF = Island.TILE * Island.TILES / 2
local horizon: { { part: Part, offset: Vector3 } } = {}
for _, side in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
	local long = 1400
	local slab = hidden("Cakrawala", Vector3.new(if side.X ~= 0 then long else HALF * 2, 1, if side.Z ~= 0 then long else HALF * 2 + long * 2))
	slab.Transparency = 0
	slab.Color = Color3.fromRGB(16, 50, 66)
	slab.Material = Enum.Material.SmoothPlastic
	table.insert(horizon, { part = slab, offset = side * (HALF + long / 2) })
end

-- ===== Peringatan hiu =====
local gui = Instance.new("ScreenGui")
gui.Name = "BadaiHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.fromRGB(150, 12, 18)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Parent = gui
local warning = Instance.new("TextLabel")
warning.AnchorPoint = Vector2.new(0.5, 0)
warning.Position = UDim2.fromScale(0.5, 0.17)
warning.Size = UDim2.new(0.9, 0, 0, 34)
warning.BackgroundTransparency = 1
warning.Font = Enum.Font.GrenzeGotisch
warning.TextSize = 32
warning.TextColor3 = Color3.fromRGB(255, 226, 214)
warning.Text = "Hiu mengincarmu, keluar dari air!"
warning.Visible = false
warning.Parent = gui
local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(96, 10, 16)
outline.Thickness = 2.5
outline.Parent = warning

-- ===== Hiu =====
type Shark = { state: Instance, model: Model, cf: CFrame, lift: number, lunge: number, wake: Attachment, splash: ParticleEmitter, bite: Sound }
local sharks: { Shark } = {}
local wakeHost = hidden("BuihHiu", Vector3.one)
local active = false

local function addShark(state: Instance)
	local template = folder:WaitForChild("StormParts"):WaitForChild("Hiu") :: Model
	local model = template:Clone()
	model.Parent = storm
	local wake = Instance.new("Attachment")
	wake.Parent = wakeHost
	local foam = Instance.new("ParticleEmitter")
	foam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	foam.Color = ColorSequence.new(FOAM)
	foam.LightInfluence = 0.8
	foam.Size = sequence({ 0, 0.6 }, { 1, 3.2 })
	foam.Transparency = sequence({ 0, 0.35 }, { 1, 1 })
	foam.Lifetime = NumberRange.new(0.9, 1.5)
	foam.Speed = NumberRange.new(0.2, 1)
	foam.Rotation = NumberRange.new(0, 360)
	foam.Rate = 26
	foam.Parent = wake
	local splash = Instance.new("ParticleEmitter")
	splash.Enabled = false
	splash.Texture = foam.Texture
	splash.Color = foam.Color
	splash.LightInfluence = 0.7
	splash.Size = sequence({ 0, 1 }, { 1, 4 })
	splash.Transparency = sequence({ 0, 0.15 }, { 1, 1 })
	splash.Lifetime = NumberRange.new(0.6, 1.1)
	splash.Speed = NumberRange.new(14, 30)
	splash.SpreadAngle = Vector2.new(38, 38)
	splash.Acceleration = Vector3.new(0, -46, 0)
	splash.Parent = wake
	local bite = Instance.new("Sound")
	bite.SoundId = "rbxassetid://9120585530"
	bite.Volume = 1
	bite.RollOffMaxDistance = 160
	bite.Parent = wake
	local shark: Shark = { state = state, model = model, cf = state:GetAttribute("At") or CFrame.new(Island.CENTER), lift = 0, lunge = 0, wake = wake, splash = splash, bite = bite }
	table.insert(sharks, shark)

	state:GetAttributeChangedSignal("Bites"):Connect(function()
		if not active then
			return
		end
		shark.lunge = 1
		splash:Emit(34)
		bite:Play()
	end)
end
for i = 1, Island.SHARKS do
	addShark(status:WaitForChild("Hiu" .. i))
end

local level = Island.LEVEL_START
local function moveSharks(dt: number, t: number)
	local hunted = false
	for i, shark in sharks do
		local goal = shark.state:GetAttribute("At") :: CFrame?
		if not goal then
			continue
		end
		local prey = shark.state:GetAttribute("Prey") or 0
		hunted = hunted or prey == player.UserId
		shark.cf = if (goal.Position - shark.cf.Position).Magnitude > 60 then goal else shark.cf:Lerp(goal, 1 - math.exp(-7 * dt))
		shark.lift += ((if prey ~= 0 then 1.3 else 0) - shark.lift) * math.min(dt * 3, 1)
		shark.lunge = math.max(shark.lunge - dt * 1.5, 0)
		local leap = math.sin(shark.lunge * math.pi)
		local pace = if prey ~= 0 then 9 else 5
		local sway = math.sin(t * pace + i * 2)
		local height = level - 3.4 + math.sin(t * 0.9 + i) * 0.35 + shark.lift + leap * 3.4
		-- Berenang dengan mengayun badan dari ujung kepala, sehingga ekornya yang paling jauh bergerak.
		shark.model:PivotTo(
			CFrame.new(shark.cf.X, height, shark.cf.Z) * shark.cf.Rotation
				* CFrame.new(0, 0, -5) * CFrame.Angles(leap * 0.45, sway * 0.11, sway * 0.05) * CFrame.new(0, 0, 5)
		)
		shark.wake.WorldPosition = (shark.cf * CFrame.new(0, 0, 1.5)).Position * Vector3.new(1, 0, 1) + Vector3.new(0, level + 0.2, 0)
	end
	warning.Visible = hunted
end

-- ===== Petir =====
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "BadaiWarna"
grade.TintColor = Color3.fromRGB(222, 238, 246)
grade.Saturation = -0.12
grade.Contrast = 0.08

local function strike()
	local angle = random:NextNumber(0, math.pi * 2)
	local from = Island.CENTER + Vector3.new(math.cos(angle) * 300, 190, math.sin(angle) * 300)
	local bolt = Instance.new("Folder")
	while from.Y > level do
		local to = from + Vector3.new(random:NextNumber(-16, 16), -random:NextNumber(16, 28), random:NextNumber(-16, 16))
		local piece = hidden("Petir", Vector3.new(1.3, 1.3, (to - from).Magnitude + 0.8))
		piece.Transparency = 0
		piece.Material = Enum.Material.Neon
		piece.Color = Color3.fromRGB(222, 238, 255)
		piece.CFrame = CFrame.lookAt((from + to) / 2, to)
		piece.Parent = bolt
		from = to
	end
	bolt.Parent = storm
	task.delay(0.22, function()
		bolt:Destroy()
	end)
	if not GuiService.ReducedMotionEnabled then
		grade.Brightness = 0.22
		TweenService:Create(grade, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	end
	task.delay(random:NextNumber(0.5, 1.4), function()
		if active then
			thunder.PlaybackSpeed = random:NextNumber(0.75, 1)
			thunder:Play()
		end
	end)
end

-- ===== Menyalakan dan mematikan badai =====
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local clouds: Clouds? = nil
local calm: { [string]: any } = {}
local calmAir: { [string]: any } = {}
for name in STORM do
	calm[name] = (Lighting :: any)[name]
end
if atmosphere then
	for name in STORM_AIR do
		calmAir[name] = (atmosphere :: any)[name]
	end
end

local function apply(target: any, values: { [string]: any })
	for name, value in values do
		target[name] = value
	end
end

local function setActive(on: boolean)
	active = on
	storm.Parent = if on then workspace else nil
	grade.Parent = if on then Lighting else nil
	gui.Enabled = on
	apply(Lighting, if on then STORM else calm)
	if atmosphere then
		apply(atmosphere, if on then STORM_AIR else calmAir)
	end
	if on then
		local sky = Instance.new("Clouds")
		sky.Cover, sky.Density, sky.Color = 0.92, 0.85, Color3.fromRGB(96, 108, 120)
		sky.Parent = workspace.Terrain
		clouds = sky
		rainSound:Play()
		waveSound:Play()
	else
		if clouds then
			clouds:Destroy()
			clouds = nil
		end
		rainSound:Stop()
		waveSound:Stop()
		thunder:Stop()
	end
end

local function rootPart(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Panggung finisher punya langit sendiri: hujan dan suaranya berhenti selama adegan itu.
local function onStage(): boolean
	return workspace:FindFirstChild("LantaiPanggung") ~= nil
end

local function inScene(): boolean
	local character = player.Character
	return onStage() or (character ~= nil and character:GetAttribute("InFinisher") == true)
end

task.spawn(function()
	local nextStrike = 0
	while true do
		task.wait(0.2)
		local root = rootPart()
		if inScene() then
			local quiet = onStage()
			rain.Enabled = not quiet
			rainSound.Volume = if quiet then 0 else 0.55
			waveSound.Volume = if quiet then 0 else 0.3
			if quiet then
				thunder:Stop()
			end
			continue
		end
		local near = root ~= nil and (root.Position - Island.CENTER).Magnitude < RANGE
		if root and near ~= active then
			setActive(near)
			nextStrike = os.clock() + 4
		elseif active then
			rain.Enabled = true
			rainSound.Volume = 0.55
			waveSound.Volume = 0.3
		end
		if active and os.clock() > nextStrike then
			nextStrike = os.clock() + random:NextNumber(7, 16)
			strike()
		end
	end
end)

for _, shark in sharks do
	-- Gigitan pada pemain ini: layar memerah sekejap.
	local lastPrey = 0
	shark.state:GetAttributeChangedSignal("Prey"):Connect(function()
		local prey = shark.state:GetAttribute("Prey") or 0
		if prey ~= 0 then
			lastPrey = prey
		end
	end)
	shark.state:GetAttributeChangedSignal("Bites"):Connect(function()
		if active and lastPrey == player.UserId then
			flash.BackgroundTransparency = 0.45
			TweenService:Create(flash, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
		end
	end)
end

local eyeParams = RaycastParams.new()
eyeParams.FilterType = Enum.RaycastFilterType.Exclude
eyeParams.FilterDescendantsInstances = { storm }

RunService.RenderStepped:Connect(function(dt)
	if not active then
		return
	end
	local t = os.clock()
	local camera = workspace.CurrentCamera.CFrame
	level += ((status:GetAttribute("Level") or level) - level) * math.min(dt * 2, 1)

	-- Angin mendorong hujan miring ke satu arah.
	cloud.CFrame = CFrame.new(camera.Position + camera.LookVector * 18 * Vector3.new(1, 0, 1) + Vector3.new(-8, 30, -3)) * CFrame.Angles(0.06, 0, 0.2)
	if rain.Enabled then
		for _ = 1, 3 do
			dripIndex = dripIndex % #drips + 1
			local x, z = random:NextNumber(-26, 26), random:NextNumber(-26, 26)
			local ahead = camera.Position + camera.LookVector * 16
			local hit = workspace:Raycast(Vector3.new(ahead.X + x, camera.Position.Y + 24, ahead.Z + z), Vector3.new(0, -90, 0), eyeParams)
			if hit then
				drips[dripIndex].at.WorldPosition = hit.Position + Vector3.new(0, 0.1, 0)
				drips[dripIndex].emitter:Emit(3)
			end
		end
	end
	for _, item in horizon do
		item.part.CFrame = CFrame.new(Island.CENTER + item.offset + Vector3.new(0, level - 0.6, 0))
	end
	for _, lamp in CollectionService:GetTagged("LampuSuar") do
		local part = lamp :: BasePart
		part.CFrame = CFrame.new(part.Position) * CFrame.Angles(0, t * 0.55 % (math.pi * 2), 0)
	end
	moveSharks(dt, t)
end)
