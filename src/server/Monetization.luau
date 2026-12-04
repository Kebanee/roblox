--!strict
-- Game passes and developer products. Grants are idempotent: every purchase id
-- is remembered in the player's data and saved before Roblox is told it went
-- through, so a purchase is never lost or granted twice.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Boosts = require(script.Parent.Boosts)
local PlayerData = require(script.Parent.PlayerData)

local Monetization = {}

local function checkPasses(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	for _, pass in Products.Passes do
		if pass.id ~= 0 and not data.passes[pass.key] then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			if ok and owns then
				data.passes[pass.key] = true
			end
		end
	end
	PlayerData.changed(player)
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and PlayerData.get(player)
	local product = Products.ProductById[receipt.ProductId]
	if not player or not data or not product then
		-- Not loaded yet (or unknown product): Roblox retries later.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if PlayerData.addReceipt(data, tostring(receipt.PurchaseId)) then
		if product.coins then
			data.coins += product.coins * Zones.BestMultiplier(data.zones)
		end
		if product.boostSeconds then
			Boosts.addBoost(data, product.boostSeconds)
		end
		PlayerData.changed(player)
	end

	-- Only confirm once the grant is saved; otherwise Roblox will retry, and the
	-- remembered receipt id stops it from being granted again.
	if not PlayerData.save(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Monetization.start()
	PlayerData.onLoaded(function(player)
		checkPasses(player)
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		local data = PlayerData.get(player)
		if not data then
			return
		end
		for _, pass in Products.Passes do
			if pass.id == passId then
				data.passes[pass.key] = true
			end
		end
		PlayerData.changed(player)
	end)

	MarketplaceService.ProcessReceipt = processReceipt
end

return Monetization
