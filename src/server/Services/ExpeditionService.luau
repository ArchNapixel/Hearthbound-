--!strict
-- Expeditions into Thornwood Vale: gathering (P4), monsters, combat and Overview Map commands (P5).
-- One live party per player. Each adventurer is a pawn: pure server data (no Instance) simulated at
-- 4 Hz. Positions, HP and hits stream to every client in the Field snapshot; FieldController
-- renders and interpolates the models, so the server never writes a CFrame per frame.
-- FSM: Travel -> Seek -> ToNode -> Gather -> ... -> Return -> Arrived, interrupted by
-- Fight / Flee / Revive / Downed, and by map commands (Move, Retreat, ToPack).
-- Paths come from PathfindingService (water volumes are impassable) and are cached by grid cell;
-- chases, flights and revives walk straight lines routed around the water (Expedition/Route). The bag is persisted in profile.expedition so a crash
-- never loses loot. Leaving returns the party with what it carried (after 30 s if it was in
-- combat in the last 30 s: the combat-log rule); offline simulation is P8.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Adv = require(ReplicatedStorage.Shared.Expedition.Adv)
local Combat = require(ReplicatedStorage.Shared.Expedition.Combat)
local Route = require(ReplicatedStorage.Shared.Expedition.Route)
local Consumables = require(ReplicatedStorage.Shared.Data.Consumables)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local LootTables = require(ReplicatedStorage.Shared.Data.LootTables)
local Monsters = require(ReplicatedStorage.Shared.Data.Monsters)
local Zones = require(ReplicatedStorage.Shared.Data.Zones)
local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout)
local Types = require(ReplicatedStorage.Shared.Types)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local GuildService = require(script.Parent.GuildService)
local PlotService = require(script.Parent.PlotService)
local WorldService = require(script.Parent.WorldService)
local MonsterService = require(script.Parent.MonsterService)
local Traits = require(ReplicatedStorage.Shared.Expedition.Traits)
local AssetLoader = require(script.Parent.Parent.World.AssetLoader)
local Greybox = require(script.Parent.Parent.World.Greybox)
local ValeBuilder = require(script.Parent.Parent.World.ValeBuilder)

type Profile = Types.PlayerProfile
type Monster = MonsterService.Monster
type Node = { id: string, zone: string, kind: string, loot: string, respawn: number, pos: Vector3, marker: Instance, availableAt: number, claimedBy: string? }

type Pawn = {
	key: string, -- adventurer id (also the Field snapshot key)
	adv: Types.Adventurer,
	party: Party,
	pos: Vector3,
	state: string,
	path: { Vector3 }?,
	wp: number,
	pathing: boolean,
	pathId: number, -- bumped whenever the route changes, so a late async path is discarded
	node: Node?,
	gatherEnd: number,
	idleUntil: number,
	buffMult: number,
	buffUntil: number,
	derived: Adv.Derived,
	perception: number,
	flee: number, -- trait/perk "flee" mod (Coward)
	interval: number, -- seconds between attacks
	hp: number,
	maxHp: number,
	out: boolean, -- knocked out: left the field
	bleedUntil: number,
	nextAttack: number,
	fight: Monster?,
	hitAt: number,
	hitBy: Monster?,
	fleeUntil: number,
	reviving: Pawn?,
	rescuer: Pawn?,
	reviveEnd: number,
	pack: MonsterService.Pack?,
	fx: { [string]: number }?, -- status end times (os.clock): slow, stagger, poison, bleed
	fxDmg: number?, -- fractional damage-over-time not yet applied
}

type Party = {
	player: Player,
	data: Profile,
	exp: Types.PartyExpedition,
	pawns: { Pawn },
	capacity: number,
	returning: boolean,
	reason: string,
	anchor: Vector3?, -- map waypoint: gathering prefers nodes near it
	calmUntil: number, -- after a retreat, no new fights until then
	lingering: boolean,
	finished: boolean,
	scoutDirty: boolean,
	scrollEnd: number, -- os.clock() when a Return Scroll channel completes (0 = not reading)
}

local TICK = 0.25 -- simulation + Field snapshot rate (4 Hz)
local PAWN_Y = 2.5
local MIN_STAMINA_TO_DISPATCH = 20
local MAX_RATIONS = 8
local WAYGATE_RANGE = 60
local CACHE_CELL = 24
local CACHE_MAX = 300
local LOG_LINES = 12
local HELP_RANGE = 35 -- Defensive/Aggressive adventurers help allies under attack this close
local HUNT_RANGE = 45 -- Aggressive adventurers seek monsters this close (capped by Perception)
local REGEN_DELAY = 8 -- seconds without being hit before HP regenerates (1% per second)
local SCROLL_COMBAT_LOCK = 10 -- a Return Scroll can't be read this soon after the last hit given or taken
local SCROLL_CHANNEL = 3 -- seconds of reading; any damage to the party interrupts it
local RATION_BUFF: { [string]: { speed: number, morale: number } } = {
	S = { speed = 1.25, morale = 30 },
	A = { speed = 1.18, morale = 24 },
	B = { speed = 1.12, morale = 18 },
	C = { speed = 1.06, morale = 12 },
	D = { speed = 1.03, morale = 8 },
	F = { speed = 1.0, morale = 4 },
}
local GRADE_RANK = { S = 6, A = 5, B = 4, C = 3, D = 2, F = 1 }
local STANCES = { Aggressive = true, Defensive = true, Evasive = true }
-- States in which an adventurer can be given orders or start a fight.
local BUSY = { Downed = true, KO = true, Flee = true, Revive = true, Return = true, Exhausted = true, Resting = true, Arrived = true }

local ExpeditionService = {}
local parties: { [Player]: Party } = {}
local nodes: { Node } = {}
local nodesById: { [string]: Node } = {}
local nodesByZone: { [string]: { Node } } = {}
local pathCache: { [string]: { Vector3 } } = {}
local cacheSize = 0
local hits: { any } = {} -- hits since the last Field snapshot (client flashes + numbers)
local closing = false
local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end

