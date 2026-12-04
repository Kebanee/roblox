--!strict
-- Values both server and client read. Tune the game here.
return {
	GameName = "Fiskeön",

	StartCoins = 0,
	StartRod = "Bamboo",

	-- How far in front of the player the bobber lands.
	CastDistance = 14,
	-- Random size multiplier on each fish's value.
	SizeMin = 0.8,
	SizeMax = 1.5,

	-- Underwater view after the lure sinks: this many fish swim by, and you
	-- have SchoolSeconds to steer the lure onto one. A boss adds one more.
	SchoolSize = 5,
	SchoolSeconds = 12,
	-- Fish of this rarity tier or rarer must be reeled in after the hook (2 = Epic).
	ReelFromTier = 2,

	-- Reeling minigame after the hook. Bar positions are fractions of the bar.
	ReelStartProgress = 0.3,
	ReelGainPerSecond = 0.35, -- while the fish is inside your zone
	ReelLossPerSecond = 0.22, -- while it is outside
	ReelFishSpeed = 0.3, -- plus ReelFishSpeedPerTier for each rarity tier
	ReelFishSpeedPerTier = 0.14,
	ReelZoneBase = 0.24, -- plus up to ReelZoneFromRod for the fastest rods
	ReelZoneFromRod = 0.2,
	-- The server rejects reels shorter or longer than this (seconds).
	ReelMinSeconds = 1.5,
	ReelMaxSeconds = 40,

	-- One chest per item kind. Ids are sent by the client, so never rename one.
	Chests = {
		{ id = "Rod", name = "Spökista", kind = "Rod", price = 500 },
		{ id = "Lure", name = "Betekista", kind = "Lure", price = 400 },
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

	-- Rebirth: start over from Startsjön with more coins forever.
	RebirthNeedsZone = "Abyss",
	RebirthPrice = 5000000,
	RebirthCoinBonus = 0.5, -- per rebirth, added to the coin multiplier

	-- Launch codes. Codes are matched in upper case. Coins are multiplied by
	-- the best unlocked zone's multiplier. Remove a code to retire it.
	Codes = {
		LANSERING = { coins = 1000 },
		FISKEON = { coins = 500, boostSeconds = 10 * 60 },
	} :: { [string]: { coins: number?, boostSeconds: number? } },

	-- Badge ids from the Creator Hub (Associated items → Badges). 0 = not set up.
	Badges = {
		Welcome = 0,
		FirstMythical = 0,
		AllZones = 0,
		Rebirth = 0,
		BossSlayer = 0,
	} :: { [string]: number },

	-- Upgrades: every rod and lure goes from level 1 to MaxLevel. The cost of
	-- the next level is UpgradeCost[rarity] × UpgradeGrowth^(level - 1).
	MaxLevel = 10,
	UpgradeCost = { Common = 150, Rare = 500, Epic = 1800, Legendary = 7000, Mythical = 25000 } :: { [string]: number },
	UpgradeGrowth = 1.7,

	-- Depth: how far down a rod's line reaches (metres) at level 1, and how
	-- much more each level adds (as a share of the base).
	RodDepth = { Common = 30, Rare = 70, Epic = 150, Legendary = 300, Mythical = 600 } :: { [string]: number },
	DepthPerLevel = 0.25,
	-- Each rarity tier only lives below this share of the zone's depth.
	FishDepthShare = { 0, 0.2, 0.4, 0.65, 0.85 },
	-- Seconds the line takes to sink, on top of the bite wait, at full depth.
	SinkSeconds = 2.5,

	-- Boss damage per successful reel at level 1, and the gain per level.
	RodPower = { Common = 10, Rare = 20, Epic = 40, Legendary = 80, Mythical = 160 } :: { [string]: number },
	PowerPerLevel = 0.2,

	-- Boss fish: one per zone, appearing in turn. Everyone who lands a hit
	-- gets the reward when it is beaten.
	BossEverySeconds = 6 * 60,
	BossLifetimeSeconds = 4 * 60,
	Bosses = {
		Lake = { name = "Jättegäddan", hp = 150, reward = 3000 },
		Reef = { name = "Hammarhajen", hp = 600, reward = 15000 },
		Volcano = { name = "Magmavalen", hp = 2000, reward = 80000 },
		Fjord = { name = "Isleviatanen", hp = 6000, reward = 400000 },
		Abyss = { name = "Avgrundens öga", hp = 20000, reward = 2500000 },
	} :: { [string]: { name: string, hp: number, reward: number } },

	-- Sound ids from the Creator Store (Toolbox → Audio). 0 = use the sound
	-- that ships with Roblox, or nothing for music. Music plays per zone.
	Sounds = {
		Click = 0,
		Coin = 0,
		Fanfare = 0,
		Music = { Lake = 0, Reef = 0, Volcano = 0, Fjord = 0, Abyss = 0 } :: { [string]: number },
	},

	LeaderboardRefreshSeconds = 120,
	AutosaveSeconds = 60,
}
