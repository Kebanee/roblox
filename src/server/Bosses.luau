--!strict
-- Boss fish. One at a time, taking turns between the zones: a giant fish
-- circles the island, and every successful reel in that zone hits it. When
-- it is beaten, everyone who hit it gets the reward. If time runs out it
-- swims away. Clients read the Boss* attributes on ReplicatedStorage.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local ItemModels = require(ReplicatedStorage.Shared.ItemModels)
local Zones = require(ReplicatedStorage.Shared.Zones)
local PlayerData = require(script.Parent.PlayerData)
local Progression = require(script.Parent.Progression)
local Remotes = require(script.Parent.Remotes)

local CIRCLE_RADIUS = 75
local SCALE = 7

type Boss = {
	zone: Zones.Zone,
	name: string,
	hp: number,
	maxHp: number,
	endsAt: number,
	model: Model,
	bar: Frame,
	hpText: TextLabel,
	hitters: { [Player]: number },
}

local current: Boss? = nil

local Bosses = {}

local function publish()
	local boss = current
	ReplicatedStorage:SetAttribute("BossZone", if boss then boss.zone.id else nil)
	ReplicatedStorage:SetAttribute("BossName", if boss then boss.name else nil)
	ReplicatedStorage:SetAttribute("BossHp", if boss then boss.hp else nil)
	ReplicatedStorage:SetAttribute("BossMaxHp", if boss then boss.maxHp else nil)
	ReplicatedStorage:SetAttribute("BossEndsAt", if boss then boss.endsAt else nil)
	if boss then
		boss.bar.Size = UDim2.fromScale(math.clamp(boss.hp / boss.maxHp, 0, 1), 1)
		boss.hpText.Text = `{math.max(0, math.ceil(boss.hp))} / {boss.maxHp}`
	end
end

local function healthBar(parent: BasePart, name: string): (Frame, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 70)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 12, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 400
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 30)
	title.BackgroundTransparency = 1
	title.Text = name
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 80, 70)
	title.TextStrokeTransparency = 0.2
	title.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(0, 36)
	back.Size = UDim2.new(1, 0, 0, 26)
	back.BackgroundColor3 = Color3.fromRGB(30, 10, 10)
	back.Parent = gui
	local corner = Instance.new("UICorner")
	corner.Parent = back
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = Color3.fromRGB(235, 40, 50)
	bar.Parent = back
	corner:Clone().Parent = bar
	local hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.GothamBold
	hpText.TextScaled = true
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.ZIndex = 2
	hpText.Parent = back
	gui.Parent = parent
	return bar, hpText
end

local function burst(at: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.Position = at
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new(2, 0)
	emitter.Lifetime = NumberRange.new(1, 2)
	emitter.Speed = NumberRange.new(20, 40)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Enabled = false
	emitter.Parent = p
	p.Parent = Workspace
	emitter:Emit(120)
	task.delay(3, function()
		p:Destroy()
	end)
end

local function finish(defeated: boolean)
	local boss = current
	if not boss then
		return
	end
	current = nil
	local at = boss.model:GetPivot().Position
	boss.model:Destroy()
	publish()
	if not defeated then
		Remotes.Announce:FireAllClients(`{boss.name} simmade iväg från {boss.zone.name}!`)
		return
	end
	burst(at, Color3.fromRGB(255, 200, 80))
	local reward = Config.Bosses[boss.zone.id].reward
	local count = 0
	for player, damage in boss.hitters do
		local data = PlayerData.get(player)
		if data and damage > 0 then
			count += 1
			data.coins += reward
			data.points += reward
			data.bosses[boss.zone.id] = (data.bosses[boss.zone.id] or 0) + 1
			PlayerData.changed(player)
			Progression.badge(player, "BossSlayer")
		end
	end
	Remotes.Announce:FireAllClients(
		`{boss.name} är besegrad! {count} fiskare delar på äran: +{reward} mynt var.`,
		"Legendary"
	)
end

local function spawn(zone: Zones.Zone)
	local def = Config.Bosses[zone.id]
	if not def then
		return
	end
	local model = ItemModels.anchor(ItemModels.fish(if zone.multiplier >= 30 then "Mythical" else "Legendary"))
	model.Name = def.name
	model:ScaleTo(SCALE)
	local body = model.PrimaryPart :: BasePart
	-- Glowing eyes so it reads as a monster from far away.
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child.Name == "Eye" then
			child.Color = Color3.fromRGB(255, 50, 40)
			child.Material = Enum.Material.Neon
		end
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 80, 60)
	light.Range = 40
	light.Brightness = 3
	light.Parent = body
	local bar, hpText = healthBar(body, def.name)
	model.Parent = Workspace

	current = {
		zone = zone,
		name = def.name,
		hp = def.hp,
		maxHp = def.hp,
		endsAt = Workspace:GetServerTimeNow() + Config.BossLifetimeSeconds,
		model = model,
		bar = bar,
		hpText = hpText,
		hitters = {},
	}
	publish()
	Remotes.Announce:FireAllClients(
		`En jättefisk har synts vid {zone.name}: {def.name}! Hjälps åt att fånga den!`,
		"Mythical"
	)

	-- Circle the island, half under water, rolling a little.
	task.spawn(function()
		local start = os.clock()
		while current and current.model == model do
			local t = os.clock() - start
			local angle = t * 0.12
			local pos = zone.position
				+ Vector3.new(
					math.cos(angle) * CIRCLE_RADIUS,
					-1 + math.sin(t * 1.5) * 1.2,
					math.sin(angle) * CIRCLE_RADIUS
				)
			-- Face along the circle (the fish model faces +X).
			local heading = Vector3.new(-math.sin(angle), 0, math.cos(angle))
			model:PivotTo(CFrame.lookAt(pos, pos + heading) * CFrame.Angles(0, math.rad(90), math.sin(t) * 0.15))
			if Workspace:GetServerTimeNow() > current.endsAt then
				finish(false)
				break
			end
			task.wait(0.1)
		end
	end)
end

-- The boss in a zone right now, if any.
function Bosses.activeIn(zoneId: string): string?
	local boss = current
	return if boss and boss.zone.id == zoneId then boss.name else nil
end

-- Deals damage from a successful reel. Returns the damage dealt (0 if the boss is gone).
function Bosses.hit(player: Player, zoneId: string, damage: number): number
	local boss = current
	if not boss or boss.zone.id ~= zoneId then
		return 0
	end
	local dealt = math.min(damage, boss.hp)
	boss.hp -= dealt
	boss.hitters[player] = (boss.hitters[player] or 0) + dealt
	burst(boss.model:GetPivot().Position + Vector3.new(0, 4, 0), Color3.fromRGB(255, 120, 80))
	publish()
	if boss.hp <= 0 then
		finish(true)
	end
	return dealt
end

function Bosses.start()
	-- Bosses come where the players are: a random zone that someone is in.
	task.spawn(function()
		local rng = Random.new()
		while true do
			task.wait(Config.BossEverySeconds)
			if not current then
				local occupied: { Zones.Zone } = {}
				for _, player in Players:GetPlayers() do
					local character = player.Character
					local zone = character and Zones.At(character:GetPivot().Position)
					if zone and not table.find(occupied, zone) then
						table.insert(occupied, zone)
					end
				end
				if #occupied > 0 then
					spawn(occupied[rng:NextInteger(1, #occupied)])
				end
			end
		end
	end)
end

return Bosses
