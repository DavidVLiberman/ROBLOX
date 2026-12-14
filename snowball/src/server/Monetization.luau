--!nonstrict
-- Game passes and developer products. Fill in the IDs in Shared/Config.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Gameplay = require(script.Parent.Gameplay)
local Event = require(script.Parent.Event)

local Monetization = {}

local function passNameById(id: number): string?
	for name, pass in Config.GamePasses do
		if pass.Id ~= 0 and pass.Id == id then
			return name
		end
	end
	return nil
end

local function applyPass(player: Player, name: string)
	player:SetAttribute("Pass_" .. name, true)
	if name == "Speed" then
		Gameplay.applyWalkSpeed(player)
	end
	if name == "VIP" then
		player:SetAttribute("VIP", true)
	end
	Gameplay.markDirty(player)
end

function Monetization.onPlayer(player: Player)
	for name, pass in Config.GamePasses do
		if pass.Id ~= 0 then
			task.spawn(function()
				local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
				if ok and owns then
					applyPass(player, name)
				end
			end)
		end
	end
end

local function grantProduct(player: Player, data: any, name: string, product: any): boolean
	if product.Once then
		if data.BoughtOnce[name] then
			-- Already owned: still honour the payment with coins so nobody loses Robux.
			product = { Name = product.Name, CapacityCoins = product.CapacityCoins }
		end
		data.BoughtOnce[name] = true
	end
	if product.CapacityCoins then
		data.Coins += math.floor(Gameplay.capacity(data) * product.CapacityCoins)
	end
	if product.BoostMinutes then
		Gameplay.addBoost(data, product.BoostMinutes)
	end
	if product.Fill then
		data.Snow = Gameplay.capacity(data)
	end
	if product.Blizzard then
		Event.start()
		for _, p in Players:GetPlayers() do
			Gameplay.notify(p, "🌨️ " .. player.DisplayName .. " summoned a SERVER BLIZZARD! x3 snow for everyone!", "good")
		end
	end
	Gameplay.markDirty(player)
	Gameplay.notify(player, "💎 Thanks for buying " .. product.Name .. "!", "good")
	return true
end

function Monetization.init()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then
			local name = passNameById(passId)
			if name then
				applyPass(player, name)
				Gameplay.notify(player, "💎 You got " .. Config.GamePasses[name].Name .. "! Thank you!", "good")
			end
		end
	end)

	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local data = player and Data.get(player)
		if not player or not data then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		for _, id in data.Purchases do
			if id == receipt.PurchaseId then
				-- Already granted in memory; only confirm once it is actually saved.
				return if Data.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
			end
		end
		for name, product in Config.Products do
			if product.Id ~= 0 and product.Id == receipt.ProductId then
				local ok = pcall(grantProduct, player, data, name, product)
				if not ok then
					return Enum.ProductPurchaseDecision.NotProcessedYet
				end
				table.insert(data.Purchases, receipt.PurchaseId)
				while #data.Purchases > 50 do
					table.remove(data.Purchases, 1)
				end
				if not Data.save(player) then
					-- Not persisted yet: Roblox retries later; the PurchaseId above stops a double grant this session.
					return Enum.ProductPurchaseDecision.NotProcessedYet
				end
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return Monetization
