--!strict
-- Server-wide announcements, the event banner with its countdown, and a list
-- of the player's active boosts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Day = require(ReplicatedStorage.Shared.Day)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Zones = require(ReplicatedStorage.Shared.Zones)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local announceEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Announce") :: RemoteEvent

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local Notifier = {}

function Notifier.start()
	-- Announcements: big text under the event banner.
	local holder: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 220),
		Size = UDim2.fromOffset(700, 120),
		BackgroundTransparency = 1,
		Parent = Ui.Screen,
	}, { Ui.new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center }) })
	announceEvent.OnClientEvent:Connect(function(text: string, rarity: string?)
		local tier = rarity and Rarity.ByName[rarity]
		local label = Ui.label({
			Text = text,
			Font = Enum.Font.FredokaOne,
			TextColor3 = if tier then tier.color else Ui.Colors.Gold,
			TextStrokeTransparency = 0.2,
			Size = UDim2.new(1, 0, 0, 40),
			Parent = holder,
		})
		task.delay(4, function()
			local fade =
				TweenService:Create(label, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 })
			fade:Play()
			fade.Completed:Wait()
			label:Destroy()
		end)
	end)

	-- Event banner, top centre.
	local banner = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(460, 34),
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.2,
		Parent = Ui.Screen,
	})
	Ui.corner(10).Parent = banner

	-- Boss banner, under the event banner.
	local bossBanner = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 52),
		Size = UDim2.fromOffset(520, 34),
		BackgroundColor3 = Color3.fromRGB(70, 15, 15),
		BackgroundTransparency = 0.15,
		TextColor3 = Color3.fromRGB(255, 120, 100),
		Visible = false,
		Parent = Ui.Screen,
	})
	Ui.corner(10).Parent = bossBanner

	-- Active boosts, top right.
	local boosts = Ui.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 60),
		Size = UDim2.fromOffset(240, 110),
		TextScaled = false,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Ui.Colors.Good,
		TextStrokeTransparency = 0.5,
		Parent = Ui.Screen,
	})

	task.spawn(function()
		while true do
			local now = Day.now()
			local endsAt = ReplicatedStorage:GetAttribute("EventEndsAt")
			local startsAt = ReplicatedStorage:GetAttribute("EventStartsAt")
			local eventOn = typeof(endsAt) == "number" and now < endsAt
			if eventOn then
				banner.Text = `{Config.EventName}! Extra tur i {clock(endsAt - now)}`
				banner.TextColor3 = Ui.Colors.Gold
			elseif typeof(startsAt) == "number" then
				banner.Text = `{Config.EventName} om {clock(startsAt - now)}`
				banner.TextColor3 = Ui.Colors.Muted
			else
				banner.Text = ""
			end
			banner.Visible = banner.Text ~= ""

			local bossZone = ReplicatedStorage:GetAttribute("BossZone")
			local bossEnds = ReplicatedStorage:GetAttribute("BossEndsAt")
			if typeof(bossZone) == "string" and typeof(bossEnds) == "number" and Zones.ById[bossZone] then
				local hp = ReplicatedStorage:GetAttribute("BossHp") or 0
				local maxHp = ReplicatedStorage:GetAttribute("BossMaxHp") or 0
				local name = ReplicatedStorage:GetAttribute("BossName")
				bossBanner.Text = `BOSS: {name} vid {Zones.ById[bossZone].name}  {math.ceil(hp)}/{maxHp} HP · {clock(
					bossEnds - now
				)}`
				bossBanner.Visible = true
			else
				bossBanner.Visible = false
			end

			local lines = {}
			local state = State.current
			if state then
				if state.boostUntil > now then
					table.insert(lines, `Turboost {clock(state.boostUntil - now)}`)
				end
				if eventOn then
					table.insert(lines, `{Config.EventName}: extra tur`)
				end
				if state.passes.VIP then
					table.insert(lines, `VIP: {Config.VipCoinMultiplier}× mynt`)
				end
				if state.passes.Lucky then
					table.insert(lines, `Turpass: +{math.round(Config.LuckyPassLuck * 100)} % tur`)
				end
				if state.rebirths > 0 then
					table.insert(
						lines,
						`Återfödd {state.rebirths}: +{math.round(state.rebirths * Config.RebirthCoinBonus * 100)} % mynt`
					)
				end
				local friends = math.min(state.friends, Config.FriendBonusMax)
				if friends > 0 then
					table.insert(lines, `Vänner: +{math.round(friends * Config.FriendBonusPerFriend * 100)} % mynt`)
				end
			end
			boosts.Text = table.concat(lines, "\n")
			task.wait(1)
		end
	end)
end

return Notifier
