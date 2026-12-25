--!strict
-- Tameng Besar: perisai menara yang dipakai memukul, menyeruduk, dan menahan serangan.
-- Format pose sama dengan SwordConfig. leftHand = titik genggam tangan kiri di gagang (studs).

local GRIP = -0.42

local LEFT_FOOT = {
	LeftHip = { 40, 6 }, LeftKnee = { -50 }, LeftAnkle = { 10 },
	RightHip = { -22, -12 }, RightKnee = { -28 }, RightAnkle = { 34 },
	Root = { 0, 0, 0, 0, 0, -0.32, 0 },
}
local RIGHT_FOOT = {
	RightHip = { 40, -6 }, RightKnee = { -50 }, RightAnkle = { 10 },
	LeftHip = { -22, 12 }, LeftKnee = { -28 }, LeftAnkle = { 34 },
	Root = { 0, 0, 0, 0, 0, -0.32, -0.2 },
}
local DEEP = {
	LeftHip = { 62, 8 }, LeftKnee = { -74 }, LeftAnkle = { 12 },
	RightHip = { -30, -12 }, RightKnee = { -34 }, RightAnkle = { 40 },
	Root = { 0, 0, 0, 0, 0, -0.7, -0.35 },
}
local TALL = {
	LeftHip = { 14, 12 }, LeftKnee = { -20 }, LeftAnkle = { 8 },
	RightHip = { 2, -14 }, RightKnee = { -18 }, RightAnkle = { 16 },
	Root = { 0, 0, 0, 0, 0, -0.1, 0 },
}

local ARM: { [string]: any } = {
	guard = { { 47, 41, -9 }, { 45 }, { -5, 5, 3 } },
	coil = { { 37, 47, -16 }, { 50 }, { 6, 6, 4 } },
	bash = { { 71, 20, -16 }, { 53 }, { -21, 19, -1 } },
	rimRight = { { 52, 19, -29 }, { 58 }, { -23, -20, -35 } },
	rimMiddle = { { 75, 16, 7 }, { 34 }, { -79, -28, -36 } },
	rimLeft = { { 78, 21, 35 }, { 30 }, { -88, -36, -16 } },
	swatLeft = { { 64, 43, -58 }, { 73 }, { -11, 34, 17 } },
	swatMiddle = { { 85, 47, -61 }, { 71 }, { -17, 48, 22 } },
	swatRight = { { 100, 50, -62 }, { 66 }, { -24, 60, 27 } },
	raise = { { 96, 28, 17 }, { 41 }, { -53, -1, -19 } },
	plant = { { 57, 37, -21 }, { 58 }, { 3, 13, 13 } },
	charge = { { 63, 50, -7 }, { 53 }, { -25, 17, 0 } },
	wall = { { 54, 44, -29 }, { 46 }, { 0, 14, 11 } },
	block = { { 69, 29, -18 }, { 48 }, { -18, 20, 0 } },
}
local OFF: { [string]: any } = {
	hold = { { -6, 0, 0, -16 }, { 44 } }, -- di samping badan; saat memukul, leftHand menariknya ke gagang
	back = { { -30, 0, 0, -22 }, { 36 } },
	front = { { 60, -16, 0 }, { 50 } },
	open = { { 24, 0, 0, -44 }, { 28 } },
}
local function pose(arm: string, off: string, pitch: number, yaw: number, legs: any?, root: { number }?): any
	local a, o = ARM[arm], OFF[off]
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

local Shield: any = {
	name = "Tameng Besar",
	equipSound = "ShieldEquip",
	parrySound = "ShieldParry",
	theme = { main = Color3.fromRGB(255, 176, 56), hot = Color3.fromRGB(255, 242, 206) },
	blunt = true, -- ledakan percikan menggantikan goresan bilah
	skill = "Benteng",
	hitbox = { size = Vector3.new(8, 7, 6.5), offset = CFrame.new(0, 0, -3.6) },
	chargePerHit = 12,
	chargePerHeavyHit = 18,
}
Shield.Stance = pose("guard", "hold", -5, -22, LEFT_FOOT)

