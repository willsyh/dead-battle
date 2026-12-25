--!strict
-- Berserker Armor: dipasang potong demi potong di client, lalu hancur di akhir finisher.
-- Template dibuat oleh studio/build.luau; ukurannya mengikuti tubuh tiap avatar.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local SwordFX = require(script.Parent.SwordFX)

local BerserkerArmor = {}
BerserkerArmor.__index = BerserkerArmor

local JAW_HINGE = Vector3.new(0, -0.42, 0.25)
local EMBER = Color3.fromRGB(255, 52, 28)

function BerserkerArmor.new(character: Model): any
	local model = Instance.new("Model")
	model.Name = "BerserkerArmor"
	model.Parent = character
	return setmetatable({ character = character, model = model, pieces = {}, hidden = {}, jaw = -30, jawGoal = -30, eyes = {} }, BerserkerArmor)
end

local function hide(self: any, item: any)
	for _, entry in self.hidden do
		if entry.item == item then
			return
		end
	end
	table.insert(self.hidden, { item = item, value = item.Transparency })
	item.Transparency = 1
end

-- Rambut dan aksesori disembunyikan supaya tidak menembus zirah.
local function hideAround(self: any, limb: BasePart)
	for _, accessory in self.character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		local point = handle and handle:FindFirstChildOfClass("Attachment")
		if point and limb:FindFirstChild(point.Name) then
			hide(self, handle)
		end
	end
	if limb.Name == "Head" then
		hide(self, limb)
		for _, child in limb:GetChildren() do
			if child:IsA("Decal") then
				hide(self, child)
			end
		end
	end
end

-- Memasang satu jenis potongan (kiri dan kanan sekaligus bila berpasangan).
function BerserkerArmor.attach(self: any, name: string)
	local folder = script.Parent:FindFirstChild("BerserkerArmor_Parts")
	local template = folder and folder:FindFirstChild(name)
	if not template then
		return
	end
	local on, ref, offset = template:GetAttribute("On"), template:GetAttribute("Ref"), template:GetAttribute("Offset")
	local paired = template:GetAttribute("Paired")
	for _, side in if paired then { "Right", "Left" } else { "" } do
		local limb = self.character:FindFirstChild(side .. on)
		if not limb then
			continue
		end
		if name ~= "Jaw" and name ~= "HelmGlow" and name ~= "ChestGlow" then
			-- Tunggu potongan zirah cukup besar untuk menutupinya.
			task.delay(0.12, function()
				if not self.broken then
					hideAround(self, limb)
				end
			end)
		end
		local scale = limb.Size / ref
		local turn = if side == "Left" and template:GetAttribute("Turn") then CFrame.Angles(0, math.pi, 0) else CFrame.identity
		local goal = turn * CFrame.new(offset * scale)
		local size = template.Size * scale

		local part = template:Clone()
		part.Anchored = false
		local color, material = part.Color, part.Material
		part.Size = size * 0.25
		part.Color = EMBER
		part.Material = Enum.Material.Neon
		local weld = Instance.new("Weld")
		weld.Part0 = limb
		weld.Part1 = part
		weld.C0 = turn * CFrame.new(offset * scale * 0.4)
		weld.Parent = part
		part.Parent = self.model

		-- Tumbuh sebagai bara, melewati ukuran asli sedikit, lalu mengeras jadi logam.
		local info = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		TweenService:Create(part, info, { Size = size }):Play()
		TweenService:Create(weld, info, { C0 = goal }):Play()
		if material ~= Enum.Material.Neon then
			task.delay(0.17, function()
				part.Material = material
				TweenService:Create(part, TweenInfo.new(0.35), { Color = color }):Play()
			end)
		end
		SwordFX.burst(limb.Position, EMBER, 10, 14, 0.22)
		table.insert(self.pieces, { name = name, part = part, weld = weld, goal = goal, scale = scale, born = os.clock() })
		if name == "HelmGlow" then
			self:_eyeTrails(part, offset, scale)
		end
	end
end

