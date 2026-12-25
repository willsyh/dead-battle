--!strict
-- Senjata tangan kiri. OffHandle disimpan di dalam Tool yang sama dan menempel ke gagang utama;
-- begitu Tool dipegang, sambungannya dipindah ke tangan kiri. Dipanggil di server (untuk semua
-- pemain) dan di client pemiliknya (supaya tidak terlihat jeda jaringan).

local Offhand = {}

function Offhand.attach(tool: Instance, character: Model?)
	local off = tool:FindFirstChild("OffHandle")
	local weld = off and off:FindFirstChild("OffWeld") :: Weld?
	if not off or not weld then
		return
	end
	local hand = character and character:FindFirstChild("LeftHand")
	local grip = hand and hand:FindFirstChild("LeftGripAttachment") :: Attachment?
	if hand and grip then
		weld.C0 = grip.CFrame * (off:GetAttribute("Grip") :: CFrame)
		weld.Part0 = hand :: BasePart
	else
		weld.C0 = CFrame.identity
		weld.Part0 = tool:FindFirstChild("Handle") :: BasePart
	end
end

return Offhand