Shield.Combo = {
	{ -- 1: dorongan muka perisai
		length = 0.44, hitTime = 0.17, trail = { 0.11, 0.24 }, leftHand = GRIP, thrust = 5,
		damage = 18, knockback = 30, lunge = 24, swing = "ShieldSwing1", hitSound = "ShieldHit", power = 1.1, tilt = 0, vertical = true,
		keys = {
			{ t = 0.1, ease = "Out", pose = pose("coil", "hold", -2, -36, LEFT_FOOT) },
			{ t = 0.17, ease = "In", pose = pose("bash", "hold", -15, 16, DEEP) },
			{ t = 0.32, ease = "Out", pose = pose("bash", "hold", -17, 20) },
		},
	},
	{ -- 2: sabetan tepi atas perisai
		length = 0.54, hitTime = 0.23, trail = { 0.15, 0.34 },
		damage = 22, knockback = 24, lunge = 18, swing = "ShieldSwing2", hitSound = "ShieldHit", power = 1.2, tilt = 6, side = 1,
		keys = {
			{ t = 0.15, ease = "Out", pose = pose("rimRight", "front", -4, -50, RIGHT_FOOT) },
			{ t = 0.23, ease = "In", pose = pose("rimMiddle", "front", -9, 0) },
			{ t = 0.29, ease = "Linear", pose = pose("rimLeft", "back", -14, 44) },
			{ t = 0.43, ease = "Out", pose = pose("rimLeft", "back", -14, 52) },
		},
	},
	{ -- 3: tamparan balik dengan muka perisai
		length = 0.54, hitTime = 0.23, trail = { 0.15, 0.34 },
		damage = 22, knockback = 32, lunge = 18, swing = "ShieldSwing1", hitSound = "ShieldHit", power = 1.2, tilt = -6, side = -1,
		keys = {
			{ t = 0.15, ease = "Out", pose = pose("swatLeft", "back", -6, 46, LEFT_FOOT) },
			{ t = 0.23, ease = "In", pose = pose("swatMiddle", "back", -8, 0) },
			{ t = 0.29, ease = "Linear", pose = pose("swatRight", "front", -10, -40) },
			{ t = 0.43, ease = "Out", pose = pose("swatRight", "front", -10, -48) },
		},
	},
	{ -- 4: ujung perisai ditancapkan ke tanah
		length = 0.98, hitTime = 0.44, slamAt = 0.45, slamSize = 0.7, slamReach = 3.2, trail = { 0.36, 0.52 }, leftHand = GRIP,
		damage = 44, knockback = 50, lunge = 22, swing = "ShieldSwing2", hitSound = "ShieldHeavyHit", power = 1.5, heavy = true, tilt = 84, vertical = true,
		hitbox = { size = Vector3.new(11, 7, 10), offset = CFrame.new(0, 0, -3.4) },
		keys = {
			{ t = 0.28, ease = "Out", pose = pose("raise", "hold", 16, -4, TALL, { 0, 0, 0, 0, 0, 0.25, 0 }) },
			{ t = 0.36, ease = "Linear", pose = pose("raise", "hold", 19, -4) },
			{ t = 0.45, ease = "In", pose = pose("plant", "hold", -34, 4, DEEP) },
			{ t = 0.76, ease = "Out", pose = pose("plant", "hold", -37, 4) },
		},
	},
}

-- Serangan berat (E): menyeruduk sambil berlindung, menghantam beruntun sepanjang jalan.
Shield.Heavy = {
	length = 1, cooldown = 2.6, hitTime = 0.34, hitTimes = { 0.34, 0.48, 0.68 }, trail = { 0.26, 0.72 }, leftHand = GRIP, thrust = 7,
	damage = 20, knockback = 34, lunge = 92, lungeAt = 0.26, swing = "ShieldRush", hitSound = "ShieldHeavyHit",
	heavy = true, interrupt = true, windup = 0.24, power = 1, tilt = 0, vertical = true,
	keys = {
		{ t = 0.2, ease = "Out", pose = pose("charge", "hold", -14, -26, DEEP, { 0, 0, 0, 0, 0, -0.8, 0.4 }) },
		{ t = 0.28, ease = "In", pose = pose("charge", "hold", -26, -16, DEEP) },
		{ t = 0.58, ease = "Linear", pose = pose("charge", "hold", -28, -14) },
		{ t = 0.68, ease = "In", pose = pose("bash", "hold", -18, 18) },
		{ t = 0.86, ease = "Out", pose = pose("bash", "hold", -20, 22) },
	},
}

-- Benteng (Q): menahan semua serangan dari depan sambil berjalan pelan. Damage yang ditahan
-- disimpan, lalu dilepas sebagai gelombang kejut saat waktunya habis atau tombol serang ditekan.
Shield.Guard = {
	duration = 3, cooldown = 8, speed = 0.45,
	Stance = pose("wall", "hold", -10, 0, DEEP, { 0, 0, 0, 0, 0, -0.55, 0 }),
}
Shield.Release = {
	length = 0.55, hitTime = 0.13, leftHand = GRIP, maxStored = 90,
	damage = 18, knockback = 60, swing = "ShieldRush", hitSound = "ShieldHeavyHit",
	heavy = true, interrupt = true, power = 1.4, tilt = 0, vertical = true, trail = { 0, 0.1 },
	hitbox = { size = Vector3.new(16, 8, 16), offset = CFrame.new(0, 0, -3) },
	keys = {
		{ t = 0.05, ease = "Out", pose = pose("coil", "hold", -4, -16, DEEP) },
		{ t = 0.13, ease = "In", pose = pose("bash", "hold", -20, 14, DEEP) },
		{ t = 0.38, ease = "Out", pose = pose("bash", "hold", -22, 18) },
	},
}

-- Parry (F): jendela paling lebar dari semua senjata.
Shield.Parry = {
	window = 0.42, heavyWindow = 0.3, cooldown = 1.1, lock = 0.45,
	clip = { length = 0.5, leftHand = GRIP, keys = { { t = 0.06, ease = "Out", pose = pose("block", "hold", -6, 14, LEFT_FOOT) } } },
	successClip = { length = 0.44, leftHand = GRIP, keys = {
		{ t = 0.07, ease = "Out", pose = pose("bash", "hold", -18, 18, DEEP) },
		{ t = 0.28, ease = "Out", pose = pose("bash", "hold", -16, 20) },
	} },
}

