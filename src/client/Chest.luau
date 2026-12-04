--!strict
-- The chest panel: pick the rod chest or the lure chest, see the odds, ask the
-- server to open it, then watch a strip of items stop on what the server picked.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Types = require(ReplicatedStorage.Shared.Types)
local ItemView = require(script.Parent.ItemView)
local Juice = require(script.Parent.Juice)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local openRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("OpenChest") :: RemoteFunction

local CARD_WIDTH = 120
local GAP = 8
local CARD_COUNT = 50
local WINNER_INDEX = 44
local ROLL_SECONDS = 5.5

local KIND_LABEL = { Rod = "Spö", Lure = "Bete" }

local rng = Random.new()

-- Chest items grouped by "<kind>/<rarity>", for filling the strip.
local chestItems: { [string]: { Items.Item } } = {}
for _, item in Items.List do
	if item.inChest then
		local key = `{item.kind}/{item.rarity}`
		chestItems[key] = chestItems[key] or {}
		table.insert(chestItems[key], item)
	end
end

local function card(item: Items.Item): Frame
	local tier = Rarity.ByName[item.rarity]
	return Ui.itemCard(
		item.name,
		`{tier.label} {KIND_LABEL[item.kind]}`,
		tier.color,
		UDim2.fromOffset(CARD_WIDTH, 110),
		ItemView.item(item.id)
	)
end

local Chest = {}

function Chest.build(): Frame
	local panel = Ui.panel("Kistor", UDim2.fromOffset(680, 460))
	local content = panel.content
	local chest = Config.Chests[1]

	-- One button per chest; the chosen one is highlighted.
	local choices: Frame = Ui.new("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		Parent = content,
	}, {
		Ui.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 12),
		}),
	})
	local choiceButtons: { [string]: TextButton } = {}
	for _, option in Config.Chests do
		choiceButtons[option.id] = Ui.button(option.name, Ui.Colors.Card, {
			Size = UDim2.fromOffset(220, 44),
			Parent = choices,
		})
	end

	-- Odds, as the game design promises players can see them.
	local odds: Frame = Ui.new("Frame", {
		Position = UDim2.fromOffset(0, 54),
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
		Position = UDim2.fromOffset(0, 92),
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
		Text = "",
		Position = UDim2.fromOffset(0, 236),
		Size = UDim2.new(1, 0, 0, 34),
		Parent = content,
	})

	local open = Ui.button("", Color3.fromRGB(200, 130, 30), {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(260, 52),
		Parent = content,
	})

	local rolling = false
	local function choose(option: typeof(chest))
		if rolling then
			return
		end
		chest = option
		for id, button in choiceButtons do
			button.BackgroundColor3 = if id == option.id then Ui.Colors.Accent else Ui.Colors.Card
		end
		open.Text = `Öppna {option.name} ({option.price} mynt)`
		result.TextColor3 = Ui.Colors.Text
		result.Text = if option.kind == "Rod"
			then "Spön: snabbare napp och mer tur."
			else "Beten: mer tur och fler mynt per fisk."
	end
	for _, option in Config.Chests do
		choiceButtons[option.id].Activated:Connect(function()
			choose(option)
		end)
	end
	choose(chest)

	open.Activated:Connect(function()
		if rolling then
			return
		end
		rolling = true
		local answer: Types.ChestResult = openRemote:InvokeServer(chest.id)
		if not answer.ok or not answer.itemId then
			Ui.toast(answer.reason or "Det gick inte.", Ui.Colors.Bad)
			rolling = false
			return
		end
		local won = Items.ById[answer.itemId]

		-- Fresh strip: random filler by the real odds, the server's pick at WINNER_INDEX.
		strip:ClearAllChildren()
		local winnerCard: Frame? = nil
		for i = 1, CARD_COUNT do
			local item = won
			if i ~= WINNER_INDEX then
				local rarity = Roll.weighted(Config.ChestOdds, rng)
				item = Roll.pick(chestItems[`{chest.kind}/{rarity}`], rng)
			end
			local c = card(item)
			c.Position = UDim2.fromOffset((i - 1) * (CARD_WIDTH + GAP), 10)
			c.Parent = strip
			if i == WINNER_INDEX then
				winnerCard = c
			end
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
		-- Tick every time a card passes the middle, like a case opening.
		local lastCard = -1
		while tween.PlaybackState == Enum.PlaybackState.Playing do
			local middle = -strip.Position.X.Offset + window.AbsoluteSize.X / 2
			local passing = math.floor(middle / (CARD_WIDTH + GAP))
			if passing ~= lastCard then
				lastCard = passing
				Sounds.play("Tick")
			end
			RunService.RenderStepped:Wait()
		end

		-- The winning card grows and glows; rarer wins glow longer.
		if winnerCard then
			local tierOfWin = Rarity.ByName[won.rarity]
			local scale = Instance.new("UIScale")
			scale.Parent = winnerCard
			winnerCard.ZIndex = 4
			TweenService
				:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.12 })
				:Play()
			local stroke = winnerCard:FindFirstChildOfClass("UIStroke")
			if stroke then
				TweenService
					:Create(
						stroke,
						TweenInfo.new(
							0.4,
							Enum.EasingStyle.Sine,
							Enum.EasingDirection.InOut,
							2 + tierOfWin.tier * 2,
							true
						),
						{ Thickness = 7 }
					)
					:Play()
			end
		end

		local tier = Rarity.ByName[won.rarity]
		Sounds.play(if tier.tier >= 3 then "Fanfare" else "Coin")
		if tier.tier >= 4 then
			Juice.confetti()
		end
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
