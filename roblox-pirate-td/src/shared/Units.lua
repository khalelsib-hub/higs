-- The pirate crew. Every character here is original to this game.
--
-- Attack types:
--   Single - hits the enemy furthest along the path
--   Splash - hits everything within Splash studs of the target
--   Slow   - splash damage that also slows (Slow = 0.4 means 40% slower for SlowTime seconds)
--   Chain  - hits the target, then jumps to up to Chains more nearby enemies
--   Buff   - no attack; boosts damage of towers within Range by Buff (0.25 = +25%)
--
-- Upgrades list only the stats that change at each level. Level 0 is the base unit.
local Units = {}

Units.List = {
	-- Common
	Finn = {
		Look = { Shirt = Color3.fromRGB(240, 240, 240), Stripes = Color3.fromRGB(40, 70, 160), Pants = Color3.fromRGB(110, 80, 50), Hat = "bandana", HatColor = Color3.fromRGB(200, 40, 40), HairStyle = "short", Hair = Color3.fromRGB(120, 70, 30), Weapon = "cutlass", Blush = true },
		Name = "Swabbie Finn",
		Title = "Cutlass Deckhand",
		Rarity = "Common",
		Attack = "Single",
		Color = Color3.fromRGB(70, 110, 200),
		PlaceCost = 150,
		Damage = 10,
		Range = 13,
		Cooldown = 0.9,
		Upgrades = {
			{ Cost = 120, Damage = 15 },
			{ Cost = 250, Damage = 22, Range = 15 },
			{ Cost = 450, Damage = 34, Cooldown = 0.75 },
		},
	},
	Pip = {
		Look = { Shirt = Color3.fromRGB(230, 220, 190), Coat = Color3.fromRGB(70, 130, 70), Pants = Color3.fromRGB(150, 120, 80), Hat = "tricorn", HatColor = Color3.fromRGB(90, 60, 35), HairStyle = "short", Hair = Color3.fromRGB(230, 190, 90), Weapon = "musket", Parrot = true },
		Name = "Lookout Pip",
		Title = "Crow's Nest Sharpshooter",
		Rarity = "Common",
		Attack = "Single",
		Color = Color3.fromRGB(120, 180, 90),
		PlaceCost = 200,
		Damage = 14,
		Range = 22,
		Cooldown = 1.4,
		Upgrades = {
			{ Cost = 150, Damage = 20 },
			{ Cost = 300, Damage = 30, Range = 25 },
			{ Cost = 500, Damage = 45, Cooldown = 1.2 },
		},
	},
	Bo = {
		Look = { Shirt = Color3.fromRGB(220, 210, 180), Coat = Color3.fromRGB(120, 80, 45), Pants = Color3.fromRGB(70, 60, 50), Hat = "bandana", HatColor = Color3.fromRGB(30, 30, 30), Beard = Color3.fromRGB(200, 90, 30), BeardStyle = "short", Weapon = "keg", Scale = 1.08 },
		Name = "Barrel Bo",
		Title = "Powder Keg Tosser",
		Rarity = "Common",
		Attack = "Splash",
		Color = Color3.fromRGB(150, 100, 60),
		PlaceCost = 250,
		Damage = 9,
		Splash = 6,
		Range = 12,
		Cooldown = 1.6,
		Upgrades = {
			{ Cost = 180, Damage = 14 },
			{ Cost = 320, Damage = 20, Splash = 7 },
			{ Cost = 550, Damage = 30, Cooldown = 1.35 },
		},
	},

	-- Rare
	Marisol = {
		Look = { Shirt = Color3.fromRGB(245, 240, 230), Coat = Color3.fromRGB(190, 30, 50), CoatTrim = Color3.fromRGB(255, 200, 60), Pants = Color3.fromRGB(30, 30, 35), Hat = "tricorn", HatColor = Color3.fromRGB(160, 20, 40), Feather = Color3.fromRGB(255, 255, 255), HairStyle = "long", Hair = Color3.fromRGB(25, 20, 20), Weapon = "twinsabers", Earring = true, Blush = true },
		Name = "Marisol Twinblade",
		Title = "Dual-Saber Duelist",
		Rarity = "Rare",
		Attack = "Single",
		Color = Color3.fromRGB(220, 60, 80),
		PlaceCost = 350,
		Damage = 8,
		Range = 14,
		Cooldown = 0.35,
		Upgrades = {
			{ Cost = 250, Damage = 12 },
			{ Cost = 450, Damage = 17, Range = 16 },
			{ Cost = 800, Damage = 24, Cooldown = 0.28 },
		},
	},
	Hale = {
		Look = { Shirt = Color3.fromRGB(200, 190, 170), Coat = Color3.fromRGB(80, 85, 95), Pants = Color3.fromRGB(60, 50, 40), Hat = "bandana", HatColor = Color3.fromRGB(70, 70, 80), Beard = Color3.fromRGB(30, 25, 20), Eyepatch = true, Angry = true, Weapon = "handcannon", Scale = 1.05 },
		Name = "Gunner Hale",
		Title = "Broadside Cannoneer",
		Rarity = "Rare",
		Attack = "Splash",
		Color = Color3.fromRGB(80, 80, 90),
		PlaceCost = 400,
		Damage = 22,
		Splash = 8,
		Range = 19,
		Cooldown = 1.8,
		Upgrades = {
			{ Cost = 300, Damage = 32 },
			{ Cost = 550, Damage = 45, Splash = 9 },
			{ Cost = 900, Damage = 65, Cooldown = 1.5 },
		},
	},

	-- Epic
	Frostbeard = {
		Look = { Skin = Color3.fromRGB(235, 225, 230), Shirt = Color3.fromRGB(220, 240, 255), Coat = Color3.fromRGB(120, 190, 235), CoatTrim = Color3.fromRGB(255, 255, 255), LongCoat = true, Pants = Color3.fromRGB(60, 80, 120), Hat = "captain", HatColor = Color3.fromRGB(70, 130, 190), HatTrim = Color3.fromRGB(230, 245, 255), Beard = Color3.fromRGB(245, 250, 255), BeardStyle = "long", Cape = Color3.fromRGB(235, 245, 255), GlowEyes = true, EyeColor = Color3.fromRGB(120, 220, 255), Weapon = "frostsword" },
		Name = "Frostbeard",
		Title = "Captain of the Frozen Sea",
		Rarity = "Epic",
		Attack = "Slow",
		Color = Color3.fromRGB(140, 220, 255),
		PlaceCost = 550,
		Damage = 15,
		Splash = 8,
		Slow = 0.4,
		SlowTime = 2,
		Range = 16,
		Cooldown = 1.5,
		Upgrades = {
			{ Cost = 400, Damage = 22 },
			{ Cost = 700, Damage = 30, Slow = 0.5, Range = 18 },
			{ Cost = 1100, Damage = 42, Splash = 10, SlowTime = 3 },
		},
	},
	Nyx = {
		Look = { Shirt = Color3.fromRGB(60, 40, 110), Coat = Color3.fromRGB(80, 60, 170), LongCoat = true, Pants = Color3.fromRGB(40, 30, 70), Hat = "hood", HatColor = Color3.fromRGB(50, 35, 110), HairStyle = "long", Hair = Color3.fromRGB(200, 200, 255), GlowEyes = true, EyeColor = Color3.fromRGB(180, 160, 255), Accent = Color3.fromRGB(150, 130, 255), Weapon = "staff" },
		Name = "Stormcaller Nyx",
		Title = "Sea Witch of the Gale",
		Rarity = "Epic",
		Attack = "Chain",
		Color = Color3.fromRGB(100, 90, 230),
		PlaceCost = 600,
		Damage = 20,
		Chains = 3,
		Range = 20,
		Cooldown = 1.3,
		Upgrades = {
			{ Cost = 450, Damage = 28 },
			{ Cost = 750, Damage = 38, Chains = 4 },
			{ Cost = 1200, Damage = 52, Chains = 5, Cooldown = 1.1 },
		},
	},

	-- Legendary
	Ada = {
		Look = { Shirt = Color3.fromRGB(250, 245, 235), Coat = Color3.fromRGB(230, 170, 50), CoatTrim = Color3.fromRGB(120, 60, 20), Pants = Color3.fromRGB(90, 50, 30), Hat = "tricorn", HatColor = Color3.fromRGB(110, 60, 25), HatTrim = Color3.fromRGB(255, 220, 120), Feather = Color3.fromRGB(255, 120, 60), HairStyle = "ponytail", Hair = Color3.fromRGB(170, 60, 30), Sash = Color3.fromRGB(200, 40, 50), Weapon = "flag", Accent = Color3.fromRGB(20, 20, 20), Blush = true, Aura = Color3.fromRGB(255, 220, 110) },
		Name = "Quartermaster Ada",
		Title = "Sea Shanty Commander",
		Rarity = "Legendary",
		Attack = "Buff",
		Color = Color3.fromRGB(255, 210, 90),
		PlaceCost = 700,
		Damage = 0,
		Buff = 0.2,
		Range = 16,
		Cooldown = 1,
		Upgrades = {
			{ Cost = 600, Buff = 0.3 },
			{ Cost = 1000, Buff = 0.4, Range = 19 },
			{ Cost = 1600, Buff = 0.55, Range = 22 },
		},
	},
	Crimson = {
		Look = { Shirt = Color3.fromRGB(240, 235, 225), Coat = Color3.fromRGB(150, 15, 25), CoatTrim = Color3.fromRGB(255, 200, 60), LongCoat = true, Epaulettes = Color3.fromRGB(255, 200, 60), Cuffs = Color3.fromRGB(255, 200, 60), Pants = Color3.fromRGB(25, 25, 30), Hat = "captain", HatColor = Color3.fromRGB(25, 20, 25), HatTrim = Color3.fromRGB(255, 200, 60), Feather = Color3.fromRGB(220, 30, 40), HairStyle = "long", Hair = Color3.fromRGB(20, 15, 15), Cape = Color3.fromRGB(120, 10, 20), Angry = true, Weapon = "greatsword", WeaponColor = Color3.fromRGB(60, 60, 70), Accent = Color3.fromRGB(255, 50, 50), Aura = Color3.fromRGB(255, 80, 80), Scale = 1.08 },
		Name = "Admiral Crimson",
		Title = "Scourge of the Seven Ports",
		Rarity = "Legendary",
		Attack = "Splash",
		Color = Color3.fromRGB(170, 20, 30),
		PlaceCost = 850,
		Damage = 65,
		Splash = 9,
		Range = 16,
		Cooldown = 2,
		Upgrades = {
			{ Cost = 700, Damage = 90 },
			{ Cost = 1200, Damage = 125, Splash = 11 },
			{ Cost = 1900, Damage = 175, Cooldown = 1.7, Range = 18 },
		},
	},

	-- Mythic
	Ironwake = {
		Look = { Skin = Color3.fromRGB(225, 180, 140), Shirt = Color3.fromRGB(200, 190, 170), Coat = Color3.fromRGB(30, 30, 38), CoatTrim = Color3.fromRGB(255, 200, 60), LongCoat = true, Epaulettes = Color3.fromRGB(255, 200, 60), Cuffs = Color3.fromRGB(255, 200, 60), Pants = Color3.fromRGB(45, 40, 35), Hat = "captain", HatColor = Color3.fromRGB(20, 20, 25), HatTrim = Color3.fromRGB(255, 200, 60), Beard = Color3.fromRGB(120, 120, 125), BeardStyle = "long", Eyepatch = true, Angry = true, Cape = Color3.fromRGB(15, 15, 20), Weapon = "anchor", Accent = Color3.fromRGB(80, 200, 255), Aura = Color3.fromRGB(90, 200, 255), Scale = 1.15 },
		Name = "Captain Ironwake",
		Title = "The Unsinkable",
		Rarity = "Mythic",
		Attack = "Single",
		Color = Color3.fromRGB(40, 40, 50),
		PlaceCost = 1100,
		Damage = 170,
		Range = 25,
		Cooldown = 2.1,
		Upgrades = {
			{ Cost = 900, Damage = 240 },
			{ Cost = 1500, Damage = 340, Range = 28 },
			{ Cost = 2500, Damage = 480, Cooldown = 1.8 },
		},
	},
	TideEmpress = {
		Look = { Skin = Color3.fromRGB(200, 235, 230), Shirt = Color3.fromRGB(230, 255, 250), Coat = Color3.fromRGB(20, 160, 160), CoatTrim = Color3.fromRGB(255, 220, 120), LongCoat = true, Pants = Color3.fromRGB(15, 110, 120), Boots = Color3.fromRGB(10, 80, 90), Hat = "crown", HairStyle = "long", Hair = Color3.fromRGB(60, 220, 210), Cape = Color3.fromRGB(140, 240, 230), GlowEyes = true, EyeColor = Color3.fromRGB(60, 240, 230), Weapon = "trident", Accent = Color3.fromRGB(60, 240, 230), Aura = Color3.fromRGB(80, 255, 240), Blush = true, Scale = 1.1 },
		Name = "The Tide Empress",
		Title = "Queen Beneath the Waves",
		Rarity = "Mythic",
		Attack = "Chain",
		Color = Color3.fromRGB(30, 200, 190),
		PlaceCost = 1200,
		Damage = 85,
		Chains = 6,
		Range = 26,
		Cooldown = 1.6,
		Upgrades = {
			{ Cost = 1000, Damage = 120 },
			{ Cost = 1600, Damage = 165, Chains = 7 },
			{ Cost = 2600, Damage = 230, Chains = 8, Cooldown = 1.35 },
		},
	},
}

-- Every new player starts with this unit.
Units.Starter = "Finn"

local STAT_KEYS = { "Damage", "Range", "Cooldown", "Splash", "Chains", "Slow", "SlowTime", "Buff" }

function Units.getStats(unitId: string, level: number)
	local def = Units.List[unitId]
	local stats = {}
	for _, key in STAT_KEYS do
		stats[key] = def[key]
	end
	for i = 1, math.min(level, #def.Upgrades) do
		for key, value in def.Upgrades[i] do
			if key ~= "Cost" then
				stats[key] = value
			end
		end
	end
	return stats
end

-- Cost to go from `level` to `level + 1`, or nil at max level.
function Units.upgradeCost(unitId: string, level: number): number?
	local upgrade = Units.List[unitId].Upgrades[level + 1]
	return upgrade and upgrade.Cost
end

function Units.totalSpent(unitId: string, level: number): number
	local def = Units.List[unitId]
	local total = def.PlaceCost
	for i = 1, math.min(level, #def.Upgrades) do
		total += def.Upgrades[i].Cost
	end
	return total
end

return Units
