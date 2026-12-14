--!nonstrict
-- All of the game's interface, built in code so it syncs with Rojo.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Format = require(Shared:WaitForChild("Format"))
local Balls = require(script.Parent.Balls)
local Effects = require(script.Parent.Effects)
local Audio = require(script.Parent.Audio)

local player = Players.LocalPlayer
local UI = {}

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Action = remotes:WaitForChild("Action") :: RemoteFunction

local state: any = nil
local timeOffset = 0 -- server os.time() - local os.time()
local giftElapsedAt = os.clock() -- os.clock() when join-elapsed was fetched (approx. join until the server answers)
local giftElapsed = 0
local giftsClaimed: { [number]: boolean } = {}

-- Palette ------------------------------------------------------------------
local C = {
	panel = Color3.fromRGB(22, 38, 72),
	panel2 = Color3.fromRGB(34, 56, 102),
	text = Color3.fromRGB(255, 255, 255),
	sub = Color3.fromRGB(190, 210, 245),
	ice = Color3.fromRGB(120, 210, 255),
	gold = Color3.fromRGB(255, 205, 60),
	green = Color3.fromRGB(70, 210, 110),
	red = Color3.fromRGB(240, 85, 85),
	orange = Color3.fromRGB(255, 150, 50),
	purple = Color3.fromRGB(160, 100, 255),
	grey = Color3.fromRGB(110, 120, 140),
}
local FONT = Enum.Font.FredokaOne

-- Helpers --------------------------------------------------------------------
local function new(class: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(r: number?): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, r or 12) })
end
local function stroke(color: Color3?, t: number?): UIStroke
	return new("UIStroke", { Color = color or Color3.fromRGB(10, 20, 40), Thickness = t or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function textStroke(): UIStroke
	return new("UIStroke", { Color = Color3.fromRGB(10, 20, 40), Thickness = 2 })
end
local function gradient(a: Color3, b: Color3): UIGradient
	return new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = 90 })
end
local function label(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or C.text
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	return new("TextLabel", props, { textStroke() })
end

local function button(props: { [string]: any }, color: Color3, onClick: () -> ()): TextButton
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or C.text
	props.TextScaled = true
	props.BackgroundColor3 = color
	props.AutoButtonColor = false
	local scale = new("UIScale", {})
	local b = new("TextButton", props, {
		corner(10),
		stroke(),
		gradient(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)),
		textStroke(),
		scale,
		new("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
	})
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1), { Scale = 1.06 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		scale.Scale = 0.92
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		Effects.sound("Click")
		onClick()
	end)
	return b
end

local function serverNow(): number
	return os.time() + timeOffset
end

local function hasPass(name: string): boolean
	return player:GetAttribute("Pass_" .. name) == true
end

-- Root ----------------------------------------------------------------------
local gui = new("ScreenGui", { Name = "SnowballHUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = false })
local uiScale = new("UIScale", { Parent = gui })

-- Toasts ---------------------------------------------------------------------
local toastHolder = new("Frame", {
	Parent = gui,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 92),
	Size = UDim2.fromOffset(560, 300),
}, { new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local toastOrder = 0
function UI.toast(text: string, kind: string?, silent: boolean?)
	local color = ({ good = C.green, warn = C.orange, event = C.purple, error = C.red } :: any)[kind or ""] or C.ice
	toastOrder += 1
	local t = new("Frame", {
		Parent = toastHolder,
		LayoutOrder = toastOrder,
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.1,
		Size = UDim2.fromOffset(540, 40),
	}, {
		corner(10),
		stroke(color, 3),
		label({ Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = text, TextColor3 = Color3.new(1, 1, 1) }),
	})
	local kids = toastHolder:GetChildren()
	local frames = 0
	for _, k in kids do
		if k:IsA("Frame") then
			frames += 1
		end
	end
	if frames > 4 then
		for _, k in kids do
			if k:IsA("Frame") and k ~= t then
				k:Destroy()
				break
			end
		end
	end
	if not silent then
		if kind == "warn" or kind == "error" then
			Effects.sound("Error")
		else
			Effects.sound("Pop")
		end
	end
	task.delay(3.5, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			task.wait(0.3)
			t:Destroy()
		end
	end)
end

local function act(action: string, arg: any?): (boolean, any, any)
	local ok, a, b, c = pcall(Action.InvokeServer, Action, action, arg)
	if not ok then
		return false, "Connection hiccup, try again", nil
	end
	if type(b) == "string" and b ~= "" then
		UI.toast(b, if a then "good" else "warn", true)
	end
	if a then
		if action == "upgrade" or action == "equipSkin" then
			Effects.sound("Upgrade", 1, 0.95 + math.random() * 0.1)
		elseif action == "redeem" or action == "daily" or action == "playtime" then
			Effects.sound("Gift")
		elseif action == "teleport" then
			Effects.sound("Whoosh")
		end
	elseif b ~= nil then
		Effects.sound("Error")
	end
	return a, b, c
end

-- Top-left stats ------------------------------------------------------------
local stats = new("Frame", {
	Parent = gui,
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.15,
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.fromOffset(250, 112),
}, { corner(14), stroke() })
local coinsLabel = label({ Parent = stats, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 42), Text = "🪙 0", TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left })
local rebirthLabel = label({ Parent = stats, Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -24, 0, 26), Text = "♻️ Rebirths: 0  (x1 snow)", TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left })
local boostLabel = label({ Parent = stats, Position = UDim2.fromOffset(12, 78), Size = UDim2.new(1, -24, 0, 26), Text = "", TextColor3 = C.green, TextXAlignment = Enum.TextXAlignment.Left })

-- Snowman spirit bar (top centre) ------------------------------------------
local spirit = new("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(420, 70),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.15,
}, { corner(14), stroke() })
local spiritTitle = label({ Parent = spirit, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 26), Text = "⛄ Giant Snowman Spirit" })
local spiritBg = new("Frame", { Parent = spirit, Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -28, 0, 24), BackgroundColor3 = Color3.fromRGB(12, 22, 44) }, { corner(10) })
local spiritFill = new("Frame", { Parent = spiritBg, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.ice }, { corner(10), gradient(Color3.fromRGB(170, 235, 255), Color3.fromRGB(70, 160, 255)) })
local spiritText = label({ Parent = spiritBg, Size = UDim2.fromScale(1, 1), Text = "0 / 30", ZIndex = 3 })

