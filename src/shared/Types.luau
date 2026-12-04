--!strict
-- Shapes shared by server and client.

-- A player's data. Everything except the session fields is saved.
export type State = {
	coins: number,
	points: number,
	owned: { [string]: boolean },
	rod: string,
	lure: string, -- "" when no lure is equipped
	zones: { [string]: boolean },
	-- Fish caught per species, keyed "<zoneId>/<fish name>".
	index: { [string]: number },
	streak: number,
	lastDaily: number, -- day number (days since 1970, UTC) of the last claim
	quests: {
		day: number,
		progress: { number },
		targets: { number },
		rewards: { number },
		claimed: { boolean },
	},
	boostUntil: number, -- unix time when the luck boost ends
	receipts: { string }, -- recent Robux purchase ids, so none is granted twice
	tutorialDone: boolean,
	rebirths: number,
	codes: { [string]: boolean }, -- redeemed codes
	funnel: number, -- highest onboarding step logged to analytics

	-- Session fields, not saved.
	passes: { [string]: boolean },
	friends: number,
}

export type CastResult = {
	ok: boolean,
	reason: string?,
	-- Where the bobber lands.
	target: Vector3?,
}

export type CatchResult = {
	ok: boolean,
	reason: string?,
	fish: string?,
	rarity: string?,
	coins: number?,
	size: number?,
	newFish: boolean?,
	bonus: number?,
	-- Set when the hook worked and the reeling minigame should start.
	reel: { tier: number, zone: number }?,
}

export type ChestResult = {
	ok: boolean,
	reason: string?,
	itemId: string?,
	duplicate: boolean?,
	refund: number?,
}

export type ActionResult = {
	ok: boolean,
	reason: string?,
}

return {}
