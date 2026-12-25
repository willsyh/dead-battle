--!strict
-- Pita status ronde, papan dan rune tiap gerbang map, kibaran panji, dan musik lobby.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Match = require(folder:WaitForChild("MatchConfig"))
local player = Players.LocalPlayer

local GOLD = Color3.fromRGB(212, 164, 82)
local CREAM = Color3.fromRGB(244, 232, 210)
local EMBER = Color3.fromRGB(255, 74, 48)
local READY = Color3.fromRGB(255, 206, 110)

-- ===== Tampilan =====
local gui = Instance.new("ScreenGui")
gui.Name = "MatchHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local ribbon = Instance.new("Frame")
ribbon.AnchorPoint = Vector2.new(0.5, 0)
ribbon.Position = UDim2.new(0.5, 0, 0, 10)
ribbon.Size = UDim2.new(0.86, 0, 0, 40)
ribbon.BackgroundColor3 = Color3.fromRGB(34, 22, 22)
ribbon.BackgroundTransparency = 0.12
ribbon.BorderSizePixel = 0
ribbon.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(440, 40)
limit.Parent = ribbon
local border = Instance.new("UIStroke")
border.Color = GOLD
border.Thickness = 2
border.Parent = ribbon

local function text(parent: Instance, font: Enum.Font, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -20, 1, 0)
	label.Position = UDim2.fromOffset(10, 0)
	label.Font = font
	label.TextScaled = true
	label.TextColor3 = CREAM
	label.Text = ""
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = size
	constraint.Parent = label
	label.Parent = parent
	return label
end
local info = text(ribbon, Enum.Font.Merriweather, 18)

-- Tulisan besar di tengah untuk hitungan dan pemenang.
local shout = text(gui, Enum.Font.GrenzeGotisch, 84)
shout.AnchorPoint = Vector2.new(0.5, 0.5)
shout.Position = UDim2.fromScale(0.5, 0.3)
shout.Size = UDim2.new(0.9, 0, 0, 90)
shout.TextTransparency = 1
local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(60, 10, 14)
outline.Thickness = 3
outline.Transparency = 1
outline.Parent = shout
local fading: { Tween } = {}

local function announce(message: string, hold: number)
	for _, tween in fading do
		tween:Cancel()
	end
	shout.Text = message
	shout.TextTransparency = 0
	outline.Transparency = 0
	local fade = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, hold)
	fading = {
		TweenService:Create(shout, fade, { TextTransparency = 1 }),
		TweenService:Create(outline, fade, { Transparency = 1 }),
	}
	for _, tween in fading do
		tween:Play()
	end
end

local function sound(name: string, id: number, volume: number, speed: number, looped: boolean): Sound
	local item = Instance.new("Sound")
	item.Name = name
	item.SoundId = "rbxassetid://" .. id
	item.Volume = volume
	item.PlaybackSpeed = speed
	item.Looped = looped
	item.Parent = SoundService
	return item
end
local MUSIC_VOLUME = 0.22
local music = sound("MusikLobby", 1840401406, MUSIC_VOLUME, 1, true)
local horn = sound("Sangkakala", 9113891695, 0.7, 0.72, false)
music:Play()

-- ===== Keadaan ronde =====
type State = { state: string, time: number, count: number, winner: string }

local matches = folder:WaitForChild("Matches")
local names: { [string]: string } = {}
local runes: { [string]: Color3 } = {} -- warna rune saat lingkarannya kosong
for _, map in Match.MAPS do
	names[map.id] = map.name
	runes[map.id] = map.glow or EMBER
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position
end

-- Map yang arenanya sedang ditempati pemain ini, atau nil bila di lobby.
local function currentArena(): string?
	local position = rootPosition()
	for _, map in Match.MAPS do
		if position and map.center and (position - map.center).Magnitude < (map.limit or 100) + 40 then
			return map.id
		end
	end
	return nil
end

local function read(id: string): State
	local status = matches:FindFirstChild(id)
	return {
		state = status and status:GetAttribute("State") or "Waiting",
		time = status and status:GetAttribute("Time") or 0,
		count = status and status:GetAttribute("Count") or 0,
		winner = status and status:GetAttribute("Winner") or "",
	}
end

local function describe(now: State): string
	if now.state == "Countdown" then
		return `{now.count} ksatria siap, bertarung dalam {now.time}`
	elseif now.state == "Prepare" then
		return `{now.count} ksatria memasuki arena`
	elseif now.state == "Fight" then
		return `{now.count} ksatria tersisa  {string.format("%d:%02d", now.time // 60, now.time % 60)}`
	elseif now.state == "Ended" then
		return if now.winner == "" then "Pertarungan berakhir seri" else `{now.winner} memenangkan pertarungan`
	elseif now.count > 0 then
		return `{now.count} dari {Match.MIN_PLAYERS} ksatria siap di lingkaran`
	end
	return "Masuki lingkaran untuk bertarung"
