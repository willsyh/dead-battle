--!strict
-- Palu Petir: pukulan berat satu tangan bermuatan listrik, bisa dilempar dan kembali ke tangan.
-- Format pose sama dengan SwordConfig.

local LEFT_FOOT = {
	LeftHip = { 38, 6 }, LeftKnee = { -46 }, LeftAnkle = { 8 },
	RightHip = { -20, -12 }, RightKnee = { -28 }, RightAnkle = { 34 },
	Root = { 0, 0, 0, 0, 0, -0.28, 0 },
}
local RIGHT_FOOT = {
	RightHip = { 38, -6 }, RightKnee = { -46 }, RightAnkle = { 8 },
	LeftHip = { -20, 12 }, LeftKnee = { -28 }, LeftAnkle = { 34 },
	Root = { 0, 0, 0, 0, 0, -0.28, -0.15 },
}
local LEAP = {
	LeftHip = { 72, 4 }, LeftKnee = { -84 }, LeftAnkle = { -8 },
	RightHip = { -8, -6 }, RightKnee = { -62 }, RightAnkle = { -14 },
	Root = { 0, 0, 0, 0, 0, 0.9, 0 },
}
local WIDE = {
	LeftHip = { 12, 16 }, LeftKnee = { -22 }, LeftAnkle = { 12 },
	RightHip = { 6, -18 }, RightKnee = { -22 }, RightAnkle = { 16 },
	Root = { 0, 0, 0, 0, 0, -0.14, 0 },
}
local KNEEL = {
	LeftHip = { 78, 8 }, LeftKnee = { -84 }, LeftAnkle = { 6 },
	RightHip = { -22, -10 }, RightKnee = { -78 }, RightAnkle = { 30 },
	Root = { 0, 0, 0, 0, 0, -1.05, -0.3 },
}

local ARM: { [string]: any } = {
	guard = { { 34, 11, 2 }, { 40 }, { -37, -3, -2 } },
	right = { { 48, 1, -7 }, { 75 }, { -34, -32, -20 } },
	middle = { { 57, 12, -1 }, { 55 }, { -62, -59, -23 } },
	left = { { 56, 18, 6 }, { 46 }, { -88, -74, -6 } },
	backLeft = { { 69, 21, 54 }, { 54 }, { -85, -6, -13 } },
	backMiddle = { { 70, 29, 79 }, { 5 }, { -88, -21, -37 } },
	backRight = { { 76, 10, 88 }, { 2 }, { -88, -57, -45 } },
	low = { { 40, -2, -44 }, { 24 }, { -59, -60, -28 } },
	rising = { { 76, 11, -49 }, { 15 }, { -88, -77, 1 } },
	high = { { 104, 13, -19 }, { 16 }, { -88, -76, 24 } },
	overhead = { { 99, 7, 26 }, { 70 }, { -50, -14, -17 } },
	smash = { { 77, 17, 27 }, { 38 }, { -80, -28, -37 } },
	sky = { { 168, -6, 0 }, { 8 }, { -88, 0, 0 } },
	cock = { { 59, -5, -1 }, { 81 }, { -32, -33, -13 } },
	release = { { 73, -27, 21 }, { 61 }, { -84, -52, -34 } },
	reach = { { 88, 4, 7 }, { 12 }, { -10, 0, 0 } },
	catch = { { 67, 3, 7 }, { 52 }, { -33, 1, -9 } },
	side = { { 70, -8, 26 }, { 29 }, { -85, -12, -2 } },
	block = { { 59, 20, 22 }, { 56 }, { -49, 12, 0 } },
	shoulder = { { 33, 23, -18 }, { 55 }, { 35, 2, -4 } },
}
local OFF = {
	ready = { { 34, -8, 0 }, { 62 } },
	back = { { -34, 0, 0, -22 }, { 34 } },
	front = { { 64, -14, 0 }, { 48 } },
	open = { { 26, 0, 0, -46 }, { 26 } },
	brace = { { 82, -36, 0 }, { 54 } },
}
local function pose(arm: string, off: string, pitch: number, yaw: number, legs: any?, root: { number }?): any
	local a, o = ARM[arm], (OFF :: any)[off]
	local result: any = {
		RightShoulder = a[1], RightElbow = a[2], RightWrist = a[3],
		LeftShoulder = o[1], LeftElbow = o[2], LeftWrist = { 0 },
		Waist = { pitch, yaw }, Neck = { -pitch * 0.6, -yaw * 0.8 },
	}
	for name, value in legs or {} do
		result[name] = value
	end
	result.Root = root or result.Root
	return result
