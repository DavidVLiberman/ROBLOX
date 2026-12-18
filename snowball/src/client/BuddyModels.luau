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
local white, ink, peach = rgb(255,252,241), rgb(22,26,58), rgb(255,160,70)

-- Tier looks: 1 Normal, 2 Golden (gold body, shine, little crown), 3 Rainbow (colour-cycling
-- body, halo). The species' own colour marks which parts a tier recolours ("Tint" attribute).
local GOLD = rgb(255,196,48)
local function rainbowAt(t: number, offset: number): Color3
	return Color3.fromHSV((t*.18 + offset) % 1, .55, 1)
end
Models.rainbowAt = rainbowAt

-- Match the proportions of assets/pets/build.py. Centers use X, height, depth
-- and radii use the same order. Small details can drop away on distant teams.
local SCALE = .8
local looks = {
	-- body, iris, high point, crown base[, shape, accent, extras]. The six originals build their
	-- own species; later Buddies reuse one of those six shapes ("Shape") with their own colours,
	-- an accent colour (hat, earmuffs, collar, wings or scarf) and extra parts (see addExtras).
	Pip = {rgb(255,200,40), rgb(255,170,60), 2.49, 2.16},
	Tuck = {rgb(70,150,220), rgb(80,200,255), 2.10, 2.05},
	Bramble = {rgb(255,180,210), rgb(255,110,160), 2.73, 2.10},
	Sleet = {rgb(255,140,70), rgb(255,190,60), 2.34, 2.05},
	Lumi = {rgb(190,160,255), rgb(255,210,80), 2.84, 2.00},
	Flake = {rgb(250,252,255), rgb(90,170,255), 2.98, 2.15},
	-- Rare Egg
	Mitten = {rgb(235,90,90), rgb(255,120,120), 2.10, 2.05, "Tuck", rgb(255,255,255)},
	Snowdrop = {rgb(240,250,255), rgb(120,220,140), 2.49, 2.16, "Pip", rgb(120,220,140)},
	Icicle = {rgb(150,225,255), rgb(60,150,255), 2.98, 2.15, "Flake", rgb(60,130,230), {"Spikes"}},
	Cocoa = {rgb(160,100,70), rgb(255,200,120), 2.73, 2.10, "Bramble", rgb(255,240,220)},
	Glimmer = {rgb(255,225,120), rgb(255,140,60), 2.84, 2.00, "Lumi", rgb(255,180,60)},
	Squall = {rgb(110,140,220), rgb(200,230,255), 2.62, 2.05, "Sleet", rgb(60,80,150), {"Wings"}},
	-- Legendary Egg
	Pinecone = {rgb(120,175,90), rgb(255,200,80), 2.49, 2.16, "Pip", rgb(150,95,55)},
	Mallow = {rgb(255,205,225), rgb(255,120,170), 2.10, 2.05, "Tuck", rgb(255,150,200)},
	Chillpaw = {rgb(170,200,230), rgb(80,130,255), 2.98, 2.15, "Flake", rgb(80,120,220)},
	Hailstone = {rgb(200,210,225), rgb(120,170,255), 2.73, 2.10, "Bramble", rgb(90,140,230), {"Spikes"}},
	Wintergleam = {rgb(140,255,220), rgb(80,200,255), 2.84, 2.00, "Lumi", rgb(60,180,160), {"Aura"}},
	Polaris = {rgb(70,90,200), rgb(255,235,130), 3.25, 2.15, "Flake", rgb(255,220,90), {"Horn", "Star"}},
	-- Mythic Egg
	Snowquill = {rgb(225,235,255), rgb(90,160,255), 2.84, 2.00, "Lumi", rgb(150,190,255), {"Wings"}},
	Frostmane = {rgb(120,200,255), rgb(255,255,255), 2.73, 2.10, "Bramble", rgb(230,250,255), {"Spikes", "Wings"}},
	Crystalwing = {rgb(190,150,255), rgb(120,255,230), 2.49, 2.16, "Pip", rgb(120,230,255), {"Wings"}},
	Solstice = {rgb(255,170,70), rgb(255,240,120), 2.62, 2.05, "Sleet", rgb(255,90,60), {"Sun"}},
	Everfrost = {rgb(90,230,255), rgb(255,255,255), 3.25, 2.15, "Flake", rgb(40,110,200), {"Horn", "Spikes"}},
	Starflurry = {rgb(255,240,150), rgb(120,150,255), 2.84, 2.00, "Lumi", rgb(255,200,90), {"Wings", "Aura"}},
	-- Secret Egg
	Iceheart = {rgb(110,190,255), rgb(255,90,130), 2.10, 2.05, "Tuck", rgb(255,90,130), {"Heart"}},
	Rimeclaw = {rgb(215,235,245), rgb(80,170,255), 2.62, 2.05, "Sleet", rgb(70,120,190), {"Spikes"}},
	Northwind = {rgb(150,175,210), rgb(230,245,255), 2.73, 2.10, "Bramble", rgb(80,100,160), {"Wings", "Aura"}},
	Glacia = {rgb(60,200,230), rgb(255,255,255), 3.25, 2.15, "Flake", rgb(200,245,255), {"Horn", "Wings"}},
	Frostcrown = {rgb(255,215,90), rgb(120,200,255), 2.75, 2.16, "Pip", rgb(120,200,255), {"Star", "Aura"}},
	Yulelight = {rgb(255,90,120), rgb(255,235,130), 2.84, 2.00, "Lumi", rgb(60,190,110), {"Wings", "Aura", "Heart"}},
	Wintermoon = {rgb(40,50,120), rgb(255,235,150), 3.4, 2.15, "Flake", rgb(150,120,255), {"Moon", "Aura", "Wings"}},
}
local function height(id, tier)
	local style = looks[id] or looks.Pip
	if tier == 3 then return style[3] + .27 end
	if tier == 2 then return math.max(style[3], style[4]+.48) end
	return style[3]
