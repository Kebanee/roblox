--!strict
-- Everything the player sees and does while fishing:
-- click to cast (the bobber flies out in an arc and splashes down), watch it
-- bob and twitch while fish nibble, click when it dives under with a "!" to
-- hook the fish, and see the catch fly up out of the water.
-- The server decides when the fish bites and whether the click counted.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local TOOL_NAME = "Fiskespö"
local ARC_SECONDS = 0.6
local ARC_HEIGHT = 7
local SPLASH_SOUND = "rbxasset://sounds/impact_water.mp3"

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local castRemote = remotes:WaitForChild("Cast") :: RemoteFunction
local hookRemote = remotes:WaitForChild("Hook") :: RemoteFunction
local biteEvent = remotes:WaitForChild("Bite") :: RemoteEvent
local endedEvent = remotes:WaitForChild("CastEnded") :: RemoteEvent
local caughtEvent = remotes:WaitForChild("Caught") :: RemoteEvent

local rng = Random.new()

-- idle -> casting (waiting for the server) -> waiting (bobber out) -> bite -> hooking -> idle
local phase = "idle"
local bobber: BasePart? = nil
local stepper: RBXScriptConnection? = nil
local alert: BillboardGui? = nil
local splash: ParticleEmitter? = nil
local sound: Sound? = nil

