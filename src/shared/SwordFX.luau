--!strict
-- Suara, percikan, dan kilatan kena serang. Semua efek dibuat di client.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.SwordConfig)

local SwordFX = {}

local BLOOD = Color3.fromRGB(255, 40, 46)
local HOT = Color3.fromRGB(255, 214, 200)

-- Warna efek per senjata (weapon.theme); tanpa tema berarti merah darah.
export type Theme = { main: Color3, hot: Color3 }

function SwordFX.neon(size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = size
	part.CFrame = cframe
	part.Parent = workspace
	return part
end

function SwordFX.fade(part: Instance, seconds: number, goal: { [string]: any })
	TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), goal):Play()
	Debris:AddItem(part, seconds + 0.05)
end

-- Muat semua suara lebih dulu supaya tebasan pertama langsung berbunyi.
-- Sound-nya sengaja dibiarkan hidup; bila dihapus, Roblox bisa membuang datanya dari memori.
function SwordFX.preload()
	local sounds = {}
	for name, info in Config.Sounds do
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. info.id
		sound.Name = "Preload" .. name
		sound.Parent = SoundService
		table.insert(sounds, sound)
	end
	ContentProvider:PreloadAsync(sounds)
end

function SwordFX.play(name: string, parent: Instance?)
	local info = Config.Sounds[name]
	if not info or not parent then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. info.id
	sound.Volume = info.volume
	-- Nada diacak sedikit supaya tebasan berulang tidak terdengar monoton.
	sound.PlaybackSpeed = info.speed * (0.93 + math.random() * 0.14)
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 90
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.TimePosition = info.start or 0
	sound.Parent = parent
	sound:Play()
	Debris:AddItem(sound, 4)
end

function SwordFX.hit(target: Model, position: Vector3, heavy: boolean, theme: Theme?)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = workspace.Terrain

	local sparks = Instance.new("ParticleEmitter")
	sparks.Enabled = false
	sparks.Color = if theme then ColorSequence.new(theme.hot, theme.main) else ColorSequence.new(Color3.fromRGB(255, 226, 190), Color3.fromRGB(190, 20, 28))
	sparks.LightEmission = 0.7
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, if heavy then 0.45 else 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Lifetime = NumberRange.new(0.15, 0.4)
	sparks.Speed = NumberRange.new(10, if heavy then 32 else 22)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Acceleration = Vector3.new(0, -50, 0)
	sparks.Drag = 3
	sparks.Parent = anchor
	sparks:Emit(if heavy then 34 else 18)
	Debris:AddItem(anchor, 1)

	SwordFX.play("Hit", anchor)
	if heavy then
		SwordFX.play("HitHeavy", anchor)
	end

	local flash = Instance.new("Highlight")
	flash.FillColor = if theme then theme.main else Color3.fromRGB(255, 70, 60)
	flash.FillTransparency = 0.35
	flash.OutlineTransparency = 1
	flash.DepthMode = Enum.HighlightDepthMode.Occluded
	flash.Adornee = target
	flash.Parent = target
	TweenService:Create(flash, TweenInfo.new(0.18), { FillTransparency = 1 }):Play()
	Debris:AddItem(flash, 0.25)
end

local function streak(cframe: CFrame, length: number, width: number, color: Color3, seconds: number)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 240, 232)
	part.Size = Vector3.new(0.08, width, length)
	part.CFrame = cframe
	part.Parent = workspace
	TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.02, 0.02, length * 1.5),
		Color = color,
		Transparency = 0.5,
	}):Play()
	Debris:AddItem(part, seconds)
end

function SwordFX.burst(position: Vector3, color: Color3, count: number, speed: number, size: number)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = workspace.Terrain
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 6
	light.Range = 13
	light.Parent = anchor
	TweenService:Create(light, TweenInfo.new(0.2), { Brightness = 0 }):Play()
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new(size, 0)
	emitter.Lifetime = NumberRange.new(0.15, 0.45)
	emitter.Speed = NumberRange.new(speed * 0.4, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -45, 0)
	emitter.Drag = 3
	emitter.Parent = anchor
	emitter:Emit(count)
	Debris:AddItem(anchor, 1)
	return anchor
end

-- Goresan di titik kena, searah ayunan.
function SwordFX.slash(position: Vector3, from: Vector3, tilt: number, heavy: boolean, theme: Theme?)
	local flat = (position - from) * Vector3.new(1, 0, 1)
	if flat.Magnitude < 0.05 then
		return
	end
	local side = flat.Unit:Cross(Vector3.yAxis)
	local cframe = CFrame.lookAt(position, position + side) * CFrame.Angles(math.rad(tilt), 0, 0)
	streak(cframe, if heavy then 9 else 5.5, if heavy then 0.6 else 0.32, if theme then theme.main else Color3.fromRGB(220, 24, 34), if heavy then 0.3 else 0.2)
