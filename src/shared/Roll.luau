--!strict
-- Weighted random picks. Shared so the client can fill the chest strip with
-- the same odds the server uses; only the server's pick counts.
local Rarity = require(script.Parent.Rarity)

local Roll = {}

-- Picks a key from { key = weight }. Weights need not add up to anything.
function Roll.weighted(weights: { [string]: number }, rng: Random): string
	local total = 0
	for _, w in weights do
		total += w
	end
	local r = rng:NextNumber() * total
	-- Walk in a fixed order so the same roll always gives the same key.
	local fallback = ""
	for _, tier in Rarity.Order do
		local w = weights[tier.name]
		if w then
			fallback = tier.name
			if r < w then
				return tier.name
			end
			r -= w
		end
	end
	return fallback
end

-- Rarity weights for fish, shifted toward rarer tiers by luck.
-- Base chances: 60 / 25 / 10 / 4 / 1 percent.
local BASE_FISH = { Common = 60, Rare = 25, Epic = 10, Legendary = 4, Mythical = 1 }

function Roll.fishWeights(luck: number): { [string]: number }
	local weights = {}
	for _, tier in Rarity.Order do
		weights[tier.name] = BASE_FISH[tier.name] * (1 + luck) ^ tier.tier
	end
	return weights
end

-- A random element of a list.
function Roll.pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

return Roll
