-- Client: HUD, summon screen, crew inventory, shop, and tower placement.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Units = require(Shared.Units)
local Rarities = require(Shared.Rarities)
local Banners = require(Shared.Banners)
local Products = require(Shared.Products)
local GameConfig = require(Shared.GameConfig)
local PathUtil = require(Shared.PathUtil)
local Intro = require(script.Intro)
local CharacterModels = require(Shared.CharacterModels)

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local data = nil -- latest DataUpdate snapshot
local match = { Phase = "Lobby", Wave = 0, MaxWaves = 20, BaseHealth = 100, MaxBaseHealth = 100, Cash = 0 }

local FONT = Enum.Font.FredokaOne
local COLORS = {
	Panel = Color3.fromRGB(35, 28, 22),
	PanelLight = Color3.fromRGB(60, 46, 34),
	Gold = Color3.fromRGB(255, 205, 80),
	Gem = Color3.fromRGB(110, 220, 255),
	Good = Color3.fromRGB(80, 200, 110),
	Bad = Color3.fromRGB(220, 70, 70),
	Text = Color3.fromRGB(255, 245, 230),
	Muted = Color3.fromRGB(190, 175, 155),
}

---------------------------------------------------------------------------
-- UI helpers
---------------------------------------------------------------------------

local function new(className: string, props, children)
	local inst = Instance.new(className)
	local parent = nil
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(radius: number?)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

local function stroke(color: Color3?, thickness: number?)
	return new("UIStroke", { Color = color or Color3.new(0, 0, 0), Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or COLORS.Text
	props.TextScaled = if props.TextScaled == nil then true else props.TextScaled
	return new("TextLabel", props)
end

local function button(props, onClick)
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or COLORS.Text
	props.TextScaled = if props.TextScaled == nil then true else props.TextScaled
	props.AutoButtonColor = true
	local b = new("TextButton", props, {
		corner(8),
		stroke(Color3.new(0, 0, 0), 2),
		new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 185)),
		}),
	})
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 3),
		PaddingBottom = UDim.new(0, 3),
		Parent = b,
	})
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

local gui = new("ScreenGui", {
	Name = "PirateTD",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false, -- shown once the intro finishes
	Parent = player:WaitForChild("PlayerGui"),
})

---------------------------------------------------------------------------
-- Toasts
---------------------------------------------------------------------------

local toastList = new("Frame", {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.new(0, 420, 0, 200),
	ZIndex = 50,
	Parent = gui,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})

local function toast(message: string, color: Color3?)
	local t = label({
		Text = message,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 0.15,
		BackgroundColor3 = COLORS.Panel,
		TextColor3 = color or COLORS.Text,
		ZIndex = 50,
		Parent = toastList,
	})
	corner(8).Parent = t
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), Parent = t })
	task.delay(3, function()
		TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		task.wait(0.45)
		t:Destroy()
	end)
end

local function showResult(result)
	if result and not result.ok and result.message then
		toast(result.message, COLORS.Bad)
	end
	return result and result.ok
end

---------------------------------------------------------------------------
-- 3D character previews
---------------------------------------------------------------------------

local function characterViewport(unitId: string, props)
	local def = Units.List[unitId]
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Ambient = Color3.fromRGB(170, 160, 150)
	props.LightColor = Color3.fromRGB(255, 245, 230)
	props.LightDirection = Vector3.new(-0.6, -1, -0.8)
	local viewport = new("ViewportFrame", props)
	local model = CharacterModels.build(def.Look, CFrame.new(), { Weld = false })
	model.Parent = viewport
	local s = def.Look.Scale or 1
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	cam.CFrame = CFrame.lookAt(Vector3.new(3.2, 4.4, -12.5) * s, Vector3.new(0, 3.4, 0) * s)
	cam.Parent = viewport
	viewport.CurrentCamera = cam
	return viewport
end

---------------------------------------------------------------------------
-- Top bar
---------------------------------------------------------------------------

local topBar = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.new(0, 620, 0, 48),
	BackgroundColor3 = COLORS.Panel,
	BackgroundTransparency = 0.1,
	Parent = gui,
}, {
	corner(12),
	stroke(COLORS.Gold, 2),
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
})

