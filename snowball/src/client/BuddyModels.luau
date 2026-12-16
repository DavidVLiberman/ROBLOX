--!nonstrict
-- Original models made entirely of local primitives. No external asset loading.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(game.ReplicatedStorage.Shared.Config)
local Effects = require(script.Parent.Effects)
local Models = {}
local catalog = {}
for _, b in Config.Buddies do catalog[b.Id] = b end
local rgb = Color3.fromRGB
local white, ink, peach = rgb(255,252,241), rgb(27,29,63), rgb(255,163,115)

-- Tier looks: 1 Normal, 2 Golden (gold body, shine, little crown), 3 Rainbow (colour-cycling
-- body, halo). The species' own colour marks which parts a tier recolours ("Tint" attribute).
local GOLD = rgb(255,196,48)
local function rainbowAt(t: number, offset: number): Color3
	return Color3.fromHSV((t*.18 + offset) % 1, .55, 1)
end
Models.rainbowAt = rainbowAt

local function create(id: string, silhouette: boolean, tier: number?)
	tier = tier or 1
	local model = Instance.new("Model")
	model.Name = "Buddy_" .. id
	model:SetAttribute("Tier", tier)
	local base = catalog[id].Color
	local color = if tier == 2 then base:Lerp(GOLD,.78) elseif tier == 3 then rainbowAt(0,0) else base
	local function oval(name, x,y,z, w,h,d, tint, tilt)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = Vector3.one
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		if tint == color and tier > 1 and not silhouette then
			p:SetAttribute("Tint", true)
			p.Reflectance = if tier == 2 then .28 else .12
		end
		p.Color = if silhouette then rgb(37,59,95) else tint
		p.CFrame = CFrame.new(x,y,z) * CFrame.Angles(0,0,tilt or 0)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(w,h,d)
		mesh.Parent = p
		p.Parent = model
	end
	oval("Body",0,0,0, 1.74,1.58,1.55,color)
	for _,side in {-1,1} do
		local x = side * 0.34
		if id == "Bramble" then
			oval("Ear",x,1.02,0, .41,1.08,.35,color,-side*.21)
			oval("Velvet",x,1.05,-.09, .22,.8,.22,rgb(226,98,150),-side*.21)
		elseif id == "Sleet" then
			oval("Ear",side*.57,.62,.04, .49,.84,.47,color,-side*.51)
			oval("Ear tip",side*.71,.88,.04, .36,.39,.34,ink)
			oval("Cheek",side*.34,-.23,-.59, .93,.52,.32,white,side*.32)
		elseif id == "Lumi" then
			oval("Feathers",x,.13,-.6, .81,.86,.37,white)
			oval("Tuft",side*.54,.51,.07, .45,.81,.36,color,-side*.93)
			oval("Wing",side*.76,-.15,.06, .52,.92,.58,rgb(118,94,206),side*.35)
		elseif id == "Pip" then
			oval("Crest",side*.11,.78,0, .23,.47,.25,color,-side*.6)
			oval("Wing",side*.8,-.14,0, .59,.41,.64,color,side*.65)
			oval("Foot",x,-.69,-.23,.42,.26,.51,peach)
		elseif id == "Tuck" then
			oval("Flipper",side*.83,-.46,.08, .88,.3,.46,color,-side*.36)
			oval("Muzzle",side*.14,-.16,-.73, .42,.36,.23,white)
		end
		oval("Eye",x,.125,-.72,.21,.28,.19,ink)
		oval("Glint",x+.025,.176,-.805,.074,.075,.05,white)
		if id ~= "Sleet" and id ~= "Lumi" then
			oval("Blush",side*.54,-.046,-.61,.21,.105,.087,rgb(255,128,151))
		end
	end
	if id == "Flake" then
		local red = rgb(234,46,74)
		oval("Scarf",0,-.43,0,1.75,.37,1.55,red)
		oval("Knot",.51,-.48,-.57,.46,.46,.46,red)
		oval("Tail",.71,-.76,-.53,.33,.79,.27,red,.48)
	elseif id == "Sleet" then
		oval("Tail",.78,.06,.66, .72,1.36,.78,color,-.72)
		oval("Tip",1.14,.53,.66,.57,.64,.6,white,-.72)
	end
	local beak = id == "Pip" or id == "Lumi"
	oval("Nose",0,-.07,-.84, if beak then .37 else .2, .15,.21,if beak then peach else ink)
	if not silhouette and tier == 2 then
		-- A tiny gold crown: a band and three points.
		local top = if id == "Bramble" then .78 else .72
		oval("Crown",0,top,0,.62,.16,.62,rgb(255,215,70))
		for i = -1,1 do
			oval("CrownPoint",i*.2,top+.14,-.12+math.abs(i)*.08,.14,.26,.14,rgb(255,230,110))
		end
		oval("Gem",0,top+.02,-.3,.11,.11,.07,rgb(235,60,90))
	elseif not silhouette and tier == 3 then
		-- A floating halo ring made of little neon beads.
		local top = if id == "Bramble" then 1.75 else 1.1
		for i = 0,9 do
			local a = i/10*math.pi*2
			oval("Halo",math.cos(a)*.42,top,math.sin(a)*.42,.16,.1,.16,rgb(255,250,200))
		end
		-- Spread the tinted parts round the colour wheel so a still portrait (which never
		-- animates) reads as rainbow instead of one flat hue; followers keep cycling in init().
		local n = 0
		for _,p in model:GetChildren() do
			if p.Name == "Halo" then p.Material = Enum.Material.Neon end
			if p:GetAttribute("Tint") then
				p.Color = rainbowAt(0, n*.17)
				n += 1
			end
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