local ValeLayout = Layout.Vale
local VALE_MIN = Vector3.new(ValeLayout.origin.X - ValeLayout.size.X / 2, 0, ValeLayout.origin.Z - ValeLayout.size.Y / 2)
local CELL = ValeLayout.mapCell
local CELLS_X, CELLS_Z = math.ceil(ValeLayout.size.X / CELL), math.ceil(ValeLayout.size.Y / CELL)
local WATER: Route.Water = {
	riverX = ValeLayout.river.x,
	riverW = ValeLayout.river.width,
	riverZ0 = ValeLayout.river.zFrom,
	riverZ1 = ValeLayout.river.zTo,
	bridgeZ = ValeLayout.bridge.Z,
	gap = ValeBuilder.BRIDGE_GAP,
	lakeX = ValeLayout.lake.center.X,
	lakeZ = ValeLayout.lake.center.Z,
	lakeR = ValeLayout.lake.radius,
}

local function notify(player: Player, text: string, tone: string?)
	Net.Fire("Notify", player, text, tone or "info")
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, PAWN_Y, v.Z)
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function clampToVale(v: Vector3): Vector3
	return Vector3.new(math.clamp(v.X, VALE_MIN.X + 10, VALE_MIN.X + ValeLayout.size.X - 10), PAWN_Y, math.clamp(v.Z, VALE_MIN.Z + 10, VALE_MIN.Z + ValeLayout.size.Y - 10))
end

local function log(party: Party, text: string)
	table.insert(party.exp.log, text)
	while #party.exp.log > LOG_LINES do
		table.remove(party.exp.log, 1)
	end
end

-- ===================== Pathfinding =====================

