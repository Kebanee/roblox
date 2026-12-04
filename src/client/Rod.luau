--!strict
-- Everything the player sees and does while fishing:
-- click to cast (the bobber flies out in an arc and splashes down), the line
-- sinks, then the underwater view opens and the player steers the lure onto
-- a fish. Rare fish are reeled in after that; the catch jumps out of the water.
-- The server rolls the fish and checks every step.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Zones = require(ReplicatedStorage.Shared.Zones)
local ItemModels = require(ReplicatedStorage.Shared.ItemModels)
local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local CatchPopup = require(script.Parent.CatchPopup)
local Feel = require(script.Parent.Feel)
local Juice = require(script.Parent.Juice)
local Reel = require(script.Parent.Reel)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)
local Underwater = require(script.Parent.Underwater)

local TOOL_NAME = "Fiskespö"
local ARC_SECONDS = 0.6
local ARC_HEIGHT = 7

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local castRemote = remotes:WaitForChild("Cast") :: RemoteFunction
local hookRemote = remotes:WaitForChild("Hook") :: RemoteFunction
local endedEvent = remotes:WaitForChild("CastEnded") :: RemoteEvent
local caughtEvent = remotes:WaitForChild("Caught") :: RemoteEvent
local reelRemote = remotes:WaitForChild("Reel") :: RemoteFunction

-- idle -> casting (waiting for the server) -> sinking -> underwater -> hooking
-- -> reeling (rare fish) -> idle. "ending" waits for the server to close a
-- cast whose time ran out; "auto" waits for Autofiske to land the fish.
local phase = "idle"
-- Counts casts, so a step that waited can tell if its cast is still the current one.
local castCount = 0
local bobber: BasePart? = nil
local stepper: RBXScriptConnection? = nil
local splash: ParticleEmitter? = nil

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
	Sounds.play("Splash")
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
	-- A ring of ripples while the line is in the water.
	local ripple = Instance.new("ParticleEmitter")
	ripple.Name = "Ripple"
	ripple.Rate = 2
	ripple.Color = ColorSequence.new(Color3.new(1, 1, 1))
	ripple.Transparency = NumberSequence.new(0.5, 1)
	ripple.Size = NumberSequence.new(0.5, 4)
	ripple.Lifetime = NumberRange.new(1.2)
	ripple.Speed = NumberRange.new(0)
	ripple.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	ripple.EmissionDirection = Enum.NormalId.Top
	ripple.Parent = attachment
end

local function stopVisuals()
	if stepper then
		stepper:Disconnect()
		stepper = nil
	end
	bobber = nil
	splash = nil
	Feel.surface()
end

local function reset()
	Reel.cancel()
	Underwater.cancel()
	stopVisuals()
	phase = "idle"
end

-- Moves the bobber every frame: arc out, then bob; pulled under while a fish is on.
local function animate(part: BasePart, from: Vector3, target: Vector3)
	local start = os.clock()
	local landed = false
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
		if phase == "hooking" or phase == "reeling" then
			dip = -0.9 + math.sin(now * 25) * 0.15
		elseif phase == "underwater" then
			dip = -0.25 + math.sin(now * 6) * 0.06
		end
		part.CFrame = CFrame.new(target + Vector3.new(0, dip, 0))
	end)
end

-- The caught fish jumps from the water up to the player, wriggling.
local function catchEffect(from: Vector3, rarity: Rarity.Tier)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local fish = ItemModels.anchor(ItemModels.fish(rarity.name))
	fish.Parent = Workspace
	task.spawn(function()
		local start = os.clock()
		local duration = 0.8
		while os.clock() - start < duration do
			local a = (os.clock() - start) / duration
			local pos = from:Lerp(head.Position, a) + Vector3.new(0, math.sin(a * math.pi) * 9, 0)
			fish:PivotTo(CFrame.new(pos) * CFrame.Angles(0, a * 8, math.sin(a * 30) * 0.5))
			RunService.RenderStepped:Wait()
		end
		fish:Destroy()
	end)
end

