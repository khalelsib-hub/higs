-- Robux purchases: gem packs (Developer Products) and game passes.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Products = require(Shared.Products)

local MonetizationService = {}
local DataService = nil
local owned = {} -- [Player] = { [passKey] = true }

function MonetizationService.has(player: Player, passKey: string): boolean
	local passes = owned[player]
	return passes ~= nil and passes[passKey] == true
end

function MonetizationService.getOwned(player: Player)
	return table.clone(owned[player] or {})
end

function MonetizationService.loadPasses(player: Player)
	local passes = {}
	owned[player] = passes
	for key, pass in Products.Passes do
		if pass.PassId ~= 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)
			end)
			if ok and has then
				passes[key] = true
			end
		end
	end
end

local function findPack(productId: number)
	for _, pack in Products.GemPacks do
		if pack.ProductId == productId then
			return pack
		end
	end
	return nil
end

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		-- Roblox retries the receipt next time they join.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local profile = DataService.waitForProfile(player, 10)
	if not profile or not profile.CanSave then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local pack = findPack(receipt.ProductId)
	if not pack then
		warn("[Monetization] Unknown product", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local data = profile.Data
	if table.find(data.Purchases, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	data.Gems += pack.Gems
	table.insert(data.Purchases, receipt.PurchaseId)

	-- Only confirm the purchase once it's safely saved; otherwise undo and let Roblox retry.
	if not DataService.save(player) then
		data.Gems -= pack.Gems
		local index = table.find(data.Purchases, receipt.PurchaseId)
		if index then
			table.remove(data.Purchases, index)
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	DataService.push(player)
	DataService.notify(player, ("+%d gems! Thanks for supporting the crew."):format(pack.Gems), Color3.fromRGB(120, 220, 255))
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.init(dataService)
	DataService = dataService
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key, pass in Products.Passes do
			if pass.PassId == passId then
				owned[player] = owned[player] or {}
				owned[player][key] = true
				DataService.push(player)
				DataService.notify(player, pass.Name .. " unlocked!", Color3.fromRGB(255, 210, 90))
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
end

return MonetizationService