end

-- Pita atas mengikuti arena yang ditempati, lalu gerbang terdekat, lalu ronde yang akan mulai.
local function focus(): string?
	local arena = currentArena()
	if arena then
		return arena
	end
	local position = rootPosition()
	for _, circle in CollectionService:GetTagged("ReadyCircle") do
		if position and (position - (circle :: BasePart).Position).Magnitude < (circle :: BasePart).Size.Y / 2 + 8 then
			return circle:GetAttribute("Map")
		end
	end
	for _, status in matches:GetChildren() do
		if status:GetAttribute("State") == "Countdown" then
			return status.Name
		end
	end
	return nil
end

local function refreshRibbon()
	local id = focus()
	info.Text = if id then `{names[id] or id}: {describe(read(id))}` else "Pilih gerbang map dan masuki lingkarannya"
end

local last: { [string]: State } = {}
local function refresh(id: string)
	local now = read(id)
	local before = last[id]
	last[id] = now
	for _, label in CollectionService:GetTagged("MatchStatus") do
		if label:GetAttribute("Map") == id then
			(label :: TextLabel).Text = describe(now)
		end
	end
	local lit = now.count > 0 and (now.state == "Waiting" or now.state == "Countdown")
	for _, rune in CollectionService:GetTagged("ReadyRune") do
		if rune:GetAttribute("Map") == id then
			(rune :: BasePart).Color = if lit then READY else runes[id] or EMBER
		end
	end
	refreshRibbon()

	local arena = currentArena()
	if not before or before.state ~= now.state then
		if now.state == "Countdown" and not arena then
			horn:Play()
		elseif now.state == "Fight" and arena == id then
			announce("Bertarung!", 0.9)
			horn:Play()
		elseif now.state == "Ended" and arena == id then
			announce(if now.winner == "" then "Seri" elseif now.winner == player.DisplayName then "Kemenangan!" else `{now.winner} menang`, 3)
		end
	end
	if now.state == "Prepare" and (not before or before.state ~= now.state or before.time ~= now.time) then
		-- Posisi baru bisa terlambat tiba sebentar, jadi dicek setelah pemain sampai di arena.
		task.delay(0.15, function()
			if currentArena() == id then
				announce(tostring(now.time), 0.4)
			end
		end)
	end
end

local function watch(status: Instance)
	for _, name in { "State", "Time", "Count" } do
		status:GetAttributeChangedSignal(name):Connect(function()
			refresh(status.Name)
		end)
	end
	refresh(status.Name)
end
matches.ChildAdded:Connect(watch)
for _, status in matches:GetChildren() do
	watch(status)
end
-- Papan dan rune bisa baru masuk lewat streaming setelah keadaannya berubah.
for _, tag in { "MatchStatus", "ReadyRune" } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(item)
		local id = item:GetAttribute("Map")
		local now = id and last[id]
		if now and tag == "MatchStatus" then
			(item :: TextLabel).Text = describe(now)
		elseif now then
			local lit = now.count > 0 and (now.state == "Waiting" or now.state == "Countdown")
			;(item :: BasePart).Color = if lit then READY else runes[id] or EMBER
		end
	end)
end

-- Musik tenang hanya di lobby.
local inArena = false
task.spawn(function()
	while true do
		task.wait(0.3)
		refreshRibbon()
		local now = currentArena() ~= nil
		if now ~= inArena then
			inArena = now
			TweenService:Create(music, TweenInfo.new(1.2), { Volume = if now then 0 else MUSIC_VOLUME }):Play()
		end
	end
end)

-- Panji berkibar pelan; hanya yang dekat kamera yang digerakkan.
local homes: { [Model]: CFrame } = {}
CollectionService:GetInstanceRemovedSignal("LobbyBanner"):Connect(function(model)
	homes[model :: Model] = nil
end)
RunService.RenderStepped:Connect(function()
	local eye = workspace.CurrentCamera.CFrame.Position
	local t = os.clock()
	for _, item in CollectionService:GetTagged("LobbyBanner") do
		local model = item :: Model
		local pole = model.PrimaryPart
		if not pole or (pole.Position - eye).Magnitude > 110 then
			continue
		end
		local home = homes[model]
		if not home then
			home = pole.CFrame
			homes[model] = home
		end
		local phase = home.Position.X * 0.3 + home.Position.Z * 0.2
		local swing = math.sin(t * 1.3 + phase) * 0.6 + math.sin(t * 2.9 + phase) * 0.4
		model:PivotTo(home * CFrame.Angles(math.rad(2 + swing * 2.2), 0, math.rad(swing * 0.5)))
	end
end)