end

-- Extra parts that make a reused shape its own Buddy. y is in the same units as the builders.
local ICE, NEON = rgb(185,240,255), rgb(255,255,255)
local function addExtras(oval, look, shape, silhouette, simple)
	local top, accent = look[3], look[6] or ICE
	local head = ({ Pip = 1.7, Tuck = 1.75, Bramble = 1.9, Sleet = 1.85, Lumi = 1.95, Flake = 2.0 })[shape] or 1.8
	for _, extra in look[7] do
		if extra == "Wings" then
			for _, s in {-1,1} do
				oval("Wing2",s*1.05,1.25,.55, .14,.62,.5,accent,-s*.7,.35)
				if not simple then oval("WingTip",s*1.45,1.62,.7, .1,.36,.3,ICE,-s*.95,.35) end
			end
		elseif extra == "Spikes" then
			for i, v in {{0,1.55,.75},{0,1.15,.95},{0,.75,1.0}} do
				if simple and i == 3 then break end
				oval("Spike",v[1],v[2],v[3], .13,.34,.13,ICE,0,-.9)
			end
		elseif extra == "Horn" then
			oval("Horn",0,head+.55,-.35, .1,.38,.1,accent,0,-.35)
			if not simple then oval("HornTip",0,head+.9,-.48, .05,.12,.05,NEON,0,-.35) end
		elseif extra == "Star" and not silhouette then
			local star = rgb(255,235,130)
			for i=0,4 do
				local a = i*math.pi*2/5
				oval("Star",math.sin(a)*.12,top-.12+math.cos(a)*.12,.1, .06,.15,.06,star,-a)
			end
		elseif extra == "Sun" and not silhouette then
			for i=1,(if simple then 6 else 10) do
				local a = i/(if simple then 6 else 10)*math.pi*2
				oval("Glint",math.cos(a)*.95,head-.2+math.sin(a)*.95,.75, .11,.11,.06,rgb(255,190,60))
			end
		elseif extra == "Heart" and not silhouette then
			for _, s in {-1,1} do oval("Gem",s*.09,.85,-.98, .12,.12,.07,accent) end
			oval("Gem",0,.75,-.97, .1,.12,.07,accent,math.pi/4)
		elseif extra == "Aura" and not silhouette and not simple then
			for i=1,8 do
				local a = i/8*math.pi*2
				oval("Aurora",math.cos(a)*1.35,.5,math.sin(a)*1.35, .07,.07,.07,Config.RarityColors.Secret:Lerp(accent,.5))
			end
		elseif extra == "Moon" and not silhouette then
			oval("Glint",0,top-.25,.15, .26,.26,.12,rgb(255,235,150))
			oval("Moonshade",.12,top-.17,.07, .23,.23,.12,look[1])
		end
	end
