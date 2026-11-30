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
