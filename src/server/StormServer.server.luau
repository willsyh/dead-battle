--!strict
-- Pulau Badai: menaikkan air laut selama bertarung dan menggerakkan hiu yang mengitari pulau.
-- Keadaannya dikirim lewat atribut di DeadBattle.Matches.PulauBadai (Level) dan anaknya
-- Hiu1..n (At, Prey, Bites); StormClient yang menggambarnya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Island = require(folder:WaitForChild("StormIsland"))
local status = folder:WaitForChild("Matches"):WaitForChild(Island.ID)

local STEP = 0.1
local WATER_EVERY = 5 -- langkah di antara dua penulisan air
local FAR_TILES = 4 -- petak laut jauh yang diperbarui tiap penulisan
local PATROL, CHASE = 16, 27 -- stud per detik
local TURN = 2.6 -- radian per detik
local SIGHT, REACH = 75, 6.5
local DAMAGE, REST = 25, 4

-- ===== Air =====
type Tile = { x: number, z: number, level: number }
local near: { Tile }, far: { Tile } = {}, {}
for x = 0, Island.TILES - 1 do
	for z = 0, Island.TILES - 1 do
		local half = Island.TILES / 2
		local close = math.abs(x + 0.5 - half) < 1 and math.abs(z + 0.5 - half) < 1
		table.insert(if close then near else far, { x = x, z = z, level = Island.LEVEL_START })
	end
end

local function fill(tile: Tile, level: number)
	if tile.level ~= level then
		Island.fillTile(tile.x, tile.z, tile.level, level)
		tile.level = level
	end
end

local level = Island.LEVEL_START
local farIndex = 0
-- Laut di sekitar pulau naik tiap kali; laut jauh bergiliran supaya data ke client tetap kecil.
local function raise(to: number)
	level = to
	status:SetAttribute("Level", level)
	for _, tile in near do
		fill(tile, level)
	end
	for _ = 1, FAR_TILES do
		farIndex = farIndex % #far + 1
		fill(far[farIndex], level)
	end
end

local function resetWater()
	if level == Island.LEVEL_START then
		return
	end
	level = Island.LEVEL_START
	status:SetAttribute("Level", level)
	for _, group in { near, far } do
		for _, tile in group do
			fill(tile, level)
		end
	end
end

-- ===== Hiu =====
type Shark = { state: Configuration, at: Vector3, yaw: number, slot: number, restUntil: number }
local sharks: { Shark } = {}
local patrolAngle = 0

local function direction(yaw: number): Vector3
	return Vector3.new(math.cos(yaw), 0, math.sin(yaw))
end

for i = 1, Island.SHARKS do
	local state = Instance.new("Configuration")
	state.Name = "Hiu" .. i
	state:SetAttribute("Bites", 0)
	state:SetAttribute("Prey", 0)
	local slot = i / Island.SHARKS * math.pi * 2
	table.insert(sharks, { state = state, at = Island.orbit(slot, level), yaw = slot + math.pi / 2, slot = slot, restUntil = 0 })
	state.Parent = status
end

type Prey = { player: Player, humanoid: Humanoid, at: Vector3 }

-- Petarung yang terendam sampai pinggang.
local function swimmers(): { Prey }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and humanoid and root and humanoid.Health > 0 and character:GetAttribute("InMatch") == Island.ID and not character:GetAttribute("InFinisher") then
			local offset = root.Position - Island.CENTER
			if offset.Y < level + 0.3 then
				table.insert(list, { player = player, humanoid = humanoid, at = Vector3.new(offset.X, 0, offset.Z) })
			end
		end
	end
	return list
end

local function moveShark(shark: Shark, preys: { Prey }, now: number)
	local prey: Prey?, distance = nil, SIGHT
	if now >= shark.restUntil then
		for _, item in preys do
			local d = (item.at - shark.at).Magnitude
			if d < distance and item.humanoid.Health > 0 then
				prey, distance = item, d
			end
		end
	end

	local goal = if prey then prey.at else Island.orbit(patrolAngle + shark.slot, level)
	local offset = goal - shark.at
	local speed = if prey then CHASE else math.clamp(offset.Magnitude * 1.4, 7, 25)
	if offset.Magnitude > 0.5 then
		local wanted = math.atan2(offset.Z, offset.X)
		local turn = (wanted - shark.yaw + math.pi) % (math.pi * 2) - math.pi
		local most = TURN * STEP * (if prey then 1.6 else 1)
		shark.yaw += math.clamp(turn, -most, most)
	end
	local step = direction(shark.yaw) * math.min(speed * STEP, if prey then math.max(offset.Magnitude - 2, 0) else math.huge)
	local following = shark.at + step
	if Island.height(following.X, following.Z) > level - 2.6 then
		-- Terlalu dangkal: menyusuri tepi, bukan naik ke darat.
		following = shark.at + (shark.at.Unit + step.Unit * 0.5) * PATROL * STEP * 0.6
	end
	if following == following then
		shark.at = following
	end

	if prey and (prey.at - shark.at).Magnitude < REACH then
		shark.restUntil = now + REST
		shark.state:SetAttribute("Bites", shark.state:GetAttribute("Bites") + 1)
		prey.humanoid:TakeDamage(DAMAGE)
		prey = nil
	end
	shark.state:SetAttribute("Prey", if prey then prey.player.UserId else 0)
	shark.state:SetAttribute("At", CFrame.lookAlong(Island.CENTER + shark.at, direction(shark.yaw)))
end

-- ===== Alur =====
status:SetAttribute("Level", level)
for _, shark in sharks do
	moveShark(shark, {}, os.clock())
end

local started: number? = nil
local steps = 0
while true do
	task.wait(STEP)
	local state = status:GetAttribute("State")
	if state == "Waiting" or state == "Countdown" then
		started = nil
		resetWater()
		continue
	end
	local now = os.clock()
	if state == "Fight" then
		local since = started or now
		started = since
		steps += 1
		if steps % WATER_EVERY == 0 then
			raise(Island.levelAt(now - since))
		end
	end
	patrolAngle += PATROL * STEP / math.max(Island.orbit(patrolAngle, level).Magnitude, 20)
	local preys = if state == "Fight" then swimmers() else {}
	for _, shark in sharks do
		moveShark(shark, preys, now)
	end
end
