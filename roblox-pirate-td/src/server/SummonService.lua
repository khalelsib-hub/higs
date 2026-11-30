-- Summoning (rolls), odds, equipping and selling units.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Units = require(Shared.Units)
local Rarities = require(Shared.Rarities)
local Banners = require(Shared.Banners)
local GameConfig = require(Shared.GameConfig)

local SummonService = {}
local DataService = nil
local Monetization = nil
local rng = Random.new()

-- Set by GameService so a unit standing on the map can't be sold.
SummonService.isUnitPlaced = function(_player: Player, _uid: string): boolean
	return false
end

local function pickWeighted(weights, allowed)
	local total = 0
	for rarity, weight in weights do
		if not allowed or allowed[rarity] then
			total += weight
		end
	end
	local roll = rng:NextNumber() * total
	for _, rarity in Rarities.Order do
		if not allowed or allowed[rarity] then
			roll -= weights[rarity]
			if roll <= 0 then
				return rarity
			end
		end
	end
	return Rarities.Order[1]
end

local function pickUnit(bannerId: string, rarity: string): string
	local pool = Banners.getPool(bannerId, rarity)
	local roll = rng:NextNumber()
	for _, entry in pool do
		roll -= entry.Share
		if roll <= 0 then
			return entry.Id
		end
	end
	return pool[#pool].Id
end

local function rollOnce(data, bannerId: string, lucky: boolean)
	local banner = Banners.List[bannerId]
	local pity = data.Pity
	local weights = Banners.getWeights(lucky)

	local rarity
	if pity.Mythic + 1 >= banner.MythicPity then
		rarity = "Mythic"
	elseif pity.Legendary + 1 >= banner.LegendaryPity then
		rarity = pickWeighted(weights, { Legendary = true, Mythic = true })
	else
		rarity = pickWeighted(weights, nil)
	end

	if rarity == "Mythic" then
		pity.Mythic = 0
		pity.Legendary = 0
	elseif rarity == "Legendary" then
		pity.Legendary = 0
		pity.Mythic += 1
	else
		pity.Legendary += 1
		pity.Mythic += 1
	end
	data.TotalRolls += 1
	return pickUnit(bannerId, rarity), rarity
end

local function summon(player: Player, bannerId: any, count: any)
	if type(bannerId) ~= "string" or not Banners.List[bannerId] then
		return { ok = false, message = "Unknown banner." }
	end
	local banner = Banners.List[bannerId]
	local cost
	if count == 1 then
		cost = banner.SingleCost
	elseif count == banner.MultiCount then
		cost = banner.MultiCost
	else
		return { ok = false, message = "Invalid summon amount." }
	end

	local profile = DataService.Profiles[player]
	if not profile then
		return { ok = false, message = "Your data is still loading." }
	end
	local data = profile.Data
	if data.Gems < cost then
		return { ok = false, message = "Not enough gems!", needGems = true }
	end
	if DataService.unitCount(profile) + count > GameConfig.MaxInventory then
		return { ok = false, message = "Your crew is full. Sell some units first." }
	end

	data.Gems -= cost
	local lucky = Monetization.has(player, "Lucky")
	local results = {}
	for _ = 1, count do
		local unitId, rarity = rollOnce(data, bannerId, lucky)
		local uid = DataService.addUnit(profile, unitId)
		table.insert(results, { Id = unitId, Rarity = rarity, Uid = uid })
	end

	-- Auto-equip into empty slots so new players can use their pulls right away.
	local maxSlots = DataService.getMaxSlots(player)
	for _, result in results do
		if #data.Equipped < maxSlots and result.Uid then
			table.insert(data.Equipped, result.Uid)
		end
	end

	DataService.push(player)
	return { ok = true, results = results }
end

local function equip(player: Player, uid: any)
	local profile = DataService.Profiles[player]
	if not profile or type(uid) ~= "string" or not profile.Data.Units[uid] then
		return { ok = false, message = "Unit not found." }
	end
	local data = profile.Data
	local index = table.find(data.Equipped, uid)
	if index then
		if #data.Equipped <= 1 then
			return { ok = false, message = "You need at least one unit equipped." }
		end
		table.remove(data.Equipped, index)
	else
		if #data.Equipped >= DataService.getMaxSlots(player) then
			return { ok = false, message = "All crew slots are full. Unequip someone first." }
		end
		table.insert(data.Equipped, uid)
	end
	DataService.push(player)
	return { ok = true }
end

local function sellUnit(player: Player, uid: any)
	local profile = DataService.Profiles[player]
	if not profile or type(uid) ~= "string" or not profile.Data.Units[uid] then
		return { ok = false, message = "Unit not found." }
	end
	local data = profile.Data
	if DataService.unitCount(profile) <= 1 then
		return { ok = false, message = "You can't sell your last unit." }
	end
	if SummonService.isUnitPlaced(player, uid) then
		return { ok = false, message = "Remove that unit from the map first." }
	end
	local unit = data.Units[uid]
	local gems = Rarities.Info[Units.List[unit.Id].Rarity].SellGems
	data.Units[uid] = nil
	local index = table.find(data.Equipped, uid)
	if index then
		table.remove(data.Equipped, index)
	end
	if #data.Equipped == 0 then
		local nextUid = next(data.Units)
		if nextUid then
			table.insert(data.Equipped, nextUid)
		end
	end
	data.Gems += gems
	DataService.push(player)
	return { ok = true, gems = gems }
end

function SummonService.init(dataService, monetization)
	DataService = dataService
	Monetization = monetization

	Net.func("Summon").OnServerInvoke = summon
	Net.func("Equip").OnServerInvoke = equip
	Net.func("SellUnit").OnServerInvoke = sellUnit
	Net.func("GetOdds").OnServerInvoke = function(player, bannerId)
		if type(bannerId) ~= "string" or not Banners.List[bannerId] then
			bannerId = Banners.Default
		end
		local lucky = Monetization.has(player, "Lucky")
		return { Odds = Banners.getOdds(bannerId, lucky), Lucky = lucky }
	end
end

return SummonService
