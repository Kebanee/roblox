--!strict
-- Fish now and then leap out of the water near the player, so the sea feels alive.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ItemModels = require(ReplicatedStorage.Shared.ItemModels)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Zones = require(ReplicatedStorage.Shared.Zones)

local player = Players.LocalPlayer
local rng = Random.new()

local function splash(at: Vector3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = at
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(Color3.fromRGB(210, 240, 255))
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Size = NumberSequence.new(0.4, 0.05)
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.Speed = NumberRange.new(6, 10)
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -35, 0)
	emitter.Parent = p
	p.Parent = Workspace
	emitter:Emit(12)
	task.delay(1, function()
		p:Destroy()
	end)
end

local function jump(zone: Zones.Zone)
	local angle = rng:NextNumber(0, math.pi * 2)
	local radius = rng:NextNumber(Zones.IslandRadius + 8, Zones.IslandRadius + 50)
	local from = zone.position + Vector3.new(math.cos(angle) * radius, -0.5, math.sin(angle) * radius)
	local dir = Vector3.new(-math.sin(angle), 0, math.cos(angle)) * rng:NextNumber(4, 7)
	local to = from + dir
	local rarity = Roll.weighted(Roll.fishWeights(0), rng)
	local fish = ItemModels.anchor(ItemModels.fish(rarity))
	fish:ScaleTo(0.7)
	fish.Parent = Workspace
	splash(from + Vector3.new(0, 0.5, 0))
	local start = os.clock()
	local duration = 0.9
	local heading = math.atan2(-dir.Z, dir.X)
	while os.clock() - start < duration do
		local a = (os.clock() - start) / duration
		local pos = from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * 4, 0)
		-- Nose up on the way up, nose down on the way down.
		fish:PivotTo(CFrame.new(pos) * CFrame.Angles(0, heading, (0.5 - a) * 1.6))
		RunService.RenderStepped:Wait()
	end
	splash(to + Vector3.new(0, 0.5, 0))
	fish:Destroy()
end

local Ambient = {}

function Ambient.start()
	task.spawn(function()
		while true do
			task.wait(rng:NextNumber(3, 7))
			local character = player.Character
			if character then
				local zone = Zones.At(character:GetPivot().Position)
				if zone then
					task.spawn(jump, zone)
				end
			end
		end
	end)
end

return Ambient
