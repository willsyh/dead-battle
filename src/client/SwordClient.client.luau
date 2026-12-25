--!strict
-- Input tarung (ringan, berat, parry) serta animasi dan efek untuk semua pemain dan zombie.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Config = require(folder:WaitForChild("SwordConfig"))
local CameraFX = require(folder:WaitForChild("CameraFX"))
local CombatHud = require(folder:WaitForChild("CombatHud"))
local GuardFX = require(folder:WaitForChild("GuardFX"))
local Offhand = require(folder:WaitForChild("Offhand"))
local PoseAnimator = require(folder:WaitForChild("PoseAnimator"))
local StealthFX = require(folder:WaitForChild("StealthFX"))
local SwordFX = require(folder:WaitForChild("SwordFX"))
local ThrowFX = require(folder:WaitForChild("ThrowFX"))
local remote = folder:WaitForChild("SwordRemote") :: RemoteEvent

local WHITE = Color3.fromRGB(255, 246, 238)
local ORANGE = Color3.fromRGB(255, 142, 62)
local GOLD = Color3.fromRGB(255, 206, 110)
local RED = Color3.fromRGB(255, 84, 76)

local player = Players.LocalPlayer
task.spawn(SwordFX.preload)
local comboIndex = 0
local busyUntil = 0
local heavyReadyAt = 0
local parryReadyAt = 0
local skillReadyAt: { [string]: number } = {}
local queued: (() -> ())? = nil
-- Naik setiap aksi baru atau saat goyah, supaya efek terjadwal dari aksi lama dibatalkan.
local actionToken: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function heldSword(character: Model?): Tool?
	local _, tool = Config.held(character)
	return tool
end

-- hand: "Right", "Left", atau nil untuk semua senjata yang dipegang.
local function setTrails(character: Model, enabled: boolean, hand: string?)
	local tool = heldSword(character)
	for name, side in { Handle = "Right", OffHandle = "Left" } do
		local handle = tool and tool:FindFirstChild(name)
		local trail = handle and handle:FindFirstChild("SlashTrail") :: Trail?
		if trail and (not hand or hand == side) then
			trail.Enabled = enabled
		end
	end
end

local function newAction(character: Model): (number, (number, () -> ()) -> ())
	local token = (actionToken[character] or 0) + 1
	actionToken[character] = token
	setTrails(character, false)
	return token, function(delay: number, run: () -> ())
		task.delay(delay, function()
			if actionToken[character] == token and character.Parent then
				run()
			end
		end)
	end
end