-- Rarity flair for companions in the world: a soft light from Epic up, sparkles from Legendary
-- up and on every Golden/Rainbow, and a name tag for upgraded or top-rarity buddies.
local RARITY = {
	Common = rgb(189,207,237), Uncommon = rgb(126,244,183), Rare = rgb(122,213,255),
	Epic = rgb(212,169,255), Legendary = rgb(255,210,91), Mythic = rgb(255,138,175),
}
local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
Models.rarityColor = RARITY
local function decorate(model: Model, id: string, tier: number, own: boolean)
	local buddy = catalog[id]
	local body = model:FindFirstChild("Body") :: BasePart
	local rank = RANK[buddy.Rarity] or 1
	local glow = if tier == 2 then GOLD elseif tier == 3 then rgb(255,255,255) else RARITY[buddy.Rarity]
	if rank >= 4 or tier > 1 then
		local light = Instance.new("PointLight")
		light.Color = glow
		light.Range = 7 + rank
		light.Brightness = if tier > 1 then 1.6 else 1
		light.Shadows = false
		light.Parent = body
	end
	if rank >= 5 or tier > 1 then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = if tier == 3 then ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255,120,140)), ColorSequenceKeypoint.new(.5, rgb(140,255,190)), ColorSequenceKeypoint.new(1, rgb(150,150,255)),
		}) else ColorSequence.new(glow)
		sparkle.LightEmission = 1
		sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0,.35), NumberSequenceKeypoint.new(1,0) })
		sparkle.Transparency = NumberSequence.new(.1, 1)
		sparkle.Lifetime = NumberRange.new(.6, 1)
		sparkle.Rate = if own then 7 else 4
		sparkle.Speed = NumberRange.new(.6, 1.4)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.LockedToPart = false
		sparkle.Parent = body
	end
	if tier > 1 or rank >= 5 then
		local tag = Instance.new("BillboardGui")
		tag.Name = "BuddyTag"
		tag.Size = UDim2.fromOffset(110, 22)
		tag.StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0)
		tag.MaxDistance = 35
		tag.LightInfluence = 0
		tag.Adornee = body
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1)
		text.Font = Enum.Font.FredokaOne
		text.TextScaled = true
		text.Text = (if tier == 3 then "🌈 Rainbow " elseif tier == 2 then "✨ Golden " else "") .. buddy.Name
		text.TextColor3 = if tier == 2 then rgb(255,225,90) elseif tier == 3 then rgb(255,255,255) else RARITY[buddy.Rarity]
		local st = Instance.new("UIStroke")
		st.Thickness = 1.5
		st.Color = ink
		st.Parent = text
		text.Parent = tag
		tag.Parent = body
	end
end

-- "Pip=2,Lumi=3" -> { Pip = 2, Lumi = 3 }
local function parseTiers(s: string?): { [string]: number }
	local out = {}
	for _, pair in string.split(s or "", ",") do
		local id, t = string.match(pair, "^(%w+)=(%d+)$")
		if id then
			out[id] = tonumber(t)
		end
	end
	return out
end
Models.parseTiers = parseTiers
Models.myTier = function(id: string): number
	return parseTiers(Players.LocalPlayer:GetAttribute("BuddyTiers"))[id] or 1
end

