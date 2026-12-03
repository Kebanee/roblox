--!strict
-- Casts when the player clicks with the rod and shows what they caught.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Types = require(ReplicatedStorage.Shared.Types)
local Ui = require(script.Parent.Ui)

local TOOL_NAME = "Fiskespö"

local castRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Cast") :: RemoteFunction
local waiting = false
local hooked: { [Tool]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function cast()
	if waiting then
		return
	end
	waiting = true
	Ui.toast("Väntar på napp …", Ui.Colors.Muted, 2)
	local result: Types.CastResult = castRemote:InvokeServer()
	waiting = false
	if not result.ok then
		Ui.toast(result.reason or "Det gick inte.", Ui.Colors.Bad)
		return
	end
	local tier = Rarity.ByName[result.rarity or "Common"]
	local size = string.format("%.1f", result.size or 1)
	Ui.toast(`{tier.label}: {result.fish} ({size}×)  +{result.coins} mynt`, tier.color, 3.5)
end

local function hook(child: Instance)
	if child:IsA("Tool") and child.Name == TOOL_NAME and not hooked[child] then
		hooked[child] = true
		child.Activated:Connect(cast)
	end
end

local Rod = {}

function Rod.start()
	local player = Players.LocalPlayer
	local backpack = player:WaitForChild("Backpack")
	backpack.ChildAdded:Connect(hook)
	for _, child in backpack:GetChildren() do
		hook(child)
	end
	local function onCharacter(character: Model)
		character.ChildAdded:Connect(hook)
		for _, child in character:GetChildren() do
			hook(child)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
	-- A respawn gives a new Backpack.
	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			child.ChildAdded:Connect(hook)
		end
	end)
end

return Rod
