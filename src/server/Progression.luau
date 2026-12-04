--!strict
-- Rebirths, launch codes, badges and the onboarding funnel that shows in
-- Creator Hub → Analytics, so you can see where new players stop.
local AnalyticsService = game:GetService("AnalyticsService")
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Boosts = require(script.Parent.Boosts)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local World = require(script.Parent.World)

type State = Types.State
type ActionResult = Types.ActionResult

-- Onboarding steps, in the order a new player should reach them.
local STEPS = {
	Joined = { 1, "Gick med" },
	FirstCast = { 2, "Första kastet" },
	FirstCatch = { 3, "Första fångsten" },
	FirstChest = { 4, "Första kistan" },
	FirstZone = { 5, "Första nya zonen" },
}

local Progression = {}

-- Logs an onboarding step once per player.
function Progression.step(player: Player, data: State, key: string)
	local step = STEPS[key]
	if not step or data.funnel >= step[1] then
		return
	end
	data.funnel = step[1]
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step[1], step[2])
	end)
end

function Progression.badge(player: Player, key: string)
	local id = Config.Badges[key]
	if not id or id == 0 then
		return
	end
	task.spawn(function()
		pcall(function()
			if not BadgeService:UserHasBadgeAsync(player.UserId, id) then
				BadgeService:AwardBadge(player.UserId, id)
			end
		end)
	end)
end

local function rebirth(player: Player): ActionResult
	local data = PlayerData.get(player)
	if not data then
		return { ok = false, reason = "Laddar fortfarande din data." }
	end
	local needed = Zones.ById[Config.RebirthNeedsZone]
	if not data.zones[Config.RebirthNeedsZone] then
		return { ok = false, reason = `Lås upp {needed.name} först.` }
	end
	if data.coins < Config.RebirthPrice then
		return { ok = false, reason = `Du behöver {Config.RebirthPrice} mynt.` }
	end
	data.rebirths += 1
	data.coins = Config.StartCoins
	data.zones = { Lake = true }
	PlayerData.changed(player)
	local character = player.Character
	local arrival = World.arrival("Lake")
	if character and arrival then
		character:PivotTo(CFrame.new(arrival))
	end
	Progression.badge(player, "Rebirth")
	Remotes.Announce:FireAllClients(`{player.DisplayName} återföddes för {data.rebirths}:e gången!`, "Mythical")
	return { ok = true, reason = `Återfödd! +{math.round(Config.RebirthCoinBonus * 100)} % mynt för alltid.` }
end

local function redeem(player: Player, raw: unknown): ActionResult
	local data = PlayerData.get(player)
	if not data or typeof(raw) ~= "string" or #raw > 30 then
		return { ok = false, reason = "Ogiltig kod." }
	end
	local code = string.upper((raw:gsub("%s", "")))
	local reward = Config.Codes[code]
	if not reward then
		return { ok = false, reason = "Koden finns inte." }
	end
	if data.codes[code] then
		return { ok = false, reason = "Du har redan använt koden." }
	end
	data.codes[code] = true
	local parts = {}
	if reward.coins then
		local coins = reward.coins * Zones.BestMultiplier(data.zones)
		data.coins += coins
		table.insert(parts, `+{coins} mynt`)
	end
	if reward.boostSeconds then
		Boosts.addBoost(data, reward.boostSeconds)
		table.insert(parts, `turboost i {reward.boostSeconds // 60} min`)
	end
	PlayerData.changed(player)
	return { ok = true, reason = table.concat(parts, " och ") }
end

function Progression.start()
	Remotes.Rebirth.OnServerInvoke = rebirth
	Remotes.RedeemCode.OnServerInvoke = redeem
	PlayerData.onLoaded(function(player, data)
		Progression.step(player, data, "Joined")
		Progression.badge(player, "Welcome")
	end)
end

return Progression
