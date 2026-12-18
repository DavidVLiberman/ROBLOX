--!nonstrict
-- All of the game's interface, built in code so it syncs with Rojo.
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Format = require(Shared:WaitForChild("Format"))
local Balls = require(script.Parent.Balls)
local Buddies = require(script.Parent.Buddies)
local AutoRoll = require(script.Parent.AutoRoll)
local Effects = require(script.Parent.Effects)
local Audio = require(script.Parent.Audio)

local player = Players.LocalPlayer
local UI = { starterTrail = require(script.Parent.StarterTrail), icons = require(script.Parent.Icons) }
local UIC = Config.UI or {}

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Action = remotes:WaitForChild("Action") :: RemoteFunction

local state: any = nil
local timeOffset = 0 -- server os.time() - local os.time()
local giftElapsedAt = os.clock() -- os.clock() when join-elapsed was fetched (approx. join until the server answers)
local giftElapsed = 0
local giftsClaimed: { [number]: boolean } = {}
local sessionStart = os.clock()

-- Palette ------------------------------------------------------------------
local C = {
	panel = Color3.fromRGB(46, 112, 214),
	panel2 = Color3.fromRGB(78, 150, 240),
	dark = Color3.fromRGB(14, 30, 64),
	text = Color3.fromRGB(255, 255, 255),
	sub = Color3.fromRGB(225, 240, 255),
	ice = Color3.fromRGB(120, 210, 255),
	gold = Color3.fromRGB(255, 205, 60),
	green = Color3.fromRGB(70, 210, 110),
	red = Color3.fromRGB(240, 85, 85),
	orange = Color3.fromRGB(255, 150, 50),
	purple = Color3.fromRGB(160, 100, 255),
	grey = Color3.fromRGB(110, 120, 140),
	-- Semantic colours: green = buy/affordable, grey = can't afford, gold = Robux/premium,
	-- blue = navigate, red = close/danger.
	buy = Color3.fromRGB(70, 210, 110),
	cant = Color3.fromRGB(120, 128, 145),
	robux = Color3.fromRGB(255, 190, 40),
	nav = Color3.fromRGB(90, 180, 255),
	close = Color3.fromRGB(240, 85, 85),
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

local function isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function corner(r: number?): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, r or 12) })
end
local function stroke(color: Color3?, t: number?): UIStroke
	return new("UIStroke", { Color = color or Color3.fromRGB(14, 30, 64), Thickness = t or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function textStroke(t: number?): UIStroke
	return new("UIStroke", { Color = Color3.fromRGB(14, 30, 64), Thickness = t or 2.4 })
end
-- Glossy highlight across the top half of a button/panel.
local function shine(parent: Instance, radius: number?)
	local f = new("Frame", {
		Parent = parent,
		Name = "Shine",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.78,
		Size = UDim2.new(1, -8, 0.42, 0),
		Position = UDim2.fromOffset(4, 3),
		ZIndex = (parent :: any).ZIndex + 1,
	}, { new("UICorner", { CornerRadius = UDim.new(0, radius or 8) }) })
	return f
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

local function serverNow(): number
	return os.time() + timeOffset
end

local function hasPass(name: string): boolean
	return player:GetAttribute("Pass_" .. name) == true
end

-- Candy buttons -----------------------------------------------------------------
-- A holder Frame (takes Parent/Position/Size/AnchorPoint/LayoutOrder/Visible) with a darker
-- "lip" underneath and the TextButton face on top. Pressing pushes the face down onto the lip.
-- Returns the face (so callers can add labels to it) and the holder (to move/show/hide it).
type ButtonOpts = { cost: number?, radius: UDim?, onCant: (() -> ())?, hit: boolean? }
local HOLDER_KEYS = { "AnchorPoint", "Position", "Size", "LayoutOrder", "Visible", "Parent", "Name", "Rotation" }
local LIP = 5

local function setButtonColor(face: TextButton, color: Color3)
	if face.BackgroundColor3 == color then
		return
	end
	face.BackgroundColor3 = color
	local lip = face.Parent and face.Parent:FindFirstChild("Lip") :: Frame?
	if lip then
		lip.BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.35)
	end
end

local function cantAfford(holder: Frame, faceStroke: UIStroke, cost: number)
	Effects.sound("Error")
	UI.toast("Need " .. Format.short(cost - (state and state.Coins or 0)) .. " more coins!", "warn", true)
	faceStroke.Color = Color3.fromRGB(255, 60, 60)
	TweenService:Create(faceStroke, TweenInfo.new(0.3), { Color = C.dark }):Play()
	if holder:GetAttribute("Shaking") then
		return
	end
	holder:SetAttribute("Shaking", true)
	local base = holder.Position
	task.spawn(function()
		for _, dx in { -8, 8, -6, 6, -3, 0 } do
			holder.Position = base + UDim2.fromOffset(dx, 0)
			task.wait(0.04)
		end
		holder.Position = base
		holder:SetAttribute("Shaking", nil)
	end)
end

local function addSheen(face: TextButton, radius: UDim, z: number)
	local sheen = new("Frame", {
		Parent = face,
		Name = "Sheen",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.6,
		ZIndex = z + 2,
	}, { new("UICorner", { CornerRadius = radius }) })
	local g = new("UIGradient", {
		Parent = sheen,
		Rotation = 20,
		Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 1),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(0.55, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	local tw = TweenService:Create(g, TweenInfo.new(0.7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, 1.5), { Offset = Vector2.new(1, 0) })
	tw:Play()
	face.Destroying:Once(function()
		tw:Cancel()
	end)
end

local function button(props: { [string]: any }, color: Color3, onClick: () -> (), opts: ButtonOpts?): (TextButton, Frame)
	local o: ButtonOpts = opts or {}
	local holderProps: { [string]: any } = { BackgroundTransparency = 1 }
	for _, k in HOLDER_KEYS do
		if props[k] ~= nil then
			holderProps[k] = props[k]
			props[k] = nil
		end
	end
	local z = props.ZIndex or 1
	holderProps.ZIndex = z
	holderProps.Size = holderProps.Size or UDim2.fromOffset(120, 50)
	local holder = new("Frame", holderProps)
	local hscale = new("UIScale", { Parent = holder })
	local radius = o.radius or UDim.new(0, 10)
	local robux = color == C.robux
	new("Frame", {
		Parent = holder,
		Name = "Lip",
		Size = UDim2.new(1, 0, 1, -LIP),
		Position = UDim2.fromOffset(0, LIP),
		BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.35),
		ZIndex = z,
	}, { new("UICorner", { CornerRadius = radius }), stroke(C.dark, 3) })

	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or C.text
	props.TextScaled = true
	props.BackgroundColor3 = if robux then Color3.new(1, 1, 1) else color
	props.AutoButtonColor = false
	props.Name = "Face"
	props.Size = UDim2.new(1, 0, 1, -LIP)
	props.Position = UDim2.new()
	props.ZIndex = z + 1
	local faceStroke = stroke()
	local b = new("TextButton", props, {
		new("UICorner", { CornerRadius = radius }),
		faceStroke,
		if robux then gradient(Color3.fromRGB(255, 235, 130), Color3.fromRGB(240, 160, 20)) else gradient(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)),
		textStroke(),
		new("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
	})
	b.Parent = holder
	shine(b)

	local function press(down: boolean)
		TweenService:Create(
			b,
			if down then TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) else TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.fromOffset(0, if down then LIP - 1 else 0) }
		):Play()
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			press(true)
			-- A finger that slides off the button (or a button hidden mid-press) never sends this
			-- button an InputEnded, so watch the input itself until it ends or is cancelled.
			local conn: RBXScriptConnection
			conn = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
					conn:Disconnect()
					press(false)
				end
			end)
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			press(false)
		end
	end)
	-- Hover grow on PC only: touch fakes hover events.
	b.MouseEnter:Connect(function()
		if not isTouch() then
			TweenService:Create(hscale, TweenInfo.new(0.1), { Scale = 1.06 }):Play()
		end
	end)
	b.MouseLeave:Connect(function()
		press(false)
		if not isTouch() then
			TweenService:Create(hscale, TweenInfo.new(0.1), { Scale = 1 }):Play()
		end
	end)
	local function activate()
		if o.cost and state and state.Coins < o.cost then
			cantAfford(holder, faceStroke, o.cost)
			if o.onCant then
				o.onCant()
			end
			return
		end
		hscale.Scale = 0.92
		TweenService:Create(hscale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		Effects.sound("Click")
		onClick()
	end
	b.Activated:Connect(activate)
	if o.hit then
		-- Invisible hit frame around a small icon (HUD tiles on phones): rescale() sizes it
		-- so every tap target is at least 44pt while the drawn icon stays small.
		local hit = new("TextButton", {
			Parent = holder, Name = "Hit", Text = "", BackgroundTransparency = 1, AutoButtonColor = false,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z,
		})
		hit.Activated:Connect(activate)
	end
	if o.cost and state and state.Coins >= o.cost and Effects.quality >= 1 then
		addSheen(b, radius, z)
	end
	return b, holder
end

local function badge(parent: Instance): (Frame, TextLabel)
	local f = new("Frame", {
		Parent = parent,
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = C.red,
		Visible = false,
		ZIndex = 5,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(C.dark, 2) })
	local t = label({ Parent = f, Size = UDim2.fromScale(1, 1), Text = "!", ZIndex = 6 })
	return f, t
end

-- Root ----------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "SnowballHUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	IgnoreGuiInset = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, -- stay clear of notches and the Roblox top bar
})
local uiScale = new("UIScale", { Parent = gui })

-- Toasts (above windows and modals) --------------------------------------------
local toastHolder = new("Frame", {
	Parent = gui,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 92),
	Size = UDim2.fromOffset(560, 300),
	ZIndex = 70,
}, { new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local toastOrder = 0
function UI.toast(text: string, kind: string?, silent: boolean?)
	local color = ({ good = C.green, warn = C.orange, event = C.purple, error = C.red } :: any)[kind or ""] or C.ice
	-- Phones: while a window is open, toasts go to the bottom of the screen instead of covering
	-- the window's title and tabs (playtest: they hid the Store tabs).
	local low = toastHolder:GetAttribute("Low") == true and isTouch()
	local list = toastHolder:FindFirstChildOfClass("UIListLayout")
	if low then
		toastHolder.AnchorPoint = Vector2.new(0.5, 1)
		toastHolder.Position = UDim2.new(0.5, 0, 1, -8)
	elseif toastHolder.AnchorPoint.Y ~= 0 then
		toastHolder.AnchorPoint = Vector2.new(0.5, 0)
		toastHolder.Position = UDim2.new(0.5, 0, 0, toastHolder:GetAttribute("Y") or 92)
	end
	if list then
		list.VerticalAlignment = if low then Enum.VerticalAlignment.Bottom else Enum.VerticalAlignment.Top
	end
	toastOrder += 1
	local t = new("Frame", {
		Parent = toastHolder,
		LayoutOrder = toastOrder,
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, -20, 0, if isTouch() then 46 else 40),
		ZIndex = 70,
	}, {
		corner(10),
		stroke(color, 3),
		label({ Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = text, TextColor3 = Color3.new(1, 1, 1), TextWrapped = true, ZIndex = 71 }),
	})
	local kids = toastHolder:GetChildren()
	local frames = 0
	for _, k in kids do
		if k:IsA("Frame") then
			frames += 1
		end
	end
	if frames > (toastHolder:GetAttribute("Max") or 4) then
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

-- Server reward messages look like "Day 3 reward: +1.2K coins, 10 min 2x Snow, Frost ball skin"
-- (built by grantCoinsAndBoost in server/Shop.luau). Keep both sides in sync.
local SUFFIX_MULT: { [string]: number } = {}
do
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
	for i, s in suffixes do
		SUFFIX_MULT[s] = 1000 ^ (i - 1)
	end
end
local function parseShort(s: string): number?
	local num, suf = string.match(s, "([%d%.]+)(%a*)")
	local n = tonumber(num)
	if not n then
		return nil
	end
	return n * (SUFFIX_MULT[suf or ""] or 1)
end

local REWARD_TITLES = { daily = "DAILY REWARD!", playtime = "FREE GIFT!", redeem = "CODE REDEEMED!", quest = "QUEST COMPLETE!" }
local function rewardFromMessage(action: string, msg: string): any
	local prefix, rest = string.match(msg, "^(.-):%s*(.+)$")
	if not rest then
		rest = msg
	end
	local title = REWARD_TITLES[action] or "YOU GOT!"
	if action == "daily" and prefix then
		title = string.upper(prefix) .. "!"
	end
	local spec: any = { title = title, lines = {}, icon = if action == "redeem" then "ticket" else "gift" }
	for part in string.gmatch(rest, "[^,]+") do
		part = string.gsub(part, "^%s+", "")
		part = string.gsub(part, "%s+$", "")
		if string.match(part, "^%+[%d%.]+%a*%s+coins$") then
			spec.amount = (spec.amount or 0) + (parseShort(part) or 0)
		elseif string.find(part, "2x Snow", 1, true) then
			table.insert(spec.lines, { text = part, color = Color3.fromRGB(255, 240, 150) })
		elseif string.match(part, " ball skin$") then
			table.insert(spec.lines, { text = part, color = Color3.fromRGB(255, 200, 255) })
			local id = string.match(part, "^(%w+)")
			for _, skin in Config.Skins do
				if skin.Id == id then
					spec.skinColor = skin.Color
				end
			end
		elseif part ~= "" then
			table.insert(spec.lines, { text = part })
		end
	end
	if spec.amount and spec.amount <= 0 then
		spec.amount = nil
	end
	return spec