-- Snow bar (bottom centre) ---------------------------------------------------
local bottom = new("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -18),
	Size = UDim2.fromOffset(480, 120),
	BackgroundTransparency = 1,
})
local hintLabel = label({ Parent = bottom, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 0), Text = "", TextColor3 = Color3.fromRGB(255, 245, 180) })
local zoneLabel = label({ Parent = bottom, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 32), Text = "", TextColor3 = C.sub })
local barBg = new("Frame", { Parent = bottom, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.panel }, { corner(14), stroke() })
local barFill = new("Frame", { Parent = barBg, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.ice }, { corner(14), gradient(Color3.fromRGB(230, 248, 255), Color3.fromRGB(110, 190, 255)) })
local barText = label({ Parent = barBg, Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = "❄️ 0 / 40", ZIndex = 3 })
local sellBtn = button({ Parent = bottom, AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(1, 10, 0, 62), Size = UDim2.fromOffset(110, 50), Text = "💰 SELL", Visible = false }, C.gold, function()
	act("sell")
end)

-- Side menu -----------------------------------------------------------------
local menu = new("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 20),
	Size = UDim2.fromOffset(96, 520),
	BackgroundTransparency = 1,
}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

-- Window ---------------------------------------------------------------------
local window = new("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromOffset(620, 460),
	BackgroundColor3 = C.panel,
	Visible = false,
}, { corner(18), stroke(Color3.fromRGB(10, 20, 40), 4), gradient(Color3.fromRGB(40, 66, 120), Color3.fromRGB(22, 38, 72)) })
local windowScale = new("UIScale", { Parent = window })
local windowTitle = label({ Parent = window, Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -90, 0, 44), Text = "", TextXAlignment = Enum.TextXAlignment.Left })
local content = new("ScrollingFrame", {
	Parent = window,
	Position = UDim2.fromOffset(16, 64),
	Size = UDim2.new(1, -32, 1, -80),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
})
local openName: string? = nil
local renderers: { [string]: () -> () } = {}

local function closeWindow()
	window.Visible = false
	openName = nil
end
button({ Parent = window, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(48, 44), Text = "X" }, C.red, closeWindow)

local function clear()
	for _, c in content:GetChildren() do
		c:Destroy()
	end
end

local function listLayout()
	new("UIListLayout", { Parent = content, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	new("UIPadding", { Parent = content, PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) })
end

local function card(order: number, height: number?): Frame
	return new("Frame", {
		Parent = content,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height or 86),
		BackgroundColor3 = C.panel2,
	}, { corner(12), stroke(Color3.fromRGB(10, 20, 40), 2) })
end

