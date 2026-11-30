-- Builds a starter pirate island if the place has no Workspace.Map yet.
--
-- To use your own map instead, make a Model named "Map" in Workspace containing:
--   Ground    - a Part towers can be placed on
--   Waypoints - a Folder of Parts named "1", "2", "3"... that enemies walk through in order
--   Base      - (optional) the treasure enemies are attacking
local Workspace = game:GetService("Workspace")

local MapBuilder = {}

local PATH_POINTS = {
	{ -105, -75 },
	{ 70, -75 },
	{ 70, -25 },
	{ -70, -25 },
	{ -70, 25 },
	{ 70, 25 },
	{ 70, 75 },
	{ -90, 75 },
}
local GROUND_TOP = 1
local PATH_WIDTH = 8

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		p[key] = value
	end
	return p
end

function MapBuilder.getOrBuild(): Model
	local existing = Workspace:FindFirstChild("Map")
	if existing and existing:FindFirstChild("Ground") and existing:FindFirstChild("Waypoints") then
		return existing
	end

	local map = Instance.new("Model")
	map.Name = "Map"

	part({
		Name = "Sea",
		Size = Vector3.new(600, 1, 600),
		Position = Vector3.new(0, -0.6, 0),
		Color = Color3.fromRGB(30, 110, 170),
		Material = Enum.Material.Glass,
		Transparency = 0.15,
		CanQuery = false,
		Parent = map,
	})

	local ground = part({
		Name = "Ground",
		Size = Vector3.new(230, 1, 190),
		Position = Vector3.new(0, GROUND_TOP - 0.5, 0),
		Color = Color3.fromRGB(225, 200, 140),
		Material = Enum.Material.Sand,
		Parent = map,
	})
	map.PrimaryPart = ground

	local waypoints = Instance.new("Folder")
	waypoints.Name = "Waypoints"
	waypoints.Parent = map

	local points = {}
	for i, xz in PATH_POINTS do
		local position = Vector3.new(xz[1], GROUND_TOP, xz[2])
		points[i] = position
		part({
			Name = tostring(i),
			Size = Vector3.new(1, 1, 1),
			Position = position,
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			Parent = waypoints,
		})
	end

	-- Boardwalk path between waypoints.
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local length = (b - a).Magnitude + PATH_WIDTH
		local mid = (a + b) / 2
		part({
			Name = "Path",
			Size = Vector3.new(PATH_WIDTH, 0.3, length),
			CFrame = CFrame.lookAt(mid, b) + Vector3.new(0, 0.15, 0),
			Color = Color3.fromRGB(120, 80, 45),
			Material = Enum.Material.WoodPlanks,
			CanCollide = false,
			Parent = map,
		})
	end

	-- Enemy landing ship at the start.
	part({
		Name = "Spawn",
		Size = Vector3.new(10, 4, 14),
		Position = points[1] + Vector3.new(-6, 2, 0),
		Color = Color3.fromRGB(90, 60, 40),
		Material = Enum.Material.Wood,
		CanQuery = false,
		Parent = map,
	})

	-- The treasure chest being defended.
	local base = part({
		Name = "Base",
		Size = Vector3.new(8, 6, 6),
		Position = points[#points] + Vector3.new(-6, 3, 0),
		Color = Color3.fromRGB(255, 200, 40),
		Material = Enum.Material.Neon,
		CanQuery = false,
		Parent = map,
	})
	local label = Instance.new("BillboardGui")
	label.Size = UDim2.fromOffset(200, 40)
	label.StudsOffset = Vector3.new(0, 6, 0)
	label.AlwaysOnTop = true
	label.Parent = base
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "🏴‍☠️ TREASURE"
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Parent = label

	-- Palm trees for decoration (kept away from the path).
	for _, xz in { { -100, 0 }, { 100, 0 }, { 0, 50 }, { 0, -50 }, { 100, -85 }, { -100, 50 } } do
		local trunkBase = Vector3.new(xz[1], GROUND_TOP, xz[2])
		part({
			Name = "PalmTrunk",
			Size = Vector3.new(1.5, 12, 1.5),
			Position = trunkBase + Vector3.new(0, 6, 0),
			Color = Color3.fromRGB(130, 90, 50),
			Material = Enum.Material.Wood,
			Parent = map,
		})
		part({
			Name = "PalmLeaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(8, 3, 8),
			Position = trunkBase + Vector3.new(0, 12.5, 0),
			Color = Color3.fromRGB(60, 160, 70),
			Material = Enum.Material.Grass,
			Parent = map,
		})
	end

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(8, 1, 8)
	spawnLocation.Position = Vector3.new(100, GROUND_TOP + 0.5, 50)
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Transparency = 0.5
	spawnLocation.Parent = map

	map.Parent = Workspace
	return map
end

return MapBuilder
