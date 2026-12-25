--!strict
-- Semua angka yang biasa di-tuning ada di sini: damage, timing, pose, dan suara.
--
-- Format pose per sendi: { pitch, yaw, roll, lean, x, y, z } (derajat, lalu studs; boleh dipotong).
--   Lengan/kaki: pitch + = ke depan, yaw + = ke kiri, roll = putaran pada sumbu lengan.
--   Pinggang/leher: pitch - = menunduk ke depan, yaw + = menoleh ke kiri.
-- Sendi yang tidak ditulis pada sebuah keyframe memakai nilai keyframe sebelumnya.

local Config = {}

Config.DAMAGE_PLAYERS = true -- false = pedang hanya melukai zombie/NPC
Config.COMBO_RESET = 0.9 -- detik tanpa menyerang sebelum combo kembali ke tebasan 1
Config.INPUT_BUFFER = 0.25 -- klik sedikit lebih awal tetap dihitung

Config.Stance = {
	RightShoulder = { 20, -5, 0 },
	RightElbow = { 65 },
	RightWrist = { -35 },
	LeftShoulder = { 15, 0, 0, -8 },
	LeftElbow = { 40 },
}

-- Dipakai selama goyah (setelah serangannya di-parry atau diputus serangan berat).
Config.StaggerStance = {
	RightShoulder = { 38, -48, 0 },
	RightElbow = { 30 },
	RightWrist = { -30 },
	LeftShoulder = { 34, 46, 0 },
	LeftElbow = { 34 },
	Waist = { 20, 8, 0, 6 },
	Neck = { 18, -6, 0, 12 },
}

Config.ZombieStance = {
	RightShoulder = { 82, 6, 0 },
	RightElbow = { 12 },
	LeftShoulder = { 95, -4, 0 },
	LeftElbow = { 6 },
	Waist = { -8, 0, 0, 5 },
	Neck = { -6, 0, 0, 16 },
}

