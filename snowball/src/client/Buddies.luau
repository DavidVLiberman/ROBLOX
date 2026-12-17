--!nonstrict
local Config = require(game.ReplicatedStorage.Shared.Config)
local Formulas = require(game.ReplicatedStorage.Shared.Formulas)
local Tween = game:GetService("TweenService")
local Effects = require(script.Parent.Effects)
local Models = require(script.Parent.BuddyModels)
local Buddies = {}
local colors = {
	Common = Color3.fromRGB(189,207,237), Uncommon = Color3.fromRGB(126,244,183),
	Rare = Color3.fromRGB(122,213,255), Epic = Color3.fromRGB(212,169,255),
	Legendary = Color3.fromRGB(255,210,91), Mythic = Color3.fromRGB(255,138,175),
}

function Buddies.init(ui)
	Models.init()
	local new, label, button = ui.new, ui.label, ui.button
	local C, corner, stroke = ui.colors, ui.corner, ui.stroke
	local px = UDim2.fromOffset
	local refs, pending, overlay
	local function text(parent,x,y,w,h,value,color)
		return label({Parent=parent,Position=px(x,y),Size=px(w,h),Text=value,TextColor3=color or C.text,ZIndex=3})
	end
	local function reveal(buddy, previousCount)
		local layer = new("TextButton",{Parent=ui.gui,Name="HatchReveal",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1.6,1.6), -- oversized like WindowDim so it also covers the top-bar inset
			Text="",BackgroundColor3=C.dark,BackgroundTransparency=.17,AutoButtonColor=false,ZIndex=45})
		overlay = layer
		local center = new("Frame",{Parent=layer,BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),
			Position=UDim2.fromScale(.5,.5), Size=px(420,358)})
		local prompt = text(center,80,313,260,30,"Tap to reveal",C.sub)
		local globe = new("Frame",{Parent=center,BackgroundTransparency=1,Size=px(200,200),Position=px(110,78)})
		local lid = new("Frame",{Parent=globe,Size=px(192,192),Position=px(4,0),BackgroundColor3=C.ice},
			{corner(100),stroke(C.text,4),ui.gradient(C.text, C.nav)})
		new("Frame",{Parent=lid,Size=px(42,21),Position=px(36,27),Rotation=-30,BackgroundColor3=C.text},{corner(25)})
		require(script.Parent.Icons).draw(new("Frame",{Parent=lid,Position=px(40,41),Size=px(112,112),BackgroundTransparency=1,ZIndex=3}),"snow",3)
		local base = new("Frame",{Parent=globe,Size=px(150,34),Position=px(25,164),BackgroundColor3=C.gold,ZIndex=3},
			{corner(12),stroke(),ui.gradient(C.text,C.orange)})
		local shown = false
		local function show()
			if overlay ~= layer or shown then return end
			shown = true
			globe:Destroy()
			Effects.sound("Gift")
			local tint = colors[buddy.Rarity]
			local discovery = if previousCount == 0 then "NEW!" else "DUPLICATE"
			text(center,10,0,400,40,discovery .. "  •  " .. buddy.Rarity:upper(),tint)
			Models.portrait(center,buddy.Id,px(96,35),px(228,218),false)
			text(center,0,247,420,57, buddy.Name, buddy.Color)
			prompt.Text = if previousCount == 0 then "Added to your index!" else "Now owned  x" .. (previousCount + 1)
			prompt.Position = px(30,306)
			prompt.Size = px(360,24)
			text(center,80,335,260,22,"Tap to continue",C.sub)
		end
		layer.Activated:Connect(function()
			if not shown then show(); return end
			overlay = nil
			layer:Destroy()
		end)
		if Effects.quality < 1 then show(); return end
		globe.Rotation = -10
		local rock = Tween:Create(globe,TweenInfo.new(.13,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,1,true),{Rotation=10})
		rock:Play()
		task.delay(.54,function()
			if shown or overlay ~= layer then return end
			Effects.sound("Pop")
			Tween:Create(lid,TweenInfo.new(.2),{Position=px(4,-155),BackgroundTransparency=1}):Play()
			Tween:Create(base,TweenInfo.new(.2),{Position=px(25,298),BackgroundTransparency=1}):Play()
			task.delay(.2,show)
		end)
	end

	local function request(action,id)
		if pending or overlay then return end
		-- A replication update may arrive before InvokeServer returns.
		local previous = nil
		if action == "hatch" then
			local state = ui.state()
			if not state or not state.Buddies then return end
			previous = table.clone(state.Buddies.Owned)
		end
		pending = true
		local success,ok,response = pcall(ui.action.InvokeServer,ui.action,action,id)
		pending = false
		if not success or not ok then
			ui.toast(if success then response or "Try again" else "Connection hiccup, try again","warn")
		elseif action == "craftBuddy" then
			local buddy
			for _,b in Config.Buddies do if b.Id == id then buddy = b end end
			Effects.sound("Fanfare")
			ui.toast(tostring(response) .. " " .. (buddy and buddy.Name or "Buddy") .. "! Battle stats boosted", "good")
		elseif action == "hatch" then
			for _,buddy in Config.Buddies do
				if buddy.Id == response then
					reveal(buddy, previous[response] or 0)
					break
				end
			end
		else
			Effects.sound("Upgrade")
		end
	end

	function Buddies.render()
		ui.clear()
		local body = ui.content
		refs = {cards={},slots={}}
		local band = new("Frame",{Parent=body,Name="Team",BackgroundColor3=C.dark,Size=px(570,150),
			Position=px(4,3)},{corner(14)})
		for slot=1,Config.BuddySlots do
			local frame = new("Frame",{Parent=band,Name="Slot"..slot,Size=px(69,63),
				Position=px(11+(slot-1)*81,9),BackgroundColor3=C.panel},{corner(13),stroke(C.ice,2)})
			local empty = text(frame,5,18,59,24,"#"..slot,C.sub)
			refs.slots[slot] = {frame=frame,empty=empty}
		end
		refs.team = text(band,253,4,306,23,"",C.gold)
		refs.income = text(band,253,30,306,20,"",C.ice)
		refs.bonus = text(band,253,53,306,21,"")
		button({Parent=band,Name="BestSnow",Position=px(10,83),Size=px(110,60),Text="Best snow"},C.ice,function()
			request("bestTeam","Snow")
		end)
		button({Parent=band,Name="BestCoins",Position=px(128,83),Size=px(110,60),Text="Best coins"},C.gold,function()
			request("bestTeam","Coins")
		end)
		button({Parent=band,Name="BestBattle",Position=px(246,83),Size=px(114,60),Text="Best battle"},C.purple,function()
			request("bestTeam","Battle")
		end)
		refs.hatch = button({Parent=band,Name="Globe",Position=px(368,83),Size=px(192,60),Text="Loading"},C.ice,function()
			local b = ui.state() and ui.state().Buddies
			if b and b.Ready > 0 then request("hatch") else
				ui.toast("Smash props to earn free snow globes!", "event")
			end
		end)
		text(body,4,159,570,25,"Team XP   +1 per smash   ·   +2 for selling at least half a ball",C.ice)
		for i,buddy in Config.Buddies do
			local tint = colors[buddy.Rarity]
			local card = new("Frame",{Parent=body,Name=buddy.Id,BackgroundColor3=C.text,
				Position=px(4+(i-1)%3*193,192+math.floor((i-1)/3)*293),Size=px(184,282)},
				{corner(13),stroke(C.dark,2),ui.gradient(tint,C.panel2)})
			local spec = {card=card}
			text(card,78,4,101,24,buddy.Name)
			text(card,71,30,111,19,buddy.Rarity .. " " .. buddy.Chance .. "%",tint)
			-- Stat lines span the card's full width (they were too small to read on phones).
			text(card,6,93,172,20,"Snow +" .. buddy.Snow .. "%  Coins +" .. buddy.Coins .. "%")
			spec.battle = text(card,6,115,172,20,"",Color3.fromRGB(255,190,150))
			spec.amount = text(card,2,60,72,21,"",C.gold)
			spec.level = text(card,6,137,172,22,"",C.text)
			local track = new("Frame",{Parent=card,Position=px(9,162),Size=px(166,8),BackgroundColor3=C.dark,BorderSizePixel=0},{corner(4)})
			spec.fill = new("Frame",{Parent=track,Size=UDim2.fromScale(0,1),BackgroundColor3=C.ice,BorderSizePixel=0},{corner(4)})
			spec.craft = button({Parent=card,Name="Craft_"..buddy.Id,Position=px(7,231),Size=px(170,45),Text=""},C.cant,function()
				local b = ui.state() and ui.state().Buddies
				if not b then return end
				local tier = (b.Tier and b.Tier[buddy.Id]) or 1
				local nextTier = Config.BuddyTiers[tier+1]
				if not nextTier then
					ui.toast(buddy.Name .. " is already Rainbow!", "event")
				elseif ((b.Owned[buddy.Id] or 0) - 1) < nextTier.Cost then
					ui.toast("Feed " .. nextTier.Cost .. " spare " .. buddy.Name .. "s to make it " .. nextTier.Name .. " (x" .. nextTier.Mult .. " Power and Speed)", "event")
				else
					request("craftBuddy",buddy.Id)
				end
			end)
			spec.face = button({Parent=card,Name="Equip_"..buddy.Id,Position=px(7,176),Size=px(170,50),Text="Locked"},
				C.cant,function()
					local b = ui.state() and ui.state().Buddies
					if not b or not b.Owned[buddy.Id] then
						ui.toast("Hatch a snow globe to find "..buddy.Name.."!", "event")
						return
					end
					request(if table.find(b.Equipped,buddy.Id) then "unequipBuddy" else "equipBuddy",buddy.Id)
				end)
			refs.cards[i] = spec
		end
		Buddies.refresh()
	end
	function Buddies.refresh()
		local b = ui.state() and ui.state().Buddies
		if not refs or not refs.team.Parent or not b then return end
		-- Keep all three slot frames stable and only rebuild changed portraits.
		for slot,ref in refs.slots do
			local id = b.Equipped[slot]
			local key = if id then id .. "/" .. ((b.Tier and b.Tier[id]) or 1) else nil
			if ref.key ~= key then
				ref.key = key
				if ref.portrait then
					ref.portrait:Destroy()
					ref.portrait = nil
				end
				ref.id = id
				ref.empty.Visible = id == nil
				ref.frame.BackgroundColor3 = if id then C.panel2 else C.panel
				if id then
					ref.portrait = Models.portrait(ref.frame,id,px(1,0),px(67,63),false,(b.Tier and b.Tier[id]) or 1)
				end
			end
		end
		local count = 0
		for i,buddy in Config.Buddies do
			local slot = table.find(b.Equipped,buddy.Id)
			local owned = b.Owned[buddy.Id] or 0
			local card = refs.cards[i]
			if owned > 0 then count += 1 end
			local tier = (b.Tier and b.Tier[buddy.Id]) or 1
			if card.owned ~= owned or card.tier ~= tier then
				if card.portrait then card.portrait:Destroy() end
				card.portrait = Models.portrait(card.card,buddy.Id,px(0,-3),px(80,76),owned == 0,tier)
				card.amount.Text = if owned > 0 then "x"..owned else ""
				card.owned = owned
				card.tier = tier
			end
			local xp = (b.XP and b.XP[buddy.Id]) or 0
			local level = Formulas.buddyLevel(xp)
			local threshold = Config.BuddyXP[level+1]
			local start = Config.BuddyXP[level]
			card.level.Text = if owned == 0 then "Hatch to train" elseif threshold
				then "Lv "..level.."   "..(xp-start).."/"..(threshold-start).." XP"
				else "Lv "..level.."   MAX"
			card.fill.Size = UDim2.fromScale(if owned == 0 then 0 elseif threshold then (xp-start)/(threshold-start) else 1,1)
			card.fill.BackgroundColor3 = if threshold then C.ice else C.gold
			card.battle.Text = "Power +" .. Formulas.buddyStat(buddy,"Battle",tier,level) .. "%  Speed +" .. Formulas.buddyStat(buddy,"Speed",tier,level)
			local nextTier = Config.BuddyTiers[tier+1]
			local spare = math.max(0, owned - 1)
			if not nextTier then
				card.craft.Text = "RAINBOW"
				ui.color(card.craft, Color3.fromRGB(255,120,200))
			else
				card.craft.Text = (if tier == 1 then "Golden " else "Rainbow ") .. math.min(spare, nextTier.Cost) .. "/" .. nextTier.Cost
				ui.color(card.craft, if spare >= nextTier.Cost then C.gold else C.cant)
			end
			card.craft.Parent.Visible = owned > 0
			card.face.Text = if slot then "Remove  #"..slot elseif owned > 0 then "Equip" else "Locked"
			ui.color(card.face,if slot then C.orange elseif owned > 0 then C.buy else C.cant)
		end
		refs.team.Text = "Index "..count.."/"..#Config.Buddies.."   Team "..#b.Equipped.."/"..Config.BuddySlots
		refs.income.Text = "Snow +"..b.Snow.."%   Coins +"..b.Coins.."%"
		refs.bonus.Text = "Power +"..b.Battle.."%   Speed +"..b.Speed
		local luckRow = Config.WorldEvents[game:GetService("ReplicatedStorage"):GetAttribute("WorldEvent") or ""]
		refs.hatch.Text = if b.Ready > 0 and luckRow and luckRow.Luck then "Hatch x"..b.Ready.." · "..luckRow.Luck.."x luck" elseif b.Ready > 0 then "Hatch globe  x"..b.Ready else "Globe in "..b.Remaining..(if b.Remaining==1 then " smash" else " smashes")
		ui.color(refs.hatch,if b.Ready > 0 then C.buy else C.nav)
	end
end
return Buddies
