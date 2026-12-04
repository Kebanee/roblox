--!strict
-- Things to do on the islands besides fishing: market stalls that open the
-- menus, a trampoline, a campfire, an old fisherman with tips, and treasure
-- chests that pop up on every island now and then.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Zones = require(ReplicatedStorage.Shared.Zones)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local World = require(script.Parent.World)

local TREASURE_SECONDS = 150
local TREASURE_COINS = 300 -- times the zone's multiplier

-- Offsets from the start island's centre. World keeps trees away from these.
local SPOTS = {
	chestStall = Vector3.new(14, 0, -16),
	shopStall = Vector3.new(-14, 0, -16),
	zoneStall = Vector3.new(18, 0, 12),
	trampoline = Vector3.new(4, 0, 24),
	campfire = Vector3.new(-24, 0, -2),
	fisherman = Vector3.new(7, 0, -6),
	leaderboard = Vector3.new(0, 0, -26),
}

local Island = {}

Island.Reserved = {}
for _, spot in SPOTS do
	table.insert(Island.Reserved, spot)
end

local function ground(offset: Vector3): Vector3
	return Zones.List[1].position + offset + Vector3.new(0, World.IslandTop, 0)
end

-- A CFrame at a spot, turned to face the island centre.
local function facingCentre(offset: Vector3): CFrame
	local at = ground(offset)
	local centre = Zones.List[1].position + Vector3.new(0, World.IslandTop, 0)
	return CFrame.lookAt(at, Vector3.new(centre.X, at.Y, centre.Z))
end

local function prompt(parent: Instance, action: string, object: string, panel: string?): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	if panel then
		p:SetAttribute("Panel", panel)
	end
	p.Parent = parent
	return p
end

local function stall(parent: Instance, name: string, panel: string, offset: Vector3, roof: Color3)
	local base = facingCentre(offset)
	local wood = Color3.fromRGB(150, 105, 65)
	local counter = World.block(parent, {
		Name = name,
		Size = Vector3.new(8, 3, 2.5),
		CFrame = base * CFrame.new(0, 1.5, 0),
		Color = wood,
		Material = Enum.Material.WoodPlanks,
	})
	for _, x in { -3.6, 3.6 } do
		World.block(parent, {
			Name = "Post",
			Size = Vector3.new(0.5, 7, 0.5),
			CFrame = base * CFrame.new(x, 3.5, 1),
			Color = wood,
			Material = Enum.Material.Wood,
		})
	end
	-- Striped roof.
	for i = 0, 3 do
		World.block(parent, {
			Name = "Roof",
			Size = Vector3.new(2.25, 0.4, 4.5),
			CFrame = base * CFrame.new(-3.4 + i * 2.25, 7.1, 0.6) * CFrame.Angles(math.rad(-12), 0, 0),
			Color = if i % 2 == 0 then roof else Color3.new(1, 1, 1),
			Material = Enum.Material.Fabric,
		})
	end
	World.sign(parent, name, (base * CFrame.new(0, 9.5, 0)).Position, roof)
	prompt(counter, "Öppna", name, panel)
end

