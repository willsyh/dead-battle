--!strict
-- Aturan pertarungan bersama untuk pemain dan zombie: kena, parry, goyah, dan damage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Config = require(folder:WaitForChild("SwordConfig"))
local remote = folder:WaitForChild("SwordRemote") :: RemoteEvent

local Combat = {}
Combat.parried = Instance.new("BindableEvent") -- (defender: Model)
Combat.guardOver = Instance.new("BindableEvent") -- (defender: Model): waktu bertahan habis

local parryStarted: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local stealthToken: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local guardToken: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local guardStored: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local staggerToken: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

function Combat.canAct(model: Model): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil
		and humanoid.Health > 0
		and not model:GetAttribute("InFinisher")
		and not model:GetAttribute("Staggered")
end

-- Pemain hanya bisa saling melukai saat keduanya berada di ronde yang sama; lobby aman.
function Combat.canDuel(a: Model, b: Model): boolean
	local match = a:GetAttribute("InMatch")
	return Config.DAMAGE_PLAYERS and match ~= nil and match == b:GetAttribute("InMatch")
end

function Combat.addCharge(player: Player, amount: number)
	player:SetAttribute("UltCharge", math.min(100, (player:GetAttribute("UltCharge") or 0) + amount))
end

function Combat.startParry(model: Model)
	parryStarted[model] = os.clock()
end

function Combat.stagger(model: Model, seconds: number)
	local token = (staggerToken[model] or 0) + 1
	staggerToken[model] = token
	model:SetAttribute("Guard", nil)
	model:SetAttribute("Staggered", true)
	task.delay(seconds, function()
		if staggerToken[model] == token then
			model:SetAttribute("Staggered", nil)
		end
	end)
end

-- Menyelinap: zombie mengabaikan model ini sampai atributnya hilang.
function Combat.startStealth(model: Model, seconds: number)
	local token = (stealthToken[model] or 0) + 1
	stealthToken[model] = token
	model:SetAttribute("Stealth", true)
	task.delay(seconds, function()
		if stealthToken[model] == token then
			model:SetAttribute("Stealth", nil)
		end
	end)
end

-- Bertahan: serangan dari depan ditahan dan tenaganya disimpan.
function Combat.startGuard(model: Model, seconds: number)
	local token = (guardToken[model] or 0) + 1
	guardToken[model] = token
	guardStored[model] = 0
	model:SetAttribute("Guard", true)
	task.delay(seconds, function()
		if guardToken[model] == token and model:GetAttribute("Guard") then
			Combat.guardOver:Fire(model)
		end
	end)
end

-- Mengakhiri pertahanan dan mengembalikan damage yang tersimpan.
function Combat.endGuard(model: Model): number
	model:SetAttribute("Guard", nil)
	guardToken[model] = (guardToken[model] or 0) + 1
	return guardStored[model] or 0
end

local function faces(body: BasePart, from: Vector3): boolean
	local toward = (from - body.Position) * Vector3.new(1, 0, 1)
	return toward.Magnitude < 0.1 or toward.Unit:Dot(body.CFrame.LookVector) > 0.1
end

local function isParrying(target: Model, body: BasePart, from: Vector3, heavy: boolean): boolean
	local started = parryStarted[target]
	if not started or not Combat.canAct(target) then
		return false
	end
	local weapon = Config.held(target)
	if not weapon then
		return false
	end
	local window = if heavy then weapon.Parry.heavyWindow else weapon.Parry.window
	if os.clock() - started > window then
		return false
	end
	return faces(body, from)
end

-- bonus: pengali damage serangan dari kegelapan.
-- sweep: area dan daftar korban sendiri, untuk senjata yang sedang terbang.
function Combat.strike(attacker: Model, id: string, bonus: number?, sweep: { cframe: CFrame, size: Vector3, struck: { [Model]: boolean } }?)
	local info = Config.getAttack(id)
	local root = attacker:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not Combat.canAct(attacker) then
		return
	end
	local player = Players:GetPlayerFromCharacter(attacker)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { attacker }

	local struck = if sweep then sweep.struck else {}
	local area = if sweep then sweep.cframe else root.CFrame * info.hitbox.offset
	for _, part in workspace:GetPartBoundsInBox(area, if sweep then sweep.size else info.hitbox.size, params) do
		local target = part:FindFirstAncestorOfClass("Model")
		local victim = target and target:FindFirstChildOfClass("Humanoid")
		local body = target and target:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not target or not victim or not body or struck[target] or victim.Health <= 0 then
			continue
		end
		struck[target] = true
		local targetPlayer = Players:GetPlayerFromCharacter(target)
		if target:GetAttribute("InFinisher") or target:FindFirstChildOfClass("ForceField") then
			continue
		end
		-- Ayunan zombie yang telanjur dimulai meleset dari pemain yang sudah menghilang.
		if info.npc and target:GetAttribute("Stealth") then
			continue
		end
		if (info.npc and not targetPlayer) or (player and targetPlayer and not Combat.canDuel(attacker, target)) then
			continue
		end

		local away = (body.Position - root.Position) * Vector3.new(1, 0, 1)
		local direction = if away.Magnitude > 0.1 then away.Unit else root.CFrame.LookVector
		local contact = body.Position - direction + Vector3.new(0, 0.6, 0)

		if isParrying(target, body, root.Position, info.heavy == true) then
			parryStarted[target] = nil
			Combat.stagger(attacker, Config.Parry.stagger)
			if targetPlayer then
				Combat.addCharge(targetPlayer, Config.Parry.charge)
			end
			Combat.parried:Fire(target)
			remote:FireAllClients("Parried", target, attacker, body.Position - direction * 1.8 + Vector3.new(0, 0.8, 0))
			return
		end

		if target:GetAttribute("Guard") and Combat.canAct(target) and faces(body, root.Position) then
			guardStored[target] = (guardStored[target] or 0) + info.damage
			if targetPlayer then
				Combat.addCharge(targetPlayer, 8)
			end
			remote:FireAllClients("Blocked", target, attacker, body.Position - direction * 2.9 + Vector3.new(0, 0.8, 0))
			continue
		end

		local staggered = target:GetAttribute("Staggered") == true
		local weak = staggered or bonus ~= nil
		local damage = math.floor(info.damage * (if staggered then Config.Parry.staggerBonus else 1) * (bonus or 1) + 0.5)
		local interrupted = info.interrupt and target:GetAttribute("Attacking") == true
		local killed = victim.Health <= damage
		remote:FireAllClients("Hit", attacker, id, target, contact, damage, weak, killed)
		if interrupted then
			Combat.stagger(target, 0.8)
		end
		victim:TakeDamage(damage)
		target:SetAttribute("Stealth", nil)
		if player then
			Combat.addCharge(player, info.charge)
		end
		if targetPlayer then
			-- Fisika karakter pemain dipegang client-nya, jadi dorongan diterapkan di sana.
			remote:FireClient(targetPlayer, "Push", target, direction * info.knockback)
		elseif not body.Anchored then
			body:ApplyImpulse(direction * info.knockback * body.AssemblyMass)
		end
	end
end

return Combat
