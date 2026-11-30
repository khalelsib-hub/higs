-- Summon banners. Odds are computed here so the server and the odds screen always agree.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared.Rarities)
local Units = require(Shared.Units)

local Banners = {}

Banners.Default = "GrandTides"

Banners.List = {
	GrandTides = {
		Name = "Grand Tides",
		Description = "Captain Ironwake and Admiral Crimson have boosted rates!",
		SingleCost = 50,
		MultiCost = 450,
		MultiCount = 10,
		-- Within a rarity, a featured unit takes this share of that rarity's chance.
		Featured = { Mythic = "Ironwake", Legendary = "Crimson" },
		FeaturedShare = 0.5,
		-- Guaranteed Legendary or better on this roll if none has dropped before it.
		LegendaryPity = 50,
		-- Guaranteed Mythic on this roll if none has dropped before it.
		MythicPity = 250,
	},
}

function Banners.getWeights(lucky: boolean)
	local weights = {}
	for _, rarity in Rarities.Order do
		local weight = Rarities.Info[rarity].Weight
		if lucky and Rarities.LuckyTiers[rarity] then
			weight *= Rarities.LuckMultiplier
		end
		weights[rarity] = weight
	end
	return weights
end

-- Units that can drop at `rarity` on this banner, each with its share (shares add up to 1).
function Banners.getPool(bannerId: string, rarity: string)
	local banner = Banners.List[bannerId]
	local ids = {}
	for id, def in Units.List do
		if def.Rarity == rarity then
			table.insert(ids, id)
		end
	end
	table.sort(ids)

	local pool = {}
	local featured = banner.Featured[rarity]
	if featured and #ids > 1 and table.find(ids, featured) then
		local rest = (1 - banner.FeaturedShare) / (#ids - 1)
		for _, id in ids do
			table.insert(pool, { Id = id, Share = if id == featured then banner.FeaturedShare else rest })
		end
	else
		for _, id in ids do
			table.insert(pool, { Id = id, Share = 1 / #ids })
		end
	end
	return pool
end

-- Full odds table for the odds screen (percent values).
function Banners.getOdds(bannerId: string, lucky: boolean)
	local weights = Banners.getWeights(lucky)
	local total = 0
	for _, weight in weights do
		total += weight
	end

	local odds = {}
	for _, rarity in Rarities.Order do
		local percent = weights[rarity] / total * 100
		local units = {}
		for _, entry in Banners.getPool(bannerId, rarity) do
			table.insert(units, {
				Id = entry.Id,
				Name = Units.List[entry.Id].Name,
				Percent = percent * entry.Share,
			})
		end
		table.insert(odds, { Rarity = rarity, Percent = percent, Units = units })
	end
	return odds
end

return Banners
