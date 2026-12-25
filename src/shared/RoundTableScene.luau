--!strict
-- Finisher Pedang Ksatria: hormat, delapan pedang cahaya mengepung dan menusuk bergantian,
-- lalu satu pedang cahaya raksasa jatuh dari langit. Ksatria tetap berdiri di tempatnya.

local CameraFX = require(script.Parent.CameraFX)
local Config = require(script.Parent.SwordConfig)
local SwordFX = require(script.Parent.SwordFX)

local RoundTableScene = {}

local COUNT = 8
local GIANT = 4.2
local TIP = 5.75 -- jarak genggaman ke ujung bilah
local BLADE_DOWN = CFrame.Angles(math.pi, 0, 0)

-- Kerangka dengan bilah (+Y) menunjuk dari `from` ke `to`.
local function aim(from: Vector3, to: Vector3): CFrame
	return CFrame.lookAt(from, to) * CFrame.Angles(-math.pi / 2, 0, 0)
end

type Ghost = { parts: { { part: BasePart, offset: CFrame } }, place: (CFrame) -> (), glow: (number) -> (), destroy: () -> () }

-- Salinan pedang yang terbuat dari cahaya.
local function ghostSword(tool: Instance, scale: number, theme: any): Ghost
	local handle = tool:FindFirstChild("Handle") :: BasePart
	local parts = {}
	for _, name in { "KnightBlade", "KnightGuard", "KnightGrip" } do
		local source = tool:FindFirstChild(name) :: BasePart?
		if source then
			local offset = handle.CFrame:ToObjectSpace(source.CFrame)
			local part = source:Clone()
			part:ClearAllChildren()
			part.Anchored = true
			part.CastShadow = false
			part.Material = Enum.Material.Neon
			part.Color = if name == "KnightBlade" then theme.hot else theme.main
			part.Size *= scale
			part.Transparency = 1
			part.Parent = workspace
			table.insert(parts, { part = part, offset = offset - offset.Position + offset.Position * scale })
		end
	end
	return {
		parts = parts,
		place = function(cframe: CFrame)
			for _, entry in parts do
				entry.part.CFrame = cframe * entry.offset
			end
		end,
		glow = function(transparency: number)
			for _, entry in parts do
				entry.part.Transparency = transparency
			end
		end,
		destroy = function()
			for _, entry in parts do
				entry.part:Destroy()
			end
		end,
	}
end