local function openWindow(name: string, title: string)
	if openName == name then
		closeWindow()
		return
	end
	openName = name
	windowTitle.Text = title
	window.Visible = true
	windowScale.Scale = 0.85
	TweenService:Create(windowScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	content.CanvasPosition = Vector2.zero
	renderers[name]()
end

local function rerender()
	if openName and window.Visible then
		local pos = content.CanvasPosition
		renderers[openName]()
		content.CanvasPosition = pos
	end
end

-- Panels ----------------------------------------------------------------------
renderers.Upgrades = function()
	clear()
	listLayout()
	if not state then
		return
	end
	for i, key in Config.UpgradeOrder do
		local u = Config.Upgrades[key]
		local level = state.Levels[key] or 0
		local f = card(i)
		label({ Parent = f, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(60, 70), Text = u.Icon })
		label({ Parent = f, Position = UDim2.fromOffset(80, 8), Size = UDim2.new(1, -260, 0, 32), Text = u.Name .. "  (Lv " .. level .. ")", TextXAlignment = Enum.TextXAlignment.Left })
		local now, nxt
		if key == "Capacity" then
			now, nxt = Format.short(Formulas.capacity(level)), Format.short(Formulas.capacity(level + 1))
		elseif key == "Power" then
			now, nxt = "x" .. string.format("%.3g", Formulas.powerMult(level)), "x" .. string.format("%.3g", Formulas.powerMult(level + 1))
		else
			now, nxt = string.format("%.0f", Formulas.walkSpeed(level, false)), string.format("%.0f", Formulas.walkSpeed(level + 1, false))
		end
		label({ Parent = f, Position = UDim2.fromOffset(80, 44), Size = UDim2.new(1, -260, 0, 28), Text = u.Desc .. ":  " .. now .. " → " .. nxt, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left })
		if level >= u.Max then
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 40), Text = "MAX ⭐", TextColor3 = C.gold })
		else
			local cost = Formulas.upgradeCost(key, level)
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(160, 52), Text = "🪙 " .. Format.short(cost) }, if state.Coins >= cost then C.green else C.grey, function()
				act("upgrade", key)
			end)
		end
	end
end

renderers.Zones = function()
	clear()
	listLayout()
	if not state then
		return
	end
	local hub = card(0, 64)
	label({ Parent = hub, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -200, 0, 44), Text = "🏠 Snowy Village (Hub)", TextXAlignment = Enum.TextXAlignment.Left })
	button({ Parent = hub, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 46), Text = "Teleport" }, C.ice, function()
		act("teleport", 0)
		closeWindow()
	end)
	for i, zone in Config.Zones do
		local f = card(i)
		local unlocked = state.Zones[tostring(i)] == true
		label({ Parent = f, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -200, 0, 36), Text = (if unlocked then "📍 " else "🔒 ") .. zone.Name, TextColor3 = zone.Color, TextXAlignment = Enum.TextXAlignment.Left })
		label({ Parent = f, Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -200, 0, 28), Text = "x" .. Format.short(zone.Mult) .. " snow" .. (if zone.PvP then "   ⚠️ Avalanche zone (big balls flatten small ones)" else ""), TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left })
		if unlocked then
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 50), Text = "Teleport" }, C.ice, function()
				act("teleport", i)
				closeWindow()
			end)
		elseif state.Zones[tostring(i - 1)] then
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 50), Text = "🪙 " .. Format.short(zone.Cost) }, if state.Coins >= zone.Cost then C.green else C.grey, function()
				local ok = act("unlockZone", i)
				if ok then
					closeWindow()
				end
			end)
		else
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 34), Text = "Locked", TextColor3 = C.grey })
		end
	end
end

renderers.Rebirth = function()
	clear()
	listLayout()
	if not state then
		return
	end
	local cost = Formulas.rebirthCost(state.Rebirths)
	local f = card(1, 300)
	label({ Parent = f, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 44), Text = "♻️ Rebirth " .. state.Rebirths .. " → " .. (state.Rebirths + 1) })
	label({ Parent = f, Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -32, 0, 36), Text = "Snow multiplier: x" .. Formulas.rebirthMult(state.Rebirths) .. "  →  x" .. Formulas.rebirthMult(state.Rebirths + 1), TextColor3 = C.green })
	label({ Parent = f, Position = UDim2.fromOffset(16, 104), Size = UDim2.new(1, -32, 0, 52), Text = "Resets coins, upgrades and zones 3+. Keeps skins, codes and the first two zones. Rebirths unlock new ball skins!", TextColor3 = C.sub, TextWrapped = true })
	local pbg = new("Frame", { Parent = f, Position = UDim2.fromOffset(16, 168), Size = UDim2.new(1, -32, 0, 34), BackgroundColor3 = Color3.fromRGB(12, 22, 44) }, { corner(10) })
	new("Frame", { Parent = pbg, Size = UDim2.fromScale(math.clamp(state.Coins / cost, 0, 1), 1), BackgroundColor3 = C.purple }, { corner(10) })
	label({ Parent = pbg, Size = UDim2.fromScale(1, 1), Text = "🪙 " .. Format.short(state.Coins) .. " / " .. Format.short(cost), ZIndex = 3 })
	button({ Parent = f, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 220), Size = UDim2.fromOffset(240, 60), Text = "REBIRTH!" }, if state.Coins >= cost then C.purple else C.grey, function()
		local ok = act("rebirth")
		if ok then
			closeWindow()
		end
	end)