end

-- Mutation looks (Config.Mutations), a few cheap parts each so phones stay smooth: Frosted = icy
-- blue tint and ice crystals, Molten = orange tint and glowing embers, Prismatic = colour-shifting
-- body (it cycles like Rainbow) and shards, Aurora = a green and purple ring of light.
local MUTATION_TINT = { Frosted = rgb(150,215,255), Molten = rgb(255,110,30) }
local function faceted(p: BasePart): BasePart -- a stretched oval becomes a turned box (crystal, shard)
	local mesh = p:FindFirstChildOfClass("SpecialMesh")
	if mesh then mesh.MeshType = Enum.MeshType.Brick else p.Shape = Enum.PartType.Block end
	return p
end
local function addMutation(oval, look, mutation, simple)
	local top = look[3]
	if mutation == "Frosted" then
		for i, v in {{-.55,top-.35,.25,.6},{.6,top-.5,.2,-.5},{0,1.2,.95,0}} do
			if simple and i == 3 then break end
			local c = faceted(oval("Crystal",v[1],v[2],v[3], .12,.3,.12,rgb(200,240,255),v[4],0,math.pi/4))
			c.Material = Enum.Material.Glass
			c.Transparency = .15
		end
	elseif mutation == "Molten" then
		for i, v in {{-1.05,.7,-.2},{1.05,.9,.1},{.35,top-.2,.3},{-.4,.3,.85}} do
			if simple and i > 2 then break end
			oval("Ember",v[1],v[2],v[3], .1,.1,.1,rgb(255,140,40)).Material = Enum.Material.Neon
		end
	elseif mutation == "Prismatic" then
		for i, v in {{-.75,top-.3,0},{.75,top-.3,0}} do
			local shard = faceted(oval("Shard",v[1],v[2],v[3], .07,.2,.07,rainbowAt(0,i*.3),0,0,math.pi/4))
			shard.Material = Enum.Material.Neon
			shard:SetAttribute("Tint", true)
		end
	elseif mutation == "Aurora" then
		local m = Config.Mutations[#Config.Mutations]
		local count = if simple then 4 else 8
		for i = 1, count do
			local a = i/count*math.pi*2
			oval("AuroraRing",math.cos(a)*1.4,.45+.12*math.sin(a*2),math.sin(a)*1.4, .08,.08,.08,
				if i % 2 == 0 then m.Color else m.Color2).Material = Enum.Material.Neon
		end
	end
end

local function create(id: string, silhouette: boolean, tier: number?, simple: boolean?, mutation: string?)
	tier = tier or 1
	local model = Instance.new("Model")
	model.Name = "Buddy_" .. id
	model:SetAttribute("Tier", tier)
	local prism = mutation == "Prismatic" and not silhouette
	local look = looks[id] or looks.Pip
	local shape = look[5] or (if looks[id] then id else "Pip")
	local base, iris = look[1], look[2]
	local accent = look[6]
	local detail = not simple and not silhouette
	local tintIndex = 0
	local function oval(name, x,y,z, rx,ry,rz, color, roll, pitch, yaw)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(x*SCALE,(y-1)*SCALE,z*SCALE) * CFrame.Angles(pitch or 0,yaw or 0,roll or 0)
		if silhouette then
			p.Color = rgb(37,59,95)
		elseif color == base and (tier > 1 or prism) then
			-- Prismatic colours shift like Rainbow (a Golden Prismatic shifts too).
			p:SetAttribute("Tint", true)
			p.Color = if tier == 2 and not prism then base:Lerp(GOLD,.85) else rainbowAt(0, tintIndex*.17)
			p.Reflectance = if tier == 2 then .2 else .07
			tintIndex += 1
		elseif color == base and MUTATION_TINT[mutation or ""] then
			p.Color = base:Lerp(MUTATION_TINT[mutation :: string], .45)
		else
			p.Color = color
			if name == "Glint" or name == "Halo" or name == "Star" or name == "Aurora" then
				p.Material = Enum.Material.Neon
			elseif name == "Eye" or name == "Lens" or name == "Gem" then
				p.Reflectance = .09
			end
		end
		if rx == ry and ry == rz then
			p.Size = Vector3.one * (rx*2*SCALE)
			p.Shape = Enum.PartType.Ball
		else
			p.Size = Vector3.one
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Scale = Vector3.new(rx,ry,rz)*(2*SCALE)
			mesh.Parent = p
		end
		p.Parent = model
		return p
	end

	local function face(y, spread, depth, size)
		if silhouette then return end
		for _,s in {-1,1} do
			local x = spread*s
			oval("Eye", x,y,depth, .25*size,.32*size,.13, ink)
			oval("Iris", x,y-.125*size,depth-.09, .17*size,.14*size,.055, iris)
			oval("Glint", x+s*.07,y+.126*size,depth-.124, .082,.094,.038, white)
			if detail then
				oval("Glint", x-s*.065,y-.166*size,depth-.146, .04,.04,.04, white)
				oval("Blush", s*(spread+.31),y-.235,depth+.14, .15,.082,.073, rgb(255,144,174))
			end
		end
	end

	if shape == "Pip" then
		oval("Body",0,.95,0, 1.05,.98,1,base)
		oval("Belly",0,.42,-.55, .55,.32,.36,white)
		for _,s in {-1,1} do
			oval("Wing",s, .85,.05, .22,.32,.45,base,-s*.6,.3)
			oval("Foot",s*.35,.05,-.3, .22,.1,.3,peach)
		end
		face(1.05,.38,-.88,1)
		oval("Beak",0,.84,-1.02, .14,.115,.175,peach)
		oval("Beanie",.05,1.78,0, .78,.42,.78,accent or rgb(80,150,255),-.12)
		oval("Cuff",.02,1.61,0, .90,.165,.90, white,-.12)
		if tier ~= 2 then oval("Pom",.22,2.25,0, .24,.24,.24,white) end
	elseif shape == "Tuck" then
		oval("Body",0,.95,.05, 1,1.05,.95,base)
		oval("Belly",0,.85,-.35, .82,.88,.7,white)
		for _,s in {-1,1} do
			oval("Flipper",s*.98,.65,0, .2,.55,.42,base,s*.5)
			oval("Foot",s*.32,.05,-.35, .24,.1,.34,peach)
			oval("Earmuff",s*.98,1.35,.1, .25,.26,.26,accent or rgb(255,120,170))
		end
		oval("Band",0,1.1,.105, 1.06,1,.09,white)
		oval("Tail",0,.25,.81, .3,.15,.23,base)
		face(1.12,.36,-.98,1)
		oval("Beak",0,.92,-1.11, .09,.08,.14,peach)
	elseif shape == "Bramble" then
		local brown = rgb(153,101,71)
		oval("Body",0,1.25,0, 1,.9,.92,base)
		oval("Belly",0,.45,.08, .66,.55,.62,base)
		oval("Muzzle",0,.96,-.72, .42,.26,.3,white)
		oval("Nose",0,1.06,-1, .13,.11,.1,rgb(240,40,60))
		if detail then oval("Glint",.035,1.099,-1.09, .032,.032,.032,white) end
		for _,s in {-1,1} do
			oval("Ear",s*.95,1.45,.05, .4,.18,.14,base,s*.45)
			if detail then oval("Velvet",s*.95,1.45,-.03, .28,.1,.08,rgb(255,130,170),s*.45) end
			oval("Antler",s*.38,2.25,.05, .086,.43,.086,brown,-s*.3)
			oval("Branch",s*.62,2.38,.05, .062,.24,.067,brown,-s*1.0)
			if not simple then oval("Tine",s*.36,2.55,.05,.052,.18,.055,brown,s*.24) end
			oval("Hoof",s*.3,.08,-.38, .18,.12,.22,brown)
		end
		face(1.32,.38,-.81,1)
		oval("Collar",0,.62,.03, .70,.10,.67,accent or rgb(201,32,54))
		oval("Bell",0,.56,-.66, .2,.2,.2,GOLD)
		if detail then oval("BellHole",0,.5,-.85, .045,.045,.045,ink) end
		oval("Tail",0,.55,.7, .22,.2,.2,white)
	elseif shape == "Sleet" then
		local dark = accent or rgb(90,45,35)
		oval("Body",0,1.22,0, 1.08,.88,.95,base)
		oval("Belly",0,.45,.08, .66,.55,.6,base)
		oval("Chest",0,.45,-.45, .45,.38,.25,dark)
		oval("Strap",0,1.72,0, .95,.078,.83,dark)
		for _,s in {-1,1} do
			oval("Cheek",s*.5,1,-.65, .38,.25,.22,white)
			if detail then oval("Brow",s*.42,1.52,-.8, .17,.071,.07,white,-s*.12) end
			oval("Ear",s*.68,1.95,0, .23,.38,.215,base,-s*.45)
			oval("EarTip",s*.73,2.09,-.1, .12,.22,.13,dark,-s*.45)
			oval("Foot",s*.32,.08,-.4, .2,.13,.24,dark)
			oval("Rim",s*.31,1.78,-.71, .22,.22,.095,GOLD,0,.28)
			oval("Lens",s*.31,1.8,-.795, .17,.17,.056,rgb(109,221,255),0,.28)
			if detail then oval("Glint",s*.31+.045,1.86,-.84, .038,.058,.014,white,-.4) end
		end
		face(1.15,.4,-.86,1)
		oval("Nose",0,.91,-.96, .097,.071,.069,ink)
		for i,v in {{.55,.3,.5},{.95,.5,.65},{1.22,.85,.70},{1.3,1.22,.62},{1.2,1.55,.5}} do
			oval("RingedTail",v[1],v[2],v[3], .32,.32,.32,if i%2==1 then base else dark)
		end
	elseif shape == "Lumi" then
		local deep = accent or rgb(120,90,220)
		oval("Body",0,.98,0, 1.02,1.05,.92,base)
		oval("Belly",0,.55,-.62, .55,.45,.25,white)
		for _,s in {-1,1} do
			oval("Mask",s*.38,1.2,-.6, .45,.45,.25,white)
			oval("Tuft",s*.6,1.98,0, .14,.31,.14,base,-s*.5)
			oval("Wing",s*1.02,.9,.1, .24,.72,.55,deep,-s*.25,.2)
			oval("Aurora",s*1.12,.4,-.14,.077,.155,.14,rgb(120,255,220))
			oval("Foot",s*.3,.06,-.35,.18,.1,.26,GOLD)
		end
		if detail then
			for i=-1,1 do oval("Mark",i*.2,.60-math.abs(i)*.05,-.86, .051,.051,.051,deep) end
		end
		face(1.22,.38,-.86,1.05)
		oval("Beak",0,1,-1, .08,.076,.115,GOLD)
		if tier ~= 2 then
			local star = rgb(255,235,130)
			for i=0,4 do
				local a = i*math.pi*2/5
				oval("Star",math.sin(a)*.13,2.55+math.cos(a)*.13,0, .065,.16,.067,star,-a)
			end
		end
	elseif shape == "Flake" then
		local blue,red = rgb(120,195,255),accent or rgb(235,30,60)
		oval("Body",0,1.25,0,1.05,.92,.95,base)
		oval("Belly",0,.45,.05, .68,.55,.62,base)
		for _,s in {-1,1} do
			oval("Cheek",s*.92,1,-.15, .28,.22,.24,base,-s*.5)
			oval("Ear",s*.6,2.08,.05, .265,.59,.25,base,-s*.42,-.21)
			oval("Ice",s*.62,2.12,-.105, .143,.38,.14,blue,-s*.42,-.21)
			oval("Paw",s*.32,.08,-.42, .2,.13,.24,base)
		end
		face(1.22,.4,-.88,1)
		oval("Nose",0,.98,-.95, .09,.065,.06,ink)
		for _,v in {{.55,.35,.45,.34},{.95,.55,.55,.38},{1.2,.9,.55,.36},{1.25,1.25,.45,.3}} do
			oval("Tail",v[1],v[2],v[3], v[4],v[4],v[4],base)
		end
		oval("Tip",1.22,1.55,.4,.24,.28,.24,blue)
		oval("Scarf",0,.68,.02,.94,.195,.895,red)
		oval("ScarfEnd",.42,.38,-.72, .165,.39,.10,red,.32)
		if tier ~= 2 then
			local gem = oval("Gem",0,2.69,0,.142,.142,.142,rgb(140,220,255),math.pi/4)
			gem.Shape = Enum.PartType.Block
			if detail then oval("Glint",.055,2.75,-.15,.036,.051,.022,white) end
		end
	end

	if look[7] then addExtras(oval, look, shape, silhouette, simple) end
	if not silhouette and tier == 2 then
		local top = look[4]
		oval("Crown",0,top,0, .37,.12,.35,GOLD)
		for i=-1,1 do
			oval("CrownPoint",i*.225,top+.135,-.1,.095,.21-math.abs(i)*.034,.088,rgb(255,225,90),-i*.24)
		end
		oval("Gem",0,top+.05,-.32,.073,.085,.048,rgb(235,42,98))
	elseif not silhouette and tier == 3 then
		local count = if simple then 6 else 10
		for i=1,count do
			local a = i/count*math.pi*2
			oval("Halo",math.cos(a)*.44,height(id,tier)-.1,math.sin(a)*.44,
				.062,.047,1.6/count,Color3.fromHSV(i/count,.41,1),0,0,-a)
		end
	end
	if mutation and not silhouette then addMutation(oval, look, mutation, simple) end
	model.WorldPivot = CFrame.identity
	return model
end

function Models.display(id)
	return create(id, false, 1, true)
end


-- Rarity flair for companions in the world: a soft light from Epic up, sparkles from Legendary
-- up and on every Golden/Rainbow, and a level label for your team and rare guests.
local RARITY = Config.RarityColors
local RANK = {}
for i, name in Config.Rarities do RANK[name] = i end
Models.rarityColor = RARITY
local MUTATION = {}
for _, m in Config.Mutations do MUTATION[m.Id] = m end
local function decorate(model: Model, id: string, tier: number, own: boolean, low: boolean, mutation: string?)
	local buddy = catalog[id]
	local body = model:FindFirstChild("Body") :: BasePart
	local rank = RANK[buddy.Rarity] or 1
	local mut = MUTATION[mutation or ""]
	local glow = if mut then mut.Color elseif tier == 2 then GOLD elseif tier == 3 then rgb(255,255,255) else RARITY[buddy.Rarity]
	if own and not low and (rank >= 4 or tier > 1 or mut) then
		local light = Instance.new("PointLight")
		light.Color = glow
		light.Range = 7 + rank
		light.Brightness = if tier > 1 then 1.6 else 1
		light.Shadows = false
		light.Parent = body
	end
	if own and not low and (rank >= 5 or tier > 1 or (mut and mut.Id == "Aurora")) then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = if mut and mut.Color2 then ColorSequence.new(mut.Color, mut.Color2) elseif tier == 3 then ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255,120,140)), ColorSequenceKeypoint.new(.5, rgb(140,255,190)), ColorSequenceKeypoint.new(1, rgb(150,150,255)),
		}) else ColorSequence.new(glow)
		sparkle.LightEmission = 1
		sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0,.35), NumberSequenceKeypoint.new(1,0) })
		sparkle.Transparency = NumberSequence.new(.1, 1)
		sparkle.Lifetime = NumberRange.new(.6, 1)
		sparkle.Rate = 7
		sparkle.Speed = NumberRange.new(.6, 1.4)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.LockedToPart = false
		sparkle.Parent = body
	end
	if own or tier > 1 or rank >= 5 or mut then
		local tag = Instance.new("BillboardGui")
		tag.Name = "BuddyTag"
		tag.Size = UDim2.fromOffset(110, 22)
		tag.StudsOffsetWorldSpace = Vector3.new(0, (height(id,tier)-1)*SCALE + .48, 0)
		tag.MaxDistance = 35
		tag.LightInfluence = 0
		tag.Adornee = body
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1)
		text.Font = Enum.Font.FredokaOne
		text.TextScaled = true
		local title = (if mut then mut.Name .. " " else "") .. (if tier == 3 then "Rainbow " elseif tier == 2 then "Golden " else "") .. buddy.Name
		text.TextColor3 = if mut then mut.Color elseif tier == 2 then rgb(255,225,90) elseif tier == 3 then rgb(255,255,255) else RARITY[buddy.Rarity]
		local st = Instance.new("UIStroke")
		st.Thickness = 1.5
		st.Color = ink
		st.Parent = text
		text.Parent = tag
		tag.Parent = body
		return { label = text, title = title }
	end
	return nil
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
-- "Pip=Molten,Lumi=Aurora" -> { Pip = "Molten", Lumi = "Aurora" }
local function parseMutations(s: string?): { [string]: string }
	local out = {}
	for _, pair in string.split(s or "", ",") do
		local id, m = string.match(pair, "^(%w+)=(%w+)$")
		if id and MUTATION[m] then
			out[id] = m
		end
	end
	return out
