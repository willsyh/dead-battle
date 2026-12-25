--!strict
-- Memutar animasi berbasis pose langsung pada sendi R15, tanpa perlu upload aset Animation.
-- Dijalankan di client. Mendukung AnimationConstraint (avatar baru) dan Motor6D (rig lama).

local RunService = game:GetService("RunService")

local PoseAnimator = {}
PoseAnimator.__index = PoseAnimator

local CHANNELS = 7
local LEGS = {
	Root = true,
	LeftHip = true, LeftKnee = true, LeftAnkle = true,
	RightHip = true, RightKnee = true, RightAnkle = true,
}

local rigs: { [Model]: any } = {}

local function toCFrame(v: { number }): CFrame
	local rad = math.rad
	return CFrame.new(v[5], v[6], v[7])
		* CFrame.Angles(0, 0, rad(v[4]))
		* CFrame.Angles(0, rad(v[2]), 0)
		* CFrame.Angles(rad(v[1]), 0, 0)
		* CFrame.Angles(0, rad(v[3]), 0)
end

local function ease(kind: string, a: number): number
	if kind == "In" then
		return a * a
	elseif kind == "Linear" then
		return a
	end
	return 1 - (1 - a) ^ 3
end

function PoseAnimator.get(character: Model): any
	local rig = rigs[character]
	if rig then
		return rig
	end
	rig = setmetatable({
		character = character,
		joints = {},
		clip = nil,
		time = 0,
		freeze = 0,
		stance = nil,
		reach = 0,
		leftHand = 0,
	}, PoseAnimator)
	rigs[character] = rig
	return rig
end

function PoseAnimator._joint(self: any, name: string): any
	local state = self.joints[name]
	if state and state.instance:IsDescendantOf(self.character) then
		return state
	end
	for _, d in self.character:GetDescendants() do
		if d.Name == name and (d:IsA("AnimationConstraint") or d:IsA("Motor6D")) then
			state = { instance = d, base = d.Transform, written = nil, weight = 0, value = table.create(CHANNELS, 0) }
			self.joints[name] = state
			return state
		end
	end
	return nil
end

function PoseAnimator.SetStance(self: any, stance: any?)
	self.stance = stance
	for name in stance or {} do
		self:_joint(name)
	end
end

-- Putaran penuh (misalnya tebasan putar) disamakan ke -180..180 supaya tidak berputar balik.
local function unwind(self: any)
	for _, state in self.joints do
		for i = 1, 4 do
			state.value[i] = (state.value[i] + 180) % 360 - 180
		end
	end
end

function PoseAnimator.Play(self: any, clip: any)
	unwind(self)
	local tracks = {}
	for _, key in clip.keys do
		for name, pose in key.pose do
			local state = self:_joint(name)
			if state then
				local track = tracks[name]
				if not track then
					if state.weight < 0.05 then
						for i = 1, CHANNELS do
							state.value[i] = pose[i] or 0
						end
					end
					track = { { t = 0, ease = "Out", v = table.clone(state.value) } }
					tracks[name] = track
				end
				local v = table.create(CHANNELS, 0)
				for i = 1, CHANNELS do
					v[i] = pose[i] or 0
				end
				table.insert(track, { t = key.t, ease = key.ease, v = v })
			end
		end
	end
	self.clip = clip
	self.tracks = tracks
	self.time = 0
	self.freeze = 0
end

function PoseAnimator.Stop(self: any)
	self.clip = nil
	self.freeze = 0
end

-- Hit-stop: menahan pose sesaat ketika pedang mengenai sasaran.
function PoseAnimator.Freeze(self: any, seconds: number)
	if self.clip then
		self.freeze = seconds
	end
end