local gemsLabel = label({ Text = "💎 0", TextColor3 = COLORS.Gem, Size = UDim2.new(0, 110, 0, 32), Parent = topBar })
local cashLabel = label({ Text = "🪙 0", TextColor3 = COLORS.Gold, Size = UDim2.new(0, 110, 0, 32), Parent = topBar })
local waveLabel = label({ Text = "Wave 0/20", Size = UDim2.new(0, 120, 0, 32), Parent = topBar })
local baseLabel = label({ Text = "❤️ 100", TextColor3 = Color3.fromRGB(255, 130, 130), Size = UDim2.new(0, 100, 0, 32), Parent = topBar })
local startButton = button({
	Text = "⚔️ Start",
	BackgroundColor3 = COLORS.Good,
	Size = UDim2.new(0, 110, 0, 36),
	Parent = topBar,
}, function()
	Net.event("StartGame"):FireServer()
end)

local phaseBanner = label({
	Text = "",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.35),
	Size = UDim2.new(0, 600, 0, 90),
	TextColor3 = COLORS.Gold,
	TextStrokeTransparency = 0,
	Visible = false,
	Parent = gui,
})

---------------------------------------------------------------------------
-- Windows
---------------------------------------------------------------------------

local windows = {}

local function makeWindow(name: string, title: string, size: UDim2)
	local frame = new("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = size,
		BackgroundColor3 = COLORS.Panel,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	}, {
		corner(14),
		stroke(COLORS.Gold, 3),
		new("UISizeConstraint", { MaxSize = Vector2.new(size.X.Offset, size.Y.Offset) }),
	})
	label({ Text = title, Position = UDim2.new(0, 16, 0, 8), Size = UDim2.new(1, -80, 0, 36), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = COLORS.Gold, ZIndex = 11, Parent = frame })
	button({ Text = "X", BackgroundColor3 = COLORS.Bad, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.new(0, 36, 0, 36), ZIndex = 11, Parent = frame }, function()
		frame.Visible = false
	end)
	local content = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 54), Size = UDim2.new(1, -28, 1, -68), ZIndex = 11, Parent = frame })
	windows[name] = frame
	return frame, content
end

local function openWindow(name: string)
	for windowName, frame in windows do
		frame.Visible = (windowName == name) and not frame.Visible
	end
end

local function scrolling(parent, props)
	props = props or {}
	props.BackgroundTransparency = 1
	props.ScrollBarThickness = 6
	props.AutomaticCanvasSize = Enum.AutomaticSize.Y
	props.CanvasSize = UDim2.new()
	props.BorderSizePixel = 0
	props.ZIndex = 11
	props.Parent = parent
	return new("ScrollingFrame", props)
end

---------------------------------------------------------------------------
-- Summon window
---------------------------------------------------------------------------

local banner = Banners.List[Banners.Default]
local summonWindow, summonContent = makeWindow("Summon", "🏴‍☠️ Summon: " .. banner.Name, UDim2.new(0, 640, 0, 440))

label({ Text = banner.Description, Size = UDim2.new(1, 0, 0, 24), TextColor3 = COLORS.Muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11, Parent = summonContent })
local pityLabel = label({ Text = "", Position = UDim2.new(0, 0, 0, 28), Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11, Parent = summonContent })

label({ Text = "Drop rates", Position = UDim2.new(0, 0, 0, 58), Size = UDim2.new(1, 0, 0, 22), TextColor3 = COLORS.Gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11, Parent = summonContent })
local oddsList = scrolling(summonContent, { Position = UDim2.new(0, 0, 0, 84), Size = UDim2.new(1, 0, 1, -150) })
new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = oddsList })

local summonButtons = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 54), ZIndex = 11, Parent = summonContent }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})

