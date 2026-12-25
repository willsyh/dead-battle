--!strict
-- Memvalidasi ultimate, mengunci penyerang dan korban, lalu memberi damage sesuai urutan adegan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Config = require(folder:WaitForChild("SwordConfig"))
local Combat = require(script.Parent:WaitForChild("Combat"))
local remote = folder:WaitForChild("UltimateRemote") :: RemoteEvent

local function alive(model: Model?): (Humanoid?, BasePart?)
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

local function findTarget(character: Model, root: BasePart, range: number): Model?
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local best: Model?, bestScore = nil, math.huge
	for _, part in workspace:GetPartBoundsInRadius(root.Position, range, params) do
		if part.Name ~= "HumanoidRootPart" then
			continue
		end
		local model = part:FindFirstAncestorOfClass("Model")
		local humanoid = alive(model)
		if not model or not humanoid or model:GetAttribute("InFinisher") then
			continue
		end
		if Players:GetPlayerFromCharacter(model) and (not Combat.canDuel(character, model) or model:FindFirstChildOfClass("ForceField")) then
			continue
		end
		local offset = part.Position - root.Position
		local facing = if offset.Magnitude > 0.1 then offset.Unit:Dot(root.CFrame.LookVector) else 1
		-- Musuh di depan diutamakan; yang tepat di belakang atau beda lantai diabaikan.
		if facing < -0.2 or math.abs(offset.Y) > 5 then
			continue
		end
		local wall = RaycastParams.new()
		wall.FilterType = Enum.RaycastFilterType.Exclude
		wall.FilterDescendantsInstances = { character, model }
		if workspace:Raycast(root.Position, offset, wall) then
			continue
		end
		local score = offset.Magnitude * (1.6 - facing * 0.6)
		if score < bestScore then
			best, bestScore = model, score
		end
	end
	return best
end

local function footHeight(humanoid: Humanoid, root: BasePart): number
	return humanoid.HipHeight + root.Size.Y / 2
end

-- Titik akhir di belakang musuh bisa jatuh di dalam tembok atau di luar tepi;
-- bila begitu, penyerang dikembalikan ke posisi awal.
local function safeEnd(frame: CFrame, ult: any, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local goal = (frame * CFrame.new(0, 0, ult.endDistance)).Position
	local wall = workspace:Raycast(frame.Position, (goal - frame.Position) * 1.15, params)
	local floor = workspace:Raycast(goal, Vector3.new(0, -8, 0), params)
	return if wall or not floor then ult.startDistance else ult.endDistance
end

local function perform(player: Player, character: Model, target: Model, weapon: any)
	local ult = weapon.Ultimate
	local humanoid, root = alive(character)
	local victim, body = alive(target)
	if not humanoid or not root or not victim or not body then
		return
	end
	player:SetAttribute("UltCharge", 0)
	character:SetAttribute("Stealth", nil)
	character:SetAttribute("Guard", nil)
	target:SetAttribute("Guard", nil)
	character:SetAttribute("InFinisher", true)
	target:SetAttribute("InFinisher", true)
	local bodyWasAnchored = body.Anchored

	local direction = (body.Position - root.Position) * Vector3.new(1, 0, 1)
	direction = if direction.Magnitude > 0.1 then direction.Unit else root.CFrame.LookVector
	-- Kerangka adegan: titik nol di badan korban, -Z searah pandangan penyerang.
	local frame = CFrame.lookAt(body.Position, body.Position + direction)
	local lift = footHeight(humanoid, root) - footHeight(victim, body)

	root.Anchored = true
	body.Anchored = true
	root.CFrame = frame * CFrame.new(0, lift, ult.startDistance)
	body.CFrame = frame * CFrame.Angles(0, math.pi, 0)
	remote:FireAllClients("Play", character, target, frame, lift, weapon.name)

	local started = os.clock()
	local function waitUntil(t: number)
		task.wait(math.max(0, t - (os.clock() - started)))
	end
	local hits = table.clone(ult.hits or {})
	for _, dash in ult.dashes or {} do
		table.insert(hits, dash.at + ult.dashWindup)
	end
	for _, t in hits do
		waitUntil(t)
		if victim.Health > 1 then
			victim.Health = math.max(1, victim.Health - ult.slashDamage)
		end
	end

	waitUntil(ult.impactTime)
	if body.Parent and victim.Health > 0 then
		body.Anchored = bodyWasAnchored
		target:SetAttribute("InFinisher", nil)
		-- Penyerang yang keluar atau mati di tengah adegan tidak menyelesaikan pukulan terakhir.
		if alive(character) then
			victim:TakeDamage(ult.finalDamage)
			if victim.Health <= 0 then
				body.Anchored = false
				for _, part in target:GetDescendants() do
					if part:IsA("BasePart") and not part.Anchored then
						local spread = Vector3.new(math.random() - 0.5, 0.6 + math.random() * 0.5, math.random() - 0.5)
						part.AssemblyLinearVelocity = direction * 22 + spread * 40
					end
				end
			elseif not bodyWasAnchored then
				body.AssemblyLinearVelocity = direction * 50 + Vector3.new(0, 25, 0)
			end
		end
	end

	waitUntil(ult.length)
	if root.Parent then
		local distance = safeEnd(frame, ult, { character, target })
		local turn = if distance == ult.endDistance then ult.endTurn or 0 else 0
		root.CFrame = frame * CFrame.new(0, lift, distance) * CFrame.Angles(0, turn, 0)
		root.Anchored = false
	end
	character:SetAttribute("InFinisher", nil)
end

remote.OnServerEvent:Connect(function(player: Player)
	local character = player.Character
	local humanoid, root = alive(character)
	local weapon = Config.held(character)
	if not character or not humanoid or not root or not weapon then
		return
	end
	if (player:GetAttribute("UltCharge") or 0) < 100 or character:GetAttribute("InFinisher") or character:GetAttribute("Staggered") or character:GetAttribute("Thrown") or humanoid.Sit then
		return
	end
	local target = findTarget(character, root, weapon.Ultimate.range)
	if target then
		perform(player, character, target, weapon)
	else
		remote:FireClient(player, "NoTarget")
	end
end)

local function setup(player: Player)
	player:SetAttribute("UltCharge", 0)
end
Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
	setup(player)
end