local function trampoline(parent: Instance)
	local at = ground(SPOTS.trampoline)
	World.block(parent, {
		Name = "TrampolineFrame",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.2, 12, 12),
		CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(40, 40, 50),
		Material = Enum.Material.Metal,
	})
	local mat = World.block(parent, {
		Name = "Trampoline",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 10.5, 10.5),
		CFrame = CFrame.new(at + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(60, 170, 255),
		Material = Enum.Material.Neon,
	})
	-- The client makes its own character bounce (it owns the character's physics).
	CollectionService:AddTag(mat, "Bounce")
	World.sign(parent, "Studsmatta", at + Vector3.new(0, 7, 0), Color3.fromRGB(60, 170, 255))
end

local function campfire(parent: Instance)
	local at = ground(SPOTS.campfire)
	for i = 0, 3 do
		World.block(parent, {
			Name = "Log",
			Size = Vector3.new(0.7, 0.7, 3.5),
			CFrame = CFrame.new(at + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, i * math.pi / 4, 0),
			Color = Color3.fromRGB(90, 60, 35),
			Material = Enum.Material.Wood,
		})
	end
	local embers = World.block(parent, {
		Name = "Embers",
		Size = Vector3.new(1.5, 0.4, 1.5),
		Position = at + Vector3.new(0, 0.6, 0),
		Color = Color3.fromRGB(255, 120, 30),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local fire = Instance.new("Fire")
	fire.Size = 6
	fire.Heat = 9
	fire.Parent = embers
	local smoke = Instance.new("Smoke")
	smoke.Opacity = 0.08
	smoke.RiseVelocity = 4
	smoke.Size = 3
	smoke.Parent = embers
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 150, 60)
	light.Range = 22
	light.Brightness = 2.5
	light.Shadows = true
	light.Parent = embers
	-- Log benches around it.
	for i = 0, 2 do
		local angle = i * (2 * math.pi / 3)
		local seatAt = at + Vector3.new(math.cos(angle) * 6, 0.7, math.sin(angle) * 6)
		local seat = Instance.new("Seat")
		seat.Anchored = true
		seat.Size = Vector3.new(4, 1.2, 1.4)
		seat.CFrame = CFrame.lookAt(seatAt, Vector3.new(at.X, seatAt.Y, at.Z))
		seat.Color = Color3.fromRGB(110, 75, 45)
		seat.Material = Enum.Material.Wood
		seat.Parent = parent
	end
end

local function fisherman(parent: Instance)
	local ok, model = pcall(function()
		local description = Instance.new("HumanoidDescription")
		description.HeadColor = Color3.fromRGB(234, 184, 146)
		description.TorsoColor = Color3.fromRGB(230, 200, 40)
		description.LeftArmColor = description.HeadColor
		description.RightArmColor = description.HeadColor
		description.LeftLegColor = Color3.fromRGB(40, 60, 110)
		description.RightLegColor = Color3.fromRGB(40, 60, 110)
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn(`[Island] could not make the fisherman: {model}`)
		return
	end
	local rig = model :: Model
	rig.Name = "Gamle Gösta"
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		humanoid.NameDisplayDistance = 40
	end
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
	end
	rig:PivotTo(facingCentre(SPOTS.fisherman) * CFrame.new(0, 3, 0))
	-- A yellow rain hat.
	local head = rig:FindFirstChild("Head") :: BasePart?
	if head then
		local hat = World.block(rig, {
			Name = "Hat",
			Anchored = false,
			CanCollide = false,
			Massless = true,
			Size = Vector3.new(2.2, 0.5, 2.2),
			CFrame = head.CFrame * CFrame.new(0, 0.7, 0),
			Color = Color3.fromRGB(240, 200, 30),
		})
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = hat
		weld.Parent = hat
		prompt(head, "Prata", "Gamle Gösta").Name = "Talk"
	end
	rig.Parent = parent
end

-- Treasure chests -------------------------------------------------------------

local function treasureModel(at: Vector3): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "Treasure"
	local box = World.block(model, {
		Name = "Box",
		Size = Vector3.new(3, 2, 2),
		Position = at + Vector3.new(0, 1, 0),
		Color = Color3.fromRGB(120, 75, 35),
		Material = Enum.Material.WoodPlanks,
	})
	World.block(model, {
		Name = "Lid",
		Size = Vector3.new(3.1, 0.7, 2.1),
		Position = at + Vector3.new(0, 2.3, 0),
		Color = Color3.fromRGB(255, 195, 50),
		Material = Enum.Material.Metal,
	})
	local glow = World.block(model, {
		Name = "Glow",
		Size = Vector3.new(0.6, 0.6, 0.2),
		Position = at + Vector3.new(0, 1.6, 1.05),
		Color = Color3.fromRGB(255, 230, 120),
		Material = Enum.Material.Neon,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 210, 90)
	light.Range = 14
	light.Brightness = 2
	light.Parent = glow
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(255, 220, 100)
	sparkles.Parent = glow
	model.PrimaryPart = box
	return model, box
end

local function spawnTreasure(zone: Zones.Zone, folder: Instance, rng: Random)
	local angle = rng:NextNumber(0, math.pi * 2)
	local radius = rng:NextNumber(10, Zones.IslandRadius - 10)
	local at = zone.position + Vector3.new(math.cos(angle) * radius, World.IslandTop, math.sin(angle) * radius)
	local model, box = treasureModel(at)
	local p = prompt(box, "Öppna skatt", "Skattkista")
	p.HoldDuration = 0.8
	local taken = false
	p.Triggered:Connect(function(player)
		local data = PlayerData.get(player)
		local character = player.Character
		if taken or not data or not data.zones[zone.id] or not character then
			return
		end
		if (character:GetPivot().Position - box.Position).Magnitude > 15 then
			return
		end
		taken = true
		local coins = TREASURE_COINS * zone.multiplier
		data.coins += coins
		PlayerData.changed(player)
		Remotes.Announce:FireAllClients(`{player.DisplayName} hittade en skatt på {zone.name}! +{coins} mynt`)
		model:Destroy()
	end)
	model.Parent = folder
end

function Island.build()
	local folder = Instance.new("Folder")
	folder.Name = "StartIsland"
	stall(folder, "Kistor", "Kistor", SPOTS.chestStall, Color3.fromRGB(220, 140, 30))
	stall(folder, "Butik", "Butik", SPOTS.shopStall, Color3.fromRGB(0, 170, 90))
	stall(folder, "Båtresor", "Zoner", SPOTS.zoneStall, Color3.fromRGB(60, 140, 220))
	trampoline(folder)
	campfire(folder)
	fisherman(folder)
	folder.Parent = Workspace

	local treasures = Instance.new("Folder")
	treasures.Name = "Treasures"
	treasures.Parent = Workspace
	local rng = Random.new()
	task.spawn(function()
		while true do
			for _, zone in Zones.List do
				local existing = treasures:FindFirstChild(zone.id)
				if not existing or #existing:GetChildren() == 0 then
					local zoneFolder = existing or Instance.new("Folder")
					zoneFolder.Name = zone.id
					zoneFolder.Parent = treasures
					spawnTreasure(zone, zoneFolder, rng)
				end
			end
			task.wait(TREASURE_SECONDS)
		end
	end)
end

return Island
