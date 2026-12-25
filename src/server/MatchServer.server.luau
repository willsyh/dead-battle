--!strict
-- Ronde PvP, satu alur per map: pemain berkumpul di lingkaran depan gerbang map itu,
-- dipindah ke arenanya, bertarung sampai tersisa satu, lalu kembali ke lobby.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Match = require(folder:WaitForChild("MatchConfig"))

type Arena = { id: string, center: Vector3, spawnRadius: number, limit: number, status: Configuration }
type Fighter = { player: Player, character: Model, humanoid: Humanoid, root: BasePart, home: Vector3 }

local function publish(arena: Arena, state: string, time: number, count: number)
	arena.status:SetAttribute("Time", time)
	arena.status:SetAttribute("Count", count)
	arena.status:SetAttribute("State", state)
end

local function fighterOf(player: Player): Fighter?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return { player = player, character = character, humanoid = humanoid, root = root, home = root.Position }
	end
	return nil
end

local function stillIn(fighter: Fighter): boolean
	return fighter.player.Parent ~= nil and fighter.player.Character == fighter.character and fighter.humanoid.Health > 0
end

local function keepAlive(fighters: { Fighter }): { Fighter }
	local result = {}
	for _, fighter in fighters do
		if stillIn(fighter) then
			table.insert(result, fighter)
		end
	end
	return result
end

local function circleOf(arena: Arena): BasePart?
	for _, circle in CollectionService:GetTagged("ReadyCircle") do
		if circle:GetAttribute("Map") == arena.id then
			return circle :: BasePart
		end
	end
	return nil
end

-- Pemain yang tidak sedang bertarung di map mana pun.
local function lobbyCount(): number
	local count = 0
	for _, player in Players:GetPlayers() do
		if not (player.Character and player.Character:GetAttribute("InMatch")) then
			count += 1
		end
	end
	return count
end

local function inCircle(arena: Arena): { Fighter }
	local circle = circleOf(arena)
	local ready = {}
	if not circle then
		return ready
	end
	for _, player in Players:GetPlayers() do
		local fighter = fighterOf(player)
		if fighter and not fighter.character:GetAttribute("InFinisher") and not fighter.character:GetAttribute("InMatch") then
			local offset = fighter.root.Position - circle.Position
			if math.abs(offset.Y) < 12 and Vector2.new(offset.X, offset.Z).Magnitude <= circle.Size.Y / 2 then
				table.insert(ready, fighter)
			end
		end
	end
	return ready
end

-- Menunggu sampai hitung mundur selesai dengan pemain yang cukup di dalam lingkaran.
local function gather(arena: Arena): { Fighter }
	local deadline: number? = nil
	while true do
		local ready = inCircle(arena)
		local now = os.clock()
		if #ready < Match.MIN_PLAYERS then
			deadline = nil
			publish(arena, "Waiting", 0, #ready)
		else
			local goal = deadline or now + Match.COUNTDOWN
			if #ready == lobbyCount() or #ready >= Match.MAX_PLAYERS then
				goal = math.min(goal, now + Match.COUNTDOWN_FULL)
			end
			deadline = goal
			if now >= goal then
				while #ready > Match.MAX_PLAYERS do
					table.remove(ready)
				end
				return ready
			end
			publish(arena, "Countdown", math.ceil(goal - now), #ready)
		end
		task.wait(0.2)
	end
end

local function placeInArena(arena: Arena, fighter: Fighter)
	local height = fighter.humanoid.HipHeight + fighter.root.Size.Y / 2
	local feet = fighter.home + Vector3.new(0, height, 0)
	fighter.root.AssemblyLinearVelocity = Vector3.zero
	fighter.character:PivotTo(CFrame.lookAt(feet, Vector3.new(arena.center.X, feet.Y, arena.center.Z)))
end

-- Client yang tersendat bisa mengirim posisi lamanya di lobby setelah dipindah,
-- jadi petarung di luar arena selalu dikembalikan.
local function keepInArena(arena: Arena, fighters: { Fighter })
	for _, fighter in fighters do
		local offset = fighter.root.Position - arena.center
		if Vector2.new(offset.X, offset.Z).Magnitude > arena.limit and not fighter.character:GetAttribute("InFinisher") then
			placeInArena(arena, fighter)
		end
	end
end

-- Lantai arena di satu titik. Map berbukit memakai tinggi terrain-nya, yang lain setinggi center.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }
groundParams.IgnoreWater = true
local function onGround(at: Vector3): Vector3
	local hit = workspace:Raycast(at + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), groundParams)
	return if hit then hit.Position else at
