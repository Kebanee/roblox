--!strict
-- Gives every character a rod and runs a cast from click to catch.
-- Flow: Cast (the lure sinks, the server rolls a school of fish and sends
-- their rarities) -> the player steers the lure onto one of them in the
-- underwater view -> Hook(index) -> common fish land at once, rarer fish
-- and bosses are reeled in first. The server owns the school and all timing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local ItemModels = require(ReplicatedStorage.Shared.ItemModels)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Types = require(ReplicatedStorage.Shared.Types)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Boosts = require(script.Parent.Boosts)
local Bosses = require(script.Parent.Bosses)
local PlayerData = require(script.Parent.PlayerData)
local Progression = require(script.Parent.Progression)
local Remotes = require(script.Parent.Remotes)
local Rewards = require(script.Parent.Rewards)
local World = require(script.Parent.World)

type CastResult = Types.CastResult
type CatchResult = Types.CatchResult

local TOOL_NAME = "Fiskespö"
-- Extra seconds for messages to reach the server.
local LATENCY_GRACE = 0.6
-- Seconds the cast arc takes on the client before the lure starts sinking.
local CAST_ARC = 0.6
-- How long after the school appears Autofiske lands a fish.
local AUTO_HOOK_DELAY = 1.5

-- One fish in the school under the lure. Only the rarity (and whether it
-- is the boss) goes to the client; the species stays on the server.
type SchoolFish = { rarity: string, name: string, boss: boolean? }

type Cast = {
	token: number,
	bobber: Part,
	zone: Zones.Zone,
	luck: number,
	valueBonus: number,
	rodSpeed: number,
	depth: number, -- metres the line reaches
	power: number, -- boss damage per successful reel
	opensAt: number, -- os.clock() when the school reaches the lure
	school: { SchoolFish },
	-- Set once hooked.
	fishName: string?,
	rarity: string?,
	bossTarget: boolean?,
	reelStart: number?,
}

local rng = Random.new()
local casts: { [Player]: Cast } = {}
local nextToken = 0

local function endCast(player: Player, reason: string?)
	local active = casts[player]
	if not active then
		return
	end
	casts[player] = nil
	active.bobber:Destroy()
	if reason then
		Remotes.CastEnded:FireClient(player, reason)
	end
end

-- The rod tool looks like the player's equipped rod.
local function makeRod(player: Player): Tool
	local data = PlayerData.get(player)
	local rodId = if data then data.rod else Config.StartRod
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.CanBeDropped = false
	tool.ToolTip = "Klicka för att kasta, styr sedan betet till en fisk"
	tool:SetAttribute("Rod", rodId)
	local model = ItemModels.rod(rodId)
	for _, child in model:GetChildren() do
		child.Parent = tool
	end
	model:Destroy()
	-- Hold it at the grip, tip up and forward.
	tool.Grip = CFrame.new(0, 0, 2.4) * CFrame.Angles(math.rad(-30), 0, 0)
	tool.Unequipped:Connect(function()
		endCast(player, "Du lade undan spöet.")
	end)
	return tool
end

local function findRod(player: Player): Tool?
	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	local tool = (character and character:FindFirstChild(TOOL_NAME))
		or (backpack and backpack:FindFirstChild(TOOL_NAME))
	return if tool and tool:IsA("Tool") then tool else nil
end

local function giveRod(player: Player)
	local backpack = player:WaitForChild("Backpack")
	if findRod(player) then
		return
	end
	makeRod(player).Parent = backpack
end

local Fishing = {}

-- Swaps the rod tool for one that matches the equipped rod, keeping it in hand if it was.
function Fishing.refreshRod(player: Player)
	local data = PlayerData.get(player)
	local old = findRod(player)
	if not data or (old and old:GetAttribute("Rod") == data.rod) then
		return
	end
	local character = player.Character
	local wasHeld = old ~= nil and character ~= nil and old.Parent == character
	if old then
		old:Destroy()
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local tool = makeRod(player)
	tool.Parent = backpack
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if wasHeld and humanoid then
		humanoid:EquipTool(tool)
	end
end

-- The bobber and the line to the rod tip. Everyone sees them; the owner's
-- client animates the bobber locally.
local function makeBobber(player: Player, position: Vector3, tip: Attachment): Part
	local bobber = Instance.new("Part")
	bobber.Name = `Bobber_{player.UserId}`
	bobber.Shape = Enum.PartType.Ball
	bobber.Size = Vector3.new(0.8, 0.8, 0.8)
	bobber.Color = Color3.fromRGB(230, 40, 40)
	bobber.Material = Enum.Material.SmoothPlastic
	bobber.Anchored = true
	bobber.CanCollide = false
	bobber.CanQuery = false
	bobber.Position = position
	local attachment = Instance.new("Attachment")
	attachment.Name = "Line"
	attachment.Parent = bobber
	local line = Instance.new("Beam")
	line.Attachment0 = tip
	line.Attachment1 = attachment
	line.Width0 = 0.04
	line.Width1 = 0.04
	line.FaceCamera = true
	line.Color = ColorSequence.new(Color3.fromRGB(235, 235, 235))
	line.LightEmission = 0.3
	line.Parent = bobber
	bobber.Parent = Workspace
	return bobber
