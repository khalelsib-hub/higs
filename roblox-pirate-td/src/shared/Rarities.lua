-- Rarity tiers. Weights are the base summon chances in percent (they add up to 100).
local Rarities = {}

Rarities.Order = { "Common", "Rare", "Epic", "Legendary", "Mythic" }

Rarities.Info = {
	Common = { Weight = 60, Color = Color3.fromRGB(190, 190, 190), SellGems = 5 },
	Rare = { Weight = 28, Color = Color3.fromRGB(70, 150, 255), SellGems = 15 },
	Epic = { Weight = 9, Color = Color3.fromRGB(170, 80, 255), SellGems = 40 },
	Legendary = { Weight = 2.5, Color = Color3.fromRGB(255, 190, 40), SellGems = 150 },
	Mythic = { Weight = 0.5, Color = Color3.fromRGB(255, 60, 90), SellGems = 500 },
}

-- The "Lucky Summoner" game pass multiplies Legendary and Mythic weights by this.
Rarities.LuckMultiplier = 1.5
Rarities.LuckyTiers = { Legendary = true, Mythic = true }

function Rarities.rank(rarity: string): number
	return table.find(Rarities.Order, rarity) or 0
end

return Rarities
