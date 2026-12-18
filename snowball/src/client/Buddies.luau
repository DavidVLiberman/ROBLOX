--!nonstrict
-- The Snow Buddies window: an egg shop (odds shown for every egg), the Egg Cart (restocks every 5
-- minutes, the same in every server) and your Buddies. Hatching and buying only ask the server;
-- the server checks the unlock, charges coins and rolls the Buddy and its mutation.
local Config = require(game.ReplicatedStorage.Shared.Config)
local Formulas = require(game.ReplicatedStorage.Shared.Formulas)
local Format = require(game.ReplicatedStorage.Shared.Format)
local Tween = game:GetService("TweenService")
local Effects = require(script.Parent.Effects)
local Models = require(script.Parent.BuddyModels)
local Icons = require(script.Parent.Icons)
local Buddies = {}
local colors = Config.RarityColors
local catalog = {}
for _, b in Config.Buddies do catalog[b.Id] = b end
local RANK = {}
for i, name in Config.Rarities do RANK[name] = i end
local tab = "Eggs"

local function luckRow()
	local row = Config.WorldEvents[game:GetService("ReplicatedStorage"):GetAttribute("WorldEvent") or ""]
	return if row and row.Luck and row.Luck ~= 1 then row else nil
end
local RS = game:GetService("ReplicatedStorage")
local MUTATION = {}
for _, m in Config.Mutations do MUTATION[m.Id] = m end
-- What can make a mutation right now. The server rolls; this only shows the same odds.
local function activeEvents()
	local now = workspace:GetServerTimeNow()
	local active = { Blizzard = (RS:GetAttribute("BlizzardEnd") or 0) > now }
	local world = RS:GetAttribute("WorldEvent") or ""
	if world ~= "" and (RS:GetAttribute("WorldEventEnd") or 0) > now then active[world] = true end
	return active
end
local function worldLuck()
	local row = luckRow()
	return if row then row.Luck else 1
end
-- The event mutation running now (Molten during Lava Snow...), for "Hatch now" hints.
local function eventMutation(active)
	for i = #Config.Mutations, 1, -1 do
		local m = Config.Mutations[i]
		if m.When ~= "Always" and active[m.When] then return m end
	end
	return nil
end
local function mutationText(odds)
	local parts = {}
	for _, o in odds do
		table.insert(parts, MUTATION[o.Id].Name .. " " .. Formulas.oddsText(o.Chance, 1))
	end
	return "Mutations: " .. table.concat(parts, "  ·  ")
end
-- The Egg Cart right now: the UTC restock, or this server's admin restock (/cart restock).
local function currentCart()
	local forced = nil
	local seed = RS:GetAttribute("CartSeed") or 0
	if seed > 0 then
		forced = { Seed = seed, Start = RS:GetAttribute("CartStart") or 0, End = RS:GetAttribute("CartEnd") or 0 }
	end
	local now = workspace:GetServerTimeNow()
	local slot = Formulas.cartSlot(now, forced)
	return slot, Formulas.cartAt(slot.Seed), now
end
local function bought(b, slot, offer)
	local cart = b.Cart
	return if cart and cart.Slot == slot.Key and type(cart.Bought) == "table" then (cart.Bought[tostring(offer.Index)] or 0) else 0
end

