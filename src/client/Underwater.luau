--!strict
-- The underwater view once the lure has sunk. A school of fish swims by;
-- drag the lure (mouse or finger) onto one and keep it there until the
-- ring fills to hook it. Rarer fish are bigger, faster, glow in their colour,
-- take longer to hook and swim away from the lure. The server picked the
-- fish; this only decides which one the player went for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ItemModels = require(ReplicatedStorage.Shared.ItemModels)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local ItemView = require(script.Parent.ItemView)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

-- The view is laid out in these design units and scaled with the interface.
local W, H = 640, 380
local LURE_SIZE = 44
-- Lure speed in design units per second for the slowest rod.
local LURE_SPEED = 260
-- Seconds of contact to hook a Common fish, plus this much per rarity tier.
local HOOK_SECONDS = 0.45
local HOOK_PER_TIER = 0.22
local BOSS_HOOK_SECONDS = 1.6
-- Per rarity tier: picture size, swim speed and how hard it flees the lure.
local FISH_SIZE = { 64, 74, 86, 100, 116 }
local FISH_SPEED = { 50, 70, 95, 120, 145 }
local FLEE = { 0, 0.35, 0.7, 1, 1.3 }
local FLEE_RADIUS = 120
local BOSS_SIZE = 180
local BOSS_SPEED = 55
-- No fish swims faster than this share of the lure, so every fish can be caught.
local MAX_FISH_SHARE = 0.85

export type SchoolFish = { rarity: string, boss: boolean? }

type Swimmer = {
	index: number,
	holder: Frame,
	model: Model,
	centre: CFrame,
	base: CFrame,
	pos: Vector2,
	vel: Vector2,
	target: Vector2,
	angle: number,
	size: number,
	speed: number,
	flee: number,
	hold: number,
	progress: number,
	ring: Frame,
	fill: Frame,
	phase: number,
}

local rng = Random.new()
local cancelled = false
local running = false

local Underwater = {}

function Underwater.cancel()
	cancelled = true
end

function Underwater.active(): boolean
	return running
end

local function randomSpot(margin: number): Vector2
	return Vector2.new(rng:NextNumber(margin, W - margin), rng:NextNumber(70 + margin * 0.5, H - 40 - margin * 0.5))
end

local function bubble(parent: Frame, at: Vector2, size: number)
	local b: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(at.X, at.Y),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Color3.fromRGB(220, 245, 255),
		BackgroundTransparency = 0.55,
		ZIndex = 6,
		Parent = parent,
	}, { Ui.corner(size), Ui.new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.4 }) })
	local rise = rng:NextNumber(60, 140)
	local tween = TweenService:Create(b, TweenInfo.new(rise / 60, Enum.EasingStyle.Sine), {
		Position = UDim2.fromOffset(at.X + rng:NextNumber(-12, 12), at.Y - rise),
		BackgroundTransparency = 1,
	})
	tween:Play()
	tween.Completed:Once(function()
		b:Destroy()
	end)
end

-- Background: water getting darker with depth, light from above, sand and weeds.
local function scenery(area: Frame, depthShare: number)
	local top = Color3.fromRGB(60, 190, 230):Lerp(Color3.fromRGB(10, 40, 90), depthShare)
	local bottom = Color3.fromRGB(20, 90, 140):Lerp(Color3.fromRGB(5, 8, 30), depthShare)
	Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom), Parent = area })
	for i = 1, 4 do
		local ray: Frame = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(i * W / 5, 0),
			Size = UDim2.fromOffset(rng:NextInteger(30, 70), H * 0.8),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82 + depthShare * 0.15,
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = area,
		}, {
			Ui.new("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new(0, 1),
			}),
		})
		TweenService:Create(
			ray,
			TweenInfo.new(rng:NextNumber(2.5, 4), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromOffset(i * W / 5 + rng:NextNumber(-40, 40), 0) }
		):Play()
	end
	Ui.new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(0, H),
		Size = UDim2.fromOffset(W, 34),
		BackgroundColor3 = Color3.fromRGB(194, 170, 110):Lerp(Color3.fromRGB(30, 25, 40), depthShare),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = area,
	}, { Ui.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.3, 0) }) })
	for _ = 1, 9 do
		local height = rng:NextInteger(40, 110)
		local weed: Frame = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(rng:NextInteger(10, W - 10), H - 8),
			Size = UDim2.fromOffset(rng:NextInteger(8, 14), height),
			BackgroundColor3 = Color3.fromRGB(40, 150, 80):Lerp(Color3.fromRGB(70, 40, 120), depthShare),
			ZIndex = 2,
			Parent = area,
		}, { Ui.corner(8) })
		weed.Rotation = rng:NextNumber(-8, 8)
		TweenService:Create(
			weed,
			TweenInfo.new(rng:NextNumber(1.5, 2.5), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Rotation = weed.Rotation + rng:NextNumber(10, 18) }
		):Play()
	end
