--!strict
-- 3D previews of rods, lures and fish for the menus, in ViewportFrames.
-- Spinning previews all turn from one shared per-frame loop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ItemModels = require(ReplicatedStorage.Shared.ItemModels)

type Spinner = { view: ViewportFrame, model: Model, centre: CFrame, base: CFrame }
local spinners: { Spinner } = {}

RunService.RenderStepped:Connect(function()
	local angle = os.clock() * 0.9
	for i = #spinners, 1, -1 do
		local s = spinners[i]
		if not s.view.Parent then
			table.remove(spinners, i)
		elseif s.view.Visible then
			s.model:PivotTo(s.centre * CFrame.Angles(0, angle, 0) * s.base)
		end
	end
end)

local ItemView = {}

-- Puts a model in a ViewportFrame with a camera that fits it.
function ItemView.of(model: Model, spin: boolean?, tilt: CFrame?): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(150, 150, 160)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(-1, -1.5, -0.6)

	ItemModels.anchor(model)
	model:PivotTo((tilt or CFrame.identity) * model:GetPivot())
	local boxCFrame, size = model:GetBoundingBox()
	local centre = CFrame.new(boxCFrame.Position)
	model.Parent = view

	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	local radius = size.Magnitude / 2
	local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * 1.05
	camera.CFrame = CFrame.lookAt(centre.Position + Vector3.new(0, 0.35, 1).Unit * distance, centre.Position)
	camera.Parent = view
	view.CurrentCamera = camera

	if spin then
		table.insert(
			spinners,
			{ view = view, model = model, centre = centre, base = centre:Inverse() * model:GetPivot() }
		)
	end
	return view
end

-- A rod lies diagonally so its whole length fits; lures and fish face the camera.
function ItemView.item(id: string, spin: boolean?): ViewportFrame
	local model = ItemModels.item(id)
	local isRod = model:FindFirstChild("Handle") ~= nil
	return ItemView.of(
		model,
		spin,
		if isRod then CFrame.Angles(0, 0, math.rad(35)) * CFrame.Angles(0, math.rad(90), 0) else nil
	)
end

function ItemView.fish(rarity: string, dark: boolean?, spin: boolean?): ViewportFrame
	return ItemView.of(ItemModels.fish(rarity, dark), spin, CFrame.Angles(0, math.rad(-20), 0))
end

return ItemView