end

local Hammer: any = {
	name = "Palu Petir",
	equipSound = "HammerEquip",
	parrySound = "HammerParry",
	theme = { main = Color3.fromRGB(72, 184, 255), hot = Color3.fromRGB(234, 250, 255) },
	electric = true, -- percikan petir menggantikan goresan bilah
	skill = "Lempar",
	hitbox = { size = Vector3.new(8, 6, 7), offset = CFrame.new(0, 0, -3.8) },
	chargePerHit = 12,
	chargePerHeavyHit = 20,
}
Hammer.Stance = pose("guard", "ready", -6, -14, LEFT_FOOT)

Hammer.Combo = {
	{ -- 1: ayunan mendatar
		length = 0.5, hitTime = 0.21, trail = { 0.13, 0.32 },
		damage = 22, knockback = 24, lunge = 18, swing = "HammerSwing1", hitSound = "HammerHit", power = 1.15, tilt = 6, side = 1,
		keys = {
			{ t = 0.14, ease = "Out", pose = pose("right", "front", -4, -46, LEFT_FOOT) },
			{ t = 0.21, ease = "In", pose = pose("middle", "ready", -9, 0) },
			{ t = 0.27, ease = "Linear", pose = pose("left", "back", -14, 44) },
			{ t = 0.4, ease = "Out", pose = pose("left", "back", -14, 52) },
		},
	},
	{ -- 2: ayunan balik
		length = 0.5, hitTime = 0.21, trail = { 0.13, 0.32 },
		damage = 22, knockback = 24, lunge = 18, swing = "HammerSwing2", hitSound = "HammerHit", power = 1.15, tilt = -8, side = -1,
		keys = {
			{ t = 0.14, ease = "Out", pose = pose("backLeft", "back", -6, 48, RIGHT_FOOT) },
			{ t = 0.21, ease = "In", pose = pose("backMiddle", "ready", -10, 0) },
			{ t = 0.27, ease = "Linear", pose = pose("backRight", "front", -10, -42) },
			{ t = 0.4, ease = "Out", pose = pose("backRight", "front", -10, -50) },
		},
	},
	{ -- 3: pukulan dari bawah ke dagu
		length = 0.58, hitTime = 0.25, trail = { 0.17, 0.38 },
		damage = 28, knockback = 34, lunge = 20, swing = "HammerSwing1", hitSound = "HammerHit", power = 1.3, tilt = 84, vertical = true,
		keys = {
			{ t = 0.17, ease = "Out", pose = pose("low", "front", -26, -30, LEFT_FOOT, { 0, 0, 0, 0, 0, -0.7, 0.1 }) },
			{ t = 0.25, ease = "In", pose = pose("rising", "ready", -8, -4) },
			{ t = 0.31, ease = "Linear", pose = pose("high", "back", 14, 18, nil, { 0, 0, 0, 0, 0, 0.15, -0.2 }) },
			{ t = 0.46, ease = "Out", pose = pose("high", "back", 18, 22) },
		},
	},
	{ -- 4: melompat, menghantam tanah bersama petir
		length = 0.96, hitTime = 0.45, slamAt = 0.46, slamSize = 0.6, slamReach = 4.6, slamArcs = 7, trail = { 0.36, 0.56 },
		damage = 46, knockback = 46, lunge = 26, swing = "HammerSwing2", hitSound = "HammerHeavyHit", power = 1.5, heavy = true, tilt = 80, vertical = true,
		keys = {
			{ t = 0.28, ease = "Out", pose = pose("overhead", "open", 18, -6, LEAP) },
			{ t = 0.37, ease = "Linear", pose = pose("overhead", "open", 22, -6) },
			{ t = 0.46, ease = "In", pose = pose("smash", "back", -38, 6, KNEEL) },
			{ t = 0.74, ease = "Out", pose = pose("smash", "back", -41, 6) },
		},
	},
}

