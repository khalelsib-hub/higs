-- Builds a detailed starter pirate island if the place has no Workspace.Map yet.
--
-- To use your own map instead, make a Model named "Map" in Workspace containing:
--   Ground    - a Part towers can be placed on
--   Waypoints - a Folder of Parts named "1", "2", "3"... that enemies walk through in order
--   Blockers  - (optional) a Folder of invisible Parts where towers can't be placed
local Lighting = game:GetService("Lighting")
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

local SAND = Color3.fromRGB(232, 208, 150)
local WOOD = Color3.fromRGB(120, 80, 45)
local DARK_WOOD = Color3.fromRGB(80, 52, 32)
local GOLD = Color3.fromRGB(255, 200, 50)
local IRON = Color3.fromRGB(50, 50, 55)

local rng = Random.new(7)

local function part(parent: Instance, props)
	local p = Instance.new(props.Class or "Part")
	props.Class = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

-- Decorations ignore mouse raycasts so they never get in the way of placing towers.
local function deco(parent: Instance, props)
	if props.CanQuery == nil then
		props.CanQuery = false
	end
	return part(parent, props)
end

local function cylinderUp(parent, name, height, diameter, position, color, material)
	return deco(parent, {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

local function blocker(map: Model, position: Vector3, size: Vector3)
	part(map:FindFirstChild("Blockers"), {
		Name = "Blocker",
		Size = size,
		Position = Vector3.new(position.X, GROUND_TOP + size.Y / 2, position.Z),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
end

---------------------------------------------------------------------------
-- Props
---------------------------------------------------------------------------

local function palmTree(parent, base: Vector3, lean: number)
	local tree = Instance.new("Model")
	tree.Name = "PalmTree"
	tree.Parent = parent
	local position = base
	local tilt = 0
	for i = 1, 7 do
		local segment = 2
		tilt += lean
		local cf = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(tilt)) * CFrame.new(0, segment / 2, 0)
		deco(tree, {
			Name = "Trunk",
			Size = Vector3.new(1.6 - i * 0.08, segment + 0.1, 1.6 - i * 0.08),
			CFrame = cf,
			Color = if i % 2 == 0 then Color3.fromRGB(140, 100, 60) else Color3.fromRGB(120, 85, 50),
			Material = Enum.Material.Wood,
		})
		position = (cf * CFrame.new(0, segment / 2, 0)).Position
	end
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local leafCf = CFrame.new(position)
			* CFrame.Angles(0, angle, 0)
			* CFrame.Angles(math.rad(-28), 0, 0)
			* CFrame.new(0, 0, -3)
		deco(tree, {
			Name = "Leaf",
			Size = Vector3.new(1.6, 0.25, 6),
			CFrame = leafCf,
			Color = if i % 2 == 0 then Color3.fromRGB(60, 160, 60) else Color3.fromRGB(80, 180, 70),
			Material = Enum.Material.Grass,
		})
		deco(tree, {
			Name = "LeafTip",
			Size = Vector3.new(1.2, 0.2, 2.5),
			CFrame = leafCf * CFrame.new(0, -0.5, -3.8) * CFrame.Angles(math.rad(-25), 0, 0),
			Color = Color3.fromRGB(70, 170, 65),
			Material = Enum.Material.Grass,
		})
	end
	for i = 0, 2 do
		local angle = i * math.pi * 2 / 3
		deco(tree, {
			Name = "Coconut",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.9,
			Position = position + Vector3.new(math.sin(angle) * 0.6, -0.6, math.cos(angle) * 0.6),
			Color = Color3.fromRGB(95, 60, 30),
		})
	end
end

local function rock(parent, position: Vector3, size: number)
	for i = 1, 3 do
		deco(parent, {
			Name = "Rock",
			Size = Vector3.new(size * rng:NextNumber(0.6, 1.1), size * rng:NextNumber(0.4, 0.8), size * rng:NextNumber(0.6, 1.1)),
			CFrame = CFrame.new(position + Vector3.new(rng:NextNumber(-1, 1) * size * 0.4, size * 0.2, rng:NextNumber(-1, 1) * size * 0.4))
				* CFrame.Angles(rng:NextNumber(0, 0.6), rng:NextNumber(0, 6), rng:NextNumber(0, 0.6)),
			Color = if i == 1 then Color3.fromRGB(120, 120, 125) else Color3.fromRGB(100, 100, 108),
			Material = Enum.Material.Slate,
		})
	end
end

local function crate(parent, position: Vector3, size: number, spin: number)
	local cf = CFrame.new(position + Vector3.new(0, size / 2, 0)) * CFrame.Angles(0, math.rad(spin), 0)
	deco(parent, { Name = "Crate", Size = Vector3.one * size, CFrame = cf, Color = WOOD, Material = Enum.Material.WoodPlanks })
	deco(parent, { Name = "CrateBand", Size = Vector3.new(size + 0.1, 0.3, size + 0.1), CFrame = cf * CFrame.new(0, size * 0.3, 0), Color = DARK_WOOD, Material = Enum.Material.Wood })
	deco(parent, { Name = "CrateBand", Size = Vector3.new(size + 0.1, 0.3, size + 0.1), CFrame = cf * CFrame.new(0, -size * 0.3, 0), Color = DARK_WOOD, Material = Enum.Material.Wood })
end

local function barrel(parent, position: Vector3)
	local center = position + Vector3.new(0, 1.3, 0)
	cylinderUp(parent, "Barrel", 2.6, 2, center, Color3.fromRGB(140, 95, 55), Enum.Material.Wood)
	cylinderUp(parent, "BarrelBand", 0.25, 2.08, center + Vector3.new(0, 0.85, 0), IRON, Enum.Material.Metal)
	cylinderUp(parent, "BarrelBand", 0.25, 2.08, center - Vector3.new(0, 0.85, 0), IRON, Enum.Material.Metal)
end

local function torch(parent, position: Vector3)
	deco(parent, { Name = "TorchPost", Size = Vector3.new(0.5, 5, 0.5), Position = position + Vector3.new(0, 2.5, 0), Color = DARK_WOOD, Material = Enum.Material.Wood })
	local bowl = cylinderUp(parent, "TorchBowl", 0.6, 1.2, position + Vector3.new(0, 5.2, 0), IRON, Enum.Material.Metal)
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 6
	fire.Color = Color3.fromRGB(255, 140, 40)
	fire.SecondaryColor = Color3.fromRGB(255, 220, 90)
	fire.Parent = bowl
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 70)
	light.Range = 16
	light.Brightness = 1.5
	light.Parent = bowl
end

local function flag(parent, base: Vector3, height: number, clothColor: Color3)
	deco(parent, { Name = "FlagPole", Size = Vector3.new(0.4, height, 0.4), Position = base + Vector3.new(0, height / 2, 0), Color = DARK_WOOD, Material = Enum.Material.Wood })
	local clothCenter = base + Vector3.new(2.2, height - 1.6, 0)
	deco(parent, { Name = "Flag", Size = Vector3.new(4, 2.8, 0.1), Position = clothCenter, Color = clothColor, Material = Enum.Material.Fabric })
	deco(parent, { Name = "FlagSkull", Size = Vector3.new(1, 1, 0.12), Position = clothCenter + Vector3.new(0, 0.3, 0), Color = Color3.new(1, 1, 1) })
	deco(parent, { Name = "FlagBone", Size = Vector3.new(2.2, 0.25, 0.12), CFrame = CFrame.new(clothCenter + Vector3.new(0, -0.6, 0)) * CFrame.Angles(0, 0, math.rad(25)), Color = Color3.new(1, 1, 1) })
	deco(parent, { Name = "FlagBone", Size = Vector3.new(2.2, 0.25, 0.12), CFrame = CFrame.new(clothCenter + Vector3.new(0, -0.6, 0)) * CFrame.Angles(0, 0, math.rad(-25)), Color = Color3.new(1, 1, 1) })
end

-- The Royal Armada's warship, moored off the island where enemies land.
local function warship(parent, center: Vector3)
	local ship = Instance.new("Model")
	ship.Name = "ArmadaWarship"
	ship.Parent = parent
	local hullColor = Color3.fromRGB(70, 45, 30)
	local stripe = Color3.fromRGB(40, 70, 160)

	deco(ship, { Name = "Hull", Size = Vector3.new(12, 6, 34), Position = center + Vector3.new(0, 0, 0), Color = hullColor, Material = Enum.Material.WoodPlanks })
	deco(ship, { Name = "HullStripe", Size = Vector3.new(12.2, 0.8, 34.2), Position = center + Vector3.new(0, 1.8, 0), Color = stripe })
	deco(ship, { Class = "WedgePart", Name = "Bow", Size = Vector3.new(12, 6, 8), CFrame = CFrame.new(center + Vector3.new(0, 0, 21)), Color = hullColor, Material = Enum.Material.WoodPlanks })
	deco(ship, { Name = "Deck", Size = Vector3.new(11.4, 0.4, 33.4), Position = center + Vector3.new(0, 3.1, 0), Color = Color3.fromRGB(160, 115, 70), Material = Enum.Material.WoodPlanks })
	deco(ship, { Name = "SternCastle", Size = Vector3.new(12, 4, 9), Position = center + Vector3.new(0, 5, -12.5), Color = hullColor, Material = Enum.Material.WoodPlanks })
	deco(ship, { Name = "SternRail", Size = Vector3.new(12.2, 0.6, 9.2), Position = center + Vector3.new(0, 7.2, -12.5), Color = GOLD, Material = Enum.Material.Metal })
	for _, side in { -1, 1 } do
		deco(ship, { Name = "Rail", Size = Vector3.new(0.5, 1.2, 25), Position = center + Vector3.new(5.8 * side, 3.9, 3), Color = DARK_WOOD, Material = Enum.Material.Wood })
	end
	for i, z in { -2, 9 } do
		local mastHeight = if i == 1 then 26 else 22
		cylinderUp(ship, "Mast", mastHeight, 1.1, center + Vector3.new(0, 3 + mastHeight / 2, z), DARK_WOOD, Enum.Material.Wood)
		deco(ship, { Name = "Yard", Size = Vector3.new(14, 0.5, 0.5), Position = center + Vector3.new(0, 3 + mastHeight * 0.75, z), Color = DARK_WOOD, Material = Enum.Material.Wood })
		deco(ship, { Name = "Sail", Size = Vector3.new(12.5, mastHeight * 0.45, 0.3), CFrame = CFrame.new(center + Vector3.new(0, 3 + mastHeight * 0.5, z + 0.6)) * CFrame.Angles(math.rad(-6), 0, 0), Color = Color3.fromRGB(245, 240, 230), Material = Enum.Material.Fabric })
		deco(ship, { Name = "SailEmblem", Size = Vector3.new(3, 3, 0.35), CFrame = CFrame.new(center + Vector3.new(0, 3 + mastHeight * 0.5, z + 0.45)) * CFrame.Angles(math.rad(-6), 0, math.rad(45)), Color = stripe })
		cylinderUp(ship, "CrowsNest", 1.2, 3, center + Vector3.new(0, 3 + mastHeight - 2, z), DARK_WOOD, Enum.Material.Wood)
		deco(ship, { Name = "Pennant", Size = Vector3.new(0.1, 1.5, 3.5), Position = center + Vector3.new(0, 3 + mastHeight + 0.5, z + 1.8), Color = stripe, Material = Enum.Material.Fabric })
	end
	-- Cannons poking out of the side facing the island.
	for _, z in { -8, -2, 4, 10 } do
		deco(ship, { Name = "GunPort", Size = Vector3.new(0.2, 1.6, 1.6), Position = center + Vector3.new(6.05, 0.4, z), Color = Color3.fromRGB(20, 20, 20) })
		deco(ship, {
			Name = "Cannon",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2.4, 0.9, 0.9),
			Position = center + Vector3.new(6.8, 0.4, z),
			Color = IRON,
			Material = Enum.Material.Metal,
		})
	end
	return ship
end

local function treasureFort(parent, map: Model, chestPos: Vector3)
	local fort = Instance.new("Model")
	fort.Name = "TreasureFort"
	fort.Parent = parent

	-- Log palisade on three sides, open toward the path.
	local x0, x1 = chestPos.X - 12, chestPos.X + 10
	local z0, z1 = chestPos.Z - 9, chestPos.Z + 9
	local function logLine(from: Vector3, to: Vector3)
		local count = math.floor((to - from).Magnitude / 1.3)
		for i = 0, count do
			local p = from:Lerp(to, i / count)
			local height = 6 + (i % 2) * 0.8
			cylinderUp(fort, "Log", height, 1.3, Vector3.new(p.X, GROUND_TOP + height / 2, p.Z), if i % 2 == 0 then WOOD else DARK_WOOD, Enum.Material.Wood)
			deco(fort, { Class = "WedgePart", Name = "LogPoint", Size = Vector3.new(1.2, 0.9, 1.2), Position = Vector3.new(p.X, GROUND_TOP + height + 0.45, p.Z), Color = DARK_WOOD, Material = Enum.Material.Wood })
		end
	end
	logLine(Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z0))
	logLine(Vector3.new(x0, 0, z1), Vector3.new(x1, 0, z1))
	logLine(Vector3.new(x0, 0, z0), Vector3.new(x0, 0, z1))
	torch(fort, Vector3.new(x1 + 1.5, GROUND_TOP, z0 + 2))
	torch(fort, Vector3.new(x1 + 1.5, GROUND_TOP, z1 - 2))
	flag(fort, Vector3.new(x0 + 2, GROUND_TOP, z1 - 2), 16, Color3.fromRGB(15, 15, 15))
	blocker(map, Vector3.new((x0 + x1) / 2, 0, chestPos.Z), Vector3.new(x1 - x0 + 4, 6, z1 - z0 + 4))

	-- The treasure chest, overflowing with gold.
	local base = chestPos
	deco(fort, { Name = "Base", Size = Vector3.new(6, 3, 4), Position = base + Vector3.new(0, 1.5, 0), Color = Color3.fromRGB(130, 75, 35), Material = Enum.Material.WoodPlanks })
	for _, x in { -2.2, 0, 2.2 } do
		deco(fort, { Name = "ChestBand", Size = Vector3.new(0.4, 3.1, 4.1), Position = base + Vector3.new(x, 1.5, 0), Color = GOLD, Material = Enum.Material.Metal })
	end
	deco(fort, { Name = "Lock", Size = Vector3.new(0.8, 1, 0.3), Position = base + Vector3.new(0, 2.3, 2.1), Color = GOLD, Material = Enum.Material.Metal })
	deco(fort, { Name = "Lid", Size = Vector3.new(6.1, 0.6, 4.1), CFrame = CFrame.new(base + Vector3.new(0, 4.4, -2.6)) * CFrame.Angles(math.rad(-70), 0, 0), Color = Color3.fromRGB(130, 75, 35), Material = Enum.Material.WoodPlanks })
	local pile = deco(fort, { Name = "GoldPile", Shape = Enum.PartType.Ball, Size = Vector3.new(5.6, 2.2, 3.6), Position = base + Vector3.new(0, 3.1, 0), Color = GOLD, Material = Enum.Material.Neon })
	for i = 1, 12 do
		cylinderUp(fort, "Coin", 0.15, 0.8, base + Vector3.new(rng:NextNumber(-4, 4), GROUND_TOP + 0.1, rng:NextNumber(-3, 4) + 1), GOLD, Enum.Material.Metal)
		local _ = i
	end
	for _, gem in { { -1.5, Color3.fromRGB(255, 50, 80) }, { 1.2, Color3.fromRGB(60, 200, 255) }, { 0, Color3.fromRGB(80, 255, 120) } } do
		deco(fort, { Name = "Gem", Size = Vector3.one * 0.7, CFrame = CFrame.new(base + Vector3.new(gem[1], 4.1, 0.6)) * CFrame.Angles(0.6, 0.6, 0), Color = gem[2], Material = Enum.Material.Neon })
	end
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 18
	light.Brightness = 2
	light.Parent = pile
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new(0.35, 0)
	sparkle.Lifetime = NumberRange.new(1, 2)
	sparkle.Rate = 12
	sparkle.Speed = NumberRange.new(1, 3)
	sparkle.SpreadAngle = Vector2.new(60, 60)
	sparkle.EmissionDirection = Enum.NormalId.Top
	sparkle.Parent = pile

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 44)
	gui.StudsOffset = Vector3.new(0, 7, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 250
	gui.Parent = pile
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "🏴‍☠️ TREASURE"
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = GOLD
	text.TextStrokeTransparency = 0.2
	text.Parent = gui
end

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(90, 85, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 145, 140)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)

	local function ensure(className: string, name: string)
		local existing = Lighting:FindFirstChild(name)
		if existing then
			return existing
		end
		local effect = Instance.new(className)
		effect.Name = name
		effect.Parent = Lighting
		return effect
	end
	local atmosphere = ensure("Atmosphere", "PirateAtmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(200, 225, 240)
	atmosphere.Decay = Color3.fromRGB(110, 150, 190)
	atmosphere.Glare = 0.4
	atmosphere.Haze = 1.2
	local bloom = ensure("BloomEffect", "PirateBloom")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	local rays = ensure("SunRaysEffect", "PirateSunRays")
	rays.Intensity = 0.06
	rays.Spread = 0.6
	local color = ensure("ColorCorrectionEffect", "PirateColor")
	color.Saturation = 0.18
	color.Contrast = 0.06
	color.TintColor = Color3.fromRGB(255, 250, 240)
end

local function setupTerrain()
	local terrain = Workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(20, 140, 170)
	terrain.WaterTransparency = 0.4
	terrain.WaterReflectance = 0.6
	terrain.WaterWaveSize = 0.25
	terrain.WaterWaveSpeed = 8
	-- Ocean (surface at y = 0)
	terrain:FillBlock(CFrame.new(0, -12, 0), Vector3.new(1200, 24, 1200), Enum.Material.Water)
	-- Shallow sandy shelf under the water and the island body under the ground part
	terrain:FillBlock(CFrame.new(0, -6, 0), Vector3.new(272, 4, 232), Enum.Material.Sand)
	terrain:FillBlock(CFrame.new(0, -2, 0), Vector3.new(244, 4, 204), Enum.Material.Sand)
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------

function MapBuilder.getOrBuild(): Model
	local existing = Workspace:FindFirstChild("Map")
	if existing and existing:FindFirstChild("Ground") and existing:FindFirstChild("Waypoints") then
		if not existing:FindFirstChild("Blockers") then
			local blockers = Instance.new("Folder")
			blockers.Name = "Blockers"
			blockers.Parent = existing
		end
		return existing
	end

	-- The default Baseplate would cover the ocean.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	setupLighting()
	setupTerrain()

	local map = Instance.new("Model")
	map.Name = "Map"
	local blockers = Instance.new("Folder")
	blockers.Name = "Blockers"
	blockers.Parent = map
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = map

	local ground = part(map, {
		Name = "Ground",
		Size = Vector3.new(230, 1, 190),
		Position = Vector3.new(0, GROUND_TOP - 0.5, 0),
		Color = SAND,
		Material = Enum.Material.Sand,
	})
	map.PrimaryPart = ground

	-- Grassy patches between the path rows (nice spots for towers).
	for _, patch in { { 0, -50, 120, 30 }, { 0, 0, 120, 30 }, { 0, 50, 120, 30 } } do
		part(map, {
			Name = "Grass",
			Size = Vector3.new(patch[3], 0.2, patch[4]),
			Position = Vector3.new(patch[1], GROUND_TOP + 0.05, patch[2]),
			Color = Color3.fromRGB(110, 170, 80),
			Material = Enum.Material.Grass,
			CanCollide = false,
		})
	end

	local waypoints = Instance.new("Folder")
	waypoints.Name = "Waypoints"
	waypoints.Parent = map
	local points = {}
	for i, xz in PATH_POINTS do
		local position = Vector3.new(xz[1], GROUND_TOP, xz[2])
		points[i] = position
		part(waypoints, {
			Name = tostring(i),
			Size = Vector3.one,
			Position = position,
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		})
	end

	-- Boardwalk: planks, side beams and posts.
	local pathFolder = Instance.new("Folder")
	pathFolder.Name = "Path"
	pathFolder.Parent = map
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local length = (b - a).Magnitude
		local direction = (b - a).Unit
		local plankCount = math.floor(length / 2)
		for j = 0, plankCount - 1 do
			local center = a + direction * (j * 2 + 1)
			deco(pathFolder, {
				Name = "Plank",
				Size = Vector3.new(PATH_WIDTH, 0.35, 1.85),
				CFrame = CFrame.lookAt(center, center + direction) + Vector3.new(0, 0.18, 0),
				Color = if j % 3 == 0 then Color3.fromRGB(135, 92, 55) elseif j % 3 == 1 then Color3.fromRGB(120, 82, 48) else Color3.fromRGB(145, 100, 60),
				Material = Enum.Material.WoodPlanks,
				CanCollide = false,
				CastShadow = false,
			})
		end
		local mid = (a + b) / 2
		local side = direction:Cross(Vector3.yAxis)
		for _, s in { -1, 1 } do
			local beamCenter = mid + side * s * (PATH_WIDTH / 2 + 0.3)
			deco(pathFolder, {
				Name = "SideBeam",
				Size = Vector3.new(0.6, 0.6, length),
				CFrame = CFrame.lookAt(beamCenter, beamCenter + direction) + Vector3.new(0, 0.3, 0),
				Color = DARK_WOOD,
				Material = Enum.Material.Wood,
				CanCollide = false,
			})
			for k = 0, math.floor(length / 14) do
				local postPos = a + direction * math.min(k * 14, length) + side * s * (PATH_WIDTH / 2 + 0.3)
				deco(pathFolder, { Name = "Post", Size = Vector3.new(0.7, 1.8, 0.7), Position = postPos + Vector3.new(0, 0.9, 0), Color = DARK_WOOD, Material = Enum.Material.Wood })
				cylinderUp(pathFolder, "RopeKnot", 0.3, 0.9, postPos + Vector3.new(0, 1.5, 0), Color3.fromRGB(200, 170, 110), Enum.Material.Fabric)
			end
		end
	end
	-- Round platforms at each corner so the turns look clean.
	for i = 2, #points - 1 do
		cylinderUp(pathFolder, "Corner", 0.36, PATH_WIDTH + 1.2, points[i] + Vector3.new(0, 0.18, 0), Color3.fromRGB(125, 85, 50), Enum.Material.WoodPlanks)
		local torchPos = points[i] + (points[i] - Vector3.new(0, points[i].Y, 0)).Unit * 7
		torch(decor, torchPos)
		blocker(map, torchPos, Vector3.new(3, 6, 3))
	end

	-- Enemy warship and gangplank at the start of the path.
	local shipCenter = Vector3.new(-138, 0.5, -75)
	warship(decor, shipCenter)
	local plankFrom = shipCenter + Vector3.new(6, 3.3, 0)
	local plankTo = points[1] + Vector3.new(0, 0.3, 0)
	deco(decor, {
		Name = "Gangplank",
		Size = Vector3.new(4, 0.4, (plankTo - plankFrom).Magnitude),
		CFrame = CFrame.lookAt((plankFrom + plankTo) / 2, plankTo),
		Color = Color3.fromRGB(150, 105, 65),
		Material = Enum.Material.WoodPlanks,
	})

	-- The treasure fort at the end of the path.
	treasureFort(decor, map, points[#points] + Vector3.new(-8, 0, 0))

	-- Scenery around the edges (each spot also blocks tower placement).
	local palms = { { 100, -5, 4 }, { 106, 30, -4 }, { 96, -48, 3 }, { -100, -10, -3 }, { -104, 35, 4 }, { -96, -50, -4 }, { 30, -90, 3 }, { -40, -90, -3 }, { 40, 91, 4 }, { 104, -88, -3 } }
	for _, palm in palms do
		local position = Vector3.new(palm[1], GROUND_TOP, palm[2])
		palmTree(decor, position, palm[3])
		blocker(map, position, Vector3.new(4, 6, 4))
	end
	for _, r in { { 108, 88, 5 }, { -60, -91, 4 }, { 90, -70, 3.5 }, { -108, 55, 4 }, { 60, 91, 3 } } do
		local position = Vector3.new(r[1], GROUND_TOP, r[2])
		rock(decor, position, r[3])
		blocker(map, position, Vector3.new(r[3] * 1.6, 6, r[3] * 1.6))
	end
	-- Supply pile near the player spawn.
	local supplies = Vector3.new(92, GROUND_TOP, 8)
	crate(decor, supplies, 3, 10)
	crate(decor, supplies + Vector3.new(3.2, 0, 1), 2.5, -20)
	crate(decor, supplies + Vector3.new(0.5, 3, 0.3), 2.2, 35)
	barrel(decor, supplies + Vector3.new(-3, 0, 3))
	barrel(decor, supplies + Vector3.new(-3.2, 0, -1))
	blocker(map, supplies, Vector3.new(12, 6, 10))
	local cannonPile = Vector3.new(-92, GROUND_TOP, -2)
	barrel(decor, cannonPile)
	barrel(decor, cannonPile + Vector3.new(2.4, 0, 1))
	crate(decor, cannonPile + Vector3.new(0, 0, -3.2), 2.6, 15)
	blocker(map, cannonPile, Vector3.new(9, 6, 10))

	-- Player spawn: a little wooden dock with a flag.
	local spawnPos = Vector3.new(100, GROUND_TOP, 55)
	deco(decor, { Name = "SpawnDeck", Size = Vector3.new(14, 0.6, 14), Position = spawnPos + Vector3.new(0, 0.3, 0), Color = Color3.fromRGB(150, 105, 65), Material = Enum.Material.WoodPlanks })
	flag(decor, spawnPos + Vector3.new(-6, 0.6, 6), 12, Color3.fromRGB(15, 15, 15))
	torch(decor, spawnPos + Vector3.new(6, 0.6, -6))
	blocker(map, spawnPos, Vector3.new(15, 6, 15))
	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(6, 0.4, 6)
	spawnLocation.Position = spawnPos + Vector3.new(0, 0.8, 0)
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Color = Color3.fromRGB(255, 200, 50)
	spawnLocation.Material = Enum.Material.Neon
	spawnLocation.Transparency = 0.4
	spawnLocation.CanQuery = false
	spawnLocation.Parent = map

	map.Parent = Workspace
	return map
end

return MapBuilder
