--!strict
-- Step-by-step hints for a new player until their first catch.
local State = require(script.Parent.State)
local Rod = require(script.Parent.Rod)
local Ui = require(script.Parent.Ui)

local Tutorial = {}

function Tutorial.start()
	local hint = Ui.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(620, 44),
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.15,
		TextColor3 = Ui.Colors.Gold,
		Visible = false,
		Parent = Ui.Screen,
	})
	Ui.corner(10).Parent = hint
	Ui.padding(6).Parent = hint

	task.spawn(function()
		while true do
			local state = State.current
			if state and state.tutorialDone then
				hint.Visible = false
				return
			end
			local phase = Rod.phase()
			local text
			if not Rod.holding() and phase == "idle" then
				text = "Tryck 1 (eller på spöet nere till vänster) för att ta fram spöet"
			elseif phase == "idle" or phase == "casting" then
				text = "Gå till kanten av ön, titta ut mot vattnet och klicka"
			elseif phase == "waiting" then
				text = "Vänta … klicka INTE när det bara nafsar. Vänta på !"
			elseif phase == "bite" then
				text = "KLICKA NU!"
			elseif phase == "reeling" then
				text = "Håll inne så att fisken stannar i det gröna fältet!"
			else
				text = ""
			end
			hint.Text = text
			hint.Visible = state ~= nil and text ~= ""
			task.wait(0.2)
		end
	end)
end

return Tutorial
