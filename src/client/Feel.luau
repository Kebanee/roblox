--!strict
-- Game feel: camera shake, screen flashes, a depth gauge and darker water
-- while the line sinks, and a mood per zone (fog and colour) that fades in
-- when you arrive. Everything here is local to the player.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Zones = require(ReplicatedStorage.Shared.Zones)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local rng = Random.new()

type Mood = { color: Color3, decay: Color3, density: number, haze: number, tint: Color3, water: Color3 }

local DEFAULT_MOOD: Mood = {
	color = Color3.fromRGB(199, 219, 242),
	decay = Color3.fromRGB(107, 140, 179),
	density = 0.3,
	haze = 1.2,
	tint = Color3.new(1, 1, 1),
	water = Color3.fromRGB(25, 120, 160),
}

local MOODS: { [string]: Mood } = {
	Lake = DEFAULT_MOOD,
	Reef = {
		color = Color3.fromRGB(190, 240, 235),
		decay = Color3.fromRGB(90, 190, 200),
		density = 0.28,
		haze = 1,
		tint = Color3.fromRGB(245, 255, 252),
		water = Color3.fromRGB(20, 190, 200),
	},
	Volcano = {
		color = Color3.fromRGB(255, 170, 120),
		decay = Color3.fromRGB(150, 60, 40),
		density = 0.42,
		haze = 2.2,
		tint = Color3.fromRGB(255, 225, 205),
		water = Color3.fromRGB(110, 70, 50),
	},
	Fjord = {
		color = Color3.fromRGB(230, 240, 255),
		decay = Color3.fromRGB(170, 190, 220),
		density = 0.45,
		haze = 2.5,
		tint = Color3.fromRGB(235, 245, 255),
		water = Color3.fromRGB(70, 130, 170),
	},
	Abyss = {
		color = Color3.fromRGB(120, 80, 170),
		decay = Color3.fromRGB(40, 20, 70),
		density = 0.55,
		haze = 2.8,
		tint = Color3.fromRGB(215, 195, 255),
		water = Color3.fromRGB(35, 20, 80),
	},
}

local Feel = {}

-- Shakes the camera for a moment. Strength is in studs.
function Feel.shake(strength: number, seconds: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local h = humanoid :: Humanoid
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < seconds do
			local fade = 1 - (os.clock() - start) / seconds
			h.CameraOffset = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0) * strength * fade
			RunService.RenderStepped:Wait()
		end
		h.CameraOffset = Vector3.zero
	end)
end

-- A quick full-screen flash in a colour.
function Feel.flash(color: Color3)
	local frame: Frame = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.35,
		ZIndex = 50,
		Parent = Ui.Screen,
	})
	local fade = TweenService:Create(frame, TweenInfo.new(0.6), { BackgroundTransparency = 1 })
	fade:Play()
	fade.Completed:Connect(function()
		frame:Destroy()
	end)
end

-- Depth gauge -------------------------------------------------------------------

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "DepthTint"
tint.Parent = Lighting

local gauge: Frame = Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -20, 0.55, 0),
	Size = UDim2.fromOffset(70, 260),
	BackgroundColor3 = Ui.Colors.Panel,
	BackgroundTransparency = 0.2,
	Visible = false,
	Parent = Ui.Screen,
}, { Ui.corner(12), Ui.padding(8) })
local water: Frame = Ui.new("Frame", {
	Size = UDim2.new(1, 0, 1, -30),
	BackgroundColor3 = Color3.fromRGB(10, 30, 60),
	Parent = gauge,
}, {
	Ui.corner(8),
	Ui.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(60, 160, 220), Color3.fromRGB(5, 10, 40)),
	}),
})
local hook: Frame = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(16, 16),
	BackgroundColor3 = Ui.Colors.Gold,
	ZIndex = 2,
	Parent = water,
}, { Ui.corner(8) })
local depthLabel = Ui.label({
	Position = UDim2.new(0, 0, 1, -26),
	Size = UDim2.new(1, 0, 0, 26),
	TextColor3 = Ui.Colors.Gold,
	Parent = gauge,
})

local diving = 0 -- counts dives so an old one cannot hide a newer gauge

-- Shows the line sinking to a depth over some seconds, darkening the water.
function Feel.dive(depth: number, maxDepth: number, seconds: number)
	diving += 1
	local token = diving
	gauge.Visible = true
	local share = math.clamp(depth / math.max(maxDepth, 1), 0, 1)
	local darkness = math.clamp(depth / 2000, 0, 1)
	hook.Position = UDim2.fromScale(0.5, 0)
	TweenService:Create(hook, TweenInfo.new(math.max(seconds, 0.1), Enum.EasingStyle.Quad), {
		Position = UDim2.fromScale(0.5, share),
	}):Play()
	TweenService:Create(tint, TweenInfo.new(math.max(seconds, 0.1)), {
		Brightness = -0.12 * darkness,
		TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(120, 160, 220), 0.6 * darkness),
	}):Play()
	task.spawn(function()
		local start = os.clock()
		while diving == token and gauge.Visible do
			local a = if seconds > 0 then math.clamp((os.clock() - start) / seconds, 0, 1) else 1
			depthLabel.Text = `{math.floor(depth * a)} m`
			if a >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

function Feel.surface()
	diving += 1
	gauge.Visible = false
	TweenService:Create(tint, TweenInfo.new(0.6), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
end

-- Zone mood ---------------------------------------------------------------------

function Feel.start()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local grade = Lighting:FindFirstChild("ColorCorrection") :: ColorCorrectionEffect?
	local currentZone = ""
	task.spawn(function()
		while true do
			local character = player.Character
			local zone = character and Zones.At(character:GetPivot().Position)
			local id = if zone then zone.id else ""
			if id ~= currentZone then
				currentZone = id
				local mood = MOODS[id] or DEFAULT_MOOD
				local info = TweenInfo.new(3)
				if atmosphere then
					TweenService:Create(atmosphere, info, {
						Color = mood.color,
						Decay = mood.decay,
						Density = mood.density,
						Haze = mood.haze,
					}):Play()
				end
				if grade then
					TweenService:Create(grade, info, { TintColor = mood.tint }):Play()
				end
				TweenService:Create(Workspace.Terrain, info, { WaterColor = mood.water }):Play()
			end
			task.wait(1)
		end
	end)
end

return Feel