end

local function makeSwimmer(area: Frame, index: number, entry: SchoolFish, lureSpeed: number): Swimmer
	local tier = Rarity.ByName[entry.rarity] or Rarity.Order[1]
	local size = if entry.boss then BOSS_SIZE else FISH_SIZE[tier.tier + 1]
	local speed = if entry.boss then BOSS_SPEED else FISH_SPEED[tier.tier + 1]
	speed = math.min(speed, lureSpeed * MAX_FISH_SHARE)

	local holder: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size * 0.7),
		BackgroundTransparency = 1,
		ZIndex = 4,
		Parent = area,
	})
	-- Rarer fish glow so the player can tell which ones are worth chasing.
	if tier.tier >= 1 or entry.boss then
		local glow: Frame = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.1, 1.1),
			BackgroundColor3 = if entry.boss then Color3.fromRGB(255, 40, 40) else tier.color,
			BackgroundTransparency = 0.75,
			ZIndex = 3,
			Parent = holder,
		}, { Ui.corner(200) })
		TweenService:Create(
			glow,
			TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ BackgroundTransparency = 0.9, Size = UDim2.fromScale(1.3, 1.3) }
		):Play()
	end
	local model = ItemModels.fish(tier.name)
	if entry.boss then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Material ~= Enum.Material.Neon then
				part.Color = part.Color:Lerp(Color3.fromRGB(60, 10, 10), 0.6)
			end
		end
	end
	local view = ItemView.of(model, false, nil)
	view.Size = UDim2.fromScale(1, 1)
	view.ZIndex = 4
	view.Parent = holder
	local boxCFrame = model:GetBoundingBox()
	local centre = CFrame.new(boxCFrame.Position)
	if entry.boss then
		Ui.label({
			Text = "BOSS",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(90, 26),
			TextColor3 = Color3.fromRGB(255, 80, 70),
			TextStrokeTransparency = 0.2,
			ZIndex = 5,
			Parent = holder,
		})
	end

	-- The hook ring fills while the lure stays on the fish.
	local ring: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(math.max(50, size * 0.6), 8),
		BackgroundColor3 = Color3.fromRGB(10, 20, 30),
		BackgroundTransparency = 0.3,
		Visible = false,
		ZIndex = 7,
		Parent = holder,
	}, { Ui.corner(4) })
	local fill: Frame = Ui.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = if entry.boss then Color3.fromRGB(255, 70, 60) else tier.color,
		ZIndex = 8,
		Parent = ring,
	}, { Ui.corner(4) })

	local start = randomSpot(size / 2)
	local fromLeft = rng:NextNumber() < 0.5
	return {
		index = index,
		holder = holder,
		model = model,
		centre = centre,
		base = centre:Inverse() * model:GetPivot(),
		-- Swim in from the side.
		pos = Vector2.new(if fromLeft then -size else W + size, start.Y),
		vel = Vector2.zero,
		target = start,
		angle = if fromLeft then 0 else math.pi,
		size = size,
		speed = speed,
		flee = if entry.boss then 0.2 else FLEE[tier.tier + 1],
		hold = if entry.boss then BOSS_HOOK_SECONDS else HOOK_SECONDS + HOOK_PER_TIER * tier.tier,
		progress = 0,
		ring = ring,
		fill = fill,
		phase = rng:NextNumber(0, 10),
	}
end

