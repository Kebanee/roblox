--!strict
-- Chest opening, equipping, unlocking zones and travelling between them.
-- Every request is checked here; the client's word is never trusted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Fishing = require(script.Parent.Fishing)
local PlayerData = require(script.Parent.PlayerData)
local Progression = require(script.Parent.Progression)
local Remotes = require(script.Parent.Remotes)
local World = require(script.Parent.World)

type ChestResult = Types.ChestResult
type ActionResult = Types.ActionResult

local rng = Random.new()
local opening: { [Player]: boolean } = {}

local function findChest(chestId: unknown)
	for _, chest in Config.Chests do
		if chest.id == chestId then
			return chest
		end
	end
	return nil
end

local function openChest(player: Player, chestId: unknown): ChestResult
	local data = PlayerData.get(player)
	local chest = findChest(chestId)
	if not data or not chest then
		return { ok = false, reason = "Ogiltig kista." }
	end
	if opening[player] then
		return { ok = false, reason = "Vänta lite." }
	end
	if data.coins < chest.price then
		return { ok = false, reason = `Du behöver {chest.price} mynt.` }
	end

	opening[player] = true
	data.coins -= chest.price

	local rarity = Roll.weighted(Config.ChestOdds, rng)
	local candidates = {}
	for _, item in Items.List do
		if item.inChest and item.kind == chest.kind and item.rarity == rarity then
			table.insert(candidates, item)
		end
	end
	local item = Roll.pick(candidates, rng)

	local duplicate = data.owned[item.id] == true
	local refund = 0
	if duplicate then
		refund = Config.DuplicateRefund[item.rarity] or 0
		data.coins += refund
	else
		data.owned[item.id] = true
	end
	PlayerData.changed(player)

	-- Short cooldown so the roll animation can't be spammed.
	task.delay(1, function()
		opening[player] = nil
	end)

	Progression.step(player, data, "FirstChest")
	return { ok = true, itemId = item.id, duplicate = duplicate, refund = refund }
end

local function equip(player: Player, itemId: unknown): ActionResult
	local data = PlayerData.get(player)
	if not data or typeof(itemId) ~= "string" then
		return { ok = false, reason = "Ogiltigt." }
	end
	local item = Items.ById[itemId]
	if not item or not data.owned[itemId] then
		return { ok = false, reason = "Du äger inte den." }
	end
	if item.kind == "Rod" then
		data.rod = itemId
	else
		data.lure = itemId
	end
	PlayerData.changed(player)
	if item.kind == "Rod" then
		Fishing.refreshRod(player)
	end
	return { ok = true }
end

local function upgrade(player: Player, itemId: unknown): ActionResult
	local data = PlayerData.get(player)
	if not data or typeof(itemId) ~= "string" or not data.owned[itemId] then
		return { ok = false, reason = "Du äger inte den." }
	end
	local level = data.levels[itemId] or 1
	local cost = Stats.upgradeCost(itemId, level)
	if not cost then
		return { ok = false, reason = "Redan på högsta nivån." }
	end
	if data.coins < cost then
		return { ok = false, reason = `Du behöver {cost} mynt.` }
	end
	data.coins -= cost
	data.levels[itemId] = level + 1
	PlayerData.changed(player)
	return { ok = true, reason = `Nivå {level + 1}!` }
end

local function unlockZone(player: Player, zoneId: unknown): ActionResult
	local data = PlayerData.get(player)
	if not data or typeof(zoneId) ~= "string" then
		return { ok = false, reason = "Ogiltigt." }
	end
	local zone = Zones.ById[zoneId]
	if not zone then
		return { ok = false, reason = "Okänd zon." }
	end
	if data.zones[zoneId] then
		return { ok = false, reason = "Redan upplåst." }
	end
	if data.coins < zone.price then
		return { ok = false, reason = `Du behöver {zone.price} mynt.` }
	end
	data.coins -= zone.price
	data.zones[zoneId] = true
	PlayerData.changed(player)
	Progression.step(player, data, "FirstZone")
	local all = true
	for _, z in Zones.List do
		all = all and data.zones[z.id] == true
	end
	if all then
		Progression.badge(player, "AllZones")
	end
	return { ok = true }
end

local function travel(player: Player, zoneId: unknown): ActionResult
	local data = PlayerData.get(player)
	if not data or typeof(zoneId) ~= "string" or not data.zones[zoneId] then
		return { ok = false, reason = "Zonen är inte upplåst." }
	end
	local arrival = World.arrival(zoneId)
	local character = player.Character
	if not arrival or not character then
		return { ok = false, reason = "Kan inte resa just nu." }
	end
	character:PivotTo(CFrame.new(arrival))
	return { ok = true }
end

local Shop = {}

function Shop.start()
	Remotes.OpenChest.OnServerInvoke = openChest
	Remotes.Equip.OnServerInvoke = equip
	Remotes.Upgrade.OnServerInvoke = upgrade
	Remotes.UnlockZone.OnServerInvoke = unlockZone
	Remotes.Travel.OnServerInvoke = travel
end

return Shop
