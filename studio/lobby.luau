-- Dijalankan sekali di Studio (mode Edit), setelah build.luau: membangun lobby kerajaan, arena,
-- pegunungan di sekelilingnya, dan pencahayaan sore. Aman dijalankan ulang; peta lama diganti.
-- Seluruh terrain dikosongkan, jadi jalankan studio/pulau.luau lagi sesudahnya.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local StarterPack = game:GetService("StarterPack")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("DeadBattle")
-- Disalin dulu supaya daftar map terbaru yang terbaca, bukan hasil require sebelumnya.
local configCopy = shared:WaitForChild("MatchConfig"):Clone()
local Match = require(configCopy) :: any

local M = Enum.Material
local rgb = Color3.fromRGB
local V = Vector3.new
local STONE, STONE_LIGHT, STONE_DARK = rgb(142, 134, 122), rgb(172, 163, 147), rgb(92, 88, 88)
local ROOF = rgb(50, 62, 88)
local CRIMSON, GOLD = rgb(134, 24, 32), rgb(212, 164, 82)
local WOOD, WOOD_DARK, PLASTER = rgb(112, 78, 50), rgb(66, 45, 32), rgb(214, 200, 172)
local IRON = rgb(46, 44, 48)
local FIRE, WINDOW = rgb(255, 150, 62), rgb(255, 190, 104)

-- Semua posisi di bawah relatif terhadap titik ini. -Z = utara, arah istana.
local LOBBY = CFrame.new(0, 0, 600)
local ARENA = CFrame.new(0, 0, 0)
local ARENA_RADIUS = 60
local FLOOR = 1
local origin = LOBBY
local random = Random.new(7)

for _, name in { "Lobby", "Arena", "Alam" } do
	local old = workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
local function group(name: string, parent: Instance?): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent or workspace
	return model
end

-- ===== Alat bantu bentuk =====
local function finish(part: BasePart, parent: Instance, name: string, cf: CFrame, color: Color3, material: Enum.Material)
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = origin * cf
	part.Color = color
	part.Material = material
	if material == M.Neon then
		part.CastShadow = false
	end
	part.Parent = parent
end

