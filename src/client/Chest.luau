--!strict
-- The chest panel: shows the odds, asks the server to open a chest, then
-- scrolls a strip of items that stops on what the server picked.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Types = require(ReplicatedStorage.Shared.Types)
local Ui = require(script.Parent.Ui)

local openRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("OpenChest") :: RemoteFunction

local CARD_WIDTH = 120
local GAP = 8
local CARD_COUNT = 50
local WINNER_INDEX = 44
local ROLL_SECONDS = 5.5

local KIND_LABEL = { Rod = "Spö", Lure = "Bete" }

local rng = Random.new()

-- Items in the chest, grouped by rarity, for filling the strip.
local chestItems: { [string]: { Items.Item } } = {}
for _, item in Items.List do
	if item.inChest then
		chestItems[item.rarity] = chestItems[item.rarity] or {}
		table.insert(chestItems[item.rarity], item)
	end
end

local function card(item: Items.Item): Frame
	local tier = Rarity.ByName[item.rarity]
	return Ui.itemCard(item.name, `{tier.label} {KIND_LABEL[item.kind]}`, tier.color, UDim2.fromOffset(CARD_WIDTH, 110))
end

local Chest = {}

function Chest.build(): Frame
	local panel = Ui.panel("Fiskekista", UDim2.fromOffset(680, 400))
	local content = panel.content

	-- Odds, as the game design promises players can see them.
	local odds: Frame = Ui.new("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		Parent = content,
	}, {
		Ui.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 14),
		}),
	})
	for _, tier in Rarity.Order do
		Ui.label({
			Text = `{tier.label} {Config.ChestOdds[tier.name]}%`,
			TextColor3 = tier.color,
			Size = UDim2.fromOffset(110, 24),
			Parent = odds,
		})
	end

	local window: Frame = Ui.new("Frame", {
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 0, 130),
		BackgroundColor3 = Color3.fromRGB(16, 20, 30),
		ClipsDescendants = true,
		Parent = content,
	}, { Ui.corner(10) })
	local strip: Frame = Ui.new("Frame", {
		Size = UDim2.new(0, CARD_COUNT * (CARD_WIDTH + GAP), 1, 0),
		BackgroundTransparency = 1,
		Parent = window,
	})
	Ui.new("Frame", {
		Name = "Marker",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 4, 1, 0),
		BackgroundColor3 = Ui.Colors.Gold,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = window,
	})

	local result = Ui.label({
		Text = "Öppna en kista för att få spön och beten.",
		Position = UDim2.fromOffset(0, 188),
		Size = UDim2.new(1, 0, 0, 34),
		Parent = content,
	})

	local open = Ui.button(`Öppna ({Config.ChestPrice} mynt)`, Color3.fromRGB(200, 130, 30), {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(260, 52),
		Parent = content,
	})

	local rolling = false
	open.Activated:Connect(function()
		if rolling then
			return
		end
		rolling = true
		local answer: Types.ChestResult = openRemote:InvokeServer()
		if not answer.ok or not answer.itemId then
			Ui.toast(answer.reason or "Det gick inte.", Ui.Colors.Bad)
			rolling = false
			return
		end
		local won = Items.ById[answer.itemId]

		-- Fresh strip: random filler by the real odds, the server's pick at WINNER_INDEX.
		strip:ClearAllChildren()
		for i = 1, CARD_COUNT do
			local item = won
			if i ~= WINNER_INDEX then
				local rarity = Roll.weighted(Config.ChestOdds, rng)
				item = Roll.pick(chestItems[rarity], rng)
			end
			local c = card(item)
			c.Position = UDim2.fromOffset((i - 1) * (CARD_WIDTH + GAP), 10)
			c.Parent = strip
		end
		strip.Position = UDim2.fromOffset(0, 0)
		result.Text = ""

		-- Stop somewhere inside the winning card, not always dead centre.
		local winnerCentre = (WINNER_INDEX - 1) * (CARD_WIDTH + GAP) + CARD_WIDTH / 2
		local jitter = rng:NextNumber(-CARD_WIDTH * 0.4, CARD_WIDTH * 0.4)
		local finalX = -(winnerCentre + jitter - window.AbsoluteSize.X / 2)
		local tween = TweenService:Create(
			strip,
			TweenInfo.new(ROLL_SECONDS, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = UDim2.fromOffset(finalX, 0) }
		)
		tween:Play()
		tween.Completed:Wait()

		local tier = Rarity.ByName[won.rarity]
		result.TextColor3 = tier.color
		if answer.duplicate then
			result.Text = `{tier.label}: {won.name}! Du hade den redan, +{answer.refund} mynt.`
		else
			result.Text = `{tier.label}: {won.name}! Utrusta den i förrådet.`
		end
		rolling = false
	end)

	return panel.frame
end

return Chest