end

renderers.Skins = function()
	clear()
	new("UIGridLayout", { Parent = content, CellSize = UDim2.fromOffset(170, 190), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	if not state then
		return
	end
	for i, skin in Config.Skins do
		local usable = (skin.Rebirths ~= nil and state.Rebirths >= skin.Rebirths) or (skin.Pass ~= nil and hasPass(skin.Pass)) or state.Skins[skin.Id] == true
		local f = new("Frame", { Parent = content, LayoutOrder = i, BackgroundColor3 = C.panel2 }, { corner(12), stroke(if state.Skin == skin.Id then C.gold else Color3.fromRGB(10, 20, 40), 3) })
		new("Frame", { Parent = f, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(80, 80), BackgroundColor3 = skin.Color }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(Color3.new(1, 1, 1), 2) })
		label({ Parent = f, Position = UDim2.fromOffset(6, 98), Size = UDim2.new(1, -12, 0, 28), Text = skin.Name })
		if state.Skin == skin.Id then
			label({ Parent = f, Position = UDim2.fromOffset(6, 136), Size = UDim2.new(1, -12, 0, 40), Text = "Equipped ✅", TextColor3 = C.green })
		elseif usable then
			button({ Parent = f, Position = UDim2.fromOffset(14, 134), Size = UDim2.new(1, -28, 0, 44), Text = "Equip" }, C.ice, function()
				act("equipSkin", skin.Id)
			end)
		else
			local req = if skin.Rebirths then "♻️ Rebirth " .. skin.Rebirths elseif skin.Pass then "💎 " .. skin.Pass .. " pass" else "🎁 Daily streak"
			label({ Parent = f, Position = UDim2.fromOffset(6, 136), Size = UDim2.new(1, -12, 0, 36), Text = "🔒 " .. req, TextColor3 = C.grey })
		end
	end
end

local function dailyWait(): number
	if not state then
		return 0
	end
	return Config.Daily.CooldownHours * 3600 - (serverNow() - state.LastDaily)
end

local function giftElapsedNow(): number
	return giftElapsed + (os.clock() - giftElapsedAt)
end

local function refreshGiftTimes()
	local ok, success, elapsed, claimed = pcall(Action.InvokeServer, Action, "giftTimes")
	if ok and success and type(elapsed) == "number" and type(claimed) == "table" then
		giftElapsed = elapsed
		giftElapsedAt = os.clock()
		giftsClaimed = {}
		for _, i in claimed do
			giftsClaimed[i] = true
		end
	end
end

renderers.Rewards = function()
	clear()
	listLayout()
	if not state then
		return
	end
	local daily = card(1, 170)
	label({ Parent = daily, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 32), Text = "📅 Daily Streak (missed days never reset it!)" })
	local row = new("Frame", { Parent = daily, Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 56), BackgroundTransparency = 1 }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, r in Config.Daily.Rewards do
		local done = i <= state.DailyDay
		local tile = new("Frame", { Parent = row, LayoutOrder = i, Size = UDim2.new(1 / 7, -6, 1, 0), BackgroundColor3 = if done then C.green else C.panel }, { corner(8), stroke(Color3.fromRGB(10, 20, 40), 2) })
		label({ Parent = tile, Size = UDim2.new(1, -6, 0.5, 0), Position = UDim2.fromOffset(3, 2), Text = "Day " .. i })
		label({ Parent = tile, Size = UDim2.new(1, -6, 0.45, 0), Position = UDim2.new(0, 3, 0.5, 0), Text = if r.Skin then "🎨" elseif r.BoostMinutes then "⚡" else "🪙", TextColor3 = C.gold })
	end
	local w = dailyWait()
	button({ Parent = daily, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 112), Size = UDim2.fromOffset(260, 48), Text = if w > 0 then "⏳ " .. Format.time(w) else "🎁 CLAIM DAY " .. (state.DailyDay % 7 + 1) }, if w > 0 then C.grey else C.green, function()
		act("daily")
	end)

	label({ Parent = content, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 32), Text = "⏱️ Playtime Gifts (this session)" })
	local elapsed = giftElapsedNow()
	for i, g in Config.PlaytimeGifts do
		local f = card(2 + i, 60)
		local what = {}
		if g.Coins then
			table.insert(what, "🪙 " .. g.Coins .. "x capacity")
		end
		if g.BoostMinutes then
			table.insert(what, "⚡ " .. g.BoostMinutes .. " min 2x snow")
		end
		label({ Parent = f, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -200, 0, 40), Text = g.Minutes .. " min: " .. table.concat(what, " + "), TextXAlignment = Enum.TextXAlignment.Left })
		local left = g.Minutes * 60 - elapsed
		if giftsClaimed[i] then
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 34), Text = "Claimed ✅", TextColor3 = C.green })
		else
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 44), Text = if left > 0 then Format.time(left) else "CLAIM" }, if left > 0 then C.grey else C.green, function()
				local ok = act("playtime", i)
				if ok then
					giftsClaimed[i] = true
					rerender()
				end
			end)
		end
	end