end

local promptNotifications: () -> () -- defined further down
local function act(action: string, arg: any?): (boolean, any, any)
	local ok, a, b, c = pcall(Action.InvokeServer, Action, action, arg)
	if not ok then
		return false, "Connection hiccup, try again", nil
	end
	local rewardModal = a and REWARD_TITLES[action] ~= nil and type(b) == "string" and b ~= ""
	-- Zone unlocks and rebirths get a full-width banner from Effects.onBigMoment instead of a toast.
	local bannered = a and (action == "unlockZone" or action == "rebirth")
	if rewardModal then
		UI.reward(rewardFromMessage(action, b))
	elseif type(b) == "string" and b ~= "" and not bannered then
		UI.toast(b, if a then "good" else "warn", true)
	end
	if a then
		if action == "daily" then
			promptNotifications() -- "get pinged when your daily is ready"
		end
		if action == "upgrade" or action == "equipSkin" then
			Effects.sound("Upgrade", 1, 0.95 + math.random() * 0.1)
		elseif (action == "redeem" or action == "daily" or action == "playtime" or action == "quest") and not rewardModal then
			Effects.sound("Gift")
		elseif action == "teleport" then
			Effects.sound("Whoosh")
		end
		if action == "teleport" or action == "unlockZone" or action == "rebirth" then
			-- The server just moved us: swing the camera behind the character so we look into the zone.
			task.defer(function()
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local cam = Workspace.CurrentCamera
				if hrp and cam.CameraType == Enum.CameraType.Custom then
					local dist = math.clamp((cam.CFrame.Position - cam.Focus.Position).Magnitude, 8, 40)
					local look = hrp.CFrame.LookVector
					cam.CFrame = CFrame.lookAt(hrp.Position - look * dist + Vector3.new(0, dist * 0.35, 0), hrp.Position)
				end
			end)
		end
	elseif b ~= nil then
		Effects.sound("Error")
	end
	return a, b, c
end

-- Forward declarations (defined further down) ------------------------------------
local showWindow: (name: string) -> ()
local openStarterOffer: () -> ()
local storeTab = "Passes"

-- Top-left stats: big gold coin pill + rebirth/boost pills -------------------
local stats = new("Frame", {
	Parent = gui,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.fromOffset(270, 130),
})
local coinPill = new("Frame", {
	Parent = stats,
	Size = UDim2.new(1, 0, 0, 58),
	BackgroundColor3 = Color3.fromRGB(255, 196, 40),
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(nil, 3.5), gradient(Color3.fromRGB(255, 230, 110), Color3.fromRGB(245, 160, 20)) })
local coinPillScale = new("UIScale", { Parent = coinPill })
shine(coinPill, 20)
-- Drawn coin (src/client/Icons.luau) instead of an emoji: it gets the same dark outline as the pill.
local coinIcon = new("Frame", {
	Parent = coinPill,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, -10, 0.5, 0),
	Size = UDim2.fromOffset(76, 76),
	BackgroundTransparency = 1,
	ZIndex = 3,
})
UI.icons.draw(coinIcon, "coin", 4)
local coinsLabel = label({ Parent = coinPill, Position = UDim2.fromOffset(70, 6), Size = UDim2.new(1, -118, 1, -12), Text = "0", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
-- "+" opens the Store on the Coins tab.
do
	local plusFace = button({ Parent = coinPill, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(38, 39), Text = "+", ZIndex = 4 }, C.buy, function()
		storeTab = "Coins"
		showWindow("Store")
	end, { radius = UDim.new(1, 0) })
	local plusPad = plusFace:FindFirstChildOfClass("UIPadding")
	if plusPad then
		plusPad.PaddingTop = UDim.new(0, 1)
		plusPad.PaddingBottom = UDim.new(0, 1)
	end
end

local function smallPill(y: number, color: Color3): (Frame, TextLabel)
	local f = new("Frame", {
		Parent = stats,
		Position = UDim2.fromOffset(18, y),
		Size = UDim2.fromOffset(230, 30),
		BackgroundColor3 = color,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(nil, 2.5) })
	return f, label({ Parent = f, Position = UDim2.fromOffset(12, 3), Size = UDim2.new(1, -24, 1, -6), Text = "", TextXAlignment = Enum.TextXAlignment.Left })
end
local _, rebirthLabel = smallPill(64, Color3.fromRGB(150, 95, 235))
local boostPill, boostLabel = smallPill(98, Color3.fromRGB(60, 190, 100))
boostPill.Visible = false
local displayCoins = 0

-- Snowman spirit bar (top centre) ------------------------------------------
local spirit = new("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(420, 70),
	BackgroundColor3 = C.panel,
}, { corner(14), stroke(nil, 3.5), gradient(Color3.fromRGB(120, 190, 255), Color3.fromRGB(46, 112, 214)) })
local spiritTitle = label({ Parent = spirit, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 26), Text = "Giant Snowman Spirit" })
local spiritBg = new("Frame", { Parent = spirit, Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -28, 0, 24), BackgroundColor3 = C.dark }, { corner(10) })
local spiritFill = new("Frame", { Parent = spiritBg, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.ice }, { corner(10), gradient(Color3.fromRGB(170, 235, 255), Color3.fromRGB(70, 160, 255)) })
local spiritText = label({ Parent = spiritBg, Size = UDim2.fromScale(1, 1), Text = "0 / 38", ZIndex = 3 })
-- Holiday event pill under the Spirit bar: "2x SNOW · ends in" while live, "starts in" just before.
local eventPill = new("Frame", {
	Parent = spirit,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 6),
	Size = UDim2.new(0.9, 0, 0, 30),
	BackgroundColor3 = C.purple,
	Visible = false,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(nil, 2.5) })
local eventText = label({ Parent = eventPill, Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -20, 1, -6), Text = "" })
local eventSeen: { [string]: boolean } = {}
local function countdown(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 86400 then
		return string.format("%dd %dh", seconds // 86400, (seconds % 86400) // 3600)
	end
	return Format.time(seconds)
end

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
local barBg = new("Frame", { Parent = bottom, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.dark }, { corner(14), stroke(nil, 3.5) })
local barFill = new("Frame", { Parent = barBg, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.ice }, { corner(14), gradient(Color3.fromRGB(240, 252, 255), Color3.fromRGB(100, 185, 255)) })
shine(barFill, 12)
do
	local barIcon = new("Frame", {
		Parent = barBg,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = Color3.fromRGB(150, 220, 255),
		ZIndex = 4,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(nil, 3.5), gradient(Color3.fromRGB(235, 250, 255), Color3.fromRGB(110, 190, 255)) })
	UI.icons.draw(new("Frame", { Parent = barIcon, Size = UDim2.fromScale(0.74, 0.74), Position = UDim2.fromScale(0.13, 0.13), BackgroundTransparency = 1, ZIndex = 5 }), "snow", 5)
end

local barText = label({ Parent = barBg, Size = UDim2.new(1, -60, 1, -12), Position = UDim2.fromOffset(40, 6), Text = "0 / 40", ZIndex = 3 })
local _, sellHolder = button({ Parent = bottom, Name = "SellButton", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(1, 14, 0, 54), Size = UDim2.fromOffset(130, 69), Text = "SELL", Visible = false }, C.robux, function()
	act("sell")
end)
-- Auto-roll toggle, mirrored on the other side of the snow bar.
do
	local autoFace = button({ Parent = bottom, Name = "AutoButton", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0, -46, 0, 54), Size = UDim2.fromOffset(130, 69), Text = "AUTO" }, C.nav, function()
		local ok, why = AutoRoll.toggle()
		if not ok and why then
			UI.toast(why, "warn", true)
			Effects.sound("Error")
		end
	end)
	AutoRoll.getState = function()
		return state
	end
		AutoRoll.onChange = function(on: boolean, why: string?)
		autoFace.Text = if on then "AUTO ON" else "AUTO"
		setButtonColor(autoFace, if on then C.buy else C.nav)
		if on then
			UI.toast("Auto-roll ON · move or jump to stop", "good", true)
		elseif why then
			UI.toast(why, "warn", true)
		end
	end
end

-- Side menu -----------------------------------------------------------------
local menu = new("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 20),
	Size = UDim2.fromOffset(172, 430),
	BackgroundTransparency = 1,
})
local menuGrid = new("UIGridLayout", { Parent = menu, CellSize = UDim2.fromOffset(78, 78), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = 2 })

-- Window ---------------------------------------------------------------------
-- Dim behind the window: tapping outside the window closes it.
local windowDim = new("TextButton", {
	Parent = gui,
	Name = "WindowDim",
	Text = "",
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1.6, 1.6),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 10,
})
local window = new("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromOffset(620, 460),
	BackgroundColor3 = C.panel,
	Visible = false,
	Active = true, -- sink clicks so they don't reach the dim (which closes the window)
	ZIndex = 11,
}, { corner(18), stroke(nil, 4.5), gradient(Color3.fromRGB(110, 180, 255), Color3.fromRGB(40, 100, 205)) })
local windowScale = new("UIScale", { Parent = window })
do
	local header = new("Frame", {
		Parent = window,
		Size = UDim2.new(1, 0, 0, 60),
		BackgroundColor3 = Color3.fromRGB(255, 200, 60),
	}, { corner(18), gradient(Color3.fromRGB(255, 230, 120), Color3.fromRGB(250, 165, 30)) })
	new("Frame", { Parent = header, Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Color3.fromRGB(250, 170, 35), BorderSizePixel = 0 })
end

local windowTitle = label({ Parent = window, Position = UDim2.fromOffset(20, 8), Size = UDim2.new(1, -100, 0, 44), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
local content = new("ScrollingFrame", {
	Parent = window,
	Position = UDim2.fromOffset(16, 72),
	Size = UDim2.new(1, -32, 1, -88),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
})
local openName: string? = nil
local renderers: { [string]: () -> () } = {}
local WINDOW_TITLES: { [string]: string } = {}
local windowToken = 0
local blur: BlurEffect? = nil
local function getBlur(): BlurEffect
	if not blur or not blur.Parent then
		blur = new("BlurEffect", { Name = "SnowballUIBlur", Size = 0, Parent = Lighting })
	end
	return blur :: BlurEffect
end

local function closeWindow()
	if not openName then
		return
	end
	openName = nil
	windowToken += 1
	toastHolder:SetAttribute("Low", false)
	local token = windowToken
	TweenService:Create(windowScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 * (windowScale:GetAttribute("Base") or 1) }):Play()
	TweenService:Create(windowDim, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
	if blur and blur.Size > 0 then
		TweenService:Create(blur, TweenInfo.new(0.12), { Size = 0 }):Play()
	end
	task.delay(0.12, function()
		if token == windowToken then
			window.Visible = false
			windowDim.Visible = false
		end
	end)
end
windowDim.Activated:Connect(closeWindow)
local _closeFace = button({ Parent = window, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(56, 61), Text = "X", ZIndex = 5 }, C.close, closeWindow, { radius = UDim.new(1, 0) })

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
	}, { corner(12), stroke(nil, 2.5), gradient(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 215, 235)) })
end

