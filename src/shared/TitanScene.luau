--!strict
-- Finisher Tameng Besar: musuh dikurung perisai cahaya yang menghimpit, lalu titan penjaga bangkit
-- di belakang penyerang, meniru gerakannya, dan menancapkan perisai raksasa.

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local CameraFX = require(script.Parent.CameraFX)
local Config = require(script.Parent.SwordConfig)
local Ghost = require(script.Parent.Ghost)
local SwordFX = require(script.Parent.SwordFX)

local TitanScene = {}

local SCALE = 5
local WALL_SCALE = 1.5
local SIDES = { 90, 210, 330 } -- arah tiap dinding dari korban; sisi penyerang dibiarkan terbuka
local TURN = CFrame.Angles(0, math.pi, 0)

-- Geseran sendi dalam studs ikut dikalikan supaya kaki titan tetap menapak.
local function enlarge(clip: any): any
	local result = table.clone(clip)
	result.keys = {}
	for _, key in clip.keys do
		local pose = {}
		for name, value in key.pose do
			local v = table.clone(value)
			for i = 5, 7 do
				if v[i] then
					v[i] *= SCALE
				end
			end
			pose[name] = v
		end
		table.insert(result.keys, { t = key.t, ease = key.ease, pose = pose })
	end
	return result
end