end

renderers.Codes = function()
	clear()
	listLayout()
	local f = card(1, 200)
	label({ Parent = f, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 36), Text = "🎟️ Enter a code" })
	local box = new("TextBox", {
		Parent = f,
		Position = UDim2.fromOffset(20, 56),
		Size = UDim2.new(1, -40, 0, 52),
		BackgroundColor3 = Color3.fromRGB(12, 22, 44),
		Font = FONT,
		TextScaled = true,
		TextColor3 = C.text,
		PlaceholderText = "type code here...",
		PlaceholderColor3 = C.grey,
		Text = "",
		ClearTextOnFocus = false,
	}, { corner(10), new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
	button({ Parent = f, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 122), Size = UDim2.fromOffset(220, 54), Text = "REDEEM" }, C.green, function()
		act("redeem", box.Text)
	end)
	label({ Parent = content, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 60), Text = "New codes drop at like & visit milestones!\nFollow @SnowballSmashRBX & join the Discord 💬", TextColor3 = C.sub })
end

local function promptPass(id: number)
	if id == 0 then
		UI.toast("This item isn't for sale yet. Check back soon!", "warn")
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, id)
end
local function promptProduct(id: number)
	if id == 0 then
		UI.toast("This item isn't for sale yet. Check back soon!", "warn")
		return
	end
	MarketplaceService:PromptProductPurchase(player, id)
end

renderers.Store = function()
	clear()
	listLayout()
	label({ Parent = content, LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 30), Text = "💎 Game Passes (forever)", TextColor3 = C.gold })
	for i, key in Config.PassOrder do
		local p = Config.GamePasses[key]
		local f = card(i, 70)
		label({ Parent = f, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -200, 0, 30), Text = p.Name, TextXAlignment = Enum.TextXAlignment.Left })
		label({ Parent = f, Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -200, 0, 24), Text = p.Desc, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left })
		if hasPass(key) then
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 34), Text = "Owned ✅", TextColor3 = C.green })
		else
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 46), Text = "R$ " .. p.Price }, C.green, function()
				promptPass(p.Id)
			end)
		end
	end
	label({ Parent = content, LayoutOrder = 50, Size = UDim2.new(1, 0, 0, 30), Text = "🎁 Boosts & Coins", TextColor3 = C.gold })
	for i, key in Config.ProductOrder do
		local p = Config.Products[key]
		if not (p.Once and state and state.BoughtOnce and state.BoughtOnce[key]) then
			local f = card(50 + i, 70)
			label({ Parent = f, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -200, 0, 30), Text = p.Name, TextXAlignment = Enum.TextXAlignment.Left })
			label({ Parent = f, Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -200, 0, 24), Text = p.Desc, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left })
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 46), Text = "R$ " .. p.Price }, C.ice, function()
				promptProduct(p.Id)
			end)
		end
	end
end

-- Settings ----------------------------------------------------------------------
local settings = { Music = true, Sfx = true, LowGfx = false }
function UI.applySettings(s: any)
	for k, v in s do
		if settings[k] ~= nil and type(v) == "boolean" then
			settings[k] = v
		end
	end
	Audio.setMusic(settings.Music)
	Audio.setSfx(settings.Sfx)
	Effects.quality = if settings.LowGfx then 0.4 else 1
	Balls.setLowGraphics(settings.LowGfx)
end

renderers.Settings = function()
	clear()
	listLayout()
	local rows = {
		{ "Music", "🎵 Music" },
		{ "Sfx", "🔊 Sound effects" },
		{ "LowGfx", "🥔 Low graphics (less snow & particles)" },
	}
	for i, r in rows do
		local key, text = r[1], r[2]
		local f = card(i, 70)
		label({ Parent = f, Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -200, 0, 42), Text = text, TextXAlignment = Enum.TextXAlignment.Left })
		local on = settings[key]
		button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(130, 48), Text = if on then "ON" else "OFF" }, if on then C.green else C.grey, function()
			settings[key] = not settings[key]
			UI.applySettings(settings)
			task.spawn(function()
				pcall(Action.InvokeServer, Action, "settings", settings)
			end)
			rerender()
		end)
	end
