-- Runs the match: waves, enemy movement, tower placement/attacks, cash and gem rewards.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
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
local CharacterModels = require(Shared.CharacterModels)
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

local function lightning(from: Vector3, to: Vector3, color: Color3)
	-- Jagged bolt made of short jittered segments.
	local segments = 5
	local previous = from
	for i = 1, segments do
		local t = i / segments
		local point = from:Lerp(to, t)
		if i < segments then
			point += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.6
		end
		beam(previous, point, color, 0.22)
		previous = point
	end
end

local function explosion(position: Vector3, radius: number)
	local e = Instance.new("Explosion")
	e.Position = position
	e.BlastRadius = radius
	e.BlastPressure = 0
	e.DestroyJointRadiusPercent = 0
	e.ExplosionType = Enum.ExplosionType.NoCraters
	e.Parent = Workspace
end

local function ring(position: Vector3, radius: number, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Shape = Enum.PartType.Cylinder
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.3
	p.Size = Vector3.new(0.3, 1, 1)
	p.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	p.Parent = Workspace
	TweenService:Create(p, TweenInfo.new(0.3), { Size = Vector3.new(0.3, radius * 2, radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(p, 0.35)
end

local function popup(ownerId: number, position: Vector3, text: string)
	local player = Players:GetPlayerByUserId(ownerId)
	if player then
		Net.event("Popup"):FireClient(player, position, text)
	end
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

local function modelHeight(look): number
	return (if look.Kind == "Kraken" then 10 else 6.8) * (look.Scale or 1)
end

local function spawnEnemy(enemyId: string, healthMult: number)
	local def = Enemies[enemyId]
	local look = def.Look
	local position, direction = pathPosition(0)
	local model = CharacterModels.build(look, CFrame.lookAt(position, position + direction), { Weld = true })
	model.Name = def.Name
	local root = model.PrimaryPart

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(70, 18)
	gui.StudsOffset = Vector3.new(0, modelHeight(look) - 2.5 * (look.Scale or 1) + 0.8, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 150
	gui.Parent = root
	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, 0, 0, 8)
	back.Position = UDim2.new(0, 0, 1, -8)
	back.BackgroundColor3 = Color3.fromRGB(40, 0, 0)
	back.BorderSizePixel = 0
	back.Parent = gui
	local backCorner = Instance.new("UICorner")
	backCorner.CornerRadius = UDim.new(0, 4)
	backCorner.Parent = back
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = if enemyId == "Kraken" then Color3.fromRGB(230, 80, 200) else Color3.fromRGB(90, 230, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = fill
	if enemyId == "Kraken" then
		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, 0, 0, 10)
		name.BackgroundTransparency = 1
		name.Text = "BOSS"
		name.Font = Enum.Font.FredokaOne
		name.TextScaled = true
		name.TextColor3 = Color3.fromRGB(255, 120, 220)
		name.TextStrokeTransparency = 0.2
		name.Parent = gui
		gui.Size = UDim2.fromOffset(140, 22)
	end

	local health = math.floor(def.Health * healthMult)
	local enemy = {
		Def = def,
		Model = model,
		Part = root,
		Scale = look.Scale or 1,
		Fill = fill,
		Health = health,
		MaxHealth = health,
		Distance = 0,
		SlowUntil = 0,
		SlowFactor = 1,
		Dead = false,
	}
	model.Parent = enemyFolder
	table.insert(state.Enemies, enemy)
end

local function damageEnemy(enemy, amount: number, tower)
	if enemy.Dead then
		return
	end
	enemy.Health -= amount
	if enemy.Health <= 0 then
		enemy.Dead = true
		local position = enemy.Part.Position
		burst(position, 2 * enemy.Scale, Color3.fromRGB(255, 255, 255))
		if enemy.Def.Look.Kind == "Kraken" then
			explosion(position, 12)
		end
		enemy.Model:Destroy()
		if tower then
			addCash(tower.OwnerId, enemy.Def.Reward)
			popup(tower.OwnerId, position + Vector3.new(0, 3, 0), ("+%d 🪙"):format(enemy.Def.Reward))
		end
	else
		enemy.Fill.Size = UDim2.fromScale(math.max(enemy.Health / enemy.MaxHealth, 0), 1)
	end
end

local function clearEnemies()
	for _, enemy in state.Enemies do
		if not enemy.Dead then
			enemy.Dead = true
			enemy.Model:Destroy()
		end
	end
	table.clear(state.Enemies)
end

---------------------------------------------------------------------------
-- Towers
---------------------------------------------------------------------------

local function towerLabelText(tower): string
	local def = Units.List[tower.UnitId]
	return ("%s %s"):format(def.Name, string.rep("★", tower.Level + 1))
end

local function addSparkles(part: BasePart, color: Color3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new(0.3, 0)
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Rate = 14
	emitter.Speed = NumberRange.new(2, 4)
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Parent = part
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
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		for key, value in props do
			p[key] = value
		end
		p.Parent = model
		return p
	end

	-- Wooden pedestal with a glowing rarity ring.
	local pedestal = piece({
		Name = "Pedestal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 4.4, 4.4),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.WoodPlanks,
	})
	piece({
		Name = "RarityRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, 4.7, 4.7),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = rarityColor,
		Material = Enum.Material.Neon,
	})
	model.PrimaryPart = pedestal

	if def.Attack == "Buff" then
		-- Faint aura showing who gets boosted.
		piece({
			Name = "BuffAura",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.1, def.Range * 2, def.Range * 2),
			CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rarityColor,
			Material = Enum.Material.Neon,
			Transparency = 0.85,
			CanQuery = false,
			CastShadow = false,
		})
	end

	-- Face the start of the path by default.
	local facing = CFrame.lookAt(pos + Vector3.new(0, 0.5, 0), Vector3.new(waypoints[1].X, pos.Y + 0.5, waypoints[1].Z))
	local character = CharacterModels.build(def.Look, facing, { Weld = true, CanQuery = true })
	character.Parent = model
	local root = character.PrimaryPart

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(170, 26)
	gui.StudsOffset = Vector3.new(0, 5.2 * (def.Look.Scale or 1), 0)
	gui.MaxDistance = 120
	gui.Parent = root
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
	tower.Root = root
	tower.Label = label
end

local function faceTarget(tower, target: Vector3)
	local root = tower.Root
	if root then
		local p = root.Position
		root.CFrame = CFrame.lookAt(p, Vector3.new(target.X, p.Y, target.Z))
	end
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
	local muzzle = tower.Position + Vector3.new(0, 2.5, 0)
	local color = def.Color
	local targetPos = target.Part.Position

	faceTarget(tower, targetPos)

	if def.Attack == "Single" then
		beam(muzzle, targetPos, color, if def.Rarity == "Mythic" then 0.7 else 0.3)
		burst(targetPos, 1, color)
		damageEnemy(target, damage, tower)
	elseif def.Attack == "Splash" then
		beam(muzzle, targetPos, Color3.fromRGB(40, 40, 40), 0.6)
		explosion(targetPos, stats.Splash * 0.6)
		ring(targetPos, stats.Splash, Color3.fromRGB(255, 150, 50))
		for _, enemy in enemiesNear(targetPos, stats.Splash) do
			damageEnemy(enemy, damage, tower)
		end
	elseif def.Attack == "Slow" then
		beam(muzzle, targetPos, Color3.fromRGB(170, 230, 255), 0.4)
		ring(targetPos, stats.Splash, Color3.fromRGB(170, 230, 255), Enum.Material.Ice)
		burst(targetPos, stats.Splash * 0.5, Color3.fromRGB(200, 240, 255))
		for _, enemy in enemiesNear(targetPos, stats.Splash) do
			enemy.SlowUntil = now + stats.SlowTime
			enemy.SlowFactor = math.min(enemy.SlowFactor, 1 - stats.Slow)
			damageEnemy(enemy, damage, tower)
		end
	elseif def.Attack == "Chain" then
		local boltColor = def.Look.Accent or color
		local hit = { [target] = true }
		local current = target
		local from = muzzle + Vector3.new(0, 3, 0)
		for _ = 0, stats.Chains do
			local to = current.Part.Position
			lightning(from, to, boltColor)
			burst(to, 0.8, boltColor)
			from = to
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
				explosion(enemy.Part.Position, 4)
				enemy.Model:Destroy()
				state.BaseHealth = math.max(state.BaseHealth - enemy.Def.BaseDamage, 0)
				broadcast()
				if state.BaseHealth <= 0 then
					endMatch(false)
					return
				end
			else
				local position, direction = pathPosition(enemy.Distance)
				-- Bobbing waddle as they march.
				local phase = enemy.Distance * 1.3
				local bob = math.abs(math.sin(phase)) * 0.35 * enemy.Scale
				local sway = math.sin(phase) * 0.08
				enemy.Part.CFrame = CFrame.lookAt(position, position + direction)
					* CFrame.new(0, 2.5 * enemy.Scale + bob, 0)
					* CFrame.Angles(0, 0, sway)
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
	if PathUtil.isBlocked(map, snapped) then
		return { ok = false, message = "Something's in the way there." }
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
	ring(snapped + Vector3.new(0, 0.5, 0), 4, Rarities.Info[def.Rarity].Color)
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
	ring(tower.Position + Vector3.new(0, 0.5, 0), 4, Color3.fromRGB(255, 220, 80))
	if not Units.upgradeCost(tower.UnitId, tower.Level) and tower.Root then
		addSparkles(tower.Root, Color3.fromRGB(255, 220, 80))
	end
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
