--!strict
-- Expeditions into Thornwood Vale (P4: gathering only; monsters/combat are P5, PvP P7).
-- One live party per player. Each adventurer is a lightweight anchored pawn (no Humanoid) driven
-- by a server FSM ticked every 0.5 s: Travel -> Seek -> ToNode -> Gather -> ... -> Return -> Arrived.
-- Paths come from PathfindingService (water volumes are impassable) and are cached by grid cell.
-- The bag is persisted in profile.expedition so a crash never loses loot.
-- Leaving the server returns the party immediately with what it carried; the offline
-- simulation that keeps it gathering while you're away is P8.

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Adv = require(ReplicatedStorage.Shared.Expedition.Adv)
local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local LootTables = require(ReplicatedStorage.Shared.Data.LootTables)
local Zones = require(ReplicatedStorage.Shared.Data.Zones)
local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout)
local Types = require(ReplicatedStorage.Shared.Types)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local GuildService = require(script.Parent.GuildService)
local PlotService = require(script.Parent.PlotService)
local WorldService = require(script.Parent.WorldService)
local AssetLoader = require(script.Parent.Parent.World.AssetLoader)

type Profile = Types.PlayerProfile
type Node = { id: string, zone: string, kind: string, loot: string, respawn: number, pos: Vector3, marker: Instance, availableAt: number, claimedBy: string? }

type Pawn = {
	adv: Types.Adventurer,
	model: Model,
	label: TextLabel,
	pos: Vector3,
	state: string,
	path: { Vector3 }?,
	wp: number,
	pathing: boolean,
	node: Node?,
	gatherEnd: number,
	idleUntil: number,
	buffMult: number,
	buffUntil: number,
	derived: Adv.Derived,
}

type Party = {
	player: Player,
	data: Profile,
	exp: Types.PartyExpedition,
	pawns: { Pawn },
	capacity: number,
	returning: boolean,
	reason: string,
	folder: Folder,
}

local AI_TICK = 0.5
local PAWN_Y = 2.5
local MIN_STAMINA_TO_DISPATCH = 20
local MAX_RATIONS = 8
local WAYGATE_RANGE = 60
local CACHE_CELL = 24
local CACHE_MAX = 300
-- Ration buff by dish grade: gather speed multiplier for 5 minutes, plus morale.
local RATION_BUFF: { [string]: { speed: number, morale: number } } = {
	S = { speed = 1.25, morale = 30 },
	A = { speed = 1.18, morale = 24 },
	B = { speed = 1.12, morale = 18 },
	C = { speed = 1.06, morale = 12 },
	D = { speed = 1.03, morale = 8 },
	F = { speed = 1.0, morale = 4 },
}
local GRADE_RANK = { S = 6, A = 5, B = 4, C = 3, D = 2, F = 1 }

local ExpeditionService = {}
local parties: { [Player]: Party } = {}
local nodes: { Node } = {}
local nodesByZone: { [string]: { Node } } = {}
local pathCache: { [string]: { Vector3 } } = {}
local cacheSize = 0

local function notify(player: Player, text: string, tone: string?)
	Net.Fire("Notify", player, text, tone or "info")
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, PAWN_Y, v.Z)
end

-- ===================== Pathfinding =====================

