--!strict
-- Small helpers for building the interface in code.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Sounds = require(script.Parent.Sounds)

local Ui = {}

Ui.Colors = {
	Panel = Color3.fromRGB(28, 36, 52),
	Card = Color3.fromRGB(42, 52, 72),
	Text = Color3.fromRGB(240, 244, 250),
	Muted = Color3.fromRGB(160, 172, 195),
	Accent = Color3.fromRGB(60, 170, 255),
	Good = Color3.fromRGB(90, 210, 110),
	Bad = Color3.fromRGB(240, 80, 80),
	Gold = Color3.fromRGB(255, 200, 60),
}

-- Creates an instance, sets properties and parents children.
function Ui.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className) :: any
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

function Ui.corner(radius: number?): UICorner
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

function Ui.padding(px: number): UIPadding
	local p = UDim.new(0, px)
	return Ui.new("UIPadding", { PaddingTop = p, PaddingBottom = p, PaddingLeft = p, PaddingRight = p })
end

function Ui.label(props: { [string]: any }): TextLabel
	local defaults: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = Ui.Colors.Text,
		TextScaled = true,
	}
	for k, v in props do
		defaults[k] = v
	end
	return Ui.new("TextLabel", defaults)
end

function Ui.button(text: string, color: Color3, props: { [string]: any }): TextButton
	local all: { [string]: any } = {
		Text = text,
		BackgroundColor3 = color,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		AutoButtonColor = true,
	}
	for k, v in props do
		all[k] = v
	end
	local scale: UIScale = Ui.new("UIScale", {})
	local button: TextButton = Ui.new("TextButton", all, { Ui.corner(8), Ui.padding(6), scale })
	-- Grows a little under the mouse and squashes when pressed.
	local quick = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, quick, { Scale = 1.06 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, quick, { Scale = 1 }):Play()
	end)
	button.MouseButton1Down:Connect(function()
		Sounds.play("Click")
		TweenService:Create(scale, quick, { Scale = 0.92 }):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, quick, { Scale = 1.06 }):Play()
	end)
	return button
end

local screen: ScreenGui = Ui.new("ScreenGui", {
	Name = "FishingUi",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
})
Ui.Screen = screen

-- Scale the whole interface to the screen, so it fits phones and big monitors.
-- The layout is designed for 1280×720.
do
	local scale = Instance.new("UIScale")
	scale.Parent = screen
	local function fit()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local size = camera.ViewportSize
		scale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.5, 1.25)
	end
	fit()
	local function watch()
		local camera = Workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
			fit()
		end
	end
	watch()
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watch)
end

-- Panels: only one is open at a time.
local panels: { Frame } = {}

export type Panel = {
	frame: Frame,
	content: Frame,
}

function Ui.panel(title: string, size: UDim2): Panel
	local frame: Frame = Ui.new("Frame", {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		BackgroundColor3 = Ui.Colors.Panel,
		Visible = false,
		Parent = screen,
	}, {
		Ui.corner(14),
		Ui.padding(14),
		Ui.new("UIScale", {}),
		Ui.new("UIStroke", { Color = Ui.Colors.Card, Thickness = 2 }),
	})
	Ui.label({
		Text = title,
		Size = UDim2.new(1, -50, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	local close = Ui.button("X", Ui.Colors.Bad, {
		Size = UDim2.fromOffset(32, 32),
		Position = UDim2.new(1, -32, 0, 0),
		Parent = frame,
	})
	close.Activated:Connect(function()
		frame.Visible = false
	end)
	local content: Frame = Ui.new("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 1, -44),
		Parent = frame,
	})
	table.insert(panels, frame)
	return { frame = frame, content = content }
end

-- Shows a panel with a little pop, closing any other.
function Ui.open(frame: Frame)
	for _, other in panels do
		if other ~= frame then
			other.Visible = false
		end
	end
	if frame.Visible then
		return
	end
	frame.Visible = true
	local scale = frame:FindFirstChildOfClass("UIScale")
	if scale then
		scale.Scale = 0.8
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
end

function Ui.toggle(frame: Frame)
	if frame.Visible then
		frame.Visible = false
	else
		Ui.open(frame)
	end
end

-- A message at the top of the screen that fades away.
local toastHolder: Frame = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.fromOffset(520, 200),
	BackgroundTransparency = 1,
	Parent = screen,
}, {
	Ui.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})

function Ui.toast(text: string, color: Color3?, seconds: number?)
	local label = Ui.label({
		Text = text,
		Size = UDim2.new(1, 0, 0, 36),
		TextColor3 = color or Ui.Colors.Text,
		TextStrokeTransparency = 0.4,
		Parent = toastHolder,
	})
	task.delay(seconds or 2.5, function()
		local fade =
			TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 })
		fade:Play()
		fade.Completed:Wait()
		label:Destroy()
	end)
end

-- A card showing one rod or lure, framed in its rarity colour, with an
-- optional 3D preview on top.
function Ui.itemCard(name: string, sub: string, rarityColor: Color3, size: UDim2, view: ViewportFrame?): Frame
	local card: Frame = Ui.new("Frame", {
		Size = size,
		BackgroundColor3 = Ui.Colors.Card,
	}, {
		Ui.corner(8),
		Ui.new("UIStroke", { Color = rarityColor, Thickness = 3 }),
		Ui.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Ui.Colors.Card, rarityColor:Lerp(Ui.Colors.Card, 0.6)),
		}),
	})
	local nameTop, nameHeight, subTop = 0.12, 0.5, 0.65
	if view then
		view.Size = UDim2.new(1, -8, 0.58, 0)
		view.Position = UDim2.fromOffset(4, 4)
		view.Parent = card
		nameTop, nameHeight, subTop = 0.6, 0.2, 0.8
	end
	Ui.label({
		Text = name,
		Size = UDim2.new(1, -8, nameHeight, 0),
		Position = UDim2.new(0, 4, nameTop, 0),
		Parent = card,
	})
	Ui.label({
		Text = sub,
		Font = Enum.Font.Gotham,
		TextColor3 = rarityColor,
		Size = UDim2.new(1, -8, if view then 0.16 else 0.25, 0),
		Position = UDim2.new(0, 4, subTop, 0),
		Parent = card,
	})
	return card
end

return Ui
