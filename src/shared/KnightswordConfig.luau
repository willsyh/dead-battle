--!strict
-- Pedang Ksatria: tipis, ringan, satu tangan. Lima pukulan cepat bergaya anggar dengan jangkauan
-- depan yang panjang tapi sempit. Format pose sama dengan SwordConfig.

-- Tangan kiri dilipat di belakang punggung seperti pemain anggar.
local BACK = { LeftShoulder = { -34, -20, 0, -6 }, LeftElbow = { 84 } }
-- Kuda-kuda menusuk: kaki kiri jauh di belakang, lutut kanan ditekuk.
local LUNGE = {
	RightHip = { 72, 4 }, RightKnee = { -74 }, RightAnkle = { 6 },
	LeftHip = { -44, 6 }, LeftKnee = { -8 }, LeftAnkle = { 34 },
	Root = { 0, 0, 0, 0, 0, -0.75, -0.4 },
}
local STEP = {
	RightHip = { 28, 4 }, RightKnee = { -34 }, RightAnkle = { 8 },
	LeftHip = { -18, 6 }, LeftKnee = { -16 }, LeftAnkle = { 28 },
	Root = { 0, 0, 0, 0, 0, -0.15, 0 },
}
local function with(pose: any, ...: any): any
	for _, extra in { ... } do
		for name, value in extra do
			pose[name] = pose[name] or value
		end
	end
	return pose
end

-- Pose dasar yang dipakai berulang.
local function guard(): any
	return { RightShoulder = { 56, 23, 22 }, RightElbow = { 18 }, RightWrist = { -44, -11, -9 }, Waist = { 0, -20 }, Neck = { 0, 18 } }
end
local function drawBack(): any
	return { RightShoulder = { 67, 25, 32 }, RightElbow = { 20 }, RightWrist = { -81, -28, 5 }, Waist = { 0, -42 }, Neck = { 0, 36 } }
end
local function thrust(): any
	return { RightShoulder = { 102, -2, 40 }, RightElbow = { 3 }, RightWrist = { -88, -43, -24 }, Waist = { -12, 26 }, Neck = { 10, -22 } }
end
local function salute(): any
	return { RightShoulder = { 51, 36, 13 }, RightElbow = { 46 }, RightWrist = { -12, -6, -5 }, Waist = { 2, 0 }, Neck = { 2, 0 } }
end
local function low(): any
	return { RightShoulder = { 42, 3, 17 }, RightElbow = { 2 }, RightWrist = { -83, -28, -31 }, Waist = { 2, -10 }, Neck = { 2, 8 } }
end

local Knightsword: any = {
	name = "Pedang Ksatria",
	equipSound = "KnightEquip",
	parrySound = "KnightParry",
	theme = { main = Color3.fromRGB(70, 150, 255), hot = Color3.fromRGB(226, 242, 255) },
	hitbox = { size = Vector3.new(7, 6, 7.5), offset = CFrame.new(0, 0, -4.2) },
	chargePerHit = 8,
	chargePerHeavyHit = 14,
}

Knightsword.Stance = with({
	RightShoulder = { 56, 23, 22 }, RightElbow = { 18 }, RightWrist = { -44, -11, -9 },
	Waist = { 0, -20 }, Neck = { 0, 18 },
}, BACK)

