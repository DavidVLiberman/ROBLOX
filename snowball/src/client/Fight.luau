--!nonstrict
-- Snowball fights on the client: throwing (mouse / F / gamepad R2 / THROW button with aim assist),
-- snowball flight and impacts, shield bars, practice, duels and Red vs Blue.
-- The server decides every hit; this file only asks to throw and draws what happened.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Effects = require(script.Parent.Effects)

local player = Players.LocalPlayer
local C = Config.Combat
local Fight = {}

local TEAM_COLORS = { Red = Color3.fromRGB(235, 70, 80), Blue = Color3.fromRGB(70, 140, 255) }
local SHIELD_COLOR = Color3.fromRGB(120, 210, 255)

local function root(p: Player?): BasePart?
	local char = p and p.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function inFight(p: Player): boolean
	return p:GetAttribute("Fight") ~= nil
end

local function sameArena(p: Player): boolean
	local arena = player:GetAttribute("FightArena")
	return p ~= player and arena ~= nil and arena == p:GetAttribute("FightArena") and inFight(player) and inFight(p)
end

local function isEnemy(p: Player, now: number): boolean
	if not sameArena(p) or (p:GetAttribute("Shield") or 0) <= 0 or (p:GetAttribute("FightSafe") or 0) > now then
		return false
	end
	if player:GetAttribute("Fight") == "event" then
		local mine, theirs = player:GetAttribute("Team"), p:GetAttribute("Team")
		return mine ~= nil and theirs ~= nil and mine ~= theirs
	end
	return true
end

-- Snowball projectiles ----------------------------------------------------------------------
type Proj = { part: Part, pos: Vector3, vel: Vector3, age: number, id: number? }
local flying: { Proj } = {}
local byId: { [number]: Proj } = {}
local predicted: { Proj } = {} -- our own throws waiting for the server's id
local pool: { Part } = {}
local folder = Instance.new("Folder")
folder.Name = "FightSnowballs"
folder.Parent = Workspace

local function newBall(): Part
	local p = table.remove(pool)
	if p then
		return p
	end
	p = Instance.new("Part")
	p.Name = "Snowball"
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(1.5, 1.5, 1.5)
	p.Material = Enum.Material.Snow
	p.Color = Color3.fromRGB(250, 253, 255)
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.5, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.5, 0)
	a1.Parent = p
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.18
	trail.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 0.3
	trail.Parent = p
	return p
end

local function launch(pos: Vector3, vel: Vector3): Proj
	local part = newBall()
	part.Position = pos
	local trail = part:FindFirstChildOfClass("Trail")
	if trail then
		trail.Enabled = Effects.quality >= 1
		trail:Clear()
	end
	part.Parent = folder
	local p: Proj = { part = part, pos = pos, vel = vel, age = 0, id = nil }
	table.insert(flying, p)
	return p
end

local function drop(p: Proj)
	local i = table.find(flying, p)
	if i then
		table.remove(flying, i)
	end
	local j = table.find(predicted, p)
	if j then
		table.remove(predicted, j)
	end
	if p.id then
		byId[p.id] = nil
	end
	p.part.Parent = nil
	table.insert(pool, p.part)
end

local function stepProjectiles(dt: number)
	for i = #flying, 1, -1 do
		local p = flying[i]
		local vel = p.vel - Vector3.new(0, C.ProjectileGravity * dt, 0)
		p.pos += (p.vel + vel) * 0.5 * dt
		p.vel = vel
		p.age += dt
		p.part.Position = p.pos
		if p.age > C.MaxFlight + 0.4 then
			drop(p)
		end
	end
end

-- Aiming and throwing -----------------------------------------------------------------------
local lastThrow = 0
local heldInput: InputObject? = nil
local heldConnection: RBXScriptConnection? = nil
local practice = { pos = nil :: Vector3?, ends = 0, power = 0, hits = 0, kos = 0, shield = C.Shield, damage = 0 }
local assistCos = math.cos(math.rad(25))
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- Mouse/F use the pointer. On touch or R2, assist the nearest visible opponent
-- in the camera's 25-degree cone. Only consider active players in our own arena.
local function aimTarget(): Vector3?
	local cam = Workspace.CurrentCamera
	local me = root(player)
	if not me or not cam then
		return nil
	end
	local input = heldInput
	local usesMouse = input and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F)
	local screenPoint = if usesMouse then UserInputService:GetMouseLocation() else cam.ViewportSize / 2
	local function scoreTarget(pos: Vector3): number
		local dist = (pos - me.Position).Magnitude
		local sp, onScreen = cam:WorldToViewportPoint(pos)
		if not onScreen then
			return math.huge
		end
		if usesMouse then
			local px = (Vector2.new(sp.X, sp.Y) - screenPoint).Magnitude
			return if px <= 90 and dist <= 150 then px + dist * 0.5 else math.huge
		end
		local towards = (pos - cam.CFrame.Position).Unit
		return if dist <= 60 and cam.CFrame.LookVector:Dot(towards) >= assistCos then dist else math.huge
	end
	if practice.pos and (not usesMouse or scoreTarget(practice.pos) < math.huge) then
		return practice.pos
	end
	local best, bestScore = nil, math.huge
	local now = Workspace:GetServerTimeNow()
	for _, p in Players:GetPlayers() do
		local r = if isEnemy(p, now) then root(p) else nil
		if r then
			local score = scoreTarget(r.Position)
			if score < bestScore then
				best, bestScore = r, score
			end
		end
	end
	if best then
		-- Lead a moving target a little.
		local t = (best.Position - me.Position).Magnitude / C.ProjectileSpeed
		return best.Position + best.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * t * 0.8
	end
	local ray = cam:ViewportPointToRay(screenPoint.X, screenPoint.Y)
	rayParams.FilterDescendantsInstances = { player.Character, folder }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, rayParams)
	return if hit then hit.Position else ray.Origin + ray.Direction * 120