Config.Combo = {
	{ -- 1: tebasan mendatar kanan ke kiri
		length = 0.42,
		hitTime = 0.16,
		trail = { 0.1, 0.27 },
		damage = 20,
		knockback = 14,
		lunge = 16,
		swing = "Swing1",
		tilt = 6,
		side = 1,
		keys = {
			{ t = 0.11, ease = "Out", pose = {
				RightShoulder = { 95, -65, 20 }, RightElbow = { 35 }, RightWrist = { -15, -110 },
				LeftShoulder = { 45, 15 }, LeftElbow = { 50 },
				Waist = { -4, -38 }, Neck = { 0, 28 },
				Root = { 0, 0, 0, 0, 0, -0.12, 0 },
				LeftHip = { 24 }, LeftKnee = { -30 }, LeftAnkle = { 6 },
				RightHip = { -12 }, RightKnee = { -18 }, RightAnkle = { 28 },
			} },
			{ t = 0.2, ease = "In", pose = {
				RightShoulder = { 82, 45, 20 }, RightElbow = { 8 }, RightWrist = { -70, -110 },
				LeftShoulder = { -30, 0, 0, -18 }, LeftElbow = { 30 },
				Waist = { -10, 35 }, Neck = { 4, -25 },
				Root = { 0, 0, 0, 0, 0, -0.2, -0.15 },
				LeftHip = { 34 }, LeftKnee = { -38 }, LeftAnkle = { 4 },
				RightHip = { -24 }, RightKnee = { -14 }, RightAnkle = { 34 },
			} },
			{ t = 0.31, ease = "Out", pose = {
				RightShoulder = { 72, 64, 20 }, RightElbow = { 28 }, RightWrist = { -72, -110 },
				Waist = { -10, 43 }, Neck = { 4, -31 },
			} },
		},
	},
	{ -- 2: sabetan balik kiri ke kanan
		length = 0.42,
		hitTime = 0.17,
		trail = { 0.11, 0.28 },
		damage = 20,
		knockback = 14,
		lunge = 16,
		swing = "Swing2",
		tilt = -10,
		side = -1,
		keys = {
			{ t = 0.12, ease = "Out", pose = {
				RightShoulder = { 80, 42, 80 }, RightElbow = { 32 }, RightWrist = { -58, 10 },
				LeftShoulder = { 20, 0, 0, -20 }, LeftElbow = { 45 },
				Waist = { -6, 44 }, Neck = { 0, -32 },
				Root = { 0, 0, 0, 0, 0, -0.15, 0 },
				LeftHip = { 28 }, LeftKnee = { -34 }, LeftAnkle = { 6 },
				RightHip = { -18 }, RightKnee = { -16 }, RightAnkle = { 30 },
			} },
			{ t = 0.21, ease = "In", pose = {
				RightShoulder = { 92, -52, 80 }, RightElbow = { 8 }, RightWrist = { -70, 10 },
				LeftShoulder = { 35, 20 }, LeftElbow = { 60 },
				Waist = { -8, -34 }, Neck = { 3, 25 },
				Root = { 0, 0, 0, 0, 0, -0.2, -0.15 },
			} },
			{ t = 0.32, ease = "Out", pose = {
				RightShoulder = { 98, -72, 80 }, RightElbow = { 18 }, RightWrist = { -62, 10 },
				Waist = { -8, -42 }, Neck = { 3, 31 },
			} },
		},
	},
	{ -- 3: pukulan pamungkas dari atas kepala
		length = 0.68,
		hitTime = 0.27,
		trail = { 0.19, 0.4 },
		damage = 40,
		knockback = 38,
		lunge = 26,
		swing = "SwingHeavy",
		heavy = true,
		tilt = 78,
		vertical = true,
		keys = {
			{ t = 0.2, ease = "Out", pose = {
				RightShoulder = { 182, 4, 0 }, RightElbow = { 52 }, RightWrist = { 8, 0 },
				LeftShoulder = { 160, -18 }, LeftElbow = { 60 },
				Waist = { 16, -8 }, Neck = { -10, 6 },
				Root = { 0, 0, 0, 0, 0, 0.3, 0 },
				LeftHip = { 42 }, LeftKnee = { -60 }, LeftAnkle = { 0 },
				RightHip = { -14 }, RightKnee = { -42 }, RightAnkle = { -10 },
			} },
			{ t = 0.29, ease = "In", pose = {
				RightShoulder = { 62, 10, 0 }, RightElbow = { 6 }, RightWrist = { -72, 0 },
				LeftShoulder = { 45, -20 }, LeftElbow = { 35 },
				Waist = { -30, 8 }, Neck = { 18, -5 },
				Root = { 0, 0, 0, 0, 0, -0.42, -0.25 },
				LeftHip = { 58 }, LeftKnee = { -62 }, LeftAnkle = { 4 },
				RightHip = { -34 }, RightKnee = { -26 }, RightAnkle = { 30 },
			} },
			{ t = 0.5, ease = "Out", pose = {
				RightShoulder = { 46, 14, 0 }, RightElbow = { 12 }, RightWrist = { -66, 0 },
				Waist = { -34, 11 },
			} },
		},
	},
} :: { any }

