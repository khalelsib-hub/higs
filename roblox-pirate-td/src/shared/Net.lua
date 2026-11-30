-- Creates (server) or finds (client) every RemoteEvent / RemoteFunction the game uses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local DEFINITIONS: { [string]: string } = {
	-- server -> client
	DataUpdate = "RemoteEvent",
	MatchUpdate = "RemoteEvent",
	Notify = "RemoteEvent",
	Popup = "RemoteEvent",
	-- client -> server
	StartGame = "RemoteEvent",
	RequestState = "RemoteFunction",
	Summon = "RemoteFunction",
	GetOdds = "RemoteFunction",
	Equip = "RemoteFunction",
	SellUnit = "RemoteFunction",
	PlaceTower = "RemoteFunction",
	UpgradeTower = "RemoteFunction",
	SellTower = "RemoteFunction",
}

local folder: Folder? = nil

local function getFolder(): Folder
	if folder then
		return folder
	end
	if RunService:IsServer() then
		local f = ReplicatedStorage:FindFirstChild("Remotes") :: Folder?
		if not f then
			local created = Instance.new("Folder")
			created.Name = "Remotes"
			f = created
		end
		assert(f)
		for name, className in DEFINITIONS do
			if not f:FindFirstChild(name) then
				local remote = Instance.new(className)
				remote.Name = name
				remote.Parent = f
			end
		end
		f.Parent = ReplicatedStorage
		folder = f
	else
		folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	end
	return folder :: Folder
end

function Net.init()
	getFolder()
end

function Net.event(name: string): RemoteEvent
	return getFolder():WaitForChild(name) :: RemoteEvent
end

function Net.func(name: string): RemoteFunction
	return getFolder():WaitForChild(name) :: RemoteFunction
end

return Net
