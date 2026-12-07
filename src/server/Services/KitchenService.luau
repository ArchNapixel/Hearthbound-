--!strict
-- Server-authoritative kitchen. Clients send intents (knob values, cut taps, moves); this
-- service runs the heat simulation (Cooking/Cook.luau), validates everything, and streams
-- snapshots back. One kitchen per player, alive while they own a plot this session.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cook = require(ReplicatedStorage.Shared.Cooking.Cook)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Dishes = require(ReplicatedStorage.Shared.Data.Dishes)
local Stations = require(ReplicatedStorage.Shared.Data.Stations)
local Config = require(ReplicatedStorage.Shared.Config)
local Assets = require(ReplicatedStorage.Shared.Data.Assets)
local AssetLoader = require(script.Parent.Parent.World.AssetLoader)
local Types = require(ReplicatedStorage.Shared.Types)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local PlotService = require(script.Parent.PlotService)
local RecipeService = require(script.Parent.RecipeService)

type Comp = Cook.Comp
type Vessel = Cook.Vessel
type Plated = Cook.Plated

type CutSession = { compId: string, style: string, beat: number, taps: number, times: { number }, deadline: number }

type Kitchen = {
	comps: { [string]: Comp },
	order: { string },
	vessels: { [string]: Vessel },
	pending: { [string]: Cook.Flavor }, -- seasoning added to an empty vessel, given to the next item
	brothTime: { [string]: { [string]: number } }, -- liquid's own method time (Boil/Simmer)
	woodTime: { [string]: number },
	origin: { [string]: Types.IngredientStack }, -- untouched items go back to the pantry on leave
	visuals: { [string]: Instance }, -- food art (or greybox block) per component in a vessel
	cut: CutSession?,
	open: boolean,
	nextId: number,
	sizzle: { [string]: Sound },
}

local KitchenService = {}
local kitchens: { [Player]: Kitchen } = {}

local SMALL = { Herb = true, Seasoning = true }
local RAW_COLOR: { [string]: Color3 } = {
	Meat = Color3.fromRGB(200, 90, 90),
	Carcass = Color3.fromRGB(170, 110, 90),
	Fish = Color3.fromRGB(230, 180, 170),
	Shellfish = Color3.fromRGB(220, 120, 90),
	Root = Color3.fromRGB(220, 170, 90),
	Allium = Color3.fromRGB(240, 230, 200),
	Herb = Color3.fromRGB(80, 160, 70),
	Fungi = Color3.fromRGB(200, 150, 80),
	Egg = Color3.fromRGB(250, 240, 200),
	Fruit = Color3.fromRGB(200, 50, 60),
	Grain = Color3.fromRGB(240, 230, 210),
	Sweetener = Color3.fromRGB(220, 170, 40),
}
local BROWN = Color3.fromRGB(140, 80, 30)
local FOOD_BOX = Vector3.new(1.4, 0.6, 1.1) -- footprint of one food item on a station
local CUT_SCALE: { [string]: number } = { Whole = 1, Chunk = 0.85, Fillet = 0.9, Slice = 0.8, Dice = 0.7, Mince = 0.6 }
local CHAR = Color3.fromRGB(25, 20, 18)

local function notify(player: Player, text: string, tone: string?)
	Net.Fire("Notify", player, text, tone or "info")
end

local function ownKitchen(player: Player): Kitchen?
	local k = kitchens[player]
	if not k then
		return nil
	end
	if not PlotService.InOwnPlot(player) then
		notify(player, "You need to be in your tavern to cook.", "bad")
		return nil
	end
	return k
end

local function defOf(c: Comp)
	return Ingredients.byId[c.ing]
end

local function newId(k: Kitchen): string
	k.nextId += 1
	return "c" .. k.nextId
end

local function addComp(k: Kitchen, c: Comp)
	k.comps[c.id] = c
	table.insert(k.order, c.id)
end

local function removeComp(k: Kitchen, id: string)
	k.comps[id] = nil
	k.origin[id] = nil
	local i = table.find(k.order, id)
	if i then
		table.remove(k.order, i)
	end
	local v = k.visuals[id]
	if v then
		v:Destroy()
		k.visuals[id] = nil
	end
end

