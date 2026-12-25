--!strict
-- Menerima permintaan serangan dan parry dari pemain. Semua waktu dan urutan diperiksa di sini.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Config = require(folder:WaitForChild("SwordConfig"))
local Combat = require(script.Parent:WaitForChild("Combat"))
local Throw = require(folder:WaitForChild("Throw"))
local remote = folder:WaitForChild("SwordRemote") :: RemoteEvent

-- Sedikit kelonggaran supaya jeda jaringan tidak menolak serangan yang sah.
local LENIENCY = 0.8

type State = { index: number, readyAt: number, heavyAt: number, parryAt: number, skillAt: { [string]: number } }
local states: { [Player]: State } = {}

local function broadcast(player: Player, ...: any)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			remote:FireClient(other, ...)
		end
	end
end

local function attack(player: Player, character: Model, weaponName: string, part: any)
	local id = `{weaponName}/{part}`
	local info = Config.getAttack(id)
	character:SetAttribute("Attacking", true)
	local ambush = if character:GetAttribute("Stealth") then Config.Weapons[weaponName].Stealth.bonus else nil
	character:SetAttribute("Stealth", nil)
	broadcast(player, "Swing", character, id)
	-- hitTimes: serangan yang mengenai beberapa kali dalam satu gerakan.
	local times = info.hitTimes or { info.hitTime }
	for i, t in times do
		task.delay(t, function()
			if i == #times then
				character:SetAttribute("Attacking", nil)
			end
			if character.Parent and character:FindFirstChild(weaponName) then
				Combat.strike(character, id, if i == 1 then ambush else nil)
			end
		end)
	end
end

-- Senjata dilempar: menyapu lintasan pergi dan pulang; tiap korban kena sekali per arah.
local function throw(player: Player, character: Model, weapon: any)
	local info = weapon.Throw
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	character:SetAttribute("Thrown", true)
	character:SetAttribute("Attacking", true)
	broadcast(player, "Throw", character)
	task.wait(info.release)
	character:SetAttribute("Attacking", nil)
	if Combat.canAct(character) and Config.held(character) == weapon then
		local origin, direction, distance = Throw.path(root, info.range, { character })
		local far, duration = origin + direction * distance, distance / info.speed
		local started, last, returning = os.clock(), origin, false
		local struck: { [Model]: boolean } = {}
		while Config.held(character) == weapon and root.Parent do
			local t = os.clock() - started
			-- Selesai sedikit lebih awal supaya serangan pertama setelah menangkap tidak ditolak.
			if t >= duration * 2 - 0.06 then
				break
			end
			if t >= duration and not returning then
				returning = true
				struck = {}
			end
			local position = if returning then far:Lerp(root.Position, (t - duration) / duration) else origin:Lerp(far, t / duration)
			local step = position - last
			local facing = if step.Magnitude > 0.05 then step.Unit else direction
			Combat.strike(character, `{weapon.name}/Throw`, nil, {
				cframe = CFrame.lookAt(last + step / 2, last + step / 2 + facing),
				size = Vector3.new(info.width, info.width, step.Magnitude + info.width),
				struck = struck,
			})
			last = position
			RunService.Heartbeat:Wait()
		end
	end
	character:SetAttribute("Thrown", nil)
end

-- Tenaga yang ditahan dilepas sebagai gelombang kejut.
local function release(character: Model, weapon: any)
	local info = weapon.Release
	local stored = math.min(Combat.endGuard(character), info.maxStored)
	remote:FireAllClients("GuardRelease", character, stored)
	task.wait(info.hitTime)
	if Config.held(character) == weapon then
		Combat.strike(character, `{weapon.name}/Release`, if stored > 0 then 1 + stored / info.damage else nil)
	end
end

Combat.guardOver.Event:Connect(function(character: Model)
	local weapon = Config.held(character)
	if weapon and weapon.Release and Combat.canAct(character) then
		release(character, weapon)
	else
		Combat.endGuard(character)
	end
end)

remote.OnServerEvent:Connect(function(player: Player, kind: unknown, requested: unknown)
	local character = player.Character
	local weapon = Config.held(character)
	if not character or not weapon or not Combat.canAct(character) or character:GetAttribute("Thrown") then
		return
	end
	local now = os.clock()
	local state = states[player]
	if not state then
		state = { index = 0, readyAt = 0, heavyAt = 0, parryAt = 0, skillAt = {} }
		states[player] = state
	end
	if now < state.readyAt then
		return
	end
	-- Selama bertahan, tombol serang apa pun melepas tenaga yang tersimpan.
	if character:GetAttribute("Guard") then
		state.readyAt = now + weapon.Release.length * LENIENCY
		state.index = 0
		release(character, weapon)
		return
	end

	if kind == "Light" then
		-- Hanya urutan combo yang sah diterima, jadi pukulan ketiga tidak bisa di-spam.
		local expected = state.index % #weapon.Combo + 1
		state.index = if requested == expected then expected else 1
		state.readyAt = now + weapon.Combo[state.index].length * LENIENCY
		attack(player, character, weapon.name, state.index)
	elseif kind == "Heavy" and now >= state.heavyAt then
		state.index = 0
		state.readyAt = now + weapon.Heavy.length * LENIENCY
		state.heavyAt = now + weapon.Heavy.cooldown * LENIENCY
		attack(player, character, weapon.name, "Heavy")
	elseif kind == "Parry" and now >= state.parryAt then
		state.readyAt = now + weapon.Parry.lock * LENIENCY
		state.parryAt = now + weapon.Parry.cooldown * LENIENCY
		Combat.startParry(character)
		broadcast(player, "ParryStart", character)
	elseif kind == "Stealth" and weapon.Stealth and now >= (state.skillAt[weapon.name] or 0) then
		state.skillAt[weapon.name] = now + weapon.Stealth.cooldown * LENIENCY
		Combat.startStealth(character, weapon.Stealth.duration)
	elseif kind == "Guard" and weapon.Guard and now >= (state.skillAt[weapon.name] or 0) then
		state.skillAt[weapon.name] = now + weapon.Guard.cooldown * LENIENCY
		Combat.startGuard(character, weapon.Guard.duration)
	elseif kind == "Throw" and weapon.Throw and now >= (state.skillAt[weapon.name] or 0) then
		state.skillAt[weapon.name] = now + weapon.Throw.cooldown * LENIENCY
		state.index = 0
		throw(player, character, weapon)
	end
end)

-- Parry berhasil: pemain boleh langsung membalas atau menangkis lagi.
Combat.parried.Event:Connect(function(defender: Model)
	local player = Players:GetPlayerFromCharacter(defender)
	local state = player and states[player]
	if state then
		state.readyAt = 0
		state.parryAt = 0
	end
end)

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)
