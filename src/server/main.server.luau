--!strict
-- Starts the game: world first, then data, then the systems that use it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fishing = require(script.Parent.Fishing)
local PlayerData = require(script.Parent.PlayerData)
local Shop = require(script.Parent.Shop)
local World = require(script.Parent.World)

World.build()
PlayerData.start()
Fishing.start()
Shop.start()

print(`[server] {Config.GameName} started`)
