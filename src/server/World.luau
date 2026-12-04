--!strict
-- Builds the world at startup: water, a themed terrain island per zone with
-- trees or crystals, a pier to fish from, lanterns, and a day/night cycle.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Zones = require(ReplicatedStorage.Shared.Zones)

local WATER_DEPTH = 20
local ISLAND_HEIGHT = 4
-- Real seconds for one full day.
local DAY_SECONDS = 12 * 60
-- Where on each island the pier starts (angle in radians, 0 = +X).
local PIER_ANGLE = 0
local PIER_LENGTH = 26

type Theme = {
	top: Enum.Material,
	beach: Enum.Material,
	decor: string, -- "pine", "palm", "lava", "snowpine" or "crystal"
	accent: Color3,
}

local THEMES: { [string]: Theme } = {
	Lake = {
		top = Enum.Material.Grass,
		beach = Enum.Material.Sand,
		decor = "pine",
		accent = Color3.fromRGB(255, 200, 120),
	},
	Reef = {
		top = Enum.Material.Sand,
		beach = Enum.Material.Sand,
		decor = "palm",
		accent = Color3.fromRGB(255, 150, 120),
	},
	Volcano = {
		top = Enum.Material.Basalt,
		beach = Enum.Material.Slate,
		decor = "lava",
		accent = Color3.fromRGB(255, 110, 30),
	},
	Fjord = {
		top = Enum.Material.Snow,
		beach = Enum.Material.Glacier,
		decor = "snowpine",
		accent = Color3.fromRGB(150, 220, 255),
	},
	Abyss = {
		top = Enum.Material.Slate,
		beach = Enum.Material.Basalt,
		decor = "crystal",
		accent = Color3.fromRGB(180, 90, 255),
	},
}

local World = {}
World.WaterLevel = 0
World.IslandTop = ISLAND_HEIGHT

local function block(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end
World.block = block

local function sign(parent: Instance, text: string, position: Vector3, color: Color3?)
	local anchor = block(parent, {
		Name = "Sign",
		CanCollide = false,
		CanQuery = false,
		Transparency = 1,
		Size = Vector3.new(1, 1, 1),
		Position = position,
	})
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 60)
	gui.MaxDistance = 250
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	gui.Parent = anchor
end
World.sign = sign

local function pine(parent: Instance, at: Vector3, snowy: boolean)
	block(parent, {
		Name = "Trunk",
		Size = Vector3.new(1.2, 6, 1.2),
		Position = at + Vector3.new(0, 3, 0),
		Color = Color3.fromRGB(100, 70, 45),
		Material = Enum.Material.Wood,
	})
	for i, size in { 8, 6, 4 } do
		block(parent, {
			Name = "Leaves",
			Size = Vector3.new(size, 3, size),
			Position = at + Vector3.new(0, 4 + i * 2.2, 0),
			Color = if snowy then Color3.fromRGB(235, 245, 255) else Color3.fromRGB(40, 110, 55),
			Material = if snowy then Enum.Material.Snow else Enum.Material.Grass,
		})
	end
end

local function palm(parent: Instance, at: Vector3, rng: Random)
	local lean = rng:NextNumber(-0.25, 0.25)
	for i = 0, 5 do
		block(parent, {
			Name = "Trunk",
			Size = Vector3.new(1.1, 1.6, 1.1),
			CFrame = CFrame.new(at + Vector3.new(lean * i * i * 0.3, 0.8 + i * 1.5, 0)) * CFrame.Angles(0, i * 0.4, 0),
			Color = Color3.fromRGB(140, 100, 60),
			Material = Enum.Material.Wood,
		})
	end
	local top = at + Vector3.new(lean * 25 * 0.3, 9.5, 0)
	for i = 0, 5 do
		local angle = i * math.pi / 3
		block(parent, {
			Name = "Leaf",
			Size = Vector3.new(7, 0.3, 1.6),
			CFrame = CFrame.new(top) * CFrame.Angles(0, angle, math.rad(-20)) * CFrame.new(3, 0, 0),
			Color = Color3.fromRGB(50, 150, 60),
			Material = Enum.Material.Grass,
		})
	end
end

