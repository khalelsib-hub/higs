-- Loads, caches and saves player data (gems, units, pity counters, purchase history).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Units = require(Shared.Units)
local Net = require(Shared.Net)
local GameConfig = require(Shared.GameConfig)

local STORE_NAME = "PirateTD_PlayerData_v1"
local AUTOSAVE_INTERVAL = 120
local MAX_PURCHASE_HISTORY = 50

local DataService = {}
DataService.Profiles = {} -- [Player] = { Data = table, CanSave = boolean }
DataService.Monetization = nil -- set by init.server.lua

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore(STORE_NAME)
end)
if not storeOk then
	warn("[DataService] DataStores unavailable. Turn on 'Enable Studio Access to API Services' to test saving.")
end

local function defaultData()
	return {
		Gems = GameConfig.StartingGems,
		Units = {}, -- [uid] = { Id = unitId }
		NextUid = 1,
		Equipped = {}, -- array of uids
		Pity = { Legendary = 0, Mythic = 0 },
		TotalRolls = 0,
		Wins = 0,
		BestWave = 0,
		Purchases = {}, -- recent receipt PurchaseIds, so a purchase is never granted twice
	}
end

local function reconcile(data, template)
	for key, value in template do
		if data[key] == nil then
			data[key] = value
		elseif type(value) == "table" and type(data[key]) == "table" and next(value) ~= nil and #value == 0 then
			reconcile(data[key], value)
		end
	end
end

local function storeKey(player: Player): string
	return "player_" .. player.UserId
end

function DataService.notify(player: Player, message: string, color: Color3?)
	Net.event("Notify"):FireClient(player, message, color)
end

function DataService.getMaxSlots(player: Player): number
	local monetization = DataService.Monetization
	if monetization and monetization.has(player, "ExtraSlots") then
		return GameConfig.BaseSlots + GameConfig.ExtraSlots
	end
	return GameConfig.BaseSlots
end

function DataService.snapshot(player: Player)
	local profile = DataService.Profiles[player]
	if not profile then
		return nil
	end
	local data = profile.Data
	local monetization = DataService.Monetization
	return {
		Gems = data.Gems,
		Units = data.Units,
		Equipped = data.Equipped,
		Pity = data.Pity,
		TotalRolls = data.TotalRolls,
		Wins = data.Wins,
		BestWave = data.BestWave,
		MaxSlots = DataService.getMaxSlots(player),
		Passes = if monetization then monetization.getOwned(player) else {},
	}
end

function DataService.push(player: Player)
	local snapshot = DataService.snapshot(player)
	if snapshot then
		Net.event("DataUpdate"):FireClient(player, snapshot)
	end
end

function DataService.unitCount(profile): number
	local count = 0
	for _ in profile.Data.Units do
		count += 1
	end
	return count
end

function DataService.addUnit(profile, unitId: string): string?
	if DataService.unitCount(profile) >= GameConfig.MaxInventory then
		return nil
	end
	local data = profile.Data
	local uid = "u" .. data.NextUid
	data.NextUid += 1
	data.Units[uid] = { Id = unitId }
	return uid
end

function DataService.addGems(player: Player, amount: number)
	local profile = DataService.Profiles[player]
	if profile then
		profile.Data.Gems += amount
		DataService.push(player)
	end
end

function DataService.save(player: Player): boolean
	local profile = DataService.Profiles[player]
	if not profile or not profile.CanSave or not storeOk then
		return false
	end
	local data = profile.Data
	while #data.Purchases > MAX_PURCHASE_HISTORY do
		table.remove(data.Purchases, 1)
	end
	local ok, err = pcall(function()
		store:SetAsync(storeKey(player), data, { player.UserId })
	end)
	if not ok then
		warn("[DataService] Save failed for", player.Name, err)
	end
	return ok
end

function DataService.load(player: Player)
	local data = nil
	local loaded = false
	if storeOk then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(storeKey(player))
			end)
			if ok then
				data = result
				loaded = true
				break
			end
			warn("[DataService] Load attempt", attempt, "failed for", player.Name, result)
			task.wait(attempt)
		end
	end

	-- If loading failed we never save, so a bad load can't wipe someone's real data.
	local profile = { Data = data or defaultData(), CanSave = loaded }
	reconcile(profile.Data, defaultData())

	if next(profile.Data.Units) == nil then
		local uid = DataService.addUnit(profile, Units.Starter)
		profile.Data.Equipped = { uid }
	end

	-- Drop equipped entries that point at units which no longer exist.
	local equipped = {}
	for _, uid in profile.Data.Equipped do
		local unit = profile.Data.Units[uid]
		if unit and Units.List[unit.Id] and not table.find(equipped, uid) then
			table.insert(equipped, uid)
		end
	end
	profile.Data.Equipped = equipped

	if not player.Parent then
		return nil
	end
	DataService.Profiles[player] = profile
	if not loaded then
		DataService.notify(player, "Your save couldn't be loaded, so progress won't be saved this session.", Color3.fromRGB(255, 120, 80))
	end
	return profile
end

-- Waits (up to `timeout` seconds) for a player's profile to finish loading.
function DataService.waitForProfile(player: Player, timeout: number?)
	local deadline = os.clock() + (timeout or 10)
	while not DataService.Profiles[player] and player.Parent and os.clock() < deadline do
		task.wait(0.1)
	end
	return DataService.Profiles[player]
end

function DataService.init()
	local function onPlayerAdded(player: Player)
		local monetization = DataService.Monetization
		if monetization then
			monetization.loadPasses(player)
		end
		if DataService.load(player) then
			DataService.push(player)
		end
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		DataService.save(player)
		DataService.Profiles[player] = nil
	end)

	game:BindToClose(function()
		local threads = {}
		for player in DataService.Profiles do
			table.insert(threads, task.spawn(DataService.save, player))
		end
		task.wait(3)
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player in DataService.Profiles do
				task.spawn(DataService.save, player)
			end
		end
	end)
end

return DataService