end

-- Garis cahaya lurus ke depan untuk tusukan.
function SwordFX.thrust(root: BasePart, reach: number, theme: Theme?)
	local cframe = root.CFrame * CFrame.new(0.3, 0.7, -2 - reach / 2)
	streak(cframe, reach, if reach > 8 then 0.34 else 0.2, if theme then theme.main else BLOOD, if reach > 8 then 0.28 else 0.18)
end

function SwordFX.parry(position: Vector3, soundName: string)
	local gold = Color3.fromRGB(255, 196, 92)
	local anchor = SwordFX.burst(position, gold, 46, 44, 0.34)
	SwordFX.play(soundName, anchor)
	for i = 1, 6 do
		local angle = CFrame.Angles(math.random() * math.pi * 2, i / 6 * math.pi * 2, 0)
		streak(CFrame.new(position) * angle * CFrame.new(0, 0, -1.6), 2.4, 0.16, gold, 0.22)
	end
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Ball
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 236, 190)
	ring.Transparency = 0.3
	ring.Size = Vector3.one * 0.8
	ring.Position = position
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * 5, Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.2)
end

-- Kilat peringatan sebelum serangan musuh mendarat.
function SwordFX.glint(part: BasePart, heavy: boolean)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(0.5, 0.5)
	board.StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0)
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Adornee = part
	local color = if heavy then Color3.fromRGB(255, 58, 48) else Color3.fromRGB(255, 250, 235)
	for i = 0, 1 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(1, 0.09)
		ray.Rotation = 45 + i * 90
		ray.BackgroundColor3 = color
		ray.BorderSizePixel = 0
		ray.Parent = board
	end
	board.Parent = part
	local grow = if heavy then 5 else 3.6
	TweenService:Create(board, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(grow, grow) }):Play()
	task.delay(0.16, function()
		TweenService:Create(board, TweenInfo.new(0.12), { Size = UDim2.fromScale(0, 0) }):Play()
	end)
	Debris:AddItem(board, 0.32)
	SwordFX.play("Glint", part)
end

function SwordFX.number(position: Vector3, text: string, color: Color3, big: boolean)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position + Vector3.new((math.random() - 0.5) * 1.6, 1.6, (math.random() - 0.5) * 1.6)
	anchor.Parent = workspace.Terrain
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(180, 50)
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.25
	label.TextSize = if big then 46 else 32
	label.Parent = board
	TweenService:Create(label, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextSize = if big then 32 else 22 }):Play()
	TweenService:Create(board, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) }):Play()
	task.delay(0.4, function()
		TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	Debris:AddItem(anchor, 0.8)
end

function SwordFX.kill(position: Vector3)
	local anchor = SwordFX.burst(position, Color3.fromRGB(200, 16, 26), 60, 38, 0.5)
	SwordFX.play("Kill", anchor)
end

-- Cahaya bilah selama ancang-ancang serangan berat.
function SwordFX.windup(handle: BasePart, seconds: number, theme: Theme?)
	local light = Instance.new("PointLight")
	light.Color = if theme then theme.main else Color3.fromRGB(255, 52, 46)
	light.Range = 10
	light.Brightness = 0
	light.Parent = handle
	TweenService:Create(light, TweenInfo.new(seconds), { Brightness = 7 }):Play()
	Debris:AddItem(light, seconds + 0.2)
	SwordFX.play("HeavyWindup", handle)
end

-- Retakan, bongkahan batu, dan debu di tanah. size 1 = ultimate pedang biasa.
function SwordFX.shockwave(ground: CFrame, size: number, theme: Theme?)
	local main, hot = if theme then theme.main else BLOOD, if theme then theme.hot else HOT
	local ring = SwordFX.neon(Vector3.new(0.15, 2, 2), ground * CFrame.Angles(0, 0, math.pi / 2), hot)
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.35
	SwordFX.fade(ring, 0.45, { Size = Vector3.new(0.05, 30 * size, 30 * size), Color = main, Transparency = 1 })

	for i = 1, 11 do
		local length = (4 + math.random() * 7) * size
		local yaw = CFrame.Angles(0, i / 11 * math.pi * 2 + (math.random() - 0.5) * 0.4, 0)
		local crack = SwordFX.neon(Vector3.new(0.35, 0.06, length), ground * yaw * CFrame.new(0, 0.03, -length / 2), main)
		task.delay(0.35, SwordFX.fade, crack, 0.9, { Size = Vector3.new(0.02, 0.06, length), Transparency = 1 })

		local rock = SwordFX.neon(Vector3.one * (0.4 + math.random() * 0.8) * math.sqrt(size), ground * yaw * CFrame.new(0, 0.6, -2), Color3.fromRGB(70, 68, 74))
		rock.Material = Enum.Material.Slate
		rock.Anchored = false
		local out = (ground * yaw).LookVector
		rock.AssemblyLinearVelocity = out * (14 + math.random() * 16) * size + Vector3.new(0, (30 + math.random() * 22) * math.sqrt(size), 0)
		rock.AssemblyAngularVelocity = Vector3.new(math.random(), math.random(), math.random()) * 18
		Debris:AddItem(rock, 1.1)
	end

	local anchor = Instance.new("Attachment")
	anchor.CFrame = ground
	anchor.Parent = workspace.Terrain
	local dust = Instance.new("ParticleEmitter")
	dust.Enabled = false
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(120, 104, 104), Color3.fromRGB(50, 44, 48))
	dust.Size = NumberSequence.new(2 * size, 7 * size)
	dust.Transparency = NumberSequence.new(0.45, 1)
	dust.Lifetime = NumberRange.new(0.6, 1.2)
	dust.Speed = NumberRange.new(14, 26)
	dust.SpreadAngle = Vector2.new(85, 85)
	dust.Drag = 4
	dust.Parent = anchor
	dust:Emit(math.floor(26 * size))
	Debris:AddItem(anchor, 1.5)