local function glowRock(parent: Instance, at: Vector3, color: Color3, rng: Random, crystal: boolean)
	local height = rng:NextNumber(3, 7)
	local p = block(parent, {
		Name = if crystal then "Crystal" else "LavaRock",
		Size = if crystal then Vector3.new(1.5, height, 1.5) else Vector3.new(3, 2, 3),
		CFrame = CFrame.new(at + Vector3.new(0, if crystal then height / 2 else 1, 0))
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
		Color = color,
		Material = Enum.Material.Neon,
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Brightness = 1.5
	light.Parent = p
	if not crystal then
		local fire = Instance.new("Fire")
		fire.Heat = 4
		fire.Size = 3
		fire.Color = color
		fire.Parent = p
	end
end

local function lantern(parent: Instance, at: Vector3, color: Color3)
	block(parent, {
		Name = "Post",
		Size = Vector3.new(0.4, 5, 0.4),
		Position = at + Vector3.new(0, 2.5, 0),
		Color = Color3.fromRGB(60, 45, 35),
		Material = Enum.Material.Wood,
	})
	local glass = block(parent, {
		Name = "Lantern",
		Size = Vector3.new(0.9, 1.1, 0.9),
		Position = at + Vector3.new(0, 5.4, 0),
		Color = color,
		Material = Enum.Material.Neon,
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 16
	light.Brightness = 2
	light.Shadows = true
	light.Parent = glass
end

local function pier(parent: Instance, center: Vector3, accent: Color3)
	local dir = Vector3.new(math.cos(PIER_ANGLE), 0, math.sin(PIER_ANGLE))
	local start = Zones.IslandRadius - 6
	local mid = center + dir * (start + PIER_LENGTH / 2)
	local top = ISLAND_HEIGHT - 0.5
	local look = CFrame.lookAt(Vector3.new(mid.X, top, mid.Z), Vector3.new(mid.X, top, mid.Z) + dir)
	block(parent, {
		Name = "Pier",
		Size = Vector3.new(7, 1, PIER_LENGTH),
		CFrame = look,
		Color = Color3.fromRGB(150, 110, 70),
		Material = Enum.Material.WoodPlanks,
	})
	-- Posts down into the water.
	for _, side in { -3, 3 } do
		for i = 0, 3 do
			block(parent, {
				Name = "PierPost",
				Size = Vector3.new(0.8, 10, 0.8),
				CFrame = look * CFrame.new(side, -5, -PIER_LENGTH / 2 + i * PIER_LENGTH / 3),
				Color = Color3.fromRGB(110, 80, 50),
				Material = Enum.Material.Wood,
			})
		end
	end
	local finish = (look * CFrame.new(0, 0.5, -PIER_LENGTH / 2 + 1)).Position
	lantern(parent, finish + (look.RightVector * 3), accent)
	lantern(parent, finish - (look.RightVector * 3), accent)
end

-- True if a spot is free of the pier, the spawn and the given reserved points.
local function free(offset: Vector3, reserved: { Vector3 }): boolean
	if offset.Magnitude < 12 then
		return false
	end
	local pierDir = Vector3.new(math.cos(PIER_ANGLE), 0, math.sin(PIER_ANGLE))
	if offset.Unit:Dot(pierDir) > 0.85 then
		return false
	end
	for _, r in reserved do
		if (offset - r).Magnitude < 9 then
			return false
		end
	end
	return true
end

function World.build(reservedOnLake: { Vector3 })
	local terrain = Workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(25, 120, 160)
	terrain.WaterReflectance = 0.6
	terrain.WaterTransparency = 0.45
	terrain.WaterWaveSize = 0.15
	terrain.WaterWaveSpeed = 10

	local half = Zones.AreaHalfSize
	local size = half * 2

	for _, zone in Zones.List do
		local theme = THEMES[zone.id] or THEMES.Lake
		local rng = Random.new(#zone.id * 977)
		local folder = Instance.new("Folder")
		folder.Name = zone.id
		local center = zone.position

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
		-- Beach ring, then the top a little smaller and higher.
		local height = WATER_DEPTH + ISLAND_HEIGHT
		terrain:FillCylinder(
			CFrame.new(center.X, ISLAND_HEIGHT - 1 - height / 2, center.Z),
			height,
			Zones.IslandRadius,
			theme.beach
		)
		terrain:FillCylinder(
			CFrame.new(center.X, ISLAND_HEIGHT - height / 2, center.Z),
			height,
			Zones.IslandRadius - 7,
			theme.top
		)
		-- A hill at the back for some shape.
		terrain:FillBall(center + Vector3.new(-18, 0, 14), 11, theme.top)

		local reserved = if zone.id == "Lake" then reservedOnLake else {}
		local placed = 0
		local tries = 0
		while placed < 9 and tries < 80 do
			tries += 1
			local angle = rng:NextNumber(0, math.pi * 2)
			local radius = rng:NextNumber(14, Zones.IslandRadius - 6)
			local offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			if free(offset, reserved) then
				placed += 1
				local at = center + offset + Vector3.new(0, ISLAND_HEIGHT - 0.5, 0)
				if theme.decor == "pine" or theme.decor == "snowpine" then
					pine(folder, at, theme.decor == "snowpine")
				elseif theme.decor == "palm" then
					palm(folder, at, rng)
				else
					glowRock(folder, at, theme.accent, rng, theme.decor == "crystal")
				end
			end
		end

		pier(folder, center, theme.accent)
		sign(folder, zone.name, Vector3.new(center.X, ISLAND_HEIGHT + 16, center.Z), theme.accent)
		folder.Parent = Workspace
	end

	local first = Zones.List[1].position
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(first.X, ISLAND_HEIGHT + 0.5, first.Z)
	spawn.Color = Color3.fromRGB(255, 200, 80)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = Workspace

	-- Day and night, a step a second so it doesn't flood the network.
	task.spawn(function()
		while true do
			Lighting.ClockTime = (Lighting.ClockTime + 24 / DAY_SECONDS) % 24
			task.wait(1)
		end
	end)
end

-- Where to put a player who travels to a zone.
function World.arrival(zoneId: string): Vector3?
	local zone = Zones.ById[zoneId]
	if not zone then
		return nil
	end
	return zone.position + Vector3.new(0, ISLAND_HEIGHT + 4, 0)
end

return World