function RoundTableScene.direct(ctx: any): any
	local at, ult, root, poses = ctx.at, ctx.ult, ctx.root, ctx.poses
	local home, theme = ctx.frame, ctx.theme
	local tool = ctx.character:FindFirstChild(Config.Weapons["Pedang Ksatria"].name)
	local low = home:ToObjectSpace(ctx.ground).Y
	local lift = home:ToObjectSpace(ctx.base).Y
	local start = ult.startDistance

	local function shake(amount: number)
		if ctx.involved then
			CameraFX.shake(amount)
		end
	end
	local function motes(position: Vector3, count: number, speed: number, size: number)
		SwordFX.burst(position, theme.main, count, speed, size)
	end

	local swords: { Ghost } = {}
	if tool then
		for _ = 1, COUNT do
			table.insert(swords, ghostSword(tool, 1, theme))
		end
	end
	local giant = tool and ghostSword(tool, GIANT, theme)

	-- Tahap 1: kipas di belakang ksatria.
	local function fanAt(i: number, t: number): CFrame
		local angle = math.rad(-78 + 156 * (i - 1) / (COUNT - 1))
		local bob = math.sin(t * 3 + i) * 0.12
		return CFrame.new(math.sin(angle) * 5, lift + 0.8 + math.cos(angle) * 3.4 + bob, start + 1.8) * CFrame.Angles(0, 0, -angle * 0.8)
	end
	-- Tahap 2: melingkari musuh, semua ujung mengarah ke dadanya.
	local CHEST = Vector3.new(0, 0.6, 0)
	local function ringFrom(i: number, t: number): Vector3
		local angle = (i - 0.5) / COUNT * math.pi * 2 + (t - ult.ringAt) * 0.5
		return Vector3.new(math.sin(angle) * 10.5, if i % 2 == 0 then 4.6 else 2.2, math.cos(angle) * 10.5)
	end
	-- Urutan tusukan melompat ke sisi seberang supaya tidak terlihat berputar satu arah.
	local order = { 1, 5, 3, 7, 2, 6, 4, 8 }
	local hitAt: { [number]: number } = {}
	for n, i in order do
		hitAt[i] = ult.hits[n]
	end
	local STAB = 0.09
	local function swordAt(i: number, t: number): CFrame
		local hit = hitAt[i]
		if t < ult.ringAt then
			return fanAt(i, t)
		end
		local from = ringFrom(i, math.min(t, hit - STAB))
		if t < ult.ringAt + 0.4 then
			local a = (t - ult.ringAt) / 0.4
			a = a * a * (3 - 2 * a)
			local fan = fanAt(i, ult.ringAt)
			local mixed = fan:Lerp(aim(from, CHEST), a)
			return mixed + Vector3.new(0, math.sin(a * math.pi) * 2.5, 0)
		end
		local a = math.clamp((t - hit + STAB) / STAB, 0, 1) ^ 2
		-- Sedikit mundur sebelum melesat; berhenti dengan ujung menembus badan.
		local pull = math.clamp((t - hit + STAB + 0.12) / 0.12, 0, 1) * 1.2
		local distance = (from - CHEST).Magnitude
		local direction = (CHEST - from).Unit
		local travel = -pull + (distance - TIP + 1.3 + pull) * a
		return aim(from + direction * travel, CHEST + direction * 20)
	end
	local GIANT_REST = low + TIP * GIANT - 3.2
	local FALL = 0.17
	local function giantAt(t: number): CFrame
		local a = math.clamp((t - ult.impactTime + FALL) / FALL, 0, 1) ^ 2
		local height = GIANT_REST + 17 * (1 - a)
		return CFrame.new(0, height, 0) * CFrame.Angles(0, math.rad(25), 0) * BLADE_DOWN
	end

	-- 1. Hormat.
	at(0, function()
		SwordFX.play("KnightEquip", root)
	end)
	at(0.2, function()
		SwordFX.play("LightHalo", root)
		local pillar = SwordFX.neon(Vector3.new(60, 1.4, 1.4), ctx.base * CFrame.new(0, 26, start) * CFrame.Angles(0, 0, math.pi / 2), theme.hot)
		pillar.Shape = Enum.PartType.Cylinder
		pillar.Transparency = 0.55
		SwordFX.fade(pillar, 0.9, { Size = Vector3.new(60, 0.05, 0.05), Color = theme.main, Transparency = 1 })
	end)

	-- 2. Pedang cahaya muncul satu per satu.
	for i = 1, COUNT do
		at(ult.summonAt + i * 0.07, function()
			if swords[i] then
				swords[i].glow(0.1)
			end
			motes((home * fanAt(i, ult.summonAt)).Position + Vector3.new(0, 2, 0), 8, 9, 0.22)
			if i % 2 == 1 then
				SwordFX.play("LightSummon", root)
			end
		end)
	end

	-- 3. Mengepung.
	at(ult.ringAt - 0.1, function()
		poses:Play(ult.pointClip)
		SwordFX.play("KnightDash", root)
	end)

	-- 4. Tusukan bergantian.
	for n, i in order do
		at(ult.hits[n] - STAB, function()
			SwordFX.play("LightLaunch", ctx.body)
		end)
		at(ult.hits[n], function()
			SwordFX.hit(ctx.target, (home * CHEST), false, theme)
			SwordFX.play("KnightPierce", ctx.body)
			if n == 1 then
				ctx.targetPoses:Play(ult.pinnedClip)
			end
			ctx.targetPoses:Freeze(0.04)
			shake(0.3)
		end)
	end

	-- 5. Pedang raksasa dari langit.
	at(ult.raiseAt, function()
		poses:Play(ult.raiseClip)
		SwordFX.play("LightHalo", root)
	end)
	at(ult.raiseAt + 0.12, function()
		if giant then
			giant.glow(0.12)
		end
		motes((home * CFrame.new(0, GIANT_REST + 8, 0)).Position, 40, 26, 0.6)
	end)
	at(ult.impactTime - FALL - 0.03, function()
		SwordFX.play("LightFall", ctx.body)
	end)
	at(ult.impactTime, function()
		for _, sword in swords do
			sword.destroy()
		end
		motes(home * CHEST, 90, 46, 0.5)
		SwordFX.play("LightBurst", ctx.body)
		local ring = SwordFX.neon(Vector3.new(0.2, 3, 3), ctx.ground * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2), theme.hot)
		ring.Shape = Enum.PartType.Cylinder
		ring.Transparency = 0.2
		SwordFX.fade(ring, 0.7, { Size = Vector3.new(0.05, 46, 46), Color = theme.main, Transparency = 1 })
		if ctx.victim.Health > 0 then
			ctx.targetPoses:Play(Config.FlinchHeavy)
		end
	end)

	-- 6. Pedang raksasa buyar menjadi butiran cahaya.
	at(ult.impactTime + 0.35, function()
		poses:Play(ult.restClip)
	end)
	for i = 0, 5 do
		at(ult.impactTime + 0.62 + i * 0.09, function()
			motes((home * CFrame.new(0, low + 2 + i * 3.6, 0)).Position, 18, 11, 0.4)
			if i == 0 then
				SwordFX.play("LightFade", ctx.body)
			end
		end)
	end

	return {
		attacker = function(): CFrame
			return CFrame.new(0, 0, start)
		end,
		update = function(t: number)
			if t < ult.impactTime then
				for i, sword in swords do
					sword.place(home * swordAt(i, t))
				end
			end
			if giant then
				giant.place(home * giantAt(t))
				if t > ult.impactTime + 0.6 then
					giant.glow(math.clamp(0.12 + (t - ult.impactTime - 0.6) / 0.55, 0, 1))
				end
			end
		end,
		camera = function(t: number): (CFrame?, number?)
			local me = Vector3.new(0, lift, start)
			local from, to, fov
			if t < ult.summonAt then
				-- Wajah ksatria di balik bilah tegak.
				local a = t / ult.summonAt
				from, to, fov = me + Vector3.new(1.7 - 0.5 * a, 1, -6.4 + 1.2 * a), me + Vector3.new(0, 1.5, 0), 50 - 6 * a
			elseif t < ult.ringAt + 0.12 then
				-- Kipas pedang, dilihat dari bahu musuh.
				local a = (t - ult.summonAt) / (ult.ringAt - ult.summonAt)
				from, to, fov = Vector3.new(-3.2 + 0.8 * a, low + 1.6, -1.6 + 0.6 * a), me + Vector3.new(0, 2.6, 0), 66
			elseif t < ult.raiseAt + 0.05 then
				-- Kepungan, dari atas sambil berputar.
				local angle = math.rad(-125 + 48 * (t - ult.ringAt))
				from, to, fov = Vector3.new(math.sin(angle) * 14, 7, math.cos(angle) * 14), Vector3.new(0, 0.4, 0), 62
			elseif t < ult.impactTime - 0.2 then
				-- Dari balik ksatria, menengadah ke pedang raksasa.
				local a = (t - ult.raiseAt) / 0.65
				from, to, fov = me + Vector3.new(3.4, low + 1 - lift, 6.4), Vector3.new(-0.5, 9 + 2 * a, 0), 84
			elseif t < ult.impactTime + 0.5 then
				from, to, fov = Vector3.new(-23, 3, 9), Vector3.new(0, 6, 2.5), 68
			else
				local a = math.clamp((t - ult.impactTime - 0.5) / (ult.length - ult.impactTime - 0.5), 0, 1)
				from, to, fov = me + Vector3.new(3.6 - 0.8 * a, 0.7, -5.6 + 0.6 * a), me + Vector3.new(0, 1.1, 0), 54 - 6 * a
			end
			return CFrame.lookAt(home * from, home * to), fov
		end,
		stop = function()
			for _, sword in swords do
				sword.destroy()
			end
			if giant then
				giant.destroy()
			end
		end,
	}
end

return RoundTableScene
