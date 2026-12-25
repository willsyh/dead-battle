--!strict
-- Aturan ronde PvP dan daftar map. Tiap map punya gerbang sendiri di lobby dan rondenya berjalan
-- terpisah. Keadaannya dikirim ke client lewat atribut di DeadBattle.Matches[id]:
-- State ("Waiting" | "Countdown" | "Prepare" | "Fight" | "Ended"), Time, Count, Winner.
--
-- Menambah map: bangun arenanya, isi center/spawnRadius/limit di sini, lalu jalankan ulang
-- studio/lobby.luau. Map tanpa `center` tampil sebagai gerbang tertutup.

export type Map = {
	id: string,
	name: string,
	center: Vector3?, -- titik tengah lantai arena
	spawnRadius: number?, -- jarak petarung dari tengah saat mulai
	limit: number?, -- di luar jarak ini petarung dikembalikan ke dalam arena
}

local MAPS: { Map } = {
	-- Urutan gerbang: tengah (istana), kiri, kanan.
	{ id = "Koloseum", name = "Koloseum", center = Vector3.new(0, 1, 0), spawnRadius = 46, limit = 72 },
	{ id = "Map2", name = "Map Kedua" },
	{ id = "Map3", name = "Map Ketiga" },
}

return {
	MAPS = MAPS,
	MIN_PLAYERS = 2,
	MAX_PLAYERS = 12,
	COUNTDOWN = 15, -- detik menunggu di lingkaran setelah pemain cukup
	COUNTDOWN_FULL = 5, -- dipersingkat bila semua pemain di lobby sudah siap
	PREPARE = 3, -- detik diam di arena sebelum bertarung
	FIGHT = 180, -- batas waktu; setelahnya darah terbanyak menang
	ENDED = 5, -- detik menampilkan pemenang sebelum kembali ke lobby
}
