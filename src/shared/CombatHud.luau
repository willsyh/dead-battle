--!strict
-- Tombol serangan berat dan parry (dengan cooldown), serta bingkai merah saat pemain terluka.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CombatHud = {}
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "CombatHud"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = playerGui

local row = Instance.new("Frame")
row.AnchorPoint = Vector2.new(0.5, 1)
row.Position = UDim2.new(0.5, 0, 1, -136)
row.Size = UDim2.fromOffset(280, 44)
row.BackgroundTransparency = 1
row.Parent = gui

local chips: { [string]: any } = {}

local function chip(name: string, title: string, keyboard: string, gamepad: string, order: number)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.ClipsDescendants = true
	button.BackgroundColor3 = Color3.fromRGB(24, 20, 24)
	button.BackgroundTransparency = 0.2
	button.BorderSizePixel = 0
	button.Parent = row
	local border = Instance.new("UIStroke")
	border.Color = Color3.fromRGB(96, 84, 88)
	border.Thickness = 2
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Parent = button
	local cover = Instance.new("Frame")
	cover.BackgroundColor3 = Color3.fromRGB(110, 28, 34)
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(0, 1)
	cover.Parent = button
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(236, 230, 226)
	label.ZIndex = 2
	label.Parent = button
	chips[name] = { button = button, cover = cover, border = border, label = label, title = title, keyboard = keyboard, gamepad = gamepad, order = order }
end
chip("Heavy", "Berat", "E", "X", 0)
chip("Parry", "Parry", "F", "L2", 1)
chip("Skill", "", "Q", "B", 2)

-- Tombol ketiga hanya muncul untuk senjata yang punya kemampuan khusus.
local function arrange(skill: boolean)
	local count = if skill then 3 else 2
	row.Size = UDim2.fromOffset(140 * count, 44)
	for _, item in chips do
		item.button.Visible = item.order < count
		item.button.Position = UDim2.new(item.order / count, 4, 0, 0)
		item.button.Size = UDim2.new(1 / count, -8, 1, 0)
	end
end
arrange(false)

local function relabel()
	local input = UserInputService.PreferredInput
	for _, item in chips do
		if input == Enum.PreferredInput.Touch then
			item.label.Text = item.title
		else
			item.label.Text = `{if input == Enum.PreferredInput.Gamepad then item.gamepad else item.keyboard}  {item.title}`
		end
	end
end
relabel()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(relabel)

-- skill: nama kemampuan khusus senjata yang dipegang, atau nil.
function CombatHud.setVisible(visible: boolean, skill: string?)
	if skill and chips.Skill.title ~= skill then
		chips.Skill.title = skill
		relabel()
	end
	arrange(skill ~= nil)
	gui.Enabled = visible
end

function CombatHud.onTap(name: string, callback: () -> ())
	chips[name].button.Activated:Connect(callback)
end

-- total: lama cooldown penuh, bila yang ditampilkan hanya sisanya.
function CombatHud.cooldown(name: string, seconds: number, total: number?)
	local item = chips[name]
	if item.tween then
		item.tween:Cancel()
	end
	item.cover.Size = UDim2.fromScale(if seconds > 0 then seconds / (total or seconds) else 0, 1)
	if seconds > 0 then
		item.tween = TweenService:Create(item.cover, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
		item.tween:Play()
	end
end

function CombatHud.flash(name: string)
	local border = chips[name].border
	border.Color = Color3.fromRGB(255, 206, 110)
	TweenService:Create(border, TweenInfo.new(0.6), { Color = Color3.fromRGB(96, 84, 88) }):Play()
end

local hurtGui = Instance.new("ScreenGui")
hurtGui.Name = "HurtFrame"
hurtGui.IgnoreGuiInset = true
hurtGui.ResetOnSpawn = false
hurtGui.DisplayOrder = -1
hurtGui.Parent = playerGui
local edges: { Frame } = {}
for i, info in {
	{ UDim2.fromScale(0, 0), UDim2.fromScale(0.2, 1), 0 },
	{ UDim2.fromScale(0.8, 0), UDim2.fromScale(0.2, 1), 180 },
	{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.24), 90 },
	{ UDim2.fromScale(0, 0.76), UDim2.fromScale(1, 0.24), 270 },
} do
	local edge = Instance.new("Frame")
	edge.Name = "Edge" .. i
	edge.Position = info[1]
	edge.Size = info[2]
	edge.BackgroundColor3 = Color3.fromRGB(170, 8, 18)
	edge.BackgroundTransparency = 1
	edge.BorderSizePixel = 0
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = info[3]
	gradient.Transparency = NumberSequence.new(0, 1)
	gradient.Parent = edge
	edge.Parent = hurtGui
	table.insert(edges, edge)
end

function CombatHud.hurt(heavy: boolean)
	for _, edge in edges do
		edge.BackgroundTransparency = if heavy then 0.2 else 0.45
		TweenService:Create(edge, TweenInfo.new(if heavy then 0.7 else 0.45), { BackgroundTransparency = 1 }):Play()
	end
end

return CombatHud
