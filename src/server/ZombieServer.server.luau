--!strict
-- Zombie latihan: berdiri di tempat, menghadap pemain terdekat, lalu menyerang agar bisa di-parry.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Config = require(folder:WaitForChild("SwordConfig"))
local Combat = require(script.Parent:WaitForChild("Combat"))
local remote = folder:WaitForChild("SwordRemote") :: RemoteEvent

local RESPAWN = 3

local function nearestPlayer(body: BasePart): BasePart?
	local best: BasePart?, distance = nil, Config.Zombie.reach
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and humanoid and root and humanoid.Health > 0 and not character:GetAttribute("InFinisher") and not character:GetAttribute("Stealth") then
			local d = (root.Position - body.Position).Magnitude
			if d < distance then
				best, distance = root, d
			end
		end
	end
	return best
end

local function fight(zombie: Model, humanoid: Humanoid, body: BasePart)
	local count = 0
	local readyAt = os.clock() + 1
	while zombie:IsDescendantOf(workspace) and humanoid.Health > 0 do
		task.wait(0.1)
		local target = nearestPlayer(body)
		if not target or not Combat.canAct(zombie) then
			readyAt = math.max(readyAt, os.clock() + 0.5)
			continue
		end
		local flat = (target.Position - body.Position) * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.1 then
			body.CFrame = body.CFrame:Lerp(CFrame.lookAt(body.Position, body.Position + flat), 0.45)
		end
		if os.clock() < readyAt then
			continue
		end
		count += 1
		local id = if count % Config.Zombie.slamEvery == 0 then "ZombieSlam" else "ZombieSwipe"
		local info = Config.getAttack(id)
		zombie:SetAttribute("Attacking", true)
		remote:FireAllClients("Swing", zombie, id)
		task.wait(info.hitTime)
		zombie:SetAttribute("Attacking", nil)
		-- Serangan batal bila zombie sudah goyah, mati, atau sedang di-ultimate (diperiksa di strike).
		Combat.strike(zombie, id)
		task.wait(info.length - info.hitTime)
		readyAt = os.clock() + Config.Zombie.minDelay + math.random() * (Config.Zombie.maxDelay - Config.Zombie.minDelay)
	end
end

local function setup(zombie: Instance)
	if not zombie:IsA("Model") or not zombie:IsDescendantOf(workspace) then
		return
	end
	local humanoid = zombie:FindFirstChildOfClass("Humanoid")
	local body = zombie:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not body then
		return
	end
	local template = zombie:Clone()
	humanoid.Died:Once(function()
		body.Anchored = false
		task.wait(RESPAWN)
		zombie:Destroy()
		template.Parent = workspace
	end)
	fight(zombie, humanoid, body)
end

CollectionService:GetInstanceAddedSignal("DeadBattleZombie"):Connect(setup)
for _, zombie in CollectionService:GetTagged("DeadBattleZombie") do
	task.spawn(setup, zombie)
end
