--!strict
-- Zones in unlock order. Each zone is an island; fish lists hold one or more fish per rarity.
export type Fish = {
	name: string,
	rarity: string,
	value: number,
}

export type Zone = {
	id: string,
	name: string,
	price: number,
	multiplier: number,
	-- Deepest water in metres; rarer fish live further down.
	depth: number,
	-- Island centre in the world. Zones sit far apart along X.
	position: Vector3,
	islandColor: Color3,
	fish: { Fish },
}

-- Half-size of the square area that counts as being in a zone. Each zone is
-- a lake closed in by mountains (World.luau), far enough apart that you
-- never see the next one.
local AREA_HALF_SIZE = 260
-- Radius of each round island. Fishing needs the bobber to land outside it, on water.
local ISLAND_RADIUS = 40

local list: { Zone } = {
	{
		id = "Lake",
		name = "Startsjön",
		price = 0,
		multiplier = 1,
		depth = 50,
		position = Vector3.new(0, 0, 0),
		islandColor = Color3.fromRGB(90, 170, 70),
		fish = {
			{ name = "Mört", rarity = "Common", value = 5 },
			{ name = "Abborre", rarity = "Common", value = 7 },
			{ name = "Gädda", rarity = "Rare", value = 20 },
			{ name = "Gös", rarity = "Epic", value = 60 },
			{ name = "Guldkarp", rarity = "Legendary", value = 200 },
			{ name = "Sjöodjuret", rarity = "Mythical", value = 1000 },
		},
	},
	{
		id = "Reef",
		name = "Korallrevet",
		price = 1000,
		multiplier = 3,
		depth = 150,
		position = Vector3.new(1000, 0, 0),
		islandColor = Color3.fromRGB(235, 215, 150),
		fish = {
			{ name = "Clownfisk", rarity = "Common", value = 5 },
			{ name = "Kirurgfisk", rarity = "Common", value = 7 },
			{ name = "Papegojfisk", rarity = "Rare", value = 20 },
			{ name = "Rocka", rarity = "Epic", value = 60 },
			{ name = "Svärdfisk", rarity = "Legendary", value = 200 },
			{ name = "Kristallval", rarity = "Mythical", value = 1000 },
		},
	},
	{
		id = "Volcano",
		name = "Vulkanlagunen",
		price = 10000,
		multiplier = 10,
		depth = 400,
		position = Vector3.new(2000, 0, 0),
		islandColor = Color3.fromRGB(60, 50, 50),
		fish = {
			{ name = "Askfisk", rarity = "Common", value = 5 },
			{ name = "Glödål", rarity = "Common", value = 7 },
			{ name = "Magmaabborre", rarity = "Rare", value = 20 },
			{ name = "Eldrocka", rarity = "Epic", value = 60 },
			{ name = "Fenixfisk", rarity = "Legendary", value = 200 },
			{ name = "Lavaleviatan", rarity = "Mythical", value = 1000 },
		},
	},
	{
		id = "Fjord",
		name = "Isfjorden",
		price = 100000,
		multiplier = 30,
		depth = 800,
		position = Vector3.new(3000, 0, 0),
		islandColor = Color3.fromRGB(225, 240, 250),
		fish = {
			{ name = "Sill", rarity = "Common", value = 5 },
			{ name = "Torsk", rarity = "Common", value = 7 },
			{ name = "Lax", rarity = "Rare", value = 20 },
			{ name = "Hälleflundra", rarity = "Epic", value = 60 },
			{ name = "Narval", rarity = "Legendary", value = 200 },
			{ name = "Frostkraken", rarity = "Mythical", value = 1000 },
		},
	},
	{
		id = "Abyss",
		name = "Avgrunden",
		price = 1000000,
		multiplier = 100,
		depth = 2000,
		position = Vector3.new(4000, 0, 0),
		islandColor = Color3.fromRGB(40, 30, 70),
		fish = {
			{ name = "Lyktfisk", rarity = "Common", value = 5 },
			{ name = "Huggormsfisk", rarity = "Common", value = 7 },
			{ name = "Blobfisk", rarity = "Rare", value = 20 },
			{ name = "Jättebläckfisk", rarity = "Epic", value = 60 },
			{ name = "Marulk", rarity = "Legendary", value = 200 },
			{ name = "Avgrundsormen", rarity = "Mythical", value = 1000 },
		},
	},
}

local byId: { [string]: Zone } = {}
for _, zone in list do
	byId[zone.id] = zone
end

-- The highest multiplier among the zones a player has unlocked.
local function bestMultiplier(unlocked: { [string]: boolean }): number
	local best = 1
	for _, zone in list do
		if unlocked[zone.id] and zone.multiplier > best then
			best = zone.multiplier
		end
	end
	return best
end

-- Which zone a world position is in, if any.
local function at(position: Vector3): Zone?
	for _, zone in list do
		local offset = position - zone.position
		if math.abs(offset.X) <= AREA_HALF_SIZE and math.abs(offset.Z) <= AREA_HALF_SIZE then
			return zone
		end
	end
	return nil
end

return {
	List = list,
	ById = byId,
	At = at,
	BestMultiplier = bestMultiplier,
	AreaHalfSize = AREA_HALF_SIZE,
	IslandRadius = ISLAND_RADIUS,
}