local function box(parent: Instance, name: string, size: Vector3, at: Vector3 | CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Size = size
	finish(part, parent, name, if typeof(at) == "CFrame" then at else CFrame.new(at), color, material)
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

local function ball(parent: Instance, name: string, diameter: number, at: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = V(diameter, diameter, diameter)
	finish(part, parent, name, CFrame.new(at), color, material)
	return part
end

-- Segitiga setebal `thickness` dari dua WedgePart.
local function triangle(parent: Instance, name: string, a: Vector3, b: Vector3, c: Vector3, thickness: number, color: Color3, material: Enum.Material)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	for i, info in { { ab, right, back }, { ac, -right, -back } } do
		local width = math.abs(info[1]:Dot(back))
		if width > 0.02 then
			local wedge = Instance.new("WedgePart")
			wedge.Size = V(thickness, height, width)
			finish(wedge, parent, name, CFrame.fromMatrix((a + (if i == 1 then b else c)) / 2, info[2], up, info[3]), color, material)
		end
	end
end

local function spire(parent: Instance, at: Vector3, radius: number, height: number)
	local top = at + V(0, height, 0)
	for i = 0, 7 do
		local a, b = i * math.pi / 4, (i + 1) * math.pi / 4
		triangle(parent, "Atap", at + V(math.cos(a), 0, math.sin(a)) * radius, at + V(math.cos(b), 0, math.sin(b)) * radius, top, 0.8, ROOF, M.Slate)
	end
	column(parent, "AlasAtap", radius * 0.97, 1, at - V(0, 0.6, 0), WOOD_DARK, M.Wood)
	column(parent, "Tiang", 0.25, 7, top - V(0, 1, 0), GOLD, M.Metal)
	ball(parent, "Puncak", 1.6, top + V(0, 0.6, 0), GOLD, M.Metal)
	triangle(parent, "Panji", top + V(0, 5.8, 0), top + V(0, 2.8, 0), top + V(6, 4.3, 0), 0.15, CRIMSON, M.Fabric)
end

local function ring(parent: Instance, name: string, center: Vector3, radius: number, count: number, size: Vector3, color: Color3, material: Enum.Material)
	for i = 1, count do
		local angle = (i - 0.5) / count * math.pi * 2
		box(parent, name, size, CFrame.new(center) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius), color, material)
	end
end

-- Api mengikuti sumbu atas part-nya, sedangkan silinder rebah, jadi dipakai part tegak tersendiri.
local function flames(base: BasePart, size: number)
	local part = Instance.new("Part")
	part.Name = "Nyala"
	part.Size = V(0.6, 0.2, 0.6)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CFrame = CFrame.new(base.Position)
	part.Parent = base.Parent
	local fire = Instance.new("Fire")
	fire.Size = size
	fire.Heat = size * 1.3
	fire.Color = rgb(255, 156, 66)
	fire.SecondaryColor = rgb(170, 48, 20)
	fire.Parent = part
end

local function light(part: BasePart, range: number, brightness: number, color: Color3?)
	local glow = Instance.new("PointLight")
	glow.Range = range
	glow.Brightness = brightness
	glow.Color = color or FIRE
	glow.Shadows = false
	glow.Parent = part
end

-- Obor dinding; `out` menunjuk menjauhi dinding.
local function torch(parent: Instance, at: Vector3, out: Vector3)
	box(parent, "Dudukan", V(0.9, 1.6, 0.4), CFrame.lookAt(at, at + out), IRON, M.Metal)
	local tip = at + out * 1.7 + V(0, 1.6, 0)
	local base = at + out * 0.3 - V(0, 0.4, 0)
	box(parent, "Obor", V(0.4, 0.4, (tip - base).Magnitude), CFrame.lookAt((tip + base) / 2, tip), WOOD_DARK, M.Wood)
	local bowl = column(parent, "Api", 0.55, 0.7, tip - V(0, 0.2, 0), IRON, M.Metal)
	flames(bowl, 4)
	light(bowl, 26, 1.5)
end

local function brazier(parent: Instance, at: Vector3)
	column(parent, "Kaki", 0.5, 3, at, IRON, M.Metal)
	column(parent, "KakiAlas", 1.3, 0.4, at, IRON, M.Metal)
	column(parent, "Mangkuk", 1.7, 1, at + V(0, 3, 0), IRON, M.Metal)
	local coal = column(parent, "Bara", 1.4, 0.3, at + V(0, 3.85, 0), FIRE, M.Neon)
	flames(coal, 7)
	light(coal, 32, 1.8)
end

-- Panji kerajaan dengan lambang pedang. `cf` = tepi atas tengah, menghadap LookVector-nya.
local function banner(parent: Instance, cf: CFrame, width: number, height: number)
	local model = group("Panji", parent)
	local previous = origin
	origin = previous * cf
	local body = height - width * 0.45
	local pole = box(model, "Palang", V(width + 1.4, 0.45, 0.45), V(0, 0, 0), WOOD_DARK, M.Wood)
	box(model, "Kain", V(width, body, 0.16), V(0, -body / 2, 0), CRIMSON, M.Fabric)
	triangle(model, "Ujung", V(-width / 2, -body, 0), V(width / 2, -body, 0), V(0, -height, 0), 0.16, CRIMSON, M.Fabric)
	for _, side in { -1, 1 } do
		box(model, "Tepi", V(0.28, body, 0.24), V(side * (width / 2 - 0.3), -body / 2, 0), GOLD, M.Fabric)
	end
	local s = width / 7
	local middle = -body * 0.5
	box(model, "Bilah", V(0.7 * s, 6 * s, 0.3), V(0, middle - 0.8 * s, 0), GOLD, M.Metal)
	triangle(model, "Mata", V(-0.35 * s, middle - 3.8 * s, 0), V(0.35 * s, middle - 3.8 * s, 0), V(0, middle - 4.8 * s, 0), 0.3, GOLD, M.Metal)
	box(model, "Pelindung", V(3.2 * s, 0.6 * s, 0.34), V(0, middle + 2.2 * s, 0), GOLD, M.Metal)
	box(model, "Gagang", V(0.5 * s, 1.8 * s, 0.32), V(0, middle + 3.2 * s, 0), GOLD, M.Metal)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanTouch = false
		end
	end
	model.PrimaryPart = pole
	CollectionService:AddTag(model, "LobbyBanner")
	origin = previous
end

local function crenels(parent: Instance, from: Vector3, to: Vector3, y: number)
	local span = to - from
	local count = math.floor(span.Magnitude / 6)
	local facing = CFrame.lookAt(Vector3.zero, span)
	for i = 1, count do
		box(parent, "Gerigi", V(1.6, 3, 3.4), CFrame.new(from + span * ((i - 0.5) / count) + V(0, y + 1.5, 0)) * facing, STONE, M.Brick)
	end
end

local function tower(parent: Instance, at: Vector3, radius: number, height: number, roof: number)
	column(parent, "Menara", radius, height, at, STONE, M.Brick)
	column(parent, "Kaki", radius + 1.2, 4, at, STONE_DARK, M.Slate)
	column(parent, "Pinggang", radius + 0.5, 1.2, at + V(0, height * 0.6, 0), STONE_LIGHT, M.Slate)
	column(parent, "Kepala", radius + 1.6, 4, at + V(0, height - 4, 0), STONE_LIGHT, M.Brick)
	ring(parent, "Gerigi", at + V(0, height + 1.4, 0), radius + 0.8, 10, V(3, 2.8, 1.6), STONE, M.Brick)
	column(parent, "Loteng", radius - 1.5, 6, at + V(0, height, 0), STONE, M.Brick)
	spire(parent, at + V(0, height + 6, 0), radius + 1.6, roof)
	-- Jendela sempit yang menyala, menghadap ke halaman.
	local inward = -(at * V(1, 0, 1)).Unit
	for i, y in { height * 0.42, height * 0.78 } do
		local side = CFrame.lookAt(at + V(0, y, 0), at + V(0, y, 0) + inward) * CFrame.Angles(0, if i == 1 then 0.35 else -0.25, 0)
		box(parent, "Kusen", V(3, 6.2, 1), side * CFrame.new(0, 0, -radius), STONE_DARK, M.Slate)
		box(parent, "Jendela", V(1.7, 4.8, 1.2), side * CFrame.new(0, 0, -radius), WINDOW, M.Neon)
	end
end

local function label(part: BasePart, face: Enum.NormalId, text: string, color: Color3): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = part
	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "Teks"
	textLabel.Size = UDim2.fromScale(0.94, 0.86)
	textLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	textLabel.Position = UDim2.fromScale(0.5, 0.5)
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.GrenzeGotisch
	textLabel.TextScaled = true
	textLabel.TextColor3 = color
	textLabel.Text = text
	textLabel.Parent = gui
	return textLabel
end

-- Salinan mesh senjata sebagai pajangan. `cf` = titik genggam, bilah searah +Y.
local function weaponProp(parent: Instance, toolName: string, cf: CFrame, scale: number)
	local tool = StarterPack:FindFirstChild(toolName)
	if not tool then
		return
	end
	local model = group(toolName, parent)
	local grip = (tool:FindFirstChild("Handle") :: BasePart).CFrame
	for _, mesh in tool:GetChildren() do
		-- Mesh senjata tangan kiri (setelah OffHandle) menumpuk di titik yang sama, jadi cukup satu.
		if mesh:IsA("MeshPart") and not model:FindFirstChild(mesh.Name) then
			local copy = mesh:Clone()
			for _, child in copy:GetChildren() do
				child:Destroy()
			end
			local offset = grip:ToObjectSpace(mesh.CFrame)
			copy.Size = mesh.Size * scale
			copy.Anchored = true
			copy.CanTouch = false
			copy.CastShadow = true
			copy.CFrame = origin * cf * (CFrame.new(offset.Position * scale) * offset.Rotation)
			copy.Parent = model
		end
	end
end

-- Pohon rindang di dalam halaman.
local function tree(parent: Instance, at: Vector3, size: number)
	column(parent, "Batang", 0.8 * size, 8 * size, at, WOOD_DARK, M.Wood)
	for i, info in { { 0, 10, 0, 9 }, { 2.6, 8.4, 1.4, 6.5 }, { -2.4, 8.8, -1.6, 6.8 }, { 0.6, 8.2, -2.8, 6 } } do
		local leaf = ball(parent, "Daun", info[4] * size, at + V(info[1], info[2], info[3]) * size, rgb(74 + i * 7, 96 + i * 5, 44), M.LeafyGrass)
		leaf.CanCollide = false
	end
end

-- ===== Halaman istana =====
local lobby = group("Lobby")
local ground = group("Lantai", lobby)
box(ground, "Halaman", V(170, 2, 216), V(0, 0, 0), rgb(112, 106, 98), M.Cobblestone)
box(ground, "JalanRaja", V(18, 0.3, 52), V(0, FLOOR, 70), STONE_LIGHT, M.Slate)
box(ground, "JalanRaja", V(18, 0.3, 40), V(0, FLOOR, -28), STONE_LIGHT, M.Slate)
box(ground, "JalanLatihan", V(26, 0.28, 10), V(-30, FLOOR, 10), STONE_LIGHT, M.Slate)
box(ground, "JalanKedai", V(26, 0.28, 10), V(32, FLOOR, 10), STONE_LIGHT, M.Slate)
column(ground, "PelataranAir", 24, 0.32, V(0, FLOOR - 0.16, 10), STONE_LIGHT, M.Slate)
for _, side in { -1, 1 } do
	box(ground, "TepiJalan", V(0.8, 0.5, 48), V(side * 9.4, FLOOR, 60), STONE_DARK, M.Slate)
	box(ground, "TepiJalan", V(0.8, 0.5, 32), V(side * 9.4, FLOOR, -30), STONE_DARK, M.Slate)
end

local walls = group("Tembok", lobby)
local HEIGHT = 26
for _, side in { -1, 1 } do
	local x = side * 84
	box(walls, "Tembok", V(8, HEIGHT, 208), V(x, HEIGHT / 2, 0), STONE, M.Brick)
	box(walls, "Kaki", V(9.6, 4, 208), V(x, 2, 0), STONE_DARK, M.Slate)
	box(walls, "Lis", V(9, 1.2, 208), V(x, HEIGHT - 3, 0), STONE_LIGHT, M.Slate)
	crenels(walls, V(x - side * 3.4, 0, -92), V(x - side * 3.4, 0, 92), HEIGHT)
	crenels(walls, V(x + side * 3.4, 0, -92), V(x + side * 3.4, 0, 92), HEIGHT)
	for _, z in { -66, -34, 0, 34, 66 } do
		-- Tembok barat bagian tengah dipakai rak senjata.
		if side == -1 and (z == 0 or z == 34) then
			torch(walls, V(-79.4, 13, if z == 0 then -21 else 41), V(1, 0, 0))
			continue
		end
		box(walls, "Penopang", V(3, HEIGHT - 4, 5), V(x - side * 5, HEIGHT / 2 - 2, z), STONE_LIGHT, M.Brick)
		torch(walls, V(x - side * 6.6, 11, z), V(-side, 0, 0))
	end
	for _, z in { -50, 50 } do
		banner(walls, CFrame.lookAt(V(x - side * 4.6, 21, z), V(0, 21, z)), 6, 13)
	end
	-- Tembok utara di kiri-kanan istana, tembok selatan di kiri-kanan gerbang.
	box(walls, "Tembok", V(40, HEIGHT, 8), V(side * 62, HEIGHT / 2, -104), STONE, M.Brick)
	crenels(walls, V(side * 50, 0, -100.8), V(side * 74, 0, -100.8), HEIGHT)
	box(walls, "Tembok", V(66, HEIGHT, 8), V(side * 50, HEIGHT / 2, 104), STONE, M.Brick)
	box(walls, "Kaki", V(66, 4, 9.6), V(side * 50, 2, 104), STONE_DARK, M.Slate)
	crenels(walls, V(side * 27, 0, 100.8), V(side * 74, 0, 100.8), HEIGHT)
	banner(walls, CFrame.lookAt(V(side * 40, 21, 99.4), V(side * 40, 21, 0)), 6, 13)
	torch(walls, V(side * 50, 11, 100), V(0, 0, -1))
	torch(walls, V(side * 30, 11, 100), V(0, 0, -1))
	tower(walls, V(side * 84, 0, 104), 12, 40, 24)
	tower(walls, V(side * 84, 0, -104), 12, 44, 26)
end
task.wait()

-- Gerbang masuk di selatan, di belakang tempat pemain muncul. Jeruji besinya tertutup.
local gatehouse = group("GerbangMasuk", lobby)
for _, side in { -1, 1 } do
	tower(gatehouse, V(side * 17, 0, 104), 8, 36, 20)
end
box(gatehouse, "Atas", V(24, 14, 10), V(0, 25, 104), STONE, M.Brick)
crenels(gatehouse, V(-9, 0, 99.6), V(9, 0, 99.6), 32)
box(gatehouse, "Lorong", V(20, 20, 2), V(0, 9, 108), rgb(20, 18, 22), M.Slate)
for i = -4, 4 do
	box(gatehouse, "Jeruji", V(0.6, 18, 0.6), V(i * 2, 9, 102), IRON, M.Metal)
end
for y = 3, 17, 3.5 do
	box(gatehouse, "Jeruji", V(18, 0.6, 0.6), V(0, y, 102), IRON, M.Metal)
end
banner(gatehouse, CFrame.lookAt(V(0, 31, 98.6), V(0, 31, 0)), 7, 11)
task.wait()

-- ===== Istana dan Gerbang Perang =====
local keep = group("Istana", lobby)
box(keep, "Badan", V(76, 58, 32), V(0, 29, -124), STONE, M.Brick)
-- Dinding depan mengelilingi lubang gerbang selebar 18 dan setinggi 30.
for _, side in { -1, 1 } do
	box(keep, "Depan", V(29, 58, 8), V(side * 23.5, 29, -104), STONE, M.Brick)
	-- Lengkung runcing: sudut atas lubang diisi segitiga, lalu diberi bingkai batu.
	local points = { V(side * 9, 20, 0), V(side * 6.8, 26, 0), V(0, 32, 0) }
	local corner = V(side * 9, 32, 0)
	for i = 1, 2 do
		triangle(keep, "Lengkung", corner + V(0, 0, -104), points[i] + V(0, 0, -104), points[i + 1] + V(0, 0, -104), 8, STONE, M.Brick)
		local a, b = points[i] + V(0, 0, -99.6), points[i + 1] + V(0, 0, -99.6)
		box(keep, "Bingkai", V(1.8, 2.2, (b - a).Magnitude + 1), CFrame.lookAt((a + b) / 2, b), GOLD, M.Metal)
	end
	box(keep, "Tiang", V(3, 16, 3), V(side * 10, 12.5, -99.4), STONE_LIGHT, M.Marble)
	box(keep, "Tiang", V(4, 1.6, 4), V(side * 10, 20.4, -99.4), GOLD, M.Metal)
	banner(keep, CFrame.lookAt(V(side * 20, 42, -99.4), V(side * 20, 42, 0)), 9, 26)
	tower(keep, V(side * 42, 0, -106), 11, 74, 34)
end
box(keep, "Atas", V(18, 26, 8), V(0, 45, -104), STONE, M.Brick)
box(keep, "Lis", V(62, 1.6, 9.4), V(0, 57, -104), STONE_LIGHT, M.Slate)
crenels(keep, V(-31, 0, -100.4), V(31, 0, -100.4), 58)
tower(keep, V(0, 40, -126), 14, 58, 42)
-- Jendela mawar.
for i, info in { { 6.4, 0.6, GOLD, M.Metal }, { 5.6, 0.9, rgb(196, 52, 44), M.Neon }, { 2.2, 1.2, WINDOW, M.Neon } } do
	local disc = Instance.new("Part")
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = V(info[2] :: number, info[1] :: number * 2, info[1] :: number * 2)
	finish(disc, keep, "Mawar" .. i, CFrame.new(0, 47, -100) * CFrame.Angles(0, math.pi / 2, 0), info[3] :: Color3, info[4] :: Enum.Material)
end
for i = 0, 5 do
	box(keep, "Ruji", V(0.5, 11.6, 0.4), CFrame.new(0, 47, -99.4) * CFrame.Angles(0, 0, i * math.pi / 6), IRON, M.Metal)
end

-- ===== Bagian gerbang yang sama untuk setiap map =====
local EMBER = rgb(255, 74, 48)
local ASLEEP = rgb(92, 88, 92)

-- Papan nama map dan statusnya. `at` = pusat papan, menghadap +Z.
local function mapBoard(parent: Instance, map: any, at: Vector3, width: number, height: number)
	local plaque = box(parent, "Papan", V(width, height, 0.8), at, WOOD_DARK, M.Wood)
	box(parent, "BingkaiPapan", V(width + 1, height + 1, 0.6), at - V(0, 0, 0.2), GOLD, M.Metal)
	local title = label(plaque, Enum.NormalId.Back, map.name, if map.center then rgb(255, 222, 150) else rgb(176, 166, 150))
	title.Size = UDim2.fromScale(0.94, 0.56)
	title.Position = UDim2.fromScale(0.5, 0.32)
	local status = title:Clone()
	status.Name = "Status"
	status.Font = Enum.Font.Merriweather
	status.Text = if map.center then "Masuki lingkaran untuk bertarung" else "Segera hadir"
	status.TextColor3 = if map.center then rgb(240, 226, 204) else rgb(176, 166, 150)
	status.Size = UDim2.fromScale(0.9, 0.28)
	status.Position = UDim2.fromScale(0.5, 0.79)
	status.Parent = title.Parent
	if map.center then
		status:SetAttribute("Map", map.id)
		CollectionService:AddTag(status, "MatchStatus")
	end
end

-- Hujan yang turun di mulut gerbang dan memercik di ambangnya.
local function gateRain(parent: Instance, at: Vector3, width: number, height: number)
	local function emitter(name: string, y: number, face: Enum.NormalId): ParticleEmitter
		local strip = box(parent, name, V(width - 1, 0.2, 1.6), at + V(0, y, 1), rgb(0, 0, 0), M.SmoothPlastic)
		strip.Transparency = 1
		strip.CanCollide, strip.CanQuery, strip.CanTouch, strip.CastShadow = false, false, false, false
		local drops = Instance.new("ParticleEmitter")
		drops.Color = ColorSequence.new(rgb(206, 236, 250))
		drops.LightEmission = 0.5
		drops.EmissionDirection = face
		drops.Parent = strip
		return drops
	end
	local rain = emitter("Hujan", height - 0.6, Enum.NormalId.Bottom)
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Size = NumberSequence.new(0.5)
	rain.Squash = NumberSequence.new(-2.4)
	rain.Transparency = NumberSequence.new(0.35)
	rain.Speed = NumberRange.new(34, 40)
	rain.Lifetime = NumberRange.new((height - 1) / 38)
	rain.Rate = 90
	local splash = emitter("Percik", 0.3, Enum.NormalId.Top)
	splash.Size = NumberSequence.new(0.22, 0)
	splash.Speed = NumberRange.new(3, 7)
	splash.SpreadAngle = Vector2.new(50, 50)
	splash.Acceleration = V(0, -34, 0)
	splash.Lifetime = NumberRange.new(0.25, 0.4)
	splash.Rate = 60
end

-- Isi gerbang. `at` = tengah bawah lubang. Gerbang yang belum dibuka ditutup jeruji besi.
local function mapVeil(parent: Instance, map: any, at: Vector3, width: number, height: number)
	local middle = at + V(0, height / 2, 0)
	box(parent, "Kegelapan", V(width, height, 1), middle - V(0, 0, 1.4), rgb(30, 6, 12), M.SmoothPlastic)
	if not map.center then
		for x = -width / 2 + 1, width / 2 - 1, 2 do
			box(parent, "Jeruji", V(0.6, height, 0.6), middle + V(x, 0, 0), IRON, M.Metal)
		end
		for y = 3, height - 2, 4 do
			box(parent, "Jeruji", V(width, 0.6, 0.6), at + V(0, y, 0), IRON, M.Metal)
		end
		return
	end
	local veil = box(parent, "Tabir", V(width, height, 0.6), middle, map.veil or rgb(112, 8, 16), M.Neon)
	veil.Transparency = 0.35
	light(veil, width * 2.4, 2.4, map.glow or rgb(255, 70, 52))
	local swirl = Instance.new("ParticleEmitter")
	swirl.Texture = "rbxasset://textures/particles/smoke_main.dds"
	swirl.Color = ColorSequence.new(map.glow or rgb(255, 120, 70), map.veil or rgb(120, 8, 18))
	swirl.LightEmission = 0.8
	swirl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(0.5, 5), NumberSequenceKeypoint.new(1, 0) })
	swirl.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
	swirl.Rate = 26
	swirl.Lifetime = NumberRange.new(1.6, 2.6)
	swirl.Speed = NumberRange.new(1, 3)
	swirl.RotSpeed = NumberRange.new(-90, 90)
	swirl.Rotation = NumberRange.new(0, 360)
	swirl.EmissionDirection = Enum.NormalId.Back
	swirl.Parent = veil
	if map.rain then
		gateRain(parent, at, width, height)
	end