end

-- Coins fly from the middle of the screen into the counter when you sell.
local function coinFly(amount: number)
	local count = math.clamp(math.floor(math.log10(amount + 1) * 2) + 3, 4, 12)
	local target = coinsLabel.AbsolutePosition + Vector2.new(30, coinsLabel.AbsoluteSize.Y / 2)
	local vp = Workspace.CurrentCamera.ViewportSize
	local scale = uiScale.Scale
	for i = 1, count do
		local start = Vector2.new(vp.X / 2 + math.random(-120, 120), vp.Y * 0.62 + math.random(-60, 60))
		local coin = new("TextLabel", {
			Parent = gui,
			Text = "🪙",
			TextScaled = true,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(34, 34),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(start.X / scale, start.Y / scale),
			ZIndex = 20,
		})
		task.delay(i * 0.04, function()
			local tw = TweenService:Create(coin, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromOffset(target.X / scale, target.Y / scale),
				Size = UDim2.fromOffset(22, 22),
			})
			tw:Play()
			tw.Completed:Connect(function()
				coin:Destroy()
				Effects.sound("Click", 0.6, 1.2 + i * 0.04)
			end)
		end)
	end
end

-- Menu buttons -----------------------------------------------------------------
local badges: { [string]: Frame } = {}
local menuButtons: { [string]: TextButton } = {}
local MENU = {
	{ "Upgrades", "🛒", "Upgrades", C.green },
	{ "Zones", "🗺️", "Zones", C.ice },
	{ "Rebirth", "♻️", "Rebirth", C.purple },
	{ "Skins", "🎨", "Ball Skins", C.orange },
	{ "Rewards", "🎁", "Rewards", C.gold },
	{ "Codes", "🎟️", "Codes", Color3.fromRGB(255, 110, 170) },
	{ "Store", "💎", "Store", Color3.fromRGB(80, 200, 255) },
	{ "Settings", "⚙️", "Settings", C.grey },
}
for i, m in MENU do
	local key, icon, title, color = m[1], m[2], m[3], m[4]
	local b = button({ Parent = menu, LayoutOrder = i, Size = UDim2.fromOffset(92, 56), Text = icon .. "\n" .. key, TextWrapped = true }, color, function()
		if key == "Rewards" then
			refreshGiftTimes()
		end
		openWindow(key, icon .. " " .. title)
	end)
	menuButtons[key] = b
	badges[key] = new("Frame", {
		Parent = b,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = C.red,
		Visible = false,
		ZIndex = 5,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), label({ Size = UDim2.fromScale(1, 1), Text = "!", ZIndex = 6 }) })
end

-- Tutorial arrow ----------------------------------------------------------------
local beam: Beam? = nil
local beamTarget: Attachment? = nil
local sellPads: { BasePart } = {}
local function indexSellPads()
	local map = Workspace:FindFirstChild("Map")
	if not map then
		return
	end
	table.clear(sellPads)
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "SellPad" then
			table.insert(sellPads, d)
		end
	end
end
local function nearestSellPad(from: Vector3): BasePart?
	local best, bestD = nil, math.huge
	for _, d in sellPads do
		local dist = (d.Position - from).Magnitude
		if dist < bestD then
			best, bestD = d, dist
		end
	end
	return best
end

local function setBeam(show: boolean)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not show or not root then
		if beam then
			beam.Enabled = false
		end
		return
	end
	local pad = nearestSellPad(root.Position)
	if not pad then
		return
	end
	if not beam or not beam.Parent or (beam.Attachment0 and beam.Attachment0.Parent ~= root) then
		if beam then
			beam:Destroy()
		end
		if beamTarget then
			beamTarget:Destroy()
		end
		local a0 = new("Attachment", { Parent = root })
		beamTarget = new("Attachment", { Parent = Workspace.Terrain })
		beam = new("Beam", {
			Parent = root,
			Attachment0 = a0,
			Attachment1 = beamTarget,
			Width0 = 1.6,
			Width1 = 1.6,
			Color = ColorSequence.new(Color3.fromRGB(255, 230, 90)),
			LightEmission = 1,
			FaceCamera = true,
			Segments = 20,
			CurveSize0 = 8,
			Transparency = NumberSequence.new(0.15),
		})
	end
	(beamTarget :: Attachment).WorldPosition = pad.Position + Vector3.new(0, 3, 0);
	(beam :: Beam).Enabled = true
