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

local function create(id: string, silhouette: boolean)
	local model = Instance.new("Model")
	model.Name = "Buddy_" .. id
	local color = catalog[id].Color
	local function oval(name, x,y,z, w,h,d, tint, tilt)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = Vector3.one
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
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
	model.WorldPivot = CFrame.identity
	return model
end

function Models.portrait(parent, id, pos, size, hidden)
	local view = Instance.new("ViewportFrame")
	view.Name = id
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(188,203,224)
	view.LightDirection = Vector3.new(-.65,-1,.7)
	view.LightColor = white
	view.Position, view.Size = pos,size
	view.ZIndex = 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = 31
	camera.CFrame = CFrame.lookAt(Vector3.new(1.25,.8,-4.85), Vector3.new(0,.2,0))
	camera.Parent = view
	view.CurrentCamera = camera
	create(id,hidden).Parent = view
	view.Parent = parent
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
			if not root or ids == "" or (owner ~= Players.LocalPlayer and
				(Effects.quality < 1 or (root.Position-workspace.CurrentCamera.CFrame.Position).Magnitude > 90)) then
				clear(owner)
				continue
			end
			local team = teams[owner]
			if not team or team.root ~= root or team.ids ~= ids then
				clear(owner)
				local models = {}
				for _,id in string.split(ids,",") do
					if catalog[id] and #models < Config.BuddySlots then
						local m = create(id,false)
						m:PivotTo(root.CFrame * CFrame.new(2,-.5,3))
						m.Parent = workspace
						table.insert(models,m)
					end
				end
				teams[owner] = {root=root,models=models,ids=ids}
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