end

-- Lingkaran tempat pemain berkumpul; ukurannya sekaligus menjadi batas yang dibaca server.
local function mapCircle(parent: Instance, map: any, at: Vector3, radius: number)
	column(parent, "LingkaranLuar", radius + 0.6, 0.14, at, if map.center then GOLD else IRON, M.Metal)
	local circle = column(parent, "Lingkaran", radius, 0.2, at, rgb(40, 30, 34), M.Slate)
	if map.center then
		circle:SetAttribute("Map", map.id)
		CollectionService:AddTag(circle, "ReadyCircle")
	end
	local k = radius / 13.8
	local function glyph(width: number, length: number, turn: number, x: number, z: number)
		local cf = CFrame.new(at + V(0, 0.22, 0)) * CFrame.Angles(0, turn, 0) * CFrame.new(x * k, 0, z * k)
		local part = box(parent, "Rune", V(width * k, 0.12, length * k), cf, if map.center then map.glow or EMBER else ASLEEP, if map.center then M.Neon else M.Slate)
		part.CanCollide = false
		if map.center then
			part:SetAttribute("Map", map.id)
			CollectionService:AddTag(part, "ReadyRune")
		end
	end
	for i = 1, 32 do
		glyph(2.42, 0.3, i / 32 * math.pi * 2, 0, -12.2)
	end
	for i = 0, 11 do
		glyph(0.35, if i % 3 == 0 then 2 else 1, i / 12 * math.pi * 2, 0, -10.9)
	end
	-- Dua pedang bersilang di tengah lingkaran.
	for _, turn in { -0.75, 0.75 } do
		glyph(0.9, 13, turn, 0, -1)
		glyph(3.6, 0.7, turn, 0, 5.2)
		glyph(0.6, 2.4, turn, 0, 6.8)
	end