-- Serangan berat (E): memanggil petir ke palu, lalu menghantamkannya ke tanah di sekeliling.
Hammer.Heavy = {
	length = 1.22, cooldown = 2.4, hitTime = 0.68, slamAt = 0.68, slamSize = 0.95, slamReach = 3.4, slamArcs = 14, boltAt = 0.32, trail = { 0.58, 0.78 },
	damage = 62, knockback = 58, lunge = 8, lungeAt = 0.5, swing = "HammerSwing1", hitSound = "HammerHeavyHit",
	heavy = true, interrupt = true, windup = 0.3, power = 1.7, tilt = 80, vertical = true, fullBody = true,
	hitbox = { size = Vector3.new(19, 8, 19), offset = CFrame.new(0, 0, -2) },
	keys = {
		{ t = 0.2, ease = "Out", pose = pose("sky", "open", 10, 8, WIDE) },
		{ t = 0.48, ease = "Linear", pose = pose("sky", "open", 14, 8) },
		{ t = 0.58, ease = "Out", pose = pose("overhead", "open", 20, -6, LEAP) },
		{ t = 0.69, ease = "In", pose = pose("smash", "back", -40, 6, KNEEL) },
		{ t = 1, ease = "Out", pose = pose("smash", "back", -43, 6) },
	},
}

-- Lempar (Q): palu menembus musuh, lalu kembali dan mengenai lagi.
Hammer.Throw = {
	range = 42, speed = 105, release = 0.2, width = 4.5, cooldown = 5,
	damage = 20, knockback = 26, hitSound = "HammerHit", swing = "HammerSpin", catchSound = "HammerCatch",
	power = 1.2, tilt = 0, interrupt = true, length = 1.2,
	clip = { length = 1.3, keys = {
		{ t = 0.12, ease = "Out", pose = pose("cock", "front", 6, -44, LEFT_FOOT) },
		{ t = 0.21, ease = "In", pose = pose("release", "back", -20, 34) },
		{ t = 0.4, ease = "Out", pose = pose("reach", "back", -6, 16) },
	} },
	catchClip = { length = 0.3, keys = {
		{ t = 0.05, ease = "Out", pose = pose("catch", "back", 6, -16, LEFT_FOOT) },
		{ t = 0.2, ease = "Out", pose = pose("catch", "ready", 2, -10) },
	} },
}

-- Parry (F): kepala palu dipasang di depan badan.
Hammer.Parry = {
	window = 0.34, heavyWindow = 0.23, cooldown = 1, lock = 0.42,
	clip = { length = 0.44, keys = { { t = 0.06, ease = "Out", pose = pose("block", "brace", -4, 10, LEFT_FOOT) } } },
	successClip = { length = 0.44, keys = {
		{ t = 0.08, ease = "Out", pose = pose("middle", "back", -16, 6, LEFT_FOOT, { 0, 0, 0, 0, 0, -0.3, -0.4 }) },
		{ t = 0.28, ease = "Out", pose = pose("middle", "back", -14, 10) },
	} },
}