-- Finisher: titan penjaga dari cahaya meniru gerakan pemegang tameng (koreografi di TitanScene).
Shield.Ultimate = {
	range = 20,
	slashDamage = 15,
	finalDamage = 185,
	length = 6.2,
	impactTime = 4.06,
	startDistance = 9,
	endDistance = 9,
	shockwave = 2,
	scene = "Titan",
	plantAt = 0.56,
	wallsAt = 0.84,
	hits = { 1.42, 1.72, 2.02 },
	titanAt = 2.24,
	raiseAt = 3.2,
	fadeAt = 4.6,
	standAt = 5.15,
	titanBehind = 1.2,

	chargeClip = { length = 3.3, fullBody = true, leftHand = GRIP, keys = {
		{ t = 0.34, ease = "Out", pose = pose("raise", "hold", 16, -4, TALL) },
		{ t = 0.46, ease = "Linear", pose = pose("raise", "hold", 19, -4) },
		{ t = 0.56, ease = "In", pose = pose("plant", "hold", -34, 4, DEEP) },
		{ t = 1.1, ease = "Out", pose = pose("wall", "hold", -8, 0, LEFT_FOOT) },
		{ t = 3.2, ease = "Linear", pose = {} },
	} },
	titanIdleClip = { length = 1.4, fullBody = true, leftHand = GRIP, keys = {
		{ t = 0.02, ease = "Linear", pose = pose("wall", "hold", -14, 0, LEFT_FOOT) },
		{ t = 0.9, ease = "Out", pose = pose("wall", "hold", -4, 0, LEFT_FOOT) },
		{ t = 1.3, ease = "Linear", pose = {} },
	} },
	-- Dimainkan penyerang dan titan bersamaan.
	judgeClip = { length = 2, fullBody = true, leftHand = GRIP, keys = {
		{ t = 0.4, ease = "Out", pose = pose("raise", "hold", 14, -4, TALL) },
		{ t = 0.7, ease = "Linear", pose = pose("raise", "hold", 20, -4) },
		{ t = 0.86, ease = "In", pose = pose("plant", "hold", -34, 4, DEEP) },
		{ t = 1.9, ease = "Out", pose = pose("plant", "hold", -37, 4) },
	} },
	endClip = { length = 1.1, fullBody = true, keys = {
		{ t = 0.4, ease = "Out", pose = pose("swatRight", "back", 2, -22, TALL) },
		{ t = 1, ease = "Linear", pose = {} },
	} },
	trappedClip = { length = 1.4, fullBody = true, keys = {
		{ t = 0.1, ease = "Out", pose = {
			RightShoulder = { 70, -30, 0 }, RightElbow = { 70 }, LeftShoulder = { 70, 30, 0 }, LeftElbow = { 70 },
			Waist = { 6, 30 }, Neck = { 6, 34 }, LeftHip = { 16, 8 }, LeftKnee = { -30 }, LeftAnkle = { 14 }, RightHip = { 0, -10 }, RightKnee = { -26 }, RightAnkle = { 24 },
			Root = { 0, 0, 0, 0, 0, -0.14, 0 },
		} },
		{ t = 0.34, ease = "Out", pose = { Waist = { 6, -30 }, Neck = { 6, -36 } } },
		{ t = 1.3, ease = "Linear", pose = {} },
	} },
	squeezedClip = { length = 0.4, fullBody = true, keys = {
		{ t = 0.04, ease = "Out", pose = {
			RightShoulder = { 58, 24, 0 }, RightElbow = { 110 }, LeftShoulder = { 58, -24, 0 }, LeftElbow = { 110 },
			Waist = { -16, 0 }, Neck = { 30, 0 }, LeftHip = { 34, 2 }, LeftKnee = { -60 }, LeftAnkle = { 26 }, RightHip = { 28, -2 }, RightKnee = { -56 }, RightAnkle = { 28 },
			Root = { 0, 0, 0, 0, 0, -0.45, 0 },
		} },
		{ t = 0.34, ease = "Out", pose = { Waist = { -6, 0 }, Neck = { 10, 0 } } },
	} },
	aweClip = { length = 1.9, fullBody = true, keys = {
		{ t = 0.3, ease = "Out", pose = {
			RightShoulder = { 110, 16, 0 }, RightElbow = { 66 }, LeftShoulder = { 116, -16, 0 }, LeftElbow = { 60 },
			Waist = { 22, 0 }, Neck = { 34, 0 }, LeftHip = { 10, 6 }, LeftKnee = { -40 }, LeftAnkle = { 24 }, RightHip = { -10, -8 }, RightKnee = { -40 }, RightAnkle = { 40 },
			Root = { 0, 0, 0, 0, 0, -0.3, 0.3 },
		} },
		{ t = 1.8, ease = "Linear", pose = {} },
	} },
}

return Shield
