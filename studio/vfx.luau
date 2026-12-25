-- Dijalankan sekali di Studio (mode Edit): aset finisher mewah dari assets/vfx.
-- Goresan kuas (vfx_mewah.glb) dan langit lukisan (langit_*.png), dipakai modul Strokes dan Stage.
local folder = game:GetService("ReplicatedStorage"):WaitForChild("DeadBattle")
local old = folder:FindFirstChild("VfxParts")
if old then old:Destroy() end
local parts = Instance.new("Folder")
parts.Name = "VfxParts"

-- Nama, mesh, dan jarak pusat mesh dari titik putar goresan.
for _, info in {
	{ "VfxArcA", 80026274046140, Vector3.new(0.3362, 3.6978, 0.0) },
	{ "VfxArcACore", 89967386638927, Vector3.new(0.316, 3.5932, 0.0) },
	{ "VfxArcB", 82354171845266, Vector3.new(0.2846, 1.7489, 0.0) },
	{ "VfxArcBCore", 135758112808398, Vector3.new(0.2111, 1.6475, 0.0) },
	{ "VfxChips", 83024756535679, Vector3.new(0.3808, 0.0317, 0.0) },
	{ "VfxLineA", 89503515641299, Vector3.new(0.0, 0.0863, 0.0) },
	{ "VfxLineACore", 85270259939301, Vector3.new(0.0, 0.0343, 0.0) },
	{ "VfxLineB", 127198362384231, Vector3.new(-0.0001, 0.6796, 0.0) },
	{ "VfxLineBCore", 128683099900931, Vector3.new(-0.0001, 0.9745, 0.0) },
	{ "VfxRing", 131301131191393, Vector3.new(0.0036, -0.0633, 0.0) },
	{ "VfxSplashA", 95397586376409, Vector3.new(-0.4198, -0.0428, 0.0) },
	{ "VfxSplashB", 91832283264632, Vector3.new(-0.1819, -0.1264, 0.0) },
	{ "VfxStar", 112262435368772, Vector3.new(-0.3067, 0.3531, 0.0) },
	{ "VfxStarCore", 72426570467453, Vector3.new(-0.184, 0.2118, 0.0) },
	{ "VfxStreaks", 93071570495398, Vector3.new(-0.1577, -0.0193, 0.0) },
} do
	local name, id, offset = table.unpack(info :: any)
	local mesh = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromAssetId(id), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	mesh.Name = name
	mesh.Material = Enum.Material.Neon
	mesh.Anchored = true
	mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow = false, false, false, false
	mesh:SetAttribute("Offset", offset)
	mesh.Parent = parts
end

local sky = Instance.new("Sky")
sky.Name = "LangitLukisan"
sky.CelestialBodiesShown = false
sky.StarCount = 0
sky.SkyboxFt = "rbxassetid://125367979392485"
sky.SkyboxLf = "rbxassetid://127192271924767"
sky.SkyboxBk = "rbxassetid://119464100090147"
sky.SkyboxRt = "rbxassetid://97392117564157"
sky.SkyboxUp = "rbxassetid://85076273083397"
sky.SkyboxDn = "rbxassetid://121355792801302"
sky.Parent = parts
parts.Parent = folder
return "vfx terpasang: " .. #parts:GetChildren()