local function showCatch(result: Types.CatchResult, at: Vector3?)
	if not result.ok then
		Sounds.play("Fail")
		Ui.toast(result.reason or "Det gick inte.", Ui.Colors.Bad)
		return
	end
	local tier = Rarity.ByName[result.rarity or "Common"]
	if at then
		catchEffect(at, tier)
		splashAt(24)
	end
	CatchPopup.show(result)
	Juice.floatText(`+{(result.coins or 0) + (result.bonus or 0)}`, Ui.Colors.Gold)
	Sounds.play("Coin")
	if tier.tier >= 3 then
		Sounds.play("Fanfare")
		Feel.flash(tier.color)
		Feel.shake(0.4, 0.4)
	end
	if tier.tier >= 4 then
		Juice.confetti()
	end
end

-- After the hook: reel rare fish and bosses in, then show what happened.
local function finishHook(tool: Tool, index: number)
	phase = "hooking"
	swing(tool)
	Sounds.play("Hook")
	Feel.shake(0.2, 0.25)
	local at = if bobber then bobber.Position else nil
	local result: Types.CatchResult = hookRemote:InvokeServer(index)
	local reel = result.reel
	if result.ok and reel then
		phase = "reeling"
		local won = Reel.play(reel.tier, reel.zone, reel.boss == true)
		if won == nil then
			return -- the cast was cancelled (rod put away, or the server ended it)
		end
		at = if bobber then bobber.Position else at
		result = reelRemote:InvokeServer(won)
	end
	stopVisuals()
	phase = "idle"
	if result.ok and result.bossHit then
		Sounds.play("Boom")
		Feel.shake(0.6, 0.5)
		Feel.flash(Color3.fromRGB(255, 80, 60))
		Juice.floatText(`−{result.bossHit} HP`, Color3.fromRGB(255, 90, 70))
		Ui.toast(`Träff på {result.bossName}! −{result.bossHit} HP`, Color3.fromRGB(255, 120, 90), 3)
		return
	end
	showCatch(result, at)
end

local function startCast(tool: Tool)
	phase = "casting"
	castCount += 1
	local myCast = castCount
	swing(tool)
	Sounds.play("Whoosh")
	local tip = tool:FindFirstChild("Tip", true) :: Attachment?
	local result: Types.CastResult = castRemote:InvokeServer()
	if not result.ok or not result.target or not result.school then
		Ui.toast(result.reason or "Det gick inte.", Ui.Colors.Bad)
		phase = "idle"
		return
	end
	if phase ~= "casting" or castCount ~= myCast then
		return -- the cast already ended while we waited
	end
	phase = "sinking"
	local character = player.Character
	local zone = character and Zones.At(character:GetPivot().Position)
	local maxDepth = if zone then zone.depth else 1
	local depth = result.depth or 0
	local sink = result.sinkSeconds or 0
	Feel.dive(depth, maxDepth, ARC_SECONDS + sink)
	if result.boss then
		Ui.toast(`{result.boss} lurar i vattnet! Hitta den bland fiskarna.`, Ui.Colors.Bad, 3)
	end
	local part = Workspace:WaitForChild(`Bobber_{player.UserId}`, 3) :: BasePart?
	if part and phase == "sinking" and castCount == myCast then
		bobber = part
		addEffects(part)
		local from = if tip then tip.WorldPosition else result.target
		animate(part, from, result.target)
	end

	task.wait(ARC_SECONDS + sink)
	if phase ~= "sinking" or castCount ~= myCast then
		return
	end
	local state = State.current
	if state and state.passes.AutoFish then
		phase = "auto" -- the server lands a fish by itself
		return
	end
	phase = "underwater"
	Sounds.play("Bubble")
	local index = Underwater.play(
		result.school,
		result.seconds or 12,
		result.lureSpeed or 1,
		if state then state.lure else "",
		math.clamp(depth / 600, 0, 1)
	)
	if phase ~= "underwater" or castCount ~= myCast then
		return -- cancelled while the view was open
	end
	if not index then
		phase = "ending" -- time ran out: the server says so in a moment
		return
	end
	finishHook(tool, index)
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

-- Where the player is in a cast: idle, casting, sinking, underwater, hooking,
-- reeling, ending or auto.
function Rod.phase(): string
	return phase
end

function Rod.holding(): boolean
	return heldRod() ~= nil
end

function Rod.start()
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
		reset()
		Sounds.play("Fail")
		Ui.toast(reason, Ui.Colors.Muted)
	end)

	local backpack = player:WaitForChild("Backpack")
	backpack.ChildAdded:Connect(hook)
	for _, child in backpack:GetChildren() do
		hook(child)
	end
	local function onCharacter(character: Model)
		-- A new life starts with nothing in the water.
		reset()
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