local function refreshOdds()
	local ok, response = pcall(function()
		return Net.func("GetOdds"):InvokeServer(Banners.Default)
	end)
	if not ok or not response then
		return
	end
	for _, child in oddsList:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local order = 0
	local function row(text: string, color: Color3, height: number)
		order += 1
		label({ Text = text, TextColor3 = color, Size = UDim2.new(1, -10, 0, height), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, ZIndex = 11, Parent = oddsList })
	end
	if response.Lucky then
		row("🍀 Lucky Summoner active: 1.5x Legendary & Mythic chance", COLORS.Good, 20)
	end
	for _, tier in response.Odds do
		row(("%s  %.2f%%"):format(tier.Rarity, tier.Percent), Rarities.Info[tier.Rarity].Color, 22)
		for _, unit in tier.Units do
			row(("      %s  %.3f%%"):format(unit.Name, unit.Percent), COLORS.Muted, 17)
		end
	end
end

-- Results overlay
local resultsOverlay = new("Frame", {
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.35,
	Size = UDim2.fromScale(1, 1),
	Visible = false,
	ZIndex = 30,
	Parent = gui,
})
local resultsGrid = new("Frame", {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.new(0, 660, 0, 300),
	ZIndex = 31,
	Parent = resultsOverlay,
}, {
	new("UIGridLayout", { CellSize = UDim2.new(0, 120, 0, 140), CellPadding = UDim2.new(0, 10, 0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
})
button({ Text = "Continue", BackgroundColor3 = COLORS.Good, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.48, 170), Size = UDim2.new(0, 180, 0, 46), ZIndex = 31, Parent = resultsOverlay }, function()
	resultsOverlay.Visible = false
end)

local function showSummonResults(results)
	for _, child in resultsGrid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	resultsOverlay.Visible = true
	local best = 0
	for i, result in results do
		local def = Units.List[result.Id]
		local rarityColor = Rarities.Info[result.Rarity].Color
		best = math.max(best, Rarities.rank(result.Rarity))
		local card = new("Frame", { BackgroundColor3 = COLORS.PanelLight, LayoutOrder = i, ZIndex = 32, Parent = resultsGrid }, {
			corner(10),
			stroke(rarityColor, if Rarities.rank(result.Rarity) >= 4 then 4 else 2),
		})
		new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(rarityColor:Lerp(Color3.new(0, 0, 0), 0.45), COLORS.PanelLight),
			Parent = card,
		})
		characterViewport(result.Id, { Position = UDim2.new(0, 4, 0, 2), Size = UDim2.new(1, -8, 0, 82), ZIndex = 33, Parent = card })
		label({ Text = def.Name, Position = UDim2.new(0, 6, 0, 84), Size = UDim2.new(1, -12, 0, 24), ZIndex = 33, Parent = card })
		local scale = new("UIScale", { Scale = 0, Parent = card })
		task.delay(0.9 + i * 0.12, function()
			TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end)
		label({ Text = result.Rarity, TextColor3 = rarityColor, Position = UDim2.new(0, 6, 0, 110), Size = UDim2.new(1, -12, 0, 22), ZIndex = 33, Parent = card })
	end
	-- Treasure-chest flash in the colour of the best pull.
	local bestColor = Rarities.Info[Rarities.Order[best]].Color
	local flash = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = bestColor,
		ZIndex = 35,
		Parent = resultsOverlay,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local chestLabel = label({ Text = "🎁", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(120, 120), ZIndex = 36, Parent = resultsOverlay })
	TweenService:Create(chestLabel, TweenInfo.new(0.7, Enum.EasingStyle.Elastic), { Rotation = 20 }):Play()
	task.delay(0.6, function()
		chestLabel:Destroy()
		local grow = TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Size = UDim2.fromOffset(1400, 1400), BackgroundTransparency = 1 })
		grow:Play()
		grow.Completed:Wait()
		flash:Destroy()
	end)

	if best >= Rarities.rank("Legendary") then
		task.delay(0.9, function()
			toast(if best >= Rarities.rank("Mythic") then "✨ MYTHIC PULL! ✨" else "⭐ Legendary pull! ⭐", COLORS.Gold)
		end)
	end
end

local summonBusy = false
local function doSummon(count: number)
	if summonBusy then
		return
	end
	summonBusy = true
	local ok, result = pcall(function()
		return Net.func("Summon"):InvokeServer(Banners.Default, count)
	end)
	summonBusy = false
	if not ok then
		toast("Summon failed, try again.", COLORS.Bad)
		return
	end
	if showResult(result) then
		showSummonResults(result.results)
	elseif result and result.needGems then
		openWindow("Shop")
	end