-- Serangan berat (E): lambat, tapi memutus serangan musuh yang sedang ancang-ancang.
Config.Heavy = {
	length = 0.95,
	cooldown = 1.5,
	hitTime = 0.46,
	trail = { 0.36, 0.6 },
	damage = 45,
	knockback = 46,
	lunge = 34,
	lungeAt = 0.34,
	swing = "SwingHeavy",
	tilt = 32,
	side = 1,
	heavy = true,
	interrupt = true,
	windup = 0.34,
	keys = {
		{ t = 0.3, ease = "Out", pose = {
			RightShoulder = { 140, -62, 15 }, RightElbow = { 58 }, RightWrist = { 5, -45 },
			LeftShoulder = { 70, -20 }, LeftElbow = { 70 },
			Waist = { 6, -52 }, Neck = { 0, 40 },
			Root = { 0, 0, 0, 0, 0, -0.28, 0.2 },
			LeftHip = { 38 }, LeftKnee = { -44 }, LeftAnkle = { 6 },
			RightHip = { -10 }, RightKnee = { -44 }, RightAnkle = { 40 },
		} },
		{ t = 0.37, ease = "Out", pose = { Waist = { 8, -58 } } },
		{ t = 0.49, ease = "In", pose = {
			RightShoulder = { 60, 48, 15 }, RightElbow = { 6 }, RightWrist = { -72, -60 },
			LeftShoulder = { -40, 0, 0, -26 }, LeftElbow = { 24 },
			Waist = { -24, 48 }, Neck = { 14, -34 },
			Root = { 0, 0, 0, 0, 0, -0.4, -0.3 },
			LeftHip = { 56 }, LeftKnee = { -58 }, LeftAnkle = { 4 },
			RightHip = { -36 }, RightKnee = { -20 }, RightAnkle = { 34 },
		} },
		{ t = 0.72, ease = "Out", pose = {
			RightShoulder = { 46, 62, 15 }, RightElbow = { 20 },
			Waist = { -26, 56 }, Neck = { 14, -40 },
		} },
	},
}

-- Parry (F): menangkis serangan dari depan bila ditekan tepat sebelum kena.
Config.Parry = {
	window = 0.32, -- untuk serangan ringan
	heavyWindow = 0.2, -- serangan berat butuh waktu lebih tepat; ultimate tidak bisa ditangkis
	cooldown = 0.9, -- hanya berlaku bila parry meleset
	lock = 0.4, -- jeda sebelum boleh menyerang bila parry meleset
	stagger = 1.6, -- lama musuh goyah setelah ditangkis
	staggerBonus = 1.5, -- pengali damage ke musuh yang goyah
	charge = 25, -- isi meteran ultimate per parry
	clip = { length = 0.42, keys = {
		{ t = 0.06, ease = "Out", pose = {
			RightShoulder = { 72, 28, 0 }, RightElbow = { 62 }, RightWrist = { -30, 62 },
			LeftShoulder = { 80, -30 }, LeftElbow = { 58 },
			Waist = { -4, 14 }, Neck = { -4, -10 },
			Root = { 0, 0, 0, 0, 0, -0.15, 0.1 },
			LeftHip = { 26 }, LeftKnee = { -34 }, LeftAnkle = { 8 },
			RightHip = { -14 }, RightKnee = { -24 }, RightAnkle = { 34 },
		} },
	} },
	successClip = { length = 0.45, keys = {
		{ t = 0.07, ease = "Out", pose = {
			RightShoulder = { 108, -38, 0 }, RightElbow = { 22 }, RightWrist = { -30, 20 },
			LeftShoulder = { 30, 0, 0, -30 }, LeftElbow = { 40 },
			Waist = { 6, -26 }, Neck = { 0, 20 },
			Root = { 0, 0, 0, 0, 0, -0.1, 0.25 },
		} },
		{ t = 0.25, ease = "Out", pose = { RightShoulder = { 112, -46, 0 }, Waist = { 6, -30 } } },
	} },
}