function TitanScene.direct(ctx: any): any
	local at, ult, root, poses = ctx.at, ctx.ult, ctx.root, ctx.poses
	local home, theme, body = ctx.frame, ctx.theme, ctx.body
	local start = ult.startDistance
	local lift = home:ToObjectSpace(ctx.base).Y
	local low = home:ToObjectSpace(ctx.ground).Y
	local tool = ctx.character:FindFirstChild("Tameng Besar")

	local function shake(amount: number)
		if ctx.involved then
			CameraFX.shake(amount)
		end
	end
	local grade: ColorCorrectionEffect? = nil
	local function tint(seconds: number, goal: { [string]: any })
		if grade then
			TweenService:Create(grade, TweenInfo.new(seconds), goal):Play()
		end
	end
	if ctx.involved then
		grade = Instance.new("ColorCorrectionEffect");
		(grade :: any).Parent = Lighting
	end

	-- Titan: tiruan penyerang dari cahaya emas.
	local titan = Ghost.create(ctx.character, "TitanPenjaga", function(part)
		local shield = tool ~= nil and part:FindFirstAncestorOfClass("Tool") ~= nil
		part.Color = if shield and part.Name ~= "ShieldPlate" then theme.hot else theme.main:Lerp(Color3.fromRGB(200, 84, 0), 0.6)
		part.Material = Enum.Material.Neon
	end)
	local titanEyes: { BasePart } = {}
	if titan then
		titan.model:ScaleTo(SCALE)
		titan.root.CFrame = home * CFrame.new(0, -400, 0)
		for _ = 1, 2 do
			local eye = SwordFX.neon(Vector3.new(0.3, 0.14, 0.1) * SCALE, home * CFrame.new(0, -400, 0), Color3.new(1, 1, 1))
			table.insert(titanEyes, eye)
		end
	end
	local ghostly = 1 -- transparansi titan saat ini

	-- Dinding perisai cahaya.
	local walls: { { model: Model, parts: { BasePart }, angle: number } } = {}
	if tool then
		for _, angle in SIDES do
			local model = Instance.new("Model")
			model.Name = "DindingPerisai"
			local parts = {}
			local handle = tool:FindFirstChild("Handle") :: BasePart
			for _, part in tool:GetChildren() do
				if part:IsA("BasePart") and (part.Transparency < 1 or part == handle) and part.Name ~= "ShieldGrip" then
					local copy = part:Clone()
					copy:ClearAllChildren()
					copy.Anchored = true
					copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = false, false, false, false
					copy.Material = Enum.Material.Neon
					copy.Color = if part.Name == "ShieldPlate" then theme.main else theme.hot
					copy.Parent = model
					if part == handle then
						model.PrimaryPart = copy
					else
						copy.Transparency = if part.Name == "ShieldPlate" then 0.8 else 0.3
						table.insert(parts, copy)
					end
				end
			end
			model:ScaleTo(WALL_SCALE)
			model.Parent = workspace
			table.insert(walls, { model = model, parts = parts, angle = math.rad(angle) })
		end
	end

	-- 1. Perisai ditancapkan; tanah menjawab.
	at(0.05, function()
		tint(0.6, { TintColor = Color3.fromRGB(255, 226, 178), Brightness = -0.05, Contrast = 0.12 })
	end)
	at(ult.plantAt, function()
		SwordFX.shockwave(ctx.ground * CFrame.new(0, 0, start - 2), 0.5, theme)
		SwordFX.play("ShieldSlam", root)
		shake(0.6)
	end)
	for i = 1, #walls do
		at(ult.wallsAt + (i - 1) * 0.12, function()
			local angle = walls[i].angle
			SwordFX.play("ShieldRise", body)
			SwordFX.burst((home * CFrame.new(math.sin(angle) * 5, low + 0.4, math.cos(angle) * 5)).Position, theme.main, 22, 24, 0.3)
			shake(0.3)
		end)
	end
	at(ult.wallsAt + 0.05, function()
		ctx.targetPoses:Play(ult.trappedClip)
	end)

	-- 2. Dinding menghimpit.
	local squeezes = ult.hits
	for _, hit in squeezes do
		at(hit, function()
			SwordFX.hit(ctx.target, body.Position + Vector3.new(0, 0.5, 0), false, theme)
			SwordFX.play("GuardBlock", body)
			ctx.targetPoses:Play(ult.squeezedClip)
			shake(0.45)
		end)
	end

	-- 3. Titan bangkit.
	at(ult.titanAt, function()
		SwordFX.play("TitanRise", root)
		SwordFX.shockwave(ctx.ground * CFrame.new(0, 0, start), 0.8, theme)
		if titan then
			titan.poses:Play(enlarge(ult.titanIdleClip))
		end
		ctx.targetPoses:Play(ult.aweClip)
		shake(0.7)
	end)
	at(ult.raiseAt, function()
		poses:Play(ult.judgeClip)
		if titan then
			titan.poses:Play(enlarge(ult.judgeClip))
		end
		SwordFX.play("TitanCall", root)
	end)
	at(ult.impactTime - 0.2, function()
		SwordFX.play("TitanSwing", root)
	end)

	-- 4. Perisai titan jatuh.
	at(ult.impactTime, function()
		SwordFX.play("ShieldSlam", body)
		SwordFX.play("TitanGong", body)
		SwordFX.play("HammerQuake", body)
		SwordFX.burst(home.Position, theme.main, 90, 60, 0.6)
		for _, wall in walls do
			for _, part in wall.parts do
				-- Dinding pecah terlempar keluar.
				local out = (part.Position - home.Position) * Vector3.new(1, 0, 1)
				local goal = part.CFrame + (if out.Magnitude > 0.1 then out.Unit * 12 else Vector3.zero) + Vector3.new(0, 5, 0)
				TweenService:Create(part, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = goal * CFrame.Angles(math.random() * 3, math.random() * 3, 0), Transparency = 1,
				}):Play()
			end
		end
		if ctx.victim.Health > 0 then
			ctx.targetPoses:Play(Config.FlinchHeavy)
		end
		tint(0.9, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Contrast = 0 })
	end)
	at(ult.fadeAt, function()
		if titan then
			SwordFX.play("LightFade", root)
			for i = 0, 4 do
				SwordFX.burst(titan.root.Position + Vector3.new(0, (i - 2) * 5, 0), theme.main, 26, 20, 0.7)
			end
		end
	end)
	at(ult.standAt, function()
		poses:Play(ult.endClip)
		SwordFX.play("ShieldEquip", root)
	end)

	local tall = lift - low -- tinggi pinggul penyerang dari tanah
	return {
		attacker = function(): CFrame
			return CFrame.new(0, 0, start)
		end,
		update = function(t: number)
			if t < ult.impactTime then
				for i, wall in walls do
					local rise = math.clamp((t - ult.wallsAt - (i - 1) * 0.12) / 0.2, 0, 1)
					rise = 1 - (1 - rise) ^ 3
					local radius = 5
					for _, hit in squeezes do
						-- Tiap himpitan mendekat cepat lalu mundur sedikit.
						local a = math.clamp((t - hit + 0.12) / 0.12, 0, 1)
						local back = math.clamp((t - hit) / 0.15, 0, 1)
						radius -= (a ^ 2) * 1.5 - back * 0.75
					end
					local place = Vector3.new(math.sin(wall.angle) * radius, low + 3.7 - (1 - rise) * 9, math.cos(wall.angle) * radius)
					wall.model:PivotTo(home * CFrame.lookAt(place, Vector3.new(0, place.Y, 0)))
				end
			end
			if titan then
				if t >= ult.titanAt and t < ult.fadeAt + 0.6 then
					local a = math.clamp((t - ult.titanAt) / (ult.raiseAt - ult.titanAt - 0.1), 0, 1)
					a = 1 - (1 - a) ^ 2.4
					ghostly = 1 - 0.42 * a
					if t > ult.fadeAt then
						ghostly = 0.58 + 0.42 * (t - ult.fadeAt) / 0.6
					end
					titan.show(ghostly)
					titan.root.CFrame = home * CFrame.new(0, low + tall * SCALE - (1 - a) * 16, start + ult.titanBehind)
				else
					titan.show(1)
				end
				for i, eye in titanEyes do
					eye.Transparency = if ghostly < 0.8 and t < ult.fadeAt + 0.3 then 0 else 1
					eye.CFrame = titan.head.CFrame * CFrame.new((if i == 1 then -0.24 else 0.24) * SCALE, 0.1 * SCALE, -titan.head.Size.Z / 2)
				end
			end
		end,
		camera = function(t: number): (CFrame?, number?)
			local from, to, fov
			if t < ult.wallsAt - 0.04 then
				local a = t / ult.wallsAt
				from, to, fov = Vector3.new(-3.6 + 0.5 * a, lift + 0.6, start - 5.6), Vector3.new(0, lift + 0.4, start - 0.5), 60 - 5 * a
			elseif t < ult.titanAt - 0.05 then
				local a = (t - ult.wallsAt) / (ult.titanAt - ult.wallsAt)
				local angle = math.rad(-34 + 22 * a)
				from, to, fov = Vector3.new(math.sin(angle) * 13, 6.5 - 1.5 * a, math.cos(angle) * 13), Vector3.new(0, 0.4, 0), 56
			elseif t < ult.raiseAt then
				-- Dari sisi kiri titan, supaya perisainya tidak menutupi badan dan wajah.
				local a = (t - ult.titanAt) / (ult.raiseAt - ult.titanAt)
				from, to, fov = Vector3.new(-25 + 2 * a, low + 1.4, -3), Vector3.new(0, 4 + 5 * a, start), 72
			elseif t < ult.impactTime - 0.12 then
				local a = (t - ult.raiseAt) / (ult.impactTime - ult.raiseAt)
				from, to, fov = Vector3.new(36 - 4 * a, 11, -6), Vector3.new(0, 11, start - 2), 72
			elseif t < ult.standAt - 0.05 then
				from, to, fov = Vector3.new(-31, 7, -5), Vector3.new(0, 8, 3), 72
			else
				local a = math.clamp((t - ult.standAt) / (ult.length - ult.standAt), 0, 1)
				from, to, fov = Vector3.new(-3.6 + a, lift + 0.2, start - 6.4 + 0.4 * a), Vector3.new(0, lift + 0.4, start), 56 - 4 * a
			end
			return CFrame.lookAt(home * from, home * to), fov
		end,
		stop = function()
			if titan then
				titan.destroy()
			end
			for _, eye in titanEyes do
				eye:Destroy()
			end
			for _, wall in walls do
				wall.model:Destroy()
			end
			if grade then
				grade:Destroy()
			end
			if body.Parent and body.Anchored and ctx.victim.Health > 0 then
				body.CFrame = home * TURN
			end
		end,
	}
end

return TitanScene