end
Models.myTier = function(id: string): number
	return parseTiers(Players.LocalPlayer:GetAttribute("BuddyTiers"))[id] or 1
end

-- Bring the top of the hat, star or halo inside the portrait, including at card scale.
local rainbowViews: {any} = {}
local rainbowConn: RBXScriptConnection? = nil
function Models.portrait(parent, id, pos, size, hidden, tier, mutation)
	local view = Instance.new("ViewportFrame")
	view.Name = id
	view.BackgroundTransparency = 1
	view.Ambient = rgb(181,195,224)
	view.LightDirection = Vector3.new(-.55,-1,.8)
	view.LightColor = white
	view.Position, view.Size = pos,size
	view.ZIndex = 2
	local camera = Instance.new("Camera")
	local top = height(id, tier)
	local shape = (looks[id] and looks[id][5]) or id
	local target = Vector3.new(if shape=="Sleet" or shape=="Flake" then .08 else 0, (top*.5-1)*SCALE, 0)
	camera.FieldOfView = math.max(26, math.deg(2*math.atan((top+.38)*SCALE*.5/5)))
	camera.CFrame = CFrame.lookAt(target+Vector3.new(.90,.62,-4.92), target)
	camera.Parent = view
	view.CurrentCamera = camera
	local model = create(id,hidden,tier,false,mutation)
	model.Parent = view
	view.Parent = parent
	if (tier == 3 or mutation == "Prismatic") and not hidden then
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
					if not r.view:IsDescendantOf(game) then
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

