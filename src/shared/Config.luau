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

	ChestPrice = 0, -- TODO: back to 500 after testing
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