-- Shows the view and returns the index of the hooked fish, or nil if time
-- ran out or the cast was cancelled.
function Underwater.play(
	school: { SchoolFish },
	seconds: number,
	lureSpeed: number,
	lureId: string,
	depthShare: number
): number?
	running = true
	cancelled = false
	local speed = LURE_SPEED * math.clamp(lureSpeed, 1, 3)

	local box: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromOffset(W + 16, H + 56),
		BackgroundColor3 = Ui.Colors.Panel,
		Parent = Ui.Screen,
	}, {
		Ui.corner(18),
		Ui.new("UIStroke", { Color = Color3.fromRGB(120, 210, 255), Thickness = 3 }),
	})
	local scale: UIScale = Ui.new("UIScale", { Scale = 0.6, Parent = box })
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()

	local hint = Ui.label({
		Text = if UserInputService.TouchEnabled
			then "Dra betet med fingret till en fisk och håll kvar!"
			else "Styr betet med musen till en fisk och håll kvar!",
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 24),
		Parent = box,
	})
	local timerBack: Frame = Ui.new("Frame", {
		Position = UDim2.fromOffset(8, 36),
		Size = UDim2.new(1, -16, 0, 8),
		BackgroundColor3 = Ui.Colors.Card,
		Parent = box,
	}, { Ui.corner(4) })
	local timer: Frame = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.Colors.Good,
		Parent = timerBack,
	}, { Ui.corner(4) })

	local area: Frame = Ui.new("Frame", {
		Position = UDim2.fromOffset(8, 48),
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ClipsDescendants = true,
		Active = true,
		Parent = box,
	}, { Ui.corner(12) })
	scenery(area, depthShare)

	-- The line from the surface and the lure on the end of it.
	local line: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(235, 240, 245),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = area,
	})
	local lure: GuiObject
	if lureId ~= "" then
		local view = ItemView.item(lureId, false)
		view.ZIndex = 6
		lure = view
	else
		lure = Ui.new("Frame", { BackgroundColor3 = Color3.fromRGB(230, 40, 40), ZIndex = 6 }, {
			Ui.corner(LURE_SIZE),
			Ui.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }),
		})
	end
	lure.AnchorPoint = Vector2.new(0.5, 0.5)
	lure.Size = UDim2.fromOffset(LURE_SIZE, LURE_SIZE)
	lure.Parent = area

	local swimmers: { Swimmer } = {}
	for i, entry in school do
		table.insert(swimmers, makeSwimmer(area, i, entry, speed))
	end

	-- The pointer in design units. Touch and mouse both move it.
	local lurePos = Vector2.new(W / 2, 70)
	local pointer = lurePos
	local function track(input: InputObject)
		local t = input.UserInputType
		if
			t == Enum.UserInputType.MouseMovement
			or t == Enum.UserInputType.Touch
			or t == Enum.UserInputType.MouseButton1
		then
			local factor = area.AbsoluteSize.X / W
			if factor > 0 then
				local p = (Vector2.new(input.Position.X, input.Position.Y) - area.AbsolutePosition) / factor
				pointer = Vector2.new(math.clamp(p.X, 0, W), math.clamp(p.Y, 50, H - 20))
			end
		end
	end
	local connections = {
		UserInputService.InputChanged:Connect(track),
		UserInputService.InputBegan:Connect(track),
	}

	local result: number? = nil
	local started = os.clock()
	local nextBubble = 0
	local nextTick = 0
	while not cancelled and result == nil do
		local dt = RunService.RenderStepped:Wait()
		local now = os.clock()
		local left = seconds - (now - started)
		if left <= 0 then
			break
		end
		timer.Size = UDim2.fromScale(left / seconds, 1)
		timer.BackgroundColor3 = if left < 3 then Ui.Colors.Bad else Ui.Colors.Good

		-- The lure follows the pointer at the rod's speed, wobbling a little.
		local toward = pointer - lurePos
		local step = math.min(toward.Magnitude, speed * dt)
		if step > 0.01 then
			lurePos += toward.Unit * step
		end
		local wobble = Vector2.new(0, math.sin(now * 4) * 2)
		local shown = lurePos + wobble
		lure.Position = UDim2.fromOffset(shown.X, shown.Y)
		lure.Rotation = math.clamp(toward.X * 0.2, -25, 25)
		local top = Vector2.new(W / 2, -4)
		local span = shown - top
		line.Position = UDim2.fromOffset((top.X + shown.X) / 2, (top.Y + shown.Y) / 2)
		line.Size = UDim2.fromOffset(2, span.Magnitude)
		line.Rotation = math.deg(math.atan2(span.Y, span.X)) - 90

		if now >= nextBubble then
			nextBubble = now + rng:NextNumber(0.15, 0.4)
			bubble(area, Vector2.new(rng:NextNumber(0, W), H - 20), rng:NextNumber(4, 10))
			if step > speed * dt * 0.5 then
				bubble(area, shown, rng:NextNumber(3, 6))
			end
		end

		-- Find the fish the lure touches; only the closest one hooks.
		local touching: Swimmer? = nil
		local best = math.huge
		for _, fish in swimmers do
			local d = (fish.pos - lurePos).Magnitude
			if d < fish.size * 0.42 + LURE_SIZE * 0.3 and d < best then
				best = d
				touching = fish
			end
		end

		for _, fish in swimmers do
			-- Wander between random spots; rarer fish dart away from the lure.
			if (fish.target - fish.pos).Magnitude < 20 or rng:NextNumber() < dt * 0.3 then
				fish.target = randomSpot(fish.size / 2)
			end
			local desired = (fish.target - fish.pos)
			desired = if desired.Magnitude > 0 then desired.Unit * fish.speed else Vector2.zero
			local away = fish.pos - lurePos
			if fish.flee > 0 and away.Magnitude < FLEE_RADIUS and away.Magnitude > 0 then
				desired += away.Unit * fish.speed * fish.flee * (1 - away.Magnitude / FLEE_RADIUS)
			end
			if fish == touching then
				desired *= 0.35 -- a fish on the hook struggles in place
			end
			if desired.Magnitude > fish.speed then
				desired = desired.Unit * fish.speed
			end
			fish.vel = fish.vel:Lerp(desired, math.min(1, dt * 3))
			fish.pos += fish.vel * dt
			local margin = fish.size / 2
			local clamped = Vector2.new(
				math.clamp(fish.pos.X, -fish.size, W + fish.size),
				math.clamp(fish.pos.Y, 60 + margin * 0.4, H - 30 - margin * 0.4)
			)
			if fish.pos.X > margin and fish.pos.X < W - margin then
				clamped = Vector2.new(math.clamp(clamped.X, margin, W - margin), clamped.Y)
			end
			fish.pos = clamped

			-- Turn to face where it swims, with a tail wiggle.
			if math.abs(fish.vel.X) > 6 then
				local goal = if fish.vel.X > 0 then 0 else math.pi
				fish.angle += (goal - fish.angle) * math.min(1, dt * 8)
			end
			local wiggle = math.sin(now * (8 + fish.vel.Magnitude * 0.05) + fish.phase) * 0.18
			fish.model:PivotTo(fish.centre * CFrame.Angles(0, fish.angle + wiggle, 0) * fish.base)
			fish.holder.Position = UDim2.fromOffset(fish.pos.X, fish.pos.Y)

			if fish == touching then
				fish.progress += dt / fish.hold
			else
				fish.progress = math.max(0, fish.progress - dt / fish.hold * 0.8)
			end
			fish.ring.Visible = fish.progress > 0
			fish.fill.Size = UDim2.fromScale(math.clamp(fish.progress, 0, 1), 1)
			if fish.progress >= 1 then
				result = fish.index
			end
		end

		if touching and now >= nextTick then
			nextTick = now + 0.12
			Sounds.play("Tick", 0.8 + touching.progress * 0.8)
		end
	end

	for _, c in connections do
		c:Disconnect()
	end
	running = false
	hint.Text = if result then "Fast!" else ""
	local out = TweenService:Create(
		scale,
		TweenInfo.new(if result then 0.35 else 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In),
		{ Scale = 0 }
	)
	out:Play()
	out.Completed:Once(function()
		box:Destroy()
	end)
	if cancelled then
		return nil
	end
	return result
end

return Underwater