end

local land: (Player, Cast) -> CatchResult

local function fail(reason: string): CastResult
	return { ok = false, reason = reason }
end

-- Rolls a fish rarity, leaving out tiers that live deeper than the line reaches.
local function rollRarity(data: Types.State, zone: Zones.Zone, luck: number, depth: number): string
	local weights = Roll.fishWeights(Boosts.luck(data, luck))
	for _, tier in Rarity.Order do
		if tier.tier > 0 and Stats.fishDepth(zone, tier.tier) > depth then
			weights[tier.name] = nil
		end
	end
	return Roll.weighted(weights, rng)
end

-- Picks a species of the given rarity in a zone.
local function pickFish(zone: Zones.Zone, rarity: string): Zones.Fish
	local candidates = {}
	for _, fish in zone.fish do
		if fish.rarity == rarity then
			table.insert(candidates, fish)
		end
	end
	if #candidates == 0 then
		candidates = zone.fish
	end
	return Roll.pick(candidates, rng)
end

local function cast(player: Player): CastResult
	local data = PlayerData.get(player)
	if not data then
		return fail("Laddar fortfarande din data.")
	end
	if casts[player] then
		return fail("Du fiskar redan.")
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tool = character and character:FindFirstChild(TOOL_NAME)
	local tip = tool and tool:FindFirstChild("Tip", true) :: Attachment?
	if not root or not tip then
		return fail("Håll i spöet.")
	end

	local zone = Zones.At(root.Position)
	if not zone then
		return fail("Här finns inga fiskar.")
	end
	if not data.zones[zone.id] then
		return fail(`Lås upp {zone.name} först.`)
	end

	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		return fail("Titta mot vattnet.")
	end
	local target = root.Position + flat.Unit * Config.CastDistance
	target = Vector3.new(target.X, World.WaterLevel + 0.2, target.Z)
	local fromCenter = Vector3.new(target.X - zone.position.X, 0, target.Z - zone.position.Z).Magnitude
	if fromCenter <= Zones.IslandRadius + 1 then
		return fail("Gå närmare vattnet och titta ut mot det.")
	end

	local rod = Stats.rod(data.rod, data.levels[data.rod] or 1)
	local lure = Stats.lure(data.lure, data.levels[data.lure] or 1)
	local depth = math.min(rod.depth, zone.depth)
	local sinkSeconds = Config.SinkSeconds * depth / zone.depth
	local luck = rod.luck + lure.luck

	-- The school under the lure: rarer fish only show up as deep as the line reaches.
	local school: { SchoolFish } = {}
	for i = 1, Config.SchoolSize do
		local rarity = rollRarity(data, zone, luck, depth)
		school[i] = { rarity = rarity, name = pickFish(zone, rarity).name }
	end
	local bossName = Bosses.activeIn(zone.id)
	if bossName then
		table.insert(school, { rarity = "Mythical", name = bossName, boss = true })
	end

	nextToken += 1
	local token = nextToken
	local now = os.clock()
	casts[player] = {
		token = token,
		bobber = makeBobber(player, target, tip :: Attachment),
		zone = zone,
		luck = luck,
		valueBonus = lure.value,
		rodSpeed = rod.speed,
		depth = depth,
		power = rod.power,
		opensAt = now + CAST_ARC + sinkSeconds,
		school = school,
	}
	Progression.step(player, data, "FirstCast")

	local openIn = CAST_ARC + sinkSeconds
	if data.passes.AutoFish then
		task.delay(openIn + AUTO_HOOK_DELAY, function()
			local still = casts[player]
			if not still or still.token ~= token then
				return
			end
			local picks = {}
			for _, entry in still.school do
				if not entry.boss then
					table.insert(picks, entry)
				end
			end
			local entry = Roll.pick(picks, rng)
			still.rarity = entry.rarity
			still.fishName = entry.name
			endCast(player)
			Remotes.Caught:FireClient(player, land(player, still))
		end)
	else
		task.delay(openIn + Config.SchoolSeconds + LATENCY_GRACE, function()
			local still = casts[player]
			if still and still.token == token and not still.reelStart then
				endCast(player, "Fiskarna simmade iväg. Styr betet till en fisk!")
			end
		end)
	end

	local visible = {}
	for i, entry in school do
		visible[i] = { rarity = entry.rarity, boss = entry.boss }
	end
	return {
		ok = true,
		target = target,
		depth = depth,
		sinkSeconds = sinkSeconds,
		boss = bossName,
		school = visible,
		seconds = Config.SchoolSeconds,
		-- Faster rods (lower speed) steer the lure faster.
		lureSpeed = 1 / rod.speed,
	}
end

