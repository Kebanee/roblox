--!strict
-- Coins and points in the corner, and the buttons that open the panels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Hud = {}

function Hud.build(panels: { chest: Frame, inventory: Frame, zones: Frame })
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
	State.observe(function(state)
		coins.Text = `{state.coins} mynt`
		points.Text = `{state.points} poäng`
	end)

	local buttons: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(140, 3 * 56),
		BackgroundTransparency = 1,
		Parent = Ui.Screen,
	}, { Ui.new("UIListLayout", { Padding = UDim.new(0, 8) }) })

	local function add(text: string, color: Color3, frame: Frame)
		local button = Ui.button(text, color, { Size = UDim2.new(1, 0, 0, 48), Parent = buttons })
		button.Activated:Connect(function()
			Ui.toggle(frame)
		end)
	end
	add(`Kista ({Config.ChestPrice})`, Color3.fromRGB(200, 130, 30), panels.chest)
	add("Förråd", Ui.Colors.Accent, panels.inventory)
	add("Zoner", Color3.fromRGB(60, 160, 120), panels.zones)
end

return Hud