local function cellKey(a: Vector3, b: Vector3): string
	return string.format("%d,%d>%d,%d", a.X // CACHE_CELL, a.Z // CACHE_CELL, b.X // CACHE_CELL, b.Z // CACHE_CELL)
end

local function requestPath(p: Pawn, target: Vector3)
	local from, to = p.pos, flat(target)
	local key = cellKey(from, to)
	local cached = pathCache[key]
	if cached then
		local path = table.clone(cached)
		path[#path] = to
		p.path, p.wp = path, 1
		return
	end
	p.pathing = true
	task.spawn(function()
		local path = PathfindingService:CreatePath({
			AgentRadius = 2,
			AgentHeight = 5,
			AgentCanJump = false,
			WaypointSpacing = 10,
			Costs = { Water = math.huge },
		})
		local ok = pcall(function()
			path:ComputeAsync(Vector3.new(from.X, 3, from.Z), Vector3.new(to.X, 3, to.Z))
		end)
		local points: { Vector3 } = {}
		if ok and path.Status == Enum.PathStatus.Success then
			for _, w in path:GetWaypoints() do
				table.insert(points, flat(w.Position))
			end
			if cacheSize >= CACHE_MAX then
				table.clear(pathCache)
				cacheSize = 0
			end
			pathCache[key] = points
			cacheSize += 1
		else
			points = { to } -- no route found: walk straight (greybox terrain is flat)
		end
		local copy = table.clone(points)
		copy[#copy] = to
		p.path, p.wp = copy, 1
		p.pathing = false
	end)
end

local function arrived(p: Pawn): boolean
	return not p.pathing and p.path == nil
end

-- ===================== Pawns =====================

local function makePawn(folder: Folder, a: Types.Adventurer, pos: Vector3): (Model, TextLabel)
	local class = Classes.byId[a.class]
	local c = class and class.color or { 200, 200, 200 }
	local m = Instance.new("Model")
	m.Name = a.name
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(2.4, 4, 1.6)
	body.Color = Color3.fromRGB(c[1], c[2], c[3])
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.Parent = m
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(1.8, 1.8, 1.8)
	head.Color = Color3.fromRGB(240, 200, 160)
	head.Anchored = true
	head.CanCollide = false
	head.CanQuery = false
	head.CanTouch = false
	head.CFrame = CFrame.new(0, 2.9, 0)
	head.Parent = m
	m.PrimaryPart = body
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 50)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 150
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.4
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.Text = a.name
	l.Parent = bb
	bb.Parent = body
	m:PivotTo(CFrame.new(pos))
	m.Parent = folder
	return m, l
end

local function setState(p: Pawn, state: string)
	if p.state == state then
		return
	end
	p.state = state
	p.label.Text = `{p.adv.name}\n{state}`
end

local function releaseNode(p: Pawn)
	local n = p.node
	if n and n.claimedBy == p.adv.id then
		n.claimedBy = nil
	end
	p.node = nil
end

-- ===================== Bag =====================

local function bagWeight(exp: Types.PartyExpedition): number
	local w = 0
	for _, s in exp.bag do
		local d = Ingredients.byId[s.id]
		w += (if d then d.weight else 0) * s.n
	end
	return w
end

local function addToBag(exp: Types.PartyExpedition, id: string, q: number, n: number)
	local now = os.time()
	for _, s in exp.bag do
		if s.id == id and s.q == q and now - s.t <= 600 then
			s.n += n
			return
		end
	end
	table.insert(exp.bag, { uid = "", id = id, q = q, t = now, n = n, s = "Pantry" })
end

-- ===================== Summary for the client =====================

local function summary(party: Party): any
	local members = {}
	for _, p in party.pawns do
		local a = p.adv
		table.insert(members, {
			id = a.id,
			name = a.name,
			class = a.class,
			level = a.level,
			state = p.state,
			stamina = math.floor(a.stamina),
			hunger = math.floor(a.hunger),
			morale = math.floor(a.morale),
			buff = if os.clock() < p.buffUntil then p.buffMult else 1,
		})
	end
	local bag = {}
	for _, s in party.exp.bag do
		local d = Ingredients.byId[s.id]
		table.insert(bag, { name = if d then d.name else s.id, q = s.q, n = s.n })
	end
	local zone = Zones.byId[party.exp.zone]
	return {
		zone = if zone then zone.name else party.exp.zone,
		focus = party.exp.focus,
		elapsed = os.time() - party.exp.startedAt,
		returning = party.returning,
		weight = math.floor(bagWeight(party.exp) * 10) / 10,
		capacity = math.floor(party.capacity),
		rations = #party.exp.rations,
		members = members,
		bag = bag,
		log = party.exp.log,
	}
end

local function log(party: Party, text: string)
	table.insert(party.exp.log, text)
	while #party.exp.log > 8 do
		table.remove(party.exp.log, 1)
	end
end

-- ===================== Finishing =====================

-- Moves an expedition's bag into the pantry, returns unused rations, grants completion XP.
-- Works on the persisted record alone, so it also recovers expeditions left by a crash.
local function deposit(player: Player, data: Profile, exp: Types.PartyExpedition, reason: string)
	local lost = 0
	for _, s in exp.bag do
		local def = Ingredients.byId[s.id]
		if def and def.pinchesPerUnit then
			data.pinches[s.id] = (data.pinches[s.id] or 0) + def.pinchesPerUnit * s.n
		elseif not InventoryService.addStack(data, { uid = "", id = s.id, q = s.q, t = s.t, n = s.n, s = "Pantry" }) then
			lost += s.n
		end
	end
	for k, v in exp.materials do
		data.materials[k] = (data.materials[k] or 0) + v
	end
	for _, d in exp.rations do
		table.insert(data.dishes, d)
	end
	-- Completion XP: 10 per minute out, capped at 200 per adventurer.
	local minutes = math.max(0, os.time() - exp.startedAt) / 60
	local bonus = math.min(200, math.floor(minutes * 10))
	for _, id in exp.members do
		local _, a = GuildService.Find(data, id)
		if a and bonus > 0 then
			Adv.addXp(a, bonus, GuildService.Defs)
		end
	end
	data.expedition = nil
	local items = 0
	for _, s in exp.bag do
		items += s.n
	end
	DataService.Replicate(player, "pantry", "pinches", "dishes", "roster", "expedition", "materials")
	notify(player, `Party back ({reason}): {items} items stored in your pantry, +{bonus} XP each.` .. (if lost > 0 then ` {lost} items didn't fit!` else ""), "good")
end

local function finish(party: Party, reason: string)
	parties[party.player] = nil
	for _, p in party.pawns do
		releaseNode(p)
	end
	party.folder:Destroy()
	deposit(party.player, party.data, party.exp, reason)
	Net.Fire("ExpeditionState", party.player, false)
end

local function startReturn(party: Party, reason: string)
	if party.returning then
		return
	end
	party.returning = true
	party.reason = reason
	log(party, "Heading back: " .. reason)
	for _, p in party.pawns do
		releaseNode(p)
		setState(p, "Return")
		p.path = nil
		requestPath(p, WorldService.Vale.arrival)
	end
end

-- ===================== FSM =====================

local function pickNode(party: Party, p: Pawn): Node?
	local now = os.clock()
	local wantKind = party.exp.focus
	local best, bestD = nil, math.huge
	local fallback, fallbackD = nil, math.huge
	for _, n in (nodesByZone[party.exp.zone] or {}) :: { Node } do
		if n.claimedBy == nil and now >= n.availableAt then
			local d = (n.pos - p.pos).Magnitude
			if n.kind == wantKind then
				if d < bestD then
					best, bestD = n, d
				end
			elseif d < fallbackD then
				fallback, fallbackD = n, d
			end
		end
	end
	return best or fallback
end

local function eat(party: Party, p: Pawn)
	local a = p.adv
	local bestI, bestRank = nil, 0
	for i, d in party.exp.rations do
		local r = GRADE_RANK[d.grade] or 1
		if r > bestRank then
			bestI, bestRank = i, r
		end
	end
	if not bestI then
		return
	end
	local dish = table.remove(party.exp.rations, bestI) :: Types.DishItem
	local buff = RATION_BUFF[dish.grade] or RATION_BUFF.F
	a.hunger = 0
	a.morale = math.min(100, a.morale + buff.morale * p.derived.rationMorale)
	a.stamina = math.min(100, a.stamina + 25)
	p.buffMult = buff.speed
	p.buffUntil = os.clock() + 300
	log(party, `{a.name} ate {dish.name} ({dish.grade}).`)
end

local function gatherOnce(party: Party, p: Pawn, n: Node)
	local lt = LootTables[n.loot]
	local zone = Zones.byId[n.zone]
	if not lt or not zone then
		return
	end
	local a = p.adv
	local power = p.derived.gatherPower[lt.skill] or 1
	local roll = Adv.rollGather(function()
		return math.random()
	end, lt, power, zone.tier, p.derived.quality[lt.skill] or 0, p.derived.yield[lt.skill] or 0)
	local def = Ingredients.byId[roll.id]
	local unit = if def then def.weight else 0.1
	local room = party.capacity - bagWeight(party.exp)
	local count = math.min(roll.n, math.floor(room / math.max(unit, 0.01)))
	if count > 0 then
		addToBag(party.exp, roll.id, roll.q, count)
		log(party, `{a.name}: {count}x {if def then def.name else roll.id} ({string.rep("*", roll.q)})`)
	end
	n.availableAt = os.clock() + n.respawn
	n.claimedBy = nil
	AssetLoader.Fade(n.marker, 0.7)
	local skillUps = Adv.addSkillXp(a, lt.skill, lt.xp, GuildService.Defs)
	local levelUps = Adv.addXp(a, lt.xp * 0.5, GuildService.Defs)
	if skillUps > 0 then
		notify(party.player, `{a.name}'s {lt.skill} rose to {a.skills[lt.skill].level}!`, "good")
	end
	if levelUps > 0 then
		notify(party.player, `{a.name} reached level {a.level}!`, "good")
		p.derived = GuildService.Derived(party.data, a)
	end
	a.stamina = math.max(0, a.stamina - 4 * p.derived.staminaUse)
	if count < roll.n then
		startReturn(party, "the bag is full")
	end
end

local function scout(party: Party, p: Pawn)
	local s, _, _ = Adv.totals(p.adv, GuildService.Defs, GuildService.GearOf(party.data))
	local radius = 60 + (s.PER or 0) * 3
	for _, n in (nodesByZone[party.exp.zone] or {}) :: { Node } do
		if not party.data.scouted[n.id] and (n.pos - p.pos).Magnitude <= radius then
			party.data.scouted[n.id] = true
		end
	end
end

local function tickPawn(party: Party, p: Pawn, now: number)
	local a = p.adv
	-- Needs: hunger fills in ~10 min, morale drains ~1/min (3x faster while starving).
	a.hunger = math.min(100, a.hunger + (100 / 600) * AI_TICK * p.derived.hungerRate)
	if a.hunger >= 60 and #party.exp.rations > 0 then
		eat(party, p)
	end
	local starving = a.hunger >= 90
	a.morale = math.max(1, a.morale - (1 / 60) * AI_TICK * p.derived.moraleDecay * (if starving then 3 else 1))

	local state = p.state
	if state == "Travel" then
		if arrived(p) then
			setState(p, "Seek")
		end
	elseif state == "Seek" or state == "Idle" then
		if state == "Idle" and now < p.idleUntil then
			return
		end
		if a.stamina <= 0 then
			setState(p, "Exhausted")
			log(party, `{a.name} is exhausted and heads back.`)
			requestPath(p, WorldService.Vale.arrival)
			return
		end
		local n = pickNode(party, p)
		if n then
			n.claimedBy = a.id
			p.node = n
			setState(p, "ToNode")
			local dir = (p.pos - n.pos)
			local off = if dir.Magnitude > 0.1 then Vector3.new(dir.X, 0, dir.Z).Unit * 5 else Vector3.new(5, 0, 0)
			requestPath(p, n.pos + off)
		else
			setState(p, "Idle")
			p.idleUntil = now + 3
		end
	elseif state == "ToNode" then
		if arrived(p) then
			local n = p.node
			local lt = n and LootTables[n.loot]
			if not n or not lt then
				setState(p, "Seek")
				return
			end
			local speed = (p.derived.gatherSpeed[lt.skill] or 1) * (if now < p.buffUntil then p.buffMult else 1) * (if starving then 0.8 else 1)
			p.gatherEnd = now + lt.time / speed
			setState(p, "Gather")
		end
	elseif state == "Gather" then
		local n = p.node
		if not n then
			setState(p, "Seek")
		elseif now >= p.gatherEnd then
			p.node = nil
			gatherOnce(party, p, n)
			if not party.returning then
				setState(p, "Seek")
			end
		end
	elseif state == "Return" or state == "Exhausted" then
		if arrived(p) then
			setState(p, if state == "Return" then "Arrived" else "Resting")
		end
	end
end

local function tickParty(party: Party)
	local now = os.clock()
	for _, p in party.pawns do
		tickPawn(party, p, now)
		scout(party, p)
	end
	-- Everyone exhausted/resting at the gate also ends the trip.
	local allHome, anyActive = true, false
	for _, p in party.pawns do
		if p.state ~= "Arrived" and p.state ~= "Resting" then
			allHome = false
		end
		if p.state ~= "Resting" and p.state ~= "Exhausted" then
			anyActive = true
		end
	end
	if not party.returning and not anyActive then
		startReturn(party, "everyone is exhausted")
	end
	if party.returning and allHome then
		finish(party, party.reason)
	end
end

-- Movement along waypoints every frame (cheap: at most 4 pawns per player).
local function moveParty(party: Party, dt: number)
	for _, p in party.pawns do
		local path = p.path
		if path then
			local step = p.derived.moveSpeed * dt
			while step > 0 and path do
				local target = path[p.wp]
				local delta = target - p.pos
				local d = delta.Magnitude
				if d <= step then
					p.pos = target
					step -= d
					p.wp += 1
					if p.wp > #path then
						p.path = nil
						path = nil
					end
				else
					p.pos += delta.Unit * step
					step = 0
				end
			end
			local look = if p.path then (p.path :: { Vector3 })[p.wp] else nil
			local cf = if look and (look - p.pos).Magnitude > 0.1 then CFrame.lookAt(p.pos, Vector3.new(look.X, p.pos.Y, look.Z)) else CFrame.new(p.pos) * p.model:GetPivot().Rotation
			p.model:PivotTo(cf)
		end
	end
end

-- ===================== Dispatch / recall =====================

local function nearWaygate(player: Player): boolean
	local hub = workspace:FindFirstChild("Hub")
	local anchors = hub and hub:FindFirstChild("Anchors")
	local a = anchors and anchors:FindFirstChild("Waygate") :: BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return a ~= nil and root ~= nil and (root.Position - a.Position).Magnitude <= WAYGATE_RANGE
end

local function dispatch(player: Player, zoneId: string, focus: string, rationUids: { any })
	local data = DataService.Get(player)
	local zone = Zones.byId[zoneId]
	if not data or not zone or not Adv.FOCUS_SKILL[focus] then
		return
	end
	if not nearWaygate(player) then
		notify(player, "Dispatch from the Waygate.", "bad")
		return
	end
	if data.expedition or parties[player] then
		notify(player, "Your party is already out.", "bad")
		return
	end
	if not zone.dispatchable then
		notify(player, `{zone.name} is too dangerous for now (Tier 3 opens in Phase 9).`, "bad")
		return
	end
	if #data.party == 0 then
		notify(player, "Your party is empty. Hire adventurers at the Guild Hall.", "bad")
		return
	end
	local members: { Types.Adventurer } = {}
	for _, id in data.party do
		local _, a = GuildService.Find(data, id)
		if a then
			if a.stamina < MIN_STAMINA_TO_DISPATCH then
				notify(player, `{a.name} is too tired to go (stamina {math.floor(a.stamina)}).`, "bad")
				return
			end
			table.insert(members, a)
		end
	end
	if #members == 0 or #rationUids > MAX_RATIONS then
		return
	end
	-- Pack rations (dishes leave the dish list while out; uneaten ones come back).
	local rations: { Types.DishItem } = {}
	for _, uid in rationUids do
		if type(uid) == "string" then
			for i, d in data.dishes do
				if d.uid == uid then
					table.insert(rations, table.remove(data.dishes, i) :: Types.DishItem)
					break
				end
			end
		end
	end
	local ids = {}
	for _, a in members do
		table.insert(ids, a.id)
	end
	local exp: Types.PartyExpedition = {
		id = string.sub(HttpService:GenerateGUID(false), 1, 8),
		members = ids,
		startedAt = os.time(),
		lastSimAt = os.time(),
		mode = "Live",
		focus = focus,
		stance = "Defensive",
		bag = {},
		materials = {},
		rations = rations,
		zone = zoneId,
		log = {},
	}
	data.expedition = exp

	local folder = Instance.new("Folder")
	folder.Name = "Party_" .. player.UserId
	folder.Parent = WorldService.Vale.folder
	local zoneLayout = Layout.Vale.zones[zoneId]
	local party: Party = { player = player, data = data, exp = exp, pawns = {}, capacity = 0, returning = false, reason = "", folder = folder }
	for i, a in members do
		local start = flat(WorldService.Vale.arrival + Vector3.new((i - 2.5) * 4, 0, 0))
		local model, label = makePawn(folder, a, start)
		local derived = GuildService.Derived(data, a)
		party.capacity += derived.carry
		local p: Pawn = {
			adv = a, model = model, label = label, pos = start, state = "", path = nil, wp = 1, pathing = false,
			node = nil, gatherEnd = 0, idleUntil = 0, buffMult = 1, buffUntil = 0, derived = derived,
		}
		setState(p, "Travel")
		-- Spread members around the zone entry so they fan out.
		local entry = zoneLayout.center + Vector3.new(math.random(-60, 60), 0, zoneLayout.size.Y / 2 - 60 + math.random(-20, 20))
		if zoneId == "MeadowEdge" then
			entry = zoneLayout.center + Vector3.new(math.random(-120, 120), 0, math.random(-80, 80))
		end
		requestPath(p, entry)
		table.insert(party.pawns, p)
	end
	parties[player] = party
	log(party, `Set out for {zone.name} (focus: {focus}).`)
	DataService.Replicate(player, "expedition", "dishes")
	notify(player, `Your party sets out for {zone.name}!`, "good")
end

function ExpeditionService.Recall(player: Player)
	local party = parties[player]
	if party then
		startReturn(party, "recalled")
		notify(player, "Recall signal sent - the party walks back to the Waygate.", "info")
	end
end

function ExpeditionService.Get(player: Player): any
	return parties[player]
end

-- Ends the live party immediately (leave / debug reset). deposit=false discards the bag.
function ExpeditionService.Abort(player: Player, depositLoot: boolean)
	local party = parties[player]
	if not party then
		return
	end
	if depositLoot then
		finish(party, "returned home")
	else
		parties[player] = nil
		for _, p in party.pawns do
			releaseNode(p)
		end
		party.folder:Destroy()
		Net.Fire("ExpeditionState", player, false)
	end
end

-- ===================== Lifecycle =====================

local function teleport(player: Player, pos: Vector3)
	local char = player.Character
	if not char then
		return
	end
	pcall(function()
		player:RequestStreamAroundAsync(pos)
	end)
	char:PivotTo(CFrame.new(pos + Vector3.new(0, 4, 0)))
end

function ExpeditionService.Init()
	Net.On("Dispatch", dispatch)
	Net.On("Recall", function(player)
		ExpeditionService.Recall(player)
	end)
end

function ExpeditionService.Start()
	for _, n in WorldService.Vale.nodes do
		local node: Node = { id = n.id, zone = n.zone, kind = n.kind, loot = n.loot, respawn = n.respawn, pos = n.pos, marker = n.marker, availableAt = 0, claimedBy = nil }
		table.insert(nodes, node)
		local list = nodesByZone[n.zone] or {}
		nodesByZone[n.zone] = list
		table.insert(list, node)
	end

	-- Waygate prompts: dispatch panel + walk into the Vale to watch.
	local anchors = workspace:WaitForChild("Hub"):WaitForChild("Anchors")
	local gate = anchors:WaitForChild("Waygate")
	local dp = Instance.new("ProximityPrompt")
	dp.ActionText = "Expedition"
	dp.ObjectText = "Waygate"
	dp.MaxActivationDistance = 14
	dp.RequiresLineOfSight = false
	dp.Parent = gate
	dp.Triggered:Connect(function(player)
		Net.Fire("OpenPanel", player, "Expedition")
		local party = parties[player]
		Net.Fire("ExpeditionState", player, if party then summary(party) else false)
	end)
	local ep = Instance.new("ProximityPrompt")
	ep.ActionText = "Enter Thornwood Vale"
	ep.ObjectText = "Waygate"
	ep.KeyboardKeyCode = Enum.KeyCode.F
	ep.GamepadKeyCode = Enum.KeyCode.ButtonY
	ep.UIOffset = Vector2.new(0, 80)
	ep.MaxActivationDistance = 14
	ep.RequiresLineOfSight = false
	ep.Parent = gate
	ep.Triggered:Connect(function(player)
		teleport(player, WorldService.Vale.arrival + Vector3.new(0, 0, -10))
	end)
	local back = WorldService.Vale.folder:WaitForChild("ReturnAnchor")
	local rp = Instance.new("ProximityPrompt")
	rp.ActionText = "Return to Emberhollow"
	rp.ObjectText = "Waygate"
	rp.MaxActivationDistance = 14
	rp.RequiresLineOfSight = false
	rp.Parent = back
	rp.Triggered:Connect(function(player)
		teleport(player, (gate :: BasePart).Position + Vector3.new(0, 0, 20))
	end)

	-- Temporary recall point at the tavern's scrying table (the Overview Map replaces it in P5).
	PlotService.OnClaimed(function(player, plot)
		local tavern = plot.tavern
		local st = tavern and tavern:FindFirstChild("Stations") and (tavern :: any).Stations:FindFirstChild("ScryingTable")
		if not st then
			return
		end
		local p = Instance.new("ProximityPrompt")
		p.ActionText = "Recall Party"
		p.ObjectText = "Scrying Table"
		p.MaxActivationDistance = 10
		p.RequiresLineOfSight = false
		p.Parent = st
		p.Triggered:Connect(function(who)
			if who == player then
				if parties[player] then
					ExpeditionService.Recall(player)
				else
					notify(player, "No party is out. Dispatch one from the Waygate.", "info")
				end
			end
		end)
	end)

	-- A persisted expedition with no live party (crash / server move) comes home with its bag.
	DataService.OnLoaded(function(player, data)
		local exp = data.expedition
		if exp and not parties[player] then
			deposit(player, data, exp, "recovered from your last session")
		end
	end)
	-- Leaving: the party returns instantly with what it carried (offline simulation is P8).
	DataService.OnReleasing(function(player)
		ExpeditionService.Abort(player, true)
	end)

	RunService.Heartbeat:Connect(function(dt)
		for _, party in parties do
			moveParty(party, dt)
		end
	end)
	task.spawn(function()
		local acc = 0
		while true do
			task.wait(AI_TICK)
			acc += AI_TICK
			local now = os.clock()
			for _, n in nodes do
				if n.availableAt > 0 and now >= n.availableAt then
					n.availableAt = 0
					AssetLoader.Fade(n.marker, 0)
				end
			end
			for player, party in parties do
				local ok, err = pcall(tickParty :: any, party)
				if not ok then
					warn("[Expedition] tick error: " .. tostring(err))
				end
				if acc >= 1 and parties[player] then
					Net.Fire("ExpeditionState", player, summary(party))
				end
			end
			if acc >= 1 then
				acc = 0
				for player in parties do
					DataService.Replicate(player, "roster")
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		-- Profile release already deposited; make sure no runtime state lingers.
		if parties[player] then
			ExpeditionService.Abort(player, false)
		end
	end)
end

return ExpeditionService
