--!strict
-- Panggung finisher mewah: langit lukisan dan lantai luas jauh di atas map. Hanya penyerang dan
-- korban yang melihatnya, lewat tiruan mereka; badan yang asli tetap di tempatnya di map.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Ghost = require(script.Parent.Ghost)

local Stage = {}

local HEIGHT = 3000
local HORIZON = Color3.fromRGB(27, 78, 190)
local LIGHT = {
	ClockTime = 14.2, GeographicLatitude = 30, Brightness = 2.4, ExposureCompensation = 0, EnvironmentDiffuseScale = 0.4, EnvironmentSpecularScale = 0.6,
	Ambient = Color3.fromRGB(112, 132, 186), OutdoorAmbient = Color3.fromRGB(138, 158, 214), ColorShift_Top = Color3.fromRGB(150, 186, 226),
	FogColor = HORIZON, FogStart = 60, FogEnd = 1000,
}

export type Stage = {
	attacker: Ghost.Ghost, victim: Ghost.Ghost, frame: CFrame,
	impactFrame: (number) -> (), destroy: () -> (),
}

local function vignette(parent: ScreenGui)
	for _, side in { { 0, 0, 0.3, 1, 0 }, { 0.7, 0, 0.3, 1, 180 }, { 0, 0, 1, 0.34, 90 }, { 0, 0.66, 1, 0.34, 270 } } do
		local shade = Instance.new("Frame")
		shade.BackgroundColor3 = Color3.fromRGB(0, 2, 18)
		shade.BorderSizePixel = 0
		shade.Position = UDim2.fromScale(side[1], side[2])
		shade.Size = UDim2.fromScale(side[3], side[4])
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = side[5]
		gradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.5, 0.86), NumberSequenceKeypoint.new(1, 1) })
		gradient.Parent = shade
		shade.Parent = parent
	end
end

local function motes(): Part
	local box = Instance.new("Part")
	box.Name = "SerpihCahaya"
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency = true, false, false, false, 1
	box.Size = Vector3.new(26, 16, 26)
	local dust = Instance.new("ParticleEmitter")
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	dust.Color = ColorSequence.new(Color3.fromRGB(226, 250, 255))
	dust.LightEmission = 1
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.09), NumberSequenceKeypoint.new(1, 0) })
	dust.Squash = NumberSequence.new(1.2)
	dust.Lifetime = NumberRange.new(0.8, 1.8)
	dust.Speed = NumberRange.new(1, 5)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.RotSpeed = NumberRange.new(-120, 120)
	dust.Rate = 70
	dust.Parent = box
	box.Parent = workspace
	dust:Emit(60)
	return box
end

function Stage.create(character: Model, target: Model, frame: CFrame, ground: number): Stage?
	local attacker = Ghost.create(character, "PemeranPenyerang")
	local victim = Ghost.create(target, "PemeranKorban")
	if not attacker or not victim then
		for _, ghost in { attacker, victim } do
			if ghost then
				ghost.destroy()
			end
		end
		return nil
	end
	-- Arah tetap, supaya komposisi awan di tiap adegan selalu sama.
	local set = CFrame.new(frame.Position.X, HEIGHT, frame.Position.Z)
	victim.root.CFrame = set * CFrame.Angles(0, math.pi, 0)
	attacker.show(0)
	victim.show(0)

	local floor = Instance.new("Part")
	floor.Name = "LantaiPanggung"
	floor.Anchored, floor.CanCollide, floor.CanTouch = true, false, false
	floor.Size = Vector3.new(2048, 1, 2048)
	floor.Material = Enum.Material.Pavement
	floor.Color = Color3.fromRGB(112, 116, 138)
	floor.CFrame = set * CFrame.new(0, ground - 0.5, 0)
	floor.Parent = workspace

	-- Suasana map disimpan lalu dikembalikan persis seperti semula.
	local before: { [string]: any } = {}
	for name, value in LIGHT :: { [string]: any } do
		before[name] = (Lighting :: any)[name];
		(Lighting :: any)[name] = value
	end
	local removed: { Instance } = {}
	local muted: { PostEffect } = {}
	for _, child in Lighting:GetChildren() do
		if child:IsA("Sky") or child:IsA("Atmosphere") then
			table.insert(removed, child)
			child.Parent = nil
		elseif child:IsA("PostEffect") and child.Enabled then
			table.insert(muted, child)
			child.Enabled = false
		end
	end
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	local cloudy = clouds ~= nil and clouds.Enabled
	if clouds then
		clouds.Enabled = false
	end

	-- HUD lain (petunjuk lobby, tombol) disembunyikan selama adegan.
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local hidden: { ScreenGui } = {}
	for _, screen in playerGui:GetChildren() do
		if screen:IsA("ScreenGui") and screen.Enabled and screen.Name ~= "UltimateBars" then
			table.insert(hidden, screen)
			screen.Enabled = false
		end
	end

	local own: { Instance } = { floor }
	local folder = script.Parent:FindFirstChild("VfxParts")
	local source = folder and folder:FindFirstChild("LangitLukisan")
	if source then
		local sky = source:Clone()
		sky.Parent = Lighting
		table.insert(own, sky)
	end
	local grade = Instance.new("ColorCorrectionEffect")
	grade.TintColor = Color3.fromRGB(226, 240, 255)
	grade.Saturation, grade.Contrast = 0.22, 0.2
	grade.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.55, 22, 1.5
	bloom.Parent = Lighting
	local dust = motes()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PanggungGui"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 49
	vignette(gui)
	gui.Parent = playerGui
	for _, item in { grade, bloom, dust, gui } :: { Instance } do
		table.insert(own, item)
	end
	local follow = RunService.PreRender:Connect(function()
		dust.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -11)
	end)

	return {
		attacker = attacker, victim = victim, frame = set,
		-- Satu kedipan hitam-putih-biru, seperti gambar kunci anime saat pukulan mendarat.
		impactFrame = function(seconds: number)
			if GuiService.ReducedMotionEnabled then
				return
			end
			grade.TintColor = Color3.fromRGB(150, 190, 255)
			grade.Saturation, grade.Contrast, grade.Brightness = 0.6, 6, -0.1
			task.delay(seconds, function()
				grade.TintColor, grade.Contrast, grade.Brightness = Color3.fromRGB(226, 240, 255), 0.55, 0.22
				TweenService:Create(grade, TweenInfo.new(0.5), { Contrast = 0.2, Brightness = 0, Saturation = 0.22 }):Play()
			end)
		end,
		destroy = function()
			follow:Disconnect()
			attacker.destroy()
			victim.destroy()
			for _, item in own do
				item:Destroy()
			end
			for name, value in before do
				(Lighting :: any)[name] = value
			end
			for _, child in removed do
				child.Parent = Lighting
			end
			for _, effect in muted do
				effect.Enabled = true
			end
			if clouds then
				clouds.Enabled = cloudy
			end
			for _, screen in hidden do
				screen.Enabled = true
			end
		end,
	}
end

return Stage