-- The player's lure reached fish number `index` in the school.
local function hook(player: Player, index: unknown): CatchResult
	local active = casts[player]
	if not active then
		return { ok = false, reason = "Du fiskar inte just nu." }
	end
	if active.reelStart then
		return { ok = false, reason = "Veva in fisken!" }
	end
	local entry = if typeof(index) == "number" then active.school[index] else nil
	if not entry then
		return { ok = false, reason = "Ingen fisk där." }
	end
	local now = os.clock()
	if now < active.opensAt - LATENCY_GRACE then
		return { ok = false, reason = "Betet har inte sjunkit än." }
	end
	if now > active.opensAt + Config.SchoolSeconds + LATENCY_GRACE then
		endCast(player)
		return { ok = false, reason = "Fiskarna simmade iväg." }
	end

	-- Faster rods (lower speed) give a wider catch zone when reeling.
	local rodBonus = math.clamp((1 - active.rodSpeed) / 0.65, 0, 1)
	local zoneSize = Config.ReelZoneBase + rodBonus * Config.ReelZoneFromRod

	if entry.boss then
		if not Bosses.activeIn(active.zone.id) then
			endCast(player)
			return { ok = false, reason = "Bossen har redan simmat iväg." }
		end
		active.bossTarget = true
		active.reelStart = now
		return { ok = true, reel = { tier = 4, zone = zoneSize, boss = true } }
	end

	active.rarity = entry.rarity
	active.fishName = entry.name
	local tier = Rarity.ByName[entry.rarity].tier
	if tier < Config.ReelFromTier then
		endCast(player)
		return land(player, active)
	end
	active.reelStart = now
	return { ok = true, reel = { tier = tier, zone = zoneSize } }
end

-- The client says whether the reeling minigame was won.
local function reel(player: Player, won: unknown): CatchResult
	local active = casts[player]
	if not active or not active.reelStart then
		return { ok = false, reason = "Du vevar inte just nu." }
	end
	local elapsed = os.clock() - active.reelStart
	endCast(player)
	if won ~= true then
		return { ok = false, reason = "Fisken slet sig loss! Håll den i det gröna fältet." }
	end
	if elapsed < Config.ReelMinSeconds or elapsed > Config.ReelMaxSeconds then
		return { ok = false, reason = "Fisken slet sig loss!" }
	end
	if active.bossTarget then
		local bossName = Bosses.activeIn(active.zone.id)
		local dealt = Bosses.hit(player, active.zone.id, active.power)
		if dealt > 0 then
			return { ok = true, bossHit = dealt, bossName = bossName }
		end
		-- The boss was beaten or left while we reeled: land an ordinary fish instead.
	end
	return land(player, active)
end

-- Pays out the hooked fish. The cast has already ended.
function land(player: Player, active: Cast): CatchResult
	local data = PlayerData.get(player)
	if not data then
		return { ok = false, reason = "Ingen data." }
	end
	local zone = active.zone
	local rarity = active.rarity or rollRarity(data, zone, active.luck, active.depth)
	local fish: Zones.Fish? = nil
	if active.fishName and not active.bossTarget then
		for _, candidate in zone.fish do
			if candidate.name == active.fishName then
				fish = candidate
			end
		end
	end
	local caught = fish or pickFish(zone, rarity)
	local tier = Rarity.ByName[caught.rarity]
	local size = rng:NextNumber(Config.SizeMin, Config.SizeMax)
	local coins =
		math.max(1, math.round(caught.value * zone.multiplier * active.valueBonus * size * Boosts.coinMultiplier(data)))

	-- First catch of a species: bonus coins and a spot in the index.
	local key = `{zone.id}/{caught.name}`
	local newFish = not data.index[key]
	local bonus = 0
	if newFish then
		bonus = caught.value * zone.multiplier * Config.NewFishBonus
	end
	data.index[key] = (data.index[key] or 0) + 1

	data.coins += coins + bonus
	data.points += coins + bonus
	data.tutorialDone = true
	Rewards.progress(data, "catch", 1)
	if tier.tier >= 1 then
		Rewards.progress(data, "rare", 1)
	end
	Rewards.progress(data, "coins", coins)
	PlayerData.changed(player)

	Progression.step(player, data, "FirstCatch")
	if tier.name == "Mythical" then
		Progression.badge(player, "FirstMythical")
	end
	if tier.tier >= Config.AnnounceTier then
		Remotes.Announce:FireAllClients(`{player.DisplayName} fångade {caught.name} ({tier.label})!`, caught.rarity)
	end

	return {
		ok = true,
		fish = caught.name,
		rarity = caught.rarity,
		coins = coins,
		size = size,
		newFish = newFish,
		bonus = bonus,
	}
end

function Fishing.start()
	Remotes.Cast.OnServerInvoke = cast
	Remotes.Hook.OnServerInvoke = hook
	Remotes.Reel.OnServerInvoke = reel
	PlayerData.onLoaded(function(player)
		Fishing.refreshRod(player)
	end)

	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function()
			giveRod(player)
		end)
		if player.Character then
			giveRod(player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		endCast(player)
	end)
end

return Fishing
