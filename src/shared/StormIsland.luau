--!strict
-- Pulau Badai: bentuk pulau, tinggi air, dan jalur hiu. Dipakai bersama oleh studio/pulau.luau,
-- StormServer, dan StormClient supaya ketiganya selalu sepakat.

local StormIsland = {}

StormIsland.ID = "PulauBadai"
StormIsland.CENTER = Vector3.new(0, 0, -2400)

StormIsland.LEVEL_START = 2 -- pantai masih kering
StormIsland.LEVEL_END = 22 -- hanya puncak yang tersisa
StormIsland.CALM = 12 -- detik bertarung sebelum air mulai naik
StormIsland.RISE = 145 -- detik dari LEVEL_START sampai LEVEL_END

StormIsland.TILE = 128 -- sisi satu petak laut, dalam stud
StormIsland.TILES = 6 -- laut selebar 6 x 6 petak
StormIsland.SEABED = -24

StormIsland.SHARKS = 3

-- Jarak dari tengah dan tinggi tanahnya: puncak, teras tempat mulai, pantai, lalu dasar laut.
local PROFILE = { { 0, 26 }, { 19, 26 }, { 33, 16.5 }, { 50, 15 }, { 64, 7 }, { 82, 1.5 }, { 98, -8 }, { 124, -24 } }

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

-- Tinggi tanah pada jarak x, z dari tengah pulau.
function StormIsland.height(x: number, z: number): number
	local radius = math.sqrt(x * x + z * z)
	if radius < 0.01 then
		return PROFILE[1][2]
	end
	-- Garis pantai dibuat berkelok menurut arahnya.
	local bend = math.noise(x / radius * 1.4, z / radius * 1.4, 2.1)
	local r = radius * (1 + bend * 0.3 * smooth(math.clamp((radius - 15) / 50, 0, 1)))
	local height = StormIsland.SEABED
	for i = 1, #PROFILE - 1 do
		local a, b = PROFILE[i], PROFILE[i + 1]
		if r < b[1] then
			height = a[2] + (b[2] - a[2]) * smooth((r - a[1]) / (b[1] - a[1]))
			break
		end
	end
	return height + math.noise(x / 15, z / 15, 7.3) * 2.2 * smooth(math.clamp((r - 17) / 14, 0, 1))
end

-- Tinggi air setelah `elapsed` detik bertarung.
function StormIsland.levelAt(elapsed: number): number
	local t = math.clamp((elapsed - StormIsland.CALM) / StormIsland.RISE, 0, 1)
	return StormIsland.LEVEL_START + (StormIsland.LEVEL_END - StormIsland.LEVEL_START) * t
end

-- Titik putaran hiu pada satu arah: tepat di luar tepi yang cukup dalam, jadi makin sempit saat air naik.
function StormIsland.orbit(angle: number, level: number): Vector3
	local x, z = math.cos(angle), math.sin(angle)
	local radius = 126
	while radius > 24 and StormIsland.height(x * (radius - 3), z * (radius - 3)) < level - 6 do
		radius -= 3
	end
	return Vector3.new(x * (radius + 5), 0, z * (radius + 5))
end

-- Mengubah tinggi air satu petak dari `from` ke `to`. Hanya kanal air yang ditulis; tanah tidak berubah.
function StormIsland.fillTile(tx: number, tz: number, from: number, to: number)
	local low = math.floor(math.min(from, to) / 4)
	local high = math.floor(math.max(from, to) / 4) + 1
	local cells = StormIsland.TILE / 4
	local slab = table.create(high - low)
	for j = 1, high - low do
		slab[j] = table.create(cells, math.clamp(to / 4 - (low + j - 1), 0, 1))
	end
	local corner = StormIsland.CENTER
		+ Vector3.new((tx - StormIsland.TILES / 2) * StormIsland.TILE, low * 4, (tz - StormIsland.TILES / 2) * StormIsland.TILE)
	local region = Region3.new(corner, corner + Vector3.new(StormIsland.TILE, (high - low) * 4, StormIsland.TILE))
	workspace.Terrain:WriteVoxelChannels(region, 4, { LiquidOccupancy = table.create(cells, slab) })
end

return StormIsland