end

-- State updates -----------------------------------------------------------------
local lastCoins = -1
local lastZoneKey = ""
local function onState(s: any)
	local first = state == nil
	local prev = state
	state = s
	timeOffset = s.ServerTime - os.time()
	local zoneKey = table.concat((function()
		local k = {}
		for z in s.Zones do
			table.insert(k, z)
		end
		table.sort(k)
		return k
	end)(), ",")
	if zoneKey ~= lastZoneKey then
		lastZoneKey = zoneKey
		Balls.zones = s.Zones
		Balls.refreshGates()
	end
	if first and s.Settings then
		UI.applySettings(s.Settings)
	end
	if lastCoins >= 0 and s.Coins > lastCoins then
		local scale = coinsLabel:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = coinsLabel })
		scale.Scale = 1.25
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	lastCoins = s.Coins
	if first then
		UI.toast("❄️ Welcome to " .. Config.GameName .. "! Walk to roll your snowball!", "event")
		task.spawn(refreshGiftTimes) -- the call in init may have hit the server before our data loaded
	end
	-- Snow-only updates arrive several times a second while rolling; rebuilding the open
	-- window then eats button clicks, and the Codes window would wipe what you're typing.
	if openName ~= "Codes" and (first or s.Coins ~= prev.Coins or s.Rebirths ~= prev.Rebirths or s.Skin ~= prev.Skin or s.LastDaily ~= prev.LastDaily or s.BoostEnds ~= prev.BoostEnds or s.Tutorial ~= prev.Tutorial) then
		rerender()
	end
end

local function zoneIndex(): number
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then Formulas.zoneAt(root.Position.Z) else 0
end

local wasFull = false
local pulseHint, pulseUpgrade = false, false
local function animate()
	local pulse = (math.sin(os.clock() * 6) + 1) / 2
	if pulseHint then
		hintLabel.TextTransparency = pulse * 0.4
	end
	if pulseUpgrade then
		local upScale = menuButtons.Upgrades:FindFirstChildOfClass("UIScale")
		if upScale then
			upScale.Scale = 1 + pulse * 0.12
		end
	end
