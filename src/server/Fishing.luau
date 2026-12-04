--!strict
-- Gives every character a rod and runs a cast from click to catch.
-- Flow: Cast (bobber goes out) -> wait -> Bite event -> the player clicks
-- (Hook) within Config.HookWindow -> catch. Clicking before the bite, or
-- too late, loses the fish. The server owns every step and all timing.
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
-- Extra seconds on top of HookWindow for the click to reach the server.
local LATENCY_GRACE = 0.4
-- How soon after the bite Autofiske lands the fish.
local AUTO_HOOK_DELAY = 0.5

type Cast = {
	token: number,
	bobber: Part,
	zone: Zones.Zone,
	luck: number,
	valueBonus: number,
	rodSpeed: number,
	depth: number, -- metres the line reaches
	power: number, -- boss damage per successful reel
	biteTime: number?,
	-- Set when the hook caught a boss instead of a fish.
	bossTarget: boolean?,
	-- Set once hooked: the fish's rarity is decided, the reeling minigame runs.
	rarity: string?,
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
	tool.ToolTip = "Klicka för att kasta, klicka igen när fisken nappar"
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

	nextToken += 1
	local token = nextToken
	casts[player] = {
		token = token,
		bobber = makeBobber(player, target, tip :: Attachment),
		zone = zone,
		luck = rod.luck + lure.luck,
		valueBonus = lure.value,
		rodSpeed = rod.speed,
		depth = depth,
		power = rod.power,
	}
	Progression.step(player, data, "FirstCast")

	local wait = rng:NextNumber(Config.BiteTimeMin, Config.BiteTimeMax) * rod.speed + sinkSeconds
	task.delay(wait, function()
		local active = casts[player]
		if not active or active.token ~= token then
			return -- the cast already ended
		end
		active.biteTime = os.clock()
		Remotes.Bite:FireClient(player)
		if data.passes.AutoFish then
			task.delay(AUTO_HOOK_DELAY, function()
				local still = casts[player]
				if still and still.token == token then
					endCast(player)
					Remotes.Caught:FireClient(player, land(player, still))
				end
			end)
			return
		end
		task.delay(Config.HookWindow + LATENCY_GRACE, function()
			local still = casts[player]
			if still and still.token == token and not still.reelStart then
				endCast(player, "Fisken slet sig loss. Klicka snabbare när den nappar!")
			end
		end)
	end)

	return {
		ok = true,
		target = target,
		depth = depth,
		sinkSeconds = sinkSeconds,
		boss = Bosses.activeIn(zone.id),
	}
end

-- Rolls a fish rarity, leaving out tiers that live deeper than the line reaches.
local function rollRarity(data: Types.State, active: Cast): string
	local weights = Roll.fishWeights(Boosts.luck(data, active.luck))
	for _, tier in Rarity.Order do
		if tier.tier > 0 and Stats.fishDepth(active.zone, tier.tier) > active.depth then
			weights[tier.name] = nil
		end
	end
	return Roll.weighted(weights, rng)
end

local function hook(player: Player): CatchResult
	local active = casts[player]
	if not active then
		return { ok = false, reason = "Du fiskar inte just nu." }
	end
	local biteTime = active.biteTime
	if not biteTime then
		endCast(player)
		return { ok = false, reason = "För tidigt! Fisken simmade iväg." }
	end
	if active.reelStart then
		return { ok = false, reason = "Veva in fisken!" }
	end
	if os.clock() - biteTime > Config.HookWindow + LATENCY_GRACE then
		endCast(player)
		return { ok = false, reason = "För sent! Fisken slet sig loss." }
	end
	local data = PlayerData.get(player)
	if not data then
		endCast(player)
		return { ok = false, reason = "Ingen data." }
	end

	active.reelStart = os.clock()
	-- Faster rods (lower speed) give a wider catch zone.
	local rodBonus = math.clamp((1 - active.rodSpeed) / 0.65, 0, 1)
	local zoneSize = Config.ReelZoneBase + rodBonus * Config.ReelZoneFromRod

	-- A boss in this zone takes the bait: reel as hard as for a Mythical.
	if Bosses.activeIn(active.zone.id) then
		active.bossTarget = true
		return { ok = true, reel = { tier = 4, zone = zoneSize, boss = true } }
	end

	-- Hooked: decide the fish now so the minigame can be as hard as the fish is rare.
	local rarity = rollRarity(data, active)
	active.rarity = rarity
	return { ok = true, reel = { tier = Rarity.ByName[rarity].tier, zone = zoneSize } }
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

-- Rolls the fish for a finished cast and pays out. The cast has already ended.
function land(player: Player, active: Cast): CatchResult
	local data = PlayerData.get(player)
	if not data then
		return { ok = false, reason = "Ingen data." }
	end
	local zone = active.zone
	local rarity = active.rarity or rollRarity(data, active)
	local candidates = {}
	for _, fish in zone.fish do
		if fish.rarity == rarity then
			table.insert(candidates, fish)
		end
	end
	if #candidates == 0 then
		candidates = zone.fish
	end
	local fish = Roll.pick(candidates, rng)
	local tier = Rarity.ByName[fish.rarity]
	local size = rng:NextNumber(Config.SizeMin, Config.SizeMax)
	local coins =
		math.max(1, math.round(fish.value * zone.multiplier * active.valueBonus * size * Boosts.coinMultiplier(data)))

	-- First catch of a species: bonus coins and a spot in the index.
	local key = `{zone.id}/{fish.name}`
	local newFish = not data.index[key]
	local bonus = 0
	if newFish then
		bonus = fish.value * zone.multiplier * Config.NewFishBonus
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
		Remotes.Announce:FireAllClients(`{player.DisplayName} fångade {fish.name} ({tier.label})!`, fish.rarity)
	end

	return {
		ok = true,
		fish = fish.name,
		rarity = fish.rarity,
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
