--!strict
-- Pedang Raksasa: lambat, jangkauan jauh, hampir semua gerakan memakai dua tangan.
-- Format pose sama dengan SwordConfig. leftHand = titik genggam tangan kiri di sepanjang gagang
-- (studs dari tangan kanan; minus = ke arah pommel, plus = ke arah bilah).

local GRIP = -0.85

local LOW_LEFT = { LeftHip = { 40, 6 }, LeftKnee = { -48 }, LeftAnkle = { 8 } }
local function legs(pose: any): any
	for name, value in LOW_LEFT do
		pose[name] = pose[name] or value
	end
	pose.RightHip = pose.RightHip or { -26, -10 }
	pose.RightKnee = pose.RightKnee or { -24 }
	pose.RightAnkle = pose.RightAnkle or { 34 }
	return pose
end

local Greatsword: any = {
	name = "Pedang Raksasa",
	equipSound = "GreatEquip",
	parrySound = "GreatParry",
	hitbox = { size = Vector3.new(12, 7, 12), offset = CFrame.new(0, 0, -6.2) },
	chargePerHit = 18,
	chargePerHeavyHit = 28,
}

-- Dipanggul di bahu kanan.
Greatsword.Stance = {
	RightShoulder = { 76, 29, -68 },
	RightElbow = { 66 },
	RightWrist = { 29, -20, 33 },
	LeftShoulder = { 8, 0, 0, -10 },
	LeftElbow = { 24 },
	Waist = { -3, -8 },
	Neck = { 2, 8 },
}

Greatsword.Combo = {
	{ -- 1: sapuan lebar kanan ke kiri
		length = 0.66, hitTime = 0.27, trail = { 0.2, 0.42 }, leftHand = GRIP,
		damage = 32, knockback = 30, lunge = 20, swing = "GreatSwing1", hitSound = "GreatHit",
		power = 1.5, tilt = 6, side = 1,
		keys = {
			{ t = 0.19, ease = "Out", pose = legs({
				RightShoulder = { 77, 79, -72 }, RightElbow = { 58 }, RightWrist = { 9, -29, 26 },
				Waist = { -4, -50 }, Neck = { 0, 46 }, Root = { 0, 0, 0, 0, 0, -0.25, 0.15 },
			}) },
			{ t = 0.26, ease = "In", pose = legs({
				RightShoulder = { 70, 42, -41 }, RightElbow = { 40 }, RightWrist = { -47, -47, 0 },
				Waist = { -9, -8 }, Neck = { 3, 4 }, Root = { 0, 0, 0, 0, 0, -0.3, -0.1 },
			}) },
			{ t = 0.31, ease = "Linear", pose = legs({
				RightShoulder = { 78, 17, -24 }, RightElbow = { 32 }, RightWrist = { -76, -63, -9 },
				Waist = { -14, 35 }, Neck = { 6, -36 }, Root = { 0, 0, 0, 0, 0, -0.35, -0.3 },
			}) },
			{ t = 0.46, ease = "Out", pose = {
				RightShoulder = { 90, 36, 6 }, RightElbow = { 2 }, RightWrist = { -88, -79, 9 }, Waist = { -14, 55 }, Neck = { 6, -46 },
			} },
		},
	},
	{ -- 2: sapuan balik kiri ke kanan
		length = 0.68, hitTime = 0.28, trail = { 0.21, 0.43 }, leftHand = GRIP,
		damage = 32, knockback = 30, lunge = 20, swing = "GreatSwing2", hitSound = "GreatHit",
		power = 1.5, tilt = -10, side = -1,
		keys = {
			{ t = 0.2, ease = "Out", pose = legs({
				RightShoulder = { 112, 65, -108 }, RightElbow = { 5 }, RightWrist = { -88, -150, 2 },
				Waist = { -6, 55 }, Neck = { 0, -46 }, Root = { 0, 0, 0, 0, 0, -0.25, 0.1 },
			}) },
			{ t = 0.32, ease = "In", pose = legs({
				RightShoulder = { 129, 46, -110 }, RightElbow = { 39 }, RightWrist = { -88, -150, 0 },
				Waist = { -12, -30 }, Neck = { 5, 32 }, Root = { 0, 0, 0, 0, 0, -0.35, -0.3 },
			}) },
			{ t = 0.47, ease = "Out", pose = {
				RightShoulder = { 129, 46, -110 }, RightElbow = { 39 }, RightWrist = { -88, -150, 0 }, Waist = { -12, -48 }, Neck = { 5, 42 },
			} },
		},
	},
	{ -- 3: hantaman ke tanah
		length = 0.98, hitTime = 0.46, slamAt = 0.48, slamSize = 0.65, slamReach = 8, trail = { 0.37, 0.58 }, leftHand = GRIP,
		damage = 55, knockback = 48, lunge = 24, swing = "GreatSwing1", hitSound = "GreatHit",
		power = 1.6, heavy = true, tilt = 78, vertical = true,
		keys = {
			{ t = 0.34, ease = "Out", pose = legs({
				RightShoulder = { 141, 80, -67 }, RightElbow = { 45 }, RightWrist = { 0, 70, 45 },
				Waist = { 18, -4 }, Neck = { -14, 4 }, Root = { 0, 0, 0, 0, 0, 0.12, 0.2 },
				LeftHip = { 48 }, LeftKnee = { -62 },
			}) },
			{ t = 0.48, ease = "In", pose = legs({
				RightShoulder = { 142, 31, -109 }, RightElbow = { 59 }, RightWrist = { -88, 131, 19 },
				Waist = { -34, 4 }, Neck = { 24, -2 }, Root = { 0, 0, 0, 0, 0, -0.5, -0.35 },
				LeftHip = { 62 }, LeftKnee = { -66 },
			}) },
			{ t = 0.72, ease = "Out", pose = { Waist = { -37, 4 } } },
		},
	},
}

