-- Helpers for the enemy path, shared so the placement preview matches server validation.
local PathUtil = {}

function PathUtil.getWaypoints(map: Instance): { Vector3 }
	local parts = map:WaitForChild("Waypoints"):GetChildren()
	table.sort(parts, function(a, b)
		return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
	end)
	local points = {}
	for _, part in parts do
		if part:IsA("BasePart") then
			table.insert(points, part.Position)
		end
	end
	return points
end

-- Horizontal distance from a point to the nearest path segment.
function PathUtil.distanceToPath(point: Vector3, waypoints: { Vector3 }): number
	local p = Vector2.new(point.X, point.Z)
	local best = math.huge
	for i = 1, #waypoints - 1 do
		local a = Vector2.new(waypoints[i].X, waypoints[i].Z)
		local b = Vector2.new(waypoints[i + 1].X, waypoints[i + 1].Z)
		local ab = b - a
		local lengthSq = ab:Dot(ab)
		local t = if lengthSq > 0 then math.clamp((p - a):Dot(ab) / lengthSq, 0, 1) else 0
		best = math.min(best, (p - (a + ab * t)).Magnitude)
	end
	return best
end

-- True if the point is inside one of the map's Blockers boxes (decorations, fort, spawn).
function PathUtil.isBlocked(map: Instance, point: Vector3): boolean
	local blockers = map:FindFirstChild("Blockers")
	if not blockers then
		return false
	end
	for _, box in blockers:GetChildren() do
		if box:IsA("BasePart") then
			local relative = box.CFrame:PointToObjectSpace(point)
			if math.abs(relative.X) <= box.Size.X / 2 and math.abs(relative.Z) <= box.Size.Z / 2 then
				return true
			end
		end
	end
	return false
end

function PathUtil.flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

return PathUtil
