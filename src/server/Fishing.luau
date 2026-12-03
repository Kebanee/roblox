--!strict
-- Gives every character a rod and runs a cast from click to catch.
-- The client only asks to cast; the server checks where the player stands,
-- waits for the bite, rolls the fish and pays out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Zones)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local World = require(script.Parent.World)

type CastResult = Types.CastResult

local TOOL_NAME = "Fiskespö"

local rng = Random.new()
local casting: { [Player]: boolean } = {}

local function makeRod(): Tool
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.CanBeDropped = false
	tool.ToolTip = "Klicka för att kasta"
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 0.3, 7)
	handle.Color = Color3.fromRGB(120, 80, 40)
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	-- Hold it near one end, tip up and forward.
	tool.Grip = CFrame.new(0, 0, 2.5) * CFrame.Angles(math.rad(-30), 0, 0)
	return tool
end

local function giveRod(player: Player)
	local backpack = player:WaitForChild("Backpack")
	local character = player.Character
	if backpack:FindFirstChild(TOOL_NAME) or (character and character:FindFirstChild(TOOL_NAME)) then
		return
	end
	makeRod().Parent = backpack
end

local function makeBobber(position: Vector3): Part
	local bobber = Instance.new("Part")
	bobber.Name = "Bobber"
	bobber.Shape = Enum.PartType.Ball
	bobber.Size = Vector3.new(1, 1, 1)
	bobber.Color = Color3.fromRGB(230, 40, 40)
	bobber.Material = Enum.Material.SmoothPlastic
	bobber.Anchored = true
	bobber.CanCollide = false
	bobber.CanQuery = false
	bobber.Position = position
	bobber.Parent = Workspace
	return bobber
end

local function fail(reason: string): CastResult
	return { ok = false, reason = reason }
end

local function cast(player: Player): CastResult
	local data = PlayerData.get(player)
	if not data then
		return fail("Laddar fortfarande din data.")
	end
	if casting[player] then
		return fail("Du fiskar redan.")
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return fail("Ingen gubbe.")
	end
	if not (character :: Model):FindFirstChild(TOOL_NAME) then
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
	target = Vector3.new(target.X, World.WaterLevel + 0.3, target.Z)
	local fromCenter = Vector3.new(target.X - zone.position.X, 0, target.Z - zone.position.Z).Magnitude
	if fromCenter <= Zones.IslandRadius + 1 then
		return fail("Gå närmare vattnet och titta ut mot det.")
	end

	local rod = Items.ById[data.rod]
	local lure = Items.ById[data.lure]
	local luck = rod.luck + (if lure then lure.luck else 0)
	local valueBonus = if lure then lure.value else 1

	casting[player] = true
	local bobber = makeBobber(target)
	local wait = rng:NextNumber(Config.BiteTimeMin, Config.BiteTimeMax) * rod.speed
	task.wait(wait)
	bobber:Destroy()
	casting[player] = nil

	-- The player may have left while waiting.
	data = PlayerData.get(player)
	if not data then
		return fail("Du lämnade spelet.")
	end

	local rarity = Roll.weighted(Roll.fishWeights(luck), rng)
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
	local size = rng:NextNumber(Config.SizeMin, Config.SizeMax)
	local coins = math.max(1, math.round(fish.value * zone.multiplier * valueBonus * size))

	data.coins += coins
	data.points += coins
	PlayerData.changed(player)

	return { ok = true, fish = fish.name, rarity = fish.rarity, coins = coins, size = size }
end

local Fishing = {}

function Fishing.start()
	Remotes.Cast.OnServerInvoke = cast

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
		casting[player] = nil
	end)
end

return Fishing
