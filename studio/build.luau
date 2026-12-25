-- Dijalankan sekali di Studio (mode Edit): membuat RemoteEvent, tool Pedang, dan zombie latihan.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local folder = game:GetService("ReplicatedStorage"):WaitForChild("DeadBattle")

for _, name in { "SwordRemote", "UltimateRemote" } do
	if not folder:FindFirstChild(name) then
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
end

-- Satu gagang beserta mesh dan jejak tebasannya.
local function makeHandle(tool: Tool, info: any, name: string): Part
	local handle = Instance.new("Part")
	handle.Name = name
	handle.Size = Vector3.new(0.24, 1.1, 0.3)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	handle.CFrame = CFrame.identity
	handle.Parent = tool
	for _, part in info.meshes do
		local meshName, id, offset, color, material, scale = table.unpack(part)
		local mesh = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromAssetId(id), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
		})
		mesh.Name = meshName
		mesh.Size *= scale or Vector3.one
		mesh.Color = color
		mesh.Material = material
		mesh.CanCollide = false
		mesh.CanQuery = false
		mesh.CanTouch = false
		mesh.Massless = true
		mesh.CastShadow = material ~= Enum.Material.Neon
		-- Diputar setengah lingkaran supaya mata pedang menghadap arah tebasan.
		mesh.CFrame = CFrame.Angles(0, math.pi, 0) * CFrame.new(offset)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = mesh
		weld.Parent = mesh
		mesh.Parent = tool
	end

	local points = {}
	for pointName, height in { TrailBase = info.trail[1], TrailMid = info.trail[2], TrailTip = info.trail[3] } do
		local point = Instance.new("Attachment")
		point.Name = pointName
		point.Position = Vector3.new(0, height, 0)
		point.Parent = handle
		points[pointName] = point
	end
	local trail = Instance.new("Trail")
	trail.Name = "SlashTrail"
	trail.Attachment0 = points.TrailBase
	trail.Attachment1 = points.TrailTip
	trail.Enabled = false
	trail.Lifetime = info.trailTime
	trail.LightEmission = 0.6
	trail.FaceCamera = false
	trail.Color = ColorSequence.new(info.trailColor, info.trailEnd or Color3.fromRGB(196, 26, 34))
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.Parent = handle
	return handle
end

-- Mesh hasil impor file .glb di assets/. Posisi relatif ke titik genggam tangan kanan.
local function makeSword(info: any)
	local old = game:GetService("StarterPack"):FindFirstChild(info.name)
	if old then old:Destroy() end
	local tool = Instance.new("Tool")
	tool.Name = info.name
	tool.ToolTip = info.tip
	tool.CanBeDropped = false

	local handle = makeHandle(tool, info, "Handle")
	-- Senjata tangan kiri; dipindah ke LeftHand oleh modul Offhand saat Tool dipegang.
	if info.offhand then
		local off = makeHandle(tool, info.offhand, "OffHandle")
		off:SetAttribute("Grip", info.offhand.grip)
		local weld = Instance.new("Weld")
		weld.Name = "OffWeld"
		weld.Part0 = handle
		weld.Part1 = off
		weld.Parent = off
	end
	tool.Parent = game:GetService("StarterPack")
end

local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
makeSword({
	name = "Pedang", tip = "Cepat dan lincah", trail = { 1.4, 3, 5.3 }, trailTime = 0.16,
	trailColor = Color3.fromRGB(255, 235, 225),
	meshes = {
		{ "Blade", 102871828325914, Vector3.new(0, 3.12, -0.025), Color3.fromRGB(58, 60, 72), METAL },
		{ "Edge", 100796770578203, Vector3.new(0, 3.12, 0.285), Color3.fromRGB(200, 206, 218), METAL },
		{ "Glow", 123730137326826, Vector3.new(0, 1.5075, 0.0497), Color3.fromRGB(255, 30, 38), NEON },
		{ "Metal", 98336538610743, Vector3.new(0, 0.0588, 0), Color3.fromRGB(48, 43, 52), METAL },
		{ "Bone", 120391470583998, Vector3.new(0, 0.6571, 0), Color3.fromRGB(214, 203, 176), Enum.Material.SmoothPlastic },
		{ "Grip", 135703078140667, Vector3.new(0, -0.06, 0), Color3.fromRGB(88, 34, 34), Enum.Material.Leather },
	},
})
-- Bilah diperbesar dari mesh aslinya (tebal, panjang, lebar); pangkalnya tetap di pelindung tangan.
local BIG = Vector3.new(1.6, 1.3, 1.55)
local BASE = 0.72
local function big(height: number, edge: number): Vector3
	return Vector3.new(0, BASE + (height - BASE) * BIG.Y, edge * BIG.Z)