-- Reconcile teams and level labels separately from motion. Keep a small, cached
-- list of models and tinted parts for each team. Hide companions in the arena
-- to keep throw sightlines and opponents' shield bars clear.
function Models.init()
	local teams = {}
	local function clear(owner)
		local team = teams[owner]
		if not team then return end
		for _,m in team.models do m:Destroy() end
		teams[owner] = nil
	end
	Players.PlayerRemoving:Connect(clear)
	local function reconcile()
		local camera = workspace.CurrentCamera
		if not camera then return end
		local low = Effects.quality < 1
		for _,owner in Players:GetPlayers() do
			local own = owner == Players.LocalPlayer
			local root = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
			local ids = owner:GetAttribute("EquippedBuddies") or ""
			local team = teams[owner]
			if not root or ids == "" or owner:GetAttribute("Fight") or (not own and
				(low or (root.Position-camera.CFrame.Position).Magnitude > (if team then 78 else 66))) then
				clear(owner)
				continue
			end
			local tierText = (owner:GetAttribute("BuddyTiers") or "") .. "/" .. (owner:GetAttribute("BuddyMutations") or "")
			local levelText = owner:GetAttribute("BuddyLevels") or ""
			if not team or team.root ~= root or team.ids ~= ids or team.tiers ~= tierText or team.low ~= low then
				clear(owner)
				local models, rainbow, labels = {}, {}, {}
				local tiers = parseTiers(owner:GetAttribute("BuddyTiers"))
				local mutations = parseMutations(owner:GetAttribute("BuddyMutations"))
				for _,id in string.split(ids,",") do
					if catalog[id] and #models < Config.BuddySlots then
						local tier = tiers[id] or 1
						local m = create(id,false,tier,low or not own,mutations[id])
						labels[id] = decorate(m,id,tier,own,low,mutations[id])
						if tier == 3 or mutations[id] == "Prismatic" then
							for _,p in m:GetChildren() do
								if p:GetAttribute("Tint") then table.insert(rainbow,p) end
							end
						end
						m:PivotTo(root.CFrame * CFrame.new(2,-.5,3))
						m.Parent = workspace
						table.insert(models,m)
					end
				end
				team = {root=root,models=models,ids=ids,tiers=tierText,rainbow=rainbow,labels=labels,low=low}
				teams[owner] = team
			end
			if team.levels ~= levelText then
				local levels = parseTiers(levelText)
				for id,tag in team.labels do
					tag.label.Text = tag.title .. " · Lv " .. (levels[id] or 1)
				end
				team.levels = levelText
			end
		end
	end
	local scan,elapsed,colorTime = 1,0,0
	RunService.Heartbeat:Connect(function(dt)
		scan += dt
		elapsed += dt
		colorTime += dt
		if scan >= .3 then
			scan = 0
			reconcile()
		end
		if elapsed < (if Effects.quality < 1 then 1/20 else 1/40) then return end
		local t = os.clock()
		local alpha = 1-math.exp(-11*elapsed)
		local tint = colorTime >= .10
		if tint then colorTime = 0 end
		elapsed = 0
		for _,team in teams do
			local root = team.root
			if not root.Parent then continue end
			if tint then
				for i,p in team.rainbow do
					p.Color = rainbowAt(t,(i-1)*.17)
				end
			end
			local pace = math.clamp(root.AssemblyLinearVelocity.Magnitude/16,0,1)
			for slot,m in team.models do
				local x = if slot == 1 then -2.55 elseif slot == 2 then 2.55 else 0
				local wave = t*2.7 + slot*1.8
				local bob = .15*math.sin(wave) + pace*.24*math.abs(math.sin(t*6+slot))
				local tilt = if team.low then 0 else .082*math.sin(wave+.5)
				local look = (1-pace)*.18*math.sin(wave*.48)
				local goal = root.CFrame * CFrame.new(x,-.38+bob,if slot == 3 then 4.2 else 2.4)
					* CFrame.Angles(tilt*.42,math.pi+x*.085+look,tilt)
				local old = m:GetPivot()
				m:PivotTo(if (old.Position-goal.Position).Magnitude > 15 then goal else old:Lerp(goal,alpha))
			end
		end
	end)
end

return Models