local function openWindow(name: string, title: string?)
	if openName == name then
		closeWindow()
		return
	end
	local wasOpen = openName ~= nil
	openName = name
	toastHolder:SetAttribute("Low", true)
	windowToken += 1
	windowTitle.Text = title or WINDOW_TITLES[name] or name
	window.Visible = true
	windowDim.Visible = true
	if not wasOpen then
		local base = windowScale:GetAttribute("Base") or 1
		windowScale.Scale = 0.6 * base
		TweenService:Create(windowScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
		TweenService:Create(windowDim, TweenInfo.new(0.15), { BackgroundTransparency = 0.5 }):Play()
		Effects.sound("Pop")
		if not isTouch() and Effects.quality >= 1 then
			TweenService:Create(getBlur(), TweenInfo.new(0.2), { Size = 10 }):Play()
		end
	else
		windowScale.Scale = windowScale:GetAttribute("Base") or 1
		windowDim.BackgroundTransparency = 0.5
	end
	content.CanvasPosition = Vector2.zero
	renderers[name]()
end
showWindow = function(name: string)
	if openName ~= name then
		openWindow(name)
	end
end

local function rerender()
	if openName and window.Visible then
		local pos = content.CanvasPosition
		renderers[openName]()
		content.CanvasPosition = pos
	end
end

-- Starter pack offer bookkeeping (P1-2) ----------------------------------------
local offerShownThisSession = false
local zoneCantTaps = 0
local function starterAvailable(): boolean
	local sp = Config.Products.StarterPack
	return state ~= nil and sp ~= nil and sp.Id ~= 0 and not (state.BoughtOnce and state.BoughtOnce.StarterPack)
end
-- At most once per session, never in the first few minutes, never if bought or not for sale.
local function maybeAutoOffer()
	if offerShownThisSession or not starterAvailable() then
		return
	end
	if os.clock() - sessionStart < (UIC.StarterOfferMinSession or 180) then
		return
	end
	offerShownThisSession = true
	openStarterOffer()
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
		UI.icons.draw(new("Frame", { Parent = f, Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(60, 62), BackgroundTransparency = 1 }), u.Icon)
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
		local nextZone = Config.Zones[Formulas.highestZone(state.Zones) + 1]
		if level >= u.Max or (level >= Formulas.upgradeMax(key, state.Zones) and not nextZone) then
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 40), Text = "MAX", TextColor3 = C.gold })
		elseif level >= Formulas.upgradeMax(key, state.Zones) then
			-- Capped for this zone: the next zone raises the cap (levels above it are kept).
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(170, 56), Text = "Unlock " .. nextZone.Name .. " to raise the cap", TextColor3 = C.gold, TextWrapped = true })
		else
			local cost = Formulas.upgradeCost(key, level)
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(160, 56), Text = Format.short(cost) .. " Coins" }, if state.Coins >= cost then C.buy else C.cant, function()
				act("upgrade", key)
			end, { cost = cost })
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
	label({ Parent = hub, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -200, 0, 44), Text = "Snowy Village (Hub)", TextXAlignment = Enum.TextXAlignment.Left })
	button({ Parent = hub, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 50), Text = "Teleport" }, C.nav, function()
		act("teleport", 0)
		closeWindow()
	end)
	for i, zone in Config.Zones do
		-- Zones the map hasn't built yet: the next one shows as "Coming soon", later ones stay hidden.
		local built = Formulas.zoneBuilt(i)
		if not built and not Formulas.zoneBuilt(i - 1) then
			break
		end
		local f = card(i, 115)
		local target = Config.FirstTargets[i] or zone.PropTiers[1]
		local upgrade = Formulas.capacity(state.Levels.Capacity) < target.Req
		local caption = target.Name .. " · " .. Format.short(target.Req) .. " snow"
		label({ Parent = f, Position = UDim2.fromOffset(14, 78), Size = UDim2.new(1, -190, 0, 26),
			Text = if built then caption .. (if upgrade then " · Upgrade Bigger Ball" else " · In reach") else (zone.Tagline or ""),
			TextColor3 = if not built then C.sub elseif upgrade then C.gold else C.green, TextXAlignment = Enum.TextXAlignment.Left })
		local unlocked = state.Zones[tostring(i)] == true
		local blocked = Formulas.zoneBlocked(i, state.Rebirths)
		label({ Parent = f, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -200, 0, 36), Text = zone.Name .. (if unlocked then "" else " (locked)"), TextColor3 = zone.Color, TextXAlignment = Enum.TextXAlignment.Left })
		label({ Parent = f, Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -200, 0, 28), Text = "x" .. Format.short(zone.Mult) .. " snow" .. (if zone.PvP then "   Avalanche zone (opt in from Settings)" else ""), TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left })
		if not unlocked and blocked then
			-- "Coming soon!" or "Needs Rebirth 3"
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(160, 40), Text = blocked, TextColor3 = if built then C.purple else C.grey })
		elseif unlocked then
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 54), Text = "Teleport" }, C.nav, function()
				act("teleport", i)
				closeWindow()
			end)
		elseif state.Zones[tostring(i - 1)] then
			button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 54), Text = Format.short(zone.Cost) .. " Coins" }, if state.Coins >= zone.Cost then C.buy else C.cant, function()
				local ok = act("unlockZone", i)
				if ok then
					closeWindow()
				end
			end, {
				cost = zone.Cost,
				onCant = function()
					zoneCantTaps += 1
					if zoneCantTaps >= (UIC.StarterOfferCantTaps or 2) then
						task.delay(0.6, maybeAutoOffer)
					end
				end,
			})
		else
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 34), Text = "Locked", TextColor3 = C.grey })
		end
	end
end

-- Rebirth wipes a lot, so it takes two taps: the first arms it for a few seconds.
local rebirthArmedUntil = 0
renderers.Rebirth = function()
	clear()
	listLayout()
	if not state then
		return
	end
	local cost = Formulas.rebirthCost(state.Rebirths)
	local f = card(1, 330)
	label({ Parent = f, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 44), Text = "Rebirth " .. state.Rebirths .. " → " .. (state.Rebirths + 1) })
	label({ Parent = f, Position = UDim2.fromOffset(16, 60), Size = UDim2.new(1, -32, 0, 34), Text = "GAIN: snow & coins x" .. Formulas.rebirthMult(state.Rebirths) .. "  →  x" .. Formulas.rebirthMult(state.Rebirths + 1) .. " forever", TextColor3 = C.green })
	local nextSkin = nil
	for _, skin in Config.Skins do
		if skin.Rebirths and skin.Rebirths > state.Rebirths and (not nextSkin or skin.Rebirths < nextSkin.Rebirths) then
			nextSkin = skin
		end
	end
	local skinText = if nextSkin then ("  Next skin: " .. nextSkin.Name .. " at rebirth " .. nextSkin.Rebirths .. ".") else ""
	label({ Parent = f, Position = UDim2.fromOffset(16, 98), Size = UDim2.new(1, -32, 0, 70), Text = "LOSE: coins, Bigger Ball and Roll Power.  KEEP: every zone, Fast Boots, skins and Buddies." .. skinText, TextColor3 = C.sub, TextWrapped = true })
	local pbg = new("Frame", { Parent = f, Position = UDim2.fromOffset(16, 178), Size = UDim2.new(1, -32, 0, 34), BackgroundColor3 = Color3.fromRGB(12, 22, 44) }, { corner(10) })
	new("Frame", { Parent = pbg, Size = UDim2.fromScale(math.clamp(state.Coins / cost, 0, 1), 1), BackgroundColor3 = C.purple }, { corner(10) })
	label({ Parent = pbg, Size = UDim2.fromScale(1, 1), Text = Format.short(state.Coins) .. " / " .. Format.short(cost) .. " Coins", ZIndex = 3 })
	local armed = os.clock() < rebirthArmedUntil
	button({ Parent = f, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 228), Size = UDim2.fromOffset(300, 68), Text = if armed then "TAP AGAIN TO REBIRTH" else "REBIRTH!" }, if state.Coins < cost then C.cant elseif armed then C.close else C.purple, function()
		if os.clock() >= rebirthArmedUntil then
			local secs = UIC.RebirthConfirmSeconds or 3
			rebirthArmedUntil = os.clock() + secs
			rerender()
			task.delay(secs + 0.05, function()
				if openName == "Rebirth" and os.clock() >= rebirthArmedUntil then
					rerender()
				end
			end)
			return
		end
		rebirthArmedUntil = 0
		local ok = act("rebirth")
		if ok then
			closeWindow()
		else
			rerender()
		end
	end, { cost = cost })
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
			label({ Parent = f, Position = UDim2.fromOffset(6, 136), Size = UDim2.new(1, -12, 0, 40), Text = "Equipped", TextColor3 = C.green })
		elseif usable then
			button({ Parent = f, Position = UDim2.fromOffset(14, 132), Size = UDim2.new(1, -28, 0, 48), Text = "Equip" }, C.nav, function()
				act("equipSkin", skin.Id)
			end)
		else
			local req = if skin.Rebirths then "Rebirth " .. skin.Rebirths elseif skin.Pass then skin.Pass .. " pass" else "Daily streak"
			label({ Parent = f, Position = UDim2.fromOffset(6, 136), Size = UDim2.new(1, -12, 0, 36), Text = "Needs " .. req, TextColor3 = C.grey })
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

-- Ready playtime gifts (count) and seconds until the next unclaimed one (nil if all claimed).
local function readyGifts(): (number, number?)
	local e = giftElapsedNow()
	local ready, nextLeft = 0, nil
	for i, g in Config.PlaytimeGifts do
		if not giftsClaimed[i] then
			local left = g.Minutes * 60 - e
			if left <= 0 then
				ready += 1
			elseif not nextLeft or left < nextLeft then
				nextLeft = left
			end
		end
	end
	return ready, nextLeft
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

-- The Rewards window is built once per open/claim; its timers then update in place every
-- second (rebuilding it destroyed the CLAIM button under the player's finger).
local rewardsRefs: any = nil
local todayStroke: UIStroke? = nil

-- Daily quests --------------------------------------------------------------------
local function questsReady(): number
	local n = 0
	if state and state.Quests then
		for _, q in state.Quests.List do
			if not q.Claimed and q.Progress >= q.Goal then
				n += 1
			end
		end
	end
	return n
end
-- Changes whenever a quest becomes claimable or claimed (or the day rolls over): then the card rebuilds.
local function questKey(s: any): string
	if not s or not s.Quests then
		return ""
	end
	local k = { tostring(s.Quests.Day), tostring(s.Levels.Capacity) }
	for _, q in s.Quests.List do
		table.insert(k, if q.Claimed then "c" elseif q.Progress >= q.Goal then "r" else "p")
	end
	return table.concat(k, "")
end
local function questCoins(): number
	if not state then
		return 0
	end
	return math.floor(Formulas.capacity(state.Levels.Capacity) * Config.QuestReward)
end
local function updateQuestBars()
	local r = rewardsRefs
	if not r or not r.quests or not state or not state.Quests then
		return
	end
	for _, q in state.Quests.List do
		local ref = r.quests[q.Id]
		if ref and ref.fill.Parent then
			ref.fill.Size = UDim2.fromScale(math.clamp(q.Progress / q.Goal, 0, 1), 1)
			ref.text.Text = Format.short(math.min(q.Progress, q.Goal)) .. " / " .. Format.short(q.Goal)
		end
	end
	if r.questReset and r.questReset.Parent then
		r.questReset.Text = questsReady() .. " ready · " .. Format.time(math.max(0, state.Quests.Resets - serverNow())) .. " UTC reset"
	end
end

local function updateRewardsTimers()
	local r = rewardsRefs
	if not r or not state or not r.daily.Parent then
		return
	end
	local w = dailyWait()
	local wantReady = w <= 0
	if wantReady ~= r.dailyReady then
		-- the "today" tile changes too: rebuild once
		rerender()
		return
	end
	updateQuestBars()
	r.daily.Text = if wantReady then "CLAIM DAY " .. (state.DailyDay % #Config.Daily.Rewards + 1) else "Next in " .. Format.time(w)
	setButtonColor(r.daily, if wantReady then C.buy else C.cant)
	local elapsed = giftElapsedNow()
	for i, face in r.gifts do
		local left = Config.PlaytimeGifts[i].Minutes * 60 - elapsed
		face.Text = if left > 0 then Format.time(left) else "CLAIM"
		setButtonColor(face, if left > 0 then C.cant else C.buy)
	end
end

renderers.Rewards = function()
	clear()
	listLayout()
	rewardsRefs = nil
	todayStroke = nil
	if not state then
		return
	end
	local n = #Config.Daily.Rewards
	local w = dailyWait()
	local nextDay = state.DailyDay % n + 1
	-- After day 7 a new cycle starts: once it's claimable, show the row empty again.
	local claimedUpTo = if nextDay == 1 and w <= 0 then 0 else state.DailyDay
	local questRefs = {}
	local questResetLabel: TextLabel? = nil
	if state.Quests then
		local list = state.Quests.List
		local day = state.Quests.Day
		local qc = card(0, 52 + #list * 62)
		label({ Parent = qc, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(0.55, -14, 0, 30), Text = "Daily Quests", TextXAlignment = Enum.TextXAlignment.Left })
		questResetLabel = label({ Parent = qc, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.new(0.45, -14, 0, 22), Text = "", TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right })
		local coins = Format.short(questCoins())
		for i, q in list do
			local y = 44 + (i - 1) * 62
			local done = q.Progress >= q.Goal
			label({ Parent = qc, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -200, 0, 26), Text = q.Text, TextXAlignment = Enum.TextXAlignment.Left })
			local bg = new("Frame", { Parent = qc, Position = UDim2.fromOffset(14, y + 30), Size = UDim2.new(1, -200, 0, 20), BackgroundColor3 = C.dark }, { corner(8) })
			local fill = new("Frame", { Parent = bg, Size = UDim2.fromScale(math.clamp(q.Progress / q.Goal, 0, 1), 1), BackgroundColor3 = if done then C.buy else C.ice }, { corner(8) })
			local text = label({ Parent = bg, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 3 })
			questRefs[q.Id] = { fill = fill, text = text }
			if q.Claimed then
				label({ Parent = qc, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, y + 6), Size = UDim2.fromOffset(160, 40), Text = "Claimed", TextColor3 = C.green })
			else
				local id = q.Id
				button({ Parent = qc, Name = "Claim_" .. id, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, y + 2), Size = UDim2.fromOffset(160, 50), Text = if done then "CLAIM +" .. coins else "+" .. coins .. " Coins" }, if done then C.buy else C.cant, function()
					if act("quest", { Id = id, Day = day }) then
						rerender()
					end
				end)
			end
		end
	end

	local daily = card(1, 200)
	label({ Parent = daily, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 30), Text = "Daily Streak (missed days never reset it!)" })
	local row = new("Frame", { Parent = daily, Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -28, 0, 78), BackgroundTransparency = 1 }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
	})
	for i, r in Config.Daily.Rewards do
		local big = i == n
		local claimed = i <= claimedUpTo
		local today = i == nextDay and w <= 0
		local tile = new("Frame", {
			Parent = row,
			LayoutOrder = i,
			Size = UDim2.new((if big then 1.6 else 1) / 7.6, -6, 1, 0),
			BackgroundColor3 = if claimed then C.buy elseif today then C.gold else Color3.fromRGB(60, 80, 120),
			BackgroundTransparency = if claimed or today then 0 else 0.2,
		}, { corner(8) })
		if today then
			todayStroke = new("UIStroke", { Parent = tile, Color = Color3.new(1, 1, 1), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			new("UIScale", { Parent = tile, Scale = 1.08 })
		else
			stroke(Color3.fromRGB(10, 20, 40), 2).Parent = tile
		end
		label({ Parent = tile, Size = UDim2.new(1, -6, 0.32, 0), Position = UDim2.fromOffset(3, 3), Text = "Day " .. i })
		label({ Parent = tile, Size = UDim2.new(1, -6, 0.5, 0), Position = UDim2.new(0, 3, 0.4, 0), Text = if claimed then "DONE" elseif r.Skin then "SKIN" elseif r.BoostMinutes then "2x" else "COINS", TextColor3 = if claimed then C.green else C.gold })
		if big then
			local ribbon = new("Frame", { Parent = tile, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 2), Size = UDim2.fromOffset(40, 16), Rotation = 12, BackgroundColor3 = Color3.fromRGB(235, 60, 60), ZIndex = 5 }, { corner(4), stroke(C.dark, 1.5) })
			label({ Parent = ribbon, Size = UDim2.fromScale(1, 1), Text = "BIG!", ZIndex = 6 })
		end
	end
	local dailyFace = button({ Parent = daily, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 134), Size = UDim2.fromOffset(260, 54), Text = if w > 0 then "Next in " .. Format.time(w) else "CLAIM DAY " .. nextDay }, if w > 0 then C.cant else C.buy, function()
		act("daily")
	end)
	rewardsRefs = { daily = dailyFace, dailyReady = w <= 0, gifts = {}, quests = questRefs, questReset = questResetLabel }
	updateQuestBars()

	label({ Parent = content, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 32), Text = "Playtime Gifts (this session)" })
	local elapsed = giftElapsedNow()
	for i, g in Config.PlaytimeGifts do
		local f = card(2 + i, 76)
		local what = {}
		if g.Coins then
			table.insert(what, g.Coins .. "x capacity in coins")
		end
		if g.BoostMinutes then
			table.insert(what, g.BoostMinutes .. " min 2x snow")
		end
		-- Two lines (time, then the reward) so it stays readable on phones.
		label({ Parent = f, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -190, 0, 30), Text = g.Minutes .. " min", TextXAlignment = Enum.TextXAlignment.Left })
		label({ Parent = f, Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -190, 0, 30), Text = table.concat(what, " + "), TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left })
		local left = g.Minutes * 60 - elapsed
		if giftsClaimed[i] then
			label({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 34), Text = "Claimed", TextColor3 = C.green })
		else
			rewardsRefs.gifts[i] = button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 48), Text = if left > 0 then Format.time(left) else "CLAIM" }, if left > 0 then C.cant else C.buy, function()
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
	label({ Parent = f, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 36), Text = "Enter a code" })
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
	button({ Parent = f, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(220, 60), Text = "REDEEM" }, C.buy, function()
		act("redeem", box.Text)
	end)
	label({ Parent = content, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 60), Text = "New codes drop at like & visit milestones!\nFollow @SnowballSmashRBX & join the Discord", TextColor3 = C.sub })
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