function Buddies.init(ui)
	Models.init()
	local new, label, button = ui.new, ui.label, ui.button
	local C, corner, stroke = ui.colors, ui.corner, ui.stroke
	local px = UDim2.fromOffset
	local refs, pending, overlay
	local function text(parent,x,y,w,h,value,color)
		return label({Parent=parent,Position=px(x,y),Size=px(w,h),Text=value,TextColor3=color or C.text,ZIndex=3})
	end
	-- A drawn egg: a tall rounded shell with spots and a shine (no images, no emojis).
	local function drawEgg(parent, egg, pos, size, z)
		z = z or 3
		local secret = egg.Id == "Secret"
		local shell = new("Frame",{Parent=parent,Name="Egg",Position=pos,Size=size,BackgroundColor3=egg.Color,ZIndex=z},
			{new("UICorner",{CornerRadius=UDim.new(.5,0)}),stroke(if secret then colors.Secret else C.dark,3),
			ui.gradient(egg.Color:Lerp(Color3.new(1,1,1),.45),egg.Color)})
		local spot = if secret then colors.Secret else egg.Color:Lerp(Color3.new(1,1,1),.7)
		for _, v in {{.22,.46,.2},{.6,.3,.16},{.58,.66,.24},{.25,.76,.13}} do
			new("Frame",{Parent=shell,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(v[1],v[2]),
				Size=UDim2.fromScale(v[3],v[3]*size.X.Offset/math.max(1,size.Y.Offset)),BackgroundColor3=spot,ZIndex=z+1},
				{new("UICorner",{CornerRadius=UDim.new(.5,0)})})
		end
		new("Frame",{Parent=shell,Position=UDim2.fromScale(.2,.1),Size=UDim2.fromScale(.16,.2),Rotation=-20,
			BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.35,ZIndex=z+2},{new("UICorner",{CornerRadius=UDim.new(.5,0)})})
		return shell
	end

	-- results = { { buddy = row, prev = copies owned before, mutation = row?, kept = row? } }
	local function reveal(egg, results)
		local best, mutation = results[1].buddy, nil
		for _, r in results do
			if RANK[r.buddy.Rarity] > RANK[best.Rarity] then best = r.buddy end
			if r.mutation and (not mutation or Formulas.mutationRank[r.mutation.Id] > Formulas.mutationRank[mutation.Id]) then
				mutation = r.mutation
			end
		end
		local tint = if mutation then mutation.Color else colors[best.Rarity]
		local layer = new("TextButton",{Parent=ui.gui,Name="HatchReveal",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1.6,1.6), -- oversized like WindowDim so it also covers the top-bar inset
			Text="",BackgroundColor3=C.dark,BackgroundTransparency=.17,AutoButtonColor=false,ZIndex=45})
		overlay = layer
		local center = new("Frame",{Parent=layer,BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),
			Position=UDim2.fromScale(.5,.5), Size=px(560,380)})
		local prompt = text(center,140,330,280,30,"Tap to hatch",C.sub)
		local shell = drawEgg(center, egg, px(200,70), px(160,206), 46)
		local shown = false
		local function show()
			if overlay ~= layer or shown then return end
			shown = true
			shell:Destroy()
			Effects.sound(if RANK[best.Rarity] >= RANK.Mythic or mutation then "Fanfare" else "Gift")
			-- Rarity flash: the screen bursts in the best Buddy's rarity colour.
			local flash = new("Frame",{Parent=layer,Size=UDim2.fromScale(1,1),BackgroundColor3=tint,BackgroundTransparency=.15,ZIndex=46})
			Tween:Create(flash,TweenInfo.new(.6),{BackgroundTransparency=1}):Play()
			task.delay(.6,function() flash:Destroy() end)
			Effects.flash(tint,.5)
			local n = #results
			local w = if n == 1 then 300 else 182
			for i, r in results do
				local buddy = r.buddy
				local col = new("Frame",{Parent=center,BackgroundTransparency=1,Size=px(w,330),
					Position=px((560-n*w)/2+(i-1)*w,0),ZIndex=47})
				local c = colors[buddy.Rarity]
				text(col,4,0,w-8,if n == 1 then 34 else 28,(if r.prev == 0 then "NEW!  " else "") .. string.upper(buddy.Rarity),c)
				local size = if n == 1 then 230 else 160
				local mut = r.mutation
				Models.portrait(col,buddy.Id,px((w-size)/2,38),px(size,size),false,nil,mut and mut.Id)
				-- A mutation reads first, in its colour: "MOLTEN Sleet!"
				text(col,4,size+42,w-8,if n == 1 then 50 else 36,
					if mut then string.upper(mut.Name) .. " " .. buddy.Name .. "!" else buddy.Name,if mut then mut.Color else buddy.Color)
				text(col,4,size+(if n == 1 then 94 else 80),w-8,24,
					if mut and r.kept then "Keeps its " .. r.kept.Name .. " (the best one)"
					elseif mut then "x" .. mut.Mult .. " Snow and Coins!"
					elseif r.prev == 0 then "Added to your index!" else "Now owned  x" .. (r.prev + 1),if mut and not r.kept then mut.Color else C.sub)
			end
			prompt.Text = "Tap to continue"
			prompt.Position = px(140,346)
		end
		layer.Activated:Connect(function()
			if not shown then show(); return end
			overlay = nil
			layer:Destroy()
		end)
		if Effects.quality < 1 then show(); return end
		-- Shake harder and harder, then crack open.
		local holder = shell
		task.spawn(function()
			for i, a in {6,-6,9,-9,12,-12,16,-16,0} do
				if shown or overlay ~= layer then return end
				Tween:Create(holder,TweenInfo.new(.09,Enum.EasingStyle.Sine),{Rotation=a}):Play()
				if i % 3 == 0 then Effects.sound("Click") end
				task.wait(.09)
			end
			if shown or overlay ~= layer then return end
			Effects.sound("Pop")
			Tween:Create(holder,TweenInfo.new(.15),{Size=px(190,236),Position=px(185,55),BackgroundTransparency=.6}):Play()
			task.delay(.15,show)
		end)
	end

	local function zoneText(egg)
		local zone = Config.Zones[egg.Zone]
		return zone.Name .. (if zone.Rebirths then " (Rebirth " .. zone.Rebirths .. ")" else "")
	end

	-- Show what the server hatched. previous/previousMut = Owned and Mutation before the request
	-- (a state update may arrive before the reply).
	local function showResults(egg, response, mutated, previous, previousMut)
		local results = {}
		for i, id in response do
			local row = catalog[id]
			if row then
				local mut = MUTATION[if type(mutated) == "table" and type(mutated[i]) == "string" then mutated[i] else ""]
				local had = previousMut[id]
				local better = mut ~= nil and (not MUTATION[had or ""] or Formulas.mutationRank[mut.Id] > Formulas.mutationRank[had])
				table.insert(results, { buddy = row, prev = previous[id] or 0, mutation = mut,
					kept = if mut and not better then MUTATION[had] else nil })
				previous[id] = (previous[id] or 0) + 1
				if better then previousMut[id] = mut.Id end
			end
		end
		if #results == 0 then return end
		if ui.skip() then
			-- Skip hatch animation (Settings): a toast per Buddy instead of the reveal.
			for _, r in results do
				ui.toast((if r.prev == 0 then "NEW! " else "") .. (if r.mutation then string.upper(r.mutation.Name) .. " " else "")
					.. r.buddy.Name .. " · " .. r.buddy.Rarity .. (if r.prev > 0 then "  x" .. (r.prev + 1) else ""),
					if r.prev == 0 or r.mutation then "good" else nil)
			end
			Effects.sound("Gift")
		else
			reveal(egg, results)
		end
		if Buddies.refresh then Buddies.refresh() end
	end

	local function hatch(egg, count)
		if pending or overlay then return end
		local state = ui.state()
		if not state or not state.Buddies then return end
		local b = state.Buddies
		local free = math.min(count, (b.Eggs and b.Eggs[egg.Id]) or 0)
		local cost = (count - free) * egg.Price
		if count > 1 and (state.Rebirths or 0) < Config.EggMulti.Rebirths then
			ui.toast("Hatch x" .. count .. " unlocks at Rebirth " .. Config.EggMulti.Rebirths, "event")
			return
		elseif cost > 0 and not Formulas.eggUnlocked(egg, state.Zones) then
			ui.toast("Unlock " .. zoneText(egg) .. " to buy the " .. egg.Name, "event")
			return
		elseif cost > state.Coins then
			Effects.sound("Error")
			ui.toast("Need " .. Format.short(cost - state.Coins) .. " more coins!", "warn")
			return
		end
		local previous, previousMut = table.clone(b.Owned), table.clone(b.Mutation or {})
		pending = true
		local success, ok, response, mutated = pcall(ui.action.InvokeServer, ui.action, "hatch", { Egg = egg.Id, Count = count })
		pending = false
		if not success or not ok or type(response) ~= "table" then
			ui.toast(if success then (if type(response) == "string" then response else "Try again") else "Connection hiccup, try again", "warn")
			return
		end
		showResults(egg, response, mutated, previous, previousMut)
	end

	-- Buy one egg from the Egg Cart. The server checks the restock, the stock, the unlock and the
	-- coins again, charges and rolls; this only skips requests that can't work.
	local function buyOffer(slot, offer)
		if pending or overlay then return end
		local state = ui.state()
		if not state or not state.Buddies then return end
		local b = state.Buddies
		local egg = Formulas.egg(offer.Egg)
		if workspace:GetServerTimeNow() >= slot.End then
			ui.toast("The Egg Cart just restocked! Take a look at the new eggs.", "event")
			Buddies.render()
			return
		elseif not Formulas.eggUnlocked(egg, state.Zones) then
			ui.toast("Unlock " .. zoneText(egg) .. " to buy the " .. egg.Name, "event")
			return
		elseif offer.Stock - bought(b, slot, offer) <= 0 then
			ui.toast("Sold out! The cart restocks soon.", "warn")
			return
		elseif offer.Price > state.Coins then
			Effects.sound("Error")
			ui.toast("Need " .. Format.short(offer.Price - state.Coins) .. " more coins!", "warn")
			return
		end
		local previous, previousMut = table.clone(b.Owned), table.clone(b.Mutation or {})
		pending = true
		local success, ok, response, mutated = pcall(ui.action.InvokeServer, ui.action, "cartBuy", { Slot = slot.Key, Offer = offer.Index })
		pending = false
		if not success or not ok or type(response) ~= "table" then
			ui.toast(if success then (if type(response) == "string" then response else "Try again") else "Connection hiccup, try again", "warn")
			return
		end
		showResults(egg, response, mutated, previous, previousMut)
	end

	local function request(action,id)
		if pending or overlay then return end
		pending = true
		local success,ok,response = pcall(ui.action.InvokeServer,ui.action,action,id)
		pending = false
		if not success or not ok then
			ui.toast(if success then response or "Try again" else "Connection hiccup, try again","warn")
		elseif action == "craftBuddy" then
			local buddy = catalog[id]
			Effects.sound("Fanfare")
			ui.toast(tostring(response) .. " " .. (buddy and buddy.Name or "Buddy") .. "! Battle stats boosted", "good")
		else
			Effects.sound("Upgrade")
		end
	end

	local function found(b)
		local count = 0
		for _, buddy in Config.Buddies do
			if (b.Owned[buddy.Id] or 0) > 0 then count += 1 end
		end
		return count
	end

	-- Eggs tab ---------------------------------------------------------------------------------
	local CARD_H = 302
	local function renderEggs(body, top)
		refs.eggs = {}
		refs.eggHeader = text(body,4,top,570,26,"",C.gold)
		for i, egg in Config.Eggs do
			local y = top + 32 + (i-1)*(CARD_H+10)
			local card = new("Frame",{Parent=body,Name=egg.Id.."Egg",BackgroundColor3=C.panel2,Position=px(4,y),Size=px(570,CARD_H)},
				{corner(14),stroke(C.dark,2),ui.gradient(egg.Color:Lerp(C.panel2,.55),C.panel)})
			drawEgg(card, egg, px(14,12), px(86,110))
			text(card,112,8,206,32,egg.Name)
			Icons.draw(new("Frame",{Parent=card,Position=px(112,44),Size=px(26,26),BackgroundTransparency=1,ZIndex=3}),"coin",3)
			text(card,142,44,176,26,Format.short(egg.Price) .. " coins",C.gold).TextXAlignment = Enum.TextXAlignment.Left
			local spec = { egg = egg, odds = {} }
			spec.lock = text(card,112,74,206,22,"")
			spec.lock.TextXAlignment = Enum.TextXAlignment.Left
			spec.free = text(card,112,98,206,22,"",C.gold)
			spec.free.TextXAlignment = Enum.TextXAlignment.Left
			spec.one = button({Parent=card,Name="Hatch_"..egg.Id,Position=px(326,10),Size=px(234,56),Text="Hatch"},C.buy,function()
				hatch(egg,1)
			end)
			spec.three = button({Parent=card,Name="Hatch3_"..egg.Id,Position=px(326,70),Size=px(234,56),Text="Hatch x3"},C.buy,function()
				hatch(egg,Config.EggMulti.Count)
			end)
			-- Odds for every Buddy in this egg, as percentages that add up to 100%.
			spec.oddsTitle = text(card,14,130,546,22,"",C.sub)
			for j, buddy in Formulas.eggPool(egg.Id) do
				local col, row = (j-1)%2, math.floor((j-1)/2)
				local x, yy = 14 + col*276, 154 + row*23
				local name = text(card,x,yy,112,22,buddy.Name,colors[buddy.Rarity])
				name.TextXAlignment = Enum.TextXAlignment.Left
				local rarity = text(card,x+114,yy,86,22,buddy.Rarity,C.sub)
				rarity.TextXAlignment = Enum.TextXAlignment.Left
				local pct = text(card,x+200,yy,68,22,"")
				pct.TextXAlignment = Enum.TextXAlignment.Right
				spec.odds[j] = { buddy = buddy, name = name, pct = pct }
			end
			-- Mutation odds while they apply (Aurora always can), and the event hint.
			spec.mutOdds = text(card,14,250,546,22,"",C.sub)
			spec.mutHint = text(card,14,274,546,22,"",C.sub)
			refs.eggs[i] = spec
		end
	end
	local function refreshEggs(state)
		local b = state.Buddies
		local luck = luckRow()
		local active = activeEvents()
		local event = eventMutation(active)
		local mutOdds = mutationText(Formulas.mutationOdds(active, worldLuck()))
		local hint = if event then "Hatch now for a chance at " .. event.Name .. " Buddies!"
			else "Lava Snow, Rainbow Snow and blizzards bring rarer mutations"
		refs.eggHeader.Text = "Index " .. found(b) .. "/" .. #Config.Buddies .. " found"
			.. (if luck then "   ·   " .. luck.Name .. ": odds below include it" else "   ·   Odds shown for every egg")
		for _, spec in refs.eggs do
			local egg = spec.egg
			local unlocked = Formulas.eggUnlocked(egg, state.Zones)
			local free = (b.Eggs and b.Eggs[egg.Id]) or 0
			spec.lock.Text = if unlocked then "Unlocked" else "Unlock: " .. zoneText(egg)
			spec.lock.TextColor3 = if unlocked then Color3.fromRGB(150,255,170) else Color3.fromRGB(255,200,140)
			spec.free.Text = if free > 0 then "Free eggs: " .. free else ""
			local multi = Config.EggMulti.Count
			if free > 0 then
				spec.one.Text = "Open free egg"
				ui.color(spec.one, C.buy)
			else
				spec.one.Text = "Hatch  " .. Format.short(egg.Price)
				ui.color(spec.one, if unlocked and state.Coins >= egg.Price then C.buy else C.cant)
			end
			if (state.Rebirths or 0) < Config.EggMulti.Rebirths then
				spec.three.Text = "x" .. multi .. " at Rebirth " .. Config.EggMulti.Rebirths
				ui.color(spec.three, C.cant)
			else
				local cost = math.max(0, multi - free) * egg.Price
				spec.three.Text = "Hatch x" .. multi .. "  " .. (if cost == 0 then "free" else Format.short(cost))
				ui.color(spec.three, if (unlocked or cost == 0) and state.Coins >= cost then C.buy else C.cant)
			end
			local weights, sum = Formulas.hatchWeights(if luck then luck.Luck else 1, egg.Id)
			spec.oddsTitle.Text = if luck then "Odds with " .. luck.Name else "Odds"
			for j, o in spec.odds do
				o.pct.Text = Formulas.oddsText(weights[j], sum)
				o.name.TextTransparency = if (b.Owned[o.buddy.Id] or 0) > 0 then 0 else .3
			end
			spec.mutOdds.Text = mutOdds
			spec.mutHint.Text = hint
			spec.mutHint.TextColor3 = if event then event.Color else C.sub
		end
	end

	-- Egg Cart tab -----------------------------------------------------------------------------
	local CART_H = 284
	local function offerTag(offer, egg)
		if offer.Kind == "Discount" then
			return offer.Off .. "% off (was " .. Format.short(egg.Price) .. ")"
		elseif offer.Kind == "Lucky" then
			return offer.Luck .. "x luck for rare Buddies"
		elseif offer.Kind == "Frost" then
			return "A mutation every hatch!"
		end
		return Formulas.oddsText(offer.AuroraChance or 0, 1) .. " chance of Aurora!"
	end
	local function renderCart(body, top)
		local slot, offers = currentCart()
		refs.cart = { slot = slot, offers = {} }
		refs.cartTimer = text(body,4,top,570,28,"",C.gold)
		text(body,4,top+30,570,22,"The same eggs in every server  ·  your stock resets every restock",C.sub)
		for i, offer in offers do
			local egg = Formulas.egg(offer.Egg)
			local accent = if offer.Rare then MUTATION.Aurora.Color else Config.EggCart.Color
			local card = new("Frame",{Parent=body,Name="Cart"..i,BackgroundColor3=C.panel2,Position=px(4,top+60+(i-1)*(CART_H+10)),Size=px(570,CART_H)},
				{corner(14),stroke(accent,3),ui.gradient(egg.Color:Lerp(C.panel2,.55),C.panel)})
			drawEgg(card, egg, px(14,12), px(86,110))
			text(card,112,8,206,32,offer.Name .. " " .. egg.Name,if offer.Rare then accent else C.text)
			Icons.draw(new("Frame",{Parent=card,Position=px(112,44),Size=px(26,26),BackgroundTransparency=1,ZIndex=3}),"coin",3)
			text(card,142,44,176,26,Format.short(offer.Price) .. " coins",C.gold).TextXAlignment = Enum.TextXAlignment.Left
			text(card,112,74,206,22,offerTag(offer, egg),accent).TextXAlignment = Enum.TextXAlignment.Left
			local spec = { offer = offer, egg = egg, odds = {} }
			spec.lock = text(card,112,98,206,22,"")
			spec.lock.TextXAlignment = Enum.TextXAlignment.Left
			spec.buy = button({Parent=card,Name="CartBuy"..i,Position=px(326,10),Size=px(234,56),Text="Buy"},C.buy,function()
				buyOffer(refs.cart.slot, offer)
			end)
			spec.stock = text(card,326,72,234,24,"",C.sub)
			-- Every offer is a random egg: its Buddy and mutation odds are shown before buying.
			spec.oddsTitle = text(card,14,130,546,22,"",C.sub)
			for j, buddy in Formulas.eggPool(egg.Id) do
				local col, row = (j-1)%2, math.floor((j-1)/2)
				local x, yy = 14 + col*276, 154 + row*23
				text(card,x,yy,112,22,buddy.Name,colors[buddy.Rarity]).TextXAlignment = Enum.TextXAlignment.Left
				text(card,x+114,yy,86,22,buddy.Rarity,C.sub).TextXAlignment = Enum.TextXAlignment.Left
				local pct = text(card,x+200,yy,68,22,"")
				pct.TextXAlignment = Enum.TextXAlignment.Right
				spec.odds[j] = pct
			end
			spec.mutOdds = text(card,14,CART_H-32,546,22,"",if offer.MutationWeights or offer.AuroraChance then accent else C.sub)
			refs.cart.offers[i] = spec
		end
	end
	local function refreshCart(state)
		local b = state.Buddies
		local cart = refs.cart
		local now = workspace:GetServerTimeNow()
		refs.cartTimer.Text = "Egg Cart  ·  new eggs in " .. Format.time(cart.slot.End - now)
		local active, wl = activeEvents(), worldLuck()
		for _, spec in cart.offers do
			local offer, egg = spec.offer, spec.egg
			local unlocked = Formulas.eggUnlocked(egg, state.Zones)
			local left = math.max(0, offer.Stock - bought(b, cart.slot, offer))
			spec.lock.Text = if unlocked then "Unlocked" else "Locked: " .. zoneText(egg)
			spec.lock.TextColor3 = if unlocked then Color3.fromRGB(150,255,170) else Color3.fromRGB(255,200,140)
			spec.stock.Text = left .. " of " .. offer.Stock .. " left for you"
			spec.buy.Text = if not unlocked then "Locked" elseif left <= 0 then "Sold out" else "Buy  " .. Format.short(offer.Price)
			ui.color(spec.buy, if unlocked and left > 0 and state.Coins >= offer.Price then C.buy else C.cant)
			local luck = wl * (offer.Luck or 1)
			local weights, sum = Formulas.hatchWeights(luck, egg.Id)
			spec.oddsTitle.Text = if luck ~= 1 then "Odds with " .. luck .. "x luck" else "Odds"
			for j, pct in spec.odds do
				pct.Text = Formulas.oddsText(weights[j], sum)
			end
			spec.mutOdds.Text = mutationText(Formulas.mutationOdds(active, wl, offer))
		end
	end

	-- My Buddies tab ---------------------------------------------------------------------------
	local function renderTeam(body, top)
		local state = ui.state()
		local owned = state and state.Buddies and state.Buddies.Owned or {}
		refs.cards, refs.slots = {}, {}
		local band = new("Frame",{Parent=body,Name="Team",BackgroundColor3=C.dark,Size=px(570,150),
			Position=px(4,top)},{corner(14)})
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
		refs.hatch = button({Parent=band,Name="Globe",Position=px(368,83),Size=px(192,60),Text="Eggs"},C.nav,function()
			tab = "Eggs"
			Buddies.render()
		end)
		text(body,4,top+156,570,25,"Team XP   +1 per smash   ·   +2 for selling at least half a ball",C.ice)
		-- Found Buddies first (catalog order), then the ones still to find.
		local order = {}
		for _, buddy in Config.Buddies do
			if (owned[buddy.Id] or 0) > 0 then table.insert(order, buddy) end
		end
		for _, buddy in Config.Buddies do
			if (owned[buddy.Id] or 0) <= 0 then table.insert(order, buddy) end
		end
		local eggName = {}
		for _, egg in Config.Eggs do eggName[egg.Id] = egg.Name end
		for i,buddy in order do
			local tint = colors[buddy.Rarity]
			local edge = stroke(C.dark,2)
			local card = new("Frame",{Parent=body,Name=buddy.Id,BackgroundColor3=C.text,
				Position=px(4+(i-1)%3*193,top+189+math.floor((i-1)/3)*293),Size=px(184,282)},
				{corner(13),edge,ui.gradient(tint,C.panel2)})
			local spec = {card=card,buddy=buddy,edge=edge}
			text(card,78,4,101,24,buddy.Name)
			text(card,71,30,111,19,buddy.Rarity,tint)
			-- The egg it comes from, or its mutation ("MOLTEN x1.75") in the mutation colour.
			spec.tag = text(card,78,52,101,17,eggName[buddy.Egg] or "",C.sub)
			spec.eggName = eggName[buddy.Egg] or ""
			-- Stat lines span the card's full width (they were too small to read on phones).
			spec.stats = text(card,6,93,172,20,"Snow +" .. buddy.Snow .. "%  Coins +" .. buddy.Coins .. "%")
			spec.battle = text(card,6,115,172,20,"",Color3.fromRGB(255,190,150))
			spec.amount = text(card,2,70,72,21,"",C.gold)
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
						ui.toast("Hatch the " .. (eggName[buddy.Egg] or "egg") .. " to find " .. buddy.Name .. "!", "event")
						return
					end
					request(if table.find(b.Equipped,buddy.Id) then "unequipBuddy" else "equipBuddy",buddy.Id)
				end)
			refs.cards[i] = spec
		end
	end
	local function refreshTeam(b)
		-- Keep all three slot frames stable and only rebuild changed portraits.
		for slot,ref in refs.slots do
			local id = b.Equipped[slot]
			local mutation = id and b.Mutation and MUTATION[b.Mutation[id] or ""]
			local key = if id then id .. "/" .. ((b.Tier and b.Tier[id]) or 1) .. "/" .. (if mutation then mutation.Id else "") else nil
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
					ref.portrait = Models.portrait(ref.frame,id,px(1,0),px(67,63),false,(b.Tier and b.Tier[id]) or 1,mutation and mutation.Id)
				end
			end
		end
		for _,card in refs.cards do
			local buddy = card.buddy
			local slot = table.find(b.Equipped,buddy.Id)
			local owned = b.Owned[buddy.Id] or 0
			local tier = (b.Tier and b.Tier[buddy.Id]) or 1
			local mut = if owned > 0 and b.Mutation then MUTATION[b.Mutation[buddy.Id] or ""] else nil
			local mutId = if mut then mut.Id else nil
			if card.owned ~= owned or card.tier ~= tier or card.mutation ~= mutId then
				if card.portrait then card.portrait:Destroy() end
				card.portrait = Models.portrait(card.card,buddy.Id,px(0,-3),px(80,76),owned == 0,tier,mutId)
				card.amount.Text = if owned > 0 then "x"..owned else ""
				card.owned = owned
				card.tier = tier
				card.mutation = mutId
				card.tag.Text = if mut then string.upper(mut.Name) .. "  x" .. mut.Mult else card.eggName
				card.tag.TextColor3 = if mut then mut.Color else C.sub
				card.edge.Color = if mut then mut.Color else C.dark
				card.edge.Thickness = if mut then 4 else 2
				card.stats.Text = "Snow +" .. Formulas.buddyStat(buddy,"Snow",tier,1,mutId) .. "%  Coins +" .. Formulas.buddyStat(buddy,"Coins",tier,1,mutId) .. "%"
				card.stats.TextColor3 = if mut then mut.Color else C.text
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
			card.battle.Text = "Power +" .. Formulas.buddyStat(buddy,"Battle",tier,level,mutId) .. "%  Speed +" .. Formulas.buddyStat(buddy,"Speed",tier,level)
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
		refs.team.Text = "Index "..found(b).."/"..#Config.Buddies.."   Team "..#b.Equipped.."/"..Config.BuddySlots
		refs.income.Text = "Snow +"..b.Snow.."%   Coins +"..b.Coins.."%"
		refs.bonus.Text = "Power +"..b.Battle.."%   Speed +"..b.Speed
		refs.hatch.Text = if b.Ready > 0 then "Open egg  x"..b.Ready else "Eggs"
		ui.color(refs.hatch,if b.Ready > 0 then C.buy else C.nav)
	end

	function Buddies.render()
		ui.clear()
		local body = ui.content
		refs = {}
		local state = ui.state()
		local b = state and state.Buddies
		local _, offers = currentCart()
		local rare = false
		for _, offer in offers do rare = rare or offer.Rare == true end
		for i, t in {{"Eggs","Eggs"},{"Cart","Egg Cart"},{"Team","My Buddies"}} do
			local key = t[1]
			local caption = t[2]
			if key == "Eggs" and b and b.Ready > 0 then caption = "Eggs  (" .. b.Ready .. " free)" end
			if key == "Cart" and rare then caption = "Egg Cart  (Aurora!)" end
			button({Parent=body,Name="Tab"..key,Position=px(4+(i-1)*193,0),Size=px(184,52),Text=caption},
				if tab == key then C.gold else C.cant,function()
					if tab ~= key then
						tab = key
						Buddies.render()
					end
				end)
		end
		if tab == "Eggs" then renderEggs(body, 60) elseif tab == "Cart" then renderCart(body, 60) else renderTeam(body, 60) end
		Buddies.refresh()
	end
	function Buddies.refresh()
		local state = ui.state()
		local b = state and state.Buddies
		if not refs or not b then return end
		if refs.eggs and refs.eggHeader.Parent then
			refreshEggs(state)
		elseif refs.cart and refs.cartTimer.Parent then
			refreshCart(state)
		elseif refs.team and refs.team.Parent then
			refreshTeam(b)
		end
	end

	-- Once a second: tick the cart countdown, show a new stock when it restocks, and tell the
	-- player about rare restocks: "The Egg Cart has an AURORA EGG for 4:59!"
	task.spawn(function()
		task.wait(8) -- let the HUD settle after joining
		local lastKey = nil
		while true do
			local slot, offers, now = currentCart()
			local open = refs and refs.cart and refs.cartTimer.Parent ~= nil
			if slot.Key ~= lastKey then
				local first = lastKey == nil
				lastKey = slot.Key
				for _, offer in offers do
					if offer.Rare then
						ui.banner("The Egg Cart has an " .. string.upper(offer.Kind) .. " EGG for " .. Format.time(slot.End - now) .. "!", MUTATION.Aurora.Color, 4)
						Effects.sound("Gift")
					end
				end
				if open and not first then Buddies.render() end
			elseif open then
				Buddies.refresh()
			end
			task.wait(1)
		end
	end)
end
return Buddies
