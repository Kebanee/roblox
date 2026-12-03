--!strict
-- Values both server and client read. Tune the game here.
return {
	GameName = "Fiskeön",

	StartCoins = 0,
	StartRod = "Bamboo",

	-- Seconds before a fish bites, before the rod's speed multiplier.
	BiteTimeMin = 3,
	BiteTimeMax = 6,
	-- How far in front of the player the bobber lands.
	CastDistance = 14,
	-- Random size multiplier on each fish's value.
	SizeMin = 0.8,
	SizeMax = 1.5,

	-- Seconds you have to click after the fish bites.
	HookWindow = 1.2,

	-- One chest per item kind. Ids are sent by the client, so never rename one.
	-- TODO: prices back to 500 / 400 after testing.
	Chests = {
		{ id = "Rod", name = "Spökista", kind = "Rod", price = 0 },
		{ id = "Lure", name = "Betekista", kind = "Lure", price = 0 },
	} :: { { id: string, name: string, kind: string, price: number } },
	-- Chance per rarity (in percent) when opening a chest. Must add up to 100.
	ChestOdds = {
		Common = 60,
		Rare = 25,
		Epic = 10,
		Legendary = 4,
		Mythical = 1,
	} :: { [string]: number },
	-- Coins back for an item you already own.
	DuplicateRefund = {
		Common = 100,
		Rare = 250,
		Epic = 750,
		Legendary = 2500,
		Mythical = 10000,
	} :: { [string]: number },

	AutosaveSeconds = 60,
}
