--!strict
-- Loads, holds and saves each player's data. Everything that changes a player's
-- data calls PlayerData.changed afterwards so the client and leaderboard update.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Types = require(ReplicatedStorage.Shared.Types)
local Remotes = require(script.Parent.Remotes)

type State = Types.State

local STORE_NAME = "PlayerData_v1"

-- Without API access (an unpublished place, or Studio with it turned off) the
-- game still runs, it just doesn't save.
local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn(`[PlayerData] no DataStore, progress will not be saved: {result}`)
	end
end

local loaded: { [Player]: State } = {}

local function defaults(): State
	return {
		coins = Config.StartCoins,
		points = 0,
		owned = { [Config.StartRod] = true },
		rod = Config.StartRod,
		lure = "",
		zones = { Lake = true },
	}
end

-- Fills in anything missing from old saves and drops anything invalid.
local function reconcile(saved: any): State
	local data = defaults()
	if typeof(saved) ~= "table" then
		return data
	end
	if typeof(saved.coins) == "number" then
		data.coins = saved.coins
	end
	if typeof(saved.points) == "number" then
		data.points = saved.points
	end
	if typeof(saved.owned) == "table" then
		for id, has in saved.owned do
			if typeof(id) == "string" and has == true and Items.ById[id] then
				data.owned[id] = true
			end
		end
	end
	if typeof(saved.zones) == "table" then
		for id, has in saved.zones do
			if typeof(id) == "string" and has == true then
				data.zones[id] = true
			end
		end
	end
	if typeof(saved.rod) == "string" and data.owned[saved.rod] then
		data.rod = saved.rod
	end
	if typeof(saved.lure) == "string" and data.owned[saved.lure] then
		data.lure = saved.lure
	end
	return data
end

local function makeLeaderstats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local points = Instance.new("IntValue")
	points.Name = "Poäng"
	points.Parent = stats
	local coins = Instance.new("IntValue")
	coins.Name = "Mynt"
	coins.Parent = stats
	stats.Parent = player
end

local PlayerData = {}

function PlayerData.get(player: Player): State?
	return loaded[player]
end

function PlayerData.changed(player: Player)
	local data = loaded[player]
	if not data then
		return
	end
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Poäng") :: IntValue).Value = data.points;
		(stats:FindFirstChild("Mynt") :: IntValue).Value = data.coins
	end
	Remotes.StateChanged:FireClient(player, data)
end

function PlayerData.save(player: Player)
	local data = loaded[player]
	if not data or not store then
		return
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(tostring(player.UserId), data)
	end)
	if not ok then
		warn(`[PlayerData] could not save {player.Name}: {err}`)
	end
end

local function onJoin(player: Player)
	local saved = nil
	if store then
		local ok, result = pcall(function()
			return (store :: DataStore):GetAsync(tostring(player.UserId))
		end)
		if ok then
			saved = result
		else
			warn(`[PlayerData] could not load {player.Name}: {result}`)
		end
	end
	if not player.Parent then
		return -- left while loading
	end
	loaded[player] = reconcile(saved)
	makeLeaderstats(player)
	PlayerData.changed(player)
end

local function onLeave(player: Player)
	PlayerData.save(player)
	loaded[player] = nil
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(onLeave)
	for _, player in Players:GetPlayers() do
		task.spawn(onJoin, player)
	end

	Remotes.GetState.OnServerInvoke = function(player: Player)
		return loaded[player]
	end

	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for player in loaded do
				task.spawn(PlayerData.save, player)
			end
		end
	end)

	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			PlayerData.save(player)
		end
	end)
end

return PlayerData
