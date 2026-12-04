--!strict
-- What a rod or lure actually does at a given upgrade level. Server and
-- client both use this, so the menus show exactly what fishing uses.
local Config = require(script.Parent.Config)
local Items = require(script.Parent.Items)
local Zones = require(script.Parent.Zones)

export type RodStats = { speed: number, luck: number, depth: number, power: number }
export type LureStats = { luck: number, value: number }

local Stats = {}

function Stats.rod(id: string, level: number): RodStats
	local item = Items.ById[id] or Items.ById[Config.StartRod]
	local steps = level - 1
	return {
		speed = item.speed * 0.97 ^ steps,
		luck = item.luck + steps * 0.05,
		depth = math.floor(Config.RodDepth[item.rarity] * (1 + steps * Config.DepthPerLevel)),
		power = math.floor(Config.RodPower[item.rarity] * (1 + steps * Config.PowerPerLevel)),
	}
end

function Stats.lure(id: string, level: number): LureStats
	local item = Items.ById[id]
	if not item then
		return { luck = 0, value = 1 }
	end
	local steps = level - 1
	return { luck = item.luck + steps * 0.04, value = item.value * (1 + steps * 0.08) }
end

-- Coins for the next level, or nil at the top.
function Stats.upgradeCost(id: string, level: number): number?
	local item = Items.ById[id]
	if not item or level >= Config.MaxLevel then
		return nil
	end
	return math.floor(Config.UpgradeCost[item.rarity] * Config.UpgradeGrowth ^ (level - 1))
end

-- The shallowest depth (metres) a fish of this rarity tier lives at in a zone.
function Stats.fishDepth(zone: Zones.Zone, tier: number): number
	return math.floor(zone.depth * (Config.FishDepthShare[tier + 1] or 0))
end

return Stats