end

-- Gerbang utama di muka istana.
local portal = group("GerbangUtama", lobby)
mapBoard(portal, Match.MAPS[1], V(0, 36.4, -99.6), 22, 5.4)
mapVeil(portal, Match.MAPS[1], V(0, 2, -106), 18, 30)

-- Gerbang batu yang berdiri sendiri di kiri dan kanan panggung.
for i, x in { -47, 47 } do
	local map = Match.MAPS[i + 1]
	if not map then
		break
	end
	local gate = group("Gerbang" .. map.id, lobby)
	local z = -88
	for _, side in { -1, 1 } do
		box(gate, "Tiang", V(4, 17, 5), V(x + side * 8, 9.5, z), STONE, M.Brick)
		box(gate, "Kaki", V(5, 3, 6), V(x + side * 8, 2.5, z), STONE_DARK, M.Slate)
		box(gate, "Kepala", V(5, 1.4, 6), V(x + side * 8, 18, z), STONE_LIGHT, M.Slate)
		triangle(gate, "Sudut", V(x + side * 6, 18, z), V(x + side * 6, 13, z), V(x, 18, z), 4, STONE, M.Brick)
		ball(gate, "Puncak", 2.4, V(x + side * 8, 25.6, z), GOLD, M.Metal)
		torch(gate, V(x + side * 8, 9, z + 2.6), V(0, 0, 1))
	end
	box(gate, "Atas", V(20, 6.4, 5), V(x, 21.4, z), STONE, M.Brick)
	crenels(gate, V(x - 6, 0, z), V(x + 6, 0, z), 24.6)
	mapBoard(gate, map, V(x, 21.4, z + 2.9), 14, 4)
	mapVeil(gate, map, V(x, 1, z), 12, 17)
	mapCircle(gate, map, V(x, FLOOR, z + 13), 8)
end

-- Panggung di depan gerbang: di sinilah pemain berkumpul untuk ikut bertarung.
local dais = group("Panggung", lobby)
box(dais, "Panggung", V(62, 4, 46), V(0, 3, -77), STONE_LIGHT, M.Slate)
box(dais, "LisPanggung", V(63, 0.7, 47), V(0, 4.4, -77), STONE_DARK, M.Slate)
for i = 1, 5 do
	box(dais, "Tangga", V(30, 0.8 * i, 2.2), V(0, FLOOR + 0.4 * i, -54 + (5 - i) * 2 + 1), STONE_LIGHT, M.Slate)
end
box(dais, "KarpetPanggung", V(10, 0.12, 9), V(0, 5.04, -58.5), CRIMSON, M.Fabric)
for _, side in { -1, 1 } do
	for x = 17, 29, 3 do
		column(dais, "Pagar", 0.5, 2.6, V(side * x, 5, -55), STONE_LIGHT, M.Marble)
	end
	box(dais, "PaguPagar", V(15, 0.7, 1.6), V(side * 23.3, 7.9, -55), STONE_LIGHT, M.Marble)
	brazier(dais, V(side * 19, 5, -94))
	brazier(dais, V(side * 17.5, FLOOR, -41))
end
mapCircle(dais, Match.MAPS[1], V(0, 5, -77), 13.8)
task.wait()

-- ===== Patung penjaga berzirah, memakai mesh Berserker Armor dan Pedang Raksasa =====
local function statue(parent: Instance, at: Vector3, yaw: number, scale: number)
	local model = group("PatungPenjaga", parent)
	box(model, "Alas", V(9, 1.6, 9), at + V(0, 0.8, 0), STONE_DARK, M.Slate)
	box(model, "Alas", V(7, 4, 7), at + V(0, 3.6, 0), STONE_LIGHT, M.Marble)
	box(model, "Alas", V(8, 0.8, 8), at + V(0, 6, 0), STONE_DARK, M.Slate)
	local rig = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	for _, part in rig:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	rig:PivotTo(CFrame.new(0, 500, 0))
	rig.Parent = workspace
	task.wait(0.1)
	-- Kedua tangan bertumpu pada pedang yang ditancapkan di depan kaki.
	for _, side in { "Right", "Left" } do
		local inward = if side == "Right" then 1 else -1
		for _, info in {
			{ "UpperArm", side .. "ShoulderRigAttachment", CFrame.Angles(0, math.rad(34 * inward), 0) * CFrame.Angles(math.rad(38), 0, 0), { "UpperArm", "LowerArm", "Hand" } },
			{ "LowerArm", side .. "ElbowRigAttachment", CFrame.Angles(math.rad(34), 0, 0), { "LowerArm", "Hand" } },
		} :: { any } do
			local limb = rig:FindFirstChild(side .. info[1]) :: BasePart
			local pivot = limb.CFrame * (limb:FindFirstChild(info[2]) :: Attachment).CFrame
			for _, name in info[4] do
				local part = rig:FindFirstChild(side .. name) :: BasePart
				part.CFrame = pivot * info[3] * pivot:ToObjectSpace(part.CFrame)
			end
		end
	end
	local rootPart = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	local feet = rootPart.CFrame * CFrame.new(0, -(humanoid.HipHeight + rootPart.Size.Y / 2), 0)
	local place = CFrame.new(at + V(0, 6.4, 0)) * CFrame.Angles(0, yaw, 0)
	local function carve(template: BasePart, cf: CFrame, size: Vector3)
		local copy = template:Clone()
		for _, child in copy:GetChildren() do
			if not child:IsA("SpecialMesh") then
				child:Destroy()
			end
		end
		local offset = feet:ToObjectSpace(cf)
		copy.Name = "Batu"
		copy.Size = size * scale
		copy.Anchored = true
		copy.CanTouch = false
		copy.Material = if template.Material == M.Neon then M.Neon else M.Slate
		copy.Color = if template.Material == M.Neon then EMBER else rgb(118, 114, 112)
		if copy:IsA("MeshPart") then
			copy.TextureID = ""
		end
		copy.CFrame = origin * place * (CFrame.new(offset.Position * scale) * offset.Rotation)
		copy.Parent = model
	end
	for _, limb in rig:GetChildren() do
		if limb:IsA("BasePart") and limb.Name ~= "HumanoidRootPart" and limb.Name ~= "Head" then
			carve(limb, limb.CFrame, limb.Size)
		end
	end
	for _, template in shared:WaitForChild("BerserkerArmor_Parts"):GetChildren() do
		for _, side in if template:GetAttribute("Paired") then { "Right", "Left" } else { "" } do
			local limb = rig:FindFirstChild(side .. template:GetAttribute("On")) :: BasePart?
			if limb then
				local ratio = limb.Size / template:GetAttribute("Ref")
				local turn = if side == "Left" and template:GetAttribute("Turn") then CFrame.Angles(0, math.pi, 0) else CFrame.identity
				carve(template, limb.CFrame * turn * CFrame.new(template:GetAttribute("Offset") * ratio), template.Size * ratio)
			end
		end
	end
	local right = rig:FindFirstChild("RightHand") :: BasePart
	local left = rig:FindFirstChild("LeftHand") :: BasePart
	local hands = feet:PointToObjectSpace((right.Position + left.Position) / 2) * scale
	rig:Destroy()
	-- Bilah menghadap ke bawah; ujungnya masuk sedikit ke alas.
	weaponProp(model, "Pedang Raksasa", place * CFrame.new(hands + V(0, 0.2, -0.2)) * CFrame.Angles(math.pi, 0, 0), hands.Y / 8.9)