-- glintAt = saat kilat peringatan muncul. Kilat putih: ringan. Kilat merah: berat.
Config.ZombieAttacks = {
	ZombieSwipe = {
		npc = true, length = 1, hitTime = 0.62, glintAt = 0.32, damage = 14, knockback = 26, swing = "ZombieSwing", swingAt = 0.5,
		keys = {
			{ t = 0.4, ease = "Out", pose = {
				RightShoulder = { 140, -48, 0 }, RightElbow = { 44 }, LeftShoulder = { 60, 10 }, LeftElbow = { 30 },
				Waist = { 10, -38, 0, 5 }, Neck = { -4, 28, 0, 12 },
			} },
			{ t = 0.52, ease = "Out", pose = { Waist = { 12, -44, 0, 5 } } },
			{ t = 0.65, ease = "In", pose = {
				RightShoulder = { 66, 48, 0 }, RightElbow = { 8 }, LeftShoulder = { -10, 0, 0, -20 },
				Waist = { -22, 38, 0, 0 }, Neck = { 6, -24, 0, 8 }, Root = { 0, 0, 0, 0, 0, 0, -0.7 },
			} },
			{ t = 0.8, ease = "Out", pose = { Waist = { -20, 42, 0, 0 } } },
		},
	},
	ZombieSlam = {
		npc = true, heavy = true, length = 1.4, hitTime = 0.96, glintAt = 0.62, damage = 30, knockback = 48, swing = "ZombieSwing", swingAt = 0.84,
		keys = {
			{ t = 0.6, ease = "Out", pose = {
				RightShoulder = { 178, 8, 0 }, RightElbow = { 40 }, LeftShoulder = { 178, -8, 0 }, LeftElbow = { 40 },
				Waist = { 24, 0, 0, 0 }, Neck = { 4, 0, 0, 0 }, Root = { 0, 0, 0, 0, 0, 0.1, 0.25 },
			} },
			{ t = 0.84, ease = "Out", pose = { Waist = { 30, 0, 0, 0 } } },
			{ t = 0.98, ease = "In", pose = {
				RightShoulder = { 58, 8, 0 }, RightElbow = { 6 }, LeftShoulder = { 58, -8, 0 }, LeftElbow = { 6 },
				Waist = { -40, 0, 0, 0 }, Neck = { 24, 0, 0, 0 }, Root = { 0, 0, 0, 0, 0, -0.1, -0.9 },
			} },
			{ t = 1.2, ease = "Out", pose = { Waist = { -38, 0, 0, 0 } } },
		},
	},
} :: { [string]: any }

Config.Zombie = { reach = 7.5, minDelay = 0.9, maxDelay = 1.7, slamEvery = 3 }

Config.Flinch = {
	length = 0.3,
	keys = {
		{ t = 0.05, ease = "Out", pose = {
			Waist = { 24, 16, 0, 5 }, Neck = { 22, -14, 0, 16 },
			RightShoulder = { 40, -25 }, RightElbow = { 45 },
			LeftShoulder = { 50, 25 }, LeftElbow = { 40 },
			Root = { 0, 0, 0, 0, 0, 0, 0.35 },
		} },
		{ t = 0.16, ease = "Out", pose = { Waist = { 14, 8, 0, 5 } } },
		{ t = 0.29, ease = "Out", pose = { Root = { 0 } } },
	},
}

Config.FlinchHeavy = {
	length = 0.5,
	keys = {
		{ t = 0.06, ease = "Out", pose = {
			Waist = { 44, -24, 0, 0 }, Neck = { 34, 18, 0, 10 },
			RightShoulder = { 70, -55 }, RightElbow = { 30 },
			LeftShoulder = { 80, 50 }, LeftElbow = { 30 },
			Root = { 0, 0, 0, 0, 0, -0.05, 0.9 },
		} },
		{ t = 0.24, ease = "Out", pose = { Waist = { 34, -18, 0, 0 } } },
		{ t = 0.48, ease = "Out", pose = { Waist = { 10, 0 }, Root = { 0 } } },
	},
}

