--!strict
-- Rapier: anggar sungguhan. Badan menyamping, ujung bilah selalu mengarah ke lawan, tangan belakang
-- terangkat, dan hampir semua serangan berupa tusukan. Format pose sama dengan SwordConfig.

-- Tangan belakang terangkat di atas bahu sebagai penyeimbang.
local REAR = { LeftShoulder = { 0, 14, 90, -78 }, LeftElbow = { 112 }, LeftWrist = { 24 } }
-- Saat menerjang, tangan belakang terlempar lurus ke belakang.
local THROWN = { LeftShoulder = { 0, 10, 90, -66 }, LeftElbow = { 8 }, LeftWrist = { 0 } }
-- En garde: kaki kanan menunjuk lawan, kaki kiri terbuka ke samping, kedua lutut ditekuk.
local GARDE = {
	RightHip = { 46, 6 }, RightKnee = { -52 }, RightAnkle = { 8 },
	LeftHip = { -20, 6, 58 }, LeftKnee = { -50 }, LeftAnkle = { 34 },
	Root = { 0, 0, 0, 0, 0, -0.42, 0 },
}
local ADVANCE = {
	RightHip = { 58, 6 }, RightKnee = { -44 }, RightAnkle = { -8 },
	LeftHip = { -30, 6, 58 }, LeftKnee = { -34 }, LeftAnkle = { 34 },
	Root = { 0, 0, 0, 0, 0, -0.4, -0.25 },
}
local LUNGE = {
	RightHip = { 84, 6 }, RightKnee = { -82 }, RightAnkle = { 4 },
	LeftHip = { -56, 8, 50 }, LeftKnee = { -4 }, LeftAnkle = { 40 },
	Root = { 0, 0, 0, 0, 0, -1.05, -0.8 },
}
-- Fleche: kaki belakang menyilang ke depan sambil berlari menembus.
local FLECHE = {
	RightHip = { -46, 4 }, RightKnee = { -14 }, RightAnkle = { -30 },
	LeftHip = { 76, 4 }, LeftKnee = { -78 }, LeftAnkle = { 0 },
	Root = { -14, 0, 0, 0, 0, -0.45, -0.7 },
}
local function with(pose: any, ...: any): any
	for _, extra in { ... } do
		for name, value in extra do
			pose[name] = pose[name] or value
		end
	end
	return pose
end

local function garde(): any
	return { RightShoulder = { 82, -32, 13 }, RightElbow = { 17 }, RightWrist = { -88, -14, -20 }, Waist = { -2, 50 }, Neck = { 2, -48 } }
end
local function chamber(): any
	return { RightShoulder = { 74, -20, 18 }, RightElbow = { 40 }, RightWrist = { -88, -22, -16 }, Waist = { 0, 36 }, Neck = { 0, -34 } }
end
local function high(): any
	return { RightShoulder = { 102, -43, 27 }, RightElbow = { 2 }, RightWrist = { -88, -33, -21 }, Waist = { -8, 62 }, Neck = { 6, -58 } }
end
local function lowLine(): any
	return { RightShoulder = { 89, -42, 25 }, RightElbow = { 2 }, RightWrist = { -88, -25, -17 }, Waist = { -16, 60 }, Neck = { 12, -56 } }
end
local function deep(): any
	return { RightShoulder = { 100, -54, 38 }, RightElbow = { 2 }, RightWrist = { -88, -36, -13 }, Waist = { -24, 64 }, Neck = { 20, -58 } }
end
local function salute(): any
	return { RightShoulder = { 71, 12, 13 }, RightElbow = { 65 }, RightWrist = { -51, -19, -2 }, Waist = { 2, 14 }, Neck = { 0, -12 } }
end
local function swept(): any
	return { RightShoulder = { 56, -26, 8 }, RightElbow = { 2 }, RightWrist = { -88, -13, -24 }, Waist = { 0, 10 }, Neck = { 0, -8 } }
end
local STAND = { Root = { 0 }, LeftHip = { 0, 4, 50 }, LeftKnee = { 0 }, LeftAnkle = { 0 }, RightHip = { 0, -2 }, RightKnee = { 0 }, RightAnkle = { 0 } }

