--!strict
-- Everything that multiplies coins or adds luck, in one place, so fishing and
-- the client show the same numbers. Also counts friends in the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Events = require(script.Parent.Events)
local PlayerData = require(script.Parent.PlayerData)

type State = Types.State

local Boosts = {}

function Boosts.coinMultiplier(data: State): number
	local multiplier = 1
		+ math.min(data.friends, Config.FriendBonusMax) * Config.FriendBonusPerFriend
		+ data.rebirths * Config.RebirthCoinBonus
	if data.passes.VIP then
		multiplier *= Config.VipCoinMultiplier
	end
	return multiplier
end

function Boosts.luck(data: State, base: number): number
	local luck = base
	if data.passes.Lucky then
		luck += Config.LuckyPassLuck
	end
	if os.time() < data.boostUntil then
		luck += Config.BoostLuck
	end
	if Events.active() then
		luck += Config.EventLuck
	end
	return luck
end

function Boosts.addBoost(data: State, seconds: number)
	data.boostUntil = math.max(data.boostUntil, os.time()) + seconds
end

-- Recounts friends for everyone; called when someone joins or leaves.
local function recountFriends()
	local players = Players:GetPlayers()
	for _, player in players do
		local data = PlayerData.get(player)
		if data then
			local count = 0
			for _, other in players do
				if other ~= player and other.Parent then
					local ok, isFriend = pcall(function()
						return player:IsFriendsWith(other.UserId)
					end)
					if ok and isFriend then
						count += 1
					end
				end
			end
			if data.friends ~= count then
				data.friends = count
				PlayerData.changed(player)
			end
		end
	end
end

function Boosts.start()
	PlayerData.onLoaded(function()
		recountFriends()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(recountFriends)
	end)
end

return Boosts
