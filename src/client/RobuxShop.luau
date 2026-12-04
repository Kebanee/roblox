--!strict
-- The Robux shop: game passes and developer products. Prices come from Roblox
-- so they always match what the purchase prompt will say.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)
local Types = require(ReplicatedStorage.Shared.Types)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local redeemRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RedeemCode") :: RemoteFunction

local function priceText(id: number, infoType: Enum.InfoType): string
	if id == 0 then
		return "Inte uppsatt"
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(id, infoType)
	end)
	if ok and info and info.PriceInRobux then
		return `R$ {info.PriceInRobux}`
	end
	return "Köp"
end

local function row(parent: Instance, name: string, description: string, order: number): (Frame, TextButton)
	local frame: Frame = Ui.new("Frame", {
		Size = UDim2.new(1, -8, 0, 70),
		BackgroundColor3 = Ui.Colors.Card,
		LayoutOrder = order,
		Parent = parent,
	}, { Ui.corner(10), Ui.padding(8) })
	Ui.label({
		Text = name,
		Size = UDim2.fromScale(0.68, 0.5),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	Ui.label({
		Text = description,
		Font = Enum.Font.Gotham,
		TextColor3 = Ui.Colors.Muted,
		Size = UDim2.fromScale(0.68, 0.42),
		Position = UDim2.fromScale(0, 0.55),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	local button = Ui.button("…", Color3.fromRGB(0, 170, 90), {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.28, 0.9),
		Parent = frame,
	})
	return frame, button
end

local function heading(parent: Instance, text: string, order: number)
	Ui.label({
		Text = text,
		Size = UDim2.new(1, 0, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.Colors.Gold,
		LayoutOrder = order,
		Parent = parent,
	})
end

local RobuxShop = {}

function RobuxShop.build(): Frame
	local panel = Ui.panel("Butik", UDim2.fromOffset(560, 520))
	local list: ScrollingFrame = Ui.new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Parent = panel.content,
	}, { Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	-- Codes (shared on social media) go first: free things draw players in.
	heading(list, "Har du en kod?", -2)
	local codeRow: Frame = Ui.new("Frame", {
		Size = UDim2.new(1, -8, 0, 46),
		BackgroundTransparency = 1,
		LayoutOrder = -1,
		Parent = list,
	})
	local codeBox: TextBox = Ui.new("TextBox", {
		Size = UDim2.fromScale(0.68, 1),
		BackgroundColor3 = Ui.Colors.Card,
		TextColor3 = Ui.Colors.Text,
		PlaceholderText = "Skriv koden här",
		PlaceholderColor3 = Ui.Colors.Muted,
		Text = "",
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		ClearTextOnFocus = false,
		Parent = codeRow,
	}, { Ui.corner(8), Ui.padding(8) })
	local redeem = Ui.button("Lös in", Ui.Colors.Accent, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.28, 1),
		Parent = codeRow,
	})
	redeem.Activated:Connect(function()
		local answer: Types.ActionResult = redeemRemote:InvokeServer(codeBox.Text)
		Ui.toast(answer.reason or "", if answer.ok then Ui.Colors.Gold else Ui.Colors.Bad)
		if answer.ok then
			codeBox.Text = ""
		end
	end)

	heading(list, "Spelpass – köp en gång, gäller för alltid", 0)
	local passButtons: { [string]: TextButton } = {}
	for i, pass in Products.Passes do
		local _, button = row(list, pass.name, pass.description, i)
		passButtons[pass.key] = button
		button.Active = pass.id ~= 0
		button.AutoButtonColor = pass.id ~= 0
		if pass.id == 0 then
			button.BackgroundColor3 = Ui.Colors.Card
		end
		task.spawn(function()
			local text = priceText(pass.id, Enum.InfoType.GamePass)
			local state = State.current
			if not (state and state.passes[pass.key]) then
				button.Text = text
			end
		end)
		button.Activated:Connect(function()
			local state = State.current
			if pass.id ~= 0 and not (state and state.passes[pass.key]) then
				MarketplaceService:PromptGamePassPurchase(player, pass.id)
			end
		end)
	end

	heading(list, "Paket", 10)
	for i, product in Products.Products do
		local _, button = row(list, product.name, product.description, 10 + i)
		button.Active = product.id ~= 0
		button.AutoButtonColor = product.id ~= 0
		if product.id == 0 then
			button.BackgroundColor3 = Ui.Colors.Card
		end
		task.spawn(function()
			button.Text = priceText(product.id, Enum.InfoType.Product)
		end)
		button.Activated:Connect(function()
			if product.id ~= 0 then
				MarketplaceService:PromptProductPurchase(player, product.id)
			end
		end)
	end

	State.observe(function(state)
		for key, button in passButtons do
			if state.passes[key] then
				button.Text = "Ägs"
				button.BackgroundColor3 = Ui.Colors.Card
				button.AutoButtonColor = false
			end
		end
	end)

	return panel.frame
end

return RobuxShop