local Rapier: any = {
	name = "Rapier",
	equipSound = "RapierEquip",
	parrySound = "RapierParry",
	theme = { main = Color3.fromRGB(150, 78, 255), hot = Color3.fromRGB(240, 226, 255) },
	hitbox = { size = Vector3.new(4, 6, 10), offset = CFrame.new(0, 0, -5.2) },
	chargePerHit = 7,
	chargePerHeavyHit = 14,
}
Rapier.Stance = with(garde(), REAR, GARDE)

-- Tusukan cepat: tarik sedikit, luncurkan, kembali en garde.
local function jab(length: number, target: any, legs: any): any
	return {
		{ t = 0.045, ease = "Out", pose = with(chamber(), REAR, GARDE) },
		{ t = 0.1, ease = "In", pose = with(target, REAR, legs) },
		{ t = 0.14, ease = "Linear", pose = {} },
		{ t = length, ease = "Out", pose = with(garde(), REAR, GARDE) },
	}
end

Rapier.Combo = {
	{ -- 1: tusukan lurus garis atas
		length = 0.23, hitTime = 0.1, trail = { 0.06, 0.13 }, thrust = 6,
		damage = 9, knockback = 4, lunge = 12, swing = "RapierJab1", power = 0.55, tilt = 0, side = 1,
		keys = jab(0.23, high(), ADVANCE),
	},
	{ -- 2: tusukan garis bawah
		length = 0.23, hitTime = 0.1, trail = { 0.06, 0.13 }, thrust = 6,
		damage = 9, knockback = 4, lunge = 10, swing = "RapierJab2", power = 0.55, tilt = 0, side = -1,
		keys = jab(0.23, lowLine(), ADVANCE),
	},
	{ -- 3: disengage: ujung bilah memutar melewati bilah lawan, lalu menerjang
		length = 0.34, hitTime = 0.16, trail = { 0.11, 0.2 }, thrust = 7.5,
		damage = 11, knockback = 8, lunge = 22, swing = "RapierJab1", power = 0.65, tilt = 0, side = 1,
		keys = {
			{ t = 0.05, ease = "Linear", pose = with({
				RightShoulder = { 80, -18, 27 }, RightElbow = { 2 }, RightWrist = { -88, -34, -11 }, Waist = { -2, 46 }, Neck = { 2, -44 },
			}, REAR, GARDE) },
			{ t = 0.1, ease = "Linear", pose = with(chamber(), REAR, ADVANCE) },
			{ t = 0.16, ease = "In", pose = with(high(), THROWN, LUNGE) },
			{ t = 0.22, ease = "Linear", pose = {} },
			{ t = 0.34, ease = "Out", pose = with(garde(), REAR, GARDE) },
		},
	},
	{ -- 4: coupe: bilah dijentikkan ke atas lalu dicambukkan ke bahu lawan
		length = 0.3, hitTime = 0.15, trail = { 0.07, 0.2 },
		damage = 10, knockback = 6, lunge = 10, swing = "RapierWhip", power = 0.6, tilt = 72, vertical = true, side = 1,
		keys = {
			{ t = 0.08, ease = "Out", pose = with({
				RightShoulder = { 85, -36, 5 }, RightElbow = { 61 }, RightWrist = { -65, -13, -7 }, Waist = { 4, 44 }, Neck = { 0, -42 },
			}, REAR, GARDE) },
			{ t = 0.15, ease = "In", pose = with({
				RightShoulder = { 91, -41, 24 }, RightElbow = { 8 }, RightWrist = { -88, -39, -20 }, Waist = { -10, 58 }, Neck = { 8, -54 },
			}, REAR, ADVANCE) },
			{ t = 0.3, ease = "Out", pose = with(garde(), REAR, GARDE) },
		},
	},
	{ -- 5: tusukan kilat
		length = 0.19, hitTime = 0.09, trail = { 0.05, 0.12 }, thrust = 6,
		damage = 8, knockback = 4, lunge = 8, swing = "RapierJab2", power = 0.55, tilt = 0, side = -1,
		keys = jab(0.19, high(), ADVANCE),
	},
	{ -- 6: terjangan panjang
		length = 0.52, hitTime = 0.18, trail = { 0.11, 0.28 }, thrust = 10,
		damage = 25, knockback = 32, lunge = 40, swing = "RapierLunge", hitSound = "RapierPierce", heavy = true, power = 0.9, tilt = 0, side = 1,
		hitbox = { size = Vector3.new(4, 6, 12), offset = CFrame.new(0, 0, -6.2) },
		keys = {
			{ t = 0.1, ease = "Out", pose = with(chamber(), REAR, GARDE) },
			{ t = 0.18, ease = "In", pose = with(deep(), THROWN, LUNGE) },
			{ t = 0.36, ease = "Linear", pose = {} },
			{ t = 0.52, ease = "Out", pose = with(garde(), REAR, GARDE) },
		},
	},
} :: { any }