end
statue(dais, V(-24, 5, -65), math.pi, 2.7)
statue(dais, V(24, 5, -65), math.pi, 2.7)

-- ===== Air mancur dengan pedang raksasa tertancap =====
local fountain = group("AirMancur", lobby)
local CENTER = V(0, FLOOR, 10)
ring(fountain, "Bibir", CENTER + V(0, 1.2, 0), 15, 20, V(4.9, 2.4, 2), STONE_LIGHT, M.Marble)
ring(fountain, "BibirAtas", CENTER + V(0, 2.6, 0), 15, 20, V(5.1, 0.5, 2.6), STONE_DARK, M.Slate)
local water = column(fountain, "Air", 14.4, 1.7, CENTER, rgb(70, 128, 150), M.Glass)
water.Transparency = 0.35
water.Reflectance = 0.15
column(fountain, "Dasar", 14.4, 0.4, CENTER, rgb(52, 66, 74), M.Slate)
for i, info in { { 0, 1.6, 0, 11, 6, 10 }, { 2, 3.6, 1, 8, 5, 7 }, { -2.2, 3.2, -1.4, 7, 5, 6.5 }, { 0.4, 5.4, 0, 5.4, 4, 5 }, { 3.6, 1.6, -3.4, 5, 4, 5 }, { -4, 1.4, 3, 5, 4, 4 } } do
	box(fountain, "Karang", V(info[4], info[5], info[6]), CFrame.new(CENTER + V(info[1], info[2], info[3])) * CFrame.Angles(i * 0.31, i * 1.3, i * 0.23), rgb(98, 96, 98), M.Rock)
end
weaponProp(fountain, "Pedang Raksasa", CFrame.new(CENTER + V(0, 27, 0)) * CFrame.Angles(math.rad(177), math.pi / 2, math.rad(4)), 2.7)
for i = 0, 5 do
	local angle = i / 6 * math.pi * 2
	local out = V(math.cos(angle), 0, math.sin(angle))
	local at = CENTER + out * 13.2 + V(0, 3, 0)
	local spout = box(fountain, "Pancuran", V(0.9, 0.9, 1.4), CFrame.lookAt(at, at - out + V(0, 1.1, 0)), GOLD, M.Metal)
	local jet = Instance.new("ParticleEmitter")
	jet.Texture = "rbxasset://textures/particles/smoke_main.dds"
	jet.Color = ColorSequence.new(rgb(206, 230, 240))
	jet.Size = NumberSequence.new(0.5, 1.1)
	jet.Transparency = NumberSequence.new(0, 0.7)
	jet.Rate = 70
	jet.Lifetime = NumberRange.new(0.8, 0.9)
	jet.Speed = NumberRange.new(13, 14)
	jet.SpreadAngle = Vector2.new(3, 3)
	jet.Acceleration = V(0, -26, 0)
	jet.EmissionDirection = Enum.NormalId.Front
	jet.Parent = spout
end
local splash = Instance.new("Sound")
splash.Name = "SuaraAir"
splash.SoundId = "rbxassetid://9120557629"
splash.Looped = true
splash.Volume = 0.35
splash.RollOffMaxDistance = 70
splash.RollOffMode = Enum.RollOffMode.InverseTapered
splash.Playing = true
splash.Parent = water
task.wait()

-- ===== Lapangan latihan (barat) =====
local yard = group("LapanganLatihan", lobby)
box(yard, "Pasir", V(38, 0.3, 64), V(-60, FLOOR, 10), rgb(176, 146, 100), M.Sand)
for _, info in { { V(-41, 0, -22), V(-41, 0, 3) }, { V(-41, 0, 17), V(-41, 0, 42) }, { V(-79, 0, -22), V(-41, 0, -22) }, { V(-79, 0, 42), V(-41, 0, 42) } } do
	local span = info[2] - info[1]
	local count = math.round(span.Magnitude / 6)
	for i = 0, count do
		column(yard, "Tonggak", 0.45, 4, info[1] + span * (i / count) + V(0, FLOOR, 0), WOOD_DARK, M.Wood)
	end
	for _, y in { 2.6, 4.2 } do
		box(yard, "Palang", V(0.4, 0.6, span.Magnitude), CFrame.lookAt(info[1] + span / 2 + V(0, y, 0), info[2] + V(0, y, 0)), WOOD, M.WoodPlanks)
	end
end
-- Rak senjata di tembok barat.
box(yard, "PapanRak", V(1, 15, 56), V(-79, 9.4, 10), WOOD_DARK, M.WoodPlanks)
for _, z in { -8, 10, 28 } do
	local lamp = box(yard, "CahayaRak", V(1, 1, 1), V(-72, 13, z), WINDOW, M.SmoothPlastic)
	lamp.Transparency = 1
	lamp.CanCollide = false
	lamp.CanQuery = false
	light(lamp, 18, 1.4, WINDOW)
end
for _, y in { 2.2, 16.6 } do
	box(yard, "BingkaiRak", V(1.8, 1, 58), V(-78.6, y, 10), WOOD, M.Wood)
end
for i, info in { { "Pedang", 1.7 }, { "Pedang Raksasa", 1.05 }, { "Pedang Ksatria", 1.6 }, { "Rapier", 1.6 }, { "Double Dagger", 1.9 }, { "Palu Petir", 2.1 }, { "Tameng Besar", 1.5 } } do
	local z = 10 + (i - 4) * 7.6
	local name, scale = info[1] :: string, info[2] :: number
	local y = if name == "Tameng Besar" then 10.4 elseif name == "Palu Petir" then 9 else 13.6
	local flip = if name == "Palu Petir" or name == "Tameng Besar" then 0 else math.pi
	local turn = if name == "Tameng Besar" then -math.pi / 2 else 0
	weaponProp(yard, name, CFrame.new(-77.9, y, z) * CFrame.Angles(flip, turn, 0), scale)
	local plate = box(yard, "Nama", V(0.3, 1.7, 7), V(-78.3, 3.9, z), rgb(44, 30, 24), M.Wood)
	label(plate, Enum.NormalId.Right, name, rgb(255, 222, 150))
end
for _, z in { -15, 35 } do
	-- Sasaran panah.
	local at = CFrame.new(-46, 4.4, z) * CFrame.Angles(0, if z < 0 then 2.4 else 0.7, 0)
	for i, info in { { 2.6, rgb(206, 180, 120), M.Fabric }, { 1.9, CRIMSON, M.Fabric }, { 1.1, rgb(232, 222, 200), M.Fabric }, { 0.45, GOLD, M.Metal } } do
		local disc = Instance.new("Part")
		disc.Shape = Enum.PartType.Cylinder
		disc.Size = V(0.5 + i * 0.1, (info[1] :: number) * 2, (info[1] :: number) * 2)
		finish(disc, yard, "Sasaran", at * CFrame.Angles(0, math.pi / 2, 0), info[2] :: Color3, info[3] :: Enum.Material)
	end
	box(yard, "KakiSasaran", V(0.5, 6, 0.5), at * CFrame.new(-1.6, -0.6, 0.7) * CFrame.Angles(0.15, 0, 0), WOOD, M.Wood)
	box(yard, "KakiSasaran", V(0.5, 6, 0.5), at * CFrame.new(1.6, -0.6, 0.7) * CFrame.Angles(0.15, 0, 0), WOOD, M.Wood)