end

local function enterArena(arena: Arena, fighters: { Fighter })
	for i, fighter in fighters do
		local angle = i / #fighters * math.pi * 2
		local at = onGround(arena.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * arena.spawnRadius)
		fighter.home = at
		-- Isi arena dikirim dulu ke client supaya pemain tidak mendarat di tempat kosong.
		task.spawn(function()
			pcall(function()
				fighter.player:RequestStreamAroundAsync(at, 3)
			end)
		end)
		fighter.humanoid.Sit = false
		fighter.humanoid.Health = fighter.humanoid.MaxHealth
		fighter.player:SetAttribute("UltCharge", 0)
		fighter.root.Anchored = true
		placeInArena(arena, fighter)
	end
end

local function fight(arena: Arena, fighters: { Fighter }): { Fighter }
	for t = Match.PREPARE, 1, -1 do
		publish(arena, "Prepare", t, #fighters)
		task.wait(1)
	end
	for _, fighter in fighters do
		fighter.root.Anchored = false
		fighter.character:SetAttribute("InMatch", arena.id)
	end
	local ending = os.clock() + Match.FIGHT
	fighters = keepAlive(fighters)
	while #fighters > 1 and os.clock() < ending do
		publish(arena, "Fight", math.ceil(ending - os.clock()), #fighters)
		task.wait(0.2)
		fighters = keepAlive(fighters)
		keepInArena(arena, fighters)
	end
	return fighters
end

-- Satu pemain tersisa, atau darah terbanyak saat waktu habis. Seri tidak punya pemenang.
local function pickWinner(fighters: { Fighter }): Fighter?
	table.sort(fighters, function(a, b)
		return a.humanoid.Health > b.humanoid.Health
	end)
	local first, second = fighters[1], fighters[2]
	if first and second and first.humanoid.Health == second.humanoid.Health then
		return nil
	end
	return first
end

local function setup(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = "Menang"
	wins.Parent = stats
	stats.Parent = player
end
Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
	setup(player)
end

local function playRound(arena: Arena)
	local fighters = gather(arena)
	enterArena(arena, fighters)
	local left = fight(arena, fighters)
	local winner = pickWinner(left)
	if winner then
		local stats = winner.player:FindFirstChild("leaderstats")
		local wins = stats and stats:FindFirstChild("Menang")
		if wins and wins:IsA("IntValue") then
			wins.Value += 1
		end
	end
	-- Pertarungan sudah selesai: yang tersisa tidak bisa lagi saling melukai.
	for _, fighter in left do
		fighter.character:SetAttribute("InMatch", "Selesai/" .. fighter.player.UserId)
	end
	arena.status:SetAttribute("Winner", if winner then winner.player.DisplayName else "")
	publish(arena, "Ended", Match.ENDED, #left)
	task.wait(Match.ENDED)
	-- Yang kalah sudah muncul lagi di lobby dengan sendirinya; sisanya dimuat ulang ke sana.
	for _, fighter in left do
		if fighter.player.Parent and fighter.player.Character == fighter.character then
			task.spawn(function()
				fighter.player:LoadCharacterAsync()
			end)
		end
	end
	publish(arena, "Waiting", 0, 0)
	task.wait(1)
end

local matches = Instance.new("Folder")
matches.Name = "Matches"
matches.Parent = folder
for _, map in Match.MAPS do
	local center = map.center
	if not center then
		continue
	end
	local status = Instance.new("Configuration")
	status.Name = map.id
	local arena: Arena = {
		id = map.id,
		center = center,
		spawnRadius = map.spawnRadius or 40,
		limit = map.limit or 100,
		status = status,
	}
	publish(arena, "Waiting", 0, 0)
	status.Parent = matches
	task.spawn(function()
		while true do
			playRound(arena)
		end
	end)
end
