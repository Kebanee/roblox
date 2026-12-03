--!strict
-- What the server sends the client about a player. Kept small and plain.
export type State = {
	coins: number,
	points: number,
	owned: { [string]: boolean },
	rod: string,
	lure: string, -- "" when no lure is equipped
	zones: { [string]: boolean },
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
