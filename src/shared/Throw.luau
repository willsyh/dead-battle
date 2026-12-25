--!strict
-- Lintasan senjata lempar. Dihitung dengan cara yang sama di server (damage) dan client (tampilan).

local Throw = {}

-- Titik lempar, arah, dan jarak sampai membentur dinding. Karakter tidak menghalangi.
function Throw.path(root: BasePart, range: number, ignore: { Instance }): (Vector3, Vector3, number)
	local origin = (root.CFrame * CFrame.new(0.5, 0.6, -1)).Position
	local direction = root.CFrame.LookVector
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local skipped = table.clone(ignore)
	for _ = 1, 12 do
		params.FilterDescendantsInstances = skipped
		local hit = workspace:Raycast(origin, direction * range, params)
		if not hit then
			return origin, direction, range
		end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if not model or not model:FindFirstChildOfClass("Humanoid") then
			return origin, direction, math.max(3, hit.Distance - 1)
		end
		table.insert(skipped, model)
	end
	return origin, direction, range
end

return Throw
