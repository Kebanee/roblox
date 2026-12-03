--!strict
-- Builds the islands, water and spawn at startup, so the world lives in code
-- next to the zone list instead of only in a place file.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Zones = require(ReplicatedStorage.Shared.Zones)

local WATER_DEPTH = 20
local ISLAND_HEIGHT = 4

local World = {}

local function label(parent: Instance, text: string, position: Vector3)
	local anchor = Instance.new("Part")
	anchor.Name = "Sign"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Position = position
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 60)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = text
	textLabel.TextScaled = true
	textLabel.Font = Enum.Font.FredokaOne
	textLabel.TextColor3 = Color3.new(1, 1, 1)
	textLabel.TextStrokeTransparency = 0.3
	textLabel.Parent = gui
	gui.Parent = anchor
	anchor.Parent = parent
end

function World.build()
	local terrain = Workspace.Terrain
	local half = Zones.AreaHalfSize
	local size = half * 2

	for _, zone in Zones.List do
		local folder = Instance.new("Folder")
		folder.Name = zone.id

		local center = zone.position
		-- Sea floor, then water up to y = 0.
		terrain:FillBlock(
			CFrame.new(center.X, -WATER_DEPTH - 2, center.Z),
			Vector3.new(size, 4, size),
			Enum.Material.Sand
		)
		terrain:FillBlock(
			CFrame.new(center.X, -WATER_DEPTH / 2, center.Z),
			Vector3.new(size, WATER_DEPTH, size),
			Enum.Material.Water
		)

		-- Round island, top a little above the water.
		local island = Instance.new("Part")
		island.Name = "Island"
		island.Shape = Enum.PartType.Cylinder
		island.Anchored = true
		island.Material = Enum.Material.Grass
		island.Color = zone.islandColor
		local radius = Zones.IslandRadius
		island.Size = Vector3.new(WATER_DEPTH + ISLAND_HEIGHT, radius * 2, radius * 2)
		-- A cylinder's axis is X; turn it upright.
		island.CFrame = CFrame.new(center.X, ISLAND_HEIGHT - (WATER_DEPTH + ISLAND_HEIGHT) / 2, center.Z)
			* CFrame.Angles(0, 0, math.rad(90))
		island.Parent = folder

		label(folder, zone.name, Vector3.new(center.X, ISLAND_HEIGHT + 14, center.Z))

		folder.Parent = Workspace
	end

	local first = Zones.List[1].position
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(first.X, ISLAND_HEIGHT + 0.5, first.Z)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = Workspace
end

-- Where to put a player who travels to a zone.
function World.arrival(zoneId: string): Vector3?
	local zone = Zones.ById[zoneId]
	if not zone then
		return nil
	end
	return zone.position + Vector3.new(0, ISLAND_HEIGHT + 4, 0)
end

World.WaterLevel = 0

return World
