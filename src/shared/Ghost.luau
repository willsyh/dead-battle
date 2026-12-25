--!strict
-- Tiruan karakter untuk finisher (bayangan, titan): hanya tampilan, digerakkan lewat PoseAnimator.

local Offhand = require(script.Parent.Offhand)
local PoseAnimator = require(script.Parent.PoseAnimator)

local Ghost = {}

local REMOVE = { "LuaSourceContainer", "Highlight", "Light", "ParticleEmitter", "Sound", "Clothing", "ShirtGraphic", "Decal", "SurfaceAppearance", "ForceField", "BillboardGui" }

export type Ghost = { model: Model, root: BasePart, head: BasePart, poses: any, show: (number) -> (), destroy: () -> () }

-- paint mewarnai tiap bagian. Tiruan muncul tak terlihat; show() mengatur transparansinya.
function Ghost.create(character: Model, name: string, paint: (BasePart) -> ()): Ghost?
	local archivable = character.Archivable
	character.Archivable = true
	local model = character:Clone()
	character.Archivable = archivable
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local head = model and model:FindFirstChild("Head") :: BasePart?
	if not model or not root or not head then
		return nil
	end
	local parts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		for _, class in REMOVE do
			if d:IsA(class) then
				d:Destroy()
				break
			end
		end
		if d:IsA("Humanoid") then
			d.EvaluateStateMachine = false
			d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = false, false, false, false
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
			paint(d)
			if d.Transparency < 1 then
				table.insert(parts, d)
			end
			d.Transparency = 1
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		end
	end
	root.Anchored = true
	model.Name = name
	model.Parent = workspace
	local tool = model:FindFirstChildOfClass("Tool")
	if tool then
		Offhand.attach(tool, model)
	end
	return {
		model = model, root = root, head = head, poses = PoseAnimator.get(model),
		show = function(transparency: number)
			for _, part in parts do
				part.Transparency = transparency
			end
		end,
		destroy = function()
			model:Destroy()
		end,
	}
end

return Ghost
