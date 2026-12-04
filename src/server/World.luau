--!strict
-- Builds the world at startup. Every zone is its own closed-in place: a lake
-- ringed by themed mountains (forest hills, sandstone cliffs, smoking basalt,
-- snowy fjord walls, glowing crystal caverns), with props in the water and a
-- themed island in the middle with a pier to fish from. Plus day and night.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Zones = require(ReplicatedStorage.Shared.Zones)

local WATER_DEPTH = 20
-- Open water reaches this far from the island centre; the mountains start just inside it.
local WATER_RADIUS = 185
local WALL_RADIUS = 200
-- Invisible wall behind the mountains so nobody walks off into the void.
local BARRIER_RADIUS = 300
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
	wall: Enum.Material, -- the mountains around the lake
	cap: Enum.Material, -- a layer on top of them
	height: number, -- how tall the mountains are (1 = normal)
}

local THEMES: { [string]: Theme } = {
	Lake = {
		top = Enum.Material.Grass,
		beach = Enum.Material.Sand,
		decor = "pine",
		accent = Color3.fromRGB(255, 200, 120),
		wall = Enum.Material.Rock,
		cap = Enum.Material.Grass,
		height = 1,
	},
	Reef = {
		top = Enum.Material.Sand,
		beach = Enum.Material.Sand,
		decor = "palm",
		accent = Color3.fromRGB(255, 150, 120),
		wall = Enum.Material.Sandstone,
		cap = Enum.Material.Sand,
		height = 0.8,
	},
	Volcano = {
		top = Enum.Material.Basalt,
		beach = Enum.Material.Slate,
		decor = "lava",
		accent = Color3.fromRGB(255, 110, 30),
		wall = Enum.Material.Basalt,
		cap = Enum.Material.CrackedLava,
		height = 1.3,
	},
	Fjord = {
		top = Enum.Material.Snow,
		beach = Enum.Material.Glacier,
		decor = "snowpine",
		accent = Color3.fromRGB(150, 220, 255),
		wall = Enum.Material.Rock,
		cap = Enum.Material.Snow,
		height = 1.7,
	},
	Abyss = {
		top = Enum.Material.Slate,
		beach = Enum.Material.Basalt,
		decor = "crystal",
		accent = Color3.fromRGB(180, 90, 255),
		wall = Enum.Material.Slate,
		cap = Enum.Material.Basalt,
		height = 1.4,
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

-- A ring of mountains around the lake, two rows deep, so the zone feels like
-- its own place and the next one can't be seen.
local function mountains(center: Vector3, theme: Theme, rng: Random)
	local terrain = Workspace.Terrain
	local angle = 0
	while angle < math.pi * 2 do
		for row = 0, 1 do
			local radius = rng:NextNumber(32, 48) * (1 + row * 0.25)
			local dist = WALL_RADIUS + row * 50 + rng:NextNumber(-5, 5)
			local y = if row == 0 then rng:NextNumber(-10, 10) else rng:NextNumber(20, 40) * theme.height
			if row == 0 then
				y += (theme.height - 1) * 15
			end
			local at = center + Vector3.new(math.cos(angle) * dist, y, math.sin(angle) * dist)
			terrain:FillBall(at + Vector3.new(0, 4, 0), radius, theme.cap)
			terrain:FillBall(at, radius, theme.wall)
		end
		angle += math.rad(6) * rng:NextNumber(0.8, 1.2)
	end
	-- Nobody leaves over the top.
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local pos = center + Vector3.new(math.cos(a) * BARRIER_RADIUS, 100, math.sin(a) * BARRIER_RADIUS)
		local barrier = Instance.new("Part")
		barrier.Name = "Barrier"
		barrier.Anchored = true
		barrier.Transparency = 1
		barrier.CanQuery = false
		barrier.Size = Vector3.new(85, 300, 4)
		barrier.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, 100, center.Z))
		barrier.Parent = Workspace
	end
end

-- A random spot on open water, clear of the island, the pier and the walls.
local function waterSpot(center: Vector3, rng: Random, minRadius: number, maxRadius: number): Vector3
	for _ = 1, 20 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(minRadius, maxRadius)
		local nearPier = math.abs(math.atan2(math.sin(angle - PIER_ANGLE), math.cos(angle - PIER_ANGLE))) < 0.5
		if not (nearPier and radius < Zones.IslandRadius + PIER_LENGTH + 20) then
			return center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		end
	end
	return center + Vector3.new(0, 0, maxRadius)
end

local function lilies(parent: Instance, center: Vector3, rng: Random)
	for _ = 1, 30 do
		local at = waterSpot(center, rng, Zones.IslandRadius + 12, 160)
		local size = rng:NextNumber(2, 4)
		block(parent, {
			Name = "LilyPad",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, size, size),
			CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(60, 150, 60),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
		if rng:NextNumber() < 0.3 then
			block(parent, {
				Name = "Flower",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.8, 0.8, 0.8),
				Position = at + Vector3.new(0, 0.4, 0),
				Color = Color3.fromRGB(255, 150, 200),
				CanCollide = false,
			})
		end
	end
	-- Reeds along the shore under the mountains.
	for _ = 1, 25 do
		local at = waterSpot(center, rng, 150, 170)
		for _ = 1, 5 do
			local h = rng:NextNumber(3, 6)
			block(parent, {
				Name = "Reed",
				Size = Vector3.new(0.25, h, 0.25),
				CFrame = CFrame.new(
					at + Vector3.new(rng:NextNumber(-1.5, 1.5), h / 2 - 0.5, rng:NextNumber(-1.5, 1.5))
				) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15)),
				Color = Color3.fromRGB(110, 140, 60),
				Material = Enum.Material.Grass,
				CanCollide = false,
			})
		end
	end
end

