--!strict
-- Goresan kuas untuk finisher mewah: sabetan, percikan, dan sapuan transisi satu layar.
-- Bentuknya mesh dari assets/vfx (folder VfxParts, dibuat studio/vfx.luau).

local RunService = game:GetService("RunService")

local SwordFX = require(script.Parent.SwordFX)

local Strokes = {}

-- Gerakan dibulatkan ke 24 gambar per detik supaya terasa seperti animasi gambar tangan.
local FRAME = 1 / 24
local INK = Color3.fromRGB(4, 8, 40)
local WHITE = Color3.fromRGB(236, 255, 255)
Strokes.INK, Strokes.WHITE = INK, WHITE
Strokes.BLUES = { Color3.fromRGB(10, 52, 236), Color3.fromRGB(0, 110, 255), Color3.fromRGB(30, 196, 255), Color3.fromRGB(24, 226, 214) }
Strokes.EMBER = Color3.fromRGB(255, 116, 20)
Strokes.SPARK = Color3.fromRGB(255, 196, 96)

export type Options = {
	kind: string, -- nama mesh tanpa awalan "Vfx"
	at: CFrame, -- goresan membentang di bidang XY-nya; ArcA/ArcB melingkari titik ini
	scale: number,
	life: number,
	color: Color3,
	core: Color3?, -- inti terang, untuk mesh yang punya pasangan "Core"
	width: number?, -- pengali lebar untuk goresan lurus
	sweep: number?, -- derajat putaran busur selama hidupnya
	drift: Vector3?, -- laju geser, studs per detik (ruang dunia)
	linger: number?, -- 0-1: bagian hidup sebelum mulai memudar
}

type Piece = { part: MeshPart, size: Vector3, offset: Vector3, core: boolean }
type Live = { pieces: { Piece }, options: Options, born: number, straight: boolean }

local live: { Live } = {}
local connection: RBXScriptConnection? = nil

local function make(name: string, color: Color3): (MeshPart?, Vector3)
	local folder = script.Parent:FindFirstChild("VfxParts")
	local source = folder and folder:FindFirstChild("Vfx" .. name) :: MeshPart?
	if not source then
		return nil, Vector3.zero
	end
	local part = source:Clone()
	part.Color = color
	return part, source:GetAttribute("Offset") :: Vector3
end

local function step(stroke: Live, now: number): boolean
	local o = stroke.options
	local a = math.floor((now - stroke.born) / FRAME) * FRAME / o.life
	if a >= 1 then
		return false
	end
	local grow = 1 - (1 - math.min(a / 0.3 + 0.25, 1)) ^ 3
	local linger = o.linger or 0.45
	local gone = math.clamp((a - linger) / (1 - linger), 0, 1)
	local place = o.at + (o.drift or Vector3.zero) * a * o.life
	for _, piece in stroke.pieces do
		local scale, cframe
		if stroke.straight then
			scale = Vector3.new(o.scale * grow, o.scale * (o.width or 1) * (1 - gone * 0.92), o.scale)
			cframe = place * CFrame.new((grow - 1) * o.scale * 5, 0, 0)
		else
			scale = Vector3.one * o.scale * (0.72 + 0.28 * grow + 0.12 * gone)
			cframe = place * CFrame.Angles(0, 0, math.rad((o.sweep or 0) * (grow + 0.3 * a)))
		end
		piece.part.Size = piece.size * scale
		piece.part.CFrame = cframe * CFrame.new(piece.offset * scale)
		-- Inti putih padam lebih dulu, menyisakan warna di sekelilingnya.
		-- Padamnya cepat: warna yang lama setengah tembus terlihat seperti kaca, bukan cat.
		piece.part.Transparency = math.clamp((gone - (if piece.core then 0.25 else 0.6)) / 0.3, 0, 1)
	end
	return true
end

local function run()
	if connection then
		return
	end
	connection = RunService.PreRender:Connect(function()
		local now = os.clock()
		for i = #live, 1, -1 do
			if not step(live[i], now) then
				for _, piece in live[i].pieces do
					piece.part:Destroy()
				end
				table.remove(live, i)
			end
		end
		if #live == 0 and connection then
			connection:Disconnect()
			connection = nil
		end
	end)
end

function Strokes.draw(options: Options)
	local stroke: Live = { pieces = {}, options = options, born = os.clock(), straight = options.kind:find("Line") ~= nil or options.kind == "Streaks" }
	for _, core in { false, true } do
		if core and not options.core then
			continue
		end
		local part, offset = make(options.kind .. (if core then "Core" else ""), if core then options.core :: Color3 else options.color)
		if part then
			-- Inti sedikit lebih tebal supaya muncul di atas warna luarnya dari sisi mana pun.
			table.insert(stroke.pieces, { part = part, size = part.Size * Vector3.new(1, 1, if core then 4 else 1), offset = offset, core = core })
		end
	end
	step(stroke, stroke.born)
	for _, piece in stroke.pieces do
		piece.part.Parent = workspace
	end
	table.insert(live, stroke)
	run()
end

