--!strict
-- Creates every remote in ReplicatedStorage.Remotes. The client waits for them by name.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function fn(name: string): RemoteFunction
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
	return remote
end

local function event(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

local Remotes = {
	GetState = fn("GetState"),
	Cast = fn("Cast"),
	Hook = fn("Hook"),
	-- Server to client: the fish bites now, click to hook it.
	Bite = event("Bite"),
	-- Server to client: the cast ended without a catch (reason as text).
	CastEnded = event("CastEnded"),
	OpenChest = fn("OpenChest"),
	Equip = fn("Equip"),
	UnlockZone = fn("UnlockZone"),
	Travel = fn("Travel"),
	StateChanged = event("StateChanged"),
}

folder.Parent = ReplicatedStorage

return Remotes