local hooked: { [Tool]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Makes the default character animation swing the tool.
local function swing(tool: Tool)
	local anim = Instance.new("StringValue")
	anim.Name = "toolanim"
	anim.Value = "Slash"
	anim.Parent = tool
end

local function splashAt(amount: number)
	if splash then
		splash:Emit(amount)
	end
	if sound then
		sound.PlaybackSpeed = rng:NextNumber(0.9, 1.15)
		sound:Play()
	end
end

-- Local-only splash effects on the bobber.
local function addEffects(part: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.Name = "Splash"
	attachment.Parent = part
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(Color3.fromRGB(200, 235, 255))
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Size = NumberSequence.new(0.35, 0.05)
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.Speed = NumberRange.new(6, 11)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -35, 0)
	emitter.Parent = attachment
	splash = emitter
	local s = Instance.new("Sound")
	s.SoundId = SPLASH_SOUND
	s.Volume = 0.5
	s.RollOffMaxDistance = 80
	s.Parent = part
	sound = s
end

local function showAlert(part: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(60, 60)
	gui.StudsOffset = Vector3.new(0, 2.5, 0)
	gui.AlwaysOnTop = true
	local label = Ui.label({ Text = "!", Size = UDim2.fromScale(1, 1), TextColor3 = Ui.Colors.Gold })
	label.TextStrokeTransparency = 0
	label.Parent = gui
	gui.Parent = part
	alert = gui
end

local function stopVisuals()
	if stepper then
		stepper:Disconnect()
		stepper = nil
	end
	if alert then
		alert:Destroy()
		alert = nil
	end
	bobber = nil
	splash = nil
	sound = nil
end

-- Moves the bobber every frame: arc out, then bob, twitch on nibbles, dive on the bite.
local function animate(part: BasePart, from: Vector3, target: Vector3)
	local start = os.clock()
	local landed = false
	local nextNibble = start + ARC_SECONDS + rng:NextNumber(1, 2.5)
	local nibbleUntil = 0
	stepper = RunService.RenderStepped:Connect(function()
		if not part.Parent then
			return
		end
		local now = os.clock()
		local t = now - start
		if t < ARC_SECONDS then
			local a = t / ARC_SECONDS
			local pos = from:Lerp(target, a) + Vector3.new(0, math.sin(a * math.pi) * ARC_HEIGHT, 0)
			part.CFrame = CFrame.new(pos)
			return
		end
		if not landed then
			landed = true
			splashAt(14)
		end

		local dip = math.sin(now * 2.5) * 0.08
		if phase == "bite" then
			-- Pulled under and jerking.
			dip = -0.9 + math.sin(now * 25) * 0.15
		elseif phase == "waiting" then
			if now >= nextNibble then
				nibbleUntil = now + 0.15
				nextNibble = now + rng:NextNumber(0.8, 2.5)
				splashAt(3)
			end
			if now < nibbleUntil then
				dip -= 0.3
			end
		end
		part.CFrame = CFrame.new(target + Vector3.new(0, dip, 0))
	end)
end

-- A ball in the fish's rarity colour jumps from the water to the player.
local function catchEffect(from: Vector3, rarity: Rarity.Tier)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local fish = Instance.new("Part")
	fish.Shape = Enum.PartType.Ball
	fish.Size = Vector3.new(1.2, 1.2, 1.2)
	fish.Color = rarity.color
	fish.Material = Enum.Material.Neon
	fish.Anchored = true
	fish.CanCollide = false
	fish.CanQuery = false
	fish.Parent = Workspace
	task.spawn(function()
		local start = os.clock()
		local duration = 0.7
		while os.clock() - start < duration do
			local a = (os.clock() - start) / duration
			local to = head.Position
			fish.CFrame = CFrame.new(from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * 8, 0))
				* CFrame.Angles(0, a * 12, a * 6)
			RunService.RenderStepped:Wait()
		end
		fish:Destroy()
	end)
end

local function startCast(tool: Tool)
	phase = "casting"
	swing(tool)
	local tip = tool:FindFirstChild("Tip", true) :: Attachment?
	local result: Types.CastResult = castRemote:InvokeServer()
	if not result.ok or not result.target then
		Ui.toast(result.reason or "Det gick inte.", Ui.Colors.Bad)
		phase = "idle"
		return
	end
	if phase ~= "casting" then
		return -- the cast already ended while we waited
	end
	phase = "waiting"
	local part = Workspace:WaitForChild(`Bobber_{player.UserId}`, 3) :: BasePart?
	if not part or phase == "idle" then
		return
	end
	bobber = part
	addEffects(part)
	local from = if tip then tip.WorldPosition else result.target
	animate(part, from, result.target)
	-- The bite may already have arrived while the bobber replicated.
	if phase == "bite" then
		showAlert(part)
	end
end

local function showCatch(result: Types.CatchResult, at: Vector3?)
	if not result.ok then
		Ui.toast(result.reason or "Det gick inte.", Ui.Colors.Bad)
		return
	end
	local tier = Rarity.ByName[result.rarity or "Common"]
	if at then
		catchEffect(at, tier)
	end
	local size = string.format("%.1f", result.size or 1)
	Ui.toast(`{tier.label}: {result.fish} ({size}×)  +{result.coins} mynt`, tier.color, 3.5)
	if result.newFish then
		Ui.toast(`Ny art i fiskeindexet! +{result.bonus} mynt`, Ui.Colors.Gold, 3.5)
	end
end

local function hookFish(tool: Tool)
	local wasBite = phase == "bite"
	phase = "hooking"
	swing(tool)
	local at = if bobber then bobber.Position else nil
	local result: Types.CatchResult = hookRemote:InvokeServer()
	stopVisuals()
	phase = "idle"
	if not result.ok then
		Ui.toast(result.reason or "Det gick inte.", if wasBite then Ui.Colors.Bad else Ui.Colors.Muted)
		return
	end
	showCatch(result, at)
end

-- The rod the character is holding, if any.
local function heldRod(): Tool?
	local character = player.Character
	local tool = character and character:FindFirstChild(TOOL_NAME)
	return if tool and tool:IsA("Tool") then tool else nil
end

local function onActivated(tool: Tool)
	if phase == "idle" then
		startCast(tool)
	elseif phase == "waiting" or phase == "bite" then
		hookFish(tool)
	end
end

local function hook(child: Instance)
	if child:IsA("Tool") and child.Name == TOOL_NAME and not hooked[child] then
		hooked[child] = true
		child.Activated:Connect(function()
			onActivated(child)
		end)
	end
end

local Rod = {}

-- Where the player is in a cast: idle, casting, waiting, bite or hooking.
function Rod.phase(): string
	return phase
end

function Rod.holding(): boolean
	return heldRod() ~= nil
end

function Rod.start()
	biteEvent.OnClientEvent:Connect(function()
		if phase ~= "waiting" then
			return
		end
		phase = "bite"
		if bobber then
			showAlert(bobber)
			splashAt(20)
		end
		Ui.toast("NAPP! Klicka nu!", Ui.Colors.Gold, 1.2)
	end)

	-- Autofiske: the server landed the fish; show it and cast again.
	caughtEvent.OnClientEvent:Connect(function(result: Types.CatchResult)
		local at = if bobber then bobber.Position else nil
		stopVisuals()
		phase = "idle"
		showCatch(result, at)
		local state = State.current
		if state and state.passes.AutoFish then
			task.delay(1.2, function()
				local tool = heldRod()
				if tool and phase == "idle" then
					startCast(tool)
				end
			end)
		end
	end)

	endedEvent.OnClientEvent:Connect(function(reason: string)
		stopVisuals()
		phase = "idle"
		Ui.toast(reason, Ui.Colors.Muted)
	end)

	local backpack = player:WaitForChild("Backpack")
	backpack.ChildAdded:Connect(hook)
	for _, child in backpack:GetChildren() do
		hook(child)
	end
	local function onCharacter(character: Model)
		-- A new life starts with nothing in the water.
		stopVisuals()
		phase = "idle"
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
