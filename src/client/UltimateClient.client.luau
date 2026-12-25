--!strict
-- Tombol dan meteran ultimate, serta memutar adegannya untuk semua pemain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local folder = ReplicatedStorage:WaitForChild("DeadBattle")
local Config = require(folder:WaitForChild("SwordConfig"))
local SwordFX = require(folder:WaitForChild("SwordFX"))
local UltimateScene = require(folder:WaitForChild("UltimateScene"))
local remote = folder:WaitForChild("UltimateRemote") :: RemoteEvent
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "UltimateHud"
gui.ResetOnSpawn = false

-- Seluruh meteran adalah tombol, supaya bisa diketuk di HP.
local button = Instance.new("TextButton")
button.Name = "Meter"
button.Text = ""
button.AutoButtonColor = false
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -84)
button.Size = UDim2.fromOffset(280, 44)
button.BackgroundTransparency = 1
button.Parent = gui

local label = Instance.new("TextLabel")
label.BackgroundTransparency = 1
label.Size = UDim2.new(1, 0, 0, 24)
label.Font = Enum.Font.GothamBold
label.TextSize = 16
label.TextColor3 = Color3.fromRGB(236, 230, 226)
label.TextStrokeTransparency = 0.4
label.Parent = button

local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(0, 28)
track.Size = UDim2.new(1, 0, 0, 12)
track.BackgroundColor3 = Color3.fromRGB(24, 20, 24)
track.BorderSizePixel = 0
track.Parent = button
local border = Instance.new("UIStroke")
border.Color = Color3.fromRGB(96, 84, 88)
border.Thickness = 2
border.Parent = track

local fill = Instance.new("Frame")
fill.BackgroundColor3 = Color3.fromRGB(196, 26, 34)
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(0, 1)
fill.Parent = track
gui.Parent = player:WaitForChild("PlayerGui")

local action: InputAction
local warningUntil = 0
local wasReady = false

local function keyHint(): string
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "Ketuk untuk ULTIMATE"
	elseif input == Enum.PreferredInput.Gamepad then
		return "Tekan Y: ULTIMATE"
	end
	return "Tekan R: ULTIMATE"
end

local function refresh()
	local charge = player:GetAttribute("UltCharge") or 0
	local ready = charge >= 100
	local character = player.Character
	gui.Enabled = character ~= nil
		and Config.held(character) ~= nil
		and not character:GetAttribute("InFinisher")
	if os.clock() < warningUntil then
		label.Text = "Tidak ada musuh di dekatmu"
	else
		label.Text = if ready then keyHint() else `Ultimate {math.floor(charge)}%`
	end
	TweenService:Create(fill, TweenInfo.new(0.2), {
		Size = UDim2.fromScale(charge / 100, 1),
		BackgroundColor3 = if ready then Color3.fromRGB(255, 62, 54) else Color3.fromRGB(196, 26, 34),
	}):Play()
	border.Color = if ready then Color3.fromRGB(255, 196, 180) else Color3.fromRGB(96, 84, 88)
	if ready and not wasReady and character then
		SwordFX.play("UltReady", character:FindFirstChild("HumanoidRootPart"))
	end
	wasReady = ready
end

-- Mesh zirah, goresan, dan langit panggung dimuat di awal supaya tidak kosong saat finisher pertama.
task.spawn(function()
	for _, name in { "BerserkerArmor_Parts", "VfxParts" } do
		game:GetService("ContentProvider"):PreloadAsync(folder:WaitForChild(name):GetChildren())
	end
	-- Gambar langit baru benar-benar dimuat saat Sky terpasang, jadi dipasang sebentar ketika pemain baru masuk.
	local sky = folder.VfxParts:FindFirstChild("LangitLukisan")
	local lighting = game:GetService("Lighting")
	local usual = lighting:FindFirstChildOfClass("Sky")
	if sky and usual then
		local warm = sky:Clone()
		usual.Parent = nil
		warm.Parent = lighting
		task.wait(1)
		warm:Destroy()
		usual.Parent = lighting
	end
end)

local function request()
	local character = player.Character
	if (player:GetAttribute("UltCharge") or 0) >= 100 and character and Config.held(character) then
		remote:FireServer()
	end
end

local context = Instance.new("InputContext")
context.Name = "UltimateInput"
action = Instance.new("InputAction")
action.Name = "Ultimate"
action.Type = Enum.InputActionType.Bool
for _, key in { Enum.KeyCode.R, Enum.KeyCode.ButtonY } do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end
action.Parent = context
context.Parent = script
action.Pressed:Connect(request)
button.Activated:Connect(request)

local function watchCharacter(character: Model)
	character.ChildAdded:Connect(refresh)
	character.ChildRemoved:Connect(refresh)
	character:GetAttributeChangedSignal("InFinisher"):Connect(function()
		-- Pedang tidak boleh dilepas di tengah adegan.
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not character:GetAttribute("InFinisher"))
		refresh()
	end)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
	refresh()
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	watchCharacter(player.Character)
end
player:GetAttributeChangedSignal("UltCharge"):Connect(refresh)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)

remote.OnClientEvent:Connect(function(kind: string, character: Model?, target: Model?, frame: CFrame, lift: number, weaponName: string)
	if kind == "NoTarget" then
		warningUntil = os.clock() + 1.4
		refresh()
		task.delay(1.45, refresh)
	elseif kind == "Play" and character and target then
		UltimateScene.play(character, target, frame, lift, weaponName)
	end
end)
refresh()
