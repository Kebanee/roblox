--!strict
-- Lists the zones: unlock the ones you can afford, travel to the ones you have.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Zones)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local unlockRemote = remotes:WaitForChild("UnlockZone") :: RemoteFunction
local travelRemote = remotes:WaitForChild("Travel") :: RemoteFunction
local rebirthRemote = remotes:WaitForChild("Rebirth") :: RemoteFunction

local ZoneList = {}

function ZoneList.build(): Frame
	local panel = Ui.panel("Zoner", UDim2.fromOffset(520, 200 + #Zones.List * 78))
	Ui.new(
		"UIListLayout",
		{ Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = panel.content }
	)

	local buttons: { [string]: TextButton } = {}
	for zoneIndex, zone in Zones.List do
		local row: Frame = Ui.new("Frame", {
			Size = UDim2.new(1, 0, 0, 68),
			BackgroundColor3 = Ui.Colors.Card,
			LayoutOrder = zoneIndex,
			Parent = panel.content,
		}, { Ui.corner(10), Ui.padding(10) })
		Ui.label({
			Text = zone.name,
			Size = UDim2.fromScale(0.6, 0.55),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		Ui.label({
			Text = `Fiskar värda ×{zone.multiplier}`,
			Font = Enum.Font.Gotham,
			TextColor3 = Ui.Colors.Muted,
			Size = UDim2.fromScale(0.6, 0.4),
			Position = UDim2.fromScale(0, 0.6),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		local button = Ui.button("", Ui.Colors.Accent, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromScale(0.38, 1),
			Parent = row,
		})
		buttons[zone.id] = button

		button.Activated:Connect(function()
			local state = State.current
			if not state then
				return
			end
			local remote = if state.zones[zone.id] then travelRemote else unlockRemote
			local answer: Types.ActionResult = remote:InvokeServer(zone.id)
			if not answer.ok then
				Ui.toast(answer.reason or "Det gick inte.", Ui.Colors.Bad)
			elseif remote == travelRemote then
				panel.frame.Visible = false
				Ui.toast(`Välkommen till {zone.name}!`, Ui.Colors.Good)
			else
				Ui.toast(`{zone.name} upplåst!`, Ui.Colors.Good)
			end
		end)
	end

	-- Rebirth: start over with a permanent coin bonus.
	local rebirthRow: Frame = Ui.new("Frame", {
		Size = UDim2.new(1, 0, 0, 68),
		BackgroundColor3 = Color3.fromRGB(70, 30, 60),
		LayoutOrder = 1000,
		Parent = panel.content,
	}, { Ui.corner(10), Ui.padding(10), Ui.new("UIStroke", { Color = Color3.fromRGB(235, 40, 50), Thickness = 2 }) })
	local rebirthText = Ui.label({
		Size = UDim2.fromScale(0.6, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = rebirthRow,
	})
	local rebirthButton = Ui.button("Återföds", Color3.fromRGB(235, 40, 50), {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.38, 1),
		Parent = rebirthRow,
	})
	rebirthButton.Activated:Connect(function()
		local answer: Types.ActionResult = rebirthRemote:InvokeServer()
		Ui.toast(answer.reason or "", if answer.ok then Ui.Colors.Gold else Ui.Colors.Bad)
		if answer.ok then
			panel.frame.Visible = false
		end
	end)

	State.observe(function(state)
		local bonus = math.round(Config.RebirthCoinBonus * 100)
		rebirthText.Text =
			`Återfödelse {state.rebirths}: +{bonus} % mynt för alltid. Kostar {Config.RebirthPrice} mynt och alla zoner.`
		rebirthButton.BackgroundColor3 = if state.zones[Config.RebirthNeedsZone]
				and state.coins >= Config.RebirthPrice
			then Color3.fromRGB(235, 40, 50)
			else Ui.Colors.Card
		for _, zone in Zones.List do
			local button = buttons[zone.id]
			if state.zones[zone.id] then
				button.Text = "Res hit"
				button.BackgroundColor3 = Ui.Colors.Good
			else
				button.Text = `Lås upp ({zone.price})`
				button.BackgroundColor3 = if state.coins >= zone.price then Ui.Colors.Accent else Ui.Colors.Card
			end
		end
	end)

	return panel.frame
end

return ZoneList
