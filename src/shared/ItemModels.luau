--!strict
-- 3D models built from parts for every rod, lure and fish. The same models are
-- held in the hand, shown spinning in the menus and jump out of the water, so
-- nothing has to be uploaded to Roblox as an image.
local Items = require(script.Parent.Items)
local Rarity = require(script.Parent.Rarity)

local ItemModels = {}

type Style = {
	shaft: Color3,
	shaftMaterial: Enum.Material,
	grip: Color3,
	reel: Color3,
	accent: Color3,
	glow: boolean,
	sparkle: Color3?,
}

local ROD_STYLES: { [string]: Style } = {
	Bamboo = {
		shaft = Color3.fromRGB(205, 180, 110),
		shaftMaterial = Enum.Material.Wood,
		grip = Color3.fromRGB(110, 75, 40),
		reel = Color3.fromRGB(150, 150, 150),
		accent = Color3.fromRGB(110, 75, 40),
		glow = false,
	},
	Willow = {
		shaft = Color3.fromRGB(140, 105, 65),
		shaftMaterial = Enum.Material.WoodPlanks,
		grip = Color3.fromRGB(200, 160, 110),
		reel = Color3.fromRGB(90, 160, 80),
		accent = Color3.fromRGB(90, 190, 90),
		glow = false,
	},
	Fiberglass = {
		shaft = Color3.fromRGB(70, 140, 255),
		shaftMaterial = Enum.Material.SmoothPlastic,
		grip = Color3.fromRGB(30, 30, 35),
		reel = Color3.fromRGB(200, 205, 215),
		accent = Color3.fromRGB(150, 200, 255),
		glow = false,
	},
	Carbon = {
		shaft = Color3.fromRGB(35, 35, 45),
		shaftMaterial = Enum.Material.Metal,
		grip = Color3.fromRGB(60, 30, 80),
		reel = Color3.fromRGB(25, 25, 30),
		accent = Color3.fromRGB(185, 90, 255),
		glow = true,
	},
	Golden = {
		shaft = Color3.fromRGB(255, 195, 50),
		shaftMaterial = Enum.Material.Metal,
		grip = Color3.fromRGB(90, 40, 20),
		reel = Color3.fromRGB(255, 215, 90),
		accent = Color3.fromRGB(255, 240, 150),
		glow = true,
		sparkle = Color3.fromRGB(255, 220, 100),
	},
	Dragon = {
		shaft = Color3.fromRGB(110, 15, 20),
		shaftMaterial = Enum.Material.Slate,
		grip = Color3.fromRGB(20, 15, 15),
		reel = Color3.fromRGB(30, 20, 20),
		accent = Color3.fromRGB(255, 60, 30),
		glow = true,
		sparkle = Color3.fromRGB(255, 110, 40),
	},
}

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

-- Gives a part an ellipsoid (or other mesh) shape that fills its size.
local function mesh(p: Part, meshType: Enum.MeshType): Part
	local m = Instance.new("SpecialMesh")
	m.MeshType = meshType
	m.Parent = p
	return p
end

local function weldAll(model: Model, root: BasePart)
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") and child ~= root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = child
			weld.Parent = child
		end
	end
end