end

button({ Text = ("Summon x1  💎%d"):format(banner.SingleCost), BackgroundColor3 = Color3.fromRGB(60, 130, 210), Size = UDim2.new(0, 230, 0, 50), ZIndex = 12, Parent = summonButtons }, function()
	doSummon(1)
end)
button({ Text = ("Summon x%d  💎%d"):format(banner.MultiCount, banner.MultiCost), BackgroundColor3 = Color3.fromRGB(200, 120, 30), Size = UDim2.new(0, 230, 0, 50), ZIndex = 12, Parent = summonButtons }, function()
	doSummon(banner.MultiCount)
end)

---------------------------------------------------------------------------
-- Crew (inventory) window
---------------------------------------------------------------------------

local crewWindow, crewContent = makeWindow("Crew", "⚓ Your Crew", UDim2.new(0, 680, 0, 440))
local crewHeader = label({ Text = "", Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = COLORS.Muted, ZIndex = 11, Parent = crewContent })
local crewGrid = scrolling(crewContent, { Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 1, -30) })
new("UIGridLayout", { CellSize = UDim2.new(0, 150, 0, 150), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = crewGrid })

local function sortedUnits()
	local list = {}
	for uid, unit in data.Units do
		local def = Units.List[unit.Id]
		if def then
			table.insert(list, { Uid = uid, Id = unit.Id, Def = def, Equipped = table.find(data.Equipped, uid) ~= nil })
		end
	end
	table.sort(list, function(a, b)
		if a.Equipped ~= b.Equipped then
			return a.Equipped
		end
		local ra, rb = Rarities.rank(a.Def.Rarity), Rarities.rank(b.Def.Rarity)
		if ra ~= rb then
			return ra > rb
		end
		if a.Def.Name ~= b.Def.Name then
			return a.Def.Name < b.Def.Name
		end
		return a.Uid < b.Uid
	end)
	return list
end

