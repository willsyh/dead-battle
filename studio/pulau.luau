-- Dijalankan sekali di Studio (mode Edit), setelah lobby.luau: membangun map Pulau Badai (pulau,
-- laut, mercusuar, bangkai kapal) dan model hiunya. Aman dijalankan ulang; pulau lama diganti.
local CollectionService = game:GetService("CollectionService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("DeadBattle")
-- Disalin dulu supaya versi terbaru yang terbaca, bukan hasil require sebelumnya.
local Island = require(shared:WaitForChild("StormIsland"):Clone()) :: any

local M = Enum.Material
local rgb = Color3.fromRGB
local V = Vector3.new
local WOOD, WOOD_DARK = rgb(98, 78, 60), rgb(62, 48, 40)
local STONE, STONE_DARK = rgb(122, 124, 124), rgb(78, 82, 86)
local WHITE, RED, IRON = rgb(206, 204, 194), rgb(146, 44, 40), rgb(48, 50, 56)
local LAMP = rgb(255, 214, 140)
local origin = CFrame.new(Island.CENTER)
local random = Random.new(11)

local old = workspace:FindFirstChild(Island.ID)
if old then
	old:Destroy()
end
local island = Instance.new("Model")
island.Name = Island.ID
island.Parent = workspace

local function group(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = island
	return model
end

local function finish(part: BasePart, parent: Instance, name: string, cf: CFrame, color: Color3, material: Enum.Material)
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = origin * cf
	part.Color = color
	part.Material = material
	part.CastShadow = material ~= M.Neon
	part.Parent = parent
end

local function box(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Size = size
	finish(part, parent, name, cf, color, material)
	return part
end

-- Silinder tegak; `at` adalah pusat alasnya.
local function column(parent: Instance, name: string, radius: number, height: number, at: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = V(height, radius * 2, radius * 2)
	finish(part, parent, name, CFrame.new(at + V(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), color, material)
	return part
end

local function rod(parent: Instance, name: string, a: Vector3, b: Vector3, thick: number, color: Color3, material: Enum.Material): Part
	return box(parent, name, V(thick, thick, (b - a).Magnitude + thick * 0.4), CFrame.lookAt((a + b) / 2, b), color, material)
end

local function ghost(part: BasePart)
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
end

-- Titik di permukaan tanah pada arah dan jarak tertentu.
local function ground(angle: number, radius: number): Vector3
	local x, z = math.cos(angle) * radius, math.sin(angle) * radius
	return V(x, Island.height(x, z), z)
end

-- ===== Tanah dan laut =====
local terrain = workspace.Terrain
local HALF = Island.TILE * Island.TILES / 2
local center = Island.CENTER
terrain:FillBlock(CFrame.new(center + V(0, 18, 0)), V(HALF * 2, 100, HALF * 2), M.Air)
terrain:FillBlock(CFrame.new(center + V(0, Island.SEABED - 2, 0)), V(HALF * 2, 4, HALF * 2), M.Rock)
-- Karang mercusuar: di luar batas arena dan jalur hiu, supaya puncak pulau kosong untuk bertarung.
local REEF_ANGLE, REEF_TOP = 5.4, 28
local reef = V(math.cos(REEF_ANGLE), 0, math.sin(REEF_ANGLE)) * 165
-- Batu karang tinggi di kejauhan.
for i = 1, 9 do
	local angle = i / 9 * math.pi * 2 + random:NextNumber(-0.2, 0.2)
	if math.abs(angle - REEF_ANGLE) < 0.4 then
		continue
	end
	local at = center + V(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(185, 260)
	local wide, layers = random:NextNumber(12, 18), random:NextInteger(7, 11)
	for j = 0, layers do
		at += V(random:NextNumber(-1.6, 1.6), 0, random:NextNumber(-1.6, 1.6))
		terrain:FillBall(at + V(0, -20 + j * 5, 0), wide * (1 - j / layers * 0.55), M.Rock)
	end
end

local CELLS, LOW, LAYERS = 72, -24, 15
local solid, material, liquid = table.create(CELLS), table.create(CELLS), table.create(CELLS)
for i = 1, CELLS do
	solid[i], material[i], liquid[i] = table.create(LAYERS), table.create(LAYERS), table.create(LAYERS)
	for j = 1, LAYERS do
		solid[i][j], material[i][j], liquid[i][j] = table.create(CELLS, 0), table.create(CELLS, M.Air), table.create(CELLS, 0)
	end
	for k = 1, CELLS do
		local x, z = (i - 0.5 - CELLS / 2) * 4, (k - 0.5 - CELLS / 2) * 4
		local h = Island.height(x, z)
		local slope = math.abs(Island.height(x + 4, z) - h) + math.abs(Island.height(x, z + 4) - h)
		local kind = if h < 4.6 then M.Sand elseif slope > 3.6 then M.Rock elseif slope > 2.9 then M.Ground else M.Grass
		for j = 1, LAYERS do
			local fill = math.clamp((h - (LOW + (j - 1) * 4)) / 4, 0, 1)
			if fill <= 0 then
				break
			end
			solid[i][j][k], material[i][j][k] = fill, kind
		end
	end
end
local corner = center + V(-CELLS * 2, LOW, -CELLS * 2)
terrain:WriteVoxelChannels(Region3.new(corner, corner + V(CELLS, LAYERS, CELLS) * 4), 4, {
	SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid,
})
-- Setelah tanah pulau, karena penulisan di atas menimpa seluruh kotaknya.
for j = 0, 10 do
	local side = V(random:NextNumber(-3, 3), -22 + j * 4, random:NextNumber(-3, 3))
	terrain:FillBall(center + reef + side, 24 - j * 1.1, M.Rock)
end
terrain:FillBlock(CFrame.new(center + reef + V(0, REEF_TOP + 14, 0)), V(56, 28, 56), M.Air)
for x = 0, Island.TILES - 1 do
	for z = 0, Island.TILES - 1 do
		Island.fillTile(x, z, Island.SEABED, Island.LEVEL_START)
	end
end
terrain.WaterColor = rgb(18, 66, 78)
terrain.WaterTransparency = 0.25
terrain.WaterReflectance = 0.6
terrain.WaterWaveSize = 0.7
terrain.WaterWaveSpeed = 22

-- ===== Mercusuar di atas karang =====
local tower = group("Mercusuar")
origin = CFrame.lookAt(center + reef, center)
local base = REEF_TOP - 1
-- Fondasi menutup celah saat terrain di kejauhan digambar lebih kasar.
column(tower, "Fondasi", 9, 30, V(0, base - 29, 0), rgb(92, 88, 86), M.Rock)
column(tower, "Alas", 7.4, 2, V(0, base, 0), STONE_DARK, M.Slate)
column(tower, "Alas", 6.6, 1.4, V(0, base + 2, 0), STONE, M.Slate)
local y = base + 3.4
for i = 1, 7 do
	column(tower, "Badan", 5.4 - i * 0.28, 5, V(0, y, 0), if i % 2 == 1 then WHITE else RED, M.Concrete)
	column(tower, "Lis", 5.55 - i * 0.28, 0.4, V(0, y, 0), STONE_DARK, M.Slate)
	y += 5
end
for i = 1, 3 do
	local cf = CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, base + 4 + i * 8, -4.9 + i * 0.45)
	box(tower, "Kusen", V(2.2, 3.6, 0.8), cf, STONE_DARK, M.Slate)
	box(tower, "Jendela", V(1.4, 2.6, 1), cf, LAMP, M.Neon)
end
box(tower, "Kusen", V(4, 6.6, 1), CFrame.new(0, base + 6, -5.1), STONE_DARK, M.Slate)
box(tower, "Pintu", V(3, 5.6, 1.2), CFrame.new(0, base + 5.8, -5.1), WOOD_DARK, M.WoodPlanks)
column(tower, "Balkon", 5.4, 0.8, V(0, y, 0), IRON, M.Metal)
for i = 1, 14 do
	local cf = CFrame.Angles(0, i / 14 * math.pi * 2, 0)
	box(tower, "Pagar", V(0.2, 2.4, 0.2), cf * CFrame.new(0, y + 2, -5.1), IRON, M.Metal)
	box(tower, "Pagar", V(2.4, 0.2, 0.2), cf * CFrame.new(0, y + 3.1, -5.1), IRON, M.Metal)
	if i % 2 == 0 then
		box(tower, "Rangka", V(0.3, 5, 0.3), cf * CFrame.new(0, y + 3.3, -2.8), IRON, M.Metal)
	end
end
local glass = column(tower, "Kaca", 2.7, 5, V(0, y + 0.8, 0), rgb(255, 236, 196), M.Glass)
glass.Transparency = 0.7
column(tower, "Atap", 3.6, 0.8, V(0, y + 5.8, 0), IRON, M.Metal)
column(tower, "Atap", 2.6, 1.2, V(0, y + 6.6, 0), RED, M.Metal)
column(tower, "Atap", 1.3, 1.2, V(0, y + 7.8, 0), RED, M.Metal)
column(tower, "Penangkal", 0.15, 5, V(0, y + 9, 0), IRON, M.Metal)

-- Lampu berputar; StormClient yang memutarnya.
local lamp = box(tower, "Lampu", V(2, 2.4, 2), CFrame.new(0, y + 3.2, 0), LAMP, M.Neon)
CollectionService:AddTag(lamp, "LampuSuar")
local glow = Instance.new("PointLight")
glow.Color, glow.Range, glow.Brightness, glow.Shadows = LAMP, 46, 2.2, false
glow.Parent = lamp
for _, side in { 1, -1 } do
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	to.Position = V(0, -46, side * 215)
	from.Parent, to.Parent = lamp, lamp
	local ray = Instance.new("Beam")
	ray.Attachment0, ray.Attachment1 = from, to
	ray.Width0, ray.Width1 = 1.6, 36
	ray.FaceCamera = true
	ray.LightEmission = 0.9
	ray.Color = ColorSequence.new(LAMP)
	ray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.4, 0.82), NumberSequenceKeypoint.new(1, 1) })
	ray.Segments = 4
	ray.Parent = lamp
	local spot = Instance.new("SpotLight")
	spot.Face = if side == 1 then Enum.NormalId.Back else Enum.NormalId.Front
	spot.Angle, spot.Range, spot.Brightness, spot.Color, spot.Shadows = 34, 60, 3, LAMP, false
	spot.Parent = lamp
end

-- ===== Lentera, batu pelindung, dan pohon kelapa =====
origin = CFrame.new(center)
local props = group("Isi")
for i = 1, 5 do
	local at = ground(i / 5 * math.pi * 2 + 0.3, 18.5)
	box(props, "TiangLentera", V(0.5, 7, 0.5), CFrame.new(at + V(0, 3, 0)), WOOD_DARK, M.Wood)
	box(props, "Lengan", V(0.35, 0.35, 2), CFrame.lookAt(at + V(0, 6.2, 0), V(0, at.Y + 6.2, 0)) * CFrame.new(0, 0, 0.8), WOOD_DARK, M.Wood)
	local hang = CFrame.lookAt(at + V(0, 5.3, 0), V(0, at.Y + 5.3, 0)) * CFrame.new(0, 0, 1.6)
	local bulb = box(props, "Lentera", V(0.7, 0.9, 0.7), hang, LAMP, M.Neon)
	box(props, "TutupLentera", V(1, 0.25, 1), hang * CFrame.new(0, 0.55, 0), IRON, M.Metal)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = LAMP, 22, 1.4, false
	light.Parent = bulb
end
-- Reruntuhan benteng di antara teras dan puncak, dijauhkan dari cincin tempat mulai (44).
for i = 1, 8 do
	local angle = i / 8 * math.pi * 2 + random:NextNumber(-0.15, 0.15)
	local at = ground(angle, if i % 2 == 0 then 33 else 55)
	local facing = CFrame.lookAt(at, V(0, at.Y, 0))
	local tall = random:NextNumber(5, 9)
	box(props, "TembokRuntuh", V(8, tall, 2), facing * CFrame.new(0, tall / 2 - 1.6, 0), STONE, M.Cobblestone)
	box(props, "TembokRuntuh", V(3.4, tall * 0.55, 2.1), facing * CFrame.new(5.5, tall * 0.27 - 1.8, 0) * CFrame.Angles(0, 0, 0.1), STONE_DARK, M.Cobblestone)
	box(props, "Bongkah", V(2.4, 1.8, 2), facing * CFrame.new(-3, 0.3, -3) * CFrame.Angles(0.4, 0.8, 0.2), STONE, M.Cobblestone)
end
local function palm(at: Vector3, lean: Vector3, size: number)
	local previous = at - V(0, 1.5, 0)
	for i = 1, 6 do
		local following = previous + (V(0, 3, 0) + lean * (0.35 + i * 0.16)) * size
		rod(props, "BatangKelapa", previous, following, (1.35 - i * 0.1) * size, rgb(112, 92, 72), M.Wood)
		previous = following
	end
	for i = 1, 9 do
		local turn = CFrame.new(previous) * CFrame.Angles(0, i / 9 * math.pi * 2, 0)
		local color = rgb(52 + i % 3 * 9, 86 + i % 3 * 9, 46)
		local tip = turn
		for j, info in { { 0.35, 2.9, 1.5 }, { -0.25, 2.9, 1.7 }, { -0.85, 2.6, 0.9 } } do
			local piece = turn.Rotation * CFrame.Angles(info[1], 0, 0)
			local leaf = box(props, "Daun", V(info[3], 0.16, info[2] + 0.3) * size, CFrame.new(tip.Position) * piece * CFrame.new(0, 0, -info[2] * size / 2), color, M.Grass)
			ghost(leaf)
			tip = CFrame.new(tip.Position) * piece * CFrame.new(0, 0, -info[2] * size)
		end
	end
	for i = 1, 3 do
		local nut = Instance.new("Part")
		nut.Shape = Enum.PartType.Ball
		nut.Size = V(1, 1, 1) * size
		finish(nut, props, "Kelapa", CFrame.new(previous + V(math.cos(i * 2.1), -0.6, math.sin(i * 2.1)) * 0.8 * size), rgb(86, 66, 44), M.Wood)
		ghost(nut)
	end
end
for i = 1, 13 do
	local angle = i / 13 * math.pi * 2 + random:NextNumber(-0.12, 0.12)
	local at = ground(angle, random:NextNumber(61, 71))
	-- Semua condong ke satu arah, seperti lama tertiup angin badai.
	palm(at, V(0.9, 0, 0.35) + V(math.cos(angle), 0, math.sin(angle)) * 0.4, random:NextNumber(0.9, 1.25))
end

-- ===== Bangkai kapal di pantai =====
local wreck = group("BangkaiKapal")
local shore = ground(0.75, 82)
local hull = CFrame.lookAt(shore + V(0, 1.4, 0), V(0, shore.Y + 5, 0)) * CFrame.Angles(0, 0.7, 0) * CFrame.Angles(0, 0, 0.32)
local function at(x: number, up: number, z: number): Vector3
	return (hull * CFrame.new(x, up, z)).Position
end
local function widthAt(z: number): number
	return 6.4 * math.sqrt(math.max(1 - (z / 21) ^ 2, 0.02))
end
rod(wreck, "Lunas", at(0, -1.4, -20), at(0, -1.4, 20), 1.2, WOOD_DARK, M.Wood)
rod(wreck, "Haluan", at(0, -1.4, -20), at(0, 9, -25), 1.1, WOOD_DARK, M.Wood)
for i = -5, 5 do
	local z = i * 3.6
	local w = widthAt(z)
	for _, side in { -1, 1 } do
		-- Sisi kanan patah lebih pendek daripada kiri.
		local tall = if side == 1 and i > -1 then 3.4 + (i * 7 % 3) else 8
		rod(wreck, "Gading", at(0, -1.2, z), at(side * w * 0.8, 1, z), 0.7, WOOD_DARK, M.Wood)
		rod(wreck, "Gading", at(side * w * 0.8, 1, z), at(side * w, tall, z), 0.7, WOOD_DARK, M.Wood)
	end
end
for i = -5, 4 do
	local z1, z2 = i * 3.6, (i + 1) * 3.6
	for _, side in { -1, 1 } do
		for row = 0, 4 do
			if (side == -1 or i < -1 or row < 2) and (i * 5 + row * 3 + side) % 7 ~= 0 then
				local up = 0.8 + row * 1.5
				local a, b = at(side * widthAt(z1) * (0.84 + row * 0.04), up, z1), at(side * widthAt(z2) * (0.84 + row * 0.04), up, z2)
				box(wreck, "Papan", V(0.35, 1.36, (b - a).Magnitude + 0.3), CFrame.lookAt((a + b) / 2, b, hull.UpVector), if row % 2 == 0 then WOOD else rgb(84, 68, 54), M.WoodPlanks)
			end
		end
	end
	if i < 1 then
		local w = widthAt((z1 + z2) / 2)
		box(wreck, "Geladak", V(w * 1.7, 0.4, 3.5), hull * CFrame.new(0, 4.4, (z1 + z2) / 2), WOOD, M.WoodPlanks)
	end
end
rod(wreck, "Tiang", at(0, -1, -5), at(1.5, 25, -7), 1.1, WOOD, M.Wood)
rod(wreck, "PalangLayar", at(-8, 17, -6), at(10, 19.5, -6), 0.6, WOOD_DARK, M.Wood)
for i = 0, 4 do
	local tall = 9 - (i * 3 % 5)
	local sail = box(wreck, "Layar", V(2.5, tall, 0.12), hull * CFrame.new(-5.2 + i * 2.6, 18 + i * 0.35 - tall / 2, -6.5) * CFrame.Angles(0.1 * (i % 2), 0, 0.1), rgb(174, 168, 150), M.Fabric)
	ghost(sail)
end
rod(wreck, "TiangPatah", at(9, 0, 8), at(20, 1.5, 24), 1, WOOD, M.Wood)

-- ===== Dermaga rusak =====
local dock = group("Dermaga")
local heading = CFrame.Angles(0, -math.pi * 1.25, 0)
for i = 0, 13 do
	local out = 74 + i * 2.6
	if i % 6 ~= 4 then
		box(dock, "Papan", V(2.3, 0.4, 7), heading * CFrame.new(out, 5.2 - i * 0.08, 0) * CFrame.Angles(0, (i * 3 % 5 - 2) * 0.03, 0), WOOD, M.WoodPlanks)
	end
	if i % 3 == 0 then
		for _, side in { -1, 1 } do
			local post = heading * CFrame.new(out, 0, side * 3)
			column(dock, "Tiang", 0.55, 32, post.Position + V(0, -25, 0), WOOD_DARK, M.Wood)
		end
	end
end

-- ===== Model hiu =====
local previous = shared:FindFirstChild("StormParts")
if previous then
	previous:Destroy()
end
local parts = Instance.new("Folder")
parts.Name = "StormParts"
local shark = Instance.new("Model")
shark.Name = "Hiu"
local SCALE = 3
for _, info in {
	{ "Badan", 75833347430458, 90393338958928, V(0, 0, 0) },
	{ "PangkalEkor", 73052640694744, 118825846738440, V(0.003, 0.092, 1.77) },
} do
	local name, mesh, texture, offset = table.unpack(info :: any)
	local part = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromAssetId(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	part.Name = name
	part.TextureID = "rbxassetid://" .. texture
	part.Size *= SCALE
	part.CFrame = CFrame.new(offset * SCALE)
	part.Anchored = true
	ghost(part)
	part.Parent = shark
	if name == "Badan" then
		shark.PrimaryPart = part
	end
end
shark.Parent = parts
parts.Parent = shared

return `ok pulau={#island:GetDescendants()} ukuran hiu={(shark.PrimaryPart :: BasePart).Size}`
