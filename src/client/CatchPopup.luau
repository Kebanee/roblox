--!strict
-- The card that pops up after a catch: the fish spinning in 3D, its rarity,
-- the coins, and a "Ny art!" ribbon the first time. Rarer fish glow more.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Types = require(ReplicatedStorage.Shared.Types)
local ItemView = require(script.Parent.ItemView)
local Juice = require(script.Parent.Juice)
local Ui = require(script.Parent.Ui)

local current: Frame? = nil

local CatchPopup = {}

function CatchPopup.show(result: Types.CatchResult)
	if current then
		current:Destroy()
	end
	local tier = Rarity.ByName[result.rarity or "Common"]
	-- Epic and rarer get spinning light rays behind the card.
	local rays = if tier.tier >= 2
		then Juice.rays(UDim2.fromScale(0.5, 0.32), tier.color, 420 + tier.tier * 60)
		else nil
	local card: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.32),
		Size = UDim2.fromOffset(300, 250),
		BackgroundColor3 = Ui.Colors.Panel,
		Parent = Ui.Screen,
	}, {
		Ui.corner(16),
		Ui.padding(10),
		Ui.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(tier.color:Lerp(Ui.Colors.Panel, 0.55), Ui.Colors.Panel),
		}),
	})
	current = card
	if rays then
		local raysScale: UIScale = Ui.new("UIScale", { Scale = 0, Parent = rays })
		TweenService
			:Create(raysScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
		card.Destroying:Once(function()
			rays:Destroy()
		end)
	end
	local stroke: UIStroke = Ui.new("UIStroke", { Color = tier.color, Thickness = 3 + tier.tier, Parent = card })
	local scale: UIScale = Ui.new("UIScale", { Scale = 0.3, Parent = card })

	local view = ItemView.fish(tier.name, false, true)
	view.Size = UDim2.fromScale(1, 0.5)
	view.Parent = card

	Ui.label({
		Text = result.fish or "",
		Font = Enum.Font.FredokaOne,
		Size = UDim2.fromScale(1, 0.15),
		Position = UDim2.fromScale(0, 0.5),
		Parent = card,
	})
	local size = string.format("%.1f", result.size or 1)
	Ui.label({
		Text = `{tier.label} · {size}×`,
		TextColor3 = tier.color,
		Size = UDim2.fromScale(1, 0.11),
		Position = UDim2.fromScale(0, 0.66),
		Parent = card,
	})
	Ui.label({
		Text = `+{result.coins} mynt`,
		TextColor3 = Ui.Colors.Gold,
		Size = UDim2.fromScale(1, 0.14),
		Position = UDim2.fromScale(0, 0.8),
		Parent = card,
	})
	if result.newFish then
		local ribbon = Ui.label({
			Text = `NY ART! +{result.bonus}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.85, 0.04),
			Size = UDim2.fromOffset(150, 30),
			Rotation = 12,
			BackgroundColor3 = Ui.Colors.Bad,
			BackgroundTransparency = 0,
			ZIndex = 3,
			Parent = card,
		})
		Ui.corner(8).Parent = ribbon
	end

	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	if tier.tier >= 3 then
		-- Legendary and Mythical pulse.
		TweenService:Create(
			stroke,
			TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Thickness = 10 }
		):Play()
	end

	local stay = 2 + tier.tier * 0.5
	task.delay(stay, function()
		if current ~= card then
			return
		end
		local out = TweenService:Create(
			scale,
			TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In),
			{ Scale = 0 }
		)
		out:Play()
		out.Completed:Wait()
		card:Destroy()
		if current == card then
			current = nil
		end
	end)
end

return CatchPopup