-- Jejak cahaya merah dari kedua mata.
function BerserkerArmor._eyeTrails(self: any, part: BasePart, offset: Vector3, scale: Vector3)
	for _, x in { -0.45, 0.45 } do
		local center = (Vector3.new(x, 0.38, -0.7) - offset) * scale
		local ends = {}
		for _, y in { 0.07, -0.07 } do
			local point = Instance.new("Attachment")
			point.Position = center + Vector3.new(0, y, 0)
			point.Parent = part
			table.insert(ends, point)
		end
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = ends[1], ends[2]
		trail.Lifetime = 0.45
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.FaceCamera = true
		trail.Color = ColorSequence.new(EMBER)
		trail.Transparency = NumberSequence.new(0, 1)
		trail.WidthScale = NumberSequence.new(1, 0.1)
		trail.Enabled = false
		trail.Parent = part
		table.insert(self.eyes, trail)
	end
end

function BerserkerArmor.setEyeTrails(self: any, enabled: boolean)
	for _, trail in self.eyes do
		trail.Enabled = enabled
	end
end

-- Derajat bukaan rahang: 0 = terkatup, minus = terbuka.
function BerserkerArmor.setJaw(self: any, degrees: number)
	self.jawGoal = degrees
end

-- Dipanggil tiap frame: rahang, jubah berkibar, dan getaran saat mengaum.
function BerserkerArmor.update(self: any, dt: number, wind: number)
	self.jaw += (self.jawGoal - self.jaw) * (1 - math.exp(-32 * dt))
	local now = os.clock()
	for _, piece in self.pieces do
		if now - piece.born < 0.21 or not piece.weld.Parent then
			continue
		end
		if piece.name == "Jaw" then
			local hinge = JAW_HINGE * piece.scale
			piece.weld.C0 = CFrame.new(hinge) * CFrame.Angles(math.rad(self.jaw), 0, 0) * CFrame.new(-hinge) * piece.goal
		elseif piece.name == "Cape" then
			local top = Vector3.new(0, 0.8, 0.7) * piece.scale
			local lift = 10 + wind * 42 + math.sin(now * 7) * (3 + wind * 6)
			piece.weld.C0 = CFrame.new(top) * CFrame.Angles(-math.rad(lift), 0, math.rad(math.sin(now * 4.3) * 4)) * CFrame.new(-top) * piece.goal
		end
	end
end

-- Bayangan merah yang tertinggal saat melesat.
function BerserkerArmor.afterimage(self: any)
	for _, piece in self.pieces do
		if piece.name == "ChestGlow" or piece.name == "Hand" or piece.name == "Foot" then
			continue
		end
		local ghost = piece.part:Clone()
		ghost:ClearAllChildren()
		ghost.Anchored = true
		ghost.Material = Enum.Material.Neon
		ghost.Color = Color3.fromRGB(190, 16, 20)
		ghost.Transparency = 0.55
		ghost.CastShadow = false
		ghost.Parent = workspace
		SwordFX.fade(ghost, 0.38, { Transparency = 1 })
	end
end

function BerserkerArmor.shatter(self: any)
	if self.broken then
		return
	end
	self.broken = true
	for _, entry in self.hidden do
		entry.item.Transparency = entry.value
	end
	for _, piece in self.pieces do
		local part = piece.part
		if not part:IsDescendantOf(workspace) then
			continue
		end
		local cframe = part.CFrame
		piece.weld:Destroy()
		part:ClearAllChildren()
		part.CFrame = cframe
		part.Massless = false
		part.Color = EMBER
		part.Material = Enum.Material.Neon
		part.Parent = workspace
		local out = (cframe.Position - self.character:GetPivot().Position) * Vector3.new(1, 0.4, 1)
		part.AssemblyLinearVelocity = out * 7 + Vector3.new(0, 14 + math.random() * 12, 0)
		part.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16
		SwordFX.fade(part, 0.7, { Transparency = 1, Size = part.Size * 0.4 })
	end
	Debris:AddItem(self.model, 0.1)
end

return BerserkerArmor
