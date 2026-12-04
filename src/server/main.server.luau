--!strict
-- Starts the game: world first, then data, then the systems that use it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Boosts = require(script.Parent.Boosts)
local Events = require(script.Parent.Events)
local Fishing = require(script.Parent.Fishing)
local Island = require(script.Parent.Island)
local Leaderboard = require(script.Parent.Leaderboard)
local Monetization = require(script.Parent.Monetization)
local PlayerData = require(script.Parent.PlayerData)
local Rewards = require(script.Parent.Rewards)
local Shop = require(script.Parent.Shop)
local World = require(script.Parent.World)

World.build(Island.Reserved)
Island.build()
PlayerData.start()
Boosts.start()
Events.start()
Rewards.start()
Monetization.start()
Fishing.start()
Shop.start()
Leaderboard.start()

print(`[server] {Config.GameName} started`)