local function cellKey(a: Vector3, b: Vector3): string
	return string.format("%d,%d>%d,%d", a.X // CACHE_CELL, a.Z // CACHE_CELL, b.X // CACHE_CELL, b.Z // CACHE_CELL)
end

-- Straight-line waypoints that cross the river on the bridge and skirt the lake.
local function dryRoute(from: Vector3, to: Vector3): { Vector3 }
	local out = {}
	for _, q in Route.plan(from.X, from.Z, to.X, to.Z, WATER) do
		table.insert(out, Vector3.new(q[1], PAWN_Y, q[2]))
	end
	return out
end

local function requestPath(p: Pawn, target: Vector3)
	local from, to = p.pos, flat(target)
	p.pathId += 1
	local myId = p.pathId
	local key = cellKey(from, to)
	local cached = pathCache[key]
	if cached then
		local path = table.clone(cached)
		path[#path] = to
		p.path, p.wp, p.pathing = path, 1, false
		return
	end
	p.pathing = true
	p.path = nil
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
			points = dryRoute(from, to) -- no route found: straight lines, still around the water
		end
		if p.pathId ~= myId then
			return -- the pawn was given another route meanwhile
		end
		local copy = table.clone(points)
		copy[#copy] = to
		p.path, p.wp = copy, 1
		p.pathing = false
	end)
end

-- Direct move (chasing, fleeing, reviving): no pathfinding round trip, but never through water.
local function setDirect(p: Pawn, target: Vector3)
	p.pathId += 1
	p.pathing = false
	p.path, p.wp = dryRoute(p.pos, flat(target)), 1
end

local function stopMoving(p: Pawn)
	p.pathId += 1
	p.pathing = false
	p.path = nil
end

local function arrived(p: Pawn): boolean
	return not p.pathing and p.path == nil
end

-- ===================== Pawns =====================

local function greyboxPawn(): Model
	local m = Instance.new("Model")
	Greybox.part(m, "Body", Vector3.new(2.4, 4, 1.6), CFrame.new(0, 2.5, 0), Color3.fromRGB(200, 200, 200))
	Greybox.part(m, "Head", Vector3.new(1.8, 1.8, 1.8), CFrame.new(0, 5.4, 0), Color3.fromRGB(240, 200, 160), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	return m
end

local function setState(p: Pawn, state: string)
	p.state = state
end

local function releaseNode(p: Pawn)
	local n = p.node
	if n and n.claimedBy == p.key then
		n.claimedBy = nil
	end
	p.node = nil
end

local function standing(p: Pawn): boolean
	return not p.out and p.state ~= "Downed"
end

-- Drops whatever the pawn was doing (node claim, fight, revive, pack run).
local function dropTasks(p: Pawn)
	releaseNode(p)
	p.fight = nil
	p.pack = nil
	local ally = p.reviving
	if ally and ally.rescuer == p then
		ally.rescuer = nil
	end
	p.reviving = nil
	p.reviveEnd = 0
end

local function refreshDerived(party: Party, p: Pawn)
	local ratio = p.hp / math.max(1, p.maxHp)
	p.derived = GuildService.Derived(party.data, p.adv)
	local stats, mods, _ = Adv.totals(p.adv, GuildService.Defs, GuildService.GearOf(party.data))
	p.perception = 60 + (stats.PER or 0) * 3
	p.flee = mods.flee or 0
	p.interval = Combat.attackInterval(stats.AGI or 0)
	p.maxHp = p.derived.hp
	p.hp = p.maxHp * ratio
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

-- Adds up to n items (limited by the free carry weight); returns how many fit.
local function addToBag(party: Party, id: string, q: number, n: number): number
	local def = Ingredients.byId[id]
	local unit = math.max(if def then def.weight else 0.1, 0.01)
	local count = math.min(n, math.floor((party.capacity - bagWeight(party.exp)) / unit + 1e-6))
	if count <= 0 then
		return 0
	end
	for _, s in party.exp.bag do
		if s.id == id and s.q == q then
			s.n += count
			return count
		end
	end
	table.insert(party.exp.bag, { uid = "", id = id, q = q, n = count })
	return count
end

-- ===================== Summary for the owner (~1 Hz) =====================

local function summary(party: Party): any
	local members = {}
	local eyes: { Pawn } = {}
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
			hp = math.ceil(p.hp),
			maxHp = math.floor(p.maxHp),
			bleed = if p.state == "Downed" then math.max(0, math.ceil(p.bleedUntil - os.clock())) else nil,
		})
		if standing(p) then
			table.insert(eyes, p)
		end
	end
	local bag = {}
	for _, s in party.exp.bag do
		local d = Ingredients.byId[s.id]
		table.insert(bag, { id = s.id, name = if d then d.name else s.id, q = s.q, n = s.n })
	end
	-- Monsters and Lost Packs within any standing adventurer's Perception.
	local seen, packs = {}, {}
	local function visible(pos: Vector3): boolean
		for _, p in eyes do
			if flatDist(p.pos, pos) <= p.perception then
				return true
			end
		end
		return false
	end
	for _, m in MonsterService.Snapshot() do
		if visible(Vector3.new(m.x, 0, m.z)) then
			table.insert(seen, m.k)
		end
	end
	for _, pk in MonsterService.Packs() do
		if visible(pk.pos) then
			local n = 0
			for _, s in pk.bag do
				n += s.n
			end
			table.insert(packs, { x = pk.pos.X, z = pk.pos.Z, n = n, owner = pk.owner })
		end
	end
	local zone = Zones.byId[party.exp.zone]
	local anchor = party.anchor
	return {
		zone = if zone then zone.name else party.exp.zone,
		zoneId = party.exp.zone,
		focus = party.exp.focus,
		stance = party.exp.stance,
		elapsed = os.time() - party.exp.startedAt,
		returning = party.returning,
		weight = math.floor(bagWeight(party.exp) * 10) / 10,
		capacity = math.floor(party.capacity),
		rations = #party.exp.rations,
		scrolls = party.data.consumables.return_scroll or 0,
		scrollLeft = if party.scrollEnd > 0 then math.max(0, math.ceil(party.scrollEnd - os.clock())) else nil,
		members = members,
		bag = bag,
		materials = party.exp.materials,
		log = party.exp.log,
		seen = seen,
		packs = packs,
		anchor = if anchor then { x = anchor.X, z = anchor.Z } else nil,
	}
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
		elseif not InventoryService.addStack(data, { uid = "", id = s.id, q = s.q, n = s.n }) then
			lost += s.n
		end
	end
	for k, v in exp.materials do
		data.materials[k] = (data.materials[k] or 0) + v
	end
	if (exp.gold or 0) > 0 then
		data.gold += exp.gold :: number
		DataService.Replicate(player, "gold")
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
	DataService.Replicate(player, "pantry", "pinches", "dishes", "roster", "expedition", "materials", "consumables")
	notify(player, `Party back ({reason}): {items} items stored in your pantry, +{bonus} XP each.` .. (if lost > 0 then ` {lost} items didn't fit!` else ""), "good")
end

local function finish(party: Party, reason: string)
	if party.finished then
		return
	end
	party.finished = true
	if parties[party.player] == party then
		parties[party.player] = nil
	end
	for _, p in party.pawns do
		releaseNode(p)
		p.out = true -- monsters drop them as targets
	end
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
		if standing(p) and p.state ~= "Flee" and p.state ~= "Revive" then
			dropTasks(p)
			setState(p, "Return")
			requestPath(p, WorldService.Vale.arrival)
		end
	end
end

-- Back to normal work after a fight, flight or revive.
local function resume(party: Party, p: Pawn)
	if party.returning then
		setState(p, "Return")
		requestPath(p, WorldService.Vale.arrival)
	elseif p.adv.stamina <= 0 then
		setState(p, "Exhausted")
		requestPath(p, WorldService.Vale.arrival)
	else
		stopMoving(p)
		setState(p, "Seek")
	end
end

-- ===================== XP =====================

local function grantXp(party: Party, p: Pawn, xp: number)
	local levelUps = Adv.addXp(p.adv, xp, GuildService.Defs)
	if levelUps > 0 then
		notify(party.player, `{p.adv.name} reached level {p.adv.level}!`, "good")
		refreshDerived(party, p)
	end
end

-- ===================== Combat =====================

local function pushHit(key: string, hit: Combat.Hit)
	table.insert(hits, { k = key, d = hit.damage, c = hit.crit, m = hit.dodged })
end

local function wipe(party: Party)
	if party.finished then
		return
	end
	local now = os.time()
	local sum, count = Vector3.zero, 0
	for _, p in party.pawns do
		sum += p.pos
		count += 1
		if p.adv.injuredUntil < now then
			p.adv.injuredUntil = now + Combat.INJURY_SECONDS
		end
	end
	local kept, dropped = Combat.splitBag(party.exp.bag, Combat.LOST_PACK_SHARE)
	party.exp.bag = kept
	party.exp.gold = math.floor((party.exp.gold or 0) * (1 - Combat.LOST_PACK_SHARE))
	MonsterService.DropPack(sum / math.max(1, count), dropped, party.player.Name)
	notify(party.player, "Your party was wiped out! Everyone comes home injured, and a Lost Pack was left in the Vale (5 min).", "bad")
	finish(party, "wiped out by monsters")
end

local function checkWipe(party: Party)
	for _, p in party.pawns do
		if standing(p) then
			return
		end
	end
	wipe(party)
end

local function knockOut(party: Party, p: Pawn)
	dropTasks(p)
	local rescuer = p.rescuer
	if rescuer and rescuer.reviving == p then
		rescuer.reviving = nil
		resume(party, rescuer)
	end
	p.rescuer = nil
	p.out = true
	p.hp = 0
	stopMoving(p)
	setState(p, "KO")
	p.adv.injuredUntil = os.time() + Combat.INJURY_SECONDS
	log(party, `{p.adv.name} was knocked out and leaves the field (injured).`)
	notify(party.player, `{p.adv.name} was knocked out! They're injured for {Combat.INJURY_SECONDS // 60} min.`, "bad")
	checkWipe(party)
end

local function down(party: Party, p: Pawn)
	dropTasks(p)
	p.hp = 0
	stopMoving(p)
	p.bleedUntil = os.clock() + Combat.BLEED_OUT
	setState(p, "Downed")
	log(party, `{p.adv.name} is down! An ally has {Combat.BLEED_OUT} s to revive them.`)
	notify(party.player, `{p.adv.name} is down!`, "bad")
	checkWipe(party)
end

-- A monster's attack (or debug damage) landing on an adventurer.
local function onPawnHit(p: Pawn, hit: Combat.Hit, m: Monster?)
	local party = p.party
	if party.finished or not standing(p) then
		return
	end
	party.exp.lastCombatAt = os.time()
	pushHit(p.key, hit)
	if hit.dodged then
		return
	end
	if party.scrollEnd > 0 then
		party.scrollEnd = 0
		log(party, "The Return Scroll reading was interrupted!")
		notify(party.player, "Return Scroll interrupted by an attack - it wasn't used up.", "bad")
	end
	p.hp -= hit.damage
	p.hitAt = os.clock()
	if m then
		p.hitBy = m
	end
	if p.state == "Revive" and p.reviveEnd > 0 then
		p.reviveEnd = 0 -- damage interrupts the channel; it starts over
		log(party, `{p.adv.name}'s revive was interrupted!`)
	end
	if p.hp <= 0 then
		down(party, p)
	end
end

local function onKill(party: Party, p: Pawn, m: Monster)
	local def = m.def
	log(party, `{p.adv.name} defeated a {def.name}!`)
	if m.summoned then
		return -- adds called by a boss: no loot, no XP (stops farming them)
	end
	local scrolls = false
	for _, d in Combat.rollDrops(roll, def.drops) do
		if d.kind == "Gold" then
			party.exp.gold = (party.exp.gold or 0) + d.n
			log(party, `  drop: {d.n} gold`)
		elseif d.kind == "Ingredient" then
			local fit = addToBag(party, d.id, math.clamp(1 + math.floor(def.level / 5) + (if def.boss then 1 else 0), 1, 5), d.n)
			local ing = Ingredients.byId[d.id]
			if fit > 0 then
				log(party, `  drop: {fit}x {if ing then ing.name else d.id}`)
			end
			if fit < d.n then
				startReturn(party, "the bag is full")
			end
		elseif d.kind == "Material" then
			party.exp.materials[d.id] = (party.exp.materials[d.id] or 0) + d.n
			log(party, `  drop: {d.n}x {Monsters.materials[d.id] or d.id}`)
		elseif d.kind == "Consumable" then
			party.data.consumables[d.id] = (party.data.consumables[d.id] or 0) + d.n
			scrolls = true
			local c = Consumables.byId[d.id]
			log(party, `  drop: {d.n}x {if c then c.name else d.id}`)
		end
	end
	if def.trophy then
		local trophies = party.data.trophies
		if not trophies[def.trophy] or roll() < 0.1 then
			trophies[def.trophy] = (trophies[def.trophy] or 0) + 1
			DataService.Replicate(party.player, "trophies")
			log(party, `  trophy: {Monsters.trophies[def.trophy] or def.trophy}!`)
			notify(party.player, `Trophy won: {Monsters.trophies[def.trophy] or def.trophy}`, "good")
		end
	end
	if scrolls then
		DataService.Replicate(party.player, "consumables")
		notify(party.player, "Your party found a recipe scrap! Read it in the Journal.", "good")
	end
	for _, q in party.pawns do
		if standing(q) then
			grantXp(party, q, def.xp)
		end
	end
end

-- Which monster (if any) this adventurer should fight now.
local function pickFight(party: Party, p: Pawn, attacked: boolean): Monster?
	local stance = party.exp.stance
	local hitBy = p.hitBy
	if attacked and hitBy and Combat.engages(stance, true, p.flee) then
		return hitBy
	end
	if Combat.engages(stance, true, p.flee) then
		for _, ally in party.pawns do
			if ally ~= p and standing(ally) then
				for _, m in MonsterService.Attackers(ally) do
					if flatDist(m.pos, p.pos) <= HELP_RANGE then
						return m
					end
				end
			end
		end
	end
	if Combat.engages(stance, false, p.flee) then
		return MonsterService.InRange(p.pos, math.min(p.perception, HUNT_RANGE))[1]
	end
	return nil
end

local function tickFight(party: Party, p: Pawn, now: number)
	local m = p.fight
	if not m or not MonsterService.Alive(m) or m.leashing then
		p.fight = nil
		resume(party, p)
		return
	end
	local d = flatDist(p.pos, m.pos)
	local range = Combat.MELEE_RANGE + (m.def.radius or 0) -- stand at a boss's edge, not its centre
	if d > range - 1 then
		setDirect(p, m.pos)
	else
		stopMoving(p)
	end
	local fx = p.fx
	local clock = os.clock()
	if d <= range and now >= p.nextAttack and not (fx and (fx.stagger or 0) > clock) then
		p.nextAttack = now + p.interval * (if fx and (fx.slow or 0) > clock then 1.5 else 1)
		local _, _, mdef = Traits.mods(m, clock)
		local hit = Combat.roll(roll, p.derived, { defense = mdef, dodge = m.def.dodge })
		party.exp.lastCombatAt = os.time()
		pushHit(m.id, hit)
		if not hit.dodged and MonsterService.Damage(m, hit.damage, p) then
			p.fight = nil
			onKill(party, p, m)
			if not party.finished then
				resume(party, p)
			end
		end
	end
end

local function startFlee(party: Party, p: Pawn, from: Vector3, now: number)
	dropTasks(p)
	local away = Vector3.new(p.pos.X - from.X, 0, p.pos.Z - from.Z)
	local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)
	local dest = clampToVale(p.pos + dir * 60)
	if ValeBuilder.inWater(dest, 4) then
		local home = WorldService.Vale.arrival - p.pos
		dest = clampToVale(p.pos + Vector3.new(home.X, 0, home.Z).Unit * 60)
	end
	setDirect(p, dest)
	p.fleeUntil = now + 6
	setState(p, "Flee")
	log(party, `{p.adv.name} flees!`)