-- Tebasan putar 360 derajat: mengenai semua musuh di sekeliling.
Greatsword.Heavy = {
	length = 1.2, cooldown = 2.4, hitTime = 0.56, trail = { 0.42, 0.88 }, leftHand = GRIP, fullBody = true,
	damage = 70, knockback = 60, lunge = 18, lungeAt = 0.4, swing = "GreatSpin", hitSound = "GreatHit",
	heavy = true, interrupt = true, windup = 0.4, power = 1.8, tilt = 4, side = 1,
	hitbox = { size = Vector3.new(21, 7, 21), offset = CFrame.identity },
	keys = {
		{ t = 0.34, ease = "Out", pose = legs({
			RightShoulder = { 84, 80, -80 }, RightElbow = { 57 }, RightWrist = { 1, -25, 19 },
			Waist = { -10, -52 }, Neck = { 4, 48 }, Root = { 0, -42, 0, 0, 0, -0.5, 0 },
		}) },
		{ t = 0.43, ease = "In", pose = legs({
			RightShoulder = { 73, 47, -44 }, RightElbow = { 36 }, RightWrist = { -40, -45, 1 },
			Waist = { -10, -18 }, Neck = { 3, 20 }, Root = { 0, 5, 0, 0, 0, -0.48, 0 },
		}) },
		{ t = 0.5, ease = "Linear", pose = legs({
			RightShoulder = { 80, 22, -36 }, RightElbow = { 29 }, RightWrist = { -69, -49, -4 },
			Waist = { -10, 20 }, Neck = { 2, 0 }, Root = { 0, 70, 0, 0, 0, -0.45, 0 },
			LeftHip = { 34, 14 }, RightHip = { -20, -16 },
		}) },
		{ t = 0.76, ease = "Linear", pose = { Root = { 0, 312, 0, 0, 0, -0.45, 0 } } },
		{ t = 0.98, ease = "Out", pose = {
			RightShoulder = { 95, 15, -21 }, RightElbow = { 7 }, RightWrist = { -88, -60, 7 },
			Waist = { -14, 45 }, Neck = { 4, -34 }, Root = { 0, 360, 0, 0, 0, -0.3, 0 },
		} },
	},
}

