--!strict
-- The daily reward: seven days in a row, opens by itself when there is
-- something to collect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Day = require(ReplicatedStorage.Shared.Day)
local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Zones)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local claimRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ClaimDaily") :: RemoteFunction

local Daily = {}

-- The streak day the next claim would land on.
local function nextStreak(state: Types.State): number
	if state.lastDaily == Day.today() - 1 then
		return state.streak % #Config.DailyRewards + 1
	end
	return 1
end

function Daily.canClaim(state: Types.State): boolean
	return state.lastDaily < Day.today()
end

function Daily.build(): Frame
	local count = #Config.DailyRewards
	local panel = Ui.panel("Daglig belöning", UDim2.fromOffset(640, 300))
	local days: Frame = Ui.new("Frame", {
		Size = UDim2.new(1, 0, 0, 120),
		BackgroundTransparency = 1,
		Parent = panel.content,
	}, {
		Ui.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 8),
		}),
	})
	local cells: { Frame } = {}
	local amounts: { TextLabel } = {}
	for i = 1, count do
		local cell: Frame = Ui.new("Frame", {
			Size = UDim2.fromOffset(78, 110),
			BackgroundColor3 = Ui.Colors.Card,
			LayoutOrder = i,
			Parent = days,
		}, { Ui.corner(10), Ui.padding(6), Ui.new("UIStroke", { Thickness = 2, Color = Ui.Colors.Card }) })
		Ui.label({ Text = `Dag {i}`, Size = UDim2.fromScale(1, 0.3), Parent = cell })
		amounts[i] = Ui.label({
			Size = UDim2.fromScale(1, 0.4),
			Position = UDim2.fromScale(0, 0.35),
			TextColor3 = Ui.Colors.Gold,
			Parent = cell,
		})
		if i == count then
			Ui.label({
				Text = "+ turboost",
				Font = Enum.Font.Gotham,
				Size = UDim2.fromScale(1, 0.22),
				Position = UDim2.fromScale(0, 0.78),
				TextColor3 = Ui.Colors.Good,
				Parent = cell,
			})
		end
		cells[i] = cell
	end

	local info = Ui.label({
		Position = UDim2.fromOffset(0, 130),
		Size = UDim2.new(1, 0, 0, 28),
		Font = Enum.Font.Gotham,
		TextColor3 = Ui.Colors.Muted,
		Parent = panel.content,
	})
	local claim = Ui.button("Hämta", Ui.Colors.Good, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(220, 48),
		Parent = panel.content,
	})

	local function render(state: Types.State)
		local best = Zones.BestMultiplier(state.zones)
		local claimable = Daily.canClaim(state)
		local current = if claimable then nextStreak(state) else state.streak
		for i, cell in cells do
			amounts[i].Text = `{Config.DailyRewards[i] * best}`
			local stroke = cell:FindFirstChildOfClass("UIStroke") :: UIStroke
			stroke.Color = if i == current then Ui.Colors.Gold else Ui.Colors.Card
			cell.BackgroundTransparency = if i < current or (i == current and not claimable) then 0.5 else 0
		end
		claim.Visible = claimable
		info.Text = if claimable
			then "Kom tillbaka varje dag för att hålla igång serien."
			else "Hämtad! Nästa belöning i morgon."
	end
	State.observe(render)

	claim.Activated:Connect(function()
		local answer: Types.ActionResult = claimRemote:InvokeServer()
		Ui.toast(answer.reason or "", if answer.ok then Ui.Colors.Gold else Ui.Colors.Bad)
	end)

	-- Open by itself once, the first time we learn there is a reward waiting.
	local opened = false
	State.observe(function(state)
		if not opened and Daily.canClaim(state) then
			opened = true
			if not panel.frame.Visible then
				Ui.toggle(panel.frame)
			end
		end
	end)

	return panel.frame
end

return Daily
