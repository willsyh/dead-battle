--!strict
-- Tampilan senjata yang dilempar: tiruan senjata terbang berputar, yang di tangan disembunyikan.

local RunService = game:GetService("RunService")

local Config = require(script.Parent.SwordConfig)
local CameraFX = require(script.Parent.CameraFX)
local PoseAnimator = require(script.Parent.PoseAnimator)
local SwordFX = require(script.Parent.SwordFX)
local Throw = require(script.Parent.Throw)

local ThrowFX = {}
local flying: { [Model]: boolean } = {}

function ThrowFX.busy(character: Model): boolean
	return flying[character] == true
end

-- Tiruan senjata yang bisa digerakkan bebas. move() menerima CFrame gagang.
function ThrowFX.projectile(tool: Instance, theme: SwordFX.Theme): any
	local handle = tool:FindFirstChild("Handle") :: BasePart
	local model = Instance.new("Model")
	model.Name = "SenjataLempar"
	local copies: { [BasePart]: CFrame } = {}
	local hidden: { [BasePart]: number } = {}
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local copy = part:Clone()
			copy:ClearAllChildren()
			copy.Anchored = true
			copy.CanCollide, copy.CanQuery, copy.CanTouch = false, false, false
			copy.Parent = model
			copies[copy] = handle.CFrame:ToObjectSpace(part.CFrame)
			hidden[part] = part.Transparency
			part.Transparency = 1
		end
	end
	local core = SwordFX.neon(Vector3.one * 0.2, handle.CFrame, theme.main)
	core.Transparency = 1
	copies[core] = CFrame.new(0, 1.85, 0)
	local ends = {}
	for _, x in { -0.6, 0.6 } do
		local point = Instance.new("Attachment")
		point.Position = Vector3.new(x, 0, 0)
		point.Parent = core
		table.insert(ends, point)
	end
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = ends[1], ends[2]
	trail.Lifetime = 0.22
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(theme.hot, theme.main)
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.Parent = core
	local light = Instance.new("PointLight")
	light.Color = theme.main
	light.Range = 14
	light.Brightness = 4
	light.Parent = core
	core.Parent = model
	local function move(cframe: CFrame)
		for part, offset in copies do
			part.CFrame = cframe * offset
		end
	end
	move(handle.CFrame)
	model.Parent = workspace
	return {
		core = core,
		trail = trail,
		move = move,
		destroy = function()
			model:Destroy()
			for part, transparency in hidden do
				part.Transparency = transparency
			end
		end,
	}
end

-- Senjata berputar pada kepalanya, bukan pada gagang.
function ThrowFX.tumble(position: Vector3, direction: Vector3, spin: number): CFrame
	return CFrame.lookAt(position, position + direction) * CFrame.Angles(-spin, 0, 0) * CFrame.new(0, -1.85, 0)
end

-- Lempar, tembus, lalu kembali ke tangan.
function ThrowFX.fly(character: Model, mine: boolean)
	local weapon, tool = Config.held(character)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not weapon or not tool or not weapon.Throw or not root or flying[character] then
		return
	end
	local info, theme = weapon.Throw, weapon.theme
	local handle = tool:FindFirstChild("Handle") :: BasePart
	local origin, direction, distance = Throw.path(root, info.range, { character })
	local far = origin + direction * distance
	local duration = distance / info.speed
	local thrown = ThrowFX.projectile(tool, theme)
	flying[character] = true
	SwordFX.play(info.swing, handle)

	local started, last, sparkAt, turned = os.clock(), origin, 0, false
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		local held = tool.Parent == character and character:IsDescendantOf(workspace)
		if t >= duration * 2 or not held then
			connection:Disconnect()
			thrown.destroy()
			flying[character] = nil
			if held then
				local poses = PoseAnimator.get(character)
				if not character:GetAttribute("Staggered") then
					poses:Play(info.catchClip)
				end
				SwordFX.play(info.catchSound, handle)
				SwordFX.burst((handle.CFrame * CFrame.new(0, 1.85, 0)).Position, theme.main, 18, 20, 0.25)
				if mine then
					CameraFX.shake(0.32)
					CameraFX.kick(1.2, 0, 0)
				end
			end
			return
		end
		local position = if t < duration
			then origin:Lerp(far, 1 - (1 - t / duration) ^ 1.6)
			else far:Lerp(handle.Position, ((t - duration) / duration) ^ 1.3)
		if t >= duration and not turned then
			turned = true
			SwordFX.burst(far, theme.main, 16, 22, 0.25)
			SwordFX.play(info.swing, thrown.core)
		end
		thrown.move(ThrowFX.tumble(position, direction, t * 34))
		if t > sparkAt then
			sparkAt = t + 0.045
			SwordFX.bolt(last, position, 3, 0.07, 0.5, 0.2, theme)
			last = position
		end
	end)
end

return ThrowFX