end

local throwFace: TextButton? = nil
local function canThrow(): boolean
	return inFight(player) and (player:GetAttribute("Shield") or 0) > 0 and Fight.live
end

local function throw()
	if not canThrow() then
		return
	end
	local now = os.clock()
	if now - lastThrow < C.ThrowCooldown then
		return
	end
	local me = root(player)
	local target = aimTarget()
	if not me or not target then
		return
	end
	lastThrow = now
	local origin = me.Position + Vector3.new(0, 1.5, 0)
	local flat = Vector3.new(target.X - origin.X, 0, target.Z - origin.Z)
	if flat.Magnitude > 0.5 then
		-- Turn to face the throw.
		me.CFrame = CFrame.lookAt(me.Position, me.Position + flat)
	end
	-- Aim a bit higher to cancel the arc's drop over the flight time.
	local t = (target - origin).Magnitude / C.ProjectileSpeed
	local aim = target + Vector3.new(0, 0.5 * C.ProjectileGravity * t * t, 0)
	local dir = (aim - origin).Unit
	local remote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Throw") :: RemoteEvent?
	if remote then
		remote:FireServer(origin, dir)
	end
	table.insert(predicted, launch(origin, dir * C.ProjectileSpeed))
	Effects.sound("Whoosh", 0.7, 1.35 + math.random() * 0.15)
	Effects.punchFov(1.5)
	if throwFace then
		local s = throwFace:FindFirstChildOfClass("UIScale")
		if s then
			s.Scale = 0.88
			TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
end
Fight.live = false

local function releaseThrow()
	if heldConnection then
		heldConnection:Disconnect()
		heldConnection = nil
	end
	heldInput = nil
end

local function beginThrow(input: InputObject)
	if not canThrow() or heldInput or UserInputService:GetFocusedTextBox() then
		return
	end
	-- Follow this exact press, even if a finger slides off THROW or the button
	-- disappears. Lifting the steering thumb must never end the other hold.
	heldInput = input
	heldConnection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
		local state = input.UserInputState
		if heldInput == input and (state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel) then
			releaseThrow()
		end
	end)
	throw()
end

-- Overhead shield bars and team outlines ------------------------------------------------------
type Tag = { gui: BillboardGui, fill: Frame, name: TextLabel, highlight: Highlight?, conn: RBXScriptConnection? }
local tags: { [Player]: Tag } = {}

local function clearTag(p: Player)
	local t = tags[p]
	if t then
		t.gui:Destroy()
		if t.highlight then
			t.highlight:Destroy()
		end
		tags[p] = nil
	end
end

local function makeTag(p: Player)
	local char = p.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "FightTag"
	gui.Size = UDim2.fromOffset(120, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 160
	gui.Adornee = head
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 16)
	name.Font = Enum.Font.FredokaOne
	name.TextScaled = true
	name.TextColor3 = Color3.new(1, 1, 1)
	name.Text = p.DisplayName
	local ns = Instance.new("UIStroke")
	ns.Thickness = 1.5
	ns.Parent = name
	name.Parent = gui
	local bg = Instance.new("Frame")
	bg.Position = UDim2.fromOffset(10, 19)
	bg.Size = UDim2.new(1, -20, 0, 11)
	bg.BackgroundColor3 = Color3.fromRGB(20, 30, 55)
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(1, 0)
	bc.Parent = bg
	local bs = Instance.new("UIStroke")
	bs.Thickness = 1.5
	bs.Parent = bg
	bg.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = SHIELD_COLOR
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(1, 0)
	fc.Parent = fill
	fill.Parent = bg
	gui.Parent = head
	local team = p:GetAttribute("Team")
	local highlight = nil
	if team and TEAM_COLORS[team] then
		name.TextColor3 = TEAM_COLORS[team]
		highlight = Instance.new("Highlight")
		highlight.FillTransparency = 1
		highlight.OutlineColor = TEAM_COLORS[team]
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Adornee = char
		highlight.Parent = char
	end
	tags[p] = { gui = gui, fill = fill, name = name, highlight = highlight }
end

local function refreshTags()
	for _, p in Players:GetPlayers() do
		local want = sameArena(p) and p.Character ~= nil
		local t = tags[p]
		if want and t and (not t.gui.Parent or t.gui.Adornee == nil or not t.gui.Adornee:IsDescendantOf(p.Character)) then
			clearTag(p)
			t = nil
		end
		if want and t and t.highlight == nil and p:GetAttribute("Team") then
			clearTag(p) -- team assigned after the tag was made
			t = nil
		end
		if want and not t then
			makeTag(p)
			t = tags[p]
		elseif not want and t then
			clearTag(p)
			t = nil
		end
		if t then
			local shield = (p:GetAttribute("Shield") or 0) / C.Shield
			t.fill.Size = UDim2.fromScale(math.clamp(shield, 0, 1), 1)
			t.fill.BackgroundColor3 = if shield > 0.5 then SHIELD_COLOR elseif shield > 0.25 then Color3.fromRGB(255, 200, 80) else Color3.fromRGB(255, 90, 90)
		end
	end
	for p in tags do
		if not p.Parent then
			clearTag(p)
		end
	end
end