local function playAttack(character: Model, id: string)
	local info = Config.getAttack(id)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not info or not root then
		return
	end
	local _, after = newAction(character)
	PoseAnimator.get(character):Play(info)
	if info.npc then
		local head = character:FindFirstChild("Head") :: BasePart?
		after(info.glintAt, function()
			if head then
				SwordFX.glint(head, info.heavy == true)
			end
		end)
		after(info.swingAt, function()
			SwordFX.play(info.swing, root)
		end)
		return
	end
	local tool = heldSword(character)
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	if not handle then
		return
	end
	if info.windup then
		SwordFX.windup(handle, info.windup, Config.held(character).theme)
	end
	after(info.trail[1], function()
		SwordFX.play(info.swing, handle)
		setTrails(character, true, info.hand)
		if info.thrust then
			SwordFX.thrust(root, info.thrust, Config.held(character).theme)
		end
	end)
	after(info.trail[2], function()
		setTrails(character, false)
	end)
	if info.boltAt then
		after(info.boltAt, function()
			SwordFX.skyBolt((handle.CFrame * CFrame.new(0, 1.85, 0)).Position, Config.held(character).theme)
			if character == player.Character then
				CameraFX.shake(0.4)
			end
		end)
	end
	if info.slamAt then
		after(info.slamAt, function()
			SwordFX.slam(root, info.slamSize, info.slamReach, { character }, if info.slamArcs then Config.held(character).theme else nil, info.slamArcs)
			local distance = (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
			CameraFX.shake(0.5 * math.clamp(1 - (distance - 15) / 40, 0, 1))
		end)
	end
end

local function playParry(character: Model)
	local weapon = Config.held(character)
	if not weapon then
		return
	end
	newAction(character)
	PoseAnimator.get(character):Play(weapon.Parry.clip)
	SwordFX.play("ParryStart", character:FindFirstChild("HumanoidRootPart"))
end

local function playThrow(character: Model)
	local weapon = Config.held(character)
	if not weapon or not weapon.Throw then
		return
	end
	local _, after = newAction(character)
	PoseAnimator.get(character):Play(weapon.Throw.clip)
	after(weapon.Throw.release, function()
		ThrowFX.fly(character, character == player.Character)
	end)
end

local function ready(): (Model?, Humanoid?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or not heldSword(character) then
		return nil, nil
	end
	if character:GetAttribute("InFinisher") or character:GetAttribute("Staggered") or ThrowFX.busy(character) then
		return nil, nil
	end
	return character, humanoid
end

-- Tombol yang ditekan sedikit terlalu awal disimpan dan dijalankan begitu gerakan selesai.
local function busy(action: () -> ()): boolean
	local remaining = busyUntil - os.clock()
	if remaining <= 0 then
		return false
	end
	if remaining <= Config.INPUT_BUFFER then
		queued = action
	end
	return true
end

local function lunge(character: Model, humanoid: Humanoid, speed: number)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and not root.Anchored and humanoid.FloorMaterial ~= Enum.Material.Air then
		root.AssemblyLinearVelocity += root.CFrame.LookVector * speed
	end
end

-- Selama bertahan, tombol serang apa pun melepas gelombang kejut lebih awal.
local function releaseGuard(character: Model): boolean
	if not character:GetAttribute("Guard") then
		return false
	end
	if os.clock() >= busyUntil then
		busyUntil = os.clock() + Config.held(character).Release.length
		comboIndex = 0
		remote:FireServer("Light", 1)
	end
	return true
end

local function lightAttack()
	local character, humanoid = ready()
	if not character or not humanoid or releaseGuard(character) or busy(lightAttack) then
		return
	end
	local weapon = Config.held(character)
	local now = os.clock()
	comboIndex = if now - busyUntil > Config.COMBO_RESET then 1 else comboIndex % #weapon.Combo + 1
	local info = weapon.Combo[comboIndex]
	busyUntil = now + info.length
	playAttack(character, `{weapon.name}/{comboIndex}`)
	remote:FireServer("Light", comboIndex)
	lunge(character, humanoid, info.lunge)
end

local function heavyAttack()
	local character, humanoid = ready()
	if not character or not humanoid or releaseGuard(character) or os.clock() < heavyReadyAt or busy(heavyAttack) then
		return
	end
	local weapon = Config.held(character)
	local info = weapon.Heavy
	comboIndex = 0
	busyUntil = os.clock() + info.length
	heavyReadyAt = os.clock() + info.cooldown
	CombatHud.cooldown("Heavy", info.cooldown)
	playAttack(character, `{weapon.name}/Heavy`)
	remote:FireServer("Heavy")
	local token = actionToken[character]
	task.delay(info.lungeAt, function()
		if actionToken[character] == token then
			lunge(character, humanoid, info.lunge)
			CameraFX.kick(0, 0, 1.2)
		end
	end)
end

local function parry()
	local character = ready()
	if not character or releaseGuard(character) or os.clock() < parryReadyAt or busy(parry) then
		return
	end
	local info = Config.held(character).Parry
	busyUntil = os.clock() + info.lock
	parryReadyAt = os.clock() + info.cooldown
	CombatHud.cooldown("Parry", info.cooldown)
	playParry(character)
	remote:FireServer("Parry")
end

-- Kemampuan khusus senjata (Q): menyelinap, melempar, atau bertahan.
local function skill()
	local character = ready()
	local weapon = character and Config.held(character)
	local info = weapon and (weapon.Stealth or weapon.Throw or weapon.Guard)
	if not character or not info or releaseGuard(character) or os.clock() < (skillReadyAt[weapon.name] or 0) or busy(skill) then
		return
	end
	skillReadyAt[weapon.name] = os.clock() + info.cooldown
	CombatHud.cooldown("Skill", info.cooldown)
	if weapon.Throw then
		comboIndex = 0
		busyUntil = os.clock() + info.release
		playThrow(character)
		remote:FireServer("Throw")
	else
		remote:FireServer(if weapon.Guard then "Guard" else "Stealth")
	end
end

local function refreshStance(model: Model)
	local stance = nil
	if model:GetAttribute("Staggered") then
		stance = Config.StaggerStance
	elseif CollectionService:HasTag(model, "DeadBattleZombie") then
		stance = Config.ZombieStance
	elseif heldSword(model) then
		local weapon = Config.held(model)
		if weapon.Stealth and model:GetAttribute("Stealth") then
			stance = weapon.Stealth.Stance
		elseif weapon.Guard and model:GetAttribute("Guard") then
			stance = weapon.Guard.Stance
		else
			stance = weapon.Stance
		end
	end
	PoseAnimator.get(model):SetStance(stance)
	if model == player.Character then
		local weapon = Config.held(model)
		CombatHud.setVisible(weapon ~= nil and not model:GetAttribute("InFinisher"), weapon and weapon.skill)
	end
end

-- Musuh yang goyah diberi garis emas: saat terbaik untuk membalas.
local function watchStagger(model: Model)
	local outline: Highlight? = nil
	local normalSpeed: number? = nil
	model:GetAttributeChangedSignal("InFinisher"):Connect(function()
		refreshStance(model)
	end)
	model:GetAttributeChangedSignal("Staggered"):Connect(function()
		local staggered = model:GetAttribute("Staggered") == true
		if staggered then
			newAction(model)
			local poses = PoseAnimator.get(model)
			-- Hentikan serangannya saja; animasi terpukul tetap dimainkan sampai selesai.
			if poses.clip and poses.clip.hitTime then
				poses:Stop()
			end
			if not outline then
				outline = Instance.new("Highlight")
				outline.FillTransparency = 1
				outline.OutlineColor = GOLD
				outline.DepthMode = Enum.HighlightDepthMode.Occluded
				outline.Parent = model
			end
		elseif outline then
			outline:Destroy()
			outline = nil
		end
		if model == player.Character then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and staggered and not normalSpeed then
				normalSpeed = humanoid.WalkSpeed
				humanoid.WalkSpeed *= 0.3
			elseif humanoid and not staggered and normalSpeed then
				humanoid.WalkSpeed = normalSpeed
				normalSpeed = nil
			end
			queued = nil
		end
		refreshStance(model)
	end)
end

-- Kemampuan yang berjalan selama beberapa detik: atribut dari server menentukan tampilan dan kecepatan.
local function watchSkill(character: Model, attribute: string, show: (Model, boolean, SwordFX.Theme?) -> ())
	local normalSpeed: number? = nil
	character:GetAttributeChangedSignal(attribute):Connect(function()
		local active = character:GetAttribute(attribute) == true
		local weapon = Config.held(character)
		local info = weapon and weapon[attribute]
		show(character, active, weapon and weapon.theme)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if character == player.Character and humanoid then
			if active and info and not normalSpeed then
				normalSpeed = humanoid.WalkSpeed
				humanoid.WalkSpeed *= info.speed
			elseif not active and normalSpeed then
				humanoid.WalkSpeed = normalSpeed
				normalSpeed = nil
			end
		end
		refreshStance(character)
	end)
end

local function watchTool(character: Model, tool: Instance)
	local weapon = tool:IsA("Tool") and Config.Weapons[tool.Name]
	if not weapon then
		return
	end
	Offhand.attach(tool, character)
	refreshStance(character)
	SwordFX.play(weapon.equipSound, tool:FindFirstChild("Handle"))
	if character == player.Character then
		comboIndex = 0
		local info = weapon.Stealth or weapon.Throw or weapon.Guard
		if info then
			CombatHud.cooldown("Skill", math.max(0, (skillReadyAt[weapon.name] or 0) - os.clock()), info.cooldown)
		end
		local connection = tool.Activated:Connect(lightAttack)
		tool.AncestryChanged:Once(function()
			connection:Disconnect()
			queued = nil
		end)
	end
end

local function watchCharacter(character: Model)
	watchStagger(character)
	watchSkill(character, "Stealth", StealthFX.set)
	watchSkill(character, "Guard", GuardFX.set)
	character.ChildAdded:Connect(function(child)
		watchTool(character, child)
	end)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and Config.Weapons[child.Name] then
			newAction(character)
			PoseAnimator.get(character):Stop()
			refreshStance(character)
		end
	end)
	refreshStance(character)
	local tool = heldSword(character)
	if tool then
		watchTool(character, tool)
	end
end

local function watchPlayer(other: Player)
	other.CharacterAdded:Connect(watchCharacter)
	if other.Character then
		watchCharacter(other.Character)
	end
end

local function watchZombie(zombie: Instance)
	if zombie:IsA("Model") and zombie:IsDescendantOf(workspace) then
		zombie:WaitForChild("Humanoid", 10)
		watchStagger(zombie)
		refreshStance(zombie)
	end
end

local function onHit(attacker: Model, id: any, target: Model, position: Vector3, damage: number, weak: boolean, killed: boolean)
	local info = Config.getAttack(id)
	local heavy = info.heavy == true
	local power = info.power or 1
	local root = attacker:FindFirstChild("HumanoidRootPart") :: BasePart?
	local weapon = if info.npc then nil else Config.held(attacker)
	local theme = weapon and weapon.theme
	SwordFX.hit(target, position, heavy, theme)
	if weapon and weapon.electric then
		SwordFX.shock(position, heavy, weapon.theme)
	elseif weapon and weapon.blunt and theme then
		SwordFX.burst(position, theme.main, if heavy then 40 else 22, if heavy then 42 else 28, 0.34)
	elseif root and not info.npc and not info.thrust then
		SwordFX.slash(position, root.Position, info.tilt, heavy or power > 1.2, theme)
		if info.cross then
			SwordFX.slash(position, root.Position, -info.tilt, heavy, theme)
		end
	end
	if killed then
		SwordFX.kill(position)
	end

	-- Hit-stop di kedua pihak: makin berat pukulan, makin lama tertahan.
	local stop = (if heavy then 0.12 else 0.06) * math.min(power, 1.5)
	if info.hitSound then
		SwordFX.play(info.hitSound, target:FindFirstChild("HumanoidRootPart"))
	end
	PoseAnimator.get(attacker):Freeze(stop)
	local poses = PoseAnimator.get(target)
	-- Pukulan ringan tidak membatalkan ancang-ancang musuh, jadi animasinya juga dibiarkan.
	if heavy or not target:GetAttribute("Attacking") then
		newAction(target)
		poses:Play(if heavy then Config.FlinchHeavy else Config.Flinch)
	end
	if not killed then
		poses:Freeze(stop * 0.5)
	end

	if target == player.Character then
		SwordFX.play("Hurt", target:FindFirstChild("HumanoidRootPart"))
		SwordFX.number(position, `-{damage}`, RED, heavy)
		CombatHud.hurt(heavy)
		CameraFX.shake(if heavy then 0.85 else 0.6)
		CameraFX.kick(if heavy then -4 else -2.2, 0, if heavy then 3 else 1.6)
	elseif attacker == player.Character then
		SwordFX.number(position, if weak then `{damage}!` else tostring(damage), if weak then GOLD elseif heavy then ORANGE else WHITE, heavy or weak)
		CameraFX.shake((if heavy then 0.65 else 0.34) * math.min(power, 1.4) + (if killed then 0.2 else 0))
		local side = info.side or 1
		if info.vertical then
			CameraFX.kick(-2.4 * power, 0, 0)
		else
			CameraFX.kick(0, side * power * (if heavy then 2.2 else 0.9), side * power * (if heavy then 1.6 else 0.6))
		end
		CameraFX.punch(if heavy then -7 else -2.5)
	end
end

local function onParried(defender: Model, attacker: Model, position: Vector3)
	local weapon = Config.held(defender)
	if not weapon then
		return
	end
	SwordFX.parry(position, weapon.parrySound)
	newAction(defender)
	local poses = PoseAnimator.get(defender)
	poses:Play(weapon.Parry.successClip)
	poses:Freeze(0.1)
	if defender == player.Character then
		busyUntil = 0
		parryReadyAt = 0
		queued = nil
		comboIndex = 0
		CombatHud.cooldown("Parry", 0)
		CombatHud.flash("Parry")
		SwordFX.number(position, "PARRY!", GOLD, true)
		CameraFX.shake(0.55)
		CameraFX.kick(1.6, 0, -2)
		CameraFX.punch(-10)
	elseif attacker == player.Character then
		SwordFX.number(position, "DITANGKIS", RED, true)
		CameraFX.shake(0.7)
		CameraFX.kick(-2.5, 0, 3)
	end
end

local function onBlocked(defender: Model, attacker: Model, position: Vector3)
	local weapon = Config.held(defender)
	if not weapon then
		return
	end
	GuardFX.absorb(defender, position, weapon.theme)
	PoseAnimator.get(attacker):Freeze(0.09)
	if defender == player.Character then
		SwordFX.number(position, "TERTAHAN", weapon.theme.main, false)
		CameraFX.shake(0.4)
		CameraFX.kick(1.4, 0, 0)
	elseif attacker == player.Character then
		SwordFX.number(position, "TERTAHAN", RED, false)
		CameraFX.shake(0.35)
	end
end

local function playRelease(character: Model, stored: number)
	local weapon = Config.held(character)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not weapon or not weapon.Release or not root then
		return
	end
	local info = weapon.Release
	local _, after = newAction(character)
	PoseAnimator.get(character):Play(info)
	SwordFX.play(info.swing, root)
	after(info.hitTime, function()
		local strength = stored / info.maxStored
		SwordFX.slam(root, 0.55 + 0.5 * strength, 2.6, { character }, weapon.theme)
		SwordFX.burst((root.CFrame * CFrame.new(0, 0.4, -2.6)).Position, weapon.theme.main, 30 + math.floor(50 * strength), 40, 0.4)
		if character == player.Character then
			CameraFX.shake(0.5 + 0.4 * strength)
			CameraFX.punch(-8)
		end
	end)
end

remote.OnClientEvent:Connect(function(kind: string, model: Model?, ...: any)
	if not model or not model.Parent then
		return
	end
	if kind == "Swing" then
		playAttack(model, (...))
	elseif kind == "Blocked" then
		local attacker, position = ...
		if attacker then
			onBlocked(model, attacker, position)
		end
	elseif kind == "GuardRelease" then
		playRelease(model, (...))
	elseif kind == "Throw" then
		playThrow(model)
	elseif kind == "ParryStart" then
		playParry(model)
	elseif kind == "Hit" then
		local id, target, position, damage, weak, killed = ...
		if target then
			onHit(model, id, target, position, damage, weak, killed)
		end
	elseif kind == "Parried" then
		local attacker, position = ...
		if attacker then
			onParried(model, attacker, position)
		end
	elseif kind == "Push" then
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and not root.Anchored then
			root.AssemblyLinearVelocity += (...)
		end
	end
end)

RunService.RenderStepped:Connect(function()
	local action = queued
	if action and os.clock() >= busyUntil then
		queued = nil
		action()
	end
end)

local context = Instance.new("InputContext")
context.Name = "CombatInput"
for name, info in {
	Heavy = { run = heavyAttack, keys = { Enum.KeyCode.E, Enum.KeyCode.ButtonX } },
	Parry = { run = parry, keys = { Enum.KeyCode.F, Enum.KeyCode.ButtonL2 } },
	Skill = { run = skill, keys = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB } },
} do
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, key in info.keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Parent = context
	action.Pressed:Connect(info.run)
	CombatHud.onTap(name, info.run)
end
context.Parent = script

Players.PlayerAdded:Connect(watchPlayer)
for _, other in Players:GetPlayers() do
	task.spawn(watchPlayer, other)
end
CollectionService:GetInstanceAddedSignal("DeadBattleZombie"):Connect(watchZombie)
for _, zombie in CollectionService:GetTagged("DeadBattleZombie") do
	task.spawn(watchZombie, zombie)
end
