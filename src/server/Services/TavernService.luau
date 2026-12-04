--!strict
-- The tavern day (P6). Each player has their own 12-minute day (4 min prep, 8 min open) that
-- advances only while they are online, so it resumes where it left off on rejoin
-- (profile.tavern.day/clock). Wages are charged at the end of every day.
-- Customers are plain server tables (like pawns): they spawn during open hours, walk in, take a
-- free seat, order from the menu (or ask for an undiscovered dish: a Journal clue), wait, get
-- served from the Pass, eat, pay + tip and leave. Positions stream to every client at 4 Hz in the
-- Diners snapshot; FieldController draws and interpolates them. The math is in Tavern/Tavern.luau.
-- Prompts: Menu Board (menu + prices, prep only), Pass "Serve Orders", Ledger (upgrades, books).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tavern = require(ReplicatedStorage.Shared.Tavern.Tavern)
local Cook = require(ReplicatedStorage.Shared.Cooking.Cook)
local Customers = require(ReplicatedStorage.Shared.Data.Customers)
local Dishes = require(ReplicatedStorage.Shared.Data.Dishes)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Upgrades = require(ReplicatedStorage.Shared.Data.Upgrades)
local Names = require(ReplicatedStorage.Shared.Data.Names)
local Types = require(ReplicatedStorage.Shared.Types)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)
local RecipeService = require(script.Parent.RecipeService)
local GuildService = require(script.Parent.GuildService)
local MonsterService = require(script.Parent.MonsterService)
local TavernBuilder = require(script.Parent.Parent.World.TavernBuilder)
local Greybox = require(script.Parent.Parent.World.Greybox)

type Profile = Types.PlayerProfile

type Customer = {
	k: string,
	def: Customers.Def,
	name: string,
	seat: number,
	pos: Vector3,
	path: { Vector3 }, -- remaining waypoints (consumed from the front)
	state: string, -- Enter | Wait | Eat | Leave
	budget: number,
	order: string?, -- dish id ordered from the menu
	request: string?, -- undiscovered dish id asked for in vague words
	phrase: string?,
	price: number,
	orderedAt: number,
	eatEnd: number,
	bubble: string?,
	bubbleUntil: number,
}

type Tav = {
	player: Player,
	base: CFrame,
	seats: { CFrame },
	customers: { Customer },
	nextSpawn: number,
	board: TextLabel?,
	ticket: TextLabel?,
}

local TICK = 0.25 -- simulation + Diners snapshot (4 Hz)
local WALK = 8 -- customer walking speed (studs/s)
local EAT_TIME = 15
local BUBBLE_TIME = 6
local MAX_MENU = 6
local FLOOR_Y = 1 -- floor top above the tavern base
local LOT_Y = 0.6 -- plot lot top (PlotService), the ground outside the door
local FRONT = -TavernBuilder.SIZE.Z / 2 -- front wall (door) z in tavern-local space
local MAX_PRICE_MULT = 4 -- menu prices are capped at 4x a dish's base price

local TavernService = {}
local taverns: { [Player]: Tav } = {}
local nextKey = 0
local rng = Random.new()

local function notify(player: Player, text: string, tone: string?)
	Net.Fire("Notify", player, text, tone or "info")
end

local function catOf(id: string): string?
	local d = Ingredients.byId[id]
	return if d then d.category else nil
end

local function pickLine(key: string): string
	local l = Customers.lines[key]
	if not l then
		return ""
	end
	return `{l.emote} {l.text[rng:NextInteger(1, #l.text)]}`
end

local function say(c: Customer, text: string)
	c.bubble = text
	c.bubbleUntil = os.clock() + BUBBLE_TIME
end

local function blankDay(day: number): Types.DaySummary
	return { day = day, sales = 0, tips = 0, wages = 0, rep = 0, served = 0, lost = 0 }
end

-- ===================== Reputation =====================