end

local function tickRevive(party: Party, p: Pawn, now: number)
	local ally = p.reviving
	if not ally or ally.out or ally.state ~= "Downed" then
		p.reviving = nil
		resume(party, p)
		return
	end
	if flatDist(p.pos, ally.pos) > 4 then
		p.reviveEnd = 0
		if arrived(p) then
			setDirect(p, ally.pos)
		end
		return
	end
	stopMoving(p)
	if p.reviveEnd == 0 then
		p.reviveEnd = now + Combat.REVIVE_TIME
		log(party, `{p.adv.name} is reviving {ally.adv.name}...`)
	elseif now >= p.reviveEnd then
		ally.hp = ally.maxHp * Combat.REVIVE_HP
		ally.rescuer = nil
		p.reviving = nil
		p.reviveEnd = 0
		log(party, `{p.adv.name} revived {ally.adv.name}!`)
		resume(party, ally)
		resume(party, p)
	end
end

-- ===================== Gathering FSM =====================

local function pickNode(party: Party, p: Pawn): Node?
	local now = os.clock()
	local wantKind = party.exp.focus
	local from = party.anchor or p.pos
	local best, bestD = nil, math.huge
	local fallback, fallbackD = nil, math.huge
	for _, n in (nodesByZone[party.exp.zone] or {}) :: { Node } do
		if n.claimedBy == nil and now >= n.availableAt then
			local d = (n.pos - from).Magnitude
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

