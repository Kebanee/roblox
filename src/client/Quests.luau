--!strict
-- Today's three quests with progress bars.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Day = require(ReplicatedStorage.Shared.Day)
local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local claimRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ClaimQuest") :: RemoteFunction

local Quests = {}

-- Number of finished quests whose reward has not been collected.
function Quests.ready(state: Types.State): number
	local q = state.quests
	if q.day ~= Day.today() then
		return 0
	end
	local count = 0
	for i in Config.Quests do
		if not q.claimed[i] and (q.progress[i] or 0) >= (q.targets[i] or math.huge) then
			count += 1
		end
	end
	return count
end

function Quests.build(): Frame
	local panel = Ui.panel("Dagens uppdrag", UDim2.fromOffset(560, 120 + #Config.Quests * 92))
	Ui.new("UIListLayout", { Padding = UDim.new(0, 10), Parent = panel.content })

	type Row = { text: TextLabel, fill: Frame, button: TextButton }
	local rows: { Row } = {}
	for i in Config.Quests do
		local frame: Frame = Ui.new("Frame", {
			Size = UDim2.new(1, 0, 0, 82),
			BackgroundColor3 = Ui.Colors.Card,
			Parent = panel.content,
		}, { Ui.corner(10), Ui.padding(10) })
		local text = Ui.label({
			Size = UDim2.fromScale(0.68, 0.45),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		local bar: Frame = Ui.new("Frame", {
			Size = UDim2.fromScale(0.68, 0.3),
			Position = UDim2.fromScale(0, 0.62),
			BackgroundColor3 = Color3.fromRGB(16, 20, 30),
			Parent = frame,
		}, { Ui.corner(6) })
		local fill: Frame = Ui.new("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Ui.Colors.Good,
			Parent = bar,
		}, { Ui.corner(6) })
		local button = Ui.button("", Ui.Colors.Good, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromScale(0.28, 0.8),
			Parent = frame,
		})
		button.Activated:Connect(function()
			local answer: Types.ActionResult = claimRemote:InvokeServer(i)
			Ui.toast(answer.reason or "", if answer.ok then Ui.Colors.Gold else Ui.Colors.Bad)
		end)
		rows[i] = { text = text, fill = fill, button = button }
	end

	Ui.label({
		Text = "Nya uppdrag varje dag.",
		Font = Enum.Font.Gotham,
		TextColor3 = Ui.Colors.Muted,
		Size = UDim2.new(1, 0, 0, 24),
		Parent = panel.content,
	})

	State.observe(function(state)
		local q = state.quests
		local current = q.day == Day.today()
		for i, quest in Config.Quests do
			local row = rows[i]
			local target = if current then q.targets[i] or quest.target else quest.target
			local progress = if current then q.progress[i] or 0 else 0
			local claimed = current and q.claimed[i] == true
			row.text.Text = string.format(quest.text, target)
			row.fill.Size = UDim2.fromScale(math.clamp(progress / target, 0, 1), 1)
			if claimed then
				row.button.Text = "Klart"
				row.button.BackgroundColor3 = Ui.Colors.Card
			elseif progress >= target then
				row.button.Text = `Hämta {q.rewards[i] or quest.reward}`
				row.button.BackgroundColor3 = Ui.Colors.Good
			else
				row.button.Text = `{progress}/{target}`
				row.button.BackgroundColor3 = Ui.Colors.Card
			end
		end
	end)

	return panel.frame
end

return Quests
