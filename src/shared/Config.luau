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

	-- First catch of a fish species pays this many times its normal value on top.
	NewFishBonus = 5,
	-- Catches of this rarity tier or higher are announced to the whole server (3 = Legendary).
	AnnounceTier = 3,

	-- Coins for each day of a login streak; day 7 also gives a luck boost. Multiplied
	-- by the best unlocked zone's multiplier so it stays worth it later on.
	DailyRewards = { 200, 400, 700, 1000, 1500, 2500, 5000 },
	DailyBoostSeconds = 15 * 60,

	-- Three daily quests. Target and reward are multiplied by the best unlocked
	-- zone's multiplier for "coins" and reward only for the others.
	Quests = {
		{ kind = "catch", text = "Fånga %d fiskar", target = 25, reward = 500 },
		{ kind = "rare", text = "Fånga %d Rare-fiskar eller bättre", target = 5, reward = 1000 },
		{ kind = "coins", text = "Tjäna %d mynt", target = 3000, reward = 1500 },
	} :: { { kind: string, text: string, target: number, reward: number } },

	-- Extra coins per friend in the same server, up to FriendBonusMax friends.
	FriendBonusPerFriend = 0.1,
	FriendBonusMax = 3,

	-- Server event: everyone gets extra luck for a while, on a fixed rhythm.
	EventName = "Gyllene timmen",
	EventEverySeconds = 20 * 60,
	EventLengthSeconds = 3 * 60,
	EventLuck = 1,

	-- Luck added by the Turboost product and the day-7 daily reward.
	BoostLuck = 1,
	-- Luck added by the Lucky game pass.
	LuckyPassLuck = 0.5,
	-- Coin multiplier of the VIP game pass.
	VipCoinMultiplier = 2,

	LeaderboardRefreshSeconds = 120,
	AutosaveSeconds = 60,
}