-- Coins a capacity-scaled product grants right now (same formula as Monetization.grantProduct).
local function productCoins(p: any): number?
	if not p.CapacityCoins or not state then
		return nil
	end
	return math.floor(Formulas.capacity(state.Levels.Capacity) * p.CapacityCoins)
end

-- Store v2 (P1-1): tabs, cards, ribbons and the real coin amounts.
local TAG_COLORS = {
	["POPULAR"] = Color3.fromRGB(60, 140, 255),
	["BEST VALUE"] = Color3.fromRGB(235, 60, 60),
	["ONE TIME"] = Color3.fromRGB(240, 165, 20),
	["TOP PICK"] = Color3.fromRGB(150, 80, 240),
}
local STORE_TABS = {
	{ "Passes", "Passes" },
	{ "Coins", "Coins" },
	{ "Boosts", "Boosts" },
}
local function storeItems(tab: string): { any }
	local items = {}
	if tab == "Passes" then
		local keys = table.clone(Config.PassOrder)
		table.sort(keys, function(a, b)
			return Config.GamePasses[a].Price < Config.GamePasses[b].Price
		end)
		for _, key in keys do
			table.insert(items, { kind = "pass", key = key, p = Config.GamePasses[key] })
		end
	else
		for _, key in Config.ProductOrder do
			local p = Config.Products[key]
			local isCoins = p.CapacityCoins ~= nil
			if (tab == "Coins") == isCoins and not (p.Once and state and state.BoughtOnce and state.BoughtOnce[key]) then
				table.insert(items, { kind = "product", key = key, p = p })
			end
		end
	end
	return items
end

renderers.Store = function()
	clear()
	listLayout()
	local touch = isTouch()
	local tabs = new("Frame", { Parent = content, LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1 }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, t in STORE_TABS do
		local key = t[1]
		button({ Parent = tabs, LayoutOrder = i, Size = UDim2.fromOffset(150, 49), Text = t[2] }, if storeTab == key then C.robux else C.cant, function()
			if storeTab ~= key then
				storeTab = key
				rerender()
			end
		end)
	end
	local grid = new("Frame", { Parent = content, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, {
		new("UIGridLayout", {
			-- Phones get taller cards so the description never slides under the buy button.
			CellSize = if touch then UDim2.fromOffset(176, 244) else UDim2.fromOffset(180, 220),
			CellPadding = UDim2.fromOffset(12, 12),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
	})
	for i, item in storeItems(storeTab) do
		local p = item.p
		local f = new("Frame", { Parent = grid, LayoutOrder = i, BackgroundColor3 = C.panel2 }, { corner(14), stroke(nil, 3), gradient(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 205, 230)) })
		local iconSize = if touch then 60 else 72
		UI.icons.draw(new("Frame", { Parent = f, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(iconSize, iconSize), BackgroundTransparency = 1 }), p.Icon or "gem")
		label({ Parent = f, Position = UDim2.fromOffset(8, iconSize + 10), Size = UDim2.new(1, -16, 0, 30), Text = p.Name })
		local coins = if item.kind == "product" then productCoins(p) else nil
		local benefit = p.Desc
		if coins then
			benefit = Format.short(coins) .. " coins" .. (if p.BoostMinutes then " + " .. p.BoostMinutes .. " min 2x Snow" else "")
		end
		-- Phones: one more line of room (and the buy button sits below it, see CellSize).
		label({ Parent = f, Position = UDim2.fromOffset(8, iconSize + 42), Size = UDim2.new(1, -16, 0, if touch then 66 else 40), Text = benefit, TextColor3 = if coins then Color3.fromRGB(255, 235, 140) else C.sub, TextWrapped = true })
		if item.kind == "pass" and hasPass(item.key) then
			local stamp = new("Frame", { Parent = f, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(150, 44), Rotation = -8, BackgroundColor3 = C.buy }, { corner(10), stroke(C.dark, 3) })
			label({ Parent = stamp, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), Text = "OWNED" })
		else
			button({ Parent = f, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(150, 55), Text = "R$ " .. p.Price }, C.robux, function()
				if item.kind == "pass" then
					promptPass(p.Id)
				else
					promptProduct(p.Id)
				end
			end)
		end
		if p.Tag then
			local ribbon = new("Frame", { Parent = f, Position = UDim2.fromOffset(-6, -6), Size = UDim2.fromOffset(110, 24), BackgroundColor3 = TAG_COLORS[p.Tag] or C.red, ZIndex = 4 }, { corner(6), stroke(C.dark, 2) })
			label({ Parent = ribbon, Size = UDim2.new(1, -6, 1, -4), Position = UDim2.fromOffset(3, 2), Text = p.Tag, ZIndex = 5 }):FindFirstChildOfClass("UIStroke").Thickness = 2
		end
	end
end

-- Settings ----------------------------------------------------------------------
local settings = { Music = true, Sfx = true, LowGfx = false, OtherBalls = true, SkipHatch = false }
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
	Balls.setHideOthers(not settings.OtherBalls)
	if settings.LowGfx and blur then
		blur.Size = 0
	end
end

renderers.Settings = function()
	clear()
	listLayout()
	local rows = {
		{ "Music", "Music" },
		{ "Sfx", "Sound effects" },
		{ "LowGfx", "Low graphics (less snow & particles)" },
		{ "OtherBalls", "Show other players' snowballs" },
		{ "SkipHatch", "Skip the egg hatch animation" },
	}
	for i, r in rows do
		local key, text = r[1], r[2]
		local f = card(i, 70)
		label({ Parent = f, Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -200, 0, 42), Text = text, TextXAlignment = Enum.TextXAlignment.Left })
		local on = settings[key]
		button({ Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(130, 52), Text = if on then "ON" else "OFF" }, if on then C.buy else C.cant, function()
			settings[key] = not settings[key]
			UI.applySettings(settings)
			task.spawn(function()
				pcall(Action.InvokeServer, Action, "settings", settings)
			end)
			rerender()
		end)
	end
	-- Avalanche (PvP) is opt-in and saved on the server.
	local pvpOn = state ~= nil and state.PvP == true
	local f = card(#rows + 1, 112)
	label({ Parent = f, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -200, 0, 40), Text = "Avalanche mode", TextXAlignment = Enum.TextXAlignment.Left })
	label({ Parent = f, Position = UDim2.fromOffset(14, 50), Size = UDim2.new(1, -170, 0, 54), Text = "+" .. math.floor(Config.PvP.OptInBonus * 100) .. "% snow in Glacier & Summit. Lose 30% if flattened.", TextColor3 = C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
	button({ Parent = f, Name = "Avalanche", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(130, 52), Text = if pvpOn then "ON" else "OFF" }, if pvpOn then C.buy else C.cant, function()
		if act("pvp", not pvpOn) then
			state.PvP = not pvpOn
			rerender()
		end
	end)
end

-- Coin fly (P0-4) -----------------------------------------------------------------
-- Pooled gold coins burst out from where you sold (or from a reward card), then home in on the
-- coin counter. Positions are converted from screen space into this ScreenGui's scaled space.
local coinPool: { { frame: Frame, scale: UIScale, busy: boolean } } = {}
local function getCoin()
	for _, c in coinPool do
		if not c.busy then
			return c
		end
	end
	if #coinPool >= 16 then
		return nil
	end
	local f = new("Frame", {
		Parent = gui,
		Name = "FlyCoin",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		ZIndex = 65,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		gradient(Color3.fromRGB(255, 245, 170), Color3.fromRGB(240, 170, 30)),
		stroke(Color3.fromRGB(150, 90, 0), 2),
	})
	-- inner rim so it reads as a coin
	new("Frame", {
		Parent = f,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.58, 0.58),
		BackgroundTransparency = 1,
		ZIndex = 66,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(Color3.fromRGB(205, 130, 10), 2) })
	local c = { frame = f, scale = new("UIScale", { Parent = f }), busy = false }
	table.insert(coinPool, c)
	return c
end

local coinPillTween: Tween? = nil
local function punchCoinPill()
	if coinPillTween then
		coinPillTween:Cancel()
	end
	coinPillScale.Scale = 1.08
	local tw = TweenService:Create(coinPillScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	coinPillTween = tw
	tw:Play()
end

local function coinFly(amount: number, worldPos: Vector3?, screenStart: Vector2?)
	local cam = Workspace.CurrentCamera
	local scale = uiScale.Scale
	local origin = gui.AbsolutePosition
	local target = coinIcon.AbsolutePosition + coinIcon.AbsoluteSize / 2
	local start = screenStart
	if not start and worldPos then
		local p, onScreen = cam:WorldToScreenPoint(worldPos)
		if onScreen and p.Z > 0 then
			start = Vector2.new(p.X, p.Y)
		end
	end
	if not start then
		local vp = cam.ViewportSize
		start = Vector2.new(vp.X / 2, vp.Y * 0.55)
	end
	local function toGui(v: Vector2): UDim2
		local d = (v - origin) / scale
		return UDim2.fromOffset(d.X, d.Y)
	end
	local count = math.clamp(math.floor(math.log10(amount + 1) * 2) + 3, 4, 12)
	count = math.max(3, math.floor(count * Effects.quality))
	for i = 1, count do
		local c = getCoin()
		if not c then
			break
		end
		c.busy = true
		task.delay(i * 0.035, function()
			local f = c.frame
			local ang = math.random() * math.pi * 2
			local mid = (start :: Vector2) + Vector2.new(math.cos(ang), math.sin(ang)) * math.random(40, 90) * scale
			f.Position = toGui(start :: Vector2)
			f.Size = UDim2.fromOffset(30, 30)
			f.Rotation = 0
			c.scale.Scale = 0.6
			f.Visible = true
			TweenService:Create(c.scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			local t1 = TweenService:Create(f, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = toGui(mid) })
			t1:Play()
			t1.Completed:Once(function()
				local t2 = TweenService:Create(f, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = toGui(target),
					Size = UDim2.fromOffset(22, 22),
					Rotation = if math.random() < 0.5 then -30 else 30,
				})
				t2:Play()
				t2.Completed:Once(function()
					f.Visible = false
					c.busy = false
					punchCoinPill()
					Effects.sound("Click", 0.6, 1.2 + i * 0.04)
				end)
			end)
		end)
	end
end

-- Reward modal "YOU GOT!" (P0-1), also used for the starter pack offer (P1-2) ------------
local rewardQueue: { any } = {}
local rewardOpen = false
local rewardClosing = false
local rewardCurrent: any = nil
local countToken = 0

local rewardDim = new("Frame", {
	Parent = gui,
	Name = "RewardDim",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1.6, 1.6),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	Active = true, -- swallow taps; it never closes the card by itself
	Visible = false,
	ZIndex = 50,
})
local rewardCardGradient = gradient(Color3.fromRGB(110, 180, 255), Color3.fromRGB(40, 100, 205))
local rewardCard = new("Frame", {
	Parent = gui,
	Name = "RewardCard",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(440, 340),
	BackgroundColor3 = Color3.new(1, 1, 1),
	Active = true,
	Visible = false,
	ZIndex = 51,
}, { corner(22), stroke(C.dark, 4.5), rewardCardGradient })
local rewardCardScale = new("UIScale", { Parent = rewardCard })
local rays = new("Frame", {
	Parent = rewardCard,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 125),
	Size = UDim2.fromOffset(240, 240),
	BackgroundTransparency = 1,
	ZIndex = 1,
})
local rayFrames: { Frame } = {}
for i = 1, 12 do
	local r = new("Frame", {
		Parent = rays,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 18, 1, 0),
		Rotation = i * 15,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.fromRGB(255, 230, 120),
		ZIndex = 1,
	}, {
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		}),
	})
	rayFrames[i] = r