local function sparkles(parent: Instance, color: Color3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new(0.25, 0)
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Rate = 12
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = parent
end

-- A rod lying along Z: grip at +Z, tip at -Z. The part named Handle is the
-- shaft at the origin, so the model can be used as a Tool's parts directly.
-- Its tip has an Attachment named "Tip" for the fishing line.
function ItemModels.rod(id: string): Model
	local style = ROD_STYLES[id] or ROD_STYLES.Bamboo
	local accentMaterial = if style.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	local model = Instance.new("Model")
	model.Name = id

	local handle = part({
		Name = "Handle",
		Size = Vector3.new(0.22, 0.22, 7),
		Color = style.shaft,
		Material = style.shaftMaterial,
	})
	handle.Parent = model
	model.PrimaryPart = handle

	part({
		Name = "Grip",
		Size = Vector3.new(0.42, 0.42, 1.8),
		CFrame = CFrame.new(0, 0, 2.4),
		Color = style.grip,
		Material = Enum.Material.Fabric,
	}).Parent =
		model
	part({
		Name = "Reel",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 0.75, 0.75),
		CFrame = CFrame.new(0, -0.5, 1.2),
		Color = style.reel,
		Material = Enum.Material.Metal,
	}).Parent =
		model
	part({
		Name = "ReelArm",
		Size = Vector3.new(0.12, 0.35, 0.12),
		CFrame = CFrame.new(0, -0.22, 1.2),
		Color = style.reel,
		Material = Enum.Material.Metal,
	}).Parent =
		model
	for i, z in { -0.4, -1.8, -3 } do
		part({
			Name = `Ring{i}`,
			Size = Vector3.new(0.34, 0.34, 0.08),
			CFrame = CFrame.new(0, 0, z),
			Color = style.accent,
			Material = accentMaterial,
		}).Parent =
			model
	end
	local tipPart = part({
		Name = "TipPiece",
		Size = Vector3.new(0.16, 0.16, 0.5),
		CFrame = CFrame.new(0, 0, -3.6),
		Color = style.accent,
		Material = accentMaterial,
	})
	tipPart.Parent = model

	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0, -3.85)
	tip.Parent = handle
	if style.sparkle then
		sparkles(tip, style.sparkle)
		local light = Instance.new("PointLight")
		light.Color = style.sparkle
		light.Range = 8
		light.Brightness = 1.5
		light.Parent = tipPart
	end

	weldAll(model, handle)
	return model
end

-- A lure, centred on the origin, about 1–2 studs across.
function ItemModels.lure(id: string): Model
	local model = Instance.new("Model")
	model.Name = id
	local root = part({ Name = "Root", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 })
	root.Parent = model
	model.PrimaryPart = root

	local function hook(at: Vector3)
		part({
			Name = "Hook",
			Size = Vector3.new(0.08, 0.6, 0.08),
			CFrame = CFrame.new(at),
			Color = Color3.fromRGB(190, 190, 200),
			Material = Enum.Material.Metal,
		}).Parent =
			model
		part({
			Name = "HookBend",
			Size = Vector3.new(0.3, 0.08, 0.08),
			CFrame = CFrame.new(at + Vector3.new(0.11, -0.3, 0)),
			Color = Color3.fromRGB(190, 190, 200),
			Material = Enum.Material.Metal,
		}).Parent =
			model
	end

	if id == "Worm" then
		for i = 0, 5 do
			part({
				Name = "Segment",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.35, 0.35, 0.35),
				CFrame = CFrame.new((i - 2.5) * 0.25, math.sin(i * 1.3) * 0.2, 0),
				Color = Color3.fromRGB(230, 120, 140),
				Material = Enum.Material.SmoothPlastic,
			}).Parent =
				model
		end
	elseif id == "Spinner" then
		part({
			Name = "Body",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.9, 0.22, 0.22),
			Color = Color3.fromRGB(210, 215, 225),
			Material = Enum.Material.Metal,
		}).Parent =
			model
		part({
			Name = "Blade",
			Size = Vector3.new(0.6, 0.04, 0.4),
			CFrame = CFrame.new(-0.55, 0.15, 0) * CFrame.Angles(0, 0, math.rad(30)),
			Color = Color3.fromRGB(80, 150, 255),
			Material = Enum.Material.Foil,
		}).Parent =
			model
		part({
			Name = "Bead",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.22, 0.22, 0.22),
			CFrame = CFrame.new(0.5, 0, 0),
			Color = Color3.fromRGB(230, 40, 40),
		}).Parent =
			model
		hook(Vector3.new(0.6, -0.35, 0))
	elseif id == "Glow" then
		local ball = part({
			Name = "Glow",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.6, 0.6, 0.6),
			Color = Color3.fromRGB(180, 90, 255),
			Material = Enum.Material.Neon,
		})
		ball.Parent = model
		local light = Instance.new("PointLight")
		light.Color = ball.Color
		light.Range = 6
		light.Parent = ball
		hook(Vector3.new(0, -0.55, 0))
	elseif id == "Gold" then
		local body = mesh(
			part({
				Name = "Body",
				Size = Vector3.new(1, 0.5, 0.3),
				Color = Color3.fromRGB(255, 200, 50),
				Material = Enum.Material.Foil,
			}),
			Enum.MeshType.Sphere
		)
		body.Parent = model
		part({
			Name = "Tail",
			Size = Vector3.new(0.05, 0.4, 0.4),
			CFrame = CFrame.new(-0.55, 0, 0) * CFrame.Angles(math.rad(45), 0, 0),
			Color = Color3.fromRGB(255, 170, 30),
			Material = Enum.Material.Foil,
		}).Parent =
			model
		hook(Vector3.new(0.2, -0.45, 0))
	else -- Star
		for i = 0, 4 do
			local angle = i * (2 * math.pi / 5)
			part({
				Name = "Spike",
				Size = Vector3.new(0.14, 0.55, 0.14),
				CFrame = CFrame.Angles(0, 0, angle) * CFrame.new(0, 0.35, 0),
				Color = Color3.fromRGB(255, 80, 70),
				Material = Enum.Material.Neon,
			}).Parent =
				model
		end
		local core = part({
			Name = "Core",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.35, 0.35, 0.35),
			Color = Color3.fromRGB(255, 230, 120),
			Material = Enum.Material.Neon,
		})
		core.Parent = model
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 90, 70)
		light.Range = 7
		light.Parent = core
	end

	weldAll(model, root)
	return model