-- Serangan berat (E): fleche, berlari menembus dengan lengan terentang.
Rapier.Heavy = {
	length = 0.7, cooldown = 1.2, hitTime = 0.34, trail = { 0.22, 0.48 }, thrust = 13,
	damage = 36, knockback = 34, lunge = 74, lungeAt = 0.23,
	swing = "RapierLunge", hitSound = "RapierPierce", tilt = 0, side = 1, heavy = true, interrupt = true, windup = 0.2, power = 1,
	hitbox = { size = Vector3.new(4.5, 6, 13), offset = CFrame.new(0, 0, -6.4) },
	keys = {
		{ t = 0.15, ease = "Out", pose = with(chamber(), REAR, {
			RightHip = { 52, 6 }, RightKnee = { -82 }, RightAnkle = { 24 },
			LeftHip = { -6, 6, 58 }, LeftKnee = { -78 }, LeftAnkle = { 40 }, Root = { 0, 0, 0, 0, 0, -0.8, 0.35 },
		}) },
		{ t = 0.22, ease = "Linear", pose = {} },
		{ t = 0.31, ease = "In", pose = with(deep(), THROWN, LUNGE) },
		{ t = 0.42, ease = "Linear", pose = FLECHE },
		{ t = 0.54, ease = "Linear", pose = {} },
		{ t = 0.7, ease = "Out", pose = with(garde(), REAR, GARDE) },
	},
}

-- Parry (F): tangkisan quarte dengan gerakan pergelangan, lalu langsung riposte.
Rapier.Parry = {
	window = 0.34, heavyWindow = 0.22, cooldown = 0.65, lock = 0.3,
	clip = { length = 0.34, keys = {
		{ t = 0.05, ease = "Out", pose = with({
			RightShoulder = { 78, -6, -9 }, RightElbow = { 48 }, RightWrist = { -59, -26, -4 }, Waist = { -2, 44 }, Neck = { 2, -42 },
		}, REAR, GARDE) },
	} },
	successClip = { length = 0.42, keys = {
		{ t = 0.05, ease = "Out", pose = with({
			RightShoulder = { 86, -40, 23 }, RightElbow = { 29 }, RightWrist = { -87, 2, -32 }, Waist = { -2, 40 }, Neck = { 2, -38 },
		}, REAR, GARDE) },
		{ t = 0.14, ease = "In", pose = with(high(), REAR, ADVANCE) },
		{ t = 0.22, ease = "Linear", pose = {} },
		{ t = 0.42, ease = "Out", pose = with(garde(), REAR, GARDE) },
	} },
}