-- Ultimate: diisi dengan mengenai musuh, dipicu dengan tombol R saat penuh.
Config.Ultimate = {
	chargePerHit = 12,
	chargePerHeavyHit = 20,
	range = 18, -- jarak maksimal ke musuh (studs)
	slashDamage = 10, -- tiap tebasan; tidak pernah membunuh sebelum pukulan terakhir
	finalDamage = 130,
	length = 3.6,
	impactTime = 2.62,
	startDistance = 6,
	endDistance = -7.5, -- berhenti di belakang musuh
	shockwave = 0.6,
	scene = "Lightning",
	stillAt = 1.98,

	-- Tebasan kilat. Posisi relatif ke musuh: +z = sisi penyerang, +x = kanan.
	dashes = {
		{ at = 0.56, from = Vector3.new(0, 0, 6), to = Vector3.new(1.5, 0, -6), clip = 1, tilt = 12 },
		{ at = 0.82, from = Vector3.new(-5, 0, -4.5), to = Vector3.new(5, 0, 4.5), clip = 2, tilt = -30 },
		{ at = 1.08, from = Vector3.new(6, 0, -2.5), to = Vector3.new(-6, 0, 2.5), clip = 1, tilt = 35 },
		{ at = 1.34, from = Vector3.new(-2.5, 0, 6), to = Vector3.new(2.5, 0, -6), clip = 2, tilt = -8 },
		{ at = 1.68, from = Vector3.new(0, 0, 6.5), to = Vector3.new(0, 0, -7.5), clip = 1, tilt = 3 },
	},
	dashWindup = 0.1,
	dashTime = 0.1,

	chargeClip = { length = 0.7, fullBody = true, keys = {
		{ t = 0.22, ease = "Out", pose = {
			RightShoulder = { 168, -6, 0 }, RightElbow = { 10 }, RightWrist = { -88, 0 },
			LeftShoulder = { 25, 0, 0, -28 }, LeftElbow = { 62 },
			Waist = { 8, 14 }, Neck = { 6, -12 },
			Root = { 0, 0, 0, 0, 0, -0.25, 0 },
			LeftHip = { 30, 8 }, LeftKnee = { -42 }, LeftAnkle = { 12 },
			RightHip = { -14, -14 }, RightKnee = { -26 }, RightAnkle = { 32 },
		} },
	} },
	-- Berdiri tenang membelakangi musuh.
	stillClip = { length = 1.8, fullBody = true, keys = {
		{ t = 0.3, ease = "Out", pose = {
			RightShoulder = { 25, -21, -40 }, RightElbow = { 19 }, RightWrist = { -30, -54, -36 },
			LeftShoulder = { 4, 0, 0, -8 }, LeftElbow = { 12 },
			Waist = { -10, -6 }, Neck = { -14, 4 },
			Root = { 0, 0, 0, 0, 0, -0.2, 0 },
			LeftHip = { 26, 4 }, LeftKnee = { -30 }, LeftAnkle = { 4 },
			RightHip = { -18, -8 }, RightKnee = { -16 }, RightAnkle = { 26 },
		} },
		{ t = 0.66, ease = "In", pose = { Waist = { 0, -6 }, Neck = { -4, 14 } } },
		{ t = 1.6, ease = "Out", pose = { Waist = { 2, -6 }, Neck = { 0, 20 } } },
	} },
}