Knightsword.Combo = {
	{ -- 1: sabetan kanan ke kiri
		length = 0.29, hitTime = 0.12, trail = { 0.06, 0.2 },
		damage = 12, knockback = 6, lunge = 14, swing = "KnightSwing1", power = 0.7, tilt = 14, side = 1,
		keys = {
			{ t = 0.07, ease = "Out", pose = with({
				RightShoulder = { 54, 19, -19 }, RightElbow = { 50 }, RightWrist = { -4, -23, -21 },
				Waist = { -2, -35 }, Neck = { 0, 28 },
			}, BACK, STEP) },
			{ t = 0.12, ease = "In", pose = {
				RightShoulder = { 61, 18, -9 }, RightElbow = { 47 }, RightWrist = { -58, -58, -17 }, Waist = { -5, 0 }, Neck = { 0, 0 },
			} },
			{ t = 0.17, ease = "Linear", pose = {
				RightShoulder = { 61, 26, 3 }, RightElbow = { 38 }, RightWrist = { -88, -80, -3 }, Waist = { -8, 30 }, Neck = { 2, -24 },
			} },
			{ t = 0.24, ease = "Out", pose = { Waist = { -8, 36 }, Neck = { 2, -28 } } },
		},
	},
	{ -- 2: balik kiri ke kanan
		length = 0.29, hitTime = 0.12, trail = { 0.06, 0.2 },
		damage = 12, knockback = 6, lunge = 14, swing = "KnightSwing2", power = 0.7, tilt = -16, side = -1,
		keys = {
			{ t = 0.07, ease = "Out", pose = with({
				RightShoulder = { 79, 24, 53 }, RightElbow = { 47 }, RightWrist = { -88, -26, 7 },
				Waist = { -4, 38 }, Neck = { 0, -30 },
			}, BACK, STEP) },
			{ t = 0.12, ease = "In", pose = {
				RightShoulder = { 75, 28, 77 }, RightElbow = { 5 }, RightWrist = { -88, -27, -32 }, Waist = { -6, 4 }, Neck = { 0, -2 },
			} },
			{ t = 0.17, ease = "Linear", pose = {
				RightShoulder = { 75, 8, 89 }, RightElbow = { 2 }, RightWrist = { -88, -59, -45 }, Waist = { -6, -30 }, Neck = { 2, 24 },
			} },
			{ t = 0.24, ease = "Out", pose = { Waist = { -6, -36 }, Neck = { 2, 28 } } },
		},
	},
	{ -- 3: tusukan lurus
		length = 0.3, hitTime = 0.12, trail = { 0.06, 0.18 }, thrust = 6,
		damage = 13, knockback = 8, lunge = 22, swing = "KnightThrust", power = 0.7, tilt = 0, side = 1,
		hitbox = { size = Vector3.new(4.5, 6, 9.5), offset = CFrame.new(0, 0, -5) },
		keys = {
			{ t = 0.07, ease = "Out", pose = with(drawBack(), BACK, STEP) },
			{ t = 0.12, ease = "In", pose = with(thrust(), BACK, LUNGE) },
			{ t = 0.22, ease = "Out", pose = { Waist = { -14, 30 }, Neck = { 12, -26 } } },
		},
	},
	{ -- 4: sayatan naik
		length = 0.32, hitTime = 0.14, trail = { 0.07, 0.24 },
		damage = 13, knockback = 8, lunge = 14, swing = "KnightSwing1", power = 0.75, tilt = 68, vertical = true, side = -1,
		keys = {
			{ t = 0.08, ease = "Out", pose = with({
				RightShoulder = { 44, -5, -26 }, RightElbow = { 8 }, RightWrist = { -36, -57, -45 },
				Waist = { -14, -26 }, Neck = { 8, 20 },
			}, BACK, STEP) },
			{ t = 0.13, ease = "In", pose = {
				RightShoulder = { 78, 6, -39 }, RightElbow = { 16 }, RightWrist = { -80, -77, -1 }, Waist = { -6, 0 }, Neck = { 4, 0 },
			} },
			{ t = 0.19, ease = "Linear", pose = {
				RightShoulder = { 107, 26, -9 }, RightElbow = { 22 }, RightWrist = { -88, -81, 21 },
				Waist = { 10, 16 }, Neck = { -4, -12 }, Root = { 0, 0, 0, 0, 0, 0.15, 0 },
			} },
			{ t = 0.27, ease = "Out", pose = { Waist = { 12, 20 } } },
		},
	},
	{ -- 5: tusukan penutup yang dalam
		length = 0.5, hitTime = 0.2, trail = { 0.13, 0.3 }, thrust = 9,
		damage = 25, knockback = 34, lunge = 34, swing = "KnightThrust", hitSound = "KnightPierce", heavy = true, power = 0.9, tilt = 0, side = 1,
		hitbox = { size = Vector3.new(4.5, 6, 11), offset = CFrame.new(0, 0, -5.8) },
		keys = {
			{ t = 0.14, ease = "Out", pose = with(drawBack(), BACK, STEP) },
			{ t = 0.2, ease = "In", pose = with({
				RightShoulder = { 85, 0, 30 }, RightElbow = { 12 }, RightWrist = { -81, -33, -24 },
				Waist = { -20, 20 }, Neck = { 18, -16 },
				LeftShoulder = { -50, 0, 0, -24 }, LeftElbow = { 12 },
			}, LUNGE) },
			{ t = 0.38, ease = "Out", pose = { Waist = { -22, 24 }, Neck = { 20, -20 } } },
		},
	},
} :: { any }

-- Serangan berat (E): terjangan menusuk dari jauh.
Knightsword.Heavy = {
	length = 0.72, cooldown = 1.3, hitTime = 0.36, trail = { 0.26, 0.5 }, thrust = 12,
	damage = 38, knockback = 36, lunge = 62, lungeAt = 0.26,
	swing = "KnightDash", hitSound = "KnightPierce", tilt = 0, side = 1, heavy = true, interrupt = true, windup = 0.24, power = 1,
	hitbox = { size = Vector3.new(5, 6, 12), offset = CFrame.new(0, 0, -6) },
	keys = {
		{ t = 0.18, ease = "Out", pose = with({
			RightShoulder = { 67, 25, 32 }, RightElbow = { 20 }, RightWrist = { -81, -28, 5 }, Waist = { 0, -46 }, Neck = { 0, 40 },
			LeftShoulder = { 84, -8 }, LeftElbow = { 14 },
			Root = { 0, 0, 0, 0, 0, -0.6, 0.4 },
			RightHip = { 40, 4 }, RightKnee = { -66 }, RightAnkle = { 20 }, LeftHip = { 10, 6 }, LeftKnee = { -62 }, LeftAnkle = { 36 },
		}) },
		{ t = 0.27, ease = "Out", pose = { Waist = { 0, -50 } } },
		{ t = 0.35, ease = "In", pose = with(thrust(), { LeftShoulder = { -56, 0, 0, -20 }, LeftElbow = { 8 } }, LUNGE) },
		{ t = 0.58, ease = "Out", pose = { Waist = { -14, 30 }, Neck = { 12, -26 } } },
	},
}

