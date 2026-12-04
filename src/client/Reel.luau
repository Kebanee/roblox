--!strict
-- The reeling minigame after a fish is hooked. Hold the mouse button, touch
-- the screen or hold space to push the green zone right; let go and it slides
-- back. Keep the fish inside the zone until the bar is full. Rarer fish dart
-- around faster; better rods give a wider zone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Ui = require(script.Parent.Ui)

local BAR_WIDTH = 440
local PUSH = 2.4 -- how hard holding pushes the zone (bar widths per second²)
local MAX_SPEED = 1.3

local running = false
local cancelled = false

local Reel = {}

-- Stops a running minigame; play() then returns nil.
function Reel.cancel()
	cancelled = true
end

function Reel.active(): boolean
	return running
end

-- Runs the minigame and returns true (landed), false (lost) or nil (cancelled).
function Reel.play(tier: number, zoneSize: number, boss: boolean?): boolean?
	running = true
	cancelled = false
	local rarity = Rarity.Order[tier + 1] or Rarity.Order[1]
	local rng = Random.new()

	local box: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -130),
		Size = UDim2.fromOffset(BAR_WIDTH + 20, 116),
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.1,
		Parent = Ui.Screen,
	}, { Ui.corner(12), Ui.new("UIStroke", { Color = rarity.color, Thickness = 3 }) })
	Ui.label({
		Text = if boss
			then "BOSS! Håll den i det gröna för att träffa!"
			elseif UserInputService.TouchEnabled then "Håll fingret på skärmen för att veva!"
			else "Håll inne musknappen för att veva!",
		TextColor3 = if boss then Color3.fromRGB(255, 90, 80) else Ui.Colors.Text,
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.fromOffset(BAR_WIDTH, 26),
		Parent = box,
	})
	local bar: Frame = Ui.new("Frame", {
		Position = UDim2.fromOffset(10, 38),
		Size = UDim2.fromOffset(BAR_WIDTH, 40),
		BackgroundColor3 = Color3.fromRGB(20, 60, 90),
		ClipsDescendants = true,
		Parent = box,
	}, { Ui.corner(8) })
	local zone: Frame = Ui.new("Frame", {
		Size = UDim2.fromScale(zoneSize, 1),
		BackgroundColor3 = Ui.Colors.Good,
		BackgroundTransparency = 0.25,
		Parent = bar,
	}, { Ui.corner(8) })
	local fish: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = rarity.color,
		ZIndex = 3,
		Parent = bar,
	}, { Ui.corner(14), Ui.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })
	local track: Frame = Ui.new("Frame", {
		Position = UDim2.fromOffset(10, 88),
		Size = UDim2.fromOffset(BAR_WIDTH, 14),
		BackgroundColor3 = Color3.fromRGB(16, 20, 30),
		Parent = box,
	}, { Ui.corner(7) })
	local fill: Frame = Ui.new("Frame", {
		Size = UDim2.fromScale(Config.ReelStartProgress, 1),
		BackgroundColor3 = Ui.Colors.Gold,
		Parent = track,
	}, { Ui.corner(7) })

	local holding = false
	local function isPress(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space
	end
	local began = UserInputService.InputBegan:Connect(function(input)
		if isPress(input) then
			holding = true
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if isPress(input) then
			holding = false
		end
	end)

	local zonePos = 0.5 - zoneSize / 2
	local zoneVel = 0
	local fishPos = 0.5
	local fishTarget = 0.5
	local fishSpeed = Config.ReelFishSpeed + tier * Config.ReelFishSpeedPerTier
	local progress = Config.ReelStartProgress
	local result: boolean? = nil

	while true do
		local dt = RunService.RenderStepped:Wait()
		if cancelled then
			result = nil
			break
		end

		zoneVel = math.clamp(zoneVel + (if holding then PUSH else -PUSH) * dt, -MAX_SPEED, MAX_SPEED)
		zonePos += zoneVel * dt
		if zonePos < 0 then
			zonePos, zoneVel = 0, math.max(0, -zoneVel * 0.3)
		elseif zonePos > 1 - zoneSize then
			zonePos, zoneVel = 1 - zoneSize, math.min(0, -zoneVel * 0.3)
		end

		-- The fish darts to new spots; rare fish change their mind more often.
		if math.abs(fishTarget - fishPos) < 0.02 or rng:NextNumber() < dt * (0.6 + tier * 0.4) then
			fishTarget = rng:NextNumber(0.04, 0.96)
		end
		local step = fishSpeed * dt
		fishPos += math.clamp(fishTarget - fishPos, -step, step)

		local inside = fishPos >= zonePos and fishPos <= zonePos + zoneSize
		progress += (if inside then Config.ReelGainPerSecond else -Config.ReelLossPerSecond) * dt

		zone.Position = UDim2.fromScale(zonePos, 0)
		zone.BackgroundColor3 = if inside then Ui.Colors.Good else Color3.fromRGB(200, 170, 60)
		fish.Position = UDim2.fromScale(fishPos, 0.5)
		fish.Rotation = math.sin(os.clock() * 20) * 15
		fill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)

		if progress >= 1 then
			result = true
			break
		elseif progress <= 0 then
			result = false
			break
		end
	end

	began:Disconnect()
	ended:Disconnect()
	box:Destroy()
	running = false
	return result
end

return Reel