end
local rewardIcon = label({ Parent = rewardCard, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 125), Size = UDim2.fromOffset(110, 110), Text = "", ZIndex = 3 })
local rewardIconScale = new("UIScale", { Parent = rewardIcon })
local rewardSkin = new("Frame", {
	Parent = rewardCard,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 125),
	Size = UDim2.fromOffset(96, 96),
	Visible = false,
	ZIndex = 3,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(Color3.new(1, 1, 1), 3) })
local rewardSkinScale = new("UIScale", { Parent = rewardSkin })
local rewardTitle = label({ Parent = rewardCard, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(400, 50), Text = "", TextColor3 = Color3.fromRGB(255, 215, 70), ZIndex = 4 })
rewardTitle:FindFirstChildOfClass("UIStroke").Thickness = 3
local rewardAmount = label({ Parent = rewardCard, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 190), Size = UDim2.fromOffset(400, 52), Text = "", TextColor3 = Color3.fromRGB(255, 225, 90), ZIndex = 4 })
local rewardLines = new("Frame", {
	Parent = rewardCard,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 190),
	Size = UDim2.fromOffset(400, 0),
	BackgroundTransparency = 1,
	ZIndex = 4,
})

local closeReward: () -> ()
local _awesomeFace, awesomeHolder = button({ Parent = rewardCard, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 264), Size = UDim2.fromOffset(240, 69), Text = "AWESOME!", ZIndex = 5 }, C.buy, function()
	closeReward()
end)
local buyFace, buyHolder = button({ Parent = rewardCard, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 264), Size = UDim2.fromOffset(240, 69), Text = "R$ 49", ZIndex = 5, Visible = false }, C.robux, function()
	-- R$ sits where AWESOME! was on the card before: ignore a double tap that lands on it
	-- right after the previous card closed (playtest: it opened a purchase prompt by accident).
	if os.clock() - (rewardCard:GetAttribute("ShownAt") or 0) < 0.8 then
		return
	end
	local cur = rewardCurrent
	closeReward()
	if cur and cur.onBuy then
		cur.onBuy()
	end
end)
local laterBtn = new("TextButton", {
	Parent = rewardCard,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 336),
	Size = UDim2.fromOffset(200, 28),
	BackgroundTransparency = 1,
	Font = FONT,
	TextScaled = true,
	Text = "Maybe later",
	TextColor3 = Color3.fromRGB(200, 210, 225),
	Visible = false,
	ZIndex = 5,
})
laterBtn.Activated:Connect(function()
	Effects.sound("Click")
	closeReward()
end)

local function popIn(s: UIScale)
	s.Scale = 0
	local t = TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 })
	t:Play()
	t.Completed:Once(function(st)
		if st == Enum.PlaybackState.Completed then
			TweenService:Create(s, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end
	end)
end

local function showNextReward()
	if rewardOpen then
		return
	end
	local spec = table.remove(rewardQueue, 1)
	if not spec then
		return
	end
	rewardOpen = true
	rewardClosing = false
	rewardCurrent = spec
	countToken += 1
	local token = countToken

	-- Tint: default blue card, or a custom colour (gold for the starter pack).
	local tint: Color3? = spec.color
	rewardCardGradient.Color = if tint
		then ColorSequence.new(tint:Lerp(Color3.new(1, 1, 1), 0.3), tint:Lerp(Color3.new(0, 0, 0), 0.3))
		else ColorSequence.new(Color3.fromRGB(110, 180, 255), Color3.fromRGB(40, 100, 205))
	rewardTitle.Text = spec.title or "YOU GOT!"
	rewardTitle.TextColor3 = if tint then Color3.new(1, 1, 1) else Color3.fromRGB(255, 215, 70)
	for i, r in rayFrames do
		r.Visible = Effects.quality >= 1 or i % 2 == 0
	end
	rays.Rotation = 0

	if spec.skinColor then
		rewardIcon.Visible = false
		rewardSkin.Visible = true
		rewardSkin.BackgroundColor3 = spec.skinColor
		popIn(rewardSkinScale)
	else
		rewardSkin.Visible = false
		rewardIcon.Visible = true
		UI.icons.draw(rewardIcon, spec.icon or (if spec.amount then "coin3" else "gift"), 3)
		popIn(rewardIconScale)
	end

	local y = 190
	rewardAmount.Visible = spec.amount ~= nil
	if spec.amount then
		rewardAmount.Text = "+0 Coins"
		y += 56
	end
	for _, c in rewardLines:GetChildren() do
		c:Destroy()
	end
	local lines = spec.lines or {}
	rewardLines.Position = UDim2.new(0.5, 0, 0, y)
	for i, line in lines do
		label({
			Parent = rewardLines,
			Position = UDim2.fromOffset(0, (i - 1) * 34),
			Size = UDim2.fromOffset(400, 30),
			Text = if line.icon and line.icon ~= "" then line.icon .. "  " .. (line.text or "") else (line.text or ""),
			TextColor3 = line.color or C.text,
			ZIndex = 4,
		})
	end
	y += #lines * 34 + 10
	local offer = spec.offer == true
	awesomeHolder.Visible = not offer
	buyHolder.Visible = offer
	rewardCard:SetAttribute("ShownAt", os.clock())
	laterBtn.Visible = offer
	awesomeHolder.Position = UDim2.new(0.5, 0, 0, y)
	buyHolder.Position = UDim2.new(0.5, 0, 0, y)
	if offer then
		buyFace.Text = spec.buyText or "R$ ?"
	end
	y += 69
	if offer then
		laterBtn.Position = UDim2.new(0.5, 0, 0, y + 6)
		y += 36
	end
	rewardCard.Size = UDim2.fromOffset(440, math.max(y + 16, 300))

	rewardDim.Visible = true
	rewardDim.BackgroundTransparency = 1
	TweenService:Create(rewardDim, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.45 }):Play()
	rewardCard.Visible = true
	rewardCardScale.Scale = 0.4
	TweenService:Create(rewardCardScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	Effects.sound(spec.sound or "Gift")

	-- Count the amount up with rising clicks.
	if spec.amount then
		local amount = spec.amount
		task.spawn(function()
			local t0 = os.clock()
			local ticks, lastTick = 0, -1
			while token == countToken do
				local t = math.min((os.clock() - t0) / 0.6, 1)
				local e = 1 - (1 - t) * (1 - t) -- Quad Out
				rewardAmount.Text = "+" .. Format.short(amount * e) .. " Coins"
				if ticks < 10 and os.clock() - lastTick >= 0.06 then
					lastTick = os.clock()
					ticks += 1
					Effects.sound("Click", 0.7, 1 + 0.6 * t)
				end
				if t >= 1 then
					break
				end
				task.wait(0.03)
			end
		end)
	end
end

closeReward = function()
	if not rewardOpen or rewardClosing then
		return
	end
	rewardClosing = true
	countToken += 1
	local spec = rewardCurrent
	local center = rewardCard.AbsolutePosition + rewardCard.AbsoluteSize / 2
	if spec and spec.amount then
		rewardAmount.Text = "+" .. Format.short(spec.amount) .. " Coins"
	end
	TweenService:Create(rewardCardScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.8 }):Play()
	TweenService:Create(rewardDim, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
	task.delay(0.15, function()
		rewardCard.Visible = false
		rewardDim.Visible = false
		rewardOpen = false
		rewardClosing = false
		rewardCurrent = nil
		if spec and spec.amount then
			coinFly(spec.amount, nil, center)
		end
		task.delay(0.15, showNextReward)
	end)
end

function UI.reward(spec: any)
	table.insert(rewardQueue, spec)
	if not rewardOpen then
		showNextReward()
	end
end

openStarterOffer = function()
	local sp = Config.Products.StarterPack
	if not sp or not state then
		return
	end
	local lines = {}
	local coins = productCoins(sp)
	if coins then
		table.insert(lines, { text = Format.short(coins) .. " coins", color = Color3.fromRGB(255, 235, 140) })
	end
	if sp.BoostMinutes then
		table.insert(lines, { text = sp.BoostMinutes .. " min 2x Snow", color = Color3.fromRGB(255, 240, 150) })
	end
	UI.reward({
		title = "STARTER PACK",
		icon = "gift",
		color = C.robux,
		lines = lines,
		offer = true,
		buyText = "R$ " .. sp.Price,
		sound = "Pop",
		onBuy = function()
			promptProduct(sp.Id)
		end,
	})
end

-- Announcement banner (P0-7) ---------------------------------------------------------
local bannerQueue: { any } = {}
local bannerBusy = false
local banner = new("Frame", {
	Parent = gui,
	Name = "Banner",
	Position = UDim2.new(-1, 0, 0, 110),
	Size = UDim2.new(1, 0, 0, 86),
	BackgroundColor3 = C.purple,
	Visible = false,
	ZIndex = 40,
}, { gradient(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)), stroke(C.dark, 4) })
local bannerText = label({ Parent = banner, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -40, 0.8, 0), Text = "", ZIndex = 41 })
bannerText:FindFirstChildOfClass("UIStroke").Thickness = 3

local function pumpBanner()
	if bannerBusy then
		return
	end
	local b = table.remove(bannerQueue, 1)
	if not b then
		return
	end
	bannerBusy = true
	banner.BackgroundColor3 = b.color
	bannerText.Text = b.text
	local h = if isTouch() then 64 else 86
	banner.Size = UDim2.new(1, 0, 0, h)
	banner.Position = UDim2.new(-1, 0, 0, 110)
	banner.Visible = true
	-- Toasts normally start at y=92, right where the banner sits: push them below it meanwhile.
	TweenService:Create(toastHolder, TweenInfo.new(0.2), { Position = UDim2.new(0.5, 0, 0, 110 + h + 8) }):Play()
	TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0, 0, 0, 110) }):Play()
	task.delay(0.35 + b.duration, function()
		TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(1, 0, 0, 110) }):Play()
		task.delay(0.3, function()
			banner.Visible = false
			bannerBusy = false
			if #bannerQueue == 0 then
				TweenService:Create(toastHolder, TweenInfo.new(0.2), { Position = UDim2.new(0.5, 0, 0, toastHolder:GetAttribute(if eventPill.Visible then "YEvent" else "Y") or 92) }):Play()
			end
			pumpBanner()
		end)
	end)
end

function UI.banner(text: string, color: Color3, duration: number?)
	table.insert(bannerQueue, { text = text, color = color, duration = duration or 2.2 })
	pumpBanner()
end

-- Zone-entry card: the zone's name and tagline when you walk into a different zone.
-- (In a do block: UI.luau is near Luau's 200-locals-per-function limit.)
do
	local zoneCard = new("Frame", {
		Parent = gui, Name = "ZoneCard", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 200),
		Size = UDim2.new(0.8, 0, 0, 72), BackgroundTransparency = 1, Visible = false, ZIndex = 35,
	}, { new("UISizeConstraint", { MaxSize = Vector2.new(520, 72) }) })
	local title = label({ Parent = zoneCard, Size = UDim2.new(1, 0, 0, 42), Text = "", ZIndex = 36 })
	local tagline = label({ Parent = zoneCard, Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 26), Text = "", ZIndex = 36 })
	local lastZone, shown = -1, 0
	function UI.zoneEntered(z: number)
		if z == lastZone then
			return
		end
		local first = lastZone < 0
		lastZone = z
		local zone = Config.Zones[z]
		if first or not zone or not zone.Tagline then
			return
		end
		shown += 1
		local mine = shown
		title.Text = zone.Name
		title.TextColor3 = zone.Color
		tagline.Text = zone.Tagline
		zoneCard.Position = UDim2.new(0.5, 0, 0, 180)
		zoneCard.Visible = true
		TweenService:Create(zoneCard, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 200) }):Play()
		task.delay(2.8, function()
			if shown == mine then
				zoneCard.Visible = false
			end
		end)
	end
