--!strict
-- Double Dagger: dua belati, kanan digenggam biasa, kiri digenggam terbalik. Sangat dekat, sangat
-- cepat, dan beberapa serangan mengenai berkali-kali. Format pose sama dengan SwordConfig.

local LEFT_FOOT = {
	LeftHip = { 46, 6 }, LeftKnee = { -60 }, LeftAnkle = { 14 },
	RightHip = { -14, -12 }, RightKnee = { -46 }, RightAnkle = { 38 },
	Root = { 0, 0, 0, 0, 0, -0.45, 0 },
}
local RIGHT_FOOT = {
	RightHip = { 46, -6 }, RightKnee = { -60 }, RightAnkle = { 14 },
	LeftHip = { -14, 12 }, LeftKnee = { -46 }, LeftAnkle = { 38 },
	Root = { 0, 0, 0, 0, 0, -0.45, -0.2 },
}
local TUCK = {
	LeftHip = { 88, 6 }, LeftKnee = { -110 }, LeftAnkle = { -14 },
	RightHip = { 62, -6 }, RightKnee = { -112 }, RightAnkle = { -18 },
	Root = { 0, 0, 0, 0, 0, 0.7, -0.2 },
}

local RIGHT: { [string]: any } = {
	guard = { { 52, 14, 15 }, { 47 }, { -51, -6, -6 } },
	windup = { { 52, 8, -14 }, { 73 }, { -39, -30, -28 } },
	middle = { { 65, 14, -6 }, { 49 }, { -67, -54, -23 } },
	finish = { { 63, 26, 3 }, { 35 }, { -88, -70, -5 } },
	open = { { 68, -26, -4 }, { 88 }, { -59, -45, -15 } },
	cross = { { 64, 40, 24 }, { 43 }, { -83, -61, -27 } },
	wide = { { 50, -38, -16 }, { 64 }, { -75, -61, -23 } },
	raise = { { 100, 12, 8 }, { 34 }, { -80, -81, -45 } },
	stab = { { 85, 22, 32 }, { 28 }, { -85, -55, -39 } },
	block = { { 53, 21, 25 }, { 59 }, { -45, 8, 4 } },
}
local LEFT: { [string]: any } = {
	guard = { { 67, -12, -51 }, { 66 }, { -86, 31, -45 } },
	windup = { { 65, 5, -87 }, { 65 }, { -88, 60, -45 } },
	middle = { { 67, -9, -94 }, { 84 }, { -88, 57, -45 } },
	finish = { { 63, -15, -110 }, { 95 }, { -88, 62, -45 } },
	open = { { 81, 16, 11 }, { 113 }, { -47, 17, -45 } },
	cross = { { 46, -50, -24 }, { 88 }, { 8, 8, -44 } },
	wide = { { 72, 43, -52 }, { 125 }, { -88, 42, -45 } },
	raise = { { 96, -8, -13 }, { 77 }, { -50, 33, -17 } },
	stab = { { 60, -28, -18 }, { 94 }, { -28, 25, -45 } },
	block = { { 89, -29, -43 }, { 51 }, { -66, 31, -15 } },
}
local function pose(right: string, left: string, pitch: number, yaw: number, legs: any?, root: { number }?): any
	local r, l = RIGHT[right], LEFT[left]
	local result = {
		RightShoulder = r[1], RightElbow = r[2], RightWrist = r[3],
		LeftShoulder = l[1], LeftElbow = l[2], LeftWrist = l[3],
		Waist = { pitch, yaw }, Neck = { -pitch * 0.6, -yaw * 0.8 },
	}
	for name, value in legs or {} do
		result[name] = value
	end
	result.Root = root or result.Root
	return result
end

local Dagger: any = {
	name = "Double Dagger",
	equipSound = "DaggerEquip",
	parrySound = "DaggerParry",
	skill = "Selinap",
	theme = { main = Color3.fromRGB(24, 214, 128), hot = Color3.fromRGB(214, 255, 234) },
	hitbox = { size = Vector3.new(7, 6, 6), offset = CFrame.new(0, 0, -3.4) },
	chargePerHit = 5,
	chargePerHeavyHit = 6,
}
Dagger.Stance = pose("guard", "guard", -10, -8, LEFT_FOOT)

