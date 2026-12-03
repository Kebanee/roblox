--!strict
-- Builds the interface and hooks up the rod.
local Chest = require(script.Parent.Chest)
local Hud = require(script.Parent.Hud)
local Inventory = require(script.Parent.Inventory)
local Rod = require(script.Parent.Rod)
local ZoneList = require(script.Parent.ZoneList)

Hud.build({
	chest = Chest.build(),
	inventory = Inventory.build(),
	zones = ZoneList.build(),
})
Rod.start()
