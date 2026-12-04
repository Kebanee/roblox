--!strict
-- Coins and points in the corner, and the buttons that open the panels.
-- Buttons show a "!" when something is waiting there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

export type Entry = {
	text: string,
	color: Color3,
	frame: Frame,
	-- Returns a badge text ("" for none) for the current state.
	badge: ((Types.State) -> string)?,
}

local Hud = {}

function Hud.build(entries: { Entry })
	local stats: Frame = Ui.new("Frame", {
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(230, 76),
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.15,
		Parent = Ui.Screen,
	}, { Ui.corner(12), Ui.padding(8) })
	local coins = Ui.label({ Size = UDim2.fromScale(1, 0.55), TextColor3 = Ui.Colors.Gold, Parent = stats })
	local points = Ui.label({
		Size = UDim2.fromScale(1, 0.4),
		Position = UDim2.fromScale(0, 0.6),
		TextColor3 = Ui.Colors.Muted,
		Font = Enum.Font.Gotham,
		Parent = stats,
	})
	-- The coin count rolls up to its new value and the label bumps.
	local shown = Instance.new("NumberValue")
	shown.Changed:Connect(function(value)
		coins.Text = `{math.floor(value)} mynt`
	end)
	local bump: UIScale = Ui.new("UIScale", { Parent = coins })
	State.observe(function(state)
		points.Text = `{state.points} poäng`
		if state.coins > shown.Value then
			bump.Scale = 1.2
			TweenService:Create(bump, TweenInfo.new(0.3), { Scale = 1 }):Play()
		end
		TweenService:Create(shown, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Value = state.coins }):Play()
	end)

	local buttons: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 20),
		Size = UDim2.fromOffset(140, #entries * 50),
		BackgroundTransparency = 1,
		Parent = Ui.Screen,
	}, { Ui.new("UIListLayout", { Padding = UDim.new(0, 6) }) })

	for _, entry in entries do
		local button = Ui.button(entry.text, entry.color, { Size = UDim2.new(1, 0, 0, 44), Parent = buttons })
		button.Activated:Connect(function()
			Ui.toggle(entry.frame)
		end)
		local getBadge = entry.badge
		if getBadge then
			local badge = Ui.label({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.fromOffset(24, 24),
				BackgroundColor3 = Ui.Colors.Bad,
				BackgroundTransparency = 0,
				Visible = false,
				ZIndex = 3,
				Parent = button,
			})
			Ui.corner(12).Parent = badge
			State.observe(function(state)
				local text = getBadge(state)
				badge.Text = text
				badge.Visible = text ~= ""
			end)
		end
	end
end

return Hud
