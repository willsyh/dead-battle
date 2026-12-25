--!strict
-- Tampilan kemampuan Benteng: dinding cahaya di depan pemegang tameng, makin terang tiap menahan serangan.

local TweenService = game:GetService("TweenService")

local SwordFX = require(script.Parent.SwordFX)

local GuardFX = {}
local walls: { [Model]: Part } = {}

function GuardFX.set(character: Model, active: boolean, theme: SwordFX.Theme?)
	local old = walls[character]
	if old then
		walls[character] = nil
		SwordFX.fade(old, 0.2, { Transparency = 1, Size = old.Size * 1.15 })
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not active or not theme or not root then
		return
	end
	local wall = SwordFX.neon(Vector3.new(0.5, 0.5, 0.12), root.CFrame * CFrame.new(0, 0.2, -2.9), theme.main)
	wall.Material = Enum.Material.ForceField
	wall.Anchored = false
	wall.Massless = true
	wall.Transparency = -1
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, wall
	weld.Parent = wall
	local light = Instance.new("PointLight")
	light.Color = theme.main
	light.Range = 12
	light.Brightness = 1.5
	light.Parent = wall
	wall.Parent = character
	walls[character] = wall
	TweenService:Create(wall, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(7, 6.6, 0.12) }):Play()
	SwordFX.play("GuardUp", root)
end

function GuardFX.absorb(character: Model, position: Vector3, theme: SwordFX.Theme)
	SwordFX.burst(position, theme.main, 34, 34, 0.32)
	SwordFX.play("GuardBlock", character:FindFirstChild("HumanoidRootPart"))
	local wall = walls[character]
	local light = wall and wall:FindFirstChildOfClass("PointLight")
	if wall and light then
		light.Brightness += 2.5
		wall.Color = theme.hot
		TweenService:Create(wall, TweenInfo.new(0.35), { Color = theme.main }):Play()
	end
	-- Riak cahaya di titik tertahan.
	local ripple = SwordFX.neon(Vector3.new(0.1, 1, 1), CFrame.lookAt(position, character:GetPivot().Position) * CFrame.Angles(0, math.pi / 2, 0), theme.hot)
	ripple.Shape = Enum.PartType.Cylinder
	ripple.Transparency = 0.3
	SwordFX.fade(ripple, 0.3, { Size = Vector3.new(0.03, 6, 6), Color = theme.main, Transparency = 1 })
end

return GuardFX
