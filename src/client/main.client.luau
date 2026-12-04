--!strict
-- Builds the interface and hooks up the rod.
local Chest = require(script.Parent.Chest)
local Daily = require(script.Parent.Daily)
local FishIndex = require(script.Parent.FishIndex)
local Hud = require(script.Parent.Hud)
local Inventory = require(script.Parent.Inventory)
local Notifier = require(script.Parent.Notifier)
local Quests = require(script.Parent.Quests)
local Rod = require(script.Parent.Rod)
local RobuxShop = require(script.Parent.RobuxShop)
local Tutorial = require(script.Parent.Tutorial)
local Ui = require(script.Parent.Ui)
local ZoneList = require(script.Parent.ZoneList)

Hud.build({
	{
		text = "Daglig",
		color = Color3.fromRGB(230, 90, 140),
		frame = Daily.build(),
		badge = function(state)
			return if Daily.canClaim(state) then "!" else ""
		end,
	},
	{
		text = "Uppdrag",
		color = Color3.fromRGB(120, 100, 230),
		frame = Quests.build(),
		badge = function(state)
			local ready = Quests.ready(state)
			return if ready > 0 then tostring(ready) else ""
		end,
	},
	{ text = "Kistor", color = Color3.fromRGB(200, 130, 30), frame = Chest.build() },
	{ text = "Förråd", color = Ui.Colors.Accent, frame = Inventory.build() },
	{ text = "Zoner", color = Color3.fromRGB(60, 160, 120), frame = ZoneList.build() },
	{ text = "Index", color = Color3.fromRGB(70, 140, 200), frame = FishIndex.build() },
	{ text = "Butik", color = Color3.fromRGB(0, 170, 90), frame = RobuxShop.build() },
})
Rod.start()
Notifier.start()
Tutorial.start()