end
makeSword({
	name = "Pedang Raksasa", tip = "Lambat, berat, jangkauan jauh", trail = { 1.8, 5, 9 }, trailTime = 0.2,
	trailColor = Color3.fromRGB(230, 226, 232),
	meshes = {
		{ "Slab", 87225649979764, big(3.935, -0.0036), Color3.fromRGB(74, 74, 82), METAL, BIG },
		{ "SlabEdge", 138538766462952, big(3.935, 0.5345), Color3.fromRGB(170, 172, 180), METAL, BIG },
		{ "Ember", 112514151577221, big(2.6687, -0.0398), Color3.fromRGB(214, 40, 24), NEON, BIG },
		{ "Iron", 71008347726625, Vector3.new(0, -0.415, 0), Color3.fromRGB(44, 42, 46), METAL, Vector3.new(1.4, 1, 1.4) },
		{ "Wrap", 89771412748751, Vector3.new(-0.0355, -1.0229, 0.0319), Color3.fromRGB(150, 132, 108), Enum.Material.Fabric },
	},
})
makeSword({
	name = "Pedang Ksatria", tip = "Tipis, ringan, sangat cepat", trail = { 1.6, 3.4, 5.7 }, trailTime = 0.13,
	trailColor = Color3.fromRGB(236, 246, 255), trailEnd = Color3.fromRGB(70, 150, 255),
	meshes = {
		{ "KnightBlade", 101889084024290, Vector3.new(0, 3.185, 0), Color3.fromRGB(214, 224, 238), METAL },
		{ "KnightRune", 99844028485826, Vector3.new(0, 1.3635, 0), Color3.fromRGB(90, 190, 255), NEON },
		{ "KnightGuard", 81548641829502, Vector3.new(0, 0.07, 0), Color3.fromRGB(222, 184, 108), METAL },
		{ "KnightGrip", 72553097823421, Vector3.new(0, -0.1, 0), Color3.fromRGB(28, 44, 92), Enum.Material.Leather },
	},
})
makeSword({
	name = "Rapier", tip = "Anggar: tusukan kilat, jangkauan sempit", trail = { 3, 4.6, 6.2 }, trailTime = 0.1,
	trailColor = Color3.fromRGB(246, 238, 255), trailEnd = Color3.fromRGB(150, 78, 255),
	meshes = {
		{ "RapierBlade", 118136246570859, Vector3.new(0, 3.375, 0), Color3.fromRGB(226, 226, 240), METAL },
		{ "RapierGlow", 121100300106272, Vector3.new(-0.0014, 0.7498, 0.0283), Color3.fromRGB(178, 110, 255), NEON },
		{ "RapierGuard", 133906178724145, Vector3.new(0, -0.115, 0), Color3.fromRGB(156, 150, 176), METAL },
		{ "RapierGrip", 121689243229850, Vector3.new(0, -0.24, 0), Color3.fromRGB(34, 26, 48), Enum.Material.Leather },
	},
})
local DAGGER = {
	trail = { 0.8, 1.8, 3 }, trailTime = 0.12,
	trailColor = Color3.fromRGB(226, 255, 240), trailEnd = Color3.fromRGB(24, 214, 128),
	meshes = {
		{ "DaggerBlade", 120948286782396, Vector3.new(0, 1.735, 0.014), Color3.fromRGB(44, 52, 58), METAL },
		{ "DaggerEdge", 95152743775678, Vector3.new(0, 1.735, 0.1351), Color3.fromRGB(206, 222, 220), METAL },
		{ "DaggerGlow", 97652223490503, Vector3.new(0, 1.1981, 0), Color3.fromRGB(40, 240, 150), NEON },
		{ "DaggerMetal", 112680967176369, Vector3.new(0, -0.174, 0), Color3.fromRGB(70, 78, 84), METAL },
		{ "DaggerGrip", 123506134805239, Vector3.new(0, -0.14, 0), Color3.fromRGB(22, 34, 32), Enum.Material.Fabric },
	},
} :: any
local dagger = table.clone(DAGGER)
dagger.name, dagger.tip = "Double Dagger", "Assassin: menyelinap dan menyergap dari bayangan"
dagger.offhand = table.clone(DAGGER)
dagger.offhand.grip = CFrame.Angles(math.pi, 0, 0) -- tangan kiri menggenggam terbalik
makeSword(dagger)
makeSword({
	name = "Palu Petir", tip = "Berat, bermuatan petir, bisa dilempar", trail = { 1.2, 1.85, 2.5 }, trailTime = 0.16,
	trailColor = Color3.fromRGB(234, 250, 255), trailEnd = Color3.fromRGB(72, 184, 255),
	meshes = {
		{ "HammerHead", 103202364700963, Vector3.new(0, 1.85, 0), Color3.fromRGB(126, 134, 148), METAL },
		{ "HammerTrim", 76006977575715, Vector3.new(0, 0.92, 0), Color3.fromRGB(206, 158, 78), METAL },
		{ "HammerRune", 87980046449379, Vector3.new(-0.0038, 1.5565, 0), Color3.fromRGB(120, 214, 255), NEON },
		{ "HammerGrip", 132721089748402, Vector3.new(0, -0.0826, 0), Color3.fromRGB(78, 48, 32), Enum.Material.Leather },
	},
})