-- Finisher: badai petir. Palu menyeret musuh ke awan, lalu menghantamkannya kembali ke bumi
-- (koreografi di StormScene).
Hammer.Ultimate = {
	range = 22,
	slashDamage = 14,
	finalDamage = 169,
	length = 5.9,
	impactTime = 4.2,
	startDistance = 8,
	endDistance = 8,
	shockwave = 1.6,
	scene = "Storm",
	boltAt = 0.78,
	whirlAt = 1.12,
	releaseAt = 1.64,
	skyAt = 2.45,
	recallAt = 3.52,
	diveAt = 3.88,
	catchAt = 4.62,
	hits = { 1.82, 2.62, 2.97, 3.32 },
	height = 34,

	chargeClip = { length = 1.12, fullBody = true, keys = {
		{ t = 0.42, ease = "Out", pose = pose("sky", "open", 10, 10, WIDE) },
		{ t = 0.76, ease = "Linear", pose = pose("sky", "open", 14, 10) },
		{ t = 0.84, ease = "Out", pose = pose("sky", "open", 20, 10, WIDE, { 0, 0, 0, 0, 0, -0.3, 0 }) },
		{ t = 1.1, ease = "Linear", pose = {} },
	} },
	whirlClip = { length = 0.44, fullBody = true, keys = {
		{ t = 0.1, ease = "Out", pose = pose("side", "ready", -4, -20, LEFT_FOOT) },
		{ t = 0.3, ease = "Linear", pose = pose("side", "ready", -8, -26) },
		{ t = 0.42, ease = "Out", pose = pose("cock", "front", 8, -48) },
	} },
	throwClip = { length = 2, fullBody = true, keys = {
		{ t = 0.1, ease = "In", pose = pose("release", "back", -24, 36, LEFT_FOOT) },
		{ t = 0.4, ease = "Out", pose = pose("reach", "back", 8, 12) },
		{ t = 1.9, ease = "Linear", pose = {} },
	} },
	-- Tangan kosong terangkat ke badai, lalu ditarik turun.
	recallClip = { length = 1.2, fullBody = true, keys = {
		{ t = 0.02, ease = "Linear", pose = pose("sky", "open", 14, 6, WIDE) },
		{ t = 0.26, ease = "Linear", pose = pose("sky", "open", 18, 6) },
		{ t = 0.4, ease = "In", pose = pose("smash", "back", -22, 6, LEFT_FOOT, { 0, 0, 0, 0, 0, -0.5, 0 }) },
		{ t = 0.72, ease = "Linear", pose = {} },
		{ t = 1, ease = "Out", pose = pose("reach", "back", -2, 14) },
	} },
	endClip = { length = 1.4, fullBody = true, keys = {
		{ t = 0.06, ease = "Out", pose = pose("catch", "back", 8, -18, LEFT_FOOT) },
		{ t = 0.3, ease = "Out", pose = pose("catch", "ready", 2, -10) },
		{ t = 0.62, ease = "Out", pose = pose("shoulder", "back", 2, -8, WIDE) },
		{ t = 1.35, ease = "Linear", pose = {} },
	} },
	fearClip = { length = 1.7, fullBody = true, keys = {
		{ t = 0.3, ease = "Out", pose = {
			RightShoulder = { 96, 20, 0 }, RightElbow = { 70 }, LeftShoulder = { 96, -20, 0 }, LeftElbow = { 70 },
			Waist = { 16, 0 }, Neck = { 26, 0 }, LeftHip = { 6, 6 }, LeftKnee = { -26 }, LeftAnkle = { 14 }, RightHip = { -14, -8 }, RightKnee = { -26 }, RightAnkle = { 34 },
			Root = { 0, 0, 0, 0, 0, -0.14, 0.4 },
		} },
		{ t = 1.6, ease = "Linear", pose = {} },
	} },
	-- Terseret naik: badan tertekuk di sekitar palu.
	draggedClip = { length = 0.9, fullBody = true, keys = {
		{ t = 0.06, ease = "Out", pose = {
			RightShoulder = { 78, -24, 0 }, RightElbow = { 14 }, LeftShoulder = { 78, 24, 0 }, LeftElbow = { 14 },
			Waist = { -48, 0 }, Neck = { -30, 0 }, LeftHip = { 70, 6 }, LeftKnee = { -24 }, RightHip = { 58, -6 }, RightKnee = { -30 }, Root = { 0 },
		} },
		{ t = 0.8, ease = "Linear", pose = {} },
	} },
	-- Tersengat: badan terentang kaku.
	shockedClip = { length = 0.34, fullBody = true, keys = {
		{ t = 0.04, ease = "Out", pose = {
			RightShoulder = { 60, -80, 0 }, RightElbow = { 20 }, LeftShoulder = { 60, 80, 0 }, LeftElbow = { 20 },
			Waist = { 34, 0 }, Neck = { 38, 0 }, LeftHip = { -20, 22 }, LeftKnee = { -34 }, RightHip = { -8, -22 }, RightKnee = { -46 }, Root = { 0 },
		} },
		{ t = 0.3, ease = "Out", pose = { Waist = { 8, 14 }, Neck = { -10, 12 }, RightShoulder = { 34, -50, 0 }, LeftShoulder = { 34, 50, 0 } } },
	} },
	fallClip = { length = 0.5, fullBody = true, keys = {
		{ t = 0.06, ease = "Out", pose = {
			RightShoulder = { 120, -34, 0 }, RightElbow = { 20 }, LeftShoulder = { 120, 34, 0 }, LeftElbow = { 20 },
			Waist = { -30, 0 }, Neck = { 20, 0 }, LeftHip = { 80, 10 }, LeftKnee = { -20 }, RightHip = { 72, -10 }, RightKnee = { -26 }, Root = { 0 },
		} },
		{ t = 0.45, ease = "Linear", pose = {} },
	} },
}

return Hammer
