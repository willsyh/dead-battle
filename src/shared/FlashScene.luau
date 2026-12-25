--!strict
-- Finisher Rapier: hormat, dua belas tebasan kilat yang makin cepat dari segala arah,
-- satu tusukan yang membekukan waktu, lalu petir menyambar dari ujung bilah.

local CameraFX = require(script.Parent.CameraFX)
local Config = require(script.Parent.SwordConfig)
local SwordFX = require(script.Parent.SwordFX)

local FlashScene = {}

local HALF = 0.045 -- setengah waktu melintas
local RADIUS = 6.5

function FlashScene.direct(ctx: any): any
	local at, ult, root, poses = ctx.at, ctx.ult, ctx.root, ctx.poses
	local home, theme = ctx.frame, ctx.theme
	local start = ult.startDistance
	local lift = home:ToObjectSpace(ctx.base).Y
	local low = home:ToObjectSpace(ctx.ground).Y
	local random = Random.new(23)
	local tool = ctx.character:FindFirstChild("Rapier")
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	local CHEST = Vector3.new(0, 0.6, 0)

	local function shake(amount: number)
		if ctx.involved then
			CameraFX.shake(amount)
		end
	end
	-- Sambaran petir patah-patah antara dua titik (relatif ke adegan).
	local function bolt(from: Vector3, to: Vector3, pieces: number, width: number, spread: number, seconds: number)
		local previous = from
		for i = 1, pieces do
			local goal = from:Lerp(to, i / pieces)
			if i < pieces then
				goal += Vector3.new(random:NextNumber(-spread, spread), random:NextNumber(-spread, spread), random:NextNumber(-spread, spread))
			end
			local length = (goal - previous).Magnitude
			local cframe = home * CFrame.lookAt(previous:Lerp(goal, 0.5), goal)
			local piece = SwordFX.neon(Vector3.new(width, width, length + width), cframe, theme.hot)
			SwordFX.fade(piece, seconds, { Size = Vector3.new(0.01, 0.01, length), Color = theme.main, Transparency = 0.4 })
			previous = goal
		end
	end
	-- Bayangan listrik yang tertinggal di lintasan.
	local function afterimage()
		for _, part in ctx.character:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 0.9 and not part:FindFirstAncestorOfClass("Accessory") then
				local copy = part:Clone()
				copy:ClearAllChildren()
				copy.Anchored = true
				copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = false, false, false, false
				copy.Material = Enum.Material.Neon
				copy.Color = theme.main
				copy.Transparency = 0.45
				copy.Parent = workspace
				SwordFX.fade(copy, 0.3, { Transparency = 1 })
			end
		end
	end

	-- Lintasan: sudut melompat 137,5 derajat tiap kali, jadi arahnya tidak pernah terasa berulang.
	local passes = {}
	for i, hit in ult.hits do
		local angle = math.rad(i * 137.5)
		local outward = Vector3.new(math.sin(angle), 0, math.cos(angle)) * RADIUS
		local height = if i % 3 == 0 then 4.5 else 0
		table.insert(passes, {
			hit = hit,
			from = outward + Vector3.new(0, height, 0),
			to = -outward + Vector3.new(0, if i % 3 == 1 and i > 1 then 3 else 0, 0),
		})
	end
	local stand = CFrame.new(0, 0, start)
	local touche = CFrame.new(0, 0, start - 0.9)
	local function attackerAt(t: number): CFrame
		if t < passes[1].hit - HALF then
			return stand
		elseif t < ult.toucheAt then
			local current = passes[1]
			for _, pass in passes do
				if t >= pass.hit - HALF then
					current = pass
				end
			end
			local a = math.clamp((t - current.hit + HALF) / (HALF * 2), 0, 1)
			local flat = (current.to - current.from) * Vector3.new(1, 0, 1)
			return CFrame.lookAt(Vector3.zero, flat) + current.from:Lerp(current.to, a)
		end
		return touche:Lerp(stand, math.clamp((t - ult.impactTime - 0.3) / 0.25, 0, 1))
	end

	-- 1. Hormat; listrik mulai merambat di bilah.
	at(0.02, function()
		SwordFX.play("RapierEquip", root)
	end)
	at(0.34, function()
		SwordFX.play("RapierWhip", root)
	end)
	for i = 0, 5 do
		at(0.5 + i * 0.075, function()
			if handle then
				local point = (handle.CFrame * CFrame.new(0, 1 + i, 0)).Position
				SwordFX.burst(point, theme.main, 7, 14, 0.18)
				local a = home:PointToObjectSpace(point)
				bolt(a, a + Vector3.new(random:NextNumber(-1.4, 1.4), random:NextNumber(-1, 1.4), random:NextNumber(-1.4, 1.4)), 3, 0.05, 0.25, 0.18)
			end
			if i == 0 then
				SwordFX.play("Arc", root)
			end
		end)
	end
	at(ult.coilAt, function()
		poses:Play(ult.coilClip)
	end)

	-- 2. Tebasan kilat.
	at(passes[1].hit - HALF, function()
		SwordFX.shockwave(ctx.ground * CFrame.new(0, 0, start), 0.3, theme)
		SwordFX.play("FlashGo", root)
		ctx.targetPoses:Play(ult.reelClip)
		bolt(Vector3.new(0, 0, start), passes[1].from, 6, 0.14, 0.6, 0.35)
	end)
	for i, pass in passes do
		at(pass.hit - HALF, function()
			local clip = ult.flashClips[(i - 1) % 3 + 1]
			poses:Play(clip)
			afterimage()
		end)
		at(pass.hit, function()
			local direction = (pass.to - pass.from).Unit
			local center = home * CFrame.lookAt(CHEST, CHEST + direction)
			local line = SwordFX.neon(Vector3.new(0.07, 0.42, 9), center * CFrame.Angles(0, 0, math.rad(random:NextNumber(-80, 80))), theme.hot)
			SwordFX.fade(line, 0.26, { Size = Vector3.new(0.01, 0.02, 20), Color = theme.main, Transparency = 0.3 })
			SwordFX.hit(ctx.target, home * CHEST, false, theme)
			SwordFX.play(if i % 2 == 0 then "FlashSlash1" else "FlashSlash2", ctx.body)
			shake(0.16 + 0.02 * i)
		end)
		at(pass.hit + HALF, function()
			bolt(pass.from, pass.to, 7, 0.1, 0.7, 0.4)
			if i % 4 == 0 then
				SwordFX.play("Arc", ctx.body)
			end
		end)
	end

	-- 3. Touche: semuanya berhenti.
	at(ult.toucheAt, function()
		poses:Play(ult.toucheClip)
		afterimage()
		SwordFX.play("RapierLunge", root)
	end)
	at(ult.toucheAt + 0.05, function()
		SwordFX.play("RapierPierce", ctx.body)
		SwordFX.burst(home * CHEST, theme.main, 16, 20, 0.24)
		shake(0.35)
	end)

	-- 4. Petir menyambar, dan semua bekas tebasan menyala bersamaan.
	at(ult.impactTime - 0.02, function()
		SwordFX.play("Thunder", ctx.body)
	end)
	at(ult.impactTime, function()
		for i = 1, 3 do
			local top = Vector3.new(random:NextNumber(-9, 9), 42, random:NextNumber(-9, 9))
			bolt(top, Vector3.new(0, low, 0), 11, if i == 1 then 0.7 else 0.28, 2, 0.5)
		end
		for i = 1, 10 do
			local angle = i / 10 * math.pi * 2
			local out = Vector3.new(math.sin(angle), 0, math.cos(angle))
			bolt(Vector3.new(0, low + 0.15, 0), out * random:NextNumber(7, 12) + Vector3.new(0, low + 0.15, 0), 5, 0.13, 0.5, 0.6)
			local line = SwordFX.neon(Vector3.new(0.06, 0.3, 8), home * CFrame.new(CHEST) * CFrame.Angles(random:NextNumber(-1.2, 1.2), angle / 2, 0), theme.hot)
			SwordFX.fade(line, 0.4, { Size = Vector3.new(0.01, 0.02, 22), Color = theme.main, Transparency = 0.3 })
		end
		SwordFX.burst(home * CHEST, theme.main, 80, 52, 0.4)
		if ctx.victim.Health > 0 then
			ctx.targetPoses:Play(Config.FlinchHeavy)
		end
	end)
	at(ult.impactTime + 0.28, function()
		poses:Play(ult.restClip)
	end)
	at(ult.impactTime + 0.6, function()
		SwordFX.play("RapierWhip", root)
	end)

	return {
		attacker = attackerAt,
		update = function() end,
		stop = function() end,
		camera = function(t: number): (CFrame?, number?)
			local me = Vector3.new(0, lift, start)
			local from, to, fov
			if t < ult.coilAt then
				-- Dari samping depan, bilah melintang di layar.
				local a = t / ult.coilAt
				from, to, fov = me + Vector3.new(-6.4 + 0.8 * a, 0.7, -5.4 + 0.4 * a), me + Vector3.new(0, 0.7, -1.4), 52 - 5 * a
			elseif t < passes[1].hit - HALF then
				from, to, fov = me + Vector3.new(1.9, low + 2.3 - lift, -6.6), me + Vector3.new(0, 0, 0), 52
			elseif t < ult.toucheAt - 0.04 then
				-- Kamera hampir diam supaya kecepatan tebasannya terasa.
				local a = (t - passes[1].hit) / (ult.toucheAt - passes[1].hit)
				local angle = math.rad(-62 - 22 * a)
				from, to, fov = Vector3.new(math.sin(angle) * (16 - 2.5 * a), 3.4, math.cos(angle) * (16 - 2.5 * a)), Vector3.new(0, 1, 0), 56
			elseif t < ult.impactTime then
				-- Profil samping: ujung bilah menyentuh dada.
				local a = (t - ult.toucheAt) / (ult.impactTime - ult.toucheAt)
				from, to, fov = Vector3.new(-11 + 0.8 * a, 0.5, 3.6), Vector3.new(0, 0.3, 3.6), 50 - 3 * a
			elseif t < ult.impactTime + 0.62 then
				from, to, fov = Vector3.new(-17, 1, 5), Vector3.new(0, 4.4, 2.4), 70
			else
				local a = math.clamp((t - ult.impactTime - 0.62) / (ult.length - ult.impactTime - 0.62), 0, 1)
				from, to, fov = me + Vector3.new(-3 + 0.6 * a, 0.7, -5.2 + 0.4 * a), me + Vector3.new(0, 0.8, 0), 54 - 5 * a
			end
			return CFrame.lookAt(home * from, home * to), fov
		end,
	}
end

return FlashScene
