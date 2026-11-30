-- Builds blocky anime-pirate character models out of Parts from a "Look" table.
-- Used by the server (towers, enemies) and the client (menu previews, placement ghost).
--
-- Characters stand on `baseCFrame` (feet at its position) and face its LookVector (-Z).
--
-- options.Weld     = true  -> parts are welded to an anchored Root, so moving Root moves the whole model
--                   false -> every part is anchored in place (for ViewportFrames)
-- options.CanQuery = whether mouse raycasts can hit the parts (true for clickable towers)
-- options.Transparency = extra transparency for every part (placement ghost)
local CharacterModels = {}

local SMOOTH = Enum.Material.SmoothPlastic
local METAL = Enum.Material.Metal
local NEON = Enum.Material.Neon
local WOOD = Enum.Material.Wood

local GOLD = Color3.fromRGB(255, 200, 60)
local DARK_LEATHER = Color3.fromRGB(60, 40, 28)
local STEEL = Color3.fromRGB(200, 205, 215)
local IRON = Color3.fromRGB(55, 55, 62)
local WOOD_COLOR = Color3.fromRGB(110, 75, 45)

local function scaled(offset: CFrame, s: number): CFrame
	return CFrame.new(offset.Position * s) * offset.Rotation
end

local function deg(x: number): number
	return math.rad(x)
end

function CharacterModels.build(look, baseCFrame: CFrame, options)
	options = options or {}
	local s = look.Scale or 1
	local weld = options.Weld ~= false
	local canQuery = options.CanQuery == true
	local extraTransparency = options.Transparency or 0

	local model = Instance.new("Model")
	model.Name = "Character"

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * s
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CFrame = baseCFrame * CFrame.new(0, 2.5 * s, 0)
	root.Parent = model
	model.PrimaryPart = root

	local function add(name: string, size: Vector3, offset: CFrame, color: Color3, extra)
		extra = extra or {}
		local part = Instance.new(extra.Class or "Part")
		part.Name = name
		part.Size = size * s
		part.CFrame = baseCFrame * scaled(offset, s)
		part.Color = color
		part.Material = extra.Material or SMOOTH
		if extra.Shape then
			part.Shape = extra.Shape
		end
		part.Transparency = math.clamp((extra.Transparency or 0) + extraTransparency, 0, 1)
		part.Reflectance = extra.Reflectance or 0
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = canQuery
		part.CastShadow = extra.CastShadow ~= false
		if weld then
			part.Anchored = false
			part.Massless = true
			local w = Instance.new("Weld")
			w.Part0 = root
			w.Part1 = part
			w.C0 = root.CFrame:ToObjectSpace(part.CFrame)
			w.Parent = part
		else
			part.Anchored = true
		end
		part.Parent = model
		return part
	end

	local function light(part: BasePart, color: Color3, range: number, brightness: number?)
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range * s
		l.Brightness = brightness or 2
		l.Parent = part
	end

	local function cylinderY(name, length, diameter, offset, color, extra)
		-- A cylinder standing upright (Roblox cylinders run along X by default).
		extra = extra or {}
		extra.Shape = Enum.PartType.Cylinder
		return add(name, Vector3.new(length, diameter, diameter), offset * CFrame.Angles(0, 0, deg(90)), color, extra)
	end

	local function cylinderZ(name, length, diameter, offset, color, extra)
		-- A cylinder pointing forward/back.
		extra = extra or {}
		extra.Shape = Enum.PartType.Cylinder
		return add(name, Vector3.new(length, diameter, diameter), offset * CFrame.Angles(0, deg(90), 0), color, extra)
	end

	if look.Kind == "Kraken" then
		CharacterModels.buildKraken(look, add, cylinderY, light)
	else
		CharacterModels.buildHumanoid(look, add, cylinderY, cylinderZ, light)
	end

	-- Sparkly aura for high-rarity units.
	if look.Aura then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(look.Aura)
		emitter.LightEmission = 1
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 * s), NumberSequenceKeypoint.new(1, 0) })
		emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		emitter.Lifetime = NumberRange.new(1, 1.8)
		emitter.Rate = 10
		emitter.Speed = NumberRange.new(1, 2.5)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Parent = root
		light(root, look.Aura, 10, 1.5)
	end

	return model