-- Parry paling longgar dari semua senjata: tangkisan singkat dengan punggung bilah.
Knightsword.Parry = {
	window = 0.36, heavyWindow = 0.24, cooldown = 0.75, lock = 0.32,
	clip = { length = 0.36, keys = {
		{ t = 0.05, ease = "Out", pose = with({
			RightShoulder = { 41, 14, 12 }, RightElbow = { 43 }, RightWrist = { -10, 2, 4 }, Waist = { -3, 6 }, Neck = { 0, -4 },
		}, BACK, STEP) },
	} },
	successClip = { length = 0.36, keys = {
		{ t = 0.06, ease = "Out", pose = with({
			RightShoulder = { 68, 10, 7 }, RightElbow = { 33 }, RightWrist = { -31, -22, -18 }, Waist = { -4, -24 }, Neck = { 0, 20 },
		}, BACK, STEP) },
		{ t = 0.22, ease = "Out", pose = { Waist = { -4, -30 } } },
	} },
}

-- Finisher: ksatria memanggil delapan pedang cahaya, lalu satu pedang raksasa dari langit.
-- Ia tidak pernah beranjak dari tempatnya (koreografi di RoundTableScene).
Knightsword.Ultimate = {
	range = 22,
	slashDamage = 9,
	finalDamage = 138,
	length = 5.5,
	impactTime = 4.05,
	startDistance = 9,
	endDistance = 9,
	shockwave = 1.3,
	scene = "RoundTable",
	summonAt = 0.95, -- pedang cahaya muncul satu per satu di belakang ksatria
	ringAt = 1.85, -- lalu mengepung musuh
	hits = { 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 3, 3.1 },
	raiseAt = 3.2,

	-- Hormat ksatria: bilah tegak di depan wajah.
	chargeClip = { length = 1.9, fullBody = true, keys = {
		{ t = 0.22, ease = "Out", pose = with(salute(), BACK, { Root = { 0 }, LeftHip = { 0, 4 }, RightHip = { 0, -4 } }) },
		{ t = 0.98, ease = "Linear", pose = {} },
		{ t = 1.2, ease = "Out", pose = with(low(), { LeftShoulder = { 30, 0, 0, -44 }, LeftElbow = { 14 } }) },
		{ t = 1.8, ease = "Linear", pose = {} },
	} },
	-- Menunjuk musuh dengan ujung bilah.
	pointClip = { length = 1.7, fullBody = true, keys = {
		{ t = 0.14, ease = "Out", pose = with(thrust(), BACK, STEP) },
		{ t = 1.6, ease = "Linear", pose = {} },
	} },
	-- Bilah diangkat ke langit, lalu ditebaskan turun.
	raiseClip = { length = 1.15, fullBody = true, keys = {
		{ t = 0.22, ease = "Out", pose = with({
			RightShoulder = { 129, 6, 35 }, RightElbow = { 42 }, RightWrist = { -69, -35, -20 }, Waist = { 8, -6 }, Neck = { 14, 4 },
		}, BACK, { Root = { 0 }, LeftHip = { -8, 4 }, RightHip = { 10, -4 }, LeftKnee = { 0 }, RightKnee = { -10 } }) },
		{ t = 0.66, ease = "Linear", pose = { Waist = { 12, -8 }, Neck = { 18, 6 } } },
		{ t = 0.82, ease = "In", pose = with(low(), BACK, STEP) },
		{ t = 1.1, ease = "Linear", pose = {} },
	} },
	-- Menurunkan pedang dengan tenang.
	restClip = { length = 1.2, fullBody = true, keys = {
		{ t = 0.4, ease = "Out", pose = with(salute(), BACK, { Root = { 0 }, LeftHip = { 0, 4 }, RightHip = { 0, -4 } }) },
		{ t = 1.1, ease = "Linear", pose = {} },
	} },
	-- Musuh terpaku dengan dada terangkat.
	pinnedClip = { length = 1.8, fullBody = true, keys = {
		{ t = 0.1, ease = "Out", pose = {
			RightShoulder = { 20, -50, 0, 40 }, RightElbow = { 34 }, LeftShoulder = { 26, 50, 0, -44 }, LeftElbow = { 28 },
			Waist = { 24, 10 }, Neck = { 26, 8 }, Root = { 0, 0, 0, 0, 0, -0.3, 0 },
			LeftHip = { 26, 6 }, LeftKnee = { -46 }, LeftAnkle = { 14 }, RightHip = { 6, -8 }, RightKnee = { -40 }, RightAnkle = { 28 },
		} },
		{ t = 0.4, ease = "Out", pose = { Waist = { 30, -12 }, Neck = { 30, -10 } } },
		{ t = 0.75, ease = "Out", pose = { Waist = { 22, 6 }, Neck = { 14, 0 } } },
		{ t = 1.6, ease = "Out", pose = { Waist = { 28, 0 }, Neck = { 36, 0 } } },
	} },
}

return Knightsword