end

local function jitter(spread: number): Vector3
	return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * spread
end

-- Kilat patah-patah di antara dua titik.
function SwordFX.bolt(from: Vector3, to: Vector3, pieces: number, width: number, spread: number, seconds: number, theme: Theme)
	local previous = from
	for i = 1, pieces do
		local goal = from:Lerp(to, i / pieces) + (if i < pieces then jitter(spread) else Vector3.zero)
		local length = (goal - previous).Magnitude
		if length > 0.02 then
			local piece = SwordFX.neon(Vector3.new(width, width, length + width), CFrame.lookAt(previous:Lerp(goal, 0.5), goal), theme.hot)
			SwordFX.fade(piece, seconds, { Size = Vector3.new(0.01, 0.01, length), Color = theme.main, Transparency = 0.4 })
		end
		previous = goal
	end
end

-- Petir dari langit yang menyambar satu titik.
function SwordFX.skyBolt(position: Vector3, theme: Theme)
	local cloud = position + Vector3.new(math.random(-9, 9), 56, math.random(-9, 9))
	SwordFX.bolt(cloud, position, 12, 0.42, 2, 0.4, theme)
	for i = 1, 3 do
		local joint = cloud:Lerp(position, 0.3 + i * 0.17)
		SwordFX.bolt(joint, joint + Vector3.new(math.random(-9, 9), -9, math.random(-9, 9)), 5, 0.14, 0.9, 0.3, theme)
	end
	SwordFX.play("Lightning1", SwordFX.burst(position, theme.main, 36, 34, 0.35))
end

-- Petir yang menjalar di permukaan tanah ke segala arah.
function SwordFX.arcs(ground: Vector3, count: number, reach: number, theme: Theme)
	for i = 1, count do
		local angle = (i + math.random() * 0.6) / count * math.pi * 2
		local length = reach * (0.55 + math.random() * 0.45)
		local tip = ground + Vector3.new(math.cos(angle) * length, 0.25, math.sin(angle) * length)
		task.delay(math.random() * 0.12, SwordFX.bolt, ground + Vector3.new(0, 0.3, 0), tip, 6, 0.12, 0.7, 0.34, theme)
	end
end

-- Percikan listrik di titik kena, pengganti goresan bilah.
function SwordFX.shock(position: Vector3, heavy: boolean, theme: Theme)
	for _ = 1, if heavy then 7 else 4 do
		SwordFX.bolt(position, position + jitter(if heavy then 3.6 else 2.2), 4, if heavy then 0.13 else 0.09, 0.45, 0.22, theme)
	end
end

-- Senjata berat menghantam tanah di depan penyerang.
-- arcs = jumlah petir yang menjalar di tanah (senjata bermuatan listrik).
function SwordFX.slam(root: BasePart, size: number, reach: number, ignore: { Instance }, theme: Theme?, arcs: number?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast((root.CFrame * CFrame.new(0, 1, -reach)).Position, Vector3.new(0, -9, 0), params)
	if hit then
		SwordFX.shockwave(CFrame.new(hit.Position) * root.CFrame.Rotation, size, theme)
		if arcs and theme then
			SwordFX.arcs(hit.Position, arcs, 11 * size + 2, theme)
			SwordFX.play("Lightning2", root)
		end
		SwordFX.play("GreatSlam", root)
	end
end

return SwordFX
