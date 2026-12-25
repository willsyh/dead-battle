--!strict
-- Tampilan saat menyelinap: badan menjadi bayangan samar, asap tipis mengikuti, dan layar pemilik
-- menggelap. Pemain lain hampir tidak bisa melihatnya.

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local SwordFX = require(script.Parent.SwordFX)

local StealthFX = {}
local active: { [Model]: () -> () } = {}

local function smokeOn(root: BasePart): ParticleEmitter
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Color3.fromRGB(26, 48, 40), Color3.fromRGB(6, 10, 10))
	puff.Size = NumberSequence.new(1.2, 3)
	puff.Transparency = NumberSequence.new(0.72, 1)
	puff.Lifetime = NumberRange.new(0.5, 0.9)
	puff.Speed = NumberRange.new(0.5, 2)
	puff.SpreadAngle = Vector2.new(180, 180)
	puff.Rate = 10
	puff.Parent = root
	return puff
end

local function enter(character: Model, theme: SwordFX.Theme)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local mine = character == Players.LocalPlayer.Character
	local faded: { [Instance]: number } = {}
	local ghost = if mine then 0.68 else 0.94
	for _, d in character:GetDescendants() do
		if (d:IsA("BasePart") or d:IsA("Decal")) and (d :: any).Transparency < ghost then
			faded[d] = (d :: any).Transparency
			TweenService:Create(d, TweenInfo.new(0.25), { Transparency = ghost }):Play()
		end
	end
	local puff = smokeOn(root)
	puff:Emit(if mine then 16 else 10)
	SwordFX.play("StealthIn", root)

	-- Langkah kaki tidak terdengar.
	local steps = root:FindFirstChild("Running") :: Sound?
	local volume = if steps then steps.Volume else 0
	if steps then
		steps.Volume = 0
	end

	local extras: { Instance } = {}
	if mine then
		local ink = Instance.new("Highlight")
		ink.FillColor = Color3.fromRGB(6, 14, 12)
		ink.FillTransparency = 0.45
		ink.OutlineColor = theme.main
		ink.OutlineTransparency = 0.45
		ink.DepthMode = Enum.HighlightDepthMode.Occluded
		ink.Parent = character
		local dark = Instance.new("ColorCorrectionEffect")
		dark.Parent = Lighting
		TweenService:Create(dark, TweenInfo.new(0.35), { TintColor = Color3.fromRGB(150, 188, 174), Saturation = -0.45, Contrast = 0.15, Brightness = -0.05 }):Play()
		extras = { ink, dark }
	end
	active[character] = function()
		for d, transparency in faded do
			if d.Parent then
				-- Tween baru menggantikan tween masuk yang mungkin belum selesai.
				TweenService:Create(d, TweenInfo.new(0.06), { Transparency = transparency }):Play()
			end
		end
		if steps then
			steps.Volume = volume
		end
		puff.Enabled = false
		puff:Emit(8)
		Debris:AddItem(puff, 1)
		for _, extra in extras do
			extra:Destroy()
		end
	end
end

function StealthFX.set(character: Model, hidden: boolean, theme: SwordFX.Theme?)
	local leave = active[character]
	if leave then
		active[character] = nil
		leave()
	end
	if hidden and theme then
		enter(character, theme)
	end
end

return StealthFX
