--!strict
-- Finisher Pedang: menembus musuh, berhenti membelakanginya, hening, lalu semua tebasan meledak sekaligus.

local CameraFX = require(script.Parent.CameraFX)
local SwordFX = require(script.Parent.SwordFX)

local BLOOD = Color3.fromRGB(255, 40, 46)
local HOT = Color3.fromRGB(255, 214, 200)

local LightningScene = {}

function LightningScene.direct(ctx: any): any
	local at, ult, root = ctx.at, ctx.ult, ctx.root
	at(0, function()
		SwordFX.play("UltCharge", root)
	end)
	at(ult.stillAt, function()
		ctx.poses:Play(ult.stillClip)
	end)
	at(ult.impactTime - 0.3, function()
		SwordFX.play("Glint", root)
	end)

	-- Tebasan yang tertunda bermunculan beruntun di tubuh musuh.
	local random = Random.new(11)
	for i = 1, 9 do
		local tilt, turn = random:NextNumber(-75, 75), random:NextNumber(0, 180)
		at(ult.impactTime - 0.02 + i * 0.022, function()
			local center = ctx.frame * CFrame.new(random:NextNumber(-0.6, 0.6), random:NextNumber(-0.8, 1.2), 0)
			local line = SwordFX.neon(Vector3.new(0.12, 0.7, 9), center * CFrame.Angles(0, math.rad(turn), 0) * CFrame.Angles(math.rad(tilt), 0, 0), HOT)
			SwordFX.fade(line, 0.55, { Size = Vector3.new(0.03, 0.04, 19), Color = BLOOD, Transparency = 0.2 })
			if ctx.involved and i % 3 == 0 then
				CameraFX.shake(0.35)
			end
		end)
	end
	return {
		update = function() end,
		stop = function() end,
		camera = function(t: number): (CFrame?, number?)
			if t < ult.stillAt then
				return nil, nil
			end
			-- Penyerang di depan kamera, musuh di belakangnya.
			local a = math.clamp((t - ult.stillAt) / (ult.length - ult.stillAt), 0, 1)
			local from = ctx.base * CFrame.new(2.9 - 0.6 * a, 0.1, ult.endDistance - 7.4 + 0.8 * a)
			return CFrame.lookAt(from.Position, (ctx.base * CFrame.new(-0.9, 0.7, 0)).Position), 52 - 4 * a
		end,
	}
end

return LightningScene
