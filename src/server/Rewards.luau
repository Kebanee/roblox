--!strict
-- Daily login rewards with a 7-day streak, and three daily quests.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Day = require(ReplicatedStorage.Shared.Day)
local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Boosts = require(script.Parent.Boosts)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

type State = Types.State
type ActionResult = Types.ActionResult

local Rewards = {}

-- Starts today's quests if the saved ones are from another day.
function Rewards.ensureQuests(data: State): boolean
	local today = Day.today()
	if data.quests.day == today then
		return false
	end
	local best = Zones.BestMultiplier(data.zones)
	local quests = { day = today, progress = {}, targets = {}, rewards = {}, claimed = {} }
	for i, quest in Config.Quests do
		quests.progress[i] = 0
		quests.targets[i] = if quest.kind == "coins" then quest.target * best else quest.target
		quests.rewards[i] = quest.reward * best
		quests.claimed[i] = false
	end
	data.quests = quests
	return true
end

-- Adds progress to every quest of this kind. The caller calls PlayerData.changed.
function Rewards.progress(data: State, kind: string, amount: number)
	Rewards.ensureQuests(data)
	for i, quest in Config.Quests do
		if quest.kind == kind then
			local target = data.quests.targets[i] or quest.target
			data.quests.progress[i] = math.min(target, (data.quests.progress[i] or 0) + amount)
		end
	end
end

local function claimDaily(player: Player): ActionResult
	local data = PlayerData.get(player)
	if not data then
		return { ok = false, reason = "Laddar fortfarande din data." }
	end
	local today = Day.today()
	if data.lastDaily >= today then
		return { ok = false, reason = "Du har redan hämtat dagens belöning." }
	end
	if data.lastDaily == today - 1 then
		data.streak = data.streak % #Config.DailyRewards + 1
	else
		data.streak = 1
	end
	data.lastDaily = today
	local coins = Config.DailyRewards[data.streak] * Zones.BestMultiplier(data.zones)
	data.coins += coins
	if data.streak == #Config.DailyRewards then
		Boosts.addBoost(data, Config.DailyBoostSeconds)
	end
	PlayerData.changed(player)
	return { ok = true, reason = `+{coins} mynt` }
end

local function claimQuest(player: Player, index: unknown): ActionResult
	local data = PlayerData.get(player)
	if not data or typeof(index) ~= "number" or not Config.Quests[index] then
		return { ok = false, reason = "Ogiltigt." }
	end
	Rewards.ensureQuests(data)
	local q = data.quests
	if q.claimed[index] then
		return { ok = false, reason = "Redan hämtad." }
	end
	if (q.progress[index] or 0) < (q.targets[index] or math.huge) then
		return { ok = false, reason = "Uppdraget är inte klart än." }
	end
	q.claimed[index] = true
	local reward = q.rewards[index] or 0
	data.coins += reward
	PlayerData.changed(player)
	return { ok = true, reason = `+{reward} mynt` }
end

function Rewards.start()
	Remotes.ClaimDaily.OnServerInvoke = claimDaily
	Remotes.ClaimQuest.OnServerInvoke = claimQuest
	PlayerData.onLoaded(function(player, data)
		if Rewards.ensureQuests(data) then
			PlayerData.changed(player)
		end
	end)
	-- Roll quests over at midnight UTC for players who stay online.
	task.spawn(function()
		while true do
			task.wait(Day.secondsLeft() + 2)
			for player, data in PlayerData.all() do
				Rewards.ensureQuests(data)
				PlayerData.changed(player)
			end
		end
	end)
end

return Rewards