-- Screens --------------------------------------------------------------------------------------
function Fight.init(ui: any)
	local new, label, button, Col = ui.new, ui.label, ui.button, ui.colors
	local corner, stroke, gradient = ui.corner, ui.stroke, ui.gradient
	local gui = ui.gui

	local function isTouch(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch -- same test as UI.luau
	end

	-- Top panel: round / score / timer.
	local top = new("Frame", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(440, 78),
		BackgroundColor3 = Col.panel,
		Visible = false,
	}, { corner(14), stroke(nil, 3.5), gradient(Color3.fromRGB(120, 190, 255), Color3.fromRGB(46, 112, 214)) })
	local topTitle = label({ Parent = top, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 30), Text = "" })
	local topLine = label({ Parent = top, Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 32), Text = "" })

	-- Your shield (bottom centre, where the snow bar normally sits).
	local shieldHolder = new("Frame", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(420, 56),
		BackgroundColor3 = Col.dark,
		Visible = false,
	}, { corner(14), stroke(nil, 3.5) })
	local shieldFill = new("Frame", { Parent = shieldHolder, Size = UDim2.fromScale(1, 1), BackgroundColor3 = SHIELD_COLOR }, {
		corner(14),
		gradient(Color3.fromRGB(230, 250, 255), Color3.fromRGB(90, 180, 255)),
	})
	local shieldText = label({ Parent = shieldHolder, Size = UDim2.new(1, -20, 1, -12), Position = UDim2.fromOffset(10, 6), Text = "", ZIndex = 3 })

	-- Big centre text: 3, 2, 1, FIGHT!, ROUND WON...
	local big = label({
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(700, 120),
		Text = "",
		Visible = false,
		ZIndex = 40,
	})
	local bigScale = new("UIScale", { Parent = big })
	local bigToken = 0
	local function shout(text: string, color: Color3?, hold: number?)
		bigToken += 1
		local token = bigToken
		big.Text = text
		big.TextColor3 = color or Color3.new(1, 1, 1)
		big.Visible = true
		bigScale.Scale = 0.3
		TweenService:Create(bigScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(hold or 0.9, function()
			if token == bigToken then
				big.Visible = false
			end
		end)
	end

	-- THROW button for touch screens (hold to keep throwing).
	local throwHolder
	throwFace, throwHolder = button({
		Parent = gui,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -30, 1, -175),
		Size = UDim2.fromOffset(112, 112),
		Text = "THROW",
		Visible = false,
	}, Col.nav, function() end, { radius = UDim.new(1, 0) })
	new("UIScale", { Parent = throwFace })
	throwFace.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			beginThrow(input)
		end
	end)

	-- Hint for mouse and controller players.
	local hint = label({
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -88),
		Size = UDim2.fromOffset(520, 26),
		Text = "",
		TextColor3 = Color3.fromRGB(255, 245, 180),
		Visible = false,
	})

	-- Duel request card.
	local requestCard = new("Frame", {
		Parent = gui, Name = "DuelRequest", Active = true,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -110, 0.42, 0),
		Size = UDim2.fromOffset(330, 176),
		BackgroundColor3 = Col.panel,
		Visible = false,
		ZIndex = 30,
	}, { corner(16), stroke(nil, 4), gradient(Color3.fromRGB(255, 150, 120), Color3.fromRGB(205, 60, 90)) })
	local reqTitle = label({ Parent = requestCard, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 34), Text = "", ZIndex = 31 })
	local reqSub = label({ Parent = requestCard, Position = UDim2.fromOffset(12, 44), Size = UDim2.new(1, -24, 0, 24), Text = "", TextColor3 = Color3.fromRGB(255, 235, 200), ZIndex = 31 })
	local reqBar = new("Frame", { Parent = requestCard, Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -32, 0, 8), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 31 }, { corner(4) })
	local pendingFrom: number? = nil
	local reqToken = 0
	local function closeRequest()
		requestCard.Visible = false
		pendingFrom = nil
	end
	local function answer(accept: boolean)
		local from = pendingFrom
		closeRequest()
		if from then
			ui.act("duelRespond", { from = from, accept = accept })
		end
	end
	button({ Parent = requestCard, Position = UDim2.fromOffset(16, 98), Size = UDim2.fromOffset(140, 62), Text = "FIGHT!", ZIndex = 32 }, Col.buy, function()
		answer(true)
	end)
	button({ Parent = requestCard, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 98), Size = UDim2.fromOffset(140, 62), Text = "No thanks", ZIndex = 32 }, Col.close, function()
		answer(false)
	end)

	-- Snowball Fight event: JOIN card.
	local joinCard = new("Frame", {
		Parent = gui, Name = "EventQueue", Active = true,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(360, 74),
		BackgroundColor3 = Col.panel,
		Visible = false,
		ZIndex = 8, -- below open shop and collection windows
	}, { corner(16), stroke(nil, 3.5), gradient(Color3.fromRGB(150, 120, 255), Color3.fromRGB(70, 60, 200)) })
	local joinText = label({ Parent = joinCard, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -160, 1, -12), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	local queueBusy = false
	local function toggleQueue()
		if queueBusy or inFight(player) or ReplicatedStorage:GetAttribute("FightState") ~= "joining" then
			return
		end
		queueBusy = true
		ui.act(if player:GetAttribute("FightQueued") then "fightLeave" else "fightJoin")
		queueBusy = false
	end
	local joinFace = button({
		Parent = joinCard, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(136, 56), Text = "JOIN", ZIndex = 22,
	}, Col.buy, toggleQueue)
	local function updateQueueButton(face, caption: string)
		if face.Text ~= caption then
			face.Text = caption
			ui.color(face, if player:GetAttribute("FightQueued") then Col.close else Col.buy)
		end
	end

	-- HUD mode: during a fight the snow-rolling HUD steps aside.
	local mode: string? = nil
	local duel = { name = "", wins = { 0, 0 }, round = 0, ends = 0 }
	-- A second press confirms leaving a live team game. Never carry a
	-- confirmation over to another game or place it near the touch controls.
	local leaveUntil = 0
	local leaving = false
	local leaveFace, leaveHolder
	leaveFace, leaveHolder = button({
		Parent = gui, Name = "LeaveFight", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 15),
		Size = UDim2.fromOffset(156, 66), Text = "Leave", Visible = false,
	}, Col.close, function()
		if leaving or (mode ~= "event" and mode ~= "practice") or not Fight.live then
			return
		end
		if mode == "event" and os.clock() >= leaveUntil then
			leaveUntil = os.clock() + 3
			leaveFace.Text = "Leave now?"
			return
		end
		leaveUntil = 0
		leaving = true
		releaseThrow()
		ui.act(if mode == "practice" then "practiceEnd" else "fightLeave")
		leaving = false
	end)

	-- Where the fight HUD sits: HudLayout's plan, applied by UI.luau's rescale() (phones get
	-- their own numbers; tools/hud/coverage.py checks them against the touch controls).
	local joinPos = UDim2.new(0.5, 0, 1, -150)
	function Fight.layout(p: any)
		local function put(obj: GuiObject, e: any)
			obj.AnchorPoint = Vector2.new(e.ax, e.ay)
			obj.Position = UDim2.new(e.sx, e.ox, e.sy, e.oy)
			obj.Size = UDim2.fromOffset(e.w, e.h)
		end
		put(top, p.fight.top)
		put(shieldHolder, p.fight.shield)
		put(throwHolder, p.fight.throw)
		put(leaveHolder, p.fight.leave)
		joinCard.AnchorPoint = Vector2.new(p.join.ax, p.join.ay)
		joinPos = UDim2.new(p.join.sx, p.join.ox, p.join.sy, p.join.oy)
		joinCard.Position = joinPos
	end

	local function updateControls()
		local touch = isTouch()
		local active = mode ~= nil
		throwHolder.Visible = active and touch
		hint.Visible = active and not touch
		hint.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
			then "Hold R2 to throw · aim with the camera"
			else "Hold click or F to throw · aim with the mouse"
		leaveHolder.Visible = (mode == "event" or mode == "practice") and Fight.live
		if leaveUntil <= os.clock() then
			leaveFace.Text = if mode == "practice" then "End practice" else "Leave"
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateControls)

	local function setMode(m: string?)
		mode = m
		if m ~= "practice" then
			practice.pos = nil
		end
		local fighting = m ~= nil
		ui.setRollingHud(not fighting)
		top.Visible = fighting
		shieldHolder.Visible = fighting
		leaveUntil = 0
		releaseThrow()
		if fighting then
			closeRequest()
			joinCard.Visible = false
		else
			Fight.live = false
		end
		updateControls()
	end

	local function dots(n: number): string
		return n .. "/" .. Config.Duel.WinsNeeded
	end

	-- Teleport replication can lag behind the fight HUD on phones. Wait for the actual
	-- spawn and use the announced facing, independent of movement or the old camera.
	local placement = nil
	local function faceArena(spawn: CFrame)
		local deadline = os.clock() + 4
		local releaseAt = nil
		local name = "SnowballArenaCamera"
		if placement then RunService:UnbindFromRenderStep(name) end
		placement = spawn
		-- Run after the built-in touch camera has processed the teleport, and
		-- release control as soon as the new view has settled.
		RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
			local now = os.clock()
			local training = mode == "practice" and practice.pos and isTouch()
			if not training and (now >= deadline or (releaseAt and (not mode or now >= releaseAt))) then
				placement = nil
				RunService:UnbindFromRenderStep(name)
				return
			end
			local r, cam = root(player), Workspace.CurrentCamera
			if not mode or not r or not cam then return end
			if not releaseAt and (r.Position - spawn.Position).Magnitude >= 14 then return end
			if cam.CameraType ~= Enum.CameraType.Custom then return end
			releaseAt = releaseAt or now + (if isTouch() then 0.65 else 0.18)
			local focus = r.Position + Vector3.new(0, 1.8, 0)
			local forward = spawn.LookVector
			if training then
				-- In a touch drill the steering thumb can stay on the stick. Keep the
				-- single target in view as the player moves around the forts.
				local lane = (practice.pos - r.Position) * Vector3.new(1, 0, 1)
				if lane.Magnitude > 1 then forward = lane.Unit end
			end
			local eye = focus - forward * 14 + Vector3.new(0, 4.5, 0)
			-- Give the top scoreboard some headroom on a wide phone.
			local lift = if training then 1.65 else 0
			cam.CFrame = CFrame.lookAt(eye, focus + Vector3.yAxis * lift)
		end)
	end

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local fightRemote = remotes:WaitForChild("Fight") :: RemoteEvent
	fightRemote.OnClientEvent:Connect(function(kind: string, data: any)
		data = data or {}
		if kind == "faceArena" then
			faceArena(data)
		elseif kind == "requestClosed" then
			if type(data) ~= "table" or not data.from or data.from == pendingFrom then
				closeRequest()
			end
		elseif kind == "request" then
			if mode or inFight(player) or player:GetAttribute("DuelsOff") then
				return
			end
			reqToken += 1
			local token = reqToken
			pendingFrom = data.from
			reqTitle.Text = tostring(data.name) .. " challenges you!"
			local theirs, mine = data.power or 0, player:GetAttribute("BattlePower") or 0
			local ratio = if mine > 0 and theirs > 0 then theirs / mine else 1
			local tag = if ratio >= C.UnevenRatio then "  · careful, they're much stronger" elseif ratio <= 1 / C.UnevenRatio then "  · you're much stronger" else ""
			reqSub.Text = "Power " .. Format.short(theirs) .. " vs your " .. Format.short(mine) .. tag
			requestCard.Visible = true
			reqBar.Size = UDim2.new(1, -32, 0, 8)
			TweenService:Create(reqBar, TweenInfo.new(data.timeout or 15, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 8) }):Play()
			Effects.sound("Pop", 1, 1.2)
			task.delay(data.timeout or 15, function()
				if token == reqToken and pendingFrom == data.from then
					closeRequest()
				end
			end)
		elseif kind == "practiceStart" then
			practice.pos, practice.ends, practice.power = data.pos, data.ends, data.power
			practice.hits, practice.kos, practice.damage, practice.shield = 0, 0, 0, C.Shield
			Fight.live = true
			setMode("practice")

		elseif kind == "practiceHit" and mode == "practice" and practice.pos then
			local cleared = data.kos > practice.kos
			practice.hits, practice.kos = data.hits, data.kos
			practice.damage += data.damage
			practice.shield = if cleared and data.shield <= 0 then C.Shield else data.shield
			local point = practice.pos
			Effects.burst(point, if cleared then 5 else 2)
			Effects.floatText(point + Vector3.new(0, 3, 0), "-" .. math.floor(data.damage + 0.5), Col.gold, 1.1)
			Effects.sound(if cleared then "BigSmash" else "Smash", 0.85, 1.2)
			if cleared then
				shout("TARGET DOWN!", Col.gold, 0.7)
			end
		elseif kind == "practiceEnd" then
			releaseThrow()
			Fight.live = false
			practice.pos = nil
			updateControls()
			ui.banner("Practice complete · " .. data.hits .. " hits · " .. data.kos .. " KOs", Col.nav, 3)
		elseif kind == "duelStart" then
			closeRequest()
			duel.name, duel.wins, duel.round = data.name or "?", { 0, 0 }, 0
			setMode("duel")
			ui.banner("⚔️ DUEL vs " .. duel.name .. " · Power " .. Format.short(data.power or 0), Color3.fromRGB(205, 60, 90), 2.5)
		elseif kind == "round" then
			releaseThrow()
			Fight.live = false
			duel.round, duel.wins = data.round, data.wins or duel.wins
			duel.ends = 0
			local n = data.countdown or 3
			task.spawn(function()
				for i = n, 1, -1 do
					if mode ~= "duel" or Fight.live or duel.round ~= data.round or duel.ends ~= 0 then
						return
					end
					shout(tostring(i), Color3.fromRGB(255, 230, 120), 0.8)
					Effects.sound("Click", 1, 1)
					task.wait(1)
				end
			end)
		elseif kind == "go" then
			Fight.live = true
			duel.ends = Workspace:GetServerTimeNow() + (data.time or 60)
			shout("FIGHT!", Color3.fromRGB(255, 120, 90), 0.8)
			Effects.sound("Whoosh", 1, 0.9)
		elseif kind == "roundEnd" then
			releaseThrow()
			Fight.live = false
			duel.ends = 0
			duel.wins = data.wins or duel.wins
			if data.draw then
				shout("DRAW!", Color3.fromRGB(220, 220, 255), 1.6)
			elseif data.won then
				shout("ROUND WON!", Color3.fromRGB(120, 255, 150), 1.6)
				Effects.sound("Upgrade")
			else
				shout("ROUND LOST", Color3.fromRGB(255, 120, 120), 1.6)
			end
		elseif kind == "duelEnd" then
			releaseThrow()
			Fight.live = false
			duel.ends = -1
			local lines = {}
			if data.won and (data.streak or 0) >= 2 then
				table.insert(lines, { text = data.streak .. " win streak! Bigger rewards" })
			end
			if data.forfeit and data.won then
				table.insert(lines, { text = "Your opponent left" })
			end
			local title = if data.draw then "DRAW!" elseif data.won then "VICTORY!" else "GOOD FIGHT!"
			shout(title, if data.won then Color3.fromRGB(255, 215, 80) else Color3.fromRGB(200, 225, 255), 2)
			if data.won then
				Effects.sound("Fanfare")
			end
			task.delay(1.8, function()
				if mode and (mode ~= "duel" or duel.ends ~= -1) then return end
				ui.reward({ title = title, icon = if data.won then "🏆" else "❄️", lines = lines, amount = if (data.coins or 0) > 0 then data.coins else nil })
			end)
		elseif kind == "eventOpen" then
			if not mode and not inFight(player) then
				ui.banner("❄️ SNOWBALL FIGHT! Red vs Blue · tap JOIN", Color3.fromRGB(110, 90, 230), 3)
				Effects.sound("Fanfare", 0.6, 1.1)
			end
		elseif kind == "eventStart" then
			Fight.live = true
			setMode("event")
			local color = TEAM_COLORS[data.team] or Col.nav
			shout("YOU'RE ON " .. string.upper(data.team or "?") .. "!", color, 1.6)
		elseif kind == "eventCancel" then
			joinCard.Visible = false
			if mode == "event" then
				bigToken += 1
				big.Visible = false
				setMode(nil)
			end
			ui.toast(data.reason or "The Snowball Fight was called off", "warn")
		elseif kind == "eventEnd" then
			releaseThrow()
			Fight.live = false
			updateControls()
			local title = if data.winner == nil then "DRAW!" elseif data.won then "YOUR TEAM WINS!" else string.upper(data.winner) .. " WINS!"
			shout(title, if data.won then Color3.fromRGB(255, 215, 80) else Color3.fromRGB(220, 230, 255), 2)
			if data.won then
				Effects.sound("Fanfare")
			end
			local lines = {
				{ text = "Red " .. (data.red or 0) .. "  ·  Blue " .. (data.blue or 0) },
				{ text = "Your knockouts: " .. (data.kos or 0) },
			}
			if data.mvp then
				table.insert(lines, { text = "MVP: " .. data.mvp .. " (" .. (data.mvpKOs or 0) .. " KOs)" })
			end
			task.delay(1.8, function()
				ui.reward({ title = title, icon = "⚔️", lines = lines, amount = if (data.coins or 0) > 0 then data.coins else nil })
			end)
		end
	end)

	-- Hits, knockouts and snowballs from the server.
	local effect = remotes:WaitForChild("Effect") :: RemoteEvent
	effect.OnClientEvent:Connect(function(kind: string, who: Player?, a: any, b: any, c: any)
		if kind == "throw" then
			local origin: Vector3, vel: Vector3, id: number = a, b, c
			local p: Proj
			-- Predictions the server never confirmed (cooldown, round over) are stale: melt them.
			while predicted[1] and predicted[1].age > 0.6 do
				drop(predicted[1])
			end
			if who == player and #predicted > 0 then
				p = table.remove(predicted, 1) :: Proj -- adopt our own predicted snowball
			else
				p = launch(origin, vel)
			end
			p.id = id
			byId[id] = p
		elseif kind == "throwEnd" then
			local id: number, pos: Vector3 = a, b
			local p = byId[id]
			if p then
				drop(p)
			end
			if typeof(pos) == "Vector3" and (Workspace.CurrentCamera.CFrame.Position - pos).Magnitude < 200 then
				Effects.burst(pos, 1.1)
			end
		elseif kind == "fightHit" then
			local point: Vector3, damage: number, victim: Player = a, b, c
			if typeof(point) ~= "Vector3" then
				return
			end
			Effects.burst(point, 2)
			if damage <= 0 then
				Effects.floatText(point + Vector3.new(0, 2, 0), "SAFE!", Color3.fromRGB(200, 230, 255), 0.8)
				return
			end
			if who == player then
				Effects.floatText(point + Vector3.new(0, 2, 0), "-" .. damage, Color3.fromRGB(255, 170, 60), 1.15)
				Effects.sound("Smash", 0.9, 1.4 + math.random() * 0.2)
			elseif victim == player then
				Effects.flash(Color3.fromRGB(180, 220, 255), 0.35)
				Effects.sound("Pop", 1, 0.8)
			end
		elseif kind == "fightKO" then
			local victim = who
			local pos: Vector3?, how: string, by: Player? = a, b, c
			if pos then
				Effects.burst(pos, 7)
			end
			local text = if how == "ringout" then "RING OUT!" elseif how == "fell" then "WIPEOUT!" else "KNOCKED OUT!"
			if by == player and victim ~= player then
				shout(text, Color3.fromRGB(255, 200, 80), 1.1)
				Effects.sound("BigSmash", 1, 1.1)
				Effects.shake(1.5)
			elseif victim == player then
				shout(text, Color3.fromRGB(255, 120, 120), 1.2)
				Effects.sound("BigSmash", 0.8, 0.8)
			elseif pos and (Workspace.CurrentCamera.CFrame.Position - pos).Magnitude < 150 then
				Effects.floatText(pos + Vector3.new(0, 4, 0), text, Color3.fromRGB(255, 230, 150), 1)
			end
		end
	end)

	player:GetAttributeChangedSignal("DuelsOff"):Connect(function()
		if player:GetAttribute("DuelsOff") then
			closeRequest()
		end
	end)

	-- Leaving a fight (the server clears our Fight attribute) brings the normal HUD back.
	player:GetAttributeChangedSignal("Fight"):Connect(function()
		local f = player:GetAttribute("Fight")
		if f == nil then
			setMode(nil)
		elseif mode == nil then
			setMode(f)
		end
	end)

	-- Input ------------------------------------------------------------------------------------
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not inFight(player) then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR2 then
			beginThrow(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if heldInput == input then
			releaseThrow()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(releaseThrow)
	UserInputService.TextBoxFocused:Connect(releaseThrow)
	game:GetService("GuiService").MenuOpened:Connect(releaseThrow)

	-- Challenge prompts on nearby players (hold G / Y / tap), only outside fights.
	local prompts: { [Player]: ProximityPrompt } = {}
	local function refreshPrompts()
		local free = not mode and not inFight(player) and not requestCard.Visible and not ui.content.Parent.Visible
		for _, p in Players:GetPlayers() do
			if p == player then
				continue
			end
			local r = root(p)
			local prompt = prompts[p]
			if prompt and (not prompt.Parent or prompt.Parent ~= r) then
				prompt:Destroy()
				prompts[p] = nil
				prompt = nil
			end
			if r and not prompt then
				prompt = Instance.new("ProximityPrompt")
				prompt.Name = "DuelPrompt"
				prompt.ActionText = "Challenge"
				prompt.ObjectText = p.DisplayName
				prompt.KeyboardKeyCode = Enum.KeyCode.G
				prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
				prompt.HoldDuration = 0.4
				prompt.MaxActivationDistance = 11
				prompt.RequiresLineOfSight = false
				prompt.Style = Enum.ProximityPromptStyle.Default
				local target = p
				prompt.Triggered:Connect(function()
					ui.act("challenge", target.UserId)
				end)
				prompt.Parent = r
				prompts[p] = prompt
			end
			if prompt then
				prompt.Enabled = free and not inFight(p) and not p:GetAttribute("DuelsOff")
					and not player:GetAttribute("FightQueued") and not p:GetAttribute("FightQueued")
			end
		end
		for p, prompt in prompts do
			if not p.Parent then
				prompt:Destroy()
				prompts[p] = nil
			end
		end
	end

	-- "Duels" window: your record, the request toggle, and everyone you can challenge.
	local px = UDim2.fromOffset
	local winRefs: any = nil
	local function unavailable(p: Player): string?
		if not p.Parent then return "Left the game" end
		if player:GetAttribute("FightQueued") then return "Leave queue first" end
		if p:GetAttribute("FightQueued") then return "Queued for teams" end
		if p:GetAttribute("DuelsOff") then return "Not taking duels" end
		if inFight(p) then return "Fighting…" end
		return nil
	end

	-- Refresh in place so changing power never moves the row under a finger.
	local function refreshDuels()
		local refs = winRefs
		if not refs or not refs.next.Parent or not ui.content.Parent.Visible then
			return
		end
		local state = ui.state()
		local mine = player:GetAttribute("BattlePower") or (state and state.BattlePower) or 0
		refs.power.Text = Format.short(mine) .. " Battle Power"
		refs.snow.Text = if state and state.Levels then "Snow rolled  " .. Format.short(state.Snow or 0)
			.. " / " .. Format.short(Formulas.capacity(state.Levels.Capacity)) else "Loading snow…"
		for p, row in refs.rows do
			local power = p:GetAttribute("BattlePower") or 0
			local ratio = if mine > 0 and power > 0 then power / mine else 1
			local note = if ratio >= C.UnevenRatio then "  much stronger" elseif ratio <= 1 / C.UnevenRatio then "  much weaker" else "  fair fight"
			row.power.Text = if power > 0 then "Power " .. Format.short(power) .. note else "Loading power…"
			local why = unavailable(p)
			row.face.Text = why or "Challenge"
			ui.color(row.face, if why then Col.cant else Col.purple)
		end

		local fs = ReplicatedStorage:GetAttribute("FightState")
		local now = Workspace:GetServerTimeNow()
		local nextAt = ReplicatedStorage:GetAttribute("FightNext") or 0
		local joining = fs == "joining" and not mode and not inFight(player)
		refs.queueHolder.Visible = joining
		refs.next.Visible = not joining
		if joining then
			local left = math.max(0, math.ceil((ReplicatedStorage:GetAttribute("FightEnds") or 0) - now))
			local caption = if player:GetAttribute("FightQueued") then "Leave queue" else "Join Red vs Blue"
			updateQueueButton(refs.queue, caption .. " · " .. left .. "s")
		else
			-- The fight only opens with enough players: say so instead of counting down to nothing.
			refs.next.Text = if fs == "live" then "Snowball Fight on now"
				elseif #Players:GetPlayers() < Config.FightEvent.MinPlayers then "Snowball Fights need " .. Config.FightEvent.MinPlayers .. "+ players: invite a friend!"
				else "Next Snowball Fight in " .. Format.time(math.max(0, nextAt - now))
		end
	end

	function Fight.render()
		ui.clear()
		local body = ui.content
		local state = ui.state()
		local rec = (state and state.Combat) or {}
		local top = new("Frame", { Parent = body, Position = px(4, 3), Size = px(570, 150), BackgroundColor3 = Col.dark }, { corner(14) })
		local powerLabel = label({ Parent = top, Position = px(14, 6), Size = px(300, 30), Text = "", TextColor3 = Col.gold, TextXAlignment = Enum.TextXAlignment.Left })
		local snowLabel = label({ Parent = top, Position = px(14, 38), Size = px(300, 24), Text = "", TextColor3 = SHIELD_COLOR, TextXAlignment = Enum.TextXAlignment.Left })
		label({ Parent = top, Position = px(14, 66), Size = px(300, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Col.sub,
			Text = (rec.Wins or 0) .. " wins · " .. (rec.Losses or 0) .. " losses · best streak " .. (rec.BestStreak or 0) })
		label({ Parent = top, Position = px(14, 91), Size = px(300, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Col.sub,
			Text = (rec.KOs or 0) .. " knockouts · " .. (rec.EventWins or 0) .. " team wins" })
		label({ Parent = top, Position = px(14, 118), Size = px(300, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Col.text,
			Text = "Best of 3 · Both earn coins · No bets" })
		local off = player:GetAttribute("DuelsOff")
		local on = if off == nil then not (state and state.Settings and state.Settings.Duels == false) else not off
		local saving = false
		local toggle
		toggle = button({ Parent = top, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = px(230, 60), Text = if on then "Requests: ON" else "Requests: OFF" }, if on then Col.buy else Col.cant, function()
			if saving then return end
			saving = true
			local ok = ui.act("duelRequests", not on)
			saving = false
			if ok and toggle.Parent then
				on = not on
				if not on then closeRequest() end
				toggle.Text = if on then "Requests: ON" else "Requests: OFF"
				ui.color(toggle, if on then Col.buy else Col.cant)
			end
		end)
		local queue, queueHolder = button({
			Parent = top, Name = "EventToggle", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 80),
			Size = px(230, 60), Text = "", Visible = false,
		}, Col.buy, toggleQueue)
		winRefs = {
			power = powerLabel, snow = snowLabel, rows = {}, queue = queue, queueHolder = queueHolder,
			next = label({ Parent = top, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 80), Size = px(230, 60), Text = "", TextWrapped = true, TextColor3 = Color3.fromRGB(200, 185, 255) }),
		}
		local practiceRow = new("Frame", {
			Parent = body, Position = px(4, 162), Size = px(570, 76), BackgroundColor3 = Col.panel2,
		}, { corner(12), stroke(nil, 2.5) })
		label({ Parent = practiceRow, Position = px(14, 6), Size = px(300, 32), Text = "Solo practice", TextXAlignment = Enum.TextXAlignment.Left })
		label({ Parent = practiceRow, Position = px(14, 40), Size = px(320, 26), Text = "Roll more snow for stronger hits.", TextColor3 = Col.sub, TextXAlignment = Enum.TextXAlignment.Left })
		local starting = false
		button({
			Parent = practiceRow, Name = "Practice", AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0), Size = px(200, 60), Text = "Practice",
		}, Col.nav, function()
			if not starting and not inFight(player) then
				starting = true
				ui.act("practice")
				starting = false
			end
		end)
		local others = {}
		for _, p in Players:GetPlayers() do
			if p ~= player then
				table.insert(others, p)
			end
		end
		table.sort(others, function(a, b)
			return (a:GetAttribute("BattlePower") or 0) > (b:GetAttribute("BattlePower") or 0)
		end)
		if #others == 0 then
			label({ Parent = body, Position = px(4, 254), Size = px(570, 60), TextWrapped = true, TextColor3 = Col.sub, Text = "Nobody else is here yet. Invite a friend to duel!" })
		end
		for i, p in others do
			local row = new("Frame", { Parent = body, Position = px(4, 246 + (i - 1) * 84), Size = px(570, 76), BackgroundColor3 = Col.panel2 },
				{ corner(12), stroke(nil, 2.5), gradient(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 215, 235)) })
			label({ Parent = row, Position = px(14, 6), Size = px(300, 32), Text = p.DisplayName, TextXAlignment = Enum.TextXAlignment.Left })
			local power = label({ Parent = row, Position = px(14, 40), Size = px(300, 26), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Col.gold })
			local target = p
			local face = button({ Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = px(200, 60), Text = "Challenge" }, Col.purple, function()
				local why = unavailable(target)
				if why then
					ui.toast(target.DisplayName .. ": " .. why, "warn")
				elseif inFight(player) then
					ui.toast("Finish your fight first!", "warn")
				else
					ui.act("challenge", target.UserId)
				end
			end)
			winRefs.rows[p] = { power = power, face = face }
		end
		refreshDuels()
	end

	-- A new arrival can be challenged without closing and reopening Duels.
	Players.PlayerAdded:Connect(function()
		if winRefs and winRefs.next.Parent and ui.content.Parent.Visible then
			Fight.render()
		end
	end)

	-- Per-frame work: snowballs, held throws. 4 Hz: tags, prompts, HUD text.
	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		stepProjectiles(dt)
		if heldInput then
			if canThrow() then
				throw()
			else
				releaseThrow()
			end
		end
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		refreshTags()
		refreshPrompts()
		refreshDuels()
		-- Replicated state also covers late arrivals and players returning from a duel.
		joinCard.Visible = ReplicatedStorage:GetAttribute("FightState") == "joining"
			and not mode and not inFight(player) and not requestCard.Visible
		if joinCard.Visible then
			local left = (ReplicatedStorage:GetAttribute("FightEnds") or 0) - Workspace:GetServerTimeNow()
			joinText.Text = "Snowball Fight in " .. math.max(0, math.ceil(left)) .. "s\n" .. (ReplicatedStorage:GetAttribute("FightQueued") or 0) .. " joined"
			updateQueueButton(joinFace, if player:GetAttribute("FightQueued") then "LEAVE" else "JOIN")
			joinCard.Position = joinPos
		end
		if not mode then
			return
		end
		updateControls()
		local training = mode == "practice"
		local shield = if training then practice.shield else player:GetAttribute("Shield") or 0
		local power = if training then practice.power else player:GetAttribute("BattlePower") or 0
		shieldFill.Size = UDim2.fromScale(math.clamp(shield / C.Shield, 0, 1), 1)
		local title = if training then "Target " else "Shield "
		shieldText.Text = title .. math.ceil(shield) .. " / " .. C.Shield .. "   ·   Power " .. Format.short(power)
		local now = Workspace:GetServerTimeNow()
		if training then
			topTitle.Text = "PRACTICE  ·  " .. Format.time(math.ceil(practice.ends - now))
			topLine.Text = practice.hits .. " hits  ·  " .. practice.kos .. " KOs  ·  " .. math.floor(practice.damage + 0.5) .. " damage"
		elseif mode == "duel" then
			topTitle.Text = "ROUND " .. duel.round .. (if duel.ends > now then "  ·  " .. Format.time(duel.ends - now) else "")
			topLine.Text = "You " .. dots(duel.wins[1]) .. "   vs   " .. dots(duel.wins[2]) .. " " .. duel.name
		else
			local myTeam = player:GetAttribute("Team")
			local ends = ReplicatedStorage:GetAttribute("FightEnds") or 0
			topTitle.Text = "SNOWBALL FIGHT  ·  " .. Format.time(math.max(0, ends - now)) .. (if myTeam then "  ·  you're " .. string.upper(myTeam) else "")
			topLine.Text = "RED " .. (ReplicatedStorage:GetAttribute("FightRed") or 0) .. "   —   " .. (ReplicatedStorage:GetAttribute("FightBlue") or 0) .. " BLUE"
		end
	end)
end

return Fight
