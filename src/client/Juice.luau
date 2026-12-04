--!strict
-- Short celebratory effects: floating text over the player's head, spinning
-- light rays behind a card, and confetti raining down the screen.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 80, 80),
	Color3.fromRGB(255, 200, 60),
	Color3.fromRGB(90, 210, 110),
	Color3.fromRGB(60, 170, 255),
	Color3.fromRGB(190, 100, 255),
}

local rng = Random.new()

local Juice = {}

-- Text that rises from the player's head and fades, like "+120 mynt".
function Juice.floatText(text: string, color: Color3)
	local character = Players.LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 50)
	gui.StudsOffset = Vector3.new(rng:NextNumber(-1, 1), 2, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = head
	local label = Ui.label({
		Text = text,
		Font = Enum.Font.FredokaOne,
		TextColor3 = color,
		TextStrokeTransparency = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = gui,
	})
	local scale: UIScale = Ui.new("UIScale", { Scale = 0.3, Parent = label })
	gui.Parent = head
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	TweenService:Create(gui, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = gui.StudsOffset + Vector3.new(0, 4, 0),
	}):Play()
	task.delay(0.9, function()
		TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	task.delay(1.7, function()
		gui:Destroy()
	end)
end

-- Light rays that spin behind something on screen. Returns the rays so the
-- caller can destroy them with what they decorate.
function Juice.rays(position: UDim2, color: Color3, size: number): Frame
	local holder: Frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Parent = Ui.Screen,
	})
	for i = 0, 7 do
		Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, size * 0.12, 1, 0),
			Rotation = i * 22.5,
			BackgroundColor3 = color,
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			Parent = holder,
		}, {
			Ui.new("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0.2),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	local spin: RBXScriptConnection
	spin = RunService.RenderStepped:Connect(function(dt)
		if not holder.Parent then
			spin:Disconnect()
			return
		end
		holder.Rotation = (holder.Rotation + dt * 40) % 360
	end)
	return holder
end

-- Confetti over the whole screen for the biggest moments.
function Juice.confetti(count: number?)
	for _ = 1, count or 60 do
		local piece: Frame = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(rng:NextNumber(0, 1), 0, 0, -20),
			Size = UDim2.fromOffset(rng:NextInteger(8, 14), rng:NextInteger(12, 20)),
			Rotation = rng:NextNumber(0, 360),
			BackgroundColor3 = CONFETTI_COLORS[rng:NextInteger(1, #CONFETTI_COLORS)],
			BorderSizePixel = 0,
			ZIndex = 20,
			Parent = Ui.Screen,
		})
		local fall = rng:NextNumber(1.6, 2.8)
		local tween = TweenService:Create(piece, TweenInfo.new(fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(piece.Position.X.Scale + rng:NextNumber(-0.1, 0.1), 0, 1, 40),
			Rotation = piece.Rotation + rng:NextNumber(-540, 540),
		})
		task.delay(rng:NextNumber(0, 0.5), function()
			tween:Play()
		end)
		tween.Completed:Once(function()
			piece:Destroy()
		end)
	end
end

return Juice
