-- Runs the match: waves, enemy movement, tower placement/attacks, cash and gem rewards.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Units = require(Shared.Units)
local Rarities = require(Shared.Rarities)
local Enemies = require(Shared.Enemies)
local Waves = require(Shared.Waves)
local GameConfig = require(Shared.GameConfig)
local PathUtil = require(Shared.PathUtil)
local MapBuilder = require(script.Parent.MapBuilder)

local GameService = {}
local DataService = nil
local Monetization = nil

local MAX_BUFF = 1.0 -- towers can be boosted by at most +100%
local CHAIN_JUMP_RANGE = 12
local CHAIN_FALLOFF = 0.85

local state = {
	Phase = "Lobby", -- Lobby | Playing | Won | Lost
	Wave = 0,
	BaseHealth = GameConfig.BaseHealth,
	Cash = {}, -- [userId] = doubloons
	Enemies = {},
	Towers = {}, -- [towerId] = tower
	NextTowerId = 1,
}

local map, ground
local waypoints, cumulative, totalLength
local towerFolder, enemyFolder

---------------------------------------------------------------------------
-- Map / path
---------------------------------------------------------------------------

local function setupMap()
	map = MapBuilder.getOrBuild()
	ground = map:WaitForChild("Ground")
	waypoints = PathUtil.getWaypoints(map)
	assert(#waypoints >= 2, "Map.Waypoints needs at least 2 parts named 1, 2, 3...")

	cumulative = { 0 }
	for i = 2, #waypoints do
		cumulative[i] = cumulative[i - 1] + (waypoints[i] - waypoints[i - 1]).Magnitude
	end
	totalLength = cumulative[#waypoints]

	towerFolder = Instance.new("Folder")
	towerFolder.Name = "Towers"
	towerFolder.Parent = Workspace
	enemyFolder = Instance.new("Folder")
	enemyFolder.Name = "Enemies"
	enemyFolder.Parent = Workspace
end

local function pathPosition(distance: number): (Vector3, Vector3)
	for i = 2, #waypoints do
		if distance <= cumulative[i] then
			local a, b = waypoints[i - 1], waypoints[i]
			local segment = cumulative[i] - cumulative[i - 1]
			local t = if segment > 0 then (distance - cumulative[i - 1]) / segment else 1
			return a:Lerp(b, t), (b - a).Unit
		end
	end
	local last = waypoints[#waypoints]
	return last, (last - waypoints[#waypoints - 1]).Unit
end

---------------------------------------------------------------------------
-- Match state replication
---------------------------------------------------------------------------

function GameService.matchSnapshot(player: Player)
	return {
		Phase = state.Phase,
		Wave = state.Wave,
		MaxWaves = Waves.Max,
		BaseHealth = state.BaseHealth,
		MaxBaseHealth = GameConfig.BaseHealth,
		Cash = state.Cash[player.UserId] or 0,
	}
end

local function sendMatch(player: Player)
	Net.event("MatchUpdate"):FireClient(player, GameService.matchSnapshot(player))
end

local function broadcast()
	for _, player in Players:GetPlayers() do
		sendMatch(player)
	end
end

local function addCash(userId: number, amount: number)
	if state.Cash[userId] then
		state.Cash[userId] += amount
		local player = Players:GetPlayerByUserId(userId)
		if player then
			sendMatch(player)
		end
	end
end

---------------------------------------------------------------------------
-- Effects
---------------------------------------------------------------------------

local function beam(from: Vector3, to: Vector3, color: Color3, width: number?)
	local distance = (to - from).Magnitude
	if distance < 0.1 then
		return
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = color
	local w = width or 0.3
	p.Size = Vector3.new(w, w, distance)
	p.CFrame = CFrame.lookAt((from + to) / 2, to)
	p.Parent = Workspace
	Debris:AddItem(p, 0.12)
end

local function burst(position: Vector3, radius: number, color: Color3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.6
	p.Size = Vector3.one * radius * 2
	p.Position = position
	p.Parent = Workspace
	Debris:AddItem(p, 0.15)
end

---------------------------------------------------------------------------
-- Enemies
---------------------------------------------------------------------------

local function spawnEnemy(enemyId: string, healthMult: number)
	local def = Enemies[enemyId]
	local part = Instance.new("Part")
	part.Name = def.Name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = def.Size
	part.Color = def.Color
	part.Material = if enemyId == "Kraken" then Enum.Material.Neon else Enum.Material.SmoothPlastic

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(60, 8)
	gui.StudsOffset = Vector3.new(0, def.Size.Y / 2 + 1, 0)
	gui.AlwaysOnTop = true
	gui.Parent = part
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(40, 0, 0)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(90, 230, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back

	local health = math.floor(def.Health * healthMult)
	local enemy = {
		Def = def,
		Part = part,
		Fill = fill,
		Health = health,
		MaxHealth = health,
		Distance = 0,
		SlowUntil = 0,
		SlowFactor = 1,
		Dead = false,
	}
	local position = pathPosition(0)
	part.CFrame = CFrame.new(position + Vector3.new(0, def.Size.Y / 2, 0))
	part.Parent = enemyFolder
	table.insert(state.Enemies, enemy)
end

local function damageEnemy(enemy, amount: number, tower)
	if enemy.Dead then
		return
	end
	enemy.Health -= amount
	if enemy.Health <= 0 then
		enemy.Dead = true
		enemy.Part:Destroy()
		if tower then
			addCash(tower.OwnerId, enemy.Def.Reward)
		end
	else
		enemy.Fill.Size = UDim2.fromScale(math.max(enemy.Health / enemy.MaxHealth, 0), 1)
	end
end

local function clearEnemies()
	for _, enemy in state.Enemies do
		if not enemy.Dead then
			enemy.Dead = true
			enemy.Part:Destroy()
		end
	end
	table.clear(state.Enemies)
end

---------------------------------------------------------------------------
-- Towers
---------------------------------------------------------------------------

local function towerLabelText(tower): string
	return ("%s  Lv %d"):format(Units.List[tower.UnitId].Name, tower.Level + 1)
end

local function buildTowerModel(tower)
	local def = Units.List[tower.UnitId]
	local rarityColor = Rarities.Info[def.Rarity].Color
	local pos = tower.Position

	local model = Instance.new("Model")
	model.Name = def.Name

	local function piece(props)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		for key, value in props do
			p[key] = value
		end
		p.Parent = model
		return p
	end

	piece({
		Name = "Pedestal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 4, 4),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = rarityColor,
		Material = Enum.Material.Neon,
	})
	local body = piece({
		Name = "Body",
		Size = Vector3.new(2, 3, 1.4),
		CFrame = CFrame.new(pos + Vector3.new(0, 2.1, 0)),
		Color = def.Color,
	})
	piece({
		Name = "Head",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.6, 1.6, 1.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 4.4, 0)),
		Color = Color3.fromRGB(255, 220, 180),
	})
	piece({
		Name = "Hat",
		Size = Vector3.new(2.4, 0.5, 1.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 5.3, 0)),
		Color = Color3.fromRGB(25, 25, 30),
	})
	model.PrimaryPart = body

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 24)
	gui.StudsOffset = Vector3.new(0, 4.5, 0)
	gui.MaxDistance = 120
	gui.Parent = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = rarityColor
	label.TextStrokeTransparency = 0.2
	label.Text = towerLabelText(tower)
	label.Parent = gui

	model:SetAttribute("TowerId", tower.Id)
	model:SetAttribute("OwnerId", tower.OwnerId)
	model:SetAttribute("UnitId", tower.UnitId)
	model:SetAttribute("Level", tower.Level)
	model.Parent = towerFolder

	tower.Model = model
	tower.Label = label
end

local function removeTower(tower)
	state.Towers[tower.Id] = nil
	if tower.Model then
		tower.Model:Destroy()
	end
end

local function clearTowers()
	for _, tower in state.Towers do
		removeTower(tower)
	end
end

local function towerCount(userId: number): number
	local count = 0
	for _, tower in state.Towers do
		if tower.OwnerId == userId then
			count += 1
		end
	end
	return count
end

local function damageMultiplier(tower): number
	local bonus = 0
	for _, other in state.Towers do
		if other ~= tower and other.Stats.Buff then
			if PathUtil.flatDistance(other.Position, tower.Position) <= other.Stats.Range then
				bonus += other.Stats.Buff
			end
		end
	end
	return 1 + math.min(bonus, MAX_BUFF)
end

local function findTarget(tower)
	local best, bestDistance = nil, -1
	for _, enemy in state.Enemies do
		if not enemy.Dead and enemy.Distance > bestDistance then
			if PathUtil.flatDistance(enemy.Part.Position, tower.Position) <= tower.Stats.Range then
				best, bestDistance = enemy, enemy.Distance
			end
		end
	end
	return best
end

local function enemiesNear(position: Vector3, radius: number, exclude)
	local list = {}
	for _, enemy in state.Enemies do
		if not enemy.Dead and not (exclude and exclude[enemy]) then
			if PathUtil.flatDistance(enemy.Part.Position, position) <= radius then
				table.insert(list, enemy)
			end
		end
	end
	return list
end

local function attack(tower, target, now: number)
	local stats = tower.Stats
	local def = Units.List[tower.UnitId]
	local damage = stats.Damage * damageMultiplier(tower)
	local muzzle = tower.Position + Vector3.new(0, 4, 0)
	local color = def.Color

	if def.Attack == "Single" then
		beam(muzzle, target.Part.Position, color)
		damageEnemy(target, damage, tower)
	elseif def.Attack == "Splash" or def.Attack == "Slow" then
		local center = target.Part.Position
		beam(muzzle, center, color, 0.5)
		burst(center, stats.Splash, color)
		for _, enemy in enemiesNear(center, stats.Splash) do
			if def.Attack == "Slow" then
				enemy.SlowUntil = now + stats.SlowTime
				enemy.SlowFactor = math.min(enemy.SlowFactor, 1 - stats.Slow)
			end
			damageEnemy(enemy, damage, tower)
		end
	elseif def.Attack == "Chain" then
		local hit = { [target] = true }
		local current = target
		local from = muzzle
		for _ = 0, stats.Chains do
			beam(from, current.Part.Position, color, 0.25)
			from = current.Part.Position
			damageEnemy(current, damage, tower)
			damage *= CHAIN_FALLOFF
			local nextTarget, nextDistance = nil, math.huge
			for _, enemy in enemiesNear(from, CHAIN_JUMP_RANGE, hit) do
				local d = PathUtil.flatDistance(enemy.Part.Position, from)
				if d < nextDistance then
					nextTarget, nextDistance = enemy, d
				end
			end
			if not nextTarget then
				break
			end
			hit[nextTarget] = true
			current = nextTarget
		end
	end
end

---------------------------------------------------------------------------
-- Main loop
---------------------------------------------------------------------------

local function endMatch(won: boolean)
	if state.Phase ~= "Playing" then
		return
	end
	state.Phase = if won then "Won" else "Lost"
	clearEnemies()
	broadcast()
end

local function step(dt: number)
	if state.Phase ~= "Playing" then
		return
	end
	local now = os.clock()

	-- Move enemies.
	for _, enemy in state.Enemies do
		if not enemy.Dead then
			if now > enemy.SlowUntil then
				enemy.SlowFactor = 1
			end
			enemy.Distance += enemy.Def.Speed * enemy.SlowFactor * dt
			if enemy.Distance >= totalLength then
				enemy.Dead = true
				enemy.Part:Destroy()
				state.BaseHealth = math.max(state.BaseHealth - enemy.Def.BaseDamage, 0)
				broadcast()
				if state.BaseHealth <= 0 then
					endMatch(false)
					return
				end
			else
				local position, direction = pathPosition(enemy.Distance)
				local center = position + Vector3.new(0, enemy.Def.Size.Y / 2, 0)
				enemy.Part.CFrame = CFrame.lookAt(center, center + direction)
			end
		end
	end

	-- Remove dead enemies from the list.
	local alive = {}
	for _, enemy in state.Enemies do
		if not enemy.Dead then
			table.insert(alive, enemy)
		end
	end
	state.Enemies = alive

	-- Towers attack.
	for _, tower in state.Towers do
		if Units.List[tower.UnitId].Attack ~= "Buff" and now - tower.LastAttack >= tower.Stats.Cooldown then
			local target = findTarget(tower)
			if target then
				tower.LastAttack = now
				attack(tower, target, now)
			end
		end
	end
end

local function resetMatch()
	clearEnemies()
	clearTowers()
	state.Phase = "Lobby"
	state.Wave = 0
	state.BaseHealth = GameConfig.BaseHealth
	table.clear(state.Cash)
	for _, player in Players:GetPlayers() do
		state.Cash[player.UserId] = GameConfig.StartCash
	end
	broadcast()
end

local function rewardGems(player: Player, amount: number)
	local mult = if Monetization.has(player, "DoubleGems") then 2 else 1
	DataService.addGems(player, amount * mult)
	return amount * mult
end

local function runMatch()
	state.Phase = "Playing"
	state.BaseHealth = GameConfig.BaseHealth
	broadcast()

	for wave = 1, Waves.Max do
		state.Wave = wave
		broadcast()
		local info = Waves.get(wave)

		local spawning = true
		task.spawn(function()
			for _, group in info.Groups do
				for _ = 1, group.Count do
					if state.Phase ~= "Playing" then
						spawning = false
						return
					end
					spawnEnemy(group.Enemy, info.HealthMult)
					task.wait(group.Interval)
				end
				task.wait(1)
			end
			spawning = false
		end)

		while state.Phase == "Playing" and (spawning or #state.Enemies > 0) do
			task.wait(0.25)
		end
		if state.Phase ~= "Playing" then
			break
		end

		for _, player in Players:GetPlayers() do
			local gems = rewardGems(player, info.GemReward)
			local profile = DataService.Profiles[player]
			if profile and wave > profile.Data.BestWave then
				profile.Data.BestWave = wave
			end
			state.Cash[player.UserId] = (state.Cash[player.UserId] or 0) + info.CashBonus
			DataService.notify(player, ("Wave %d cleared! +%d gems, +%d doubloons"):format(wave, gems, info.CashBonus))
		end
		broadcast()

		if wave < Waves.Max then
			task.wait(GameConfig.Intermission)
		end
	end

	if state.Phase == "Playing" then
		endMatch(true)
		for _, player in Players:GetPlayers() do
			local gems = rewardGems(player, Waves.WinGems)
			local profile = DataService.Profiles[player]
			if profile then
				profile.Data.Wins += 1
				DataService.push(player)
			end
			DataService.notify(player, ("VICTORY! The treasure is safe. +%d gems"):format(gems), Color3.fromRGB(255, 210, 90))
		end
	else
		for _, player in Players:GetPlayers() do
			DataService.notify(player, "The Armada took your treasure... Summon stronger crew and try again!", Color3.fromRGB(255, 100, 100))
		end
	end

	task.wait(GameConfig.EndDelay)
	resetMatch()
end

---------------------------------------------------------------------------
-- Remotes
---------------------------------------------------------------------------

local function placeTower(player: Player, uid: any, position: any)
	if type(uid) ~= "string" or typeof(position) ~= "Vector3" then
		return { ok = false, message = "Invalid placement." }
	end
	if state.Phase ~= "Lobby" and state.Phase ~= "Playing" then
		return { ok = false, message = "Wait for the next match." }
	end
	local profile = DataService.Profiles[player]
	if not profile then
		return { ok = false, message = "Your data is still loading." }
	end
	local unit = profile.Data.Units[uid]
	if not unit or not table.find(profile.Data.Equipped, uid) then
		return { ok = false, message = "That unit isn't equipped." }
	end
	local def = Units.List[unit.Id]
	local cash = state.Cash[player.UserId] or 0
	if cash < def.PlaceCost then
		return { ok = false, message = "Not enough doubloons!" }
	end
	if towerCount(player.UserId) >= GameConfig.MaxTowersPerPlayer then
		return { ok = false, message = "You've placed the maximum number of towers." }
	end

	-- Snap onto the ground and make sure it's inside the island.
	local relative = ground.CFrame:PointToObjectSpace(position)
	if math.abs(relative.X) > ground.Size.X / 2 - 2 or math.abs(relative.Z) > ground.Size.Z / 2 - 2 then
		return { ok = false, message = "Place it on the island." }
	end
	local snapped = Vector3.new(position.X, ground.Position.Y + ground.Size.Y / 2, position.Z)
	if PathUtil.distanceToPath(snapped, waypoints) < GameConfig.PathClearance then
		return { ok = false, message = "Too close to the path." }
	end
	for _, tower in state.Towers do
		if PathUtil.flatDistance(tower.Position, snapped) < GameConfig.TowerSpacing then
			return { ok = false, message = "Too close to another tower." }
		end
	end

	state.Cash[player.UserId] = cash - def.PlaceCost
	local tower = {
		Id = state.NextTowerId,
		OwnerId = player.UserId,
		Uid = uid,
		UnitId = unit.Id,
		Level = 0,
		Position = snapped,
		Stats = Units.getStats(unit.Id, 0),
		LastAttack = 0,
	}
	state.NextTowerId += 1
	state.Towers[tower.Id] = tower
	buildTowerModel(tower)
	sendMatch(player)
	return { ok = true, towerId = tower.Id }
end

local function getOwnedTower(player: Player, towerId: any)
	local tower = type(towerId) == "number" and state.Towers[towerId]
	if tower and tower.OwnerId == player.UserId then
		return tower
	end
	return nil
end

local function upgradeTower(player: Player, towerId: any)
	local tower = getOwnedTower(player, towerId)
	if not tower then
		return { ok = false, message = "That's not your tower." }
	end
	local cost = Units.upgradeCost(tower.UnitId, tower.Level)
	if not cost then
		return { ok = false, message = "Already max level!" }
	end
	local cash = state.Cash[player.UserId] or 0
	if cash < cost then
		return { ok = false, message = "Not enough doubloons!" }
	end
	state.Cash[player.UserId] = cash - cost
	tower.Level += 1
	tower.Stats = Units.getStats(tower.UnitId, tower.Level)
	tower.Model:SetAttribute("Level", tower.Level)
	tower.Label.Text = towerLabelText(tower)
	sendMatch(player)
	return { ok = true, level = tower.Level }
end

local function sellTower(player: Player, towerId: any)
	local tower = getOwnedTower(player, towerId)
	if not tower then
		return { ok = false, message = "That's not your tower." }
	end
	local refund = math.floor(Units.totalSpent(tower.UnitId, tower.Level) * GameConfig.SellRefund)
	removeTower(tower)
	addCash(player.UserId, refund)
	return { ok = true, refund = refund }
end

function GameService.init(dataService, monetization, summonService)
	DataService = dataService
	Monetization = monetization
	setupMap()

	summonService.isUnitPlaced = function(player: Player, uid: string): boolean
		for _, tower in state.Towers do
			if tower.OwnerId == player.UserId and tower.Uid == uid then
				return true
			end
		end
		return false
	end

	Net.func("PlaceTower").OnServerInvoke = placeTower
	Net.func("UpgradeTower").OnServerInvoke = upgradeTower
	Net.func("SellTower").OnServerInvoke = sellTower
	Net.event("StartGame").OnServerEvent:Connect(function(_player)
		if state.Phase == "Lobby" then
			task.spawn(runMatch)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		state.Cash[player.UserId] = GameConfig.StartCash
		sendMatch(player)
	end)
	for _, player in Players:GetPlayers() do
		state.Cash[player.UserId] = state.Cash[player.UserId] or GameConfig.StartCash
	end
	Players.PlayerRemoving:Connect(function(player)
		for _, tower in state.Towers do
			if tower.OwnerId == player.UserId then
				removeTower(tower)
			end
		end
		state.Cash[player.UserId] = nil
		if #Players:GetPlayers() <= 1 then
			endMatch(false)
		end
	end)

	RunService.Heartbeat:Connect(step)
end

return GameService
