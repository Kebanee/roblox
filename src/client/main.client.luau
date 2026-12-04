--!strict
-- Builds the interface and starts everything the player sees and does.
local Ambient = require(script.Parent.Ambient)
local Chest = require(script.Parent.Chest)
local Daily = require(script.Parent.Daily)
local Feel = require(script.Parent.Feel)
local FishIndex = require(script.Parent.FishIndex)
local Hud = require(script.Parent.Hud)
local Interact = require(script.Parent.Interact)
local Inventory = require(script.Parent.Inventory)
local Notifier = require(script.Parent.Notifier)
local Quests = require(script.Parent.Quests)
local Rod = require(script.Parent.Rod)
local RobuxShop = require(script.Parent.RobuxShop)
local Tutorial = require(script.Parent.Tutorial)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)
local ZoneList = require(script.Parent.ZoneList)

local panels = {
	Daglig = Daily.build(),
	Uppdrag = Quests.build(),
	Kistor = Chest.build(),
	["Förråd"] = Inventory.build(),
	Zoner = ZoneList.build(),
	Index = FishIndex.build(),
	Butik = RobuxShop.build(),
}

Hud.build({
	{
		text = "Daglig",
		color = Color3.fromRGB(230, 90, 140),
		frame = panels.Daglig,
		badge = function(state)
			return if Daily.canClaim(state) then "!" else ""
		end,
	},
	{
		text = "Uppdrag",
		color = Color3.fromRGB(120, 100, 230),
		frame = panels.Uppdrag,
		badge = function(state)
			local ready = Quests.ready(state)
			return if ready > 0 then tostring(ready) else ""
		end,
	},
	{ text = "Kistor", color = Color3.fromRGB(200, 130, 30), frame = panels.Kistor },
	{ text = "Förråd", color = Ui.Colors.Accent, frame = panels["Förråd"] },
	{ text = "Zoner", color = Color3.fromRGB(60, 160, 120), frame = panels.Zoner },
	{ text = "Index", color = Color3.fromRGB(70, 140, 200), frame = panels.Index },
	{ text = "Butik", color = Color3.fromRGB(0, 170, 90), frame = panels.Butik },
})
Rod.start()
Notifier.start()
Tutorial.start()
Interact.start(panels)
Ambient.start()
Feel.start()
Sounds.startMusic()