local function countIn(k: Kitchen, loc: string): number
	local n = 0
	for _, c in k.comps do
		if c.location == loc then
			n += 1
		end
	end
	return n
end

local function contents(k: Kitchen, vesselId: string): { Comp }
	local out = {}
	for _, id in k.order do
		local c = k.comps[id]
		if c and c.location == vesselId then
			table.insert(out, c)
		end
	end
	return out
end

local function addFlavor(dst: Cook.Flavor, src: Cook.Flavor, scale: number)
	for f, x in src do
		dst[f] = (dst[f] or 0) + x * scale
	end
end

local function toPlated(c: Comp): Plated
	local def = defOf(c)
	return {
		ing = c.ing,
		name = def.name,
		category = def.category,
		method = Cook.dominantMethod(c),
		stage = Cook.stage(c, def),
		browning = c.browning,
		toughness = def.toughness,
		consistency = c.consistency,
		cut = c.cut,
		q = c.q,
		washed = c.washed,
		gutted = c.gutted,
		stuck = c.stuck,
		oilAbs = c.oilAbs,
		dry = c.dry,
		temp = 0.3 * c.Ts + 0.7 * c.Tc, -- perceived temperature is mostly the bulk (core)
		flavor = Cook.compFlavor(c, def),
		weight = if SMALL[def.category] then 0.5 else 1,
		value = def.value * (0.6 + 0.1 * c.q),
	}
end

-- The pot liquid becomes a served component ("broth") when a pot is served.
local function brothPlated(k: Kitchen, v: Vessel): Plated?
	local liq = v.liquid
	if not liq or v.kind ~= "Pot" then
		return nil
	end
	local flavor: Cook.Flavor = {}
	for _, f in Cook.FLAVORS do
		flavor[f] = Cook.clamp((liq.amount[f] or 0) / liq.vol, 0, 10)
	end
	local times: { [string]: number } = k.brothTime[v.id] or {}
	local method = "Raw"
	local best = 4
	for m, t in times do
		if t > best then
			method, best = m, t
		end
	end
	local def = Ingredients.byId[liq.id]
	return {
		ing = liq.id,
		name = "Broth",
		category = liq.category,
		method = method,
		stage = "Done",
		browning = 0,
		toughness = 0,
		consistency = 1,
		cut = "Whole",
		q = 3,
		washed = true,
		gutted = true,
		stuck = false,
		oilAbs = 0,
		dry = 0,
		temp = v.temp,
		flavor = flavor,
		weight = 1,
		value = if def then def.value else 0,
	}
end

-- ===================== Snapshot & visuals =====================