end

-- Any rod or lure by id.
function ItemModels.item(id: string): Model
	local item = Items.ById[id]
	if item and item.kind == "Lure" then
		return ItemModels.lure(id)
	end
	return ItemModels.rod(id)
end

-- A fish facing +X, about 2 studs long, coloured by rarity. Dark draws a
-- black silhouette for species not caught yet.
function ItemModels.fish(rarity: string, dark: boolean?): Model
	local tier = Rarity.ByName[rarity] or Rarity.Order[1]
	local color = if dark then Color3.fromRGB(15, 15, 20) else tier.color
	local accent = if dark then color else color:Lerp(Color3.new(1, 1, 1), 0.35)
	local finMaterial = if tier.tier >= 3 and not dark then Enum.Material.Neon else Enum.Material.SmoothPlastic

	local model = Instance.new("Model")
	model.Name = "Fish"
	local body = mesh(
		part({
			Name = "Body",
			Size = Vector3.new(2, 1, 0.55),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
		}),
		Enum.MeshType.Sphere
	)
	body.Parent = model
	model.PrimaryPart = body

	part({
		Name = "Tail",
		Size = Vector3.new(0.08, 0.75, 0.75),
		CFrame = CFrame.new(-1.15, 0, 0) * CFrame.Angles(math.rad(45), 0, 0),
		Color = accent,
		Material = finMaterial,
	}).Parent =
		model
	part({
		Name = "Fin",
		Size = Vector3.new(0.7, 0.3, 0.06),
		CFrame = CFrame.new(-0.1, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-20)),
		Color = accent,
		Material = finMaterial,
	}).Parent =
		model
	if not dark then
		for _, z in { 0.24, -0.24 } do
			part({
				Name = "Eye",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.16, 0.16, 0.16),
				CFrame = CFrame.new(0.62, 0.12, z),
				Color = Color3.new(0, 0, 0),
			}).Parent =
				model
		end
	end
	if tier.tier >= 4 and not dark then
		sparkles(body, accent)
	end

	weldAll(model, body)
	return model
end

-- Anchors every part, for models that only sit still or are moved by CFrame.
function ItemModels.anchor(model: Model): Model
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then
			child.Anchored = true
		end
	end
	return model
end

return ItemModels