makeSword({
	name = "Tameng Besar", tip = "Perisai menara: menahan serangan lalu membalasnya", trail = { -2, 0.4, 2.4 }, trailTime = 0.14,
	trailColor = Color3.fromRGB(255, 242, 206), trailEnd = Color3.fromRGB(255, 176, 56),
	meshes = {
		{ "ShieldPlate", 78845697785221, Vector3.new(0, -0.175, 0.4158), Color3.fromRGB(92, 100, 116), METAL },
		{ "ShieldTrim", 89807397570546, Vector3.new(0, -0.255, 0.4776), Color3.fromRGB(214, 164, 74), METAL },
		{ "ShieldGlow", 81431137937889, Vector3.new(0, 0.2109, 0.628), Color3.fromRGB(255, 206, 96), NEON },
		{ "ShieldGrip", 115818132820817, Vector3.new(0, 0, 0.2604), Color3.fromRGB(70, 40, 30), Enum.Material.Leather },
	},
})

-- Berserker Armor (assets/armor/berserker_armor.glb): nama, mesh, posisi, bagian tubuh,
-- ukuran bagian tubuh acuan, berpasangan kiri-kanan, sisi kiri diputar.
local oldArmor = folder:FindFirstChild("BerserkerArmor_Parts")
if oldArmor then oldArmor:Destroy() end
local armor = Instance.new("Folder")
armor.Name = "BerserkerArmor_Parts"
for _, info in {
	{ "Foot", 74695771822604, Vector3.new(0, 0, -0.0302), "Foot", Vector3.new(0.84, 0.63, 1.24), true, false },
	{ "Shin", 114846208850901, Vector3.new(0, 0.141, -0.2416), "LowerLeg", Vector3.new(0.74, 1.08, 0.82), true, false },
	{ "Thigh", 88923525283825, Vector3.new(0, -0.025, 0), "UpperLeg", Vector3.new(0.76, 1.38, 0.77), true, false },
	{ "Pelvis", 135503730698487, Vector3.new(0, -0.3051, 0), "LowerTorso", Vector3.new(1.7, 0.57, 0.95), false, false },
	{ "Chest", 138285954869872, Vector3.new(0, 0.05, 0.0954), "UpperTorso", Vector3.new(1.82, 1.77, 1.11), false, false },
	{ "ChestGlow", 107894380504005, Vector3.new(0, 0.0654, -0.4822), "UpperTorso", Vector3.new(1.82, 1.77, 1.11), false, false },
	{ "Cape", 93020949792675, Vector3.new(-0.0594, -0.9276, 1.0191), "UpperTorso", Vector3.new(1.82, 1.77, 1.11), false, false },
	{ "Pauldron", 95995697065162, Vector3.new(0.3026, 0.3306, 0), "UpperArm", Vector3.new(0.57, 1.09, 0.78), true, true },
	{ "Gauntlet", 100244449761174, Vector3.new(0.2093, 0.1503, 0), "LowerArm", Vector3.new(0.63, 0.95, 0.62), true, true },
	{ "Hand", 121582694023200, Vector3.new(0.0125, -0.1811, 0), "Hand", Vector3.new(0.69, 1.1, 0.74), true, true },
	{ "Helm", 76227031287532, Vector3.new(0, 0.3649, -0.0037), "Head", Vector3.new(1.15, 1.14, 1.17), false, false },
	{ "Jaw", 108350539408338, Vector3.new(0, -0.5614, -0.3887), "Head", Vector3.new(1.15, 1.14, 1.17), false, false },
	{ "HelmGlow", 131937494001413, Vector3.new(0, 0.3929, -0.246), "Head", Vector3.new(1.15, 1.14, 1.17), false, false },
} do
	local name, id, offset, on, ref, paired, turn = table.unpack(info :: any)
	local mesh = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromAssetId(id), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	mesh.Name = name
	local glow = name:find("Glow") ~= nil
	mesh.Color = if glow then Color3.fromRGB(255, 40, 26) elseif name == "Cape" then Color3.fromRGB(84, 18, 24) else Color3.fromRGB(50, 47, 58)
	mesh.Material = if glow then NEON elseif name == "Cape" then Enum.Material.Fabric else METAL
	mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.Massless = false, false, false, true
	mesh.Anchored = true
	mesh:SetAttribute("Offset", offset)
	mesh:SetAttribute("On", on)
	mesh:SetAttribute("Ref", ref)
	mesh:SetAttribute("Paired", paired)
	mesh:SetAttribute("Turn", turn)
	mesh.Parent = armor