local function snapshot(k: Kitchen)
	local comps = {}
	for _, id in k.order do
		local c = k.comps[id]
		if c then
			local def = defOf(c)
			table.insert(comps, {
				id = c.id,
				ing = c.ing,
				name = def.name,
				category = def.category,
				loc = c.location,
				cut = c.cut,
				cons = math.floor(c.consistency * 100),
				stage = Cook.stage(c, def),
				pos = math.floor(Cook.donenessPos(c, def) * 1000) / 1000,
				tough = def.toughness > 0.4 and c.tender < Cook.TENDER_AT,
				brown = math.floor(c.browning * 100) / 100,
				washed = c.washed,
				gutted = c.gutted,
				ground = c.ground,
				stuck = c.stuck,
				method = Cook.dominantMethod(c),
				q = c.q,
				needsWash = def.needsWash,
				needsGut = def.needsGut == true,
				butcher = def.butcherInto ~= nil,
			})
		end
	end
	local vessels = {}
	for _, def in Stations.list do
		local v = k.vessels[def.id]
		if v then
			table.insert(vessels, {
				id = v.id,
				name = def.name,
				kind = v.kind,
				knob = v.knob,
				temp = math.floor(v.temp),
				fat = v.fat,
				liquid = if v.liquid then { id = v.liquid.id, vol = math.floor(v.liquid.vol * 100) / 100 } else nil,
				wood = k.woodTime[v.id] and math.floor(k.woodTime[v.id]) or nil,
				boiling = v.boiling,
				smoking = v.smoking,
				count = countIn(k, v.id),
				capacity = v.capacity,
			})
		end
	end
	local cut = k.cut
	return {
		comps = comps,
		vessels = vessels,
		cut = if cut then { compId = cut.compId, style = cut.style, done = #cut.times, taps = cut.taps } else nil,
	}
end

local function tempColor(t: number): Color3
	-- dark -> dull red -> orange -> yellow-white as the station heats
	local a = math.clamp((t - 40) / 240, 0, 1)
	return Color3.fromRGB(40, 40, 40):Lerp(Color3.fromRGB(255, 90, 20), math.min(1, a * 1.6)):Lerp(Color3.fromRGB(255, 220, 120), math.max(0, a - 0.6) * 2.5)
end

local function updateVisuals(player: Player, k: Kitchen)
	local plot = PlotService.Get(player)
	local tavern = plot and plot.tavern
	local stationsFolder = tavern and tavern:FindFirstChild("Stations")
	if not stationsFolder then
		return
	end
	for id, v in k.vessels do
		local part = stationsFolder:FindFirstChild(id) :: BasePart?
		local glow = part and part:FindFirstChild("Glow", true) :: BasePart?
		if part and glow then
			glow.Color = tempColor(v.temp)
			local burning = v.smoking
			local items = contents(k, id)
			for i, c in items do
				if c.browning > 1.1 then
					burning = true
				end
				local def = defOf(c)
				local slot = glow.CFrame * CFrame.new(-1.5 + ((i - 1) % 3) * 1.5, 0.45 + math.floor((i - 1) / 3) * 0.6, 0)
				local vis = k.visuals[c.id]
				if not vis then
					-- Cut-specific food art if registered (Food.<ingredient>.<cut>, else .Whole), else a block.
					local size = FOOD_BOX * (CUT_SCALE[c.cut] or 1)
					local raw = RAW_COLOR[def.category] or Color3.fromRGB(200, 200, 200)
					local name = AssetLoader.FoodName(c.ing, c.cut)
					local inst: Instance? = if name then AssetLoader.Get(name) else nil
					if inst then
						AssetLoader.Fit(inst, slot, size)
						inst.Parent = part
					else
						local p = Instance.new("Part")
						p.Size = size
						p.Color = raw
						p.Material = Enum.Material.SmoothPlastic
						p.CFrame = slot
						p.Parent = part
						inst = p
					end
					local made = inst :: Instance
					made.Name = c.id
					made:SetAttribute("CompId", c.id) -- the focused kitchen view picks food by this
					for _, d in made:GetDescendants() do
						if d:IsA("BasePart") then
							d.Anchored = true
							d.CanCollide = false
							d.CanQuery = true
						end
					end
					if made:IsA("BasePart") then
						made.Anchored = true
						made.CanCollide = false
						made.CanQuery = true
					end
					k.visuals[c.id] = made
					vis = made
				end
				-- Browning tint from each part's original colour: golden -> brown -> charred.
				local b = c.browning
				AssetLoader.Tint(vis :: Instance, function(base: Color3): Color3
					return if b < 1 then base:Lerp(BROWN, b) else BROWN:Lerp(CHAR, math.min(1, (b - 1) / 0.4))
				end)
				AssetLoader.Move(vis :: Instance, slot)
			end
			local smoke = glow:FindFirstChild("Smoke") :: ParticleEmitter?
			local steam = glow:FindFirstChild("Steam") :: ParticleEmitter?
			if smoke then
				smoke.Enabled = burning or (v.kind == "Smoker" and k.woodTime[id] ~= nil and v.temp > 60)
			end
			if steam then
				steam.Enabled = v.boiling or (v.liquid ~= nil and v.temp > 85) or (#items > 0 and v.temp > 120)
				steam.Rate = if v.boiling then 16 else 6
			end
			-- Sizzle loop pitched by temperature (only if an asset id is configured).
			local sizzleId = Assets.content(Assets.Sounds.Sizzle)
			if sizzleId ~= "" and (v.kind == "Pan" or v.kind == "Fryer") then
				local s = k.sizzle[id]
				if not s then
					local snd = Instance.new("Sound")
					snd.SoundId = sizzleId
					snd.Looped = true
					snd.RollOffMaxDistance = 60
					snd.Parent = part
					k.sizzle[id] = snd
					s = snd
				end
				local snd = s :: Sound
				local active = #items > 0 and v.temp > 110
				snd.Volume = if active then math.clamp((v.temp - 110) / 120, 0.15, 0.8) else 0
				snd.PlaybackSpeed = 0.8 + math.clamp((v.temp - 110) / 200, 0, 0.6)
				if active and not snd.IsPlaying then
					snd:Play()
				elseif not active and snd.IsPlaying then
					snd:Stop()
				end
			end
		end
	end
	-- Remove visuals for items no longer in a vessel.
	for id, vis in k.visuals do
		local c = k.comps[id]
		if not c or not k.vessels[c.location] then
			vis:Destroy()
			k.visuals[id] = nil
		end
	end
end

-- ===================== Simulation tick =====================

local function step(k: Kitchen, dt: number)
	for id, v in k.vessels do
		Cook.stepVessel(v, dt)
		if v.kind == "Pot" and v.liquid and v.temp > 80 then
			local bt = k.brothTime[id] or {}
			k.brothTime[id] = bt
			local m = if v.boiling then "Boil" else "Simmer"
			bt[m] = (bt[m] or 0) + dt
		end
		local wt = k.woodTime[id]
		if wt and v.knob > 0 then
			wt -= dt
			if wt <= 0 then
				k.woodTime[id] = nil
				v.wood = nil
			else
				k.woodTime[id] = wt
			end
		end
	end
	for _, c in k.comps do
		local v = k.vessels[c.location]
		Cook.stepComp(c, defOf(c), v, dt)
	end
end

local function finishCut(player: Player, k: Kitchen)
	local s = k.cut
	if not s then
		return
	end
	k.cut = nil
	local c = k.comps[s.compId]
	if not c then
		return
	end
	local cons = Cook.cutConsistency(s.times, s.beat, s.taps)
	c.cut = s.style
	c.consistency = cons
	c.touched = true
	k.origin[c.id] = nil
	local word = if cons > 0.9 then "Perfectly even" elseif cons > 0.7 then "Neat" elseif cons > 0.45 then "Uneven" else "Ragged"
	notify(player, `{word} {string.lower(s.style)} ({math.floor(cons * 100)}%).`, if cons > 0.7 then "good" else "info")
end

-- ===================== Lifecycle =====================

local function ensureVessels(player: Player, k: Kitchen)
	local data = DataService.Get(player)
	if not data then
		return
	end
	for _, def in Stations.list do
		if (def.upgrade == nil or data.tavern.upgrades[def.upgrade]) and not k.vessels[def.id] then
			local v = Cook.newVessel(def)
			if def.kind == "Pan" then
				-- No oiling step: the pan counts as greased (no sticking). Butter or oil are optional flavour.
				v.fat = "oil"
				v.fatSmokePoint = Ingredients.byId.oil.smokePoint
			end
			k.vessels[def.id] = v
		end
	end
end

-- stationPart: the vessel's station part when a stove was used (the client focuses its camera on it).
local function openKitchen(player: Player, stationPart: BasePart?)
	local plot = PlotService.Get(player)
	if not plot then
		return
	end
	local k = kitchens[player]
	if not k then
		return
	end
	k.open = true
	Net.Fire("KitchenOpen", player, true, stationPart)
	Net.Fire("KitchenState", player, snapshot(k))
end

local function attachPrompts(player: Player, plot: PlotService.Plot)
	local tavern = plot.tavern
	local folder = tavern and tavern:FindFirstChild("Stations")
	if not folder then
		return
	end
	local kitchenParts = { Pantry = true, CuttingBoard = true, Pass = true }
	for _, def in Stations.list do
		kitchenParts[def.id] = true
	end
	for _, part in folder:GetChildren() do
		local id = part:GetAttribute("Station")
		if part:IsA("BasePart") and type(id) == "string" and kitchenParts[id] then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = if id == "Pass" then "Serve" elseif id == "CuttingBoard" then "Prepare food" elseif id == "Pantry" then "Take ingredients" else "Cook"
			prompt.ObjectText = id
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt.Parent = part
			prompt.Triggered:Connect(function(who)
				if who ~= player then
					notify(who, "That's not your kitchen.", "bad")
					return
				end
				openKitchen(player, part)
			end)
		end
	end
end

local function teardown(player: Player)
	local k = kitchens[player]
	if not k then
		return
	end
	-- Untouched raw items go back to the pantry; anything prepared or cooked is lost.
	local data = DataService.Get(player)
	if data then
		for id, unit in k.origin do
			local c = k.comps[id]
			if c and not c.touched and c.location == "Counter" then
				InventoryService.addStack(data, unit)
			end
		end
	end
	for _, v in k.visuals do
		v:Destroy()
	end
	for _, s in k.sizzle do
		s:Destroy()
	end
	kitchens[player] = nil
end

function KitchenService.Get(player: Player): any
	return kitchens[player]
end

function KitchenService.Init()
	Net.On("KitchenClose", function(player)
		local k = kitchens[player]
		if k then
			k.open = false
		end
	end)

	Net.On("KitchenTake", function(player, uid: string)
		local k = ownKitchen(player)
		local data = DataService.Get(player)
		if not k or not data then
			return
		end
		if countIn(k, "Counter") >= Config.CounterCap then
			notify(player, "The counter is full.", "bad")
			return
		end
		local _, s = InventoryService.find(data, uid)
		local def = s and Ingredients.byId[s.id]
		if not s or not def or def.category == "Wood" then
			return
		end
		local unit = InventoryService.takeOne(data, uid)
		if not unit then
			return
		end
		local c = Cook.newComp(newId(k), def, unit.q, unit.p)
		c.washed = true -- no wash or gut chores: they were just buttons
		c.gutted = true
		addComp(k, c)
		k.origin[c.id] = unit
		DataService.Replicate(player, "pantry")
	end)

	local function onCounter(player: Player, id: string): (Kitchen?, Comp?)
		local k = ownKitchen(player)
		local c = k and k.comps[id]
		if not k or not c then
			return nil, nil
		end
		return k, c
	end

	Net.On("KitchenWash", function(player, id: string)
		local _, c = onCounter(player, id)
		if c and c.location == "Counter" then
			c.washed = true
		end
	end)

	Net.On("KitchenGut", function(player, id: string)
		local _, c = onCounter(player, id)
		if c and c.location == "Counter" and defOf(c).needsGut then
			c.gutted = true
		end
	end)

	Net.On("KitchenButcher", function(player, id: string)
		local k, c = onCounter(player, id)
		if not k or not c or c.location ~= "Counter" then
			return
		end
		local def = defOf(c)
		local into = def.butcherInto
		if not into then
			return
		end
		local total = 0
		for _, part in into do
			total += part.count
		end
		if countIn(k, "Counter") - 1 + total > Config.CounterCap + 4 then
			notify(player, "Clear some counter space to butcher.", "bad")
			return
		end
		removeComp(k, id)
		for _, part in into do
			local pd = Ingredients.byId[part.id]
			for _ = 1, part.count do
				local nc = Cook.newComp(newId(k), pd, c.q, c.preserved)
				nc.touched = true
				addComp(k, nc)
			end
		end
		notify(player, `Butchered the {def.name}.`, "good")
	end)

	Net.On("KitchenGrind", function(player, id: string)
		local _, c = onCounter(player, id)
		if not c or c.location ~= "Counter" then
			return
		end
		local cat = defOf(c).category
		if cat ~= "Herb" and cat ~= "Allium" and cat ~= "Seasoning" then
			notify(player, "That won't go in a mortar.", "bad")
			return
		end
		c.ground = true
		c.cut = "Mince"
		c.consistency = 1
		c.touched = true
	end)

	Net.On("KitchenCutStart", function(player, id: string, style: string)
		local k, c = onCounter(player, id)
		local rhythm = Cook.CUT_RHYTHM[style]
		if not k or not c or not rhythm or c.location ~= "Counter" or k.cut then
			return
		end
		local def = defOf(c)
		if def.category == "Carcass" then
			notify(player, "Butcher it first.", "bad")
			return
		end
		if style == "Fillet" and def.category ~= "Fish" then
			notify(player, "Only fish can be filleted.", "bad")
			return
		end
		if def.needsGut and not c.gutted then
			notify(player, "Gut the fish first.", "bad")
			return
		end
		if c.cut ~= "Whole" then
			notify(player, "It's already cut.", "bad")
			return
		end
		local session: CutSession = { compId = id, style = style, beat = rhythm.beat, taps = rhythm.taps, times = {}, deadline = os.clock() + rhythm.taps * rhythm.beat + 8 }
		k.cut = session
		Net.Fire("CutBeat", player, id, style, rhythm.beat, rhythm.taps)
	end)

	Net.On("KitchenCutTap", function(player)
		local k = kitchens[player]
		local s = k and k.cut
		if not k or not s then
			return
		end
		local now = os.clock()
		local last = s.times[#s.times]
		if last and now - last < 0.08 then
			return -- faster than humanly rhythmic: ignore (macro protection)
		end
		table.insert(s.times, now)
		if #s.times >= s.taps then
			finishCut(player, k)
		end
	end)

	Net.On("KitchenMove", function(player, id: string, target: string)
		local k, c = onCounter(player, id)
		if not k or not c or c.location == target then
			return
		end
		if k.cut and k.cut.compId == id then
			return
		end
		if target == "Counter" then
			c.location = "Counter"
			return
		end
		local v = k.vessels[target]
		if not v then
			return
		end
		local def = defOf(c)
		if def.category == "Carcass" then
			notify(player, "Butcher it first.", "bad")
			return
		end
		if countIn(k, target) >= v.capacity then
			notify(player, "No room - overcrowding ruins the cook.", "bad")
			return
		end
		if not v.liquid then
			-- No filling step: the first item fills the pot with water or the fryer with oil, free.
			if v.kind == "Pot" then
				v.liquid = { id = "water", category = "Liquid", vol = 2, amount = {} }
				v.temp = math.min(v.temp, Cook.AMBIENT + 5)
				k.brothTime[target] = nil
			elseif v.kind == "Fryer" then
				v.liquid = { id = "oil", category = "Fat", vol = 1, amount = {} }
				v.fatSmokePoint = Ingredients.byId.oil.smokePoint
				v.temp = Cook.AMBIENT
			end
		end
		c.location = target
		k.origin[id] = nil
		c.touched = true
		Cook.onAdd(v, c, def)
		local pend = k.pending[target]
		if pend then
			addFlavor(c.season, pend, 1)
			k.pending[target] = nil
		end
		if c.stuck then
			notify(player, "It stuck to the pan! (cold or dry pan)", "bad")
		end
	end)

	Net.On("KitchenKnob", function(player, stationId: string, value: number)
		local k = kitchens[player]
		local v = k and k.vessels[stationId]
		if v and PlotService.InOwnPlot(player) then
			v.knob = math.clamp(value, 0, 1)
		end
	end)

	Net.On("KitchenFat", function(player, stationId: string, fatId: string)
		local k = ownKitchen(player)
		local v = k and k.vessels[stationId]
		local def = Ingredients.byId[fatId]
		if not k or not v or not def or not def.fat or (v.kind ~= "Pan" and v.kind ~= "Pot") then
			return
		end
		if not InventoryService.usePinch(player, fatId, 1) then
			notify(player, `You're out of {def.name}. Buy some at the Market.`, "bad")
			return
		end
		v.fat = fatId
		v.fatSmokePoint = def.smokePoint
		-- Fat coats what's in the pan (split), or waits for the next item.
		local items = contents(k, stationId)
		local fl = def.pinchFlavor or {}
		if #items == 0 then
			local p = k.pending[stationId] or {}
			addFlavor(p, fl, 0.5)
			k.pending[stationId] = p
		else
			for _, c in items do
				addFlavor(c.season, fl, 0.5 / #items)
			end
		end
	end)

	Net.On("KitchenFill", function(player, stationId: string, liquidId: string)
		local k = ownKitchen(player)
		local v = k and k.vessels[stationId]
		if not k or not v then
			return
		end
		if liquidId == "empty" then
			v.liquid = nil
			k.brothTime[stationId] = nil
			return
		end
		local def = Ingredients.byId[liquidId]
		if not def then
			return
		end
		if v.kind == "Pot" and def.liquid then
			if def.pinchesPerUnit and not InventoryService.usePinch(player, liquidId, 1) then
				notify(player, `You need {def.name}.`, "bad")
				return
			end
			local amount: Cook.Flavor = {}
			addFlavor(amount, def.flavor, 2)
			v.liquid = { id = liquidId, category = def.category, vol = 2, amount = amount }
			v.temp = math.min(v.temp, Cook.AMBIENT + 5) -- fresh cold liquid
			k.brothTime[stationId] = nil
		elseif v.kind == "Fryer" and def.fat then
			if not InventoryService.usePinch(player, liquidId, 4) then
				notify(player, `The fryer needs 4 portions of {def.name}.`, "bad")
				return
			end
			v.liquid = { id = liquidId, category = "Fat", vol = 1, amount = {} }
			v.fatSmokePoint = def.smokePoint
			v.temp = Cook.AMBIENT
		end
	end)

	Net.On("KitchenWood", function(player, stationId: string, woodId: string)
		local k = ownKitchen(player)
		local data = DataService.Get(player)
		local v = k and k.vessels[stationId]
		local def = Ingredients.byId[woodId]
		if not k or not data or not v or v.kind ~= "Smoker" or not def or not def.smokeFlavor then
			return
		end
		for _, s in data.pantry do
			if s.id == woodId then
				InventoryService.takeOne(data, s.uid)
				DataService.Replicate(player, "pantry")
				v.wood = def.smokeFlavor
				k.woodTime[stationId] = 300
				notify(player, `{def.name} smouldering (5 min).`, "good")
				return
			end
		end
		notify(player, `No {def.name} in your pantry.`, "bad")
	end)

	Net.On("KitchenSeason", function(player, target: string, seasoningId: string)
		local k = ownKitchen(player)
		local def = Ingredients.byId[seasoningId]
		if not k or not def or not def.pinchFlavor or def.liquid then
			return
		end
		local c = k.comps[target]
		local v = k.vessels[target]
		if not c and not v then
			return
		end
		if not InventoryService.usePinch(player, seasoningId, 1) then
			notify(player, `You're out of {def.name}.`, "bad")
			return
		end
		local fl = def.pinchFlavor
		if c then
			addFlavor(c.season, fl, 1)
			c.touched = true
			k.origin[c.id] = nil
		elseif v then
			local liq = v.liquid
			if v.kind == "Pot" and liq then
				addFlavor(liq.amount, fl, 1) -- dissolves into the liquid; items absorb it over time
			else
				local items = contents(k, target)
				if #items == 0 then
					local p = k.pending[target] or {}
					addFlavor(p, fl, 1)
					k.pending[target] = p
				else
					for _, it in items do
						addFlavor(it.season, fl, 1 / #items)
					end
				end
			end
		end
	end)

	Net.Handle("KitchenTaste", function(player, target: string): string?
		local k = ownKitchen(player)
		if not k then
			return nil
		end
		local plated: { Plated } = {}
		local remark = ""
		local c = k.comps[target]
		local v = k.vessels[target]
		if c then
			table.insert(plated, toPlated(c))
			local def = defOf(c)
			local si = Cook.stageIndex(Cook.stage(c, def)) -- 1 Raw .. 5 Overcooked, 6 Burnt
			if si == 6 then
				remark = " Scorched on the outside."
			elseif def.protein and si <= 2 and def.category ~= "Fish" then
				remark = " The middle is still underdone."
			elseif def.toughness > 0.4 and c.tender < Cook.TENDER_AT and si > 1 then
				remark = " Still tough. It needs longer in moist heat."
			elseif si == 5 then
				remark = " A bit overdone."
			end
		elseif v then
			for _, it in contents(k, target) do
				table.insert(plated, toPlated(it))
			end
			local b = brothPlated(k, v)
			if b then
				table.insert(plated, b)
			end
		end
		if #plated == 0 then
			return "There's nothing to taste."
		end
		local flavors, weights = {}, {}
		for _, p in plated do
			table.insert(flavors, p.flavor)
			table.insert(weights, p.weight)
		end
		local mixed = Cook.mixFlavor(flavors, weights)
		local m = Cook.bestMatch(Dishes.list, plated, mixed)
		if not m then
			return "Hard to say."
		end
		return Cook.tasteText(mixed, m.dish.flavor) .. remark
	end)

	Net.On("KitchenDiscard", function(player, id: string)
		local k = ownKitchen(player)
		if k and k.comps[id] and not (k.cut and k.cut.compId == id) then
			removeComp(k, id)
		end
	end)

	-- Serve: up to 6 counter items or whole vessels (at most 8 parts) are graded as one dish.
	Net.On("KitchenPlate", function(player, entries: { any })
		local k = ownKitchen(player)
		if not k then
			return
		end
		if #entries < 1 or #entries > 6 then
			return
		end
		local plated: { Plated } = {}
		local usedComps: { string } = {}
		local usedVessels: { string } = {}
		local seen: { [string]: boolean } = {}
		for _, e in entries do
			if type(e) ~= "string" or seen[e] then
				return
			end
			seen[e] = true
			local c = k.comps[e]
			local v = k.vessels[e]
			if c and c.location == "Counter" then
				if defOf(c).category == "Carcass" then
					return
				end
				table.insert(plated, toPlated(c))
				table.insert(usedComps, e)
			elseif v then
				local items = contents(k, e)
				local b = brothPlated(k, v)
				if #items == 0 and not b then
					return
				end
				for _, it in items do
					table.insert(plated, toPlated(it))
					table.insert(usedComps, it.id)
				end
				if b then
					table.insert(plated, b)
				end
				table.insert(usedVessels, e)
			else
				return
			end
		end
		if #plated == 0 or #plated > 8 then
			return
		end

		local result = Cook.evaluate(Dishes.list, plated)
		for _, id in usedComps do
			removeComp(k, id)
		end
		for _, vid in usedVessels do
			local v = k.vessels[vid]
			v.liquid = nil
			k.brothTime[vid] = nil
		end

		local dish: Types.DishItem = {
			uid = InventoryService.uid(),
			dish = result.dishId or "experiment",
			rustic = result.kind ~= "Dish",
			name = result.name,
			grade = result.grade,
			score = result.score,
			value = result.value,
			cookedAt = os.time(),
			platedAt = os.time(),
			servedTemp = result.plateTemp,
		}
		local stored = InventoryService.addDish(player, dish)
		local record = RecipeService.Record(player, result)
		local data = DataService.Get(player)
		if data then
			data.cookCount += 1
			DataService.Replicate(player, "cookCount")
		end
		local ingredients = {}
		for _, p in plated do
			table.insert(ingredients, p.name)
		end
		Net.Fire("GradeReveal", player, {
			name = result.name,
			kind = result.kind,
			grade = result.grade,
			score = result.score,
			value = result.value,
			parts = result.parts,
			hint = result.hint,
			discovered = record.discovered,
			personalBest = record.personalBest,
			mastery = record.mastery,
			hintUnlocked = record.hintUnlocked,
			stored = stored,
			ingredients = ingredients,
		})
		if not stored then
			notify(player, "No room for more dishes - sell some first.", "bad")
		end
	end)
end

function KitchenService.Start()
	PlotService.OnClaimed(function(player, plot)
		local k = kitchens[player]
		if not k then
			k = {
				comps = {},
				order = {},
				vessels = {},
				pending = {},
				brothTime = {},
				woodTime = {},
				origin = {},
				visuals = {},
				cut = nil,
				open = false,
				nextId = 0,
				sizzle = {},
			}
			kitchens[player] = k
		else
			-- Tavern rebuilt (upgrade): old visual parts were destroyed with it.
			table.clear(k.visuals)
			table.clear(k.sizzle)
		end
		ensureVessels(player, k :: Kitchen)
		attachPrompts(player, plot)
	end)
	PlotService.OnReleased(function(player)
		teardown(player)
		DataService.Replicate(player, "pantry")
	end)

	local acc, snapAcc, visAcc = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		snapAcc += dt
		visAcc += dt
		local tick = Config.KitchenTick
		while acc >= tick do
			acc -= tick
			for player, k in kitchens do
				for _ = 1, Config.CookSpeed do
					step(k, tick)
				end
				local cut = k.cut
				if cut and os.clock() > cut.deadline then
					finishCut(player, k)
				end
			end
		end
		if snapAcc >= 1 / Config.KitchenSnapshotHz then
			snapAcc = 0
			for player, k in kitchens do
				if k.open then
					Net.Fire("KitchenState", player, snapshot(k))
				end
			end
		end
		if visAcc >= 0.5 then
			visAcc = 0
			for player, k in kitchens do
				updateVisuals(player, k)
			end
		end
	end)
end

return KitchenService
