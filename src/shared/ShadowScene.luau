--!strict
-- Finisher Double Dagger: belati dilempar ke langit dan ditangkap, penyerang menerjang dari jauh,
-- rentetan sabetan goresan kuas, satu garis pemutus, lalu belati diputar sambil membelakangi musuh.

local Debris = game:GetService("Debris")

local CameraFX = require(script.Parent.CameraFX)
local Config = require(script.Parent.SwordConfig)
local Strokes = require(script.Parent.Strokes)
local SwordFX = require(script.Parent.SwordFX)

local ShadowScene = {}

local SKY = 70 -- tinggi adegan belati di langit
local FAR = 34
local RADIUS = 7.5
local CHEST = Vector3.new(0, 0.6, 0)

type Hero = { set: (CFrame) -> (), show: (boolean) -> (), destroy: () -> (), part: BasePart }

-- Belati kanan milik pemeran: bisa disembunyikan, dan salinannya terbang bebas.
local function heroOf(tool: Instance?): (Hero?, BasePart?, (boolean) -> ())
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	if not tool or not handle then
		return nil, nil, function() end
	end
	local held: { BasePart } = {}
	local copies: { { part: BasePart, offset: CFrame } } = {}
	for _, weld in tool:GetDescendants() do
		if weld:IsA("WeldConstraint") and weld.Part0 == handle and weld.Part1 then
			local part = weld.Part1
			table.insert(held, part)
			local copy = part:Clone()
			copy:ClearAllChildren()
			copy.Anchored = true
			copy.Transparency = 1
			copy.Parent = workspace
			table.insert(copies, { part = copy, offset = handle.CFrame:ToObjectSpace(part.CFrame) })
		end
	end
	if #copies == 0 then
		return nil, handle, function() end
	end
	return {
		part = copies[1].part,
		set = function(cframe: CFrame)
			for _, copy in copies do
				copy.part.CFrame = cframe * copy.offset
			end
		end,
		show = function(visible: boolean)
			for _, copy in copies do
				copy.part.Transparency = if visible then 0 else 1
			end
		end,
		destroy = function()
			for _, copy in copies do
				copy.part:Destroy()
			end
		end,
	}, handle, function(visible: boolean)
		for _, part in held do
			part.Transparency = if visible then 0 else 1
		end
	end
end

local function dust(position: Vector3, count: number, size: number)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = workspace.Terrain
	local puff = Instance.new("ParticleEmitter")
	puff.Enabled = false
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Color3.fromRGB(150, 170, 214), Color3.fromRGB(70, 92, 160))
	puff.Size = NumberSequence.new(size * 0.4, size * 1.7)
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	puff.Lifetime = NumberRange.new(0.6, 1.3)
	puff.Speed = NumberRange.new(6, 18)
	puff.SpreadAngle = Vector2.new(85, 180)
	puff.Rotation = NumberRange.new(0, 360)
	puff.Drag = 3
	puff.Parent = anchor
	puff:Emit(count)
	Debris:AddItem(anchor, 1.5)
end

