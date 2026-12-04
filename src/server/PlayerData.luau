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
local MAX_RECEIPTS = 50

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
local loadedCallbacks: { (Player, State) -> () } = {}

local function defaults(): State
	return {
		coins = Config.StartCoins,
		points = 0,
		owned = { [Config.StartRod] = true },
		rod = Config.StartRod,
		lure = "",
		zones = { Lake = true },
		index = {},
		streak = 0,
		lastDaily = 0,
		quests = { day = 0, progress = {}, targets = {}, rewards = {}, claimed = {} },
		boostUntil = 0,
		receipts = {},
		tutorialDone = false,
		rebirths = 0,
		levels = {},
		bosses = {},
		codes = {},
		funnel = 0,
		passes = {},
		friends = 0,
	}
end

local function number(value: any, fallback: number): number
	return if typeof(value) == "number" and value == value then value else fallback
end

-- Fills in anything missing from old saves and drops anything invalid.
local function reconcile(saved: any): State
	local data = defaults()
	if typeof(saved) ~= "table" then
		return data
	end
	data.coins = number(saved.coins, data.coins)
	data.points = number(saved.points, data.points)
	data.streak = number(saved.streak, 0)
	data.lastDaily = number(saved.lastDaily, 0)
	data.boostUntil = number(saved.boostUntil, 0)
	data.tutorialDone = saved.tutorialDone == true
	data.rebirths = number(saved.rebirths, 0)
	data.funnel = number(saved.funnel, 0)
	for _, field in { "levels", "bosses" } do
		local source = saved[field]
		if typeof(source) == "table" then
			local target = (data :: any)[field]
			for key, value in source do
				if typeof(key) == "string" and typeof(value) == "number" then
					target[key] = value
				end
			end
		end
	end
	if typeof(saved.codes) == "table" then
		for code, used in saved.codes do
			if typeof(code) == "string" and used == true then
				data.codes[code] = true
			end
		end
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
	if typeof(saved.index) == "table" then
		for key, count in saved.index do
			if typeof(key) == "string" and typeof(count) == "number" then
				data.index[key] = count
			end
		end
	end
	if typeof(saved.quests) == "table" and typeof(saved.quests.day) == "number" then
		local q = saved.quests
		data.quests = {
			day = q.day,
			progress = if typeof(q.progress) == "table" then q.progress else {},
			targets = if typeof(q.targets) == "table" then q.targets else {},
			rewards = if typeof(q.rewards) == "table" then q.rewards else {},
			claimed = if typeof(q.claimed) == "table" then q.claimed else {},
		}
	end
	if typeof(saved.receipts) == "table" then
		for _, id in saved.receipts do
			if typeof(id) == "string" then
				table.insert(data.receipts, id)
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

-- The saved part of the data: everything but the session fields.
local function toSave(data: State): { [string]: any }
	local copy: { [string]: any } = {}
	for key, value in data :: any do
		if key ~= "passes" and key ~= "friends" then
			copy[key] = value
		end
	end
	return copy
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

function PlayerData.all(): { [Player]: State }
	return loaded
end

-- Runs fn for every player whose data loads from now on.
function PlayerData.onLoaded(fn: (Player, State) -> ())
	table.insert(loadedCallbacks, fn)
	for player, data in loaded do
		task.spawn(fn, player, data)
	end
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

-- Remembers a Robux purchase id; returns false if it was already granted.
function PlayerData.addReceipt(data: State, purchaseId: string): boolean
	if table.find(data.receipts, purchaseId) then
		return false
	end
	table.insert(data.receipts, purchaseId)
	while #data.receipts > MAX_RECEIPTS do
		table.remove(data.receipts, 1)
	end
	return true
end

-- Saves now. Returns true if the data is safely stored (or there is no store).
function PlayerData.save(player: Player): boolean
	local data = loaded[player]
	if not data or not store then
		return store == nil
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(tostring(player.UserId), toSave(data))
	end)
	if not ok then
		warn(`[PlayerData] could not save {player.Name}: {err}`)
	end
	return ok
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
	local data = reconcile(saved)
	loaded[player] = data
	makeLeaderstats(player)
	for _, fn in loadedCallbacks do
		task.spawn(fn, player, data)
	end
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
		local pending = 0
		for _, player in Players:GetPlayers() do
			pending += 1
			task.spawn(function()
				PlayerData.save(player)
				pending -= 1
			end)
		end
		while pending > 0 do
			task.wait()
		end
	end)
end

return PlayerData