local function goToNode(p: Pawn, n: Node)
	n.claimedBy = p.key
	p.node = n
	setState(p, "ToNode")
	local dir = (p.pos - n.pos)
	local off = if dir.Magnitude > 0.1 then Vector3.new(dir.X, 0, dir.Z).Unit * 5 else Vector3.new(5, 0, 0)
	requestPath(p, n.pos + off)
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
	local r = Adv.rollGather(roll, lt, power, zone.tier, p.derived.quality[lt.skill] or 0, p.derived.yield[lt.skill] or 0)
	local def = Ingredients.byId[r.id]
	local count = addToBag(party, r.id, r.q, r.n)
	if count > 0 then
		log(party, `{a.name}: {count}x {if def then def.name else r.id} ({string.rep("*", r.q)})`)
	end
	n.availableAt = os.clock() + n.respawn
	n.claimedBy = nil
	AssetLoader.Fade(n.marker, 0.7)
	local skillUps = Adv.addSkillXp(a, lt.skill, lt.xp, GuildService.Defs)
	if skillUps > 0 then
		notify(party.player, `{a.name}'s {lt.skill} rose to {a.skills[lt.skill].level}!`, "good")
	end
	grantXp(party, p, lt.xp * 0.5)
	a.stamina = math.max(0, a.stamina - 4 * p.derived.staminaUse)
	if count < r.n then
		startReturn(party, "the bag is full")
	end
end

local function lootPack(party: Party, p: Pawn, pack: MonsterService.Pack)
	if not table.find(MonsterService.Packs(), pack) then
		return
	end
	local took, left = 0, {}
	for _, s in pack.bag do
		local fit = addToBag(party, s.id, s.q, s.n)
		took += fit
		if fit < s.n then
			local rest = table.clone(s)
			rest.n = s.n - fit
			table.insert(left, rest)
		end
	end
	pack.bag = left
	if #left == 0 then
		MonsterService.RemovePack(pack)
	end
	log(party, `{p.adv.name} looted {took} items from {pack.owner}'s Lost Pack.`)
	if #left > 0 then
		startReturn(party, "the bag is full")
	end
end

local function packTaken(party: Party, pack: MonsterService.Pack): boolean
	for _, q in party.pawns do
		if q.pack == pack then
			return true
		end
	end
	return false
end