local function sample(track: { any }, t: number, out: { number })
	local last = track[#track]
	for i = 2, #track do
		local b = track[i]
		if t < b.t then
			local a = track[i - 1]
			local alpha = ease(b.ease, (t - a.t) / (b.t - a.t))
			for c = 1, CHANNELS do
				out[c] = a.v[c] + (b.v[c] - a.v[c]) * alpha
			end
			return
		end
	end
	for c = 1, CHANNELS do
		out[c] = last.v[c]
	end
end

function PoseAnimator._update(self: any, dt: number)
	if self.freeze > 0 then
		self.freeze -= dt
	elseif self.clip then
		self.time += dt
		if self.time >= self.clip.length then
			self.clip = nil
			unwind(self)
		end
	end

	local legScale = 1
	local root = self.character:FindFirstChild("HumanoidRootPart")
	local humanoid = self.character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		self.clip = nil
		self.stance = nil
	end
	-- Saat berlari, kaki tetap memakai animasi lari; hanya badan atas yang menebas.
	local fullBody = self.clip and self.clip.fullBody
	if not fullBody and root and humanoid and humanoid.MoveDirection.Magnitude > 0.05 then
		legScale = 0
	end

	local follow = 1 - math.exp(-14 * dt)
	local fade = 1 - math.exp(-28 * dt)
	for name, state in self.joints do
		local joint = state.instance
		if not joint.Parent then
			self.joints[name] = nil
			continue
		end
		-- Bila Animator tidak menulis ulang sendi ini, pakai pose dasar yang tersimpan
		-- supaya hasil kita sendiri tidak menumpuk setiap frame.
		if joint.Transform ~= state.written then
			state.base = joint.Transform
		end

		local track = self.clip and self.tracks[name]
		local stancePose = self.stance and self.stance[name]
		local target = 0
		if track then
			sample(track, self.time, state.value)
			target = 1
		elseif stancePose then
			for i = 1, CHANNELS do
				state.value[i] += ((stancePose[i] or 0) - state.value[i]) * follow
			end
			target = 1
		end
		if LEGS[name] then
			target *= legScale
		end
		state.weight += (target - state.weight) * (if target > state.weight then fade else follow)

		if state.weight > 0.01 then
			joint.Transform = state.base:Lerp(toCFrame(state.value), state.weight)
			state.written = joint.Transform
		elseif state.written then
			joint.Transform = state.base
			state.written = nil
		end
	end
end

local function frames(joint: any): (CFrame, CFrame)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	return joint.Attachment0.CFrame, joint.Attachment1.CFrame
end

-- Menempatkan tangan kiri tepat di gagang: posisi gagang dihitung dari lengan kanan,
-- lalu bahu dan siku kiri dicari dengan IK dua tulang. Semua dihitung relatif ke dada.
function PoseAnimator._holdWithLeftHand(self: any, dt: number)
	local wanted = self.clip and self.clip.leftHand
	if wanted then
		self.leftHand = if self.reach < 0.05 then wanted else self.leftHand + (wanted - self.leftHand) * (1 - math.exp(-20 * dt))
	end
	self.reach += ((if wanted then 1 else 0) - self.reach) * (1 - math.exp(-(if wanted then 24 else 12) * dt))
	if self.reach < 0.02 then
		return
	end
	local hand = self.character:FindFirstChild("RightHand")
	local grip = hand and hand:FindFirstChild("RightGrip")
	local shoulder, elbow, wrist = self:_joint("LeftShoulder"), self:_joint("LeftElbow"), self:_joint("LeftWrist")
	if not grip or not shoulder or not elbow or not wrist then
		return
	end
	local handle = CFrame.identity
	for _, name in { "RightShoulder", "RightElbow", "RightWrist" } do
		local state = self:_joint(name)
		if not state then
			return
		end
		local a, b = frames(state.instance)
		handle *= a * state.instance.Transform * b:Inverse()
	end
	handle *= grip.C0 * grip.C1:Inverse()

	local s0, s1 = frames(shoulder.instance)
	local e0, e1 = frames(elbow.instance)
	local w0, w1 = frames(wrist.instance)
	local target = s0:PointToObjectSpace(handle * Vector3.new(0, self.leftHand, 0))
	local toElbow = s1:Inverse() * e0
	local forearm = (e1:Inverse() * w0 * w1:Inverse()).Position
	local function handAt(bend: number): Vector3
		return toElbow * (CFrame.Angles(bend, 0, 0) * forearm)
	end
	-- Makin menekuk siku, makin dekat tangan ke bahu; cari tekukan yang jaraknya pas.
	local low, high = 0.06, 2.5
	for _ = 1, 14 do
		local middle = (low + high) / 2
		if handAt(middle).Magnitude > target.Magnitude then
			low = middle
		else
			high = middle
		end
	end
	local from = handAt(low)
	if target.Magnitude < 0.1 or from.Magnitude < 0.1 then
		return
	end
	local aim = CFrame.lookAt(Vector3.zero, target, Vector3.new(-0.7, -1, 0.3))
		* CFrame.lookAt(Vector3.zero, from, toElbow.Position):Inverse()
	-- Di luar jangkauan, tangan dilepas pelan-pelan daripada lengan tampak meregang.
	local amount = self.reach * math.clamp((1.35 - target.Magnitude / handAt(0.06).Magnitude) / 0.25, 0, 1)
	for state, goal in { [shoulder] = aim, [elbow] = CFrame.Angles(low, 0, 0) } do
		state.instance.Transform = state.instance.Transform:Lerp(goal, amount)
		state.written = state.instance.Transform
	end
end

if RunService:IsClient() then
	RunService.PreSimulation:Connect(function(dt)
		for character, rig in rigs do
			if character.Parent then
				rig:_update(dt)
				rig:_holdWithLeftHand(dt)
			elseif not character:IsDescendantOf(game) then
				rigs[character] = nil
			end
		end
	end)
end

return PoseAnimator