Dagger.Combo = {
	{ -- 1: sabetan belati kanan
		length = 0.21, hitTime = 0.09, trail = { 0.045, 0.15 }, hand = "Right",
		damage = 8, knockback = 4, lunge = 14, swing = "DaggerSwing1", power = 0.55, tilt = 12, side = 1,
		keys = {
			{ t = 0.05, ease = "Out", pose = pose("windup", "guard", -4, -40, LEFT_FOOT) },
			{ t = 0.09, ease = "In", pose = pose("middle", "guard", -8, 0) },
			{ t = 0.13, ease = "Linear", pose = pose("finish", "guard", -12, 38) },
			{ t = 0.19, ease = "Out", pose = pose("finish", "guard", -12, 44) },
		},
	},
	{ -- 2: sabetan belati kiri
		length = 0.21, hitTime = 0.09, trail = { 0.045, 0.15 }, hand = "Left",
		damage = 8, knockback = 4, lunge = 14, swing = "DaggerSwing2", power = 0.55, tilt = -12, side = -1,
		keys = {
			{ t = 0.05, ease = "Out", pose = pose("guard", "windup", -6, 38, RIGHT_FOOT) },
			{ t = 0.09, ease = "In", pose = pose("guard", "middle", -8, 0) },
			{ t = 0.13, ease = "Linear", pose = pose("guard", "finish", -10, -38) },
			{ t = 0.19, ease = "Out", pose = pose("guard", "finish", -10, -44) },
		},
	},
	{ -- 3: sayatan silang dua belati
		length = 0.3, hitTime = 0.15, trail = { 0.09, 0.22 }, cross = true,
		damage = 14, knockback = 8, lunge = 16, swing = "DaggerSwing1", power = 0.75, tilt = 48, vertical = true, side = 1,
		keys = {
			{ t = 0.09, ease = "Out", pose = pose("open", "open", 8, 0, LEFT_FOOT) },
			{ t = 0.155, ease = "In", pose = pose("cross", "cross", -26, 0) },
			{ t = 0.25, ease = "Out", pose = pose("cross", "cross", -30, 0) },
		},
	},
	{ -- 4: berputar, mengenai tiga kali
		length = 0.44, hitTime = 0.14, hitTimes = { 0.14, 0.25, 0.36 }, trail = { 0.07, 0.4 },
		damage = 5, knockback = 4, lunge = 14, swing = "DaggerSpin", power = 0.5, tilt = 4, side = 1,
		hitbox = { size = Vector3.new(9, 6, 9), offset = CFrame.new(0, 0, -1.6) },
		keys = {
			{ t = 0.07, ease = "Out", pose = pose("wide", "wide", -6, -30, LEFT_FOOT) },
			{ t = 0.4, ease = "Linear", pose = pose("wide", "wide", -10, 20, nil, { 0, 360, 0, 0, 0, -0.45, 0 }) },
		},
	},
	{ -- 5: melompat dan menghunjamkan kedua belati
		length = 0.52, hitTime = 0.23, trail = { 0.15, 0.3 },
		damage = 22, knockback = 32, lunge = 24, swing = "DaggerSwing2", hitSound = "DaggerStab", heavy = true, power = 0.9, tilt = 80, vertical = true,
		keys = {
			{ t = 0.13, ease = "Out", pose = pose("raise", "raise", 16, 0, TUCK) },
			{ t = 0.23, ease = "In", pose = pose("stab", "stab", -36, 0, LEFT_FOOT, { 0, 0, 0, 0, 0, -0.8, -0.3 }) },
			{ t = 0.4, ease = "Out", pose = pose("stab", "stab", -40, 0) },
		},
	},
} :: { any }

