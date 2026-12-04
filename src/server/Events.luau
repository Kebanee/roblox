--!strict
-- A server-wide luck event on a fixed rhythm, so there is always something to
-- wait for. Clients read the attributes on ReplicatedStorage for the banner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)

local Events = {}

function Events.active(): boolean
	local endsAt = ReplicatedStorage:GetAttribute("EventEndsAt")
	return typeof(endsAt) == "number" and Workspace:GetServerTimeNow() < endsAt
end

function Events.start()
	task.spawn(function()
		while true do
			local now = Workspace:GetServerTimeNow()
			ReplicatedStorage:SetAttribute("EventStartsAt", now + Config.EventEverySeconds)
			task.wait(Config.EventEverySeconds)
			local endsAt = Workspace:GetServerTimeNow() + Config.EventLengthSeconds
			ReplicatedStorage:SetAttribute("EventEndsAt", endsAt)
			ReplicatedStorage:SetAttribute("EventName", Config.EventName)
			Remotes.Announce:FireAllClients(`{Config.EventName} har börjat! Extra tur för alla i 3 minuter.`)
			task.wait(Config.EventLengthSeconds)
		end
	end)
end

return Events