local function refreshCrew()
	if not data then
		return
	end
	for _, child in crewGrid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local list = sortedUnits()
	crewHeader.Text = ("Equipped %d/%d   •   %d units   •   Wins %d   •   Best wave %d"):format(#data.Equipped, data.MaxSlots, #list, data.Wins, data.BestWave)
	for i, entry in list do
		local def = entry.Def
		local rarityColor = Rarities.Info[def.Rarity].Color
		local stats = Units.getStats(entry.Id, 0)
		local card = new("Frame", { BackgroundColor3 = COLORS.PanelLight, LayoutOrder = i, ZIndex = 12, Parent = crewGrid }, {
			corner(10),
			stroke(if entry.Equipped then COLORS.Good else rarityColor, if entry.Equipped then 3 else 2),
		})
		if i <= 60 then
			characterViewport(entry.Id, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 22), Size = UDim2.new(0, 64, 0, 70), ZIndex = 13, Parent = card })
		end
		label({ Text = def.Name, Position = UDim2.new(0, 6, 0, 4), Size = UDim2.new(1, -12, 0, 22), ZIndex = 14, Parent = card })
		label({ Text = def.Rarity .. " • " .. def.Attack, TextColor3 = rarityColor, Position = UDim2.new(0, 6, 0, 28), Size = UDim2.new(1, -70, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13, Parent = card })
		local statText = if def.Attack == "Buff"
			then ("+%d%% dmg aura  •  Rng %d"):format(math.round(stats.Buff * 100), stats.Range)
			else ("Dmg %d  •  Rng %d  •  %.2fs"):format(stats.Damage, stats.Range, stats.Cooldown)
		label({ Text = statText, TextColor3 = COLORS.Muted, TextWrapped = true, Position = UDim2.new(0, 6, 0, 48), Size = UDim2.new(1, -70, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13, Parent = card })
		label({ Text = ("Place: 🪙%d"):format(def.PlaceCost), TextColor3 = COLORS.Gold, Position = UDim2.new(0, 6, 0, 76), Size = UDim2.new(1, -70, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13, Parent = card })

		button({
			Text = if entry.Equipped then "Unequip" else "Equip",
			BackgroundColor3 = if entry.Equipped then Color3.fromRGB(120, 100, 80) else COLORS.Good,
			Position = UDim2.new(0, 6, 1, -60),
			Size = UDim2.new(1, -12, 0, 26),
			ZIndex = 13,
			Parent = card,
		}, function()
			showResult(Net.func("Equip"):InvokeServer(entry.Uid))
		end)
		local sellValue = Rarities.Info[def.Rarity].SellGems
		button({
			Text = ("Sell 💎%d"):format(sellValue),
			BackgroundColor3 = COLORS.Bad,
			Position = UDim2.new(0, 6, 1, -30),
			Size = UDim2.new(1, -12, 0, 24),
			ZIndex = 13,
			Parent = card,
		}, function()
			local result = Net.func("SellUnit"):InvokeServer(entry.Uid)
			if showResult(result) then
				toast(("Sold %s for 💎%d"):format(def.Name, result.gems), COLORS.Gem)
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Shop window
---------------------------------------------------------------------------

local shopWindow, shopContent = makeWindow("Shop", "💰 Shop", UDim2.new(0, 640, 0, 420))
local shopList = scrolling(shopContent, { Size = UDim2.fromScale(1, 1) })
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = shopList })

local function refreshShop()
	for _, child in shopList:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local order = 0
	local function heading(text: string)
		order += 1
		label({ Text = text, TextColor3 = COLORS.Gold, Size = UDim2.new(1, -10, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, ZIndex = 12, Parent = shopList })
	end
	local function item(title: string, subtitle: string, buttonText: string, enabled: boolean, onBuy)
		order += 1
		local row = new("Frame", { BackgroundColor3 = COLORS.PanelLight, Size = UDim2.new(1, -10, 0, 58), LayoutOrder = order, ZIndex = 12, Parent = shopList }, { corner(10) })
		label({ Text = title, Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -170, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13, Parent = row })
		label({ Text = subtitle, TextColor3 = COLORS.Muted, Position = UDim2.new(0, 10, 0, 32), Size = UDim2.new(1, -170, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13, Parent = row })
		local b = button({
			Text = buttonText,
			BackgroundColor3 = if enabled then COLORS.Good else Color3.fromRGB(90, 90, 90),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 140, 0, 38),
			ZIndex = 13,
			Parent = row,
		}, function()
			if enabled then
				onBuy()
			end
		end)
		b.AutoButtonColor = enabled
	end

	heading("Gem packs")
	for _, pack in Products.GemPacks do
		local configured = pack.ProductId ~= 0
		item(("%s  💎%d"):format(pack.Label, pack.Gems), "Use gems to summon new crew", if configured then ("R$ %d"):format(pack.Robux) else "Not set up", configured, function()
			MarketplaceService:PromptProductPurchase(player, pack.ProductId)
		end)
	end

	heading("Game passes")
	local owned = if data then data.Passes else {}
	for _, key in Products.PassOrder do
		local pass = Products.Passes[key]
		local configured = pass.PassId ~= 0
		local isOwned = owned[key] == true
		local text = if isOwned then "Owned ✓" elseif configured then ("R$ %d"):format(pass.Robux) else "Not set up"
		item(pass.Name, pass.Description, text, configured and not isOwned, function()
			MarketplaceService:PromptGamePassPurchase(player, pass.PassId)
		end)
	end
end

---------------------------------------------------------------------------
-- Side menu
---------------------------------------------------------------------------

local sideMenu = new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.new(0, 120, 0, 190),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 10) }),
})
button({ Text = "🏴‍☠️ Summon", BackgroundColor3 = Color3.fromRGB(200, 120, 30), Size = UDim2.new(1, 0, 0, 54), Parent = sideMenu }, function()
	refreshOdds()
	openWindow("Summon")
end)
button({ Text = "⚓ Crew", BackgroundColor3 = Color3.fromRGB(60, 130, 210), Size = UDim2.new(1, 0, 0, 54), Parent = sideMenu }, function()
	refreshCrew()
	openWindow("Crew")
end)
button({ Text = "💰 Shop", BackgroundColor3 = COLORS.Good, Size = UDim2.new(1, 0, 0, 54), Parent = sideMenu }, function()
	refreshShop()
	openWindow("Shop")
end)

---------------------------------------------------------------------------
-- Hotbar + placement
---------------------------------------------------------------------------