function TavernService.AddReputation(player: Player, delta: number)
	local data = DataService.Get(player)
	if not data or delta == 0 then
		return
	end
	local before = data.reputation
	data.reputation = math.max(0, math.floor(before + delta))
	data.tavern.today.rep += data.reputation - before
	DataService.Replicate(player, "reputation")
end

-- ===================== Layout =====================

local function at(t: Tav, x: number, y: number, z: number): Vector3
	return (t.base * CFrame.new(x, y, z)).Position
end

local function doorOut(t: Tav): Vector3
	return at(t, 0, LOT_Y, FRONT - 10)
end

-- Waypoints from outside the door to seat i, around the tables (models don't collide): step over
-- the sill, along the front aisle to the gap beside the seat's table column (on the door side),
-- up the gap, then into the chair from behind so the customer ends up facing the table.
-- Feet stay on the floor at the chair (the greybox customer has no sitting pose).
local function route(t: Tav, seat: number): { Vector3 }
	local tx, tz = TavernBuilder.tableAt(seat)
	local gx = if tx < 0 then tx + 7 else tx - 7
	local aisle = FRONT + 5
	return {
		at(t, 0, LOT_Y, FRONT - 1),
		at(t, 0, FLOOR_Y, FRONT + 0.5),
		at(t, 0, FLOOR_Y, aisle),
		at(t, gx, FLOOR_Y, aisle),
		at(t, gx, FLOOR_Y, tz - 7.75), -- centre of the gap between this chair and the table behind it
		at(t, tx, FLOOR_Y, tz - 7.75),
		at(t, tx, FLOOR_Y, tz - 5),
	}
end

local function freeSeat(t: Tav): number?
	local used: { [number]: boolean } = {}
	for _, c in t.customers do
		used[c.seat] = true
	end
	for i = 1, #t.seats do
		if not used[i] then
			return i
		end
	end
	return nil
end

-- ===================== Customers =====================

-- Back out the way they came: the waypoints already passed, in reverse, then the street.
local function leaveVia(t: Tav, c: Customer)
	local r = route(t, c.seat)
	local path = {}
	for i = #r - #c.path, 1, -1 do
		table.insert(path, r[i])
	end
	table.insert(path, doorOut(t))
	c.state = "Leave"
	c.path = path
end

local function pickArchetype(rep: number): Customers.Def?
	local total = 0
	for _, d in Customers.list do
		if rep >= d.minReputation then
			total += d.weight
		end
	end
	if total <= 0 then
		return nil
	end
	local r = rng:NextNumber() * total
	for _, d in Customers.list do
		if rep >= d.minReputation then
			r -= d.weight
			if r <= 0 then
				return d
			end
		end
	end
	return nil
end

local function spawnCustomer(t: Tav, def: Customers.Def): boolean
	local seat = freeSeat(t)
	if not seat then
		return false
	end
	nextKey += 1
	local first = Names.first[rng:NextInteger(1, #Names.first)]
	local c: Customer = {
		k = "cust" .. nextKey,
		def = def,
		name = if def.critic then def.name else `{first} the {def.name}`,
		seat = seat,
		pos = doorOut(t),
		path = route(t, seat),
		state = "Enter",
		budget = rng:NextInteger(def.budget[1], def.budget[2]),
		order = nil,
		request = nil,
		phrase = nil,
		price = 0,
		orderedAt = 0,
		eatEnd = 0,
		bubble = nil,
		bubbleUntil = 0,
	}
	table.insert(t.customers, c)
	if def.critic then
		notify(t.player, "A Food Critic just walked in! Their verdict will make or break your reputation.", "info")
	end
	return true
end

-- What one menu item would be served as: the best stored dish of that archetype, else the
-- Journal's best attempt. Returns the expected score and its fair value.
local function expected(data: Profile, dishId: string): (number, number)
	local dish = Dishes.byId[dishId]
	local bestScore, fair = -1, dish.basePrice
	for _, item in data.dishes do
		if item.dish == dishId and item.score > bestScore then
			bestScore, fair = item.score, item.value
		end
	end
	if bestScore < 0 then
		local e = data.journal[dishId]
		bestScore = if e then e.bestScore else 50
		fair = dish.basePrice * (Cook.GRADE_MULT[if e then e.bestGrade else "B"] or 1)
	end
	return bestScore, math.max(1, fair)
end

local function menuPrice(data: Profile, dishId: string): number
	local dish = Dishes.byId[dishId]
	return data.tavern.prices[dishId] or (if dish then dish.basePrice else 1)
end

-- Seated: ask for an undiscovered dish (a clue) or choose from the menu.
local function order(t: Tav, c: Customer, data: Profile)
	local now = os.clock()
	if c.def.requestChance > 0 and rng:NextNumber() < c.def.requestChance then
		local pool = {}
		for _, d in Dishes.list do
			if not data.journal[d.id] and (c.def.tiers[d.tier] or 0) >= 0.3 then
				table.insert(pool, d)
			end
		end
		if #pool > 0 then
			local d = pool[rng:NextInteger(1, #pool)]
			c.request = d.id
			c.phrase = Tavern.requestPhrase(d, Customers.request, catOf, rng:NextInteger(1, #Customers.request.templates))
			c.state, c.orderedAt = "Wait", now
			say(c, "💬 A special request!")
			local hint = RecipeService.RevealHint(t.player, nil, d.id)
			notify(t.player, `{c.name} asks: "{c.phrase}"` .. (if hint then " (New clue in your Journal.)" else ""), "info")
			return
		end
	end
	local ids, offers = {}, {}
	for _, id in data.tavern.menu do
		local dish = Dishes.byId[id]
		if dish then
			local score, fair = expected(data, id)
			table.insert(ids, id)
			table.insert(offers, { price = menuPrice(data, id), fair = fair, score = score, flavor = dish.flavor, tier = dish.tier })
		end
	end
	local idx = Tavern.choose(c.def.likes, c.def.tiers, c.budget, offers, function()
		return rng:NextNumber()
	end)
	if not idx then
		say(c, pickLine("nothing"))
		data.tavern.today.lost += 1
		leaveVia(t, c)
		return
	end
	c.order = ids[idx]
	c.price = offers[idx].price
	c.state, c.orderedAt = "Wait", now
	say(c, "🗒 " .. Dishes.byId[ids[idx]].name)
end

local function walk(c: Customer, dt: number)
	local step = WALK * dt
	while step > 0 and #c.path > 0 do
		local target = c.path[1]
		local delta = target - c.pos
		local d = delta.Magnitude
		if d <= step then
			c.pos = target
			step -= d
			table.remove(c.path, 1)
		else
			c.pos += delta.Unit * step
			step = 0
		end
	end
end

local function tickTavern(t: Tav, dt: number, now: number)
	local data = DataService.Get(t.player)
	if not data then
		return
	end
	for i = #t.customers, 1, -1 do
		local c = t.customers[i]
		walk(c, dt)
		if c.state == "Enter" and #c.path == 0 then
			order(t, c, data)
		elseif c.state == "Wait" and now - c.orderedAt > c.def.patience then
			say(c, pickLine("walkout"))
			data.tavern.today.lost += 1
			TavernService.AddReputation(t.player, Tavern.walkoutRep(c.def.repWeight))
			notify(t.player, `{c.name} gave up waiting and left.`, "bad")
			leaveVia(t, c)
		elseif c.state == "Eat" and now >= c.eatEnd then
			leaveVia(t, c)
		elseif c.state == "Leave" and #c.path == 0 then
			table.remove(t.customers, i)
		end
	end
	local phase = Tavern.phase(data.tavern.clock)
	if phase == "Open" and #data.tavern.menu > 0 and now >= t.nextSpawn then
		t.nextSpawn = now + Tavern.spawnInterval(data.reputation) * (0.75 + rng:NextNumber() * 0.5)
		local def = pickArchetype(data.reputation)
		if def then
			spawnCustomer(t, def)
		end
	end
end

-- Closing time: everyone not already eating leaves, without any reputation penalty.
local function closeDoors(t: Tav)
	for _, c in t.customers do
		if c.state == "Enter" or c.state == "Wait" then
			say(c, pickLine("closing"))
			leaveVia(t, c)
		end
	end
end

-- ===================== Serving =====================

local function serve(player: Player, key: string, dishUid: string)
	local t = taverns[player]
	local data = DataService.Get(player)
	if not t or not data then
		return
	end
	if not PlotService.InOwnPlot(player) then
		notify(player, "Serve from your own tavern.", "bad")
		return
	end
	local c: Customer? = nil
	for _, x in t.customers do
		if x.k == key then
			c = x
		end
	end
	if not c or c.state ~= "Wait" then
		return
	end
	local item: Types.DishItem? = nil
	local index = 0
	for i, d in data.dishes do
		if d.uid == dishUid then
			item, index = d, i
		end
	end
	if not item then
		return
	end
	if c.order and item.dish ~= c.order then
		notify(player, `{c.name} ordered {Dishes.byId[c.order].name}.`, "bad")
		return
	end
	table.remove(data.dishes, index)
	DataService.Replicate(player, "dishes")

	local dish = Dishes.byId[item.dish]
	local now = os.clock()
	local price = if c.order then c.price elseif dish and table.find(data.tavern.menu, item.dish) then menuPrice(data, item.dish) else item.value
	local fair = math.max(1, item.value)
	local ratio = price / fair
	local temp = Tavern.dishTemp(item.servedTemp, item.platedAt, os.time())
	local parts: Tavern.Parts = {
		quality = item.score / 100,
		pref = if dish then Tavern.prefMatch(c.def.likes, dish.flavor) else 0.3,
		temp = Cook.tempScore(temp, if dish then dish.serveTemp else 60),
		wait = 1 - math.clamp((now - c.orderedAt) / c.def.patience, 0, 1),
		price = Tavern.priceScore(ratio),
	}
	local want = if c.request then Dishes.byId[c.request] else nil
	local met = want ~= nil and dish ~= nil and Tavern.requestMatch(want, dish, Customers.request, catOf)
	local sat = Tavern.satisfaction(parts, met)
	local paid, tip = Tavern.payment(price, sat, c.def.tip, met)
	local rep = Tavern.repDelta(sat, ratio, c.def.repWeight)

	DataService.AddGold(player, paid + tip)
	local today = data.tavern.today
	today.sales += paid
	today.tips += tip
	today.served += 1
	TavernService.AddReputation(player, rep)

	local line = if met then pickLine("request") else pickLine(Tavern.reaction(sat, parts))
	say(c, line)
	c.state = "Eat"
	c.eatEnd = now + EAT_TIME
	local repText = if rep >= 0 then `+{rep}` else tostring(rep)
	if c.def.critic then
		local stars = math.clamp(math.floor(sat * 5 + 0.5), 1, 5)
		notify(player, `The Food Critic's verdict: {string.rep("★", stars)}{string.rep("☆", 5 - stars)} "{line}" ({repText} reputation)`, if rep >= 0 then "good" else "bad")
	else
		local extra = if met then " Request fulfilled!" elseif c.request then " (not what they asked for)" else ""
		notify(player, `{c.name}: {line}  +{paid}g` .. (if tip > 0 then ` +{tip}g tip` else "") .. ` · {repText} rep · {math.floor(temp)}°C.{extra}`, if sat >= 0.6 then "good" elseif sat < 0.4 then "bad" else "info")
	end
	DataService.Replicate(player, "tavern")
end

-- ===================== Day cycle =====================

local function onOpen(player: Player, data: Profile)
	local t = taverns[player]
	if t then
		t.nextSpawn = os.clock() + 4
	end
	if #data.tavern.menu == 0 then
		notify(player, "Doors are open, but your menu is empty - no customers will come. Set it at the Menu Board during prep.", "bad")
	elseif not t then
		notify(player, "The tavern day has begun - claim a plot to open your doors.", "info")
	else
		notify(player, `Day {data.tavern.day}: doors are open! Serve orders from the Pass.`, "good")
	end
end

local function endDay(player: Player, data: Profile)
	local tv = data.tavern
	local t = taverns[player]
	if t then
		closeDoors(t)
	end
	local wages = GuildService.PayWages(player, data, tv.day)
	local summary = tv.today
	summary.day = tv.day
	summary.wages = wages
	tv.last = summary
	tv.day += 1
	tv.clock = 0
	tv.today = blankDay(tv.day)
	DataService.Replicate(player, "tavern")
	notify(player, `Day {summary.day} closed: {summary.served} served, {summary.sales}g sales + {summary.tips}g tips, wages {wages}g, reputation {if summary.rep >= 0 then "+" else ""}{summary.rep}. Prep for day {tv.day}!`, "good")
end

local function advance(player: Player, data: Profile, dt: number)
	local tv = data.tavern
	local before = Tavern.phase(tv.clock)
	tv.clock += dt
	if tv.clock >= Tavern.DAY then
		endDay(player, data)
		return
	end
	if before == "Prep" and Tavern.phase(tv.clock) == "Open" then
		onOpen(player, data)
	end
end

-- ===================== Board, ticket, state =====================

local function surfaceLabel(part: BasePart, face: Enum.NormalId): TextLabel
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.CanvasSize = Vector2.new(500, 400)
	g.LightInfluence = 0.3
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromRGB(250, 238, 215)
	l.Font = Enum.Font.Merriweather
	l.TextScaled = true
	l.TextWrapped = true
	l.Text = ""
	l.Parent = g
	g.Parent = part
	return l
end

local function boardText(data: Profile): string
	local phase, left = Tavern.phase(data.tavern.clock)
	local lines = { `~ Day {data.tavern.day} Menu ~` }
	for _, id in data.tavern.menu do
		local d = Dishes.byId[id]
		if d then
			table.insert(lines, `{d.name} - {menuPrice(data, id)}g`)
		end
	end
	if #data.tavern.menu == 0 then
		table.insert(lines, "(nothing yet)")
	end
	table.insert(lines, if phase == "Prep" then `Opens in {math.ceil(left / 60)} min` else "Now serving")
	return table.concat(lines, "\n")
end

local function ticketText(t: Tav): string
	local lines = {}
	local now = os.clock()
	for _, c in t.customers do
		if c.state == "Wait" then
			local want = if c.order then Dishes.byId[c.order].name else "Special request"
			table.insert(lines, `{c.name}: {want} ({math.max(0, math.ceil(c.def.patience - (now - c.orderedAt)))}s)`)
		end
	end
	return if #lines == 0 then "" else "ORDERS\n" .. table.concat(lines, "\n")
end

local function pushState(player: Player, data: Profile)
	local t = taverns[player]
	local phase, left = Tavern.phase(data.tavern.clock)
	local orders = {}
	local now = os.clock()
	if t then
		for _, c in t.customers do
			if c.state == "Wait" then
				table.insert(orders, {
					k = c.k,
					who = c.name,
					dish = c.order,
					request = c.phrase,
					price = c.price,
					left = math.max(0, math.ceil(c.def.patience - (now - c.orderedAt))),
					patience = c.def.patience,
				})
			end
		end
	end
	local _, tier = Tavern.tier(data.reputation, Customers.tiers)
	Net.Fire("TavernState", player, {
		day = data.tavern.day,
		phase = phase,
		left = math.ceil(left),
		hasPlot = t ~= nil,
		seats = if t then #t.seats else 0,
		diners = if t then #t.customers else 0,
		orders = orders,
		tier = tier.name,
	})
	if t then
		local board = t.board
		if board then
			board.Text = boardText(data)
		end
		local ticket = t.ticket
		if ticket then
			ticket.Text = ticketText(t)
		end
	end
end

local function dinersSnapshot(): { any }
	local out = {}
	local now = os.clock()
	for _, t in taverns do
		for _, c in t.customers do
			local s = ""
			if c.bubble and now < c.bubbleUntil then
				s = c.bubble
			elseif c.state == "Wait" then
				s = "⏳ " .. (if c.order then Dishes.byId[c.order].name else "a special request")
			elseif c.state == "Eat" then
				s = "🍽 eating"
			end
			table.insert(out, { k = c.k, c = c.def.id, n = c.name, x = c.pos.X, y = c.pos.Y, z = c.pos.Z, s = s })
		end
	end
	return out
end

-- ===================== Plot hooks =====================

local function prompt(parent: Instance, action: string, object: string, onTrigger: (Player) -> (), alt: boolean?)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	if alt then
		p.KeyboardKeyCode = Enum.KeyCode.F
		p.GamepadKeyCode = Enum.KeyCode.ButtonY
		p.UIOffset = Vector2.new(0, 80)
	end
	p.Parent = parent
	p.Triggered:Connect(onTrigger)
end

local function onClaimed(player: Player, plot: PlotService.Plot)
	local tavern = plot.tavern
	local stations = tavern and tavern:FindFirstChild("Stations")
	local seatsFolder = tavern and tavern:FindFirstChild("Seats")
	if not tavern or not stations then
		return
	end
	local t = taverns[player]
	if not t then
		t = { player = player, base = TavernBuilder.Base(plot.cf), seats = {}, customers = {}, nextSpawn = os.clock() + 4, board = nil, ticket = nil }
		taverns[player] = t
	end
	local tav = t :: Tav
	-- Rebuilt (an upgrade): re-read the seats; customers keep their seat numbers (seats only grow).
	tav.base = TavernBuilder.Base(plot.cf)
	tav.seats = {}
	if seatsFolder then
		local i = 1
		while true do
			local s = seatsFolder:FindFirstChild("Seat" .. i)
			if not s or not s:IsA("BasePart") then
				break
			end
			table.insert(tav.seats, s.CFrame)
			i += 1
		end
	end
	local function ownerOnly(panel: string): (Player) -> ()
		return function(who: Player)
			if who ~= player then
				notify(who, "That's not your tavern.", "bad")
				return
			end
			Net.Fire("OpenPanel", player, panel)
			local data = DataService.Get(player)
			if data then
				pushState(player, data)
			end
		end
	end
	local board = stations:FindFirstChild("MenuBoard")
	if board and board:IsA("BasePart") then
		tav.board = surfaceLabel(board, Enum.NormalId.Front)
		prompt(board, "Set Menu", "Menu Board", ownerOnly("Menu"))
	end
	local ledger = stations:FindFirstChild("Ledger")
	if ledger then
		prompt(ledger, "Open Ledger", "Ledger", ownerOnly("Ledger"))
	end
	local pass = stations:FindFirstChild("Pass")
	if pass and pass:IsA("BasePart") then
		prompt(pass, "Serve Orders", "Pass", ownerOnly("Pass"), true)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(420, 180)
		bb.StudsOffset = Vector3.new(0, 5, 0)
		bb.MaxDistance = 80
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.TextColor3 = Color3.fromRGB(255, 225, 150)
		l.TextStrokeTransparency = 0.3
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.TextYAlignment = Enum.TextYAlignment.Bottom
		l.Text = ""
		l.Parent = bb
		bb.Parent = pass
		tav.ticket = l
	end
	local data = DataService.Get(player)
	if data then
		pushState(player, data)
	end
end

-- ===================== Lifecycle =====================

local function greyboxCustomer(): Model
	local m = Instance.new("Model")
	Greybox.part(m, "Body", Vector3.new(2.2, 3.6, 1.5), CFrame.new(0, 1.8, 0), Color3.fromRGB(200, 200, 200))
	Greybox.part(m, "Head", Vector3.new(1.7, 1.7, 1.7), CFrame.new(0, 4.5, 0), Color3.fromRGB(240, 200, 160), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	return m
end

function TavernService.Init()
	MonsterService.Template("Customer", "Props.Customer", greyboxCustomer)

	Net.On("ServeDish", serve)

	Net.On("MenuSet", function(player, ids: { any })
		local data = DataService.Get(player)
		if not data or not PlotService.InOwnPlot(player) then
			return
		end
		if Tavern.phase(data.tavern.clock) ~= "Prep" then
			notify(player, "The menu can only change during prep.", "bad")
			return
		end
		local menu, seen = {}, {}
		for _, id in ids do
			if type(id) ~= "string" or seen[id] or not Dishes.byId[id] or not data.journal[id] then
				return
			end
			seen[id] = true
			table.insert(menu, id)
		end
		if #menu > MAX_MENU then
			notify(player, `At most {MAX_MENU} dishes on the menu.`, "bad")
			return
		end
		data.tavern.menu = menu
		DataService.Replicate(player, "tavern")
		pushState(player, data)
	end)

	Net.On("PriceSet", function(player, id: string, price: number)
		local data = DataService.Get(player)
		local dish = Dishes.byId[id]
		if not data or not dish or not data.journal[id] or not PlotService.InOwnPlot(player) then
			return
		end
		if Tavern.phase(data.tavern.clock) ~= "Prep" then
			notify(player, "Prices can only change during prep.", "bad")
			return
		end
		data.tavern.prices[id] = math.clamp(math.floor(price), 1, dish.basePrice * MAX_PRICE_MULT)
		DataService.Replicate(player, "tavern")
		pushState(player, data)
	end)

	Net.On("BuyUpgrade", function(player, id: string)
		local data = DataService.Get(player)
		local u = Upgrades.byId[id]
		if not data or not u or not PlotService.InOwnPlot(player) then
			return
		end
		if data.tavern.upgrades[id] then
			notify(player, "You already own that.", "info")
			return
		end
		if data.reputation < u.reputation then
			notify(player, `{u.name} needs {u.reputation} reputation (you have {data.reputation}).`, "bad")
			return
		end
		if not DataService.AddGold(player, -u.cost) then
			notify(player, `{u.name} costs {u.cost}g.`, "bad")
			return
		end
		data.tavern.upgrades[id] = true
		DataService.Replicate(player, "tavern")
		PlotService.Rebuild(player)
		notify(player, `{u.name} built! {u.desc}`, "good")
	end)
end

-- Debug hooks (DebugService checks Studio before calling these).
function TavernService.DebugDay(player: Player, mode: string)
	local data = DataService.Get(player)
	if not data then
		return
	end
	if mode == "open" then
		if Tavern.phase(data.tavern.clock) == "Prep" then
			data.tavern.clock = Tavern.PREP
			onOpen(player, data)
		end
	elseif mode == "prep" then
		endDay(player, data)
	end
	pushState(player, data)
end

function TavernService.DebugCustomer(player: Player, id: string): boolean
	local t = taverns[player]
	local def = Customers.byId[id]
	return t ~= nil and def ~= nil and spawnCustomer(t, def)
end

function TavernService.Start()
	PlotService.OnClaimed(onClaimed)
	-- Leaving (or losing the plot): customers simply vanish; no reputation is lost.
	PlotService.OnReleased(function(player)
		taverns[player] = nil
	end)

	task.spawn(function()
		local acc = 0
		local wasEmpty = true
		while true do
			local dt = task.wait(TICK)
			acc += dt
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local data = DataService.Get(player)
				if data then
					local ok, err = pcall(advance :: any, player, data, dt)
					if not ok then
						warn("[Tavern] day error: " .. tostring(err))
					end
				end
			end
			for _, t in taverns do
				local ok, err = pcall(tickTavern :: any, t, dt, now)
				if not ok then
					warn("[Tavern] tick error: " .. tostring(err))
				end
			end
			local snap = dinersSnapshot()
			if #snap > 0 or not wasEmpty then
				Net.FireAll("Diners", snap)
			end
			wasEmpty = #snap == 0
			if acc >= 1 then
				acc = 0
				for _, player in Players:GetPlayers() do
					local data = DataService.Get(player)
					if data then
						pushState(player, data)
					end
				end
			end
		end
	end)
end

return TavernService
