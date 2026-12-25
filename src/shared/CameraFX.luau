--!strict
-- Guncangan dan hentakan kamera. "Trauma" 0-1 menurun sendiri; guncangan = trauma kuadrat,
-- jadi pukulan kecil terasa halus dan pukulan besar benar-benar menghentak.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local CameraFX = {}

local MAX_ANGLE = math.rad(3.2)
local MAX_SHIFT = 0.55
local DECAY = 1.9
local FREQUENCY = 17

local trauma = 0
local kick = Vector3.zero -- x = pitch, y = yaw, z = roll (radian)
local fovOffset = 0
local appliedFov = 0
local seed = math.random() * 1000

function CameraFX.shake(amount: number)
	trauma = math.min(1, trauma + amount)
end

-- Hentakan searah pukulan (derajat), lalu kembali dengan cepat.
function CameraFX.kick(pitch: number, yaw: number, roll: number)
	kick += Vector3.new(math.rad(pitch), math.rad(yaw), math.rad(roll))
end

function CameraFX.punch(degrees: number)
	fovOffset = degrees
end

function CameraFX.reset()
	workspace.CurrentCamera.FieldOfView -= appliedFov
	trauma, kick, fovOffset, appliedFov = 0, Vector3.zero, 0, 0
end

if RunService:IsClient() then
	RunService:BindToRenderStep("DeadBattleCameraFX", Enum.RenderPriority.Camera.Value + 8, function(dt)
		local camera = workspace.CurrentCamera
		if GuiService.ReducedMotionEnabled then
			trauma, kick, fovOffset = 0, Vector3.zero, 0
		end
		if trauma > 0 or kick.Magnitude > 0.0005 then
			local power = trauma * trauma
			local t = os.clock() * FREQUENCY
			local function n(row: number): number
				return math.clamp(math.noise(seed + row * 37, t), -0.5, 0.5) * 2 * power
			end
			camera.CFrame *= CFrame.new(n(1) * MAX_SHIFT, n(2) * MAX_SHIFT, 0)
				* CFrame.Angles(n(3) * MAX_ANGLE + kick.X, n(4) * MAX_ANGLE + kick.Y, n(5) * MAX_ANGLE * 1.4 + kick.Z)
			trauma = math.max(0, trauma - DECAY * dt)
			kick *= math.exp(-13 * dt)
		end
		-- Adegan ultimate mengatur FOV sendiri setiap frame.
		if camera.CameraType == Enum.CameraType.Scriptable then
			appliedFov = 0
		elseif fovOffset ~= 0 or appliedFov ~= 0 then
			fovOffset *= math.exp(-10 * dt)
			if math.abs(fovOffset) < 0.05 then
				fovOffset = 0
			end
			camera.FieldOfView += fovOffset - appliedFov
			appliedFov = fovOffset
		end
	end)
end

return CameraFX