-- Suara klasik milik Roblox dan Pro Sound Effects (lisensi resmi Roblox).
-- start = detik hening di awal file yang dilewati.
Config.Sounds = {
	Equip = { id = 12222225, volume = 0.6, speed = 1 },
	Swing1 = { id = 12222216, volume = 0.8, speed = 0.95, start = 0.37 },
	Swing2 = { id = 12222216, volume = 0.8, speed = 1.08, start = 0.37 },
	SwingHeavy = { id = 12222208, volume = 0.8, speed = 0.85 },
	Heartbeat = { id = 9113042060, volume = 1.4, speed = 0.7, start = 0.04 },
	ArmorGrow = { id = 9117652030, volume = 0.9, speed = 1.1, start = 0.45 },
	ArmorSnap = { id = 9116541944, volume = 0.6, speed = 0.8, start = 0.03 },
	ArmorCrack = { id = 9113542363, volume = 0.7, speed = 0.85, start = 0.09 },
	ArmorHelm = { id = 9120370628, volume = 1.3, speed = 0.8, start = 0.03 },
	ArmorBreak = { id = 9116653976, volume = 0.9, speed = 0.55 },
	Roar = { id = 9116302511, volume = 1.6, speed = 0.6, start = 0.08 },
	RoarLow = { id = 9126100633, volume = 1.5, speed = 0.85, start = 0.58 },
	GreatEquip = { id = 12222225, volume = 0.8, speed = 0.62 },
	GreatSwing1 = { id = 12222208, volume = 0.95, speed = 0.74 },
	GreatSwing2 = { id = 12222208, volume = 0.95, speed = 0.82 },
	GreatSpin = { id = 12222208, volume = 1.1, speed = 0.6 },
	GreatHit = { id = 9119746592, volume = 0.6, speed = 0.68, start = 0.09 },
	GreatSlam = { id = 9125404320, volume = 0.9, speed = 1.2, start = 0.04 },
	GreatParry = { id = 9116653976, volume = 1.2, speed = 0.75 },
	KnightEquip = { id = 9119743648, volume = 1, speed = 1.15, start = 0.04 },
	KnightSwing1 = { id = 12222216, volume = 0.55, speed = 1.4, start = 0.37 },
	KnightSwing2 = { id = 12222216, volume = 0.55, speed = 1.55, start = 0.37 },
	KnightThrust = { id = 9119747260, volume = 0.35, speed = 1.3, start = 0.32 },
	KnightPierce = { id = 9119748927, volume = 1.6, speed = 1.1, start = 0.04 },
	KnightDash = { id = 9113069900, volume = 1, speed = 1.2, start = 0.92 },
	KnightParry = { id = 9119747138, volume = 1, speed = 1.4, start = 0.04 },
	LightHalo = { id = 9113124268, volume = 0.8, speed = 1.2, start = 0.45 },
	LightSummon = { id = 9119515326, volume = 0.25, speed = 1.3, start = 0.36 },
	LightLaunch = { id = 9125647212, volume = 1.6, speed = 1.6, start = 1.26 },
	LightFall = { id = 9113069900, volume = 1.4, speed = 0.75, start = 0.92 },
	LightBurst = { id = 9116384485, volume = 0.8, speed = 0.8, start = 0.13 },
	LightFade = { id = 9113122880, volume = 0.7, speed = 1, start = 1.64 },
	RapierEquip = { id = 9119742466, volume = 1.5, speed = 1.2, start = 0.09 },
	RapierJab1 = { id = 9126013644, volume = 0.6, speed = 1.15, start = 0.12 },
	RapierJab2 = { id = 9126013811, volume = 0.7, speed = 1.3, start = 0.16 },
	RapierWhip = { id = 9119749145, volume = 0.45, speed = 1, start = 0.03 },
	RapierLunge = { id = 9119747260, volume = 0.35, speed = 1.55, start = 0.32 },
	RapierPierce = { id = 9119748927, volume = 1.6, speed = 1.3, start = 0.04 },
	RapierParry = { id = 9119747138, volume = 1, speed = 1.65, start = 0.04 },
	Arc = { id = 9114236661, volume = 0.6, speed = 1.1, start = 0.79 },
	FlashGo = { id = 9126067628, volume = 1.2, speed = 1.1, start = 0.19 },
	FlashSlash1 = { id = 9114277402, volume = 0.4, speed = 1.5, start = 0.17 },
	FlashSlash2 = { id = 9119749145, volume = 0.5, speed = 1.25, start = 0.03 },
	Thunder = { id = 9126068742, volume = 1.3, speed = 1, start = 0.36 },
	DaggerEquip = { id = 9119742466, volume = 1.2, speed = 1.6, start = 0.09 },
	DaggerSwing1 = { id = 12222216, volume = 0.5, speed = 1.8, start = 0.37 },
	DaggerSwing2 = { id = 12222216, volume = 0.5, speed = 2, start = 0.37 },
	DaggerSpin = { id = 9114159111, volume = 0.9, speed = 1.35, start = 0.26 },
	DaggerStab = { id = 9116197520, volume = 0.9, speed = 1, start = 0.02 },
	DaggerSlash1 = { id = 9116197246, volume = 1.3, speed = 1.1, start = 0.02 },
	DaggerSlash2 = { id = 9116197790, volume = 1.2, speed = 1.15, start = 0.04 },
	DaggerParry = { id = 9119747138, volume = 1, speed = 1.5, start = 0.04 },
	Smoke = { id = 9114157322, volume = 1.3, speed = 0.8, start = 0.13 },
	StealthIn = { id = 9114157322, volume = 0.7, speed = 0.62, start = 0.13 },
	ShadowHum = { id = 9125404581, volume = 1.5, speed = 0.8, start = 0.3 },
	EyeOpen = { id = 9118158113, volume = 0.5, speed = 1.3, start = 0.28 },
	ShadowDash = { id = 9116428382, volume = 0.5, speed = 1.3, start = 0.06 },
	ShadowReveal = { id = 9118158081, volume = 1.3, speed = 0.7, start = 0.21 },
	HammerEquip = { id = 9113447467, volume = 0.5, speed = 0.6, start = 0.02 },
	HammerSwing1 = { id = 12222208, volume = 0.9, speed = 0.88 },
	HammerSwing2 = { id = 12222208, volume = 0.9, speed = 0.8 },
	HammerHit = { id = 9116522142, volume = 0.8, speed = 1.1, start = 0.21 },
	HammerHeavyHit = { id = 9116521880, volume = 0.9, speed = 0.75, start = 0.21 },
	HammerParry = { id = 9113447191, volume = 0.9, speed = 0.8, start = 0.02 },
	HammerCatch = { id = 9113445305, volume = 0.6, speed = 0.7, start = 0.02 },
	HammerSpin = { id = 9119226861, volume = 1.3, speed = 1.5, start = 0.36 },
	HammerWhirl = { id = 9119706772, volume = 0.8, speed = 1.3, start = 2.11 },
	HammerLaunch = { id = 9119805150, volume = 0.8, speed = 1.3, start = 0.7 },
	HammerFall = { id = 9119805150, volume = 1, speed = 1.1, start = 0.7 },
	HammerQuake = { id = 9114086964, volume = 1, speed = 0.8, start = 0.02 },
	ShieldEquip = { id = 9119072660, volume = 0.6, speed = 0.7, start = 0.02 },
	ShieldSwing1 = { id = 12222208, volume = 0.9, speed = 0.72 },
	ShieldSwing2 = { id = 12222208, volume = 0.9, speed = 0.64 },
	ShieldHit = { id = 9119072674, volume = 1, speed = 0.75, start = 0.02 },
	ShieldHeavyHit = { id = 9116673678, volume = 0.9, speed = 0.8, start = 0.04 },
	ShieldParry = { id = 9119072660, volume = 1, speed = 1.1, start = 0.02 },
	ShieldRush = { id = 9119805150, volume = 0.8, speed = 1.2, start = 0.7 },
	ShieldSlam = { id = 9116887596, volume = 1, speed = 0.75, start = 0.28 },
	ShieldRise = { id = 9113807062, volume = 1.3, speed = 1.5, start = 0.6 },
	GuardUp = { id = 9125784769, volume = 1, speed = 1.2, start = 0.21 },
	GuardBlock = { id = 9119072674, volume = 1, speed = 0.6, start = 0.02 },
	TitanRise = { id = 9125404769, volume = 1.4, speed = 0.7, start = 0.04 },
	TitanCall = { id = 9114630421, volume = 1.4, speed = 0.7, start = 0.04 },
	TitanSwing = { id = 9119805150, volume = 1, speed = 0.7, start = 0.7 },
	TitanGong = { id = 9114630843, volume = 1.6, speed = 0.8, start = 0.28 },
	LightFade = { id = 9117248690, volume = 0.6, speed = 1.3, start = 1.26 },
	StormRumble = { id = 9126100173, volume = 1.2, speed = 0.8, start = 0.28 },
	Lightning1 = { id = 9126068434, volume = 1.2, speed = 1.05, start = 0.23 },
	Lightning2 = { id = 9126069487, volume = 1.1, speed = 1.25, start = 0.21 },
	Hit = { id = 9120643399, volume = 0.9, speed = 1 },
	Parry = { id = 9119747138, volume = 1.1, speed = 1.15, start = 0.04 },
	ParryStart = { id = 12222216, volume = 0.35, speed = 1.35, start = 0.37 },
	Glint = { id = 9116224192, volume = 0.22, speed = 1.9 },
	HeavyWindup = { id = 9125648149, volume = 0.45, speed = 1.25, start = 0.08 },
	Hurt = { id = 9113487470, volume = 0.9, speed = 1 },
	ZombieSwing = { id = 9120709477, volume = 0.7, speed = 0.8, start = 0.2 },
	Kill = { id = 9114741191, volume = 0.6, speed = 1.15, start = 0.29 },
	UltReady = { id = 9116224192, volume = 0.45, speed = 0.8 },
	UltCharge = { id = 9125648149, volume = 1, speed = 0.8, start = 0.08 },
	UltSlash = { id = 9119746751, volume = 0.45, speed = 1.1 },
	UltLeap = { id = 9120709477, volume = 1, speed = 0.9, start = 0.2 },
	UltBoom = { id = 9125404320, volume = 1.4, speed = 0.95 },
	UltGore = { id = 9114741191, volume = 0.8, speed = 1, start = 0.29 },
	HitHeavy = { id = 9119746592, volume = 0.5, speed = 0.9 },
} :: { [string]: any }