local CORAL_COLORS = {
	Color3.fromRGB(255, 110, 140),
	Color3.fromRGB(255, 160, 70),
	Color3.fromRGB(170, 90, 230),
	Color3.fromRGB(80, 220, 200),
	Color3.fromRGB(255, 230, 90),
}

local function reef(parent: Instance, center: Vector3, rng: Random)
	for _ = 1, 40 do
		local at = waterSpot(center, rng, Zones.IslandRadius + 10, 165)
		local color = CORAL_COLORS[rng:NextInteger(1, #CORAL_COLORS)]
		for i = 1, rng:NextInteger(2, 4) do
			local h = rng:NextNumber(2, 5)
			block(parent, {
				Name = "Coral",
				Shape = if i == 1 then Enum.PartType.Ball else Enum.PartType.Block,
				Size = if i == 1 then Vector3.new(3, 3, 3) else Vector3.new(0.8, h, 0.8),
				CFrame = CFrame.new(at + Vector3.new(rng:NextNumber(-1.5, 1.5), -3 + h / 2, rng:NextNumber(-1.5, 1.5)))
					* CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.4, 0.4)),
				Color = color,
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
			})
		end
	end
	-- Sea stacks of sandstone sticking out of the water.
	for _ = 1, 6 do
		local at = waterSpot(center, rng, 95, 150)
		local r = rng:NextNumber(5, 9)
		Workspace.Terrain:FillBall(at + Vector3.new(0, r * 0.4, 0), r, Enum.Material.Sandstone)
		Workspace.Terrain:FillBall(at + Vector3.new(0, r * 0.4 + 2, 0), r * 0.7, Enum.Material.Grass)
	end
end

local function volcano(parent: Instance, center: Vector3, theme: Theme, rng: Random)
	for _ = 1, 10 do
		glowRock(parent, waterSpot(center, rng, 70, 160) + Vector3.new(0, -0.5, 0), theme.accent, rng, false)
	end
	-- Smoke rising from some of the peaks.
	for i = 1, 6 do
		local angle = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local at = center + Vector3.new(math.cos(angle) * (WALL_RADIUS + 50), 120, math.sin(angle) * (WALL_RADIUS + 50))
		local vent = block(parent, {
			Name = "Vent",
			Size = Vector3.new(1, 1, 1),
			Position = at,
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
		})
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(60, 50, 50)
		smoke.Opacity = 0.35
		smoke.Size = 30
		smoke.RiseVelocity = 12
		smoke.Parent = vent
		local fire = Instance.new("Fire")
		fire.Size = 20
		fire.Heat = 15
		fire.Color = theme.accent
		fire.Parent = vent
	end
end

local function fjord(parent: Instance, center: Vector3, rng: Random)
	for _ = 1, 12 do
		local at = waterSpot(center, rng, 80, 160)
		local r = rng:NextNumber(4, 11)
		Workspace.Terrain:FillBall(at + Vector3.new(0, r * 0.2, 0), r, Enum.Material.Glacier)
		Workspace.Terrain:FillBall(at + Vector3.new(0, r * 0.2 + 1.5, 0), r * 0.8, Enum.Material.Snow)
	end
	for _ = 1, 20 do
		local at = waterSpot(center, rng, Zones.IslandRadius + 10, 160)
		block(parent, {
			Name = "IceFloe",
			Size = Vector3.new(rng:NextNumber(3, 7), 0.4, rng:NextNumber(3, 7)),
			CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
			Color = Color3.fromRGB(225, 240, 255),
			Material = Enum.Material.Glacier,
			CanCollide = false,
		})
	end
end

local function abyss(parent: Instance, center: Vector3, theme: Theme, rng: Random)
	-- Big crystals along the cavern walls and smaller ones in the water.
	for i = 1, 18 do
		local angle = i / 18 * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local dist = rng:NextNumber(165, 180)
		local at = center + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		local h = rng:NextNumber(12, 26)
		local crystal = block(parent, {
			Name = "Crystal",
			Size = Vector3.new(h * 0.25, h, h * 0.25),
			CFrame = CFrame.new(at + Vector3.new(0, h * 0.35, 0))
				* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)),
			Color = if i % 3 == 0 then Color3.fromRGB(90, 220, 255) else theme.accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		local light = Instance.new("PointLight")
		light.Color = crystal.Color
		light.Range = 30
		light.Brightness = 2
		light.Parent = crystal
	end
	for _ = 1, 12 do
		glowRock(parent, waterSpot(center, rng, 70, 150) + Vector3.new(0, -1, 0), theme.accent, rng, true)
	end
end

local function territory(parent: Instance, center: Vector3, theme: Theme, rng: Random)
	mountains(center, theme, rng)
	if theme.decor == "pine" then
		lilies(parent, center, rng)
	elseif theme.decor == "palm" then
		reef(parent, center, rng)
	elseif theme.decor == "lava" then
		volcano(parent, center, theme, rng)
	elseif theme.decor == "snowpine" then
		fjord(parent, center, rng)
	else
		abyss(parent, center, theme, rng)
	end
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

	for _, zone in Zones.List do
		local theme = THEMES[zone.id] or THEMES.Lake
		local rng = Random.new(#zone.id * 977)
		local folder = Instance.new("Folder")
		folder.Name = zone.id
		local center = zone.position

		-- Lake bed, then round open water out to the mountains.
		terrain:FillCylinder(CFrame.new(center.X, -WATER_DEPTH - 2, center.Z), 4, BARRIER_RADIUS, Enum.Material.Sand)
		terrain:FillCylinder(
			CFrame.new(center.X, -WATER_DEPTH / 2, center.Z),
			WATER_DEPTH,
			WATER_RADIUS,
			Enum.Material.Water
		)
		territory(folder, center, theme, rng)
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
