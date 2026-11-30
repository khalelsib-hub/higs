-- Server entry point: wires the services together.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
Net.init()

local DataService = require(script.DataService)
local MonetizationService = require(script.MonetizationService)
local SummonService = require(script.SummonService)
local GameService = require(script.GameService)

DataService.Monetization = MonetizationService
MonetizationService.init(DataService)
SummonService.init(DataService, MonetizationService)
GameService.init(DataService, MonetizationService, SummonService)

Net.func("RequestState").OnServerInvoke = function(player)
	DataService.waitForProfile(player, 15)
	return {
		Data = DataService.snapshot(player),
		Match = GameService.matchSnapshot(player),
	}
end

-- Load players last, so every service is ready before their data arrives.
DataService.init()