-- Serangan berat (E): pusaran belati yang melaju, empat pukulan beruntun.
Dagger.Heavy = {
	length = 0.86, cooldown = 1.4, hitTime = 0.28, hitTimes = { 0.28, 0.38, 0.48, 0.61 }, trail = { 0.2, 0.68 },
	damage = 10, knockback = 12, lunge = 60, lungeAt = 0.2,
	swing = "DaggerSpin", tilt = 8, side = 1, heavy = true, interrupt = true, windup = 0.18, power = 0.6,
	hitbox = { size = Vector3.new(9, 6, 9), offset = CFrame.new(0, 0, -2.6) },
	keys = {
		{ t = 0.16, ease = "Out", pose = pose("wide", "wide", -18, -44, LEFT_FOOT, { 0, 0, 0, 0, 0, -0.9, 0.3 }) },
		{ t = 0.5, ease = "Linear", pose = pose("wide", "wide", -12, 0, nil, { 0, 720, 0, 0, 0, -0.3, -0.2 }) },
		{ t = 0.55, ease = "Out", pose = pose("open", "open", 8, 0, nil, { 0, 720, 0, 0, 0, -0.2, -0.2 }) },
		{ t = 0.62, ease = "In", pose = pose("cross", "cross", -28, 0, nil, { 0, 720, 0, 0, 0, -0.6, -0.4 }) },
		{ t = 0.78, ease = "Out", pose = pose("cross", "cross", -32, 0) },
	},
}

-- Parry (F): kedua bilah disilangkan, lalu dihentak terbuka.
Dagger.Parry = {
	window = 0.32, heavyWindow = 0.18, cooldown = 0.7, lock = 0.3,
	clip = { length = 0.34, keys = { { t = 0.05, ease = "Out", pose = pose("block", "block", -4, 0, LEFT_FOOT) } } },
	successClip = { length = 0.36, keys = {
		{ t = 0.07, ease = "Out", pose = pose("open", "open", 10, 0, LEFT_FOOT) },
		{ t = 0.24, ease = "Out", pose = pose("open", "open", 14, 0) },
	} },
}

-- Menyelinap (Q): menjadi bayangan. Musuh kehilangan jejak, langkah lebih cepat, dan pukulan
-- pertama dari kegelapan jauh lebih sakit. Berakhir saat menyerang, terluka, atau waktunya habis.
Dagger.Stealth = {
	duration = 4.5,
	cooldown = 9,
	bonus = 2.5,
	speed = 1.35,
	Stance = pose("guard", "guard", -26, -14, LEFT_FOOT, { 0, 0, 0, 0, 0, -0.95, 0 }),
}

