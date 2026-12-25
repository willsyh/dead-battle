--!strict
-- Memindahkan senjata tangan kiri ke tangan yang benar saat Tool dipegang atau dilepas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Offhand = require(ReplicatedStorage:WaitForChild("DeadBattle"):WaitForChild("Offhand"))

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Once(function()
		character:SetAttribute("Stealth", nil)
		character:SetAttribute("Guard", nil)
	end)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			Offhand.attach(child, character)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			Offhand.attach(child, nil)
			-- Kemampuan khusus berakhir begitu senjatanya dilepas.
			character:SetAttribute("Stealth", nil)
			character:SetAttribute("Guard", nil)
		end
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, player in Players:GetPlayers() do
	watchPlayer(player)
end