local hotbar = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0, 620, 0, 92),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})

local map = Workspace:WaitForChild("Map")
local waypoints = PathUtil.getWaypoints(map)
local towersFolder = Workspace:WaitForChild("Towers")

local placing = nil -- { Uid, Id, Ghost, Ring }
local selectedTower = nil -- Model

local function cancelPlacing()
	if placing then
		placing.Ghost:Destroy()
		placing.Ring:Destroy()
		placing = nil
	end
end

local function startPlacing(uid: string)
	cancelPlacing()
	local unit = data and data.Units[uid]
	if not unit then
		return
	end
	local def = Units.List[unit.Id]
	local range = Units.getStats(unit.Id, 0).Range
	local ghost = CharacterModels.build(def.Look, CFrame.new(0, -500, 0), { Weld = true, Transparency = 0.45 })
	ghost.Parent = Workspace
	local ring = new("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, range * 2, range * 2),
		Transparency = 0.75,
		Material = Enum.Material.Neon,
		Parent = Workspace,
	})
	placing = { Uid = uid, Id = unit.Id, Ghost = ghost, Ring = ring, Valid = false, Position = nil }
	toast(("Placing %s — click the island to place, Q to cancel"):format(def.Name), COLORS.Muted)
end

local function refreshHotbar()
	for _, child in hotbar:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if not data then
		return
	end
	for i, uid in data.Equipped do
		local unit = data.Units[uid]
		local def = unit and Units.List[unit.Id]
		if def then
			local rarityColor = Rarities.Info[def.Rarity].Color
			local slot = button({
				Text = "",
				BackgroundColor3 = COLORS.Panel,
				Size = UDim2.new(0, 96, 0, 88),
				LayoutOrder = i,
				Parent = hotbar,
			}, function()
				startPlacing(uid)
			end)
			slot:FindFirstChildOfClass("UIStroke").Color = rarityColor
			characterViewport(unit.Id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -4), Size = UDim2.new(1, 0, 0, 50), Parent = slot })
			label({ Text = def.Name, Position = UDim2.new(0, 0, 0, 46), Size = UDim2.new(1, 0, 0, 16), Parent = slot })
			label({ Text = ("🪙%d"):format(def.PlaceCost), TextColor3 = COLORS.Gold, Position = UDim2.new(0, 0, 0, 62), Size = UDim2.new(1, 0, 0, 16), Parent = slot })
			label({ Text = tostring(i), TextColor3 = COLORS.Muted, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 14, 0, 14), Parent = slot })
		end
	end
end

