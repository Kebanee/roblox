--!strict
-- Lists owned rods and lures with their level, and lets the player equip
-- and upgrade them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Shared.Items)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local ItemView = require(script.Parent.ItemView)
local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local equipRemote = remotes:WaitForChild("Equip") :: RemoteFunction
local upgradeRemote = remotes:WaitForChild("Upgrade") :: RemoteFunction

local function describe(item: Items.Item, level: number): string
	if item.kind == "Rod" then
		local s = Stats.rod(item.id, level)
		return `{s.depth} m · Tur +{math.round(s.luck * 100)}% · Kraft {s.power}`
	end
	local s = Stats.lure(item.id, level)
	return `Tur +{math.round(s.luck * 100)}% · Värde ×{string.format("%.2f", s.value)}`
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
			CellSize = UDim2.fromOffset(200, 196),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	-- Only rebuild when what you own or wear changes, not on every coin.
	local lastKey = ""
	local function render(state: Types.State)
		local parts = { state.rod, state.lure }
		for id, level in state.levels do
			table.insert(parts, `{id}={level}`)
		end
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
				local level = state.levels[item.id] or 1
				local c = Ui.itemCard(
					`{item.name}  Nv {level}`,
					describe(item, level),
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
						Size = UDim2.new(0.48, 0, 0, 38),
						Parent = cell,
					}
				)
				local cost = Stats.upgradeCost(item.id, level)
				local upgrade = Ui.button(if cost then `↑ {cost}` else "Max", Color3.fromRGB(200, 130, 30), {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, 0, 0, 154),
					Size = UDim2.new(0.48, 0, 0, 38),
					Parent = cell,
				})
				upgrade.Activated:Connect(function()
					if not cost then
						return
					end
					local answer: Types.ActionResult = upgradeRemote:InvokeServer(item.id)
					Ui.toast(answer.reason or "", if answer.ok then Ui.Colors.Gold else Ui.Colors.Bad)
				end)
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