local rainbowViews: {any} = {}
local rainbowConn: RBXScriptConnection? = nil
function Models.portrait(parent, id, pos, size, hidden, tier)
	local view = Instance.new("ViewportFrame")
	view.Name = id
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(188,203,224)
	view.LightDirection = Vector3.new(-.65,-1,.7)
	view.LightColor = white
	view.Position, view.Size = pos,size
	view.ZIndex = 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = if tier == 3 then 38 else 31 -- leave room for the Rainbow halo above Bramble's ears
	camera.CFrame = CFrame.lookAt(Vector3.new(1.25,.8,-4.85), Vector3.new(0,.2,0))
	camera.Parent = view
	view.CurrentCamera = camera
	local model = create(id,hidden,tier)
	model.Parent = view
	view.Parent = parent
	if tier == 3 and not hidden then
		-- Rainbow portraits cycle colour like followers do, so the card never reads as one flat hue.
		local tinted = {}
		for _,p in model:GetChildren() do
			if p:GetAttribute("Tint") then table.insert(tinted,p) end
		end
		table.insert(rainbowViews,{view=view,parts=tinted})
		if not rainbowConn then
			rainbowConn = RunService.Heartbeat:Connect(function()
				local t = os.clock()
				for i = #rainbowViews,1,-1 do
					local r = rainbowViews[i]
					if not r.view.Parent then
						table.remove(rainbowViews,i)
					elseif r.view.Visible then
						for k,p in r.parts do p.Color = rainbowAt(t,k*.17) end
					end
				end
				if #rainbowViews == 0 then
					rainbowConn:Disconnect()
					rainbowConn = nil
				end
			end)
		end
	end
	return view
end

-- Stream companions independently of the server character. Only move nearby visible teams.
function Models.init()
	local teams = {}
	local function clear(owner)
		local t = teams[owner]
		if t then
			for _,m in t.models do m:Destroy() end
			teams[owner] = nil
		end
	end
	Players.PlayerRemoving:Connect(clear)
	local function reconcile()
		for _,owner in Players:GetPlayers() do
			local root = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
			local ids = owner:GetAttribute("EquippedBuddies") or ""
			local tierText = owner:GetAttribute("BuddyTiers") or ""
			if not root or ids == "" or (owner ~= Players.LocalPlayer and
				(Effects.quality < 1 or (root.Position-workspace.CurrentCamera.CFrame.Position).Magnitude > 90)) then
				clear(owner)
				continue
			end
			local team = teams[owner]
			if not team or team.root ~= root or team.ids ~= ids or team.tiers ~= tierText then
				clear(owner)
				local models, rainbow = {}, {}
				local tiers = parseTiers(tierText)
				for _,id in string.split(ids,",") do
					if catalog[id] and #models < Config.BuddySlots then
						local tier = tiers[id] or 1
						local m = create(id,false,tier)
						decorate(m,id,tier,owner == Players.LocalPlayer)
						if tier == 3 then
							for _,p in m:GetChildren() do
								if p:GetAttribute("Tint") then table.insert(rainbow,p) end
							end
						end
						m:PivotTo(root.CFrame * CFrame.new(2,-.5,3))
						m.Parent = workspace
						table.insert(models,m)
					end
				end
				teams[owner] = {root=root,models=models,ids=ids,tiers=tierText,rainbow=rainbow}
			end
		end
	end
	local scan,elapsed = 1,0
	RunService.Heartbeat:Connect(function(dt)
		scan += dt
		elapsed += dt
		if scan >= .3 then
			scan = 0
			reconcile()
		end
		if elapsed < (if Effects.quality < 1 then 1/20 else 1/40) then return end
		local t = os.clock()
		local alpha = 1-math.exp(-11*elapsed)
		elapsed = 0
		for _,team in teams do
			local root = team.root
			if not root.Parent then continue end
			for i,p in team.rainbow do
				p.Color = rainbowAt(t, i*.04)
			end
			for slot,m in team.models do
				local x = if slot == 1 then -2.55 elseif slot == 2 then 2.55 else 0
				local goal = root.CFrame * CFrame.new(x,-.38+.2*math.sin(t*3+slot),if slot == 3 then 4.2 else 2.4)
					* CFrame.Angles(0,math.pi+x*.085,.075*math.sin(t*2+slot))
				local old = m:GetPivot()
				m:PivotTo(if (old.Position-goal.Position).Magnitude > 15 then goal else old:Lerp(goal,alpha))
			end
		end
	end)
end

return Models