end
local yardSign = box(yard, "PapanNama", V(0.5, 2.6, 11), V(-41, 8.6, 10), WOOD_DARK, M.Wood)
label(yardSign, Enum.NormalId.Right, "Lapangan Latihan", rgb(255, 222, 150))
label(yardSign, Enum.NormalId.Left, "Lapangan Latihan", rgb(255, 222, 150))
for _, z in { 4, 16 } do
	box(yard, "TiangNama", V(0.8, 10, 0.8), V(-41, 5.6, z), WOOD, M.Wood)
end

-- ===== Kedai dan pasar (timur) =====
local town = group("Pasar", lobby)
-- Rumah kerangka kayu menempel di tembok timur; `facing` -X menghadap halaman.
local function house(name: string, z: number, depth: number, height: number, sign: string)
	local model = group(name, town)
	local x0, x1 = 56, 80
	local mid = (x0 + x1) / 2
	box(model, "Lantai1", V(x1 - x0, 10, depth), V(mid, 6, z), STONE, M.Cobblestone)
	box(model, "Lantai2", V(x1 - x0 + 2, height, depth + 2), V(mid - 1, 11 + height / 2, z), PLASTER, M.Plaster)
	local face = x0 - 2.1
	for _, y in { 11.3, 11 + height - 0.3 } do
		box(model, "Balok", V(0.6, 1, depth + 2.4), V(face, y, z), WOOD_DARK, M.Wood)
	end
	local bays = math.round(depth / 8)
	for i = 0, bays do
		local bz = z - depth / 2 - 0.6 + (depth + 1.2) * i / bays
		box(model, "Balok", V(0.6, height, 1), V(face, 11 + height / 2, bz), WOOD_DARK, M.Wood)
		if i < bays then
			local cz = bz + (depth + 1.2) / bays / 2
			if i % 2 == 0 then
				box(model, "Jendela", V(0.4, 4.4, 3.6), V(face, 11 + height / 2, cz), WINDOW, M.Neon)
				box(model, "Ruji", V(0.6, 4.8, 0.3), V(face - 0.1, 11 + height / 2, cz), WOOD_DARK, M.Wood)
				box(model, "Ruji", V(0.6, 0.3, 4), V(face - 0.1, 11 + height / 2, cz), WOOD_DARK, M.Wood)
			else
				box(model, "Silang", V(0.5, 0.7, 10), CFrame.new(face, 11 + height / 2, cz) * CFrame.Angles(math.atan2(height - 1, 7), 0, 0), WOOD_DARK, M.Wood)
			end
		end
	end
	-- Atap pelana sejajar tembok.
	local eave, ridge = 11 + height, 11 + height + 11
	local half = (x1 - x0) / 2 + 3
	for _, side in { -1, 1 } do
		local a, b = V(mid - 1 + side * half, eave - 1, z), V(mid - 1, ridge, z)
		box(model, "Atap", V(depth + 6, 0.9, (b - a).Magnitude + 0.6), CFrame.lookAt((a + b) / 2, b), rgb(110, 56, 40), M.ClayRoofTiles)
		triangle(model, "Pelana", V(mid - 14, eave, z + side * depth / 2), V(mid + 12, eave, z + side * depth / 2), V(mid - 1, ridge - 0.6, z + side * depth / 2), 1.4, PLASTER, M.Plaster)
	end
	box(model, "Pintu", V(0.5, 7.4, 4.6), V(x0 - 0.1, 4.7, z), WOOD, M.WoodPlanks)
	box(model, "Kusen", V(0.7, 8.4, 0.8), V(x0 - 0.2, 5.2, z - 2.7), WOOD_DARK, M.Wood)
	box(model, "Kusen", V(0.7, 8.4, 0.8), V(x0 - 0.2, 5.2, z + 2.7), WOOD_DARK, M.Wood)
	box(model, "Kusen", V(0.7, 0.8, 6.2), V(x0 - 0.2, 9, z), WOOD_DARK, M.Wood)
	for _, side in { -1, 1 } do
		local window = box(model, "Jendela", V(0.4, 3.6, 4), V(x0 - 0.1, 6, z + side * depth * 0.32), WINDOW, M.Neon)
		light(window, 14, 1, WINDOW)
		box(model, "Ruji", V(0.6, 3.6, 0.3), V(x0 - 0.2, 6, z + side * depth * 0.32), WOOD_DARK, M.Wood)
	end
	local board = box(model, "PapanNama", V(0.5, 2.6, 12), V(face - 0.6, 10.4, z), WOOD_DARK, M.Wood)
	label(board, Enum.NormalId.Left, sign, rgb(255, 222, 150))
	box(model, "Cerobong", V(3, 10, 3), V(mid + 5, ridge - 2, z + depth * 0.3), STONE_DARK, M.Cobblestone)
end
house("Kedai", 44, 34, 9, "Kedai Naga Merah")
house("Penginapan", -56, 24, 8, "Wisma Prajurit")

local function barrel(at: Vector3)
	column(town, "Tong", 1.3, 3, at, WOOD, M.WoodPlanks)
	column(town, "GelangTong", 1.38, 0.25, at + V(0, 0.6, 0), IRON, M.Metal)
	column(town, "GelangTong", 1.38, 0.25, at + V(0, 2.1, 0), IRON, M.Metal)
end
local function crate(at: Vector3, size: number, turn: number)
	box(town, "Peti", V(size, size, size), CFrame.new(at + V(0, size / 2, 0)) * CFrame.Angles(0, turn, 0), WOOD, M.WoodPlanks)
	box(town, "PetiLis", V(size + 0.2, 0.4, size + 0.2), CFrame.new(at + V(0, size - 0.3, 0)) * CFrame.Angles(0, turn, 0), WOOD_DARK, M.Wood)
