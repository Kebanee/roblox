--!strict
-- A global top-10 board by points, standing next to the spawn.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local ROWS = 10

local store: OrderedDataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore("TopPoints_v1")
	end)
	if ok then
		store = result
	end
end

local names: { [number]: string } = {}

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = if ok then name else "?"
	return names[userId]
end

local function buildBoard(): { TextLabel }
	local board = Instance.new("Part")
	board.Name = "Leaderboard"
	board.Anchored = true
	board.Size = Vector3.new(14, 12, 0.5)
	-- Behind the spawn, facing it.
	board.CFrame = CFrame.lookAt(Vector3.new(0, 10, -26), Vector3.new(0, 10, 0))
	board.Color = Color3.fromRGB(28, 36, 52)
	board.Material = Enum.Material.SmoothPlastic

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(420, 360)
	gui.Parent = board

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 40)
	title.BackgroundTransparency = 1
	title.Text = "Topplista – poäng"
	title.TextColor3 = Color3.fromRGB(255, 200, 60)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Parent = gui

	local rows = {}
	for i = 1, ROWS do
		local row = Instance.new("TextLabel")
		row.Size = UDim2.new(1, -20, 0, 30)
		row.Position = UDim2.fromOffset(10, 40 + (i - 1) * 31)
		row.BackgroundTransparency = 1
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = Color3.new(1, 1, 1)
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.Text = ""
		row.Parent = gui
		table.insert(rows, row)
	end

	board.Parent = Workspace
	return rows
end

local Leaderboard = {}

function Leaderboard.start()
	local rows = buildBoard()
	if not store then
		rows[1].Text = "Topplistan behöver API-åtkomst."
		return
	end
	local ordered = store :: OrderedDataStore
	task.spawn(function()
		while true do
			for player, data in PlayerData.all() do
				pcall(function()
					ordered:SetAsync(tostring(player.UserId), math.floor(data.points))
				end)
			end
			local ok, pages = pcall(function()
				return ordered:GetSortedAsync(false, ROWS)
			end)
			if ok then
				local entries = (pages :: DataStorePages):GetCurrentPage()
				for i = 1, ROWS do
					local entry = entries[i]
					rows[i].Text = if entry then `{i}. {nameOf(tonumber(entry.key) or 0)}  {entry.value}` else ""
				end
			end
			task.wait(Config.LeaderboardRefreshSeconds)
		end
	end)
end

return Leaderboard