-- Senjata. Kuncinya = nama Tool di StarterPack.
Config.Weapons = {
	Pedang = {
		name = "Pedang",
		equipSound = "Equip",
		parrySound = "Parry",
		hitbox = { size = Vector3.new(8, 6, 7), offset = CFrame.new(0, 0, -4) },
		chargePerHit = Config.Ultimate.chargePerHit,
		chargePerHeavyHit = Config.Ultimate.chargePerHeavyHit,
		Stance = Config.Stance,
		Combo = Config.Combo,
		Heavy = Config.Heavy,
		Parry = Config.Parry,
		Ultimate = Config.Ultimate,
	},
	["Pedang Raksasa"] = require(script.Parent.GreatswordConfig),
	["Pedang Ksatria"] = require(script.Parent.KnightswordConfig),
	Rapier = require(script.Parent.RapierConfig),
	["Double Dagger"] = require(script.Parent.DaggerConfig),
	["Palu Petir"] = require(script.Parent.HammerConfig),
	["Tameng Besar"] = require(script.Parent.ShieldConfig),
} :: { [string]: any }

-- Setiap serangan punya id unik, misalnya "Pedang/2" atau "Pedang Raksasa/Heavy".
local attacks: { [string]: any } = table.clone(Config.ZombieAttacks)
for _, attack in attacks do
	attack.hitbox = { size = Vector3.new(8, 6, 7), offset = CFrame.new(0, 0, -4) }
end
for name, weapon in Config.Weapons do
	local function register(part: any, attack: any)
		attack.hitbox = attack.hitbox or weapon.hitbox
		attack.charge = if attack.heavy then weapon.chargePerHeavyHit else weapon.chargePerHit
		attacks[`{name}/{part}`] = attack
	end
	for i, attack in weapon.Combo do
		register(i, attack)
	end
	register("Heavy", weapon.Heavy)
	for _, part in { "Throw", "Release" } do
		if weapon[part] then
			register(part, weapon[part])
		end
	end
end

function Config.getAttack(id: string): any
	return attacks[id]
end

-- Senjata yang sedang dipegang, atau nil.
function Config.held(character: Instance?): (any, Tool?)
	for _, child in if character then character:GetChildren() else {} do
		if child:IsA("Tool") and Config.Weapons[child.Name] then
			return Config.Weapons[child.Name], child
		end
	end
	return nil, nil
end

return Config