-- Bilah lebarnya dipakai sebagai perisai: lebih mudah menangkis, tapi lebih lama bila meleset.
Greatsword.Parry = {
	window = 0.38,
	heavyWindow = 0.25,
	cooldown = 1.2,
	lock = 0.5,
	clip = { length = 0.52, leftHand = 1.7, keys = {
		{ t = 0.07, ease = "Out", pose = legs({
			RightShoulder = { 42, 14, 12 }, RightElbow = { 78 }, RightWrist = { -74, -38, 45 },
			Waist = { -6, 4 }, Neck = { 0, -4 }, Root = { 0, 0, 0, 0, 0, -0.4, 0.1 },
		}) },
	} },
	successClip = { length = 0.5, leftHand = 1.7, keys = {
		{ t = 0.08, ease = "Out", pose = legs({
			RightShoulder = { 68, 14, 12 }, RightElbow = { 46 }, RightWrist = { -70, -38, 45 },
			Waist = { -18, 0 }, Neck = { 10, 0 }, Root = { 0, 0, 0, 0, 0, -0.35, -0.45 },
		}) },
		{ t = 0.3, ease = "Out", pose = { Waist = { -16, 0 } } },
	} },
}

-- Finisher: memakai Berserker Armor, lalu mengamuk seperti binatang buas (koreografi di BerserkScene).
Greatsword.Ultimate = {
	range = 20,
	slashDamage = 12,
	finalDamage = 180,
	length = 6.6,
	impactTime = 5.24,
	startDistance = 7,
	endDistance = 3.6,
	shockwave = 1.9,
	scene = "Berserk",
	roarAt = 2.05,
	shatterAt = 5.95,

	-- Waktu tiap pukulan; server mengurangi HP pada saat yang sama.
	rushAt = 2.72,
	launchAt = 3.34,
	leapAt = 3.5,
	wheelHits = { 3.95, 4.13, 4.31 },
	hammerAt = 4.66,
	diveAt = 5,
	hits = { 3.34, 3.95, 4.13, 4.31, 4.66 },

	-- Berlutut menahan sakit, bertumpu pada pedang yang tertancap.
	chargeClip = { length = 2.2, fullBody = true, leftHand = GRIP, keys = {
		{ t = 0.28, ease = "In", pose = {
			RightShoulder = { 80, 40, 0 }, RightElbow = { 3 }, RightWrist = { -69, -74, -45 },
			Waist = { -26, 0 }, Neck = { -24, 0 }, Root = { 0, 0, 0, 0, 0, -1.15, 0 },
			LeftHip = { 80, 6 }, LeftKnee = { -90 }, LeftAnkle = { 10 },
			RightHip = { -8 }, RightKnee = { -92 }, RightAnkle = { -20 },
		} },
		{ t = 0.6, ease = "Out", pose = { Waist = { -36, 4 }, Neck = { -30, -8 } } },
		{ t = 0.85, ease = "Out", pose = { Waist = { -24, -5 }, Neck = { -14, 10 } } },
		{ t = 1.1, ease = "Out", pose = { Waist = { -38, 5 }, Neck = { -32, -10 } } },
		{ t = 1.3, ease = "Out", pose = { Waist = { -26, 0 }, Neck = { -20, 0 } } },
		{ t = 1.65, ease = "Out", pose = { Waist = { -20, 0 }, Neck = { 20, 0 } } },
	} },
	roarClip = { length = 0.95, fullBody = true, keys = {
		{ t = 0.12, ease = "Out", pose = legs({
			RightShoulder = { 54, -21, -18 }, RightElbow = { 6 }, RightWrist = { -67, -54, -14 },
			LeftShoulder = { -14, 0, 0, -42 }, LeftElbow = { 38 },
			Waist = { 6, -4 }, Neck = { -16, 16 }, Root = { 0, 0, 0, 0, 0, -0.45, 0 },
		}) },
		{ t = 0.6, ease = "Out", pose = { Waist = { 10, -4 }, Neck = { -14, 20 } } },
		{ t = 0.85, ease = "In", pose = { Waist = { -30, -20 }, Neck = { 22, 12 } } },
	} },
	-- Menyeruduk rendah sambil menyeret pedang di tanah.
	rushClip = { length = 0.62, fullBody = true, keys = {
		{ t = 0.1, ease = "Out", pose = {
			RightShoulder = { 14, -18, -35 }, RightElbow = { 35 }, RightWrist = { -40, -61, -38 },
			LeftShoulder = { 78, 10, 0, -14 }, LeftElbow = { 40 },
			Waist = { -38, -14 }, Neck = { 34, 10 }, Root = { -16, 0, 0, 0, 0, -0.7, 0 },
			LeftHip = { 88 }, LeftKnee = { -86 }, LeftAnkle = { 0 },
			RightHip = { -30 }, RightKnee = { -40 }, RightAnkle = { -20 },
		} },
		{ t = 0.22, ease = "Linear", pose = {
			LeftHip = { -30 }, LeftKnee = { -40 }, RightHip = { 88 }, RightKnee = { -86 }, LeftShoulder = { 30, 10, 0, -22 },
		} },
		{ t = 0.34, ease = "Linear", pose = {
			LeftHip = { 88 }, LeftKnee = { -86 }, RightHip = { -30 }, RightKnee = { -40 }, LeftShoulder = { 78, 10, 0, -14 },
		} },
		{ t = 0.46, ease = "Linear", pose = {
			LeftHip = { 40 }, LeftKnee = { -60 }, RightHip = { 60 }, RightKnee = { -80 }, Waist = { -40, -30 },
		} },
	} },
	-- Mencongkel musuh ke udara dari bawah.
	launchClip = { length = 0.5, fullBody = true, leftHand = GRIP, keys = {
		{ t = 0.1, ease = "In", pose = legs({
			RightShoulder = { 80, 16, -69 }, RightElbow = { 22 }, RightWrist = { -80, -88, 1 },
			Waist = { -22, 4 }, Neck = { 16, 0 }, Root = { 0, 0, 0, 0, 0, -0.6, 0 },
			LeftHip = { 66 }, LeftKnee = { -80 },
		}) },
		{ t = 0.2, ease = "Linear", pose = legs({
			RightShoulder = { 115, 26, -44 }, RightElbow = { 5 }, RightWrist = { -88, -77, 30 },
			Waist = { 14, 0 }, Neck = { 14, 0 }, Root = { 0, 0, 0, 0, 0, 0.1, 0 },
			LeftHip = { 20 }, LeftKnee = { -20 },
		}) },
		{ t = 0.4, ease = "Out", pose = { Waist = { 20, 0 } } },
	} },
	-- Musuh terkulai tak berdaya sampai adegan selesai.
	limpClip = { length = 3.1, fullBody = true, keys = {
		{ t = 0.12, ease = "Out", pose = {
			RightShoulder = { 60, -30, 0 }, RightElbow = { 30 }, LeftShoulder = { 50, 30, 0 }, LeftElbow = { 40 },
			Waist = { -34, 0 }, Neck = { -20, 0 }, LeftHip = { 50 }, LeftKnee = { -30 }, RightHip = { 36 }, RightKnee = { -44 },
		} },
		{ t = 0.6, ease = "Out", pose = {
			RightShoulder = { 20, -40, 0, 30 }, LeftShoulder = { 30, 40, 0, -34 }, Waist = { 16, 0 }, Neck = { 20, 10 },
			LeftHip = { -10 }, RightHip = { 20 },
		} },
		{ t = 1.5, ease = "Out", pose = {
			RightShoulder = { 4, 0, 0, 34 }, RightElbow = { 14 }, LeftShoulder = { 8, 0, 0, -40 }, LeftElbow = { 20 },
			Waist = { 4, 0 }, Neck = { 6, 24 }, LeftHip = { 6 }, LeftKnee = { -14 }, RightHip = { 16 }, RightKnee = { -34 },
		} },
	} },
	-- Berputar seperti roda gergaji di udara.
	wheelClip = { length = 0.98, fullBody = true, leftHand = GRIP, keys = {
		{ t = 0.26, ease = "Out", pose = {
			RightShoulder = { 83, 36, 35 }, RightElbow = { 7 }, RightWrist = { -61, -39, -35 },
			Waist = { -10, 0 }, Neck = { -10, 0 }, Root = { 60 },
			LeftHip = { 96 }, LeftKnee = { -118 }, LeftAnkle = { -20 },
			RightHip = { 82 }, RightKnee = { -112 }, RightAnkle = { -20 },
		} },
		{ t = 0.94, ease = "Linear", pose = { Root = { -1080 } } },
	} },
	-- Bantingan dari atas.
	hammerClip = { length = 0.6, fullBody = true, leftHand = GRIP, keys = {
		{ t = 0.1, ease = "Out", pose = {
			RightShoulder = { 141, 80, -67 }, RightElbow = { 45 }, RightWrist = { 0, 70, 45 },
			Waist = { 22, -4 }, Neck = { -20, 0 }, Root = { 14 },
			LeftHip = { 40 }, LeftKnee = { -96 }, RightHip = { -20 }, RightKnee = { -80 }, RightAnkle = { -20 }, LeftAnkle = { -20 },
		} },
		{ t = 0.24, ease = "In", pose = {
			RightShoulder = { 142, 31, -109 }, RightElbow = { 59 }, RightWrist = { -88, 131, 19 },
			Waist = { -40, 4 }, Neck = { 10, 0 }, Root = { -30 },
			LeftHip = { 70 }, LeftKnee = { -60 }, RightHip = { 10 }, RightKnee = { -50 },
		} },
	} },
	-- Menukik dengan ujung pedang ke bawah, lalu menancapkannya.
	impaleClip = { length = 1.55, fullBody = true, leftHand = GRIP, keys = {
		{ t = 0.18, ease = "Out", pose = {
			RightShoulder = { 63, 30, 59 }, RightElbow = { 53 }, RightWrist = { 10, 84, 45 },
			Waist = { 8, 0 }, Neck = { -24, 0 }, Root = { 0 },
			LeftHip = { 84 }, LeftKnee = { -112 }, LeftAnkle = { -10 },
			RightHip = { 20 }, RightKnee = { -104 }, RightAnkle = { -30 },
		} },
		{ t = 0.43, ease = "In", pose = {
			RightShoulder = { 54, 21, 67 }, RightElbow = { 77 }, RightWrist = { 12, 125, 45 },
			Waist = { -34, 0 }, Neck = { 4, 0 }, Root = { 0, 0, 0, 0, 0, -1.1, 0 },
			LeftHip = { 86, 10 }, LeftKnee = { -94 }, LeftAnkle = { 8 },
			RightHip = { -6, -10 }, RightKnee = { -94 }, RightAnkle = { -20 },
		} },
		-- Ditekan lebih dalam, lalu mendongak mengaum.
		{ t = 0.62, ease = "Out", pose = { Waist = { -44, 6 }, Neck = { -6, 0 } } },
		{ t = 0.86, ease = "Out", pose = { Waist = { -20, 0 }, Neck = { 30, 0 } } },
		{ t = 1.2, ease = "Out", pose = { Waist = { -16, 0 }, Neck = { 34, 6 } } },
	} },
}

return Greatsword