end
armor.Parent = folder

local oldZombie = workspace:FindFirstChild("Zombie Latihan")
if oldZombie then oldZombie:Destroy() end
local d = Instance.new("HumanoidDescription")
local skin = Color3.fromRGB(104, 134, 88)
d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
d.TorsoColor = Color3.fromRGB(66, 52, 50)
d.LeftLegColor, d.RightLegColor = Color3.fromRGB(44, 46, 58), Color3.fromRGB(44, 46, 58)
local zombie = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
zombie.Name = "Zombie Latihan"
local animate = zombie:FindFirstChild("Animate")
if animate then animate:Destroy() end
zombie.Humanoid.MaxHealth = 160
zombie.Humanoid.Health = 160
zombie.HumanoidRootPart.Anchored = true
local spawnPart = workspace:FindFirstChildOfClass("SpawnLocation")
local floor = if spawnPart then spawnPart.Position.Y - spawnPart.Size.Y / 2 else 0
local height = zombie.Humanoid.HipHeight + zombie.HumanoidRootPart.Size.Y / 2
zombie:PivotTo(CFrame.new(0, floor + height, -14) * CFrame.Angles(0, math.pi, 0))
CollectionService:AddTag(zombie, "DeadBattleZombie")
zombie.Parent = workspace
return "ok hip=" .. zombie.Humanoid.HipHeight .. " floor=" .. floor