-- `fromViewport` = true for GetMouseLocation() coordinates, false for InputObject.Position.
local function mouseRay(position: Vector2, fromViewport: boolean)
	local ray = if fromViewport
		then camera:ViewportPointToRay(position.X, position.Y)
		else camera:ScreenPointToRay(position.X, position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = { towersFolder }
	if player.Character then
		table.insert(exclude, player.Character)
	end
	params.FilterDescendantsInstances = exclude
	return Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
end

local function placementValid(position: Vector3): boolean
	local ground = map:FindFirstChild("Ground")
	if not ground then
		return false
	end
	local relative = ground.CFrame:PointToObjectSpace(position)
	if math.abs(relative.X) > ground.Size.X / 2 - 2 or math.abs(relative.Z) > ground.Size.Z / 2 - 2 then
		return false
	end
	if PathUtil.distanceToPath(position, waypoints) < GameConfig.PathClearance then
		return false
	end
	if PathUtil.isBlocked(map, position) then
		return false
	end
	for _, model in towersFolder:GetChildren() do
		if model:IsA("Model") and model.PrimaryPart and PathUtil.flatDistance(model.PrimaryPart.Position, position) < GameConfig.TowerSpacing then
			return false
		end
	end
	return true
end

RunService.RenderStepped:Connect(function()
	if not placing then
		return
	end
	local hit = mouseRay(UserInputService:GetMouseLocation(), true)
	if hit then
		local ground = map:FindFirstChild("Ground")
		local y = if ground then ground.Position.Y + ground.Size.Y / 2 else hit.Position.Y
		local position = Vector3.new(hit.Position.X, y, hit.Position.Z)
		local valid = placementValid(position)
		placing.Position = position
		placing.Valid = valid
		placing.Ghost:PivotTo(CFrame.new(position + Vector3.new(0, 0.5 + 2.5 * (Units.List[placing.Id].Look.Scale or 1), 0)))
		placing.Ring.CFrame = CFrame.new(position + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local color = if valid then COLORS.Good else COLORS.Bad
		placing.Ring.Color = color
	end
end)

local function tryPlace(screenPosition: Vector2)
	if not placing then
		return
	end
	local hit = mouseRay(screenPosition, false)
	if not hit then
		return
	end
	local current = placing
	local result = Net.func("PlaceTower"):InvokeServer(current.Uid, hit.Position)
	if showResult(result) then
		cancelPlacing()
	end
end

---------------------------------------------------------------------------
-- Tower panel (upgrade / sell)
---------------------------------------------------------------------------

local towerPanel = new("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.new(0, 240, 0, 220),
	BackgroundColor3 = COLORS.Panel,
	Visible = false,
	Parent = gui,
}, { corner(12), stroke(COLORS.Gold, 2) })
local towerTitle = label({ Text = "", Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 26), Parent = towerPanel })
local towerInfo = label({ Text = "", TextScaled = false, TextSize = 16, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = COLORS.Muted, Position = UDim2.new(0, 10, 0, 40), Size = UDim2.new(1, -20, 0, 80), Parent = towerPanel })
local upgradeButton = button({ Text = "Upgrade", BackgroundColor3 = COLORS.Good, Position = UDim2.new(0, 10, 1, -90), Size = UDim2.new(1, -20, 0, 36), Parent = towerPanel })
local sellButton = button({ Text = "Sell", BackgroundColor3 = COLORS.Bad, Position = UDim2.new(0, 10, 1, -46), Size = UDim2.new(1, -20, 0, 36), Parent = towerPanel })

local selectionBox = new("SelectionBox", { Color3 = COLORS.Gold, LineThickness = 0.08, Parent = gui })

local function refreshTowerPanel()
	if not selectedTower or not selectedTower.Parent then
		selectedTower = nil
		towerPanel.Visible = false
		selectionBox.Adornee = nil
		return
	end
	local unitId = selectedTower:GetAttribute("UnitId")
	local level = selectedTower:GetAttribute("Level") or 0
	local mine = selectedTower:GetAttribute("OwnerId") == player.UserId
	local def = Units.List[unitId]
	local stats = Units.getStats(unitId, level)
	towerTitle.Text = ("%s  Lv %d"):format(def.Name, level + 1)
	towerTitle.TextColor3 = Rarities.Info[def.Rarity].Color
	local lines = { def.Title, ("%s • %s"):format(def.Rarity, def.Attack) }
	if def.Attack == "Buff" then
		table.insert(lines, ("Boosts nearby towers +%d%%  •  Range %d"):format(math.round(stats.Buff * 100), stats.Range))
	else
		table.insert(lines, ("Damage %d  •  Range %d  •  Every %.2fs"):format(stats.Damage, stats.Range, stats.Cooldown))
	end
	if not mine then
		table.insert(lines, "(Another player's tower)")
	end
	towerInfo.Text = table.concat(lines, "\n")

	local cost = Units.upgradeCost(unitId, level)
	upgradeButton.Visible = mine
	sellButton.Visible = mine
	upgradeButton.Text = if cost then ("Upgrade  🪙%d"):format(cost) else "Max level"
	sellButton.Text = ("Sell  +🪙%d"):format(math.floor(Units.totalSpent(unitId, level) * GameConfig.SellRefund))
	towerPanel.Visible = true
	selectionBox.Adornee = selectedTower
end

upgradeButton.Activated:Connect(function()
	if selectedTower then
		showResult(Net.func("UpgradeTower"):InvokeServer(selectedTower:GetAttribute("TowerId")))
		task.wait(0.05)
		refreshTowerPanel()
	end
end)
sellButton.Activated:Connect(function()
	if selectedTower then
		local result = Net.func("SellTower"):InvokeServer(selectedTower:GetAttribute("TowerId"))
		if showResult(result) then
			toast(("Sold for 🪙%d"):format(result.refund), COLORS.Gold)
			selectedTower = nil
			refreshTowerPanel()
		end
	end
end)