-- Marks map cells and gathering nodes within Perception as scouted (Overview Map fog of war).
local function scout(party: Party, p: Pawn)
	local scouted = party.data.scouted
	local r = p.perception
	for _, n in nodes do
		if not scouted[n.id] and flatDist(n.pos, p.pos) <= r then
			scouted[n.id] = true
			party.scoutDirty = true
		end
	end
	local x0 = math.max(0, (p.pos.X - r - VALE_MIN.X) // CELL)
	local x1 = math.min(CELLS_X - 1, (p.pos.X + r - VALE_MIN.X) // CELL)
	local z0 = math.max(0, (p.pos.Z - r - VALE_MIN.Z) // CELL)
	local z1 = math.min(CELLS_Z - 1, (p.pos.Z + r - VALE_MIN.Z) // CELL)
	for ix = x0, x1 do
		for iz = z0, z1 do
			local key = `c{ix}_{iz}`
			if not scouted[key] then
				local c = Vector3.new(VALE_MIN.X + (ix + 0.5) * CELL, 0, VALE_MIN.Z + (iz + 0.5) * CELL)
				if flatDist(c, p.pos) <= r + CELL * 0.5 then
					scouted[key] = true
					party.scoutDirty = true
				end
			end
		end
	end
end

local function tickPawn(party: Party, p: Pawn, now: number, dt: number)
	if p.out or party.finished then
		return
	end
	if p.state == "Downed" then
		if now >= p.bleedUntil then
			knockOut(party, p)
		end
		return
	end
	local a = p.adv
	-- Needs: hunger fills in ~10 min, morale drains ~1/min (3x faster while starving).
	a.hunger = math.min(100, a.hunger + (100 / 600) * dt * p.derived.hungerRate)
	if a.hunger >= 60 and #party.exp.rations > 0 then
		eat(party, p)
	end
	local starving = a.hunger >= 90
	a.morale = math.max(1, a.morale - (1 / 60) * dt * p.derived.moraleDecay * (if starving then 3 else 1))
	local fx = p.fx
	if fx then
		local clock = os.clock()
		for kind, rate in { poison = 0.015, bleed = 0.02 } do
			if (fx[kind] or 0) > clock then
				p.fxDmg = (p.fxDmg or 0) + p.maxHp * rate * dt
			end
		end
		if (p.fxDmg or 0) >= 1 then
			local dmg = math.floor(p.fxDmg :: number)
			p.fxDmg = (p.fxDmg :: number) - dmg
			onPawnHit(p, { dodged = false, crit = false, damage = dmg }, nil)
			if p.out or p.state == "Downed" then
				return
			end
		end
	end
	if now - p.hitAt > REGEN_DELAY and p.hp < p.maxHp then
		p.hp = math.min(p.maxHp, p.hp + p.maxHp * 0.01 * dt)
	end

	-- 1. Flee (Evasive when hit, or HP below the stance threshold).
	local hitBy = p.hitBy
	local attacked = hitBy ~= nil and now - p.hitAt < 3 and MonsterService.Alive(hitBy)
	if p.state == "Flee" then
		if now >= p.fleeUntil or arrived(p) then
			resume(party, p)
		end
		return
	end
	if attacked and hitBy and Combat.shouldFlee(p.hp, p.maxHp, party.exp.stance, p.flee) then
		startFlee(party, p, hitBy.pos, now)
		return
	end
	-- 2. Revive a downed ally (nobody else on it yet).
	if p.state == "Revive" then
		tickRevive(party, p, now)
		return
	end
	if not attacked then
		local best, bestD = nil, math.huge
		for _, ally in party.pawns do
			if ally.state == "Downed" and not ally.out and ally.rescuer == nil then
				local d = flatDist(ally.pos, p.pos)
				if d < bestD then
					best, bestD = ally, d
				end
			end
		end
		if best then
			dropTasks(p)
			best.rescuer = p
			p.reviving = best
			setState(p, "Revive")
			setDirect(p, best.pos)
			return
		end
	end
	-- 3. Fight.
	if p.state == "Fight" then
		tickFight(party, p, now)
		return
	end
	if not party.returning and not BUSY[p.state] and p.state ~= "Retreat" and now >= party.calmUntil then
		local m = pickFight(party, p, attacked)
		if m then
			dropTasks(p)
			p.fight = m
			setState(p, "Fight")
			tickFight(party, p, now)
			return
		end
	end

	-- 4. Work.
	local state = p.state
	if state == "Travel" or state == "Move" or state == "Retreat" then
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
		if party.exp.focus == "Lair" then
			local boss = MonsterService.BossIn(party.exp.zone, party.anchor or p.pos)
			if boss then
				dropTasks(p)
				p.fight = boss
				setState(p, "Fight")
				log(party, `{a.name} heads for {boss.def.name}.`)
				return
			end
		end
		local pack = if party.capacity - bagWeight(party.exp) > 0.5 then MonsterService.PackNear(p.pos, p.perception) else nil
		if pack and not packTaken(party, pack) then
			p.pack = pack
			setState(p, "ToPack")
			requestPath(p, pack.pos)
			return
		end
		local n = pickNode(party, p)
		if n then
			goToNode(p, n)
		else
			setState(p, "Idle")
			p.idleUntil = now + 3
		end
	elseif state == "ToPack" then
		local pack = p.pack
		if not pack then
			setState(p, "Seek")
		elseif arrived(p) then
			p.pack = nil
			lootPack(party, p, pack)
			if not party.returning then
				setState(p, "Seek")
			end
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

local function tickParty(party: Party, now: number, dt: number)
	if party.scrollEnd > 0 and now >= party.scrollEnd then
		party.scrollEnd = 0
		if (party.data.consumables.return_scroll or 0) >= 1 then
			party.data.consumables.return_scroll -= 1
			finish(party, "Return Scroll")
			return
		end
	end
	for _, p in party.pawns do
		tickPawn(party, p, now, dt)
		if party.finished then
			return
		end
	end
	-- Everyone exhausted/resting at the gate also ends the trip.
	local allHome, anyActive = true, false
	for _, p in party.pawns do
		if not p.out and p.state ~= "Arrived" and p.state ~= "Resting" then
			allHome = false
		end
		if not p.out and p.state ~= "Resting" and p.state ~= "Exhausted" then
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

-- Moves pawns along their waypoints (simulation only; clients interpolate the 4 Hz snapshots).
local function moveParty(party: Party, dt: number)
	for _, p in party.pawns do
		local path = p.path
		if path and standing(p) then
			local step = p.derived.moveSpeed * dt * (if p.state == "Flee" then 1.2 else 1) * (if p.fx and (p.fx.slow or 0) > os.clock() then 0.6 else 1)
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
		end
	end
end

-- ===================== Dispatch / commands =====================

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
			if a.injuredUntil > os.time() then
				notify(player, `{a.name} is injured ({math.ceil((a.injuredUntil - os.time()) / 60)} min left). Bench them or treat them with a soup or stew.`, "bad")
				return
			end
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
		lastCombatAt = 0,
	}
	data.expedition = exp

	local zoneLayout = Layout.Vale.zones[zoneId]
	local party: Party = {
		player = player, data = data, exp = exp, pawns = {}, capacity = 0, returning = false, reason = "",
		anchor = nil, calmUntil = 0, lingering = false, finished = false, scoutDirty = false, scrollEnd = 0,
	}
	for i, a in members do
		local start = flat(WorldService.Vale.arrival + Vector3.new((i - 2.5) * 4, 0, 0))
		local p: Pawn = {
			key = a.id, adv = a, party = party, pos = start, state = "Travel", path = nil, wp = 1, pathing = false, pathId = 0,
			node = nil, gatherEnd = 0, idleUntil = 0, buffMult = 1, buffUntil = 0, derived = GuildService.Derived(data, a),
			perception = 60, flee = 0, interval = Combat.PAWN_INTERVAL, hp = 1, maxHp = 1, out = false, bleedUntil = 0,
			nextAttack = 0, fight = nil, hitAt = -math.huge, hitBy = nil, fleeUntil = 0, reviving = nil, rescuer = nil, reviveEnd = 0, pack = nil,
		}
		refreshDerived(party, p)
		p.hp = p.maxHp
		party.capacity += p.derived.carry
		-- Spread members around the zone entry so they fan out.
		local entry = zoneLayout.center + Vector3.new(math.random(-60, 60), 0, zoneLayout.size.Y / 2 - 60 + math.random(-20, 20))
		if zoneId == "MeadowEdge" then
			entry = zoneLayout.center + Vector3.new(math.random(-120, 120), 0, math.random(-80, 80))
		end
		requestPath(p, entry)
		table.insert(party.pawns, p)
	end
	parties[player] = party
	log(party, `Set out for {zone.name} (focus: {focus}, stance: Defensive).`)
	DataService.Replicate(player, "expedition", "dishes")
	notify(player, `Your party sets out for {zone.name}! Press M for the Overview Map.`, "good")
end

function ExpeditionService.Recall(player: Player)
	local party = parties[player]
	if party then
		startReturn(party, "recalled")
		notify(player, "Recall signal sent - the party walks back to the arch (monsters can still catch them).", "info")
	end
end

-- Pawns that can take orders right now.
local function orderable(party: Party): { Pawn }
	local out = {}
	for _, p in party.pawns do
		if not p.out and not BUSY[p.state] then
			table.insert(out, p)
		end
	end
	return out
end

local function mapCommand(player: Player, kind: string, text: string?, x: number?, z: number?)
	local party = parties[player]
	if not party or party.finished then
		notify(player, "No party is out. Dispatch one from the Waygate.", "info")
		return
	end
	local exp = party.exp
	if kind == "recall" then
		ExpeditionService.Recall(player)
		return
	elseif kind == "focus" then
		if text and Adv.FOCUS_SKILL[text] then
			exp.focus = text
			log(party, `Focus: {text}.`)
		end
		return
	elseif kind == "stance" then
		if text and STANCES[text] then
			exp.stance = text
			log(party, `Stance: {text}.`)
		end
		return
	end
	if party.returning then
		notify(player, "The party is already heading home.", "info")
		return
	end
	local now = os.clock()
	if kind == "move" and x and z then
		local pos = clampToVale(Vector3.new(x, 0, z))
		local zoneId = ValeBuilder.zoneAt(pos)
		local zone = zoneId and Zones.byId[zoneId]
		if not zoneId or not zone or not zone.dispatchable then
			notify(player, "The party can't go there yet.", "bad")
			return
		end
		if ValeBuilder.inWater(pos, 3) then
			notify(player, "That's water.", "bad")
			return
		end
		party.anchor = pos
		exp.zone = zoneId
		for i, p in orderable(party) do
			dropTasks(p)
			setState(p, "Move")
			requestPath(p, pos + Vector3.new(((i - 1) % 2) * 8 - 4, 0, ((i - 1) // 2) * 8 - 4))
		end
		log(party, `Moving to a waypoint in {zone.name}.`)
	elseif kind == "gather" and text then
		local n = nodesById[text]
		local zone = n and Zones.byId[n.zone]
		if not n or not zone or not zone.dispatchable or not party.data.scouted[n.id] then
			return
		end
		if now < n.availableAt then
			notify(player, "That spot is still regrowing.", "info")
			return
		end
		local best, bestD = nil, math.huge
		for _, p in orderable(party) do
			local d = flatDist(p.pos, n.pos)
			if d < bestD then
				best, bestD = p, d
			end
		end
		if not best then
			notify(player, "Nobody is free to send.", "info")
			return
		end
		for _, p in party.pawns do
			if p.node == n then
				releaseNode(p)
				setState(p, "Seek")
			end
		end
		if n.claimedBy then
			notify(player, "Another party is working that spot.", "info")
			return
		end
		dropTasks(best)
		exp.zone = n.zone
		party.anchor = n.pos
		goToNode(best, n)
		log(party, `{best.adv.name} heads to the marked spot.`)
	elseif kind == "retreat" then
		party.calmUntil = now + 12
		local arrival = WorldService.Vale.arrival
		for _, p in party.pawns do
			if standing(p) and p.state ~= "Revive" then
				dropTasks(p)
				local toward = Vector3.new(arrival.X - p.pos.X, 0, arrival.Z - p.pos.Z)
				local dest = if toward.Magnitude > 120 then p.pos + toward.Unit * 120 else arrival
				setState(p, "Retreat")
				requestPath(p, dest)
			end
		end
		log(party, "Retreat! The party pulls back toward the arch.")
	end
end

local function useReturnScroll(player: Player)
	local party = parties[player]
	local data = DataService.Get(player)
	if not party or party.finished or not data then
		notify(player, "No party is out.", "info")
		return
	end
	if (data.consumables.return_scroll or 0) < 1 then
		notify(player, "You have no Return Scroll. The Guild Quartermaster sells them.", "bad")
		return
	end
	if party.scrollEnd > 0 then
		return
	end
	local since = os.time() - (party.exp.lastCombatAt or 0)
	if since < SCROLL_COMBAT_LOCK then
		notify(player, `Too close to the fighting - wait {SCROLL_COMBAT_LOCK - since}s before reading the scroll.`, "bad")
		return
	end
	-- Used up only when the 3 s reading completes (tickParty); damage cancels it (onPawnHit).
	party.scrollEnd = os.clock() + SCROLL_CHANNEL
	log(party, "Reading the Return Scroll... (3 s; damage interrupts)")
	notify(player, "Reading the Return Scroll... keep the party out of harm for 3 s.", "info")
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
		party.finished = true
		parties[player] = nil
		for _, p in party.pawns do
			releaseNode(p)
			p.out = true
		end
		Net.Fire("ExpeditionState", player, false)
	end
end

-- ===================== Debug hooks (DebugService) =====================

-- Position near the player's first standing adventurer (nil without a party).
function ExpeditionService.PartyPosition(player: Player): Vector3?
	local party = parties[player]
	for _, p in (if party then party.pawns else {}) :: { Pawn } do
		if standing(p) then
			return p.pos
		end
	end
	return nil
end

-- amount < 0 damages (through the normal hit path), > 0 heals every standing adventurer.
function ExpeditionService.DebugHp(player: Player, amount: number)
	local party = parties[player]
	if not party then
		return
	end
	for _, p in party.pawns do
		if standing(p) then
			if amount < 0 then
				onPawnHit(p, { dodged = false, crit = false, damage = -amount }, nil)
			else
				p.hp = math.min(p.maxHp, p.hp + amount)
			end
		end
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

local function fieldSnapshot(): any
	local pawns = {}
	for _, party in parties do
		local owner = party.player.UserId
		for _, p in party.pawns do
			if not p.out then
				table.insert(pawns, {
					k = p.key,
					o = owner,
					n = p.adv.name,
					c = p.adv.class,
					x = math.floor(p.pos.X * 10) / 10,
					z = math.floor(p.pos.Z * 10) / 10,
					s = p.state,
					hp = math.max(0, math.ceil(p.hp)),
					mh = math.floor(p.maxHp),
				})
			end
		end
	end
	local snap = { p = pawns, m = MonsterService.Snapshot(), h = hits }
	hits = {}
	return snap
end

function ExpeditionService.Init()
	MonsterService.OnFx = function(p: any, fx: { any })
		local pawn = p :: Pawn
		pawn.fx = pawn.fx or {}
		local fxs = pawn.fx :: { [string]: number }
		fxs[fx[1]] = math.max(fxs[fx[1]] or 0, os.clock() + fx[2])
	end
	MonsterService.OnDeath = function(m: any, p: any)
		local pawn = p :: Pawn?
		if pawn and not pawn.party.finished then
			onKill(pawn.party, pawn, m)
		end
	end
	Net.On("Dispatch", dispatch)
	Net.On("Recall", function(player)
		ExpeditionService.Recall(player)
	end)
	Net.On("MapCommand", mapCommand)
	Net.On("UseReturnScroll", useReturnScroll)
	MonsterService.OnHit = function(target: any, hit: Combat.Hit, m: Monster)
		onPawnHit(target, hit, m)
	end
	MonsterService.Template("Pawn", "Props.Pawn", greyboxPawn)
end

function ExpeditionService.Start()
	local nodeList = {}
	for _, n in WorldService.Vale.nodes do
		local node: Node = { id = n.id, zone = n.zone, kind = n.kind, loot = n.loot, respawn = n.respawn, pos = n.pos, marker = n.marker, availableAt = 0, claimedBy = nil }
		table.insert(nodes, node)
		nodesById[n.id] = node
		local list = nodesByZone[n.zone] or {}
		nodesByZone[n.zone] = list
		table.insert(list, node)
		table.insert(nodeList, { id = n.id, kind = n.kind, x = n.pos.X, z = n.pos.Z })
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

	-- The tavern's Scrying Table opens the Overview Map.
	PlotService.OnClaimed(function(player, plot)
		local tavern = plot.tavern
		local st = tavern and tavern:FindFirstChild("Stations") and (tavern :: any).Stations:FindFirstChild("ScryingTable")
		if not st then
			return
		end
		local p = Instance.new("ProximityPrompt")
		p.ActionText = "Overview Map"
		p.ObjectText = "Scrying Table"
		p.MaxActivationDistance = 10
		p.RequiresLineOfSight = false
		p.Parent = st
		p.Triggered:Connect(function(who)
			if who == player then
				Net.Fire("OpenPanel", player, "Map")
				local party = parties[player]
				Net.Fire("ExpeditionState", player, if party then summary(party) else false)
			end
		end)
	end)

	DataService.OnLoaded(function(player, data)
		Net.Fire("State", player, "valeNodes", nodeList)
		-- A persisted expedition with no live party (crash / server move) comes home with its bag.
		local exp = data.expedition
		if exp and not parties[player] then
			deposit(player, data, exp, "recovered from your last session")
		end
	end)
	-- Leaving: the party returns with what it carried (offline simulation is P8). Combat-log rule:
	-- if it fought in the last 30 s it stays in the world (still vulnerable) for 30 s more, and the
	-- profile is held open until it deposits (see DataService.Hold).
	DataService.OnReleasing(function(player)
		local party = parties[player]
		if not party then
			return
		end
		if not closing and os.time() - (party.exp.lastCombatAt or 0) < Combat.COMBAT_LINGER then
			party.lingering = true
			log(party, "Owner left mid-combat: the party holds out for 30 s.")
			local release = DataService.Hold(player)
			task.delay(Combat.COMBAT_LINGER, function()
				ExpeditionService.Abort(player, true)
				release()
			end)
			return
		end
		ExpeditionService.Abort(player, true)
	end)
	game:BindToClose(function()
		closing = true
		for player, party in parties do
			if party.lingering then
				ExpeditionService.Abort(player, true)
			end
		end
	end)

	task.spawn(function()
		local acc = 0
		local wasEmpty = true
		while true do
			local dt = task.wait(TICK)
			acc += dt
			local now = os.clock()
			for _, n in nodes do
				if n.availableAt > 0 and now >= n.availableAt then
					n.availableAt = 0
					AssetLoader.Fade(n.marker, 0)
				end
			end
			local all: { Pawn } = {}
			for _, party in parties do
				moveParty(party, dt)
				for _, p in party.pawns do
					table.insert(all, p)
				end
			end
			local ok, err = pcall(MonsterService.Tick :: any, dt, all, now)
			if not ok then
				warn("[Monster] tick error: " .. tostring(err))
			end
			for _, party in parties do
				local okP, errP = pcall(tickParty :: any, party, now, dt)
				if not okP then
					warn("[Expedition] tick error: " .. tostring(errP))
				end
			end
			local snap = fieldSnapshot()
			local empty = #snap.p == 0 and #snap.m == 0 and #snap.h == 0
			if not (empty and wasEmpty) then
				Net.FireAll("Field", snap)
			end
			wasEmpty = empty
			if acc >= 1 then
				acc = 0
				for player, party in parties do
					for _, p in party.pawns do
						if standing(p) then
							scout(party, p)
						end
					end
					Net.Fire("ExpeditionState", player, summary(party))
					DataService.Replicate(player, "roster")
					if party.scoutDirty then
						party.scoutDirty = false
						DataService.Replicate(player, "scouted")
					end
				end
			end
		end
	end)
	-- No PlayerRemoving handler here: DataService's release (OnReleasing above) is the only exit
	-- path, so the bag is always deposited before the profile is saved.
end

return ExpeditionService
