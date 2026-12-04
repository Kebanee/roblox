--!strict
-- Lists owned rods and lures and lets the player equip them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Shared.Items)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local ItemView = require(script.Parent.ItemView)
local Ui = require(script.Parent.Ui)

local equipRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Equip") :: RemoteFunction

local function describe(item: Items.Item): string
	if item.kind == "Rod" then
		return `Fart ×{item.speed} · Tur +{math.round(item.luck * 100)}%`
	end
	return `Tur +{math.round(item.luck * 100)}% · Värde ×{item.value}`
end

local Inventory = {}

function Inventory.build(): Frame
	local panel = Ui.panel("Förråd", UDim2.fromOffset(700, 460))
	local list: ScrollingFrame = Ui.new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Parent = panel.content,
	}, {
		Ui.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(160, 196),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	-- Only rebuild when what you own or wear changes, not on every coin.
	local lastKey = ""
	local function render(state: Types.State)
		local parts = { state.rod, state.lure }
		for _, item in Items.List do
			if state.owned[item.id] then
				table.insert(parts, item.id)
			end
		end
		local key = table.concat(parts, ",")
		if key == lastKey then
			return
		end
		lastKey = key
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		-- Rods first, then lures; rarest first within each.
		for index, item in Items.List do
			if state.owned[item.id] then
				local tier = Rarity.ByName[item.rarity]
				local kindOrder = if item.kind == "Rod" then 0 else 100
				local cell: Frame = Ui.new("Frame", {
					BackgroundTransparency = 1,
					LayoutOrder = kindOrder + (4 - tier.tier) * 10 + index,
					Parent = list,
				})
				local c = Ui.itemCard(
					item.name,
					describe(item),
					tier.color,
					UDim2.new(1, 0, 0, 148),
					ItemView.item(item.id, true)
				)
				c.Parent = cell
				local equipped = state.rod == item.id or state.lure == item.id
				local button = Ui.button(
					if equipped then "Utrustad" else "Utrusta",
					if equipped then Ui.Colors.Good else Ui.Colors.Accent,
					{
						Position = UDim2.fromOffset(0, 154),
						Size = UDim2.new(1, 0, 0, 38),
						Parent = cell,
					}
				)
				button.Activated:Connect(function()
					if equipped then
						return
					end
					local answer: Types.ActionResult = equipRemote:InvokeServer(item.id)
					if not answer.ok then
						Ui.toast(answer.reason or "Det gick inte.", Ui.Colors.Bad)
					end
				end)
			end
		end
	end
	State.observe(render)

	return panel.frame
end

return Inventory