function ShadowScene.direct(ctx: any): any
	local at, ult, root, poses = ctx.at, ctx.ult, ctx.root, ctx.poses
	local home, stage = ctx.frame, ctx.stage
	local lift = home:ToObjectSpace(ctx.base).Y
	local low = home:ToObjectSpace(ctx.ground).Y
	local start = ult.startDistance
	local chest = home * CHEST
	local hero, handle, hold = heroOf(ctx.character:FindFirstChild("Double Dagger"))
	local grip = if stage then handle and ctx.character:FindFirstChild("RightGrip", true) :: Weld? else nil
	local gripRest = grip and grip.C0

	local function shake(amount: number)
		if ctx.involved then
			CameraFX.shake(amount)
		end
	end
	local function trails(enabled: boolean)
		local tool = ctx.character:FindFirstChild("Double Dagger")
		for _, d in if tool then tool:GetDescendants() else {} do
			if d:IsA("Trail") then
				d.Enabled = enabled
			end
		end
	end
	local function wipe(cut: number)
		if stage then
			at(cut - Strokes.WIPE / 2, function()
				Strokes.wipe()
				SwordFX.play("ShadowDash", root)
			end)
		end
	end

	-- 1. Belati dilempar ke langit.
	at(0.05, function()
		ctx.targetPoses:Play(ult.waryClip)
	end)
	at(ult.tossAt, function()
		hold(false)
		if hero then
			hero.show(true)
		end
		SwordFX.play("DaggerSpin", root)
	end)
	wipe(ult.skyAt)
	at(ult.skyAt + 0.1, function()
		SwordFX.play("DaggerSpin", hero and hero.part)
	end)
	at(ult.skyAt + 0.75, function()
		SwordFX.play("ShadowReveal", hero and hero.part)
	end)

	-- 2. Ditangkap.
	at(ult.catchAt, function()
		hold(true)
		if hero then
			hero.show(false)
		end
		poses:Play(ult.catchClip)
		SwordFX.play("DaggerParry", root)
		if handle then
			local spot = handle.Position
			SwordFX.burst(spot, Strokes.WHITE, 26, 24, 0.22)
			for i, tilt in { 0.5, -0.8, 1.7 } do
				Strokes.draw({ kind = "Ring", at = CFrame.new(spot) * CFrame.Angles(tilt, i, 0), scale = 0.4 + i * 0.16, life = 0.55, color = Strokes.WHITE, sweep = 120 })
			end
			Strokes.draw({ kind = "Star", at = CFrame.new(spot) * CFrame.Angles(0, 0.3, 0), scale = 0.4, life = 0.25, color = Strokes.BLUES[3], core = Strokes.WHITE })
		end
		shake(0.35)
	end)

	-- 3. Jauh di seberang: debu, lalu menerjang.
	wipe(ult.farAt)
	at(ult.farAt, function()
		poses:Play(ult.waitClip)
		if stage then
			dust((home * CFrame.new(0, low + 0.6, FAR)).Position, 26, 6)
		end
	end)
	at(ult.rushAt, function()
		poses:Play(ult.shadowClips[1])
		trails(true)
		SwordFX.play("HammerLaunch", root)
		dust(root.Position + Vector3.new(0, low, 0), 16, 4)
		for i = -1, 1, 2 do
			Strokes.draw({
				kind = "LineA", at = home * CFrame.new(i * 2.6, 0.3, 15) * CFrame.Angles(0, math.pi / 2, 0), scale = 2.6, width = 0.4,
				life = 0.45, color = Strokes.BLUES[2], core = Strokes.WHITE,
			})
		end
	end)
	wipe(ult.hits[1] - 0.02)

	-- 4. Rentetan sabetan. Selama itu penyerang tinggal bayangan yang melintas.
	local shade: Highlight? = nil
	at(ult.hits[1], function()
		if stage then
			shade = Instance.new("Highlight");
			(shade :: any).FillColor = Strokes.INK;
			(shade :: any).FillTransparency = 0.08;
			(shade :: any).OutlineColor = Strokes.BLUES[3];
			(shade :: any).DepthMode = Enum.HighlightDepthMode.Occluded;
			(shade :: any).Parent = ctx.character
		end
	end)
	local first, last = ult.hits[1], ult.hits[#ult.hits]
	for i, hit in ult.hits do
		at(hit, function()
			poses:Play(ult.shadowClips[i % 2 + 1])
			Strokes.flurry(chest, if i == #ult.hits then 1.5 else 0.85 + 0.03 * i)
			SwordFX.hit(ctx.target, chest, false, ctx.theme)
			SwordFX.play(if i % 2 == 0 then "DaggerSlash1" else "DaggerSlash2", ctx.body)
			ctx.targetPoses:Play(Config.Flinch)
			shake(0.3)
		end)
	end
	local random = Random.new(7)
	for t = first, last, 0.055 do
		at(t, function()
			local out = random:NextUnitVector() * Vector3.new(1, 0.45, 1) * random:NextNumber(3, 9)
			Strokes.draw({
				kind = if random:NextNumber() < 0.5 then "LineA" else "ArcA", at = CFrame.new(chest + out) * CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0),
				scale = random:NextNumber(0.2, 0.55), life = 0.4, color = Strokes.BLUES[random:NextInteger(1, 4)], core = Strokes.WHITE, sweep = 80,
			})
		end)
	end

	-- 5. Hening, lalu satu garis pemutus.
	at(ult.stillAt, function()
		if shade then
			shade:Destroy()
		end
		trails(false)
		poses:Play(ult.finalClip)
		ctx.targetPoses:Play(ult.chillClip)
		SwordFX.play("ShadowHum", ctx.body)
	end)
	at(ult.impactTime - 0.1, function()
		trails(true)
		SwordFX.play("DaggerSwing1", root)
	end)
	at(ult.impactTime, function()
		local across = CFrame.new(chest) * home.Rotation * CFrame.Angles(0, math.pi / 2, 0)
		for _, tilt in { 0.5, -0.5 } do
			Strokes.draw({ kind = "LineB", at = across * CFrame.Angles(0, 0, tilt), scale = 3.2, width = 0.9, life = 0.9, color = Strokes.BLUES[1], core = Strokes.WHITE, linger = 0.35 })
		end
		Strokes.draw({ kind = "Star", at = across, scale = 2.2, life = 0.4, color = Strokes.BLUES[2], core = Strokes.WHITE })
		Strokes.draw({ kind = "ArcB", at = CFrame.new(chest) * CFrame.Angles(math.pi / 2, 0, 0), scale = 1.9, life = 0.7, color = Strokes.BLUES[3], core = Strokes.WHITE, sweep = 140 })
		SwordFX.play("DaggerStab", ctx.body)
		if stage then
			stage.impactFrame(0.09)
		end
		if ctx.victim.Health > 0 or stage then
			ctx.targetPoses:Play(Config.FlinchHeavy)
		end
	end)
	for i = 1, 4 do
		at(ult.impactTime + 0.08 + i * 0.06, function()
			Strokes.flurry(chest, 1.1 + i * 0.12)
		end)
	end

	-- 6. Dari belakang: belati diputar, lalu disandang.
	wipe(ult.backAt)
	at(ult.backAt, function()
		trails(false)
		poses:Play(ult.endClip)
		if stage then
			stage.victim.show(1)
		end
	end)
	at(ult.backAt + 0.35, function()
		SwordFX.play("DaggerSpin", root)
	end)
	at(ult.backAt + 1.05, function()
		SwordFX.play("DaggerEquip", root)
		if handle then
			Strokes.draw({ kind = "Ring", at = CFrame.new(handle.Position), scale = 0.28, life = 0.4, color = Strokes.WHITE, sweep = 90 })
		end
	end)
	wipe(ult.length)

	-- Titik-titik bintang segi lima: tiap sabetan melintas dekat korban ke sisi seberang.
	local function around(i: number): Vector3
		local angle = math.rad(144 * i)
		return Vector3.new(math.sin(angle) * RADIUS, if i % 2 == 0 then 1.2 else -0.1, math.cos(angle) * RADIUS)
	end
	local finish = Vector3.new(0, 0, ult.endDistance)
	return {
		attacker = function(t: number): CFrame
			if t < ult.farAt then
				return CFrame.new(0, 0, start)
			elseif t < first then
				local far = if stage then FAR else start
				local a = math.clamp((t - ult.rushAt) / (first - ult.rushAt), 0, 1)
				return CFrame.new(0, 0, far + (3 - far) * a * a)
			elseif t < ult.stillAt then
				local i = #ult.hits
				for n, hit in ult.hits do
					if t < hit then
						i = n - 1
						break
					end
				end
				local from, to = around(i - 1), around(i)
				local a = math.clamp((t - ult.hits[i]) / 0.13, 0, 1)
				local place = from:Lerp(to, a)
				return CFrame.lookAt(place, place + (to - from) * Vector3.new(1, 0, 1))
			end
			local a = math.clamp((t - ult.impactTime + 0.07) / 0.1, 0, 1)
			return CFrame.new(Vector3.new(0, 0, start):Lerp(finish, a))
		end,
		update = function(t: number)
			if hero and t >= ult.tossAt and t < ult.catchAt then
				if t < ult.skyAt or not stage then
					local a = t - ult.tossAt
					hero.set(home * CFrame.new(1, lift + 2.4 + a * 26, start - 1) * CFrame.Angles(a * 22, 0, 0))
				elseif t < ult.handAt then
					-- Berputar cepat, melambat di puncak, lalu berbalik jatuh.
					local a = (t - ult.skyAt) / (ult.handAt - ult.skyAt)
					local turn = 7 * (1 - (1 - a) ^ 2)
					hero.set(home * CFrame.new(-1.6 * (1 - a) ^ 2, SKY + 3 * math.sin(a * 2.4) - 2, start) * CFrame.Angles(0.25, 0.5 + a * 0.9, turn) * CFrame.new(0, -1.3, 0))
				elseif handle then
					local a = (t - ult.handAt) / (ult.catchAt - ult.handAt)
					hero.set((handle.CFrame + Vector3.new(0, 13 * (1 - a) ^ 1.2, 0)) * CFrame.Angles((1 - a) * -11, 0, 0))
				end
			end
			if grip and gripRest then
				local a = math.clamp((t - ult.backAt - 0.3) / 0.75, 0, 1)
				grip.C0 = gripRest * CFrame.Angles(-math.pi * 6 * (1 - (1 - a) ^ 2), 0, 0)
			end
		end,
		camera = function(t: number): (CFrame?, number?)
			local from, to, fov, roll = Vector3.zero, Vector3.zero, 60, 0
			if not stage then
				local angle = math.rad(40 + 30 * t)
				from, to, fov = Vector3.new(math.sin(angle) * 14, 5, math.cos(angle) * 14), Vector3.zero, 60
			elseif t < ult.skyAt then
				local a = t / ult.skyAt
				from, to, fov = Vector3.new(-2.6, low + 1.1, start - 5.4), Vector3.new(0.3, lift + 0.4 + 5 * a ^ 3, start), 62
			elseif t < ult.handAt then
				local a = (t - ult.skyAt) / (ult.handAt - ult.skyAt)
				from, to, fov, roll = Vector3.new(3.4 - 1.4 * a, SKY - 2.6, start + 8.6 - 3.4 * a), Vector3.new(0, SKY - 0.6, start), 52, 10 - 22 * a
			elseif t < ult.farAt then
				local a = (t - ult.handAt) / (ult.farAt - ult.handAt)
				from, to, fov, roll = Vector3.new(2.7 - 0.4 * a, lift + 3.1, start + 3), Vector3.new(0.5, lift + 2.6 - 1.4 * a, start - 1.6), 58, -7
			elseif t < first - 0.02 then
				local a = (t - ult.farAt) / (first - ult.farAt)
				from, to, fov = Vector3.new(1.6, low + 1.5, 5.5 - 2 * a), Vector3.new(0, lift + 1.4, FAR), 50 + 14 * a ^ 3
			elseif t < ult.stillAt then
				-- Pindah sudut tiap beberapa sabetan sambil terus berputar.
				local beat = math.floor((t - first) / 0.5)
				local angle = math.rad(({ 28, 150, -70, 210 })[beat % 4 + 1] + 34 * (t - first))
				local far = 10.5 - 1.2 * ((t - first) % 0.5)
				from, to, fov, roll = Vector3.new(math.sin(angle) * far, if beat % 2 == 0 then low + 1.6 else 4.4, math.cos(angle) * far), Vector3.new(0, 0.4, 0), 70, if beat % 2 == 0 then 9 else -11
			elseif t < ult.backAt then
				local a = (t - ult.stillAt) / (ult.backAt - ult.stillAt)
				from, to, fov, roll = Vector3.new(15.5 - 1.5 * a, low + 1.6, 1.5), Vector3.new(0, 1.2, 0), 60, -4
			else
				local a = (t - ult.backAt) / (ult.length - ult.backAt)
				from, to, fov = Vector3.new(1.2, lift - 0.5, ult.endDistance + 5 + 1.1 * a), Vector3.new(0.9, lift + 0.9, ult.endDistance), 58
			end
			return CFrame.lookAt(home * from, home * to) * CFrame.Angles(0, 0, math.rad(roll)), fov
		end,
		stop = function()
			trails(false)
			hold(true)
			if hero then
				hero.destroy()
			end
		end,
	}
end

return ShadowScene