end
local function frame()
	-- Spirit bar / blizzard
	local now = Workspace:GetServerTimeNow()
	local bEnd = ReplicatedStorage:GetAttribute("BlizzardEnd") or 0
	if bEnd > now then
		spiritTitle.Text = "🌨️ BLIZZARD! x" .. Config.Snowman.BlizzardMult .. " SNOW"
		spiritFill.Size = UDim2.fromScale(math.clamp((bEnd - now) / Config.Snowman.BlizzardDuration, 0, 1), 1)
		spiritFill.BackgroundColor3 = C.purple
		spiritText.Text = Format.time(bEnd - now)
	else
		local p = ReplicatedStorage:GetAttribute("SpiritPoints") or 0
		local g = ReplicatedStorage:GetAttribute("SpiritGoal") or 30
		spiritTitle.Text = "⛄ Fill the Giant Snowman → x" .. Config.Snowman.BlizzardMult .. " Blizzard"
		spiritFill.Size = UDim2.fromScale(math.clamp(p / g, 0, 1), 1)
		spiritText.Text = "Sells " .. p .. " / " .. g
		spiritFill.BackgroundColor3 = C.ice
	end

	if not state then
		return
	end
	coinsLabel.Text = "🪙 " .. Format.short(state.Coins)
	rebirthLabel.Text = "♻️ Rebirths: " .. state.Rebirths .. "  (x" .. Formulas.rebirthMult(state.Rebirths) .. " snow)"
	local boostLeft = state.BoostEnds - serverNow()
	boostLabel.Text = if boostLeft > 0 then "⚡ 2x Snow: " .. Format.time(boostLeft) else (if hasPass("VIP") then "👑 VIP" else "")

	local cap = Formulas.capacity(state.Levels.Capacity)
	local frac = math.clamp(state.Snow / cap, 0, 1)
	barFill.Size = UDim2.fromScale(math.max(frac, 0.02), 1)
	local full = state.Snow >= cap
	if full and not wasFull then
		Effects.sound("Pop", 1.2, 0.7)
		local sc = barBg:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = barBg })
		sc.Scale = 1.12
		TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
	end
	wasFull = full
	barText.Text = (if full then "FULL! " else "❄️ ") .. Format.short(state.Snow) .. " / " .. Format.short(cap)
	barFill.BackgroundColor3 = if full then C.orange else C.ice
	sellBtn.Visible = hasPass("AutoSell") or hasPass("VIP")

	local z = zoneIndex()
	if z == 0 then
		zoneLabel.Text = "🏠 Snowy Village: head forward into the Meadow!"
	else
		local zone = Config.Zones[z]
		zoneLabel.Text = "📍 " .. zone.Name .. "  x" .. Format.short(zone.Mult) .. " ❄️" .. (if zone.PvP then "  ⚠️ AVALANCHE ZONE" else "")
	end

	-- Hints / tutorial
	if full and not hasPass("AutoSell") then
		hintLabel.Text = "⭐ Your ball is FULL! Follow the arrow to a SELL pad ⭐"
		pulseHint = true
		setBeam(true)
	else
		setBeam(false)
		pulseHint = false
		hintLabel.TextTransparency = 0
		if state.Tutorial == 0 then
			hintLabel.Text = if z == 0 then "👉 Walk forward into the Meadow to start rolling!" else "❄️ Keep walking to roll up snow!"
		elseif state.Tutorial == 1 then
			hintLabel.Text = "❄️ Fill your ball, then sell it for coins!"
		elseif state.Tutorial == 2 then
			hintLabel.Text = "🛒 Spend your coins on Upgrades!"
		elseif state.Tutorial == 3 then
			hintLabel.Text = "💥 Bigger balls SMASH fences, trees & houses!"
		else
			hintLabel.Text = ""
		end
	end
	local wantPulse = state.Tutorial == 2
	if pulseUpgrade and not wantPulse then
		local upScale = menuButtons.Upgrades:FindFirstChildOfClass("UIScale")
		if upScale then
			upScale.Scale = 1
		end
	end
	pulseUpgrade = wantPulse

	-- Badges
	badges.Rewards.Visible = dailyWait() <= 0 or (function()
		local e = giftElapsedNow()
		for i, g in Config.PlaytimeGifts do
			if not giftsClaimed[i] and e >= g.Minutes * 60 then
				return true
			end
		end
		return false
	end)()
	local anyUpgrade = false
	for _, key in Config.UpgradeOrder do
		local level = state.Levels[key] or 0
		if level < Config.Upgrades[key].Max and state.Coins >= Formulas.upgradeCost(key, level) then
			anyUpgrade = true
		end
	end
	badges.Upgrades.Visible = anyUpgrade
	badges.Rebirth.Visible = state.Coins >= Formulas.rebirthCost(state.Rebirths)
	local nextZone = nil
	for i, zone in Config.Zones do
		if not state.Zones[tostring(i)] then
			nextZone = zone
			break
		end
	end
	badges.Zones.Visible = nextZone ~= nil and state.Coins >= nextZone.Cost
end

local function rescale()
	local vp = Workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 800), 0.55, 1.15)
end

function UI.init()
	gui.Parent = player:WaitForChild("PlayerGui")
	indexSellPads()
	rescale()
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

	local stateEvent = remotes:WaitForChild("State") :: RemoteEvent
	stateEvent.OnClientEvent:Connect(onState)
	local notify = remotes:WaitForChild("Notify") :: RemoteEvent
	notify.OnClientEvent:Connect(function(text: string, kind: string?)
		UI.toast(text, kind)
	end)
	player.AttributeChanged:Connect(function(attr)
		if string.sub(attr, 1, 5) == "Pass_" then
			rerender()
		end
	end)
	Effects.onSell = function(coins: number)
		coinFly(coins)
		if state and state.Tutorial == 3 then
			task.delay(20, function()
				act("tutorial", 4)
			end)
		end
	end

	-- Gate prompts open the Zones window.
	local map = Workspace:WaitForChild("Map")
	local gates = map:WaitForChild("Gates")
	local function hookPrompt(d: Instance)
		if d:IsA("ProximityPrompt") then
			d.Triggered:Connect(function()
				openWindow("Zones", "🗺️ Zones")
			end)
		end
	end
	for _, d in gates:GetDescendants() do
		hookPrompt(d)
	end
	-- With instance streaming, gate parts can arrive later: hook them and re-apply open/closed.
	gates.DescendantAdded:Connect(function(d)
		hookPrompt(d)
		if d:IsA("BasePart") or d:IsA("ProximityPrompt") then
			Balls.refreshGates()
		end
	end)

	refreshGiftTimes()
	-- HUD text/badges refresh 10x a second; only the cheap pulse animation runs every frame.
	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		animate()
		acc += dt
		if acc >= 0.1 then
			acc = 0
			frame()
		end
	end)
	-- Re-render the open window every second for timers.
	task.spawn(function()
		while true do
			task.wait(1)
			if openName == "Rewards" then
				rerender()
			end
		end
	end)
end

return UI