end

-- Menu buttons -----------------------------------------------------------------
local badges: { [string]: Frame } = {}
local menuHolders: { [string]: Frame } = {}
Buddies.init({
	gui=gui, content=content, state=function() return state end, colors=C, new=new, label=label, button=button,
	action=Action, toast=UI.toast, banner=UI.banner, clear=clear, corner=corner, stroke=stroke, gradient=gradient, color=setButtonColor,
	skip=function() return settings.SkipHatch == true end,
})
renderers.Buddies = Buddies.render
do
	local MENU = {
		-- Icons are drawn shapes (src/client/Icons.luau), not emojis; the caption under each names it.
		{ "Upgrades", "arrow", "Upgrades", C.green },
		{ "Zones", "pin", "Zones", C.ice },
		{ "Rebirth", "rebirth", "Rebirth", C.purple },
		{ "Skins", "skins", "Ball Skins", C.orange },
		{ "Rewards", "gift", "Rewards", C.gold },
		{ "Codes", "ticket", "Codes", Color3.fromRGB(255, 110, 170) },
		{ "Store", "gem", "Store", Color3.fromRGB(80, 200, 255) },
		{ "Settings", "gear", "Settings", C.grey },
		{ "Buddies", "snow", "Snow Buddies", Color3.fromRGB(145,120,255) },
		{ "Duels", "swords", "Duels", Color3.fromRGB(230, 80, 100) },
	}
	for i, m in MENU do
		local key, icon, title, color = m[1], m[2], m[3], m[4]
		WINDOW_TITLES[key] = title
		local b, holder = button({ Parent = menu, LayoutOrder = i, Size = UDim2.fromOffset(78, 78), Text = "" }, color, function()
			if key == "Rewards" then
				refreshGiftTimes()
			end
			menuHolders.MoreFlyout.Visible = false
			openWindow(key)
		end, { hit = true })
		if key == "Buddies" then
			-- Display an original companion on the collection tile.
			require(script.Parent.BuddyModels).portrait(b, "Pip", UDim2.fromScale(.15,-.06), UDim2.fromScale(.7,.73), false)
		else
			UI.icons.draw(new("Frame", { Parent = b, Size = UDim2.new(0.9, 0, 0.56, 0), Position = UDim2.fromScale(0.05, 0.06), BackgroundTransparency = 1, ZIndex = 3 }), icon, 3)
		end
		label({ Parent = b, Name = "Caption", Size = UDim2.new(1, 4, 0.3, 0), Position = UDim2.new(0, -2, 0.66, 0), Text = key, ZIndex = 3 })
		menuHolders[key] = holder
		badges[key] = badge(b)
	end
	-- Phones show only the most-used tiles (HudLayout.PHONE.menu.show); the "More" tile pops the
	-- rest out beside the menu. rescale() moves the tiles between the menu and the flyout.
	local flyout = new("Frame", { Parent = gui, Name = "MoreFlyout", BackgroundTransparency = 1, Visible = false, ZIndex = 5 })
	new("UIGridLayout", { Parent = flyout, SortOrder = Enum.SortOrder.LayoutOrder, CellSize = UDim2.fromOffset(56, 56), FillDirectionMaxCells = 3 })
	local moreFace, moreHolder = button({ Parent = menu, Name = "More", LayoutOrder = 99, Size = UDim2.fromOffset(78, 78), Text = "", Visible = false }, C.grey, function()
		flyout.Visible = not flyout.Visible
	end, { hit = true })
	label({ Parent = moreFace, Size = UDim2.new(1, 0, 0.62, 0), Position = UDim2.fromScale(0, 0.02), Text = "•••", ZIndex = 3 })
	label({ Parent = moreFace, Name = "Caption", Size = UDim2.new(1, 4, 0.3, 0), Position = UDim2.new(0, -2, 0.66, 0), Text = "More", ZIndex = 3 })
	menuHolders.More = moreHolder
	menuHolders.MoreFlyout = flyout
	badges.More = badge(moreFace)
end

-- Right rail (P0-5): free gift timer, daily, starter offer -------------------------------
local rightRail = new("Frame", {
	Parent = gui,
	Name = "RightRail",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, -40),
	Size = UDim2.fromOffset(84, 260),
})
local railLayout = new("UIListLayout", {
	Parent = rightRail,
	Padding = UDim.new(0, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Center,
})
type RailTile = { face: TextButton, holder: Frame, sub: TextLabel, badge: Frame, badgeText: TextLabel, wobble: boolean, phase: number }
local rail: { [string]: RailTile } = {}
do
	local function railTile(key: string, order: number, icon: string, color: Color3, onClick: () -> ())
		local face, holder = button({ Parent = rightRail, LayoutOrder = order, Size = UDim2.fromOffset(78, 78), Text = "" }, color, onClick, { hit = true })
		local pad = face:FindFirstChildOfClass("UIPadding")
		if pad then
			pad.PaddingTop = UDim.new(0, 2)
			pad.PaddingBottom = UDim.new(0, 2)
		end
		UI.icons.draw(new("Frame", { Parent = face, Size = UDim2.new(0.9, 0, 0.54, 0), Position = UDim2.fromScale(0.05, 0.05), BackgroundTransparency = 1, ZIndex = 3 }), icon, 3)
		local sub = label({ Parent = face, Name = "Caption", Size = UDim2.new(1, 4, 0.32, 0), Position = UDim2.new(0, -2, 0.64, 0), Text = "", ZIndex = 3 })
		local bf, bt = badge(face)
		rail[key] = { face = face, holder = holder, sub = sub, badge = bf, badgeText = bt, wobble = false, phase = order * 0.7 }
	end
	railTile("Gift", 1, "gift", C.gold, function()
		refreshGiftTimes()
		showWindow("Rewards")
	end)
	railTile("Daily", 2, "calendar", C.nav, function()
		refreshGiftTimes()
		showWindow("Rewards")
	end)
	railTile("Starter", 3, "gem", C.robux, function()
		openStarterOffer()
	end)
	rail.Starter.holder.Visible = false
	railTile("Invite", 4, "person:+", C.buy, function()
		local SocialService = game:GetService("SocialService")
		local okCan, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
		if okCan and can then
			pcall(SocialService.PromptGameInvite, SocialService, player)
		else
			UI.toast("Invites aren't available on this account", "warn")
		end
	end)
	local function refreshInviteTile()
		local n = math.min(player:GetAttribute("FriendsHere") or 0, Config.Friends.MaxFriends)
		rail.Invite.sub.Text = if n > 0 then ("+" .. math.floor(n * Config.Friends.BoostPerFriend * 100 + 0.5) .. "%") else "INVITE"
	end
	refreshInviteTile()
	player:GetAttributeChangedSignal("FriendsHere"):Connect(refreshInviteTile)
end

-- Guide beam: to a sell pad when full, or briefly to a newly smashable prop --------------
local beam: Beam? = nil
local beamTarget: Attachment? = nil
local beamOverride: Vector3? = nil
local beamOverrideUntil = 0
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

local function myRoot(): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function setBeam(target: Vector3?)
	local root = myRoot()
	if not target or not root or player:GetAttribute("Fight") then
		if beam then
			beam.Enabled = false
		end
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
	(beamTarget :: Attachment).WorldPosition = target + Vector3.new(0, 3, 0);
	(beam :: Beam).Enabled = true
end

-- "You can now SMASH X!" (P0-3) ------------------------------------------------------
local tierList: { any }? = nil
local lastTierReq: number? = nil
local function plural(kind: string): string
	local up = string.upper(kind)
	return if string.sub(up, -1) == "S" then up else up .. "S"
end
local function checkTiers(cap: number)
	if not tierList or #tierList == 0 then
		tierList = Balls.propKinds()
		if #(tierList :: { any }) == 0 then
			return
		end
	end
	local best = nil
	for _, t in tierList :: { any } do
		if t.req <= cap and (t.zone <= 0 or state.Zones[tostring(t.zone)]) then
			if not best or t.req > best.req then
				best = t
			end
		end
	end
	if lastTierReq == nil then
		lastTierReq = if best then best.req else 0 -- first look: remember silently
		return
	end
	if best and best.req > (lastTierReq :: number) then
		lastTierReq = best.req
		UI.banner("You can now SMASH " .. plural(best.kind) .. "!", C.orange)
		Effects.sound("Upgrade")
		local root = myRoot()
		local pos = root and Balls.nearestProp(best.kind, root.Position)
		if pos then
			beamOverride = pos
			beamOverrideUntil = os.clock() + 8
		end
	end
end

-- Big moments: zone unlock / rebirth banners + flash (P0-7) ------------------------------
local function darken(c: Color3, f: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), f)
end
-- Platform prompts (audit R4). Asking is fine; we never reward a favorite or an opt-in.
local function promptFavorite()
	task.delay(4, function()
		if openName then
			return -- don't stack it on top of a window the player opened
		end
		local AvatarEditorService = game:GetService("AvatarEditorService")
		pcall(AvatarEditorService.PromptSetFavorite, AvatarEditorService, game.PlaceId, Enum.AvatarItemType.Asset, true)
	end)
end
local notifyAsked = false
promptNotifications = function()
	if notifyAsked then
		return
	end
	notifyAsked = true
	task.delay(2.5, function()
		local ENS = game:GetService("ExperienceNotificationService")
		local ok, can = pcall(ENS.CanPromptOptInAsync, ENS)
		if ok and can then
			pcall(ENS.PromptOptIn, ENS)
		end
	end)
end

local function onBigMoment(kind: string, a: any)
	if kind == "zone" then
		if tonumber(a) == 3 then
			promptFavorite() -- after reaching Frozen Lake (about 12 min in), once per account
		end
		local zone = Config.Zones[tonumber(a) or 0]
		if zone then
			UI.banner("NEW ZONE: " .. zone.Name .. " (x" .. Format.short(zone.Mult) .. " snow)", darken(zone.Color, 0.2))
			Effects.flash(Color3.new(1, 1, 1), 0.6)
			if tonumber(a) == (UIC.StarterOfferZone or 2) then
				task.delay(3.5, maybeAutoOffer)
			end
		end
	elseif kind == "rebirth" then
		local n = tonumber(a) or 0
		UI.banner("REBIRTH " .. n .. "! x" .. Formulas.rebirthMult(n) .. " SNOW & COINS FOREVER", C.purple, 3)
		Effects.flash(C.purple, 0.55)
	end
end

