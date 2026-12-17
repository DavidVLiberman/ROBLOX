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
		Monetization.vipTag(player)
	end
	Gameplay.markDirty(player)
end

-- Admin /pass turns a pass on without buying it (src/server/Admin.luau).
Monetization.grantPass = applyPass

-- Overhead "VIP" tag, re-added on every respawn.
function Monetization.vipTag(player: Player)
	local function add(character: Model)
		local head = character:WaitForChild("Head", 10)
		if not head or head:FindFirstChild("VipTag") then
			return
		end
		local gui = Instance.new("BillboardGui")
		gui.Name = "VipTag"
		gui.Size = UDim2.fromOffset(110, 34)
		gui.StudsOffset = Vector3.new(0, 2.6, 0)
		gui.AlwaysOnTop = false
		gui.MaxDistance = 80
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(255, 200, 60)
		label.Text = "VIP"
		label.TextColor3 = Color3.fromRGB(60, 35, 0)
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		Instance.new("UICorner", label).CornerRadius = UDim.new(1, 0)
		local stroke = Instance.new("UIStroke", label)
		stroke.Color = Color3.fromRGB(120, 70, 0)
		stroke.Thickness = 2
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		label.Parent = gui
		gui.Parent = head
	end
	if player:GetAttribute("VipTagHooked") then
		return
	end
	player:SetAttribute("VipTagHooked", true)
	if player.Character then
		task.spawn(add, player.Character)
	end
	player.CharacterAdded:Connect(add)
end

-- Pass checks can fail under launch load: retry with backoff, then once more on respawn.
local function checkPass(player: Player, name: string, id: number): boolean
	for _, delay in { 0, 1, 3, 6 } do
		if delay > 0 then
			task.wait(delay)
		end
		if not player.Parent then
			return true
		end
		local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
		if ok then
			if owns then
				applyPass(player, name)
			end
			return true
		end
	end
	return false
end

function Monetization.onPlayer(player: Player)
	for name, pass in Config.GamePasses do
		if pass.Id ~= 0 then
			task.spawn(function()
				if not checkPass(player, name, pass.Id) then
					player.CharacterAdded:Wait()
					checkPass(player, name, pass.Id)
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