local random = Random.new()
local function spin(): CFrame
	return CFrame.Angles(random:NextNumber(0, 6.28), random:NextNumber(0, 6.28), random:NextNumber(0, 6.28))
end

-- Satu tebasan dalam rentetan: busur, garis, percikan oranye, dan serpihan bara.
function Strokes.flurry(center: Vector3, power: number)
	local function color(): Color3
		return if random:NextNumber() < 0.14 then INK else Strokes.BLUES[random:NextInteger(1, #Strokes.BLUES)]
	end
	for _ = 1, 2 do
		Strokes.draw({
			kind = if random:NextNumber() < 0.6 then "ArcA" else "ArcB", at = CFrame.new(center) * spin(),
			scale = random:NextNumber(0.55, 1.15) * power, life = random:NextNumber(0.35, 0.6), color = color(), core = WHITE,
			sweep = random:NextNumber(50, 110) * (if random:NextNumber() < 0.5 then 1 else -1),
		})
	end
	for i = 1, 5 do
		local out = random:NextUnitVector() * random:NextNumber(0.5, 5) * power
		Strokes.draw({
			kind = if i % 2 == 0 then "LineA" else "LineB", at = CFrame.new(center + out * Vector3.new(1, 0.55, 1)) * spin(),
			scale = random:NextNumber(0.35, 1.2) * power, width = random:NextNumber(0.5, 1.1), life = random:NextNumber(0.25, 0.6), color = color(),
			core = if random:NextNumber() < 0.75 then WHITE else nil,
		})
	end
	for _ = 1, 2 do
		local direction = (random:NextUnitVector() * Vector3.new(1, 0.5, 1)).Unit
		Strokes.draw({
			kind = "Streaks", at = CFrame.lookAt(center + direction * 4 * power, center + direction * 9) * CFrame.Angles(0, math.pi / 2, random:NextNumber(0, 3)),
			scale = random:NextNumber(0.5, 0.95) * power, width = 0.8, life = 0.32, color = Strokes.EMBER, drift = direction * 14,
		})
		Strokes.draw({
			kind = "Chips", at = CFrame.new(center + direction * 2.5) * spin(), scale = random:NextNumber(0.6, 1) * power, life = 0.5,
			color = Strokes.SPARK, drift = direction * 13 - Vector3.yAxis * 4, linger = 0.6,
		})
	end
end

-- Sapuan kuas menutupi layar dan memanggil middle() tepat saat seluruh layar tertutup.
local WIPE = 0.44
Strokes.WIPE = WIPE
function Strokes.wipe(middle: (() -> ())?)
	local slab = SwordFX.neon(Vector3.new(19, 24, 0.05), CFrame.identity, Color3.fromRGB(8, 60, 214))
	local layers: { { part: BasePart, size: Vector3, offset: Vector3, speed: number } } = {
		{ part = slab, size = slab.Size, offset = Vector3.new(0, 0, -4.6), speed = 1 },
	}
	local palette = { WHITE, Color3.fromRGB(150, 244, 255), Color3.fromRGB(30, 170, 255), Color3.fromRGB(4, 30, 190), INK, Color3.fromRGB(0, 100, 255) }
	for i = 1, 26 do
		local part = make(if i % 2 == 0 then "SplashA" else "SplashB", palette[i % #palette + 1])
		if part then
			local scale = random:NextNumber(0.3, 0.85)
			local edge = if i <= 14 then (if i % 4 < 2 then 9.5 else -9.5) + random:NextNumber(-2.5, 2.5) else random:NextNumber(-8, 8)
			table.insert(layers, {
				part = part, size = part.Size * Vector3.new(scale, scale * random:NextNumber(0.8, 1.7), 0.4),
				offset = Vector3.new(edge, random:NextNumber(-6, 6), -4.5 + i * 0.045), speed = random:NextNumber(0.85, 1.2),
			})
			part.Parent = workspace
		end
	end
	local name = "Sapuan" .. tostring(os.clock())
	local started = os.clock()
	local done = false
	RunService:BindToRenderStep(name, Enum.RenderPriority.Last.Value, function()
		local a = (os.clock() - started) / WIPE
		if a >= 0.5 and not done then
			done = true
			if middle then
				middle()
			end
		end
		if a >= 1 then
			RunService:UnbindFromRenderStep(name)
			for _, layer in layers do
				layer.part:Destroy()
			end
			return
		end
		local camera = workspace.CurrentCamera
		-- Skala mengikuti sudut pandang supaya layar selalu tertutup penuh.
		local zoom = math.tan(math.rad(camera.FieldOfView / 2)) / math.tan(math.rad(35)) * math.max(1, camera.ViewportSize.X / camera.ViewportSize.Y / 1.78)
		local view = camera.CFrame * CFrame.Angles(0, 0, math.rad(27))
		for _, layer in layers do
			layer.part.Size = layer.size * Vector3.new(zoom, zoom, 1)
			layer.part.CFrame = view * CFrame.new(layer.offset * Vector3.new(zoom, zoom, 1) + Vector3.new((a - 0.5) * 38 * layer.speed * zoom, 0, 0))
		end
	end)
end

return Strokes