end

function CharacterModels.buildHumanoid(look, add, cylinderY, cylinderZ, light)
	local skin = look.Skin or Color3.fromRGB(255, 215, 175)
	local shirt = look.Shirt or Color3.fromRGB(240, 240, 235)
	local coat = look.Coat
	local pants = look.Pants or Color3.fromRGB(90, 70, 50)
	local boots = look.Boots or Color3.fromRGB(40, 28, 20)
	local sleeves = coat or shirt

	-- Legs and boots
	for _, side in { -1, 1 } do
		add("Leg", Vector3.new(0.9, 2, 0.9), CFrame.new(0.5 * side, 1.1, 0), pants)
		add("Boot", Vector3.new(1, 0.75, 1.2), CFrame.new(0.5 * side, 0.375, -0.1), boots)
		add("BootCuff", Vector3.new(1.08, 0.3, 1.08), CFrame.new(0.5 * side, 0.85, 0), boots)
	end

	-- Torso
	add("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3.05, 0), shirt)
	if coat then
		add("CoatLeft", Vector3.new(0.72, 2.06, 1.08), CFrame.new(-0.66, 3.05, 0), coat)
		add("CoatRight", Vector3.new(0.72, 2.06, 1.08), CFrame.new(0.66, 3.05, 0), coat)
		add("CoatBack", Vector3.new(2.06, 2.06, 0.4), CFrame.new(0, 3.05, 0.35), coat)
		add("Collar", Vector3.new(2.2, 0.35, 1.18), CFrame.new(0, 4.0, 0.02), coat)
		if look.CoatTrim then
			add("TrimLeft", Vector3.new(0.12, 2.06, 0.1), CFrame.new(-0.3, 3.05, -0.55), look.CoatTrim)
			add("TrimRight", Vector3.new(0.12, 2.06, 0.1), CFrame.new(0.3, 3.05, -0.55), look.CoatTrim)
		end
		if look.LongCoat then
			add("CoatTailLeft", Vector3.new(0.98, 1.5, 1.08), CFrame.new(-0.52, 1.5, 0.02), coat)
			add("CoatTailRight", Vector3.new(0.98, 1.5, 1.08), CFrame.new(0.52, 1.5, 0.02), coat)
		end
	end
	if look.Stripes then
		for i = 0, 2 do
			add("Stripe", Vector3.new(2.02, 0.18, 1.02), CFrame.new(0, 2.6 + i * 0.5, 0), look.Stripes)
		end
	end

	-- Belt and sash
	add("Belt", Vector3.new(2.12, 0.32, 1.12), CFrame.new(0, 2.2, 0), DARK_LEATHER)
	add("Buckle", Vector3.new(0.45, 0.36, 0.08), CFrame.new(0, 2.2, -0.58), GOLD, { Material = METAL })
	if look.Sash then
		add("Sash", Vector3.new(2.7, 0.4, 1.14), CFrame.new(0, 3.1, 0) * CFrame.Angles(0, 0, deg(38)), look.Sash)
	end

	-- Arms and hands
	for _, side in { -1, 1 } do
		add("Arm", Vector3.new(0.9, 2, 0.9), CFrame.new(1.45 * side, 3.05, 0), sleeves)
		add("Hand", Vector3.new(0.72, 0.72, 0.72), CFrame.new(1.45 * side, 1.75, 0), skin)
		if look.Epaulettes then
			add("Epaulette", Vector3.new(1.05, 0.25, 1.05), CFrame.new(1.45 * side, 4.12, 0), look.Epaulettes, { Material = METAL })
		end
		if look.Cuffs then
			add("Cuff", Vector3.new(0.98, 0.3, 0.98), CFrame.new(1.45 * side, 2.2, 0), look.Cuffs)
		end
	end

	-- Head and anime face
	add("Head", Vector3.new(1.45, 1.45, 1.45), CFrame.new(0, 4.78, 0), skin)
	local eyeColor = look.EyeColor or Color3.fromRGB(25, 25, 35)
	local eyeExtra = if look.GlowEyes then { Material = NEON } else nil
	for _, side in { -1, 1 } do
		if not (look.Eyepatch and side == -1) then
			add("Eye", Vector3.new(0.24, 0.42, 0.05), CFrame.new(0.3 * side, 4.82, -0.735), eyeColor, eyeExtra)
			add("EyeShine", Vector3.new(0.09, 0.12, 0.03), CFrame.new(0.3 * side - 0.04, 4.95, -0.765), Color3.new(1, 1, 1), { Material = NEON, CastShadow = false })
		end
		if look.Angry then
			add("Brow", Vector3.new(0.42, 0.09, 0.05), CFrame.new(0.3 * side, 5.15, -0.735) * CFrame.Angles(0, 0, deg(-20 * side)), Color3.fromRGB(30, 20, 15))
		end
	end
	add("Mouth", Vector3.new(0.36, 0.08, 0.05), CFrame.new(0, 4.38, -0.735), Color3.fromRGB(150, 50, 50))
	if look.Blush then
		for _, side in { -1, 1 } do
			add("Blush", Vector3.new(0.26, 0.1, 0.03), CFrame.new(0.48 * side, 4.55, -0.74), Color3.fromRGB(255, 140, 150), { CastShadow = false })
		end
	end
	if look.Eyepatch then
		add("Eyepatch", Vector3.new(0.48, 0.46, 0.07), CFrame.new(-0.3, 4.84, -0.75), Color3.fromRGB(15, 15, 15))
		add("PatchStrap", Vector3.new(1.5, 0.1, 1.5), CFrame.new(0, 4.95, 0) * CFrame.Angles(0, 0, deg(-18)), Color3.fromRGB(15, 15, 15))
	end
	if look.Earring then
		add("Earring", Vector3.new(0.22, 0.22, 0.22), CFrame.new(0.76, 4.45, 0), GOLD, { Material = METAL, Shape = Enum.PartType.Ball })
	end

	-- Hair
	local hair = look.Hair or Color3.fromRGB(50, 35, 25)
	local hatCoversTop = look.Hat == "hood" or look.Hat == "helmet"
	if look.HairStyle and look.HairStyle ~= "none" then
		if not hatCoversTop then
			add("HairTop", Vector3.new(1.55, 0.45, 1.55), CFrame.new(0, 5.55, 0.03), hair)
			add("Fringe", Vector3.new(1.55, 0.35, 0.2), CFrame.new(0, 5.3, -0.7), hair)
		end
		add("HairBack", Vector3.new(1.55, 1.0, 0.3), CFrame.new(0, 5.0, 0.66), hair)
		if look.HairStyle == "long" then
			add("HairLong", Vector3.new(1.55, 1.9, 0.35), CFrame.new(0, 4.1, 0.7), hair)
			for _, side in { -1, 1 } do
				add("HairSide", Vector3.new(0.25, 1.5, 1.2), CFrame.new(0.78 * side, 4.6, 0.15), hair)
			end
		elseif look.HairStyle == "spiky" and not hatCoversTop then
			for i, angle in { -40, -15, 15, 40 } do
				add("Spike", Vector3.new(0.35, 1.0, 0.6), CFrame.new((i - 2.5) * 0.38, 5.95, 0.1) * CFrame.Angles(0, 0, deg(-angle)), hair, { Class = "WedgePart" })
			end
		elseif look.HairStyle == "ponytail" then
			add("Ponytail", Vector3.new(0.45, 1.6, 0.45), CFrame.new(0, 4.6, 1.0) * CFrame.Angles(deg(20), 0, 0), hair)
		end
	end

	-- Beard
	if look.Beard then
		local beard = look.Beard
		if look.BeardStyle == "long" then
			add("Beard", Vector3.new(1.4, 1.1, 0.4), CFrame.new(0, 4.05, -0.62), beard)
			add("BeardTip", Vector3.new(1.0, 0.9, 0.4), CFrame.new(0, 3.2, -0.62) * CFrame.Angles(0, 0, deg(0)), beard)
		else
			add("Beard", Vector3.new(1.3, 0.55, 0.3), CFrame.new(0, 4.2, -0.65), beard)
		end
		add("Moustache", Vector3.new(0.8, 0.15, 0.1), CFrame.new(0, 4.5, -0.75), beard)
	end

	-- Hats
	local hatColor = look.HatColor or Color3.fromRGB(30, 30, 35)
	local trim = look.HatTrim
	if look.Hat == "bandana" then
		add("Bandana", Vector3.new(1.55, 0.55, 1.55), CFrame.new(0, 5.45, 0), hatColor)
		add("BandanaKnot", Vector3.new(0.35, 0.35, 0.3), CFrame.new(0, 5.3, 0.85), hatColor)
		add("BandanaTail", Vector3.new(0.25, 0.75, 0.12), CFrame.new(0.15, 4.85, 0.9) * CFrame.Angles(0, 0, deg(-15)), hatColor)
	elseif look.Hat == "tricorn" or look.Hat == "captain" then
		local big = look.Hat == "captain"
		local brim = if big then 3.1 else 2.5
		cylinderY("HatBrim", 0.22, brim, CFrame.new(0, 5.55, 0), hatColor)
		if trim then
			cylinderY("HatTrim", 0.1, brim + 0.08, CFrame.new(0, 5.67, 0), trim, { Material = METAL })
		end
		add("HatCrown", Vector3.new(1.5, if big then 1.05 else 0.7, 1.5), CFrame.new(0, if big then 6.15 else 5.98, 0), hatColor)
		-- upturned front brim
		add("HatFront", Vector3.new(brim * 0.7, 0.6, 0.2), CFrame.new(0, 5.8, -brim * 0.42) * CFrame.Angles(deg(-25), 0, 0), hatColor)
		if big then
			add("Skull", Vector3.new(0.5, 0.5, 0.08), CFrame.new(0, 6.15, -0.8), Color3.new(1, 1, 1))
			add("SkullEyeL", Vector3.new(0.12, 0.12, 0.04), CFrame.new(-0.1, 6.2, -0.85), Color3.new(0, 0, 0))
			add("SkullEyeR", Vector3.new(0.12, 0.12, 0.04), CFrame.new(0.1, 6.2, -0.85), Color3.new(0, 0, 0))
		end
		if look.Feather then
			add("Feather", Vector3.new(0.15, 1.8, 0.8), CFrame.new(0.7, 6.6, 0.35) * CFrame.Angles(deg(-25), 0, deg(-20)), look.Feather, { Class = "WedgePart" })
		end
	elseif look.Hat == "hood" then
		add("HoodTop", Vector3.new(1.75, 0.35, 1.75), CFrame.new(0, 5.65, 0.05), hatColor)
		add("HoodBack", Vector3.new(1.75, 1.7, 0.3), CFrame.new(0, 4.9, 0.8), hatColor)
		for _, side in { -1, 1 } do
			add("HoodSide", Vector3.new(0.3, 1.7, 1.5), CFrame.new(0.88 * side, 4.9, 0.08), hatColor)
		end
		add("HoodPoint", Vector3.new(0.6, 0.9, 0.6), CFrame.new(0, 5.9, 0.6) * CFrame.Angles(deg(-30), 0, 0), hatColor, { Class = "WedgePart" })
		add("Mantle", Vector3.new(2.4, 0.5, 1.4), CFrame.new(0, 4.1, 0.05), hatColor)
	elseif look.Hat == "crown" then
		cylinderY("CrownBand", 0.4, 1.6, CFrame.new(0, 5.65, 0), GOLD, { Material = METAL })
		for i = 0, 5 do
			local angle = i * math.pi / 3
			add("CrownSpike", Vector3.new(0.26, 0.6, 0.26), CFrame.new(math.sin(angle) * 0.68, 6.1, math.cos(angle) * 0.68), GOLD, { Material = METAL })
		end
		local gem = add("CrownGem", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 5.65, -0.8), look.Accent or Color3.fromRGB(60, 230, 220), { Material = NEON, Shape = Enum.PartType.Ball })
		light(gem, look.Accent or Color3.fromRGB(60, 230, 220), 6, 1)
	elseif look.Hat == "cap" then
		cylinderY("Cap", 0.65, 1.65, CFrame.new(0, 5.75, 0), hatColor)
		cylinderY("CapBand", 0.22, 1.68, CFrame.new(0, 5.5, 0), trim or Color3.new(1, 1, 1))
		add("CapVisor", Vector3.new(1.2, 0.12, 0.6), CFrame.new(0, 5.45, -0.9), Color3.fromRGB(20, 20, 25))
		add("CapBadge", Vector3.new(0.3, 0.3, 0.05), CFrame.new(0, 5.75, -0.84), GOLD, { Material = METAL })
	elseif look.Hat == "helmet" then
		add("Helmet", Vector3.new(1.65, 1.15, 1.65), CFrame.new(0, 5.2, 0), hatColor, { Material = METAL })
		add("HelmetCrest", Vector3.new(0.25, 0.55, 1.5), CFrame.new(0, 5.95, 0), trim or Color3.fromRGB(200, 40, 40))
		add("Visor", Vector3.new(1.5, 0.12, 0.08), CFrame.new(0, 4.95, -0.83), Color3.fromRGB(20, 20, 20))
	end

	-- Cape
	if look.Cape then
		add("Cape", Vector3.new(2.3, 3.7, 0.15), CFrame.new(0, 2.6, 0.7) * CFrame.Angles(deg(6), 0, 0), look.Cape)
		add("CapeClasp", Vector3.new(0.35, 0.35, 0.35), CFrame.new(0, 3.9, -0.55), GOLD, { Material = METAL, Shape = Enum.PartType.Ball })
	end

	-- Parrot on the left shoulder
	if look.Parrot then
		local base = CFrame.new(-1.45, 4.5, 0.1)
		add("ParrotBody", Vector3.new(0.45, 0.65, 0.55), base, Color3.fromRGB(220, 40, 40))
		add("ParrotHead", Vector3.new(0.4, 0.4, 0.4), base * CFrame.new(0, 0.5, -0.1), Color3.fromRGB(220, 40, 40))
		add("ParrotBeak", Vector3.new(0.18, 0.2, 0.25), base * CFrame.new(0, 0.45, -0.38), Color3.fromRGB(255, 200, 40))
		add("ParrotWing", Vector3.new(0.12, 0.55, 0.45), base * CFrame.new(-0.27, -0.05, 0), Color3.fromRGB(40, 120, 230))
		add("ParrotTail", Vector3.new(0.22, 0.7, 0.12), base * CFrame.new(0, -0.55, 0.3) * CFrame.Angles(deg(25), 0, 0), Color3.fromRGB(40, 120, 230))
	end

	CharacterModels.buildWeapon(look, add, cylinderY, cylinderZ, light)
