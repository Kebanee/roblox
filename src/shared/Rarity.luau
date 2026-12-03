--!strict
-- The five rarity tiers, lowest first. Tier 0 is Common.
export type Tier = {
	name: string,
	label: string,
	color: Color3,
	tier: number,
}

local order: { Tier } = {
	{ name = "Common", label = "Common", color = Color3.fromRGB(76, 200, 90), tier = 0 },
	{ name = "Rare", label = "Rare", color = Color3.fromRGB(60, 130, 255), tier = 1 },
	{ name = "Epic", label = "Epic", color = Color3.fromRGB(170, 80, 240), tier = 2 },
	{ name = "Legendary", label = "Legendary", color = Color3.fromRGB(255, 170, 30), tier = 3 },
	{ name = "Mythical", label = "Mythical", color = Color3.fromRGB(235, 40, 50), tier = 4 },
}

local byName: { [string]: Tier } = {}
for _, t in order do
	byName[t.name] = t
end

return {
	Order = order,
	ByName = byName,
}