-- One tap always opens a preview. Spending coins requires a separate button.
do
	local destination = "Zones"
	local face, holder = button({
		Parent = bottom, Name = "NextGoal", AnchorPoint = Vector2.new(.5,1),
		Position = UDim2.new(.5,0,0,29), Size = UDim2.new(.94,0,0,49), Text = "", Visible = false,
	}, C.nav, function() showWindow(destination) end)
	local track = new("Frame", {Parent=face, Position=UDim2.fromScale(.02,.95), Size=UDim2.fromScale(.96,.13),
		BackgroundColor3=C.dark, ZIndex=3}, {corner(6)})
	local fill = new("Frame", {Parent=track, Size=UDim2.fromScale(0,1), BackgroundColor3=C.gold, ZIndex=4}, {corner(6)})
	function UI.showGoal(full, zone)
		local b = state.Buddies
		local ready = b and b.Ready > 0
		local first = b and b.Hatched == 0
		local show = ready or (not full and (first or state.Tutorial >= 4))
		holder.Visible = show
		hintLabel.Visible = not show
		if not show then return nil end
		local value, goal, name, gate
		if ready or first then
			-- Free eggs (every player gets one on join) wait in Snow Buddies.
			destination = "Buddies"
			value, goal = if ready then 1 else 0, 1
			name = if ready and first then "Open your free egg!"
				elseif ready then "Open free eggs  x" .. b.Ready
				else "Buy an egg in Snow Buddies"
		else
			destination, name, goal = "Rebirth", "Rebirth", Formulas.rebirthCost(state.Rebirths)
			value = state.Coins
			for i, area in Config.Zones do
				if not state.Zones[tostring(i)] then
					if Formulas.zoneBlocked(i, state.Rebirths) then
						break -- not built yet or needs a rebirth: the goal is the rebirth
					end
					destination, name, goal = "Zones", area.Name, area.Cost
					if value >= goal and zone == i-1 then
						local map = Workspace:FindFirstChild("Map")
						local gates = map and map:FindFirstChild("Gates")
						local model = gates and gates:FindFirstChild("Gate"..i)
						gate = model and model:FindFirstChild("PromptPart")
					end
					break
				end
			end
			name = if value >= goal then name .. " ready!" else name .. "  " .. Format.short(value) .. " / " .. Format.short(goal) .. " Coins"
		end
		setButtonColor(face, if value >= goal then C.buy elseif first then C.purple else C.nav)
		face.Text = name .. "  >"
		fill.Size = UDim2.fromScale(math.clamp(value / goal,0,1),1)
		return gate and gate.Position
	end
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
		punchCoinPill()
	end
	lastCoins = s.Coins
	if first then
		UI.toast("❄️ Welcome to " .. Config.GameName .. "! Walk to roll your snowball!", "event")
		task.spawn(refreshGiftTimes) -- the call in init may have hit the server before our data loaded
		-- A ready daily reward opens itself on join (not during a brand-new player's first minute).
		if dailyWait() <= 0 and (s.Tutorial or 0) >= 2 then
			task.delay(UIC.DailyPopDelay or 2.5, function()
				if not openName and dailyWait() <= 0 then
					refreshGiftTimes()
					showWindow("Rewards")
				end
			end)
		end
	end
	if not first and s.Buddies and prev.Buddies and s.Buddies.Ready > prev.Buddies.Ready then
		UI.banner("Free egg! Open Snow Buddies to hatch it", C.purple)
		Effects.sound("Gift")
	end
	if openName == "Buddies" then
		Buddies.refresh()
		return
	end
	if openName == "Codes" or not openName then
		return
	end
	-- Snow-only updates arrive several times a second while rolling; rebuilding the open
	-- window then eats button clicks, and the Codes window would wipe what you're typing.
	-- Rewards only rebuilds when the daily changes (its timers update in place).
	local changed
	if openName == "Rewards" then
		changed = first or s.LastDaily ~= prev.LastDaily or s.DailyDay ~= prev.DailyDay or questKey(s) ~= questKey(prev)
		if not changed then
			updateQuestBars()
		end
	else
		changed = first or s.Coins ~= prev.Coins or s.Rebirths ~= prev.Rebirths or s.Skin ~= prev.Skin or s.LastDaily ~= prev.LastDaily or s.BoostEnds ~= prev.BoostEnds or s.Tutorial ~= prev.Tutorial
	end
	if changed then
		rerender()
	end
end

local function zoneIndex(): number
	local root = myRoot()
	return if root then Formulas.zoneAt(root.Position.Z) else 0
end

local wasFull = false
local pulseHint, pulseUpgrade = false, false
local function animate(dt: number)
	local clock = os.clock()
	local pulse = (math.sin(clock * 6) + 1) / 2
	if state then
		-- Coin counter rolls up toward the real value.
		local target = state.Coins
		if math.abs(target - displayCoins) < 1 then
			displayCoins = target
		else
			displayCoins += (target - displayCoins) * math.min(1, dt * 9)
		end
		local text = Format.short(displayCoins)
		if coinsLabel.Text ~= text then
			coinsLabel.Text = text
		end
	end
	if pulseHint then
		hintLabel.TextTransparency = pulse * 0.4
	end
	if pulseUpgrade then
		local upScale = menuHolders.Upgrades:FindFirstChildOfClass("UIScale")
		if upScale then
			upScale.Scale = 1 + pulse * 0.12
		end
	end
	if rewardOpen then
		rays.Rotation += 25 * dt
	end
	if todayStroke then
		todayStroke.Transparency = (math.sin(clock * math.pi / 0.8) + 1) * 0.3
	end
	for _, t in rail do
		if t.wobble then
			t.holder.Rotation = math.sin(clock * (2 * math.pi / 1.2) + t.phase) * 6
		end
	end
end

do -- Tap the event pill during a raid or egg chase to teleport to its zone.
	local join = new("TextButton", { Parent = eventPill, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5 })
	join.Activated:Connect(function()
		local now = Workspace:GetServerTimeNow()
		local zone = ReplicatedStorage:GetAttribute("RaidZone") or 0
		if zone >= 1 and (ReplicatedStorage:GetAttribute("RaidEnd") or 0) > now then
			act("teleport", zone)
			return
		end
		zone = ReplicatedStorage:GetAttribute("EggChaseZone") or 0
		if zone >= 1 and (ReplicatedStorage:GetAttribute("EggChaseEnd") or 0) > now then
			act("teleport", zone)
		end
	end)
end
local lastBlizzard: boolean? = nil
local spiritWarned = false
local function frame()
	-- Spirit bar / blizzard
	local now = Workspace:GetServerTimeNow()
	-- Holiday events
	local live = Formulas.eventAt(now)
	local soon = if live then nil else Formulas.upcomingEvent(now)
	-- World events (src/server/WorldEvent.luau): the same one in every server, at the top of each hour.
	local worldId = ReplicatedStorage:GetAttribute("WorldEvent") or ""
	local world = Config.WorldEvents[worldId]
	local worldEnd = ReplicatedStorage:GetAttribute("WorldEventEnd") or 0
	local nextRow = Config.WorldEvents[ReplicatedStorage:GetAttribute("WorldEventNext") or ""]
	local nextAt = ReplicatedStorage:GetAttribute("WorldEventNextAt") or 0
	if world and worldEnd <= now then
		world = nil
	end
	if not world and nextRow and nextAt - now > Config.World.Teaser then
		nextRow = nil
	end
	local raidEnd = ReplicatedStorage:GetAttribute("RaidEnd") or 0
	local raidZone = Config.Zones[ReplicatedStorage:GetAttribute("RaidZone") or 0]
	local raid = if raidZone and raidEnd > Workspace:GetServerTimeNow() then Config.Raid else nil
	local chaseEnd = ReplicatedStorage:GetAttribute("EggChaseEnd") or 0
	local chaseZone = Config.Zones[ReplicatedStorage:GetAttribute("EggChaseZone") or 0]
	local chase = if chaseZone and chaseEnd > Workspace:GetServerTimeNow() then Config.EggChase else nil
	local ev = raid or chase or live or world or nextRow or soon
	if eventPill.Visible ~= (ev ~= nil) then
		eventPill.Visible = ev ~= nil
		toastHolder.Position = UDim2.new(0.5, 0, 0, toastHolder:GetAttribute(if ev then "YEvent" else "Y") or 92) -- keep toasts clear of the pill
	end
	if ev then
		eventPill.BackgroundColor3 = ev.Color
		local text
		if not raid and chase then
			local carrier = ReplicatedStorage:GetAttribute("EggChaseCarrier") or ""
			text = "GOLDEN SNOW EGG in " .. chaseZone.Name .. " · " .. (if carrier ~= "" then carrier .. " has it!" else "grab it!") .. " · " .. countdown(chaseEnd - now) .. " · tap to go"
		elseif raid then
			text = "RAID BOSS in " .. raidZone.Name .. " · " .. (ReplicatedStorage:GetAttribute("RaidHP") or 0) .. " hits left · " .. countdown(raidEnd - now) .. " · tap to go"
		elseif live then
			text = ev.Name .. " · " .. ev.SnowMult .. "x SNOW · " .. countdown(ev.End - now)
			if world then -- both at once: the holiday pill names the world event too
				text = world.Name .. " + " .. text
			end
		elseif world then
			text = world.Name .. " · " .. countdown(worldEnd - now)
		elseif nextRow then
			text = nextRow.Name .. " in " .. countdown(nextAt - now)
		else
			text = ev.Name .. " starts in " .. countdown(ev.Start - now)
		end
		if eventText.Text ~= text then
			eventText.Text = text
		end
		if live and not eventSeen[live.Id] then
			eventSeen[live.Id] = true
			UI.banner(live.Name .. ": " .. live.SnowMult .. "x SNOW FOR EVERYONE!", live.Color, 3)
		end
	end
	local chaseKey = if chase then "egg" .. chaseEnd else ""
	if chase and not eventSeen[chaseKey] then
		eventSeen[chaseKey] = true
		UI.banner("GOLDEN SNOW EGG in " .. chaseZone.Name .. "! Grab it and carry it to a sell pad!", Config.EggChase.Color, 4)
		Effects.sound("Gift")
	end
	local raidKey = if raid then "raid" .. raidEnd else ""
	if raid and not eventSeen[raidKey] then
		eventSeen[raidKey] = true
		UI.banner("RAID BOSS in " .. raidZone.Name .. "! Bump it with your snowball!", Config.Raid.Color, 4)
		Effects.sound("BigSmash", 1, 0.6)
	end
	local worldKey = if world then worldId .. (ReplicatedStorage:GetAttribute("WorldEventStart") or 0) else ""
	if world and not eventSeen[worldKey] then
		eventSeen[worldKey] = true
		UI.banner(string.upper(world.Name) .. "!  " .. world.Desc, world.Color, 4)
		UI.toast(world.Name .. ": " .. world.Desc .. " Ends in " .. countdown(worldEnd - now), "event", true)
		if Formulas.mutationFor(worldId) then -- Lava Snow -> Molten, Rainbow Snow -> Prismatic
			UI.banner("Hatch now for a chance at " .. Formulas.mutationFor(worldId).Name .. " Buddies!", Formulas.mutationFor(worldId).Color, 3)
		end
		Effects.sound("Blizzard")
	end
	local bEnd = ReplicatedStorage:GetAttribute("BlizzardEnd") or 0
	local blizzard = bEnd > now
	if blizzard then
		spiritTitle.Text = "BLIZZARD! x" .. Config.Snowman.BlizzardMult .. " SNOW"
		local started = ReplicatedStorage:GetAttribute("BlizzardStart") or bEnd - Config.Snowman.BlizzardDuration
		spiritFill.Size = UDim2.fromScale(math.clamp((bEnd - now) / math.max(1, bEnd - started), 0, 1), 1)
		spiritFill.BackgroundColor3 = C.purple
		spiritText.Text = (if spiritTitle.Visible then "" else "BLIZZARD!  ") .. Format.time(bEnd - now)
		spiritWarned = false
	else
		local p = ReplicatedStorage:GetAttribute("SpiritPoints") or 0
		local g = ReplicatedStorage:GetAttribute("SpiritGoal") or 30
		local you = player:GetAttribute("SpiritMine") or 0
		spiritTitle.Text = "Team Spirit · sell half +" .. Config.Snowman.SellPoints .. " · smash +" .. Config.Snowman.SmashPoints
		spiritFill.Size = UDim2.fromScale(math.clamp(p / g, 0, 1), 1)
		spiritText.Text = (if spiritTitle.Visible then "" else "Spirit ") .. string.format("%g / %d  ·  you +%g", math.floor(p * 10 + 0.5) / 10, g, math.floor(you * 10 + 0.5) / 10)
		spiritFill.BackgroundColor3 = C.ice
		local frac = if g > 0 then p / g else 0
		if frac >= (UIC.SnowmanAlmostAwake or 0.8) and frac < 1 and not spiritWarned then
			spiritWarned = true
			UI.banner("The Giant Snowman is almost awake! Sell half a ball or smash!", C.nav)
		elseif frac < 0.5 then
			spiritWarned = false
		end
	end
	if lastBlizzard ~= nil and blizzard ~= lastBlizzard then
		if blizzard then
			UI.banner("BLIZZARD! x" .. Config.Snowman.BlizzardMult .. " SNOW FOR EVERYONE", C.purple, 3)
			UI.banner("Hatch now for a chance at " .. Formulas.mutationFor("Blizzard").Name .. " Buddies!", Formulas.mutationFor("Blizzard").Color, 3)
			Effects.sound("Blizzard")
		else
			UI.toast("The blizzard has passed. Fill the Snowman again!", "event", true)
		end
	end
	lastBlizzard = blizzard

	if not state then
		return
	end

	rebirthLabel.Text = if isTouch() -- shorter on touch screens so the text stays readable
		then "Rebirth " .. state.Rebirths .. " · Power " .. Format.short(state.BattlePower or 0)
		else "Rebirth " .. state.Rebirths .. " (x" .. Formulas.rebirthMult(state.Rebirths) .. ")   Power " .. Format.short(state.BattlePower or 0)
	local boostLeft = state.BoostEnds - serverNow()
	boostLabel.Text = if boostLeft > 0 then "2x Snow: " .. Format.time(boostLeft) else (if hasPass("VIP") then "VIP" else "")
	boostLabel.Parent.Visible = boostLabel.Text ~= "" and bottom.Visible -- not during fights

	local cap = Formulas.capacity(state.Levels.Capacity)
	Balls.snow = state.Snow
	Balls.cap = cap
	checkTiers(cap)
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
	barText.Text = (if full then "FULL!  " else "") .. Format.short(state.Snow) .. " / " .. Format.short(cap)
	barFill.BackgroundColor3 = if full then C.orange else C.ice
	sellHolder.Visible = hasPass("AutoSell") or hasPass("VIP")

	local z = zoneIndex()
	UI.zoneEntered(z)
	-- On the first approach, give the globe sign room above Pip. Show team
	-- progress as soon as the player can contribute. Never hide a live blizzard.
	spirit.Visible = bottom.Visible and (blizzard or z ~= 0 or state.Smashed > 0 or not isTouch())
	if z == 0 then
		zoneLabel.Text = if isTouch() then "Roll through the arch!" else "Snowy Village  ·  Roll through the arch"
	else
		local zone = Config.Zones[z]
		if isTouch() then -- shorter on touch screens so the text stays readable over a narrow bar
			zoneLabel.Text = zone.Name .. "  x" .. Format.short(zone.Mult) .. (if not zone.PvP then "" elseif state.PvP then "  PvP ON" else "  PvP off")
		else
			zoneLabel.Text = zone.Name .. "  x" .. Format.short(zone.Mult) .. " snow" .. (if not zone.PvP then "" elseif state.PvP then "  AVALANCHE ON" else "  Avalanche off")
		end
	end

	-- Hints / tutorial
	UI.starterTrail.update(state, z, showWindow)
	local gate = UI.showGoal(full and not hasPass("AutoSell"), z)
	if full and not hasPass("AutoSell") then
		hintLabel.Text = "Ball full! Follow the arrow to sell"
		if state.Buddies and state.Buddies.Ready > 0 then
			zoneLabel.Text = if isTouch() then "Full! Follow the arrow" else "Ball full · Follow the arrow to sell"
		end
		pulseHint = true
		local root = myRoot()
		local pad = root and nearestSellPad(root.Position)
		setBeam(pad and pad.Position)
	else
		setBeam(gate or (if beamOverride and os.clock() < beamOverrideUntil then beamOverride else nil))
		pulseHint = false
		hintLabel.TextTransparency = 0
		if state.Tutorial == 0 then
			hintLabel.Text = if z == 0 then "Walk forward into the Meadow to start rolling!" else "Keep walking to roll up snow!"
		elseif state.Tutorial == 1 then
			hintLabel.Text = "Fill your ball, then sell it for coins!"
		elseif state.Tutorial == 2 then
			hintLabel.Text = "Spend your coins on Upgrades!"
		elseif state.Tutorial == 3 then
			hintLabel.Text = "Bigger balls SMASH fences, trees & houses!"
		else
			hintLabel.Text = ""
		end
	end
	local wantPulse = state.Tutorial == 2
	if pulseUpgrade and not wantPulse then
		local upScale = menuHolders.Upgrades:FindFirstChildOfClass("UIScale")
		if upScale then
			upScale.Scale = 1
		end
	end
	pulseUpgrade = wantPulse

	-- Badges + right rail
	badges.Buddies.Visible = state.Buddies ~= nil and state.Buddies.Ready > 0
	local ready, nextLeft = readyGifts()
	local dw = dailyWait()
	badges.Rewards.Visible = dw <= 0 or ready > 0 or questsReady() > 0
	local gift = rail.Gift
	local giftText = if ready > 0 then "CLAIM!" elseif nextLeft then Format.time(nextLeft) else "DONE"
	if gift.sub.Text ~= giftText then
		gift.sub.Text = giftText
	end
	gift.badge.Visible = ready > 0
	gift.badgeText.Text = tostring(ready)
	gift.wobble = ready > 0
	if not gift.wobble then
		gift.holder.Rotation = 0
	end
	local daily = rail.Daily
	local dailyText = if dw <= 0 then "READY!" else Format.time(dw)
	if daily.sub.Text ~= dailyText then
		daily.sub.Text = dailyText
	end
	daily.badge.Visible = dw <= 0 or questsReady() > 0
	daily.wobble = dw <= 0
	if not daily.wobble then
		daily.holder.Rotation = 0
	end
	local starter = rail.Starter
	starter.holder.Visible = starterAvailable()
	starter.sub.Text = "R$ " .. Config.Products.StarterPack.Price

	local anyUpgrade = false
	for _, key in Config.UpgradeOrder do
		local level = state.Levels[key] or 0
		if level < Formulas.upgradeMax(key, state.Zones) and state.Coins >= Formulas.upgradeCost(key, level) then
			anyUpgrade = true
		end
	end
	badges.Upgrades.Visible = anyUpgrade
	badges.Rebirth.Visible = state.Coins >= Formulas.rebirthCost(state.Rebirths)
	local nextZone = nil
	for i, zone in Config.Zones do
		if not state.Zones[tostring(i)] then
			nextZone = if Formulas.zoneBlocked(i, state.Rebirths) then nil else zone
			break
		end
	end
	badges.Zones.Visible = nextZone ~= nil and state.Coins >= nextZone.Cost
	local moreBadge = false
	for key, holder in menuHolders do
		if holder.Parent == menuHolders.MoreFlyout and badges[key] and badges[key].Visible then
			moreBadge = true
		end
	end
	badges.More.Visible = moreBadge
end

-- Snowball fights (Fight.luau): while fighting, the rolling HUD steps aside for the fight HUD.
-- (In a do block: UI.luau is near Luau's 200-locals-per-function limit.)
do
local Fight = require(script.Parent.Fight)
Fight.init({
	gui = gui, content = content, state = function() return state end, colors = C, new = new, label = label, button = button,
	corner = corner, stroke = stroke, gradient = gradient, color = setButtonColor, clear = clear,
	act = act, toast = UI.toast, banner = UI.banner, reward = UI.reward,
	setRollingHud = function(show: boolean)
		bottom.Visible = show
		menu.Visible = show
		menuHolders.MoreFlyout.Visible = false
		rightRail.Visible = show
		spirit.Visible = show
		if not show then
			closeWindow()
			closeReward() -- e.g. the last duel's card is still up when the next challenge is accepted
			if AutoRoll.active then
				AutoRoll.stop()
			end
		end
	end,
})
renderers.Duels = function()
	Fight.render()
end
end

local function rescale()
	-- Every number lives in HudLayout (fractions of the screen height on phones and tablets);
	-- tools/hud/coverage.py and tools/test/hud.luau check the same plan on phone-sized screens.
	local vp = Workspace.CurrentCamera.ViewportSize
	local area = gui.AbsoluteSize
	local p = require(script.Parent.HudLayout).plan(vp.X, vp.Y, isTouch(), area.X, area.Y)
	local function put(obj: GuiObject, e: any)
		obj.AnchorPoint = Vector2.new(e.ax, e.ay)
		obj.Position = UDim2.new(e.sx, e.ox, e.sy, e.oy)
		obj.Size = UDim2.fromOffset(e.w, e.h)
	end
	-- Tiles: size the invisible hit frame and the caption under the icon.
	local function hitFrame(holder: Instance, extra: number, cap: any)
		local hit = holder:FindFirstChild("Hit")
		if hit and hit:IsA("GuiObject") then
			hit.Size = UDim2.new(1, extra, 1, extra)
		end
		local face = holder:FindFirstChild("Face")
		local caption = face and face:FindFirstChild("Caption")
		if caption and caption:IsA("GuiObject") then
			caption.Position = UDim2.new(0, cap.x, cap.y, 0)
			caption.Size = UDim2.new(1, cap.wo, cap.h, 0)
		end
	end
	uiScale.Scale = p.scale
	put(stats, p.stats)
	boostPill.Position = UDim2.fromOffset(p.boost.x, p.boost.y)
	boostPill.Size = UDim2.fromOffset(p.boost.w, 30)
	-- Spirit bar: title row + bar on PC; one row on touch screens (the title goes into the bar text).
	put(spirit, p.spirit)
	spiritTitle.Visible = p.spiritBar.title
	spiritBg.Position = UDim2.fromOffset(p.spiritBar.x, p.spiritBar.y)
	spiritBg.Size = UDim2.new(1, p.spiritBar.wo, 0, p.spiritBar.h)
	put(bottom, p.bottom)
	-- SELL / AUTO beside the snow bar.
	local side = UDim2.fromOffset(p.side.w, p.side.h)
	sellHolder.Size = side
	sellHolder.AnchorPoint = Vector2.new(p.sellPos.ax, p.sellPos.ay)
	sellHolder.Position = UDim2.new(p.sellPos.sx, p.sellPos.ox, p.sellPos.sy, p.sellPos.oy)
	local autoHolder = bottom:FindFirstChild("AutoButton")
	if autoHolder and autoHolder:IsA("GuiObject") then
		autoHolder.Size = side
		autoHolder.AnchorPoint = Vector2.new(p.autoPos.ax, p.autoPos.ay)
		autoHolder.Position = UDim2.new(p.autoPos.sx, p.autoPos.ox, p.autoPos.sy, p.autoPos.oy)
	end
	-- Menu: 2 columns at the left. Phones show only p.menuShow plus "More"; the rest wait in
	-- the flyout that "More" toggles.
	put(menu, p.menu)
	menuGrid.CellSize = UDim2.fromOffset(p.menuCell, p.menuCell)
	menuGrid.CellPadding = UDim2.fromOffset(p.menuGap, p.menuGap)
	menuGrid.FillDirectionMaxCells = p.menuCols
	local flyout = menuHolders.MoreFlyout
	local shown = {}
	for _, key in p.menuShow or {} do
		shown[key] = true
	end
	for key, holder in menuHolders do
		if key ~= "More" and key ~= "MoreFlyout" then
			holder.Parent = if p.menuShow and not shown[key] then flyout else menu
			hitFrame(holder, p.hitExtra, p.caption.menu)
		end
	end
	menuHolders.More.Visible = p.menuShow ~= nil
	hitFrame(menuHolders.More, p.hitExtra, p.caption.menu)
	if p.flyout then
		put(flyout, p.flyout)
		local flyGrid = flyout:FindFirstChildOfClass("UIGridLayout")
		if flyGrid then
			flyGrid.CellSize = menuGrid.CellSize
			flyGrid.CellPadding = menuGrid.CellPadding
			flyGrid.FillDirectionMaxCells = p.flyoutCols
		end
	else
		flyout.Visible = false
	end
	-- Right rail: a column at the right edge (top-aligned on touch screens, centred on PC).
	for _, t in rail do
		t.holder.Size = UDim2.fromOffset(p.railTile, p.railTile)
		hitFrame(t.holder, p.hitExtra, p.caption.rail)
	end
	railLayout.Padding = UDim.new(0, p.railGap)
	railLayout.FillDirection = if p.railRow then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	railLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	railLayout.VerticalAlignment = if p.railTop then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center
	put(rightRail, p.rail)
	-- Toasts sit under the spirit bar (lower while the event pill shows; see frame()).
	toastHolder.Size = UDim2.fromOffset(p.toast.w, 300)
	toastHolder:SetAttribute("Y", p.toast.y)
	toastHolder:SetAttribute("YEvent", p.toast.yEvent)
	toastHolder:SetAttribute("Max", p.toast.max)
	toastHolder.Position = UDim2.new(0.5, 0, 0, if eventPill.Visible then p.toast.yEvent else p.toast.y)
	-- Fight HUD and the Snowball Fight JOIN card (Fight.luau).
	local Fight = require(script.Parent.Fight)
	if Fight.layout then
		Fight.layout(p)
	end
	-- Windows (Store, Upgrades...) keep their readable size even though the HUD shrank.
	windowScale:SetAttribute("Base", p.windowBase)
	if window.Visible then
		windowScale.Scale = windowScale:GetAttribute("Base") or 1
	end
end

function UI.init()
	gui.Parent = player:WaitForChild("PlayerGui")
	indexSellPads()
	rescale()
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale) -- safe-area insets settle after the viewport
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rescale)

	local stateEvent = remotes:WaitForChild("State") :: RemoteEvent
	stateEvent.OnClientEvent:Connect(onState)
	local notify = remotes:WaitForChild("Notify") :: RemoteEvent
	notify.OnClientEvent:Connect(function(text: string, kind: string?)
		-- Purchases get the reward card instead of a toast.
		-- Matches the two purchase messages in server/Monetization.luau ("Thanks for buying X!",
		-- "You got X! Thank you!"). Keep both sides in sync.
		if type(text) == "string" and kind == "good" and (string.find(text, "^Thanks for buying ") or string.find(text, "! Thank you!$")) then
			UI.reward({ title = "THANK YOU!", icon = "gem", lines = { { icon = "", text = text } } })
			return
		end
		-- A Mythic or Secret hatch, or an Aurora mutation, anywhere in the server (src/server/Shop.luau):
		-- a banner in the rarity or mutation colour.
		if type(text) == "string" and type(kind) == "string" and string.sub(kind, 1, 6) == "hatch:" then
			local mutation = Formulas.mutation(string.sub(kind, 7))
			UI.banner(text, Config.RarityColors[string.sub(kind, 7)] or (mutation and mutation.Color) or C.purple, 3)
			return
		end
		UI.toast(text, kind)
	end)
	player.AttributeChanged:Connect(function(attr)
		if string.sub(attr, 1, 5) == "Pass_" then
			rerender()
		end
	end)
	Effects.onSell = function(coins: number, pos: Vector3?)
		-- Auto Sell may clear the ball between two state snapshots.
		AutoRoll.stop("Auto-roll off · sold your snow")
		coinFly(coins, pos)
		if state and state.Tutorial == 3 then
			task.delay(20, function()
				act("tutorial", 4)
			end)
		end
	end
	Effects.onBigMoment = onBigMoment

	-- Gate prompts open the Zones window.
	local map = Workspace:WaitForChild("Map")
	local gates = map:WaitForChild("Gates")
	local function hookPrompt(d: Instance)
		if d:IsA("ProximityPrompt") then
			d.Triggered:Connect(function()
				showWindow("Zones")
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
		animate(dt)
		acc += dt
		if acc >= 0.1 then
			acc = 0
			frame()
		end
	end)
	-- Timers in the Rewards window tick once a second, in place.
	task.spawn(function()
		while true do
			task.wait(1)
			if openName == "Rewards" then
				updateRewardsTimers()
			end
		end
	end)
end

return UI