end

function CharacterModels.buildWeapon(look, add, cylinderY, cylinderZ, light)
	local weapon = look.Weapon
	local color = look.WeaponColor or STEEL
	local R = 1.45 -- right hand X
	local handY = 1.75

	local function cutlass(x, length)
		length = length or 2.2
		add("Grip", Vector3.new(0.18, 0.18, 0.65), CFrame.new(x, handY, -0.25), DARK_LEATHER)
		add("Guard", Vector3.new(0.65, 0.16, 0.16), CFrame.new(x, handY, -0.6), GOLD, { Material = METAL })
		add("Blade", Vector3.new(0.1, 0.34, length), CFrame.new(x, handY + 0.05, -0.65 - length / 2), color, { Material = METAL, Reflectance = 0.2 })
		add("BladeTip", Vector3.new(0.1, 0.34, 0.4), CFrame.new(x, handY + 0.05, -0.65 - length - 0.2), color, { Material = METAL, Class = "WedgePart" })
	end

	if weapon == "cutlass" then
		cutlass(R)
	elseif weapon == "twinsabers" then
		cutlass(R)
		cutlass(-R)
	elseif weapon == "dagger" then
		cutlass(R, 1)
	elseif weapon == "musket" then
		add("Stock", Vector3.new(0.32, 0.45, 1.1), CFrame.new(R, handY + 0.15, -0.15), WOOD_COLOR, { Material = WOOD })
		cylinderZ("Barrel", 3.2, 0.2, CFrame.new(R, handY + 0.25, -2.2), IRON, { Material = METAL })
		add("Bayonet", Vector3.new(0.06, 0.12, 0.8), CFrame.new(R, handY + 0.25, -4.1), STEEL, { Material = METAL })
	elseif weapon == "keg" then
		cylinderY("Keg", 1.3, 1.15, CFrame.new(-R, 4.7, 0.25) * CFrame.Angles(deg(90), 0, 0), WOOD_COLOR, { Material = WOOD })
		local bomb = add("Bomb", Vector3.new(0.95, 0.95, 0.95), CFrame.new(R, handY - 0.15, -0.55), Color3.fromRGB(25, 25, 30), { Shape = Enum.PartType.Ball })
		add("Fuse", Vector3.new(0.1, 0.4, 0.1), CFrame.new(R, handY + 0.45, -0.55), Color3.fromRGB(200, 180, 120))
		local spark = add("Spark", Vector3.new(0.22, 0.22, 0.22), CFrame.new(R, handY + 0.7, -0.55), Color3.fromRGB(255, 170, 40), { Material = NEON, Shape = Enum.PartType.Ball })
		light(spark, Color3.fromRGB(255, 150, 40), 5, 1.5)
		local _ = bomb
	elseif weapon == "handcannon" then
		cylinderZ("CannonBarrel", 2.6, 0.95, CFrame.new(R + 0.1, 2.3, -1.1), IRON, { Material = METAL })
		cylinderZ("CannonMuzzle", 0.3, 1.15, CFrame.new(R + 0.1, 2.3, -2.4), IRON, { Material = METAL })
		cylinderZ("CannonBand", 0.2, 1.05, CFrame.new(R + 0.1, 2.3, -0.4), GOLD, { Material = METAL })
	elseif weapon == "frostsword" then
		add("Grip", Vector3.new(0.22, 0.22, 0.8), CFrame.new(R, handY, -0.2), Color3.fromRGB(200, 230, 255))
		add("Guard", Vector3.new(1.0, 0.2, 0.25), CFrame.new(R, handY, -0.65), Color3.fromRGB(150, 210, 255), { Material = Enum.Material.Ice })
		local blade = add("Blade", Vector3.new(0.18, 0.65, 3.2), CFrame.new(R, handY + 0.05, -2.35), Color3.fromRGB(160, 230, 255), { Material = NEON, Transparency = 0.15 })
		light(blade, Color3.fromRGB(140, 210, 255), 10, 2)
		for i = 1, 3 do
			add("IceShard", Vector3.new(0.4, 0.5, 0.4), CFrame.new(-R, 4.2 + i * 0.25, 0.1 * i) * CFrame.Angles(deg(15 * i), deg(30 * i), deg(20)), Color3.fromRGB(180, 235, 255), { Material = Enum.Material.Ice })
		end
	elseif weapon == "staff" then
		add("Staff", Vector3.new(0.25, 5.4, 0.25), CFrame.new(R, 2.8, -0.35), WOOD_COLOR, { Material = WOOD })
		local orb = add("Orb", Vector3.new(0.95, 0.95, 0.95), CFrame.new(R, 5.75, -0.35), look.Accent or Color3.fromRGB(150, 120, 255), { Material = NEON, Shape = Enum.PartType.Ball })
		light(orb, look.Accent or Color3.fromRGB(150, 120, 255), 12, 3)
		for _, side in { -1, 1 } do
			add("StaffClaw", Vector3.new(0.12, 0.7, 0.12), CFrame.new(R + 0.4 * side, 5.5, -0.35) * CFrame.Angles(0, 0, deg(-20 * side)), GOLD, { Material = METAL })
		end
	elseif weapon == "flag" then
		add("FlagPole", Vector3.new(0.2, 6.4, 0.2), CFrame.new(R, 3.1, -0.35), WOOD_COLOR, { Material = WOOD })
		add("FlagTop", Vector3.new(0.35, 0.35, 0.35), CFrame.new(R, 6.35, -0.35), GOLD, { Material = METAL, Shape = Enum.PartType.Ball })
		add("Flag", Vector3.new(2.6, 1.7, 0.08), CFrame.new(R + 1.4, 5.3, -0.35), look.Accent or Color3.fromRGB(20, 20, 20))
		add("FlagSkull", Vector3.new(0.6, 0.6, 0.1), CFrame.new(R + 1.4, 5.35, -0.4), Color3.new(1, 1, 1))
		add("FlagBones", Vector3.new(1.2, 0.15, 0.1), CFrame.new(R + 1.4, 4.85, -0.4) * CFrame.Angles(0, 0, deg(25)), Color3.new(1, 1, 1))
	elseif weapon == "greatsword" then
		add("Grip", Vector3.new(0.25, 0.25, 1.0), CFrame.new(R, handY, -0.1), DARK_LEATHER)
		add("Guard", Vector3.new(1.4, 0.25, 0.3), CFrame.new(R, handY, -0.7), GOLD, { Material = METAL })
		add("Blade", Vector3.new(0.2, 0.8, 4.0), CFrame.new(R, handY + 0.05, -2.85), color, { Material = METAL, Reflectance = 0.25 })
		add("BladeEdge", Vector3.new(0.22, 0.12, 4.0), CFrame.new(R, handY + 0.47, -2.85), look.Accent or Color3.fromRGB(255, 60, 60), { Material = NEON })
	elseif weapon == "anchor" then
		local accent = look.Accent or GOLD
		add("AnchorShank", Vector3.new(0.45, 4.6, 0.45), CFrame.new(R, 3.5, -0.45), IRON, { Material = METAL })
		add("AnchorStock", Vector3.new(1.9, 0.35, 0.35), CFrame.new(R, 5.55, -0.45), IRON, { Material = METAL })
		cylinderZ("AnchorRing", 0.2, 0.8, CFrame.new(R, 6.1, -0.45), accent, { Material = METAL })
		add("AnchorArm", Vector3.new(2.6, 0.4, 0.45), CFrame.new(R, 1.3, -0.45), IRON, { Material = METAL })
		for _, side in { -1, 1 } do
			add("AnchorFluke", Vector3.new(0.45, 1.1, 0.55), CFrame.new(R + 1.3 * side, 1.75, -0.45) * CFrame.Angles(0, 0, deg(25 * side)), IRON, { Material = METAL })
			add("AnchorTip", Vector3.new(0.5, 0.35, 0.6), CFrame.new(R + 1.5 * side, 2.35, -0.45), accent, { Material = NEON })
		end
	elseif weapon == "trident" then
		local accent = look.Accent or Color3.fromRGB(60, 230, 220)
		add("TridentShaft", Vector3.new(0.22, 6.4, 0.22), CFrame.new(R, 3.1, -0.35), GOLD, { Material = METAL })
		add("TridentBar", Vector3.new(1.3, 0.22, 0.22), CFrame.new(R, 6.3, -0.35), GOLD, { Material = METAL })
		for _, x in { -0.55, 0, 0.55 } do
			local prong = add("TridentProng", Vector3.new(0.16, 1.1, 0.16), CFrame.new(R + x, 6.95, -0.35), accent, { Material = NEON })
			if x == 0 then
				light(prong, accent, 12, 2.5)
			end
		end
		for i = 0, 2 do
			local angle = i * math.pi * 2 / 3
			add("WaterOrb", Vector3.new(0.6, 0.6, 0.6), CFrame.new(math.sin(angle) * 2.2, 3.5 + i * 0.4, math.cos(angle) * 2.2), accent, { Material = NEON, Shape = Enum.PartType.Ball, Transparency = 0.3 })
		end
	elseif weapon == "shieldmace" then
		add("Shield", Vector3.new(0.35, 2.6, 2.1), CFrame.new(-R - 0.35, 2.9, -0.2), IRON, { Material = METAL })
		add("ShieldBoss", Vector3.new(0.5, 0.7, 0.7), CFrame.new(-R - 0.55, 2.9, -0.2), GOLD, { Material = METAL, Shape = Enum.PartType.Ball })
		add("MaceHandle", Vector3.new(0.2, 0.2, 1.6), CFrame.new(R, handY, -0.7), DARK_LEATHER)
		add("MaceHead", Vector3.new(0.9, 0.9, 0.9), CFrame.new(R, handY, -1.7), IRON, { Material = METAL, Shape = Enum.PartType.Ball })
	end