end
local function stall(z: number, stripe: Color3, goods: { Color3 })
	local x = 62
	for _, dx in { -5, 5 } do
		for _, dz in { -6, 6 } do
			box(town, "TiangLapak", V(0.6, if dx < 0 then 9 else 11, 0.6), V(x + dx, if dx < 0 then 5.5 else 6.5, z + dz), WOOD, M.Wood)
		end
	end
	for i = 0, 6 do
		box(town, "Tenda", V(12.6, 0.3, 2), CFrame.new(x, 10.9, z - 6 + i * 2) * CFrame.Angles(0, 0, math.atan2(2, 10)), if i % 2 == 0 then stripe else rgb(226, 214, 190), M.Fabric)
		box(town, "Rumbai", V(0.2, 1.3, 2), V(x - 6.2, 9, z - 6 + i * 2), if i % 2 == 0 then stripe else rgb(226, 214, 190), M.Fabric)
	end
	box(town, "Meja", V(3.6, 0.5, 12), V(x - 3.6, 4.2, z), WOOD, M.WoodPlanks)
	box(town, "DepanMeja", V(0.4, 3, 12), V(x - 5.2, 2.5, z), WOOD_DARK, M.WoodPlanks)
	for i, color in goods do
		local gz = z - 6 + 12 * (i - 0.5) / #goods
		box(town, "Kotak", V(2.6, 0.7, 2.6), V(x - 3.6, 4.7, gz), WOOD_DARK, M.Wood)
		for k = 0, 5 do
			local item = ball(town, "Dagangan", 0.9, V(x - 4.3 + (k % 3) * 0.75, 5.2 + (k % 2) * 0.12, gz - 0.45 + (k // 3) * 0.9), color, M.SmoothPlastic)
			item.CanCollide = false
		end
	end
end
stall(-32, CRIMSON, { rgb(176, 36, 32), rgb(214, 150, 48), rgb(108, 140, 52) })
stall(-14, rgb(46, 70, 118), { rgb(190, 142, 84), rgb(228, 208, 150), rgb(126, 72, 44) })
barrel(V(54, FLOOR, -23))
barrel(V(56.8, FLOOR, -22))
crate(V(54, FLOOR, -4), 3, 0.3)
crate(V(57.4, FLOOR, -3.6), 2.4, -0.2)
crate(V(54.6, 4, -4), 2, 0.7)
for _, z in { 24, 27.2, 61, 64 } do
	barrel(V(54, FLOOR, z))
end

-- Pandai besi.
local forge = group("PandaiBesi", town)
box(forge, "Tungku", V(8, 7, 8), V(73, 4.5, 8), STONE_DARK, M.Cobblestone)
box(forge, "Cerobong", V(4, 16, 4), V(74, 15, 8), STONE_DARK, M.Cobblestone)
local coal = box(forge, "Bara", V(0.6, 2.6, 4.6), V(69, 4, 8), rgb(255, 104, 32), M.Neon)
flames(coal, 5)
light(coal, 24, 2.4)
box(forge, "Landasan", V(2, 2.2, 2), V(62, 2.1, 8), WOOD_DARK, M.Wood)
box(forge, "Landasan", V(2, 1, 4.4), V(62, 3.7, 8), IRON, M.Metal)
box(forge, "Landasan", V(1.2, 0.5, 1.6), V(62, 3.6, 10.6), IRON, M.Metal)
weaponProp(forge, "Pedang", CFrame.new(62, 4.35, 10) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 1)
for _, z in { 0, 16 } do
	for _, x in { 58, 79 } do
		box(forge, "Tiang", V(0.9, 11, 0.9), V(x, 6.5, z), WOOD, M.Wood)
	end
end
box(forge, "AtapPandai", V(24, 0.8, 19), CFrame.new(68, 12.4, 8) * CFrame.Angles(0, 0, 0.08), rgb(110, 56, 40), M.ClayRoofTiles)
local forgeSign = box(forge, "PapanNama", V(0.5, 2, 9), V(57.6, 10, 8), WOOD_DARK, M.Wood)
label(forgeSign, Enum.NormalId.Left, "Pandai Besi", rgb(255, 222, 150))

-- Meja panjang di depan kedai dan api unggun; bangkunya bisa diduduki.
local function bench(at: Vector3, face: Vector3, width: number)
	local frame = CFrame.lookAt(at, at + face)
	for _, side in { -1, 1 } do
		box(town, "KakiBangku", V(0.6, 1.4, 1.4), frame * CFrame.new(side * (width / 2 - 0.8), 0.7, 0), WOOD_DARK, M.Wood)
		local seat = Instance.new("Seat")
		seat.Size = V(width / 2, 0.5, 1.8)
		finish(seat, town, "Bangku", frame * CFrame.new(side * width / 4, 1.65, 0), WOOD, M.WoodPlanks)
	end
end
for _, z in { 34, 50 } do
	box(town, "MejaPanjang", V(4, 0.5, 11), V(44, 4.2, z), WOOD, M.WoodPlanks)
	for _, dz in { -4, 4 } do
		box(town, "KakiMeja", V(2.6, 3, 0.7), V(44, 2.5, z + dz), WOOD_DARK, M.Wood)
	end
	for i, dz in { -3.6, 0.4, 3.4 } do
		column(town, "Kendi", 0.38, 0.9, V(43.2 + (i % 2) * 1.4, 4.45, z + dz), IRON, M.Metal)
	end
	bench(V(40.4, FLOOR, z), V(1, 0, 0), 9)
	bench(V(47.6, FLOOR, z), V(-1, 0, 0), 9)
end
local HEARTH = V(29, FLOOR, 68)
ring(town, "BatuApi", HEARTH + V(0, 0.4, 0), 2.6, 10, V(1.5, 1, 1.1), STONE_DARK, M.Rock)
for i = 0, 2 do
	box(town, "KayuApi", V(0.7, 0.7, 4), CFrame.new(HEARTH + V(0, 0.8, 0)) * CFrame.Angles(0.3, i * 1.05, 0), WOOD_DARK, M.Wood)
end
local embers = column(town, "BaraApi", 1.6, 0.3, HEARTH + V(0, 0.1, 0), FIRE, M.Neon)
flames(embers, 9)
light(embers, 34, 2)
for i = 0, 3 do
	local angle = i * math.pi / 2 + 0.6
	local out = V(math.cos(angle), 0, math.sin(angle))
	bench(HEARTH + out * 8, -out, 7)
end

-- ===== Taman, lampu jalan =====
local garden = group("Taman", lobby)
local function bed(x: number, z: number, w: number, d: number)
	box(garden, "BakTanah", V(w, 1.4, d), V(x, FLOOR + 0.5, z), rgb(78, 96, 46), M.Grass)
	for _, side in { -1, 1 } do
		box(garden, "BakBatu", V(w + 1.6, 1.8, 0.9), V(x, FLOOR + 0.5, z + side * (d / 2 + 0.4)), STONE_LIGHT, M.Brick)
		box(garden, "BakBatu", V(0.9, 1.8, d), V(x + side * (w / 2 + 0.4), FLOOR + 0.5, z), STONE_LIGHT, M.Brick)
	end
	for _ = 1, math.floor(w * d / 14) do
		local at = V(x + random:NextNumber(-0.45, 0.45) * w, FLOOR + 1.4, z + random:NextNumber(-0.45, 0.45) * d)
		local flower = ball(garden, "Bunga", 0.7, at, if random:NextNumber() < 0.6 then rgb(178, 34, 44) else rgb(236, 214, 150), M.SmoothPlastic)
		flower.CanCollide = false
	end
end
for _, info in { { -60, 70, 26, 22 }, { -58, -56, 26, 30 }, { -26, 76, 16, 14 } } do
	bed(info[1], info[2], info[3], info[4])
end
for _, info in { { -66, 74, 1.5 }, { -54, 66, 1.2 }, { -64, -64, 1.5 }, { -52, -48, 1.25 }, { 66, 78, 1.4 } } do
	tree(garden, V(info[1], FLOOR + 0.6, info[2]), info[3])
end
for _, side in { -1, 1 } do
	for _, z in { 44, 66, 92, -22 } do
		local at = V(side * 12, FLOOR, z)
		column(garden, "KakiLampu", 0.9, 0.8, at, STONE_DARK, M.Slate)
		column(garden, "TiangLampu", 0.28, 9, at, IRON, M.Metal)
		local lamp = box(garden, "Lampu", V(1.3, 1.9, 1.3), at + V(0, 9.6, 0), WINDOW, M.Neon)
		light(lamp, 22, 1.3, WINDOW)
		box(garden, "TutupLampu", V(1.9, 0.4, 1.9), at + V(0, 10.7, 0), IRON, M.Metal)
	end
end

-- Tembok tak terlihat supaya tidak ada yang melompat keluar halaman.
local fence = group("Batas", lobby)
local function barrier(size: Vector3, at: Vector3 | CFrame)
	local part = box(fence, "Batas", size, at, STONE, M.SmoothPlastic)
	part.Transparency = 1
	part.CanQuery = false
	part.CastShadow = false
end
for _, side in { -1, 1 } do
	barrier(V(2, 60, 210), V(side * 81, 56, 0))
	barrier(V(170, 60, 2), V(0, 56, side * 101))
end

-- Titik muncul dan zombie latihan dipindah ke halaman.
local spawnPart = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
for _, child in spawnPart:GetChildren() do
	if child:IsA("Decal") then
		child:Destroy()
	end
end
spawnPart.Size = V(16, 0.4, 16)
spawnPart.CFrame = LOBBY * CFrame.new(0, FLOOR + 0.15, 78)
spawnPart.Material = M.Marble
spawnPart.Color = CRIMSON
spawnPart.Neutral = true
spawnPart.Anchored = true
spawnPart.Parent = workspace

local zombie: Model? = nil
for _, item in CollectionService:GetTagged("DeadBattleZombie") do
	if not zombie and item:IsDescendantOf(workspace) then
		zombie = item
	else
		item:Destroy()
	end
end
if zombie then
	local humanoid = zombie:FindFirstChildOfClass("Humanoid") :: Humanoid
	local rootPart = zombie:FindFirstChild("HumanoidRootPart") :: BasePart
	local height = FLOOR + 0.15 + humanoid.HipHeight + rootPart.Size.Y / 2
	for i, z in { -10, 10, 30 } do
		local fighter = if i == 1 then zombie else zombie:Clone()
		fighter:PivotTo(LOBBY * CFrame.new(-63, height, z) * CFrame.Angles(0, -math.pi / 2, 0))
		fighter.Parent = workspace
	end
end
task.wait()

-- ===== Arena =====
origin = ARENA
local arena = group("Arena")
column(arena, "Pasir", ARENA_RADIUS + 3, 1, V(0, 0, 0), rgb(168, 138, 96), M.Sand)
column(arena, "Lambang", 9, 0.12, V(0, 1, 0), rgb(120, 34, 34), M.Slate)
column(arena, "LambangDalam", 7.6, 0.16, V(0, 1, 0), rgb(150, 122, 86), M.Slate)
local SEGMENTS = 28
local WIDTH = 2 * (ARENA_RADIUS + 5) * math.tan(math.pi / SEGMENTS) + 0.4
ring(arena, "Dinding", V(0, 8, 0), ARENA_RADIUS + 2, SEGMENTS, V(WIDTH, 16, 4), STONE, M.Brick)
ring(arena, "Kaki", V(0, 2, 0), ARENA_RADIUS + 1.6, SEGMENTS, V(WIDTH, 4, 4), STONE_DARK, M.Slate)
ring(arena, "Lis", V(0, 16.4, 0), ARENA_RADIUS + 2, SEGMENTS, V(WIDTH, 1, 5), STONE_LIGHT, M.Slate)
for i = 1, 3 do
	local radius = ARENA_RADIUS + 4 + i * 4.4
	local wide = 2 * (radius + 2.4) * math.tan(math.pi / SEGMENTS) + 0.3
	ring(arena, "Tribun", V(0, (14 + i * 3) / 2, 0), radius, SEGMENTS, V(wide, 14 + i * 3, 4.6), if i % 2 == 0 then STONE_LIGHT else STONE, M.Slate)
end
for i = 1, SEGMENTS do
	local cf = CFrame.Angles(0, i / SEGMENTS * math.pi * 2, 0)
	local out = -cf.LookVector
	local at = -out * ARENA_RADIUS
	if i % 2 == 0 then
		box(arena, "Pilar", V(3.4, 18, 3), CFrame.new(0, 9, 0) * cf * CFrame.new(0, 0, -ARENA_RADIUS), STONE_LIGHT, M.Brick)
		if i % 4 == 0 then
			torch(arena, at + out * 1.7 + V(0, 9, 0), out)
		end
	elseif i % 4 == 1 then
		banner(arena, CFrame.lookAt(at + V(0, 14.4, 0), V(0, 14.4, 0)) * CFrame.new(0, 0, -0.5), 5, 10)
	end
	local radius = ARENA_RADIUS + 21
	box(arena, "Tiang", V(2, 20, 2), CFrame.new(0, 23, 0) * cf * CFrame.new(0, 0, -radius), STONE, M.Brick)
	box(arena, "PaguTiang", V(2 * (radius + 1) * math.tan(math.pi / SEGMENTS) + 0.3, 3, 3), CFrame.new(0, 34, 0) * cf * CFrame.new(0, 0, -radius), STONE_LIGHT, M.Brick)
	local block = box(arena, "Batas", V(WIDTH, 60, 2), CFrame.new(0, 47, 0) * cf * CFrame.new(0, 0, -(ARENA_RADIUS + 2)), STONE, M.SmoothPlastic)
	block.Transparency = 1
	block.CanQuery = false
	block.CastShadow = false
end
-- Reruntuhan sebagai tempat berlindung.
for i = 0, 5 do
	local angle = i / 6 * math.pi * 2 + 0.4
	local at = V(math.cos(angle), 0, math.sin(angle)) * 32
	column(arena, "AlasPilar", 3.2, 1.2, at + V(0, 0.8, 0), STONE_DARK, M.Slate)
	column(arena, "PilarPatah", 2.3, 6 + (i * 5 % 4) * 2, at + V(0, 1, 0), STONE_LIGHT, M.Marble)
	if i % 2 == 0 then
		local log = Instance.new("Part")
		log.Shape = Enum.PartType.Cylinder
		log.Size = V(9, 4, 4)
		finish(log, arena, "PilarRebah", CFrame.new(at * 0.72 + V(0, 2.8, 0)) * CFrame.Angles(0, angle + 0.9, 0), STONE_LIGHT, M.Marble)
	end
end
task.wait()

-- ===== Pegunungan dan hutan pinus =====
local nature = group("Alam")
local terrain = workspace.Terrain
terrain:Clear()
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- Tinggi tanah di titik dunia; nil di dalam lobby dan arena.
local function heightAt(x: number, z: number): number?
	local lx, lz = math.abs(x) - 88, math.abs(z - LOBBY.Z + 16) - 128
	local toLobby = V(math.max(lx, 0), 0, math.max(lz, 0)).Magnitude + math.min(math.max(lx, lz), 0)
	local toArena = V(x, 0, z).Magnitude - (ARENA_RADIUS + 24)
	local d = math.min(toLobby, toArena)
	if d < 0 then
		return nil
	end
	local ridge = 1 - math.abs(math.noise(x / 130, z / 130, 3.7)) * 2
	local rough = math.noise(x / 38, z / 38, 9.1)
	local peak = 38 + 105 * math.max(ridge, 0) ^ 1.6 + rough * 24
	return 3 + (rough + 0.5) * 5 * smooth(0, 30, d) + peak * smooth(26, 170, d) * (1 - smooth(230, 320, d))
end
local CHUNK, TOP = 100, 176
for cx = -400, 300, CHUNK do
	for cz = -360, 940, CHUNK do
		local n = CHUNK / 4
		local layers = TOP / 4
		local materials, occupancy = table.create(n), table.create(n)
		local used = false
		for i = 1, n do
			materials[i], occupancy[i] = table.create(layers), table.create(layers)
			for j = 1, layers do
				materials[i][j], occupancy[i][j] = table.create(n, M.Air), table.create(n, 0)
			end
			for k = 1, n do
				local x, z = cx + (i - 0.5) * 4, cz + (k - 0.5) * 4
				local h = heightAt(x, z)
				if h and h > 0.5 then
					used = true
					local slope = math.abs((heightAt(x + 4, z) or h) - h) + math.abs((heightAt(x, z + 4) or h) - h)
					local rough = math.noise(x / 22, z / 22, 5) * 12
					local material = if h + rough > 104 then M.Snow elseif slope > 5.4 or h + rough > 62 then M.Rock elseif h + rough > 46 then M.Ground else M.Grass
					for j = 1, layers do
						local fill = math.clamp((h - (j - 1) * 4) / 4, 0, 1)
						if fill <= 0 then
							break
						end
						materials[i][j][k] = material
						occupancy[i][j][k] = fill
					end
				end
			end
		end
		if used then
			terrain:WriteVoxels(Region3.new(V(cx, 0, cz), V(cx + CHUNK, TOP, cz + CHUNK)), 4, materials, occupancy)
		end
		task.wait()
	end
end
terrain:SetMaterialColor(M.Grass, rgb(86, 104, 54))
terrain:SetMaterialColor(M.Ground, rgb(98, 88, 62))
terrain:SetMaterialColor(M.Rock, rgb(104, 100, 104))

origin = CFrame.identity
local planted = 0
while planted < 190 do
	local x, z = random:NextNumber(-260, 260), random:NextNumber(-230, 880)
	local h = heightAt(x, z)
	if h and h > 2 and h < 58 then
		planted += 1
		local size = random:NextNumber(0.9, 1.7)
		local at = V(x, h - 2, z)
		local trunk = column(nature, "Batang", 0.9 * size, 9 * size, at, WOOD_DARK, M.Wood)
		trunk.CanCollide = false
		for i, info in { { 5.6, 13, 11 }, { 4.2, 11, 17.5 } } do
			local cone = box(nature, "Pinus", V(info[1] * 2, info[2], info[1] * 2) * size, at + V(0, info[3] * size, 0), rgb(38 + i * 8, 62 + i * 8, 40), M.SmoothPlastic)
			cone.CanCollide = false
			cone.CanTouch = false
			cone.CanQuery = false
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.FileMesh
			mesh.MeshId = "rbxassetid://1033714"
			mesh.Scale = V(info[1], info[2], info[1]) * size
			mesh.Parent = cone
		end
	end
end

-- ===== Cahaya sore =====
Lighting.ClockTime = 15.4
Lighting.GeographicLatitude = 60 -- matahari dari arah gerbang masuk, menyinari muka istana
Lighting.Brightness = 3
Lighting.ColorShift_Top = rgb(255, 176, 104)
Lighting.Ambient = rgb(92, 82, 84)
Lighting.OutdoorAmbient = rgb(128, 112, 112)
Lighting.EnvironmentDiffuseScale = 0.35
Lighting.EnvironmentSpecularScale = 0.4
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Density = 0.32
atmosphere.Offset = 0.1
atmosphere.Color = rgb(236, 196, 156)
atmosphere.Decay = rgb(196, 120, 84)
atmosphere.Glare = 0.3
atmosphere.Haze = 1.8
atmosphere.Parent = Lighting
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
bloom.Intensity = 0.5
bloom.Size = 24
bloom.Threshold = 1.6
bloom.Parent = Lighting

return `ok lobby={#lobby:GetDescendants()} arena={#arena:GetDescendants()} alam={#nature:GetDescendants()} zombie={#CollectionService:GetTagged("DeadBattleZombie")}`