local function trySelectTower(screenPosition: Vector2)
	local ray = camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { towersFolder }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while model and not model:GetAttribute("TowerId") do
		model = model:FindFirstAncestorOfClass("Model")
	end
	if model then
		selectedTower = model
	else
		selectedTower = nil
	end
	refreshTowerPanel()
end

---------------------------------------------------------------------------
-- Input
---------------------------------------------------------------------------

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local screenPosition = Vector2.new(input.Position.X, input.Position.Y)
		if placing then
			tryPlace(screenPosition)
		else
			trySelectTower(screenPosition)
		end
	elseif input.KeyCode == Enum.KeyCode.Q or input.UserInputType == Enum.UserInputType.MouseButton2 then
		cancelPlacing()
	elseif data then
		local number = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if number >= 1 and number <= #data.Equipped then
			startPlacing(data.Equipped[number])
		end
	end
end)

---------------------------------------------------------------------------
-- State updates
---------------------------------------------------------------------------

local function applyData(snapshot)
	if not snapshot then
		return
	end
	data = snapshot
	gemsLabel.Text = ("💎 %d"):format(data.Gems)
	local pity = data.Pity
	pityLabel.Text = ("Legendary+ guaranteed within %d rolls  •  Mythic guaranteed within %d rolls"):format(
		math.max(banner.LegendaryPity - pity.Legendary, 1),
		math.max(banner.MythicPity - pity.Mythic, 1)
	)
	if placing and not table.find(data.Equipped, placing.Uid) then
		cancelPlacing()
	end
	refreshHotbar()
	if crewWindow.Visible then
		refreshCrew()
	end
	if shopWindow.Visible then
		refreshShop()
	end
	if summonWindow.Visible then
		refreshOdds()
	end
end

local function applyMatch(snapshot)
	if not snapshot then
		return
	end
	match = snapshot
	cashLabel.Text = ("🪙 %d"):format(match.Cash)
	waveLabel.Text = ("Wave %d/%d"):format(match.Wave, match.MaxWaves)
	baseLabel.Text = ("❤️ %d"):format(match.BaseHealth)
	startButton.Visible = match.Phase == "Lobby"
	if match.Phase == "Won" then
		phaseBanner.Text = "🏆 VICTORY! 🏆"
		phaseBanner.Visible = true
	elseif match.Phase == "Lost" then
		phaseBanner.Text = "☠️ DEFEAT ☠️"
		phaseBanner.Visible = true
	else
		phaseBanner.Visible = false
	end
	if selectedTower then
		refreshTowerPanel()
	end
end

Net.event("DataUpdate").OnClientEvent:Connect(applyData)
Net.event("MatchUpdate").OnClientEvent:Connect(applyMatch)
Net.event("Notify").OnClientEvent:Connect(toast)

-- Floating "+12 🪙" when one of your towers gets a kill.
Net.event("Popup").OnClientEvent:Connect(function(position: Vector3, text: string)
	local anchor = new("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one * 0.2,
		Position = position,
		Parent = Workspace,
	})
	local billboard = new("BillboardGui", { Size = UDim2.fromOffset(90, 30), AlwaysOnTop = true, MaxDistance = 140, Parent = anchor })
	local text_ = label({ Text = text, Size = UDim2.fromScale(1, 1), TextColor3 = COLORS.Gold, TextStrokeTransparency = 0, Parent = billboard })
	TweenService:Create(anchor, TweenInfo.new(0.9), { Position = position + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(text_, TweenInfo.new(0.9), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.95, function()
		anchor:Destroy()
	end)
end)

task.spawn(function()
	local ok, state = pcall(function()
		return Net.func("RequestState"):InvokeServer()
	end)
	if ok and state then
		applyData(state.Data)
		applyMatch(state.Match)
	end
end)

towersFolder.ChildRemoved:Connect(function(child)
	if child == selectedTower then
		selectedTower = nil
		refreshTowerPanel()
	end
end)

-- Opening cutscene, then reveal the HUD.
Intro.play(function()
	gui.Enabled = true
end)