end

function CharacterModels.buildKraken(look, add, cylinderY, light)
	local body = look.Color or Color3.fromRGB(150, 40, 120)
	local spots = look.Spots or Color3.fromRGB(200, 90, 170)

	add("Mantle", Vector3.new(5.5, 6.5, 5.5), CFrame.new(0, 5.2, 0.4), body, { Shape = Enum.PartType.Ball })
	add("MantleTop", Vector3.new(4.2, 4.2, 4.2), CFrame.new(0, 7.6, 1.2), body, { Shape = Enum.PartType.Ball })
	for _, spot in { { 1.6, 6.5, -1.8 }, { -1.9, 5.6, -1.6 }, { 0.4, 8.6, -0.4 }, { -1.2, 7.8, 0.2 } } do
		add("Spot", Vector3.new(0.9, 0.9, 0.9), CFrame.new(spot[1], spot[2], spot[3]), spots, { Shape = Enum.PartType.Ball })
	end
	for _, side in { -1, 1 } do
		local eye = add("Eye", Vector3.new(1.5, 1.5, 1.5), CFrame.new(1.25 * side, 4.8, -2.1), Color3.fromRGB(255, 220, 40), { Material = NEON, Shape = Enum.PartType.Ball })
		add("Pupil", Vector3.new(0.35, 1.0, 0.3), CFrame.new(1.25 * side, 4.8, -2.85), Color3.new(0, 0, 0))
		if side == 1 then
			light(eye, Color3.fromRGB(255, 200, 40), 14, 2)
		end
		add("Brow", Vector3.new(1.6, 0.35, 0.5), CFrame.new(1.25 * side, 5.75, -2.2) * CFrame.Angles(0, 0, deg(-18 * side)), body)
	end
	-- Tentacles curling outward in a ring.
	for i = 0, 7 do
		local angle = i * math.pi / 4 + math.pi / 8
		local dir = Vector3.new(math.sin(angle), 0, -math.cos(angle))
		for j, seg in { { 2.6, 1.6, 2.0 }, { 3.9, 1.3, 1.3 }, { 5.0, 1.0, 0.8 }, { 5.8, 0.7, 0.6 } } do
			local radius, size, height = seg[1], seg[2], seg[3]
			local position = dir * radius + Vector3.new(0, height, 0)
			add("Tentacle", Vector3.new(size, size, size), CFrame.new(position), if j % 2 == 0 then spots else body, { Shape = Enum.PartType.Ball })
		end
	end
end

return CharacterModels
