--!strict
-- Rods and lures. Ids are what gets saved, so never rename one.
-- Rod: speed multiplies the bite wait (lower is faster), luck raises rare-fish odds.
-- Lure: luck adds to the rod's luck, value multiplies coins per fish.
export type Item = {
	id: string,
	name: string,
	kind: "Rod" | "Lure",
	rarity: string,
	speed: number,
	luck: number,
	value: number,
	inChest: boolean,
}

local list: { Item } = {
	-- Rods
	{
		id = "Bamboo",
		name = "Bambuspö",
		kind = "Rod",
		rarity = "Common",
		speed = 1,
		luck = 0,
		value = 1,
		inChest = false,
	},
	{
		id = "Willow",
		name = "Pilspö",
		kind = "Rod",
		rarity = "Common",
		speed = 0.9,
		luck = 0.05,
		value = 1,
		inChest = true,
	},
	{
		id = "Fiberglass",
		name = "Glasfiberspö",
		kind = "Rod",
		rarity = "Rare",
		speed = 0.8,
		luck = 0.15,
		value = 1,
		inChest = true,
	},
	{
		id = "Carbon",
		name = "Kolfiberspö",
		kind = "Rod",
		rarity = "Epic",
		speed = 0.65,
		luck = 0.3,
		value = 1,
		inChest = true,
	},
	{
		id = "Golden",
		name = "Guldspö",
		kind = "Rod",
		rarity = "Legendary",
		speed = 0.5,
		luck = 0.6,
		value = 1,
		inChest = true,
	},
	{
		id = "Dragon",
		name = "Drakspö",
		kind = "Rod",
		rarity = "Mythical",
		speed = 0.35,
		luck = 1.2,
		value = 1,
		inChest = true,
	},
	-- Lures
	{
		id = "Worm",
		name = "Mask",
		kind = "Lure",
		rarity = "Common",
		speed = 1,
		luck = 0.05,
		value = 1.1,
		inChest = true,
	},
	{
		id = "Spinner",
		name = "Spinnare",
		kind = "Lure",
		rarity = "Rare",
		speed = 1,
		luck = 0.1,
		value = 1.3,
		inChest = true,
	},
	{
		id = "Glow",
		name = "Lysbete",
		kind = "Lure",
		rarity = "Epic",
		speed = 1,
		luck = 0.25,
		value = 1.6,
		inChest = true,
	},
	{
		id = "Gold",
		name = "Guldbete",
		kind = "Lure",
		rarity = "Legendary",
		speed = 1,
		luck = 0.4,
		value = 2.2,
		inChest = true,
	},
	{
		id = "Star",
		name = "Stjärnbete",
		kind = "Lure",
		rarity = "Mythical",
		speed = 1,
		luck = 0.8,
		value = 3.5,
		inChest = true,
	},
}

local byId: { [string]: Item } = {}
for _, item in list do
	byId[item.id] = item
end

return {
	List = list,
	ById = byId,
}
