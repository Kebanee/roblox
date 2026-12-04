--!strict
-- The fish index: every species per zone, hidden until you have caught it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Zones = require(ReplicatedStorage.Shared.Zones)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local FishIndex = {}

function FishIndex.build(): Frame
	local panel = Ui.panel("Fiskeindex", UDim2.fromOffset(720, 520))
	local list: ScrollingFrame = Ui.new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Parent = panel.content,
	}, { Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	type Cell = { name: TextLabel, count: TextLabel, stroke: UIStroke }
	local cells: { [string]: Cell } = {}
	local headers: { [string]: TextLabel } = {}

	for zoneIndex, zone in Zones.List do
		headers[zone.id] = Ui.label({
			Size = UDim2.new(1, 0, 0, 28),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.Colors.Gold,
			LayoutOrder = zoneIndex * 2,
			Parent = list,
		})
		local grid: Frame = Ui.new("Frame", {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = zoneIndex * 2 + 1,
			Parent = list,
		}, {
			Ui.new("UIGridLayout", {
				CellSize = UDim2.fromOffset(108, 70),
				CellPadding = UDim2.fromOffset(6, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for fishIndex, fish in zone.fish do
			local stroke: UIStroke = Ui.new("UIStroke", { Thickness = 2 })
			local frame: Frame = Ui.new("Frame", {
				BackgroundColor3 = Ui.Colors.Card,
				LayoutOrder = fishIndex,
				Parent = grid,
			}, { Ui.corner(8), Ui.padding(4), stroke })
			local name = Ui.label({ Size = UDim2.fromScale(1, 0.55), Parent = frame })
			local count = Ui.label({
				Font = Enum.Font.Gotham,
				Size = UDim2.fromScale(1, 0.35),
				Position = UDim2.fromScale(0, 0.62),
				TextColor3 = Ui.Colors.Muted,
				Parent = frame,
			})
			cells[`{zone.id}/{fish.name}`] = { name = name, count = count, stroke = stroke }
		end
	end

	State.observe(function(state)
		for _, zone in Zones.List do
			local found = 0
			for _, fish in zone.fish do
				local key = `{zone.id}/{fish.name}`
				local caught = state.index[key]
				local cell = cells[key]
				local tier = Rarity.ByName[fish.rarity]
				cell.stroke.Color = tier.color
				if caught then
					found += 1
					cell.name.Text = fish.name
					cell.name.TextColor3 = tier.color
					cell.count.Text = `{caught} st`
				else
					cell.name.Text = "???"
					cell.name.TextColor3 = Ui.Colors.Muted
					cell.count.Text = tier.label
				end
			end
			headers[zone.id].Text = `{zone.name}  {found}/{#zone.fish}`
		end
	end)

	return panel.frame
end

return FishIndex
