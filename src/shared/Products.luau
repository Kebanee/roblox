--!strict
-- Everything sold for Robux. Create each pass and product in the Creator Hub
-- (Monetization), then paste its id here. An id of 0 means "not set up yet":
-- the shop shows it greyed out and nothing can be bought.
--
-- Chests are deliberately not sold for Robux: paid random items need published
-- odds and are banned in some countries.
export type Pass = {
	key: string,
	id: number,
	name: string,
	description: string,
}

export type Product = {
	key: string,
	id: number,
	name: string,
	description: string,
	-- Coins granted, times the best unlocked zone's multiplier.
	coins: number?,
	-- Seconds of luck boost granted.
	boostSeconds: number?,
}

local passes: { Pass } = {
	{ key = "VIP", id = 0, name = "VIP", description = "2× mynt på allt du fångar. För alltid." },
	{
		key = "AutoFish",
		id = 0,
		name = "Autofiske",
		description = "Kroken sätts av sig själv och spöet kastar om. För alltid.",
	},
	{ key = "Lucky", id = 0, name = "Turpass", description = "+50 % tur på varje kast. För alltid." },
}

local products: { Product } = {
	{ key = "Coins1", id = 0, name = "Liten myntpåse", description = "1 000 mynt × din bästa zon", coins = 1000 },
	{ key = "Coins2", id = 0, name = "Myntsäck", description = "7 500 mynt × din bästa zon", coins = 7500 },
	{
		key = "Coins3",
		id = 0,
		name = "Skattkista med mynt",
		description = "40 000 mynt × din bästa zon",
		coins = 40000,
	},
	{ key = "Luck15", id = 0, name = "Turboost", description = "Dubbel tur i 15 minuter", boostSeconds = 15 * 60 },
}

local passByKey: { [string]: Pass } = {}
for _, pass in passes do
	passByKey[pass.key] = pass
end

local productById: { [number]: Product } = {}
for _, product in products do
	if product.id ~= 0 then
		productById[product.id] = product
	end
end

return {
	Passes = passes,
	PassByKey = passByKey,
	Products = products,
	ProductById = productById,
}