-- Finisher: hormat anggar, lalu dua belas tebasan kilat yang makin cepat dari segala arah,
-- satu tusukan "touche" yang membeku, dan petir (koreografi di FlashScene).
Rapier.Ultimate = {
	range = 22,
	slashDamage = 6,
	finalDamage = 128,
	length = 4.2,
	impactTime = 2.78,
	startDistance = 9,
	endDistance = 9,
	shockwave = 0.7,
	scene = "Flash",
	coilAt = 0.68,
	hits = { 0.98, 1.15, 1.31, 1.45, 1.58, 1.7, 1.81, 1.9, 1.98, 2.05, 2.12, 2.19 },
	toucheAt = 2.32,

	chargeClip = { length = 1, fullBody = true, keys = {
		{ t = 0.14, ease = "Out", pose = with(salute(), { LeftShoulder = { 0, 0, 0, -10 }, LeftElbow = { 10 } }, STAND) },
		{ t = 0.32, ease = "Linear", pose = {} },
		{ t = 0.42, ease = "In", pose = with(swept(), STAND) },
		{ t = 0.56, ease = "Out", pose = with(garde(), REAR, GARDE) },
	} },
	-- Merendah seperti pegas sebelum menghilang.
	coilClip = { length = 0.5, fullBody = true, keys = {
		{ t = 0.18, ease = "Out", pose = with({
			RightShoulder = { 36, -53, -1 }, RightElbow = { 48 }, RightWrist = { -88, -31, 45 }, Waist = { -24, 10 }, Neck = { 20, -8 },
			RightHip = { 70, 6 }, RightKnee = { -104 }, RightAnkle = { 26 }, LeftHip = { -14, 6, 50 }, LeftKnee = { -88 }, LeftAnkle = { 40 },
			Root = { 0, 0, 0, 0, 0, -1.25, 0.5 },
		}, THROWN) },
	} },
	-- Tiga bentuk serangan kilat, dipakai bergantian.
	flashClips = {
		{ length = 0.3, fullBody = true, keys = { { t = 0.04, ease = "Linear", pose = with(deep(), THROWN, LUNGE) } } },
		{ length = 0.3, fullBody = true, keys = {
			{ t = 0.02, ease = "Linear", pose = with({ RightShoulder = { 89, -6, -16 }, RightElbow = { 36 }, RightWrist = { -66, -37, -17 }, Waist = { -6, -20 }, Neck = { 0, 16 } }, THROWN, LUNGE) },
			{ t = 0.07, ease = "Linear", pose = { RightShoulder = { 77, 13, 6 }, RightElbow = { 9 }, RightWrist = { -88, -66, 7 }, Waist = { -12, 46 }, Neck = { 6, -40 } } },
		} },
		{ length = 0.3, fullBody = true, keys = { { t = 0.04, ease = "Linear", pose = with(high(), THROWN, FLECHE) } } },
	},
	-- Touche: berhenti total dengan ujung bilah di dada lawan.
	toucheClip = { length = 1, fullBody = true, keys = {
		{ t = 0.05, ease = "Linear", pose = with(deep(), THROWN, LUNGE) },
		{ t = 0.9, ease = "Linear", pose = {} },
	} },
	-- Kembali berdiri, mengibas bilah, lalu memberi hormat.
	restClip = { length = 1.2, fullBody = true, keys = {
		{ t = 0.24, ease = "Out", pose = with(garde(), REAR, GARDE) },
		{ t = 0.42, ease = "In", pose = with(swept(), { LeftShoulder = { 0, 0, 0, -10 }, LeftElbow = { 10 } }, STAND) },
		{ t = 0.72, ease = "Out", pose = with(salute(), STAND) },
		{ t = 1.15, ease = "Linear", pose = {} },
	} },
	-- Lawan tersentak ke segala arah sampai terpaku.
	reelClip = { length = 1.9, fullBody = true, keys = {
		{ t = 0.05, ease = "Out", pose = {
			RightShoulder = { 30, -40, 0, 30 }, RightElbow = { 40 }, LeftShoulder = { 20, 44, 0, -36 }, LeftElbow = { 30 },
			Waist = { 18, 30 }, Neck = { 20, -20 }, LeftHip = { 14, 6 }, LeftKnee = { -30 }, LeftAnkle = { 12 }, RightHip = { 4, -6 }, RightKnee = { -26 }, RightAnkle = { 18 },
			Root = { 0, 0, 0, 0, 0, -0.12, 0 },
		} },
		{ t = 0.24, ease = "Out", pose = { Waist = { -14, -34 }, Neck = { -10, 24 } } },
		{ t = 0.42, ease = "Out", pose = { Waist = { 24, 26 }, Neck = { 24, -18 } } },
		{ t = 0.58, ease = "Out", pose = { Waist = { -8, -28 }, Neck = { 10, 22 } } },
		{ t = 0.72, ease = "Out", pose = { Waist = { 26, 20 }, Neck = { 22, -14 } } },
		{ t = 0.86, ease = "Out", pose = { Waist = { 4, -26 }, Neck = { 4, 18 } } },
		{ t = 1, ease = "Out", pose = { Waist = { 28, 14 }, Neck = { 24, -10 } } },
		{ t = 1.12, ease = "Out", pose = { Waist = { 6, -16 }, Neck = { 8, 10 } } },
		{ t = 1.32, ease = "Out", pose = { Waist = { -16, 0 }, Neck = { -20, 0 } } },
		{ t = 1.8, ease = "Linear", pose = {} },
	} },
}

return Rapier