-- Finisher: menghilang di balik asap, lima bayangan mengeroyok, lalu muncul di belakang musuh
-- (koreografi di ShadowScene).
Dagger.Ultimate = {
	range = 20,
	slashDamage = 9,
	finalDamage = 141,
	length = 5,
	impactTime = 3.42,
	startDistance = 7,
	endDistance = -7.5,
	endTurn = math.pi, -- mendarat menghadap musuh
	shockwave = 0.5,
	scene = "Shadow",
	vanishAt = 0.56,
	eyesAt = 0.92,
	hits = { 1.64, 1.77, 1.9, 2.03, 2.16, 2.68 },
	behindAt = 2.86,

	chargeClip = { length = 0.8, fullBody = true, keys = {
		{ t = 0.14, ease = "Out", pose = pose("block", "block", -6, 0, LEFT_FOOT) },
		{ t = 0.32, ease = "Linear", pose = {} },
		{ t = 0.42, ease = "Out", pose = pose("open", "open", 10, 0) },
		{ t = 0.52, ease = "In", pose = pose("cross", "cross", -34, 0, LEFT_FOOT, { 0, 0, 0, 0, 0, -0.9, 0 }) },
	} },
	waitClip = { length = 9, fullBody = true, keys = {
		{ t = 0.02, ease = "Linear", pose = pose("guard", "guard", -20, -8, LEFT_FOOT, { 0, 0, 0, 0, 0, -0.9, 0 }) },
		{ t = 8.9, ease = "Linear", pose = {} },
	} },
	-- Bentuk serangan bayangan, dipakai bergantian.
	shadowClips = {
		{ length = 0.6, fullBody = true, keys = {
			{ t = 0.06, ease = "Out", pose = pose("open", "open", 6, 0, RIGHT_FOOT) },
			{ t = 0.12, ease = "In", pose = pose("cross", "cross", -30, 0, LEFT_FOOT) },
			{ t = 0.5, ease = "Linear", pose = {} },
		} },
		{ length = 0.6, fullBody = true, keys = {
			{ t = 0.06, ease = "Out", pose = pose("windup", "guard", -6, -40, RIGHT_FOOT) },
			{ t = 0.13, ease = "In", pose = pose("finish", "guard", -14, 40, LEFT_FOOT) },
			{ t = 0.5, ease = "Linear", pose = {} },
		} },
	},
	leapClip = { length = 0.7, fullBody = true, keys = {
		{ t = 0.1, ease = "Out", pose = pose("raise", "raise", 16, 0, TUCK) },
		{ t = 0.22, ease = "In", pose = pose("stab", "stab", -36, 0, LEFT_FOOT) },
		{ t = 0.6, ease = "Linear", pose = {} },
	} },
	-- Di belakang musuh: terangkat pelan, lalu sayatan silang.
	behindClip = { length = 0.76, fullBody = true, keys = {
		{ t = 0.01, ease = "Linear", pose = pose("open", "open", 4, 0, LEFT_FOOT) },
		{ t = 0.48, ease = "Out", pose = pose("open", "open", 18, 0, nil, { 0, 0, 0, 0, 0, 0.1, 0 }) },
		{ t = 0.57, ease = "In", pose = pose("cross", "cross", -30, 0, nil, { 0, 0, 0, 0, 0, -0.6, -0.4 }) },
		{ t = 0.7, ease = "Out", pose = pose("cross", "cross", -34, 0) },
	} },
	-- Salto ke belakang, mendarat rendah, lalu mengibas kedua belati.
	flipClip = { length = 1.4, fullBody = true, keys = {
		{ t = 0.12, ease = "Linear", pose = pose("guard", "guard", -30, 0, TUCK, { 80, 0, 0, 0, 0, 0.4, 0 }) },
		{ t = 0.42, ease = "Linear", pose = pose("guard", "guard", -30, 0, TUCK, { 330, 0, 0, 0, 0, 0.3, 0 }) },
		{ t = 0.52, ease = "Out", pose = pose("wide", "guard", -34, 0, LEFT_FOOT, { 360, 0, 0, 0, 0, -1.1, 0 }) },
		{ t = 0.85, ease = "Linear", pose = {} },
		{ t = 1, ease = "Out", pose = pose("wide", "wide", -4, 0, LEFT_FOOT, { 360, 0, 0, 0, 0, -0.45, 0 }) },
		{ t = 1.35, ease = "Linear", pose = {} },
	} },
	-- Musuh menoleh ke sana kemari mencari penyerangnya.
	waryClip = { length = 1.05, fullBody = true, keys = {
		{ t = 0.2, ease = "Out", pose = {
			RightShoulder = { 40, 14, 0 }, RightElbow = { 60 }, LeftShoulder = { 44, -14, 0 }, LeftElbow = { 64 },
			Waist = { -8, 34 }, Neck = { 0, 40 }, LeftHip = { 20, 8 }, LeftKnee = { -30 }, LeftAnkle = { 10 }, RightHip = { 0, -10 }, RightKnee = { -24 }, RightAnkle = { 22 },
			Root = { 0, 0, 0, 0, 0, -0.12, 0 },
		} },
		{ t = 0.42, ease = "Linear", pose = {} },
		{ t = 0.58, ease = "Out", pose = { Waist = { -8, -36 }, Neck = { 0, -44 } } },
		{ t = 0.95, ease = "Linear", pose = {} },
	} },
	-- Tersadar ada yang berdiri di belakangnya.
	chillClip = { length = 0.8, fullBody = true, keys = {
		{ t = 0.12, ease = "Out", pose = {
			RightShoulder = { 14, 0, 0, 16 }, RightElbow = { 40 }, LeftShoulder = { 14, 0, 0, -16 }, LeftElbow = { 40 },
			Waist = { -14, 0 }, Neck = { -14, 0 }, LeftHip = { 14, 8 }, LeftKnee = { -28 }, RightHip = { 6, -8 }, RightKnee = { -28 }, Root = { 0, 0, 0, 0, 0, -0.15, 0 },
		} },
		{ t = 0.5, ease = "Out", pose = { Waist = { 4, 18 }, Neck = { 6, 34 } } },
	} },
}

return Dagger
