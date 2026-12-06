--!strict
-- Thornwood Vale monsters and Lost Packs (P5).
-- A monster is a plain server table (position, HP, target): no Humanoid and no server-side model.
-- Clients clone ReplicatedStorage.FieldModels.<monsterId> (built here through AssetLoader, with an
-- AnimationController) and interpolate the positions ExpeditionService streams in its 4 Hz Field
-- snapshot. ExpeditionService drives this module from that loop (Tick) and handles hits on
-- adventurers through the OnHit hook, so this module never requires ExpeditionService.
-- Monsters spawn near parties and near players walking the Vale (per-zone caps in Data/Zones), despawn
-- when neither is near, and attack both: adventurer pawns (hits go to ExpeditionService through OnHit)
-- and player characters (hits go straight to the Humanoid, see deliverHit).
-- chase within their aggro radius, and walk home (healing fully) when pulled past their leash.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monsters = require(ReplicatedStorage.Shared.Data.Monsters)
local Zones = require(ReplicatedStorage.Shared.Data.Zones)
local Combat = require(ReplicatedStorage.Shared.Expedition.Combat)
local Traits = require(ReplicatedStorage.Shared.Expedition.Traits)
local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout).Vale
local Greybox = require(script.Parent.Parent.World.Greybox)
local AssetLoader = require(script.Parent.Parent.World.AssetLoader)
local ValeBuilder = require(script.Parent.Parent.World.ValeBuilder)

export type Monster = {
	id: string,
	def: Monsters.Def,
	zone: string,
	pos: Vector3,
	home: Vector3,
	hp: number,
	target: any?, -- an ExpeditionService pawn
	nextAttack: number,
	atk: number, -- attacks made so far; streamed so clients can play the Attack animation
	wander: Vector3?,
	wanderAt: number,
	lonelySince: number,
	leashing: boolean,
	st: Traits.State,
	fixed: boolean?, -- lair bosses, escorts, world bosses: never despawn, don't count toward the zone cap
	summoned: boolean?, -- an add called by a boss: gives no loot or XP
	owner: string?, -- the boss that called it
	lair: string?, -- the boss whose escort this is
	wb: { pending: number, dmgBy: { [number]: number } }?, -- world boss: damage not yet sent to the shared pool, damage per player
}

export type Pack = { id: string, pos: Vector3, bag: { any }, owner: string, expiresAt: number, model: Instance }

local SPAWN_MULT = 3 -- multiplies each zone's cap and divides the gap between spawns
local SPAWN_GAP = 6 / SPAWN_MULT -- seconds between spawns in one zone
local SPAWN_MIN, SPAWN_MAX = 45, 85 -- spawn distance from a random adventurer
local ARRIVAL_SAFE = 120 -- nothing spawns this close to the arrival arch
local DESPAWN_RANGE = 220
local DESPAWN_AFTER = 15

local MonsterService = {}
local monsters: { [string]: Monster } = {}
local packs: { Pack } = {}
local nextSpawn: { [string]: number } = {}
local counter = 0
local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end

-- Set by ExpeditionService: a monster's attack resolved against an adventurer pawn.
MonsterService.OnHit = function(_target: any, _hit: Combat.Hit, _monster: Monster) end
-- Set by ExpeditionService: a status ({ "slow", 3 }) landing on an adventurer pawn.
MonsterService.OnFx = function(_target: any, _fx: { any }) end
-- Set by ExpeditionService: a monster that dies by its own hand (Blast) still pays out to the pawn fighting it.
MonsterService.OnDeath = function(_monster: Monster, _pawn: any?) end
-- Set by WorldBossService: runs once per Tick.
MonsterService.OnTick = function(_now: number) end

local currentPawns: { any } = {}
local tickLairs: (number) -> ()
local lairById: { [string]: { zone: string, pos: Vector3 } } = {}
for _, l in Layout.lairs do
	lairById[l.id] = l
end
local lairBoss: { [string]: { m: Monster?, respawnAt: number } } = {}
local LAIR_RESPAWN = 30 -- seconds after a lair boss dies (no real timers yet)

-- Player characters as monster targets: one table per player, kept between ticks so m.target stays valid.
local PLAYER_DEFENSE, PLAYER_DODGE = 0, 0.05 -- ponytail: flat numbers, tie to player gear if players ever get stats
local SLOW_SPEED = 0.6 -- WalkSpeed multiplier while slowed
local playerTargets: { [Player]: any } = {}

local function refreshPlayerTargets(): { any }
	local out = {}
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and hum and ValeBuilder.zoneAt(root.Position) then
			local t = playerTargets[plr]
			if not t or t.hum ~= hum then -- new character after a respawn: old monster targets drop
				t = { player = plr, hum = hum, derived = { defense = PLAYER_DEFENSE, dodge = PLAYER_DODGE } }
				playerTargets[plr] = t
			end
			t.pos, t.hp, t.maxHp, t.out = root.Position, hum.Health, hum.MaxHealth, hum.Health <= 0
			table.insert(out, t)
		else
			playerTargets[plr] = nil
		end
	end
	return out
end

local function deliverHit(t: any, hit: Combat.Hit, m: any)
	m.atk += 1
	if t.player then
		if not hit.dodged then
			t.hum:TakeDamage(hit.damage)
			t.hp = t.hum.Health
		end
	else
		MonsterService.OnHit(t, hit, m)
	end
end

-- Players only feel "slow" (WalkSpeed); poison, bleed and stagger are adventurer-only for now.
local function deliverFx(t: any, fx: { any })
	if not t.player then
		MonsterService.OnFx(t, fx)
	elseif fx[1] == "slow" then
		local hum = t.hum
		if not hum:GetAttribute("BaseWalkSpeed") then
			hum:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
		end
		local untilT = os.clock() + fx[2]
		hum:SetAttribute("SlowUntil", math.max(hum:GetAttribute("SlowUntil") or 0, untilT))
		hum.WalkSpeed = hum:GetAttribute("BaseWalkSpeed") * SLOW_SPEED
		task.delay(fx[2], function()
			if hum.Parent and os.clock() >= (hum:GetAttribute("SlowUntil") or 0) - 0.01 then
				hum.WalkSpeed = hum:GetAttribute("BaseWalkSpeed")
			end
		end)
	end
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function targetable(t: any): boolean
	return t ~= nil and not t.out and t.hp > 0
end

-- ===================== Client model templates =====================

local function fieldFolder(): Folder
	local f = ReplicatedStorage:FindFirstChild("FieldModels")
	if f and f:IsA("Folder") then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "FieldModels"
	nf.Parent = ReplicatedStorage
	return nf
end

-- Registry art (or the greybox fallback) as a client-cloneable Model named `name`: pivot at the
-- bottom centre, nothing collides, and an AnimationController + Animator ready for animations.
function MonsterService.Template(name: string, assetName: string, fallback: () -> Instance)
	local inst = AssetLoader.Get(assetName, fallback) :: Instance
	local model: Model
	if inst:IsA("Model") then
		model = inst
	else
		model = Instance.new("Model")
		inst.Parent = model
	end
	model.Name = name
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	model.PrimaryPart = model.PrimaryPart or AssetLoader.LargestPart(model)
	local cf, size = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
	if not model:FindFirstChildWhichIsA("AnimationController", true) and not model:FindFirstChildWhichIsA("Humanoid", true) then
		local ac = Instance.new("AnimationController")
		Instance.new("Animator").Parent = ac
		ac.Parent = model
	end
	model.Parent = fieldFolder()
end

local function greyboxMonster(def: Monsters.Def): Model
	local g = def.greybox
	local m = Instance.new("Model")
	local body = Greybox.part(m, "Body", g.size, CFrame.new(0, g.size.Y / 2, 0), g.color, if g.shape == "Ball" then Enum.Material.Glass else Enum.Material.SmoothPlastic, if g.shape == "Ball" then Enum.PartType.Ball else nil)
	if g.shape == "Ball" then
		body.Transparency = 0.15
	end
	for _, dx in { -0.25, 0.25 } do
		Greybox.part(m, "Eye", Vector3.new(0.5, 0.5, 0.3), CFrame.new(g.size.X * dx, g.size.Y * 0.7, -g.size.Z / 2), Color3.new(0, 0, 0))
	end
	return m
end

-- ===================== Monsters =====================

local function spawnAt(def: Monsters.Def, zone: string, pos: Vector3): Monster
	counter += 1
	local m: Monster = {
		id = "m" .. counter,
		def = def,
		zone = zone,
		pos = Vector3.new(pos.X, 0, pos.Z),
		home = Vector3.new(pos.X, 0, pos.Z),
		hp = def.hp,
		target = nil,
		nextAttack = 0,
		atk = 0,
		wander = nil,
		wanderAt = 0,
		lonelySince = os.clock(),
		leashing = false,
		st = Traits.newState(),
	}
	monsters[m.id] = m
	return m
end

-- A free spot 45-85 studs from `near`, inside `zone` (if given), off the water, away from the arch.
local function spotNear(near: Vector3, zone: string?, clearOf: { any }, clearance: number): Vector3?
	for _ = 1, 12 do
		local a = roll() * math.pi * 2
		local d = SPAWN_MIN + roll() * (SPAWN_MAX - SPAWN_MIN)
		local p = Vector3.new(near.X + math.cos(a) * d, 0, near.Z + math.sin(a) * d)
		local ok = not ValeBuilder.inWater(p, 4) and flatDist(p, Layout.arrival) > ARRIVAL_SAFE
		if ok and zone then
			ok = ValeBuilder.zoneAt(p) == zone
		end
		if ok then
			for _, t in clearOf do
				if flatDist(t.pos, p) < clearance then
					ok = false
					break
				end
			end
		end
		if ok then
			return p
		end
	end
	return nil
end

-- Debug / scripted spawn of a monster near a position (any zone).
function MonsterService.Spawn(kind: string, near: Vector3): Monster?
	local def = Monsters.byId[kind]
	if not def then
		return nil
	end
	local p = spotNear(near, nil, {}, 0) or near
	return spawnAt(def, ValeBuilder.zoneAt(p) or "MeadowEdge", p)
end

local function moveToward(m: Monster, goal: Vector3, speed: number, dt: number, stopAt: number)
	local delta = Vector3.new(goal.X - m.pos.X, 0, goal.Z - m.pos.Z)
	local d = delta.Magnitude
	if d <= stopAt + 0.05 then
		return
	end
	local nextPos = m.pos + delta.Unit * math.min(speed * dt, d - stopAt)
	if not ValeBuilder.inWater(nextPos, 0) then
		m.pos = nextPos
	end
end

local function hurt(m: Monster, t: any, dmg: number)
	deliverHit(t, { dodged = false, crit = false, damage = math.max(1, math.floor(dmg + 0.5)) }, m)
end

local function pulseDamage(m: Monster, t: any, mult: number): number
	local atk = Traits.mods(m, os.clock())
	return Combat.mitigate(atk * mult, t.derived.defense)
end

-- Targets within r of the monster. "Raid-wide" pulses use r = 9999; they still only reach targets the monster
-- could be fighting (3x aggro, the distance at which it drops a target), never players across the map.
local function pawnsNear(m: Monster, r: number): { any }
	r = math.min(r, m.def.aggro * 3)
	local out = {}
	for _, t in currentPawns do
		if targetable(t) and flatDist(t.pos, m.pos) <= r then
			table.insert(out, t)
		end
	end
	return out
end

local function removeAdds(ownerId: string)
	for id, o in monsters do
		if o.owner == ownerId then
			monsters[id] = nil
		end
	end
end

-- Carries out the acts the trait engine returns (summons, area hits, buffs...).
local function runActs(m: Monster, acts: { any }, now: number)
	for _, ev in acts do
		local a = ev.act
		if a == "summon" then
			local d = Monsters.byId[ev.kind]
			if d then
				for _ = 1, ev.n or 1 do
					local ang = roll() * math.pi * 2
					local s = spawnAt(d, m.zone, m.pos + Vector3.new(math.cos(ang), 0, math.sin(ang)) * (5 + roll() * 5))
					s.summoned, s.owner, s.target = true, m.id, m.target
				end
			end
		elseif a == "pulse" or a == "puff" or a == "blast" then
			local dmg = if a == "blast" then ev.mult else ev.dmg
			for _, t in pawnsNear(m, ev.r or 8) do
				if (dmg or 0) > 0 then
					hurt(m, t, pulseDamage(m, t, dmg))
				end
				if ev.fx then
					deliverFx(t, ev.fx)
				end
			end
			if a == "blast" then
				monsters[m.id] = nil
				MonsterService.OnDeath(m, if m.target and not m.target.player then m.target else nil)
			end
		elseif a == "hex" then
			local pool = pawnsNear(m, 9999)
			for _ = 1, math.min(ev.n or 1, #pool) do
				local t = table.remove(pool, rng:NextInteger(1, #pool))
				deliverFx(t, ev.fx)
				if ev.fx2 then
					deliverFx(t, ev.fx2)
				end
			end
		elseif a == "bomb" then
			local best, bestF = nil, 2
			for _, t in pawnsNear(m, 9999) do
				if t.hp / t.maxHp < bestF then
					best, bestF = t, t.hp / t.maxHp
				end
			end
			if best then
				hurt(m, best, pulseDamage(m, best, ev.mult or 1.2))
			end
		elseif a == "strike" then
			local t = m.target
			if t and targetable(t) then
				hurt(m, t, pulseDamage(m, t, ev.mult or 1.5))
				if ev.fx then
					deliverFx(t, ev.fx)
				end
			end
		elseif a == "buff" then
			for _, o in monsters do
				if string.sub(o.def.id, 1, #ev.who) == ev.who and flatDist(o.pos, m.pos) <= (ev.r or 20) then
					o.st.atkBuff, o.st.atkBuffUntil = ev.atk, now + (ev.dur or 6)
				end
			end
		elseif a == "healAlly" then
			local best, bestF = nil, 0.999
			for _, o in monsters do
				if o ~= m and flatDist(o.pos, m.pos) <= (ev.r or 12) and o.hp / o.def.hp < bestF then
					best, bestF = o, o.hp / o.def.hp
				end
			end
			if best then
				best.hp = math.min(best.def.hp, best.hp + best.def.hp * (ev.frac or 0.1))
			end
		end
	end
end

local function tickMonster(m: Monster, pawns: { any }, dt: number, now: number)
	local def = m.def
	local acts = Traits.tick(m, now, dt)
	if m.target then -- boss pulses, bombs and summons only happen in a fight
		runActs(m, acts, now)
	end
	if m.st.deadUntil then
		return -- an undead waiting to rise again
	end
	if m.target and (not targetable(m.target) or flatDist(m.pos, m.target.pos) > def.aggro * 3) then
		m.target = nil
	end
	if not m.leashing and flatDist(m.pos, m.home) > def.leash then
		m.leashing = true
		m.target = nil
	end
	if m.leashing then
		moveToward(m, m.home, def.speed * 1.3, dt, 0)
		if flatDist(m.pos, m.home) < 2 then
			m.leashing = false
			m.hp = def.hp
			m.st = Traits.newState() -- a reset boss starts its phases over
			removeAdds(m.id)
		end
		return
	end
	if not m.target then
		local best, bestD = nil, def.aggro
		for _, t in pawns do
			if targetable(t) then
				local d = flatDist(m.pos, t.pos)
				if d <= bestD then
					best, bestD = t, d
				end
			end
		end
		if best then
			m.target = best
			m.nextAttack = now + 0.6
		end
	end
	local t = m.target
	if t then
		local d = flatDist(m.pos, t.pos)
		if d > Combat.MELEE_RANGE - 1 then
			moveToward(m, t.pos, def.speed, dt, Combat.MELEE_RANGE - 1.5)
		end
		if d <= Combat.MELEE_RANGE and now >= m.nextAttack and not Traits.untargetable(m, now) then
			local atk, interval = Traits.mods(m, now)
			m.nextAttack = now + interval
			local mult, free, startFx = Traits.beforeAttack(m)
			local ignore = Traits.spectral(m)
			for i = 1, 1 + free do
				if not targetable(t) then
					break
				end
				local tgt = t.derived
				if ignore > 0 then
					tgt = { defense = tgt.defense * (1 - ignore), dodge = tgt.dodge }
				end
				local hit = Combat.roll(roll, { attack = atk * mult, crit = def.crit }, tgt)
				deliverHit(t, hit, m)
				if not hit.dodged then
					local fx, heal = Traits.afterHit(m, roll, hit.damage)
					if i == 1 then
						for _, f in startFx do
							table.insert(fx, f)
						end
					end
					for _, f in fx do
						deliverFx(t, f)
					end
					m.hp = math.min(def.hp, m.hp + heal)
				end
			end
		end
	else
		if now >= m.wanderAt then
			m.wanderAt = now + 4 + roll() * 4
			local a = roll() * math.pi * 2
			m.wander = m.home + Vector3.new(math.cos(a), 0, math.sin(a)) * (roll() * 18)
		end
		local w = m.wander
		if w then
			moveToward(m, w, def.speed * 0.4, dt, 0.5)
		end
	end
end

-- Damages a monster (from an adventurer). Returns true if it died (it is removed).
function MonsterService.Damage(m: Monster, damage: number, attacker: any): boolean
	if not monsters[m.id] then
		return false
	end
	local now = os.clock()
	damage = Traits.incoming(m, damage, now)
	if damage <= 0 then
		return false
	end
	m.hp -= damage
	local wb = m.wb
	if wb then
		local uid = attacker and attacker.party and attacker.party.player.UserId
		if uid then
			wb.dmgBy[uid] = (wb.dmgBy[uid] or 0) + damage
		end
		wb.pending += damage
		m.hp = math.max(1, m.hp) -- only the shared pool can kill a world boss
	end
	local reflect, acts = Traits.afterDamaged(m, damage, now)
	if reflect >= 1 and targetable(attacker) then
		hurt(m, attacker, reflect)
	end
	runActs(m, acts, now)
	if m.hp <= 0 then
		local rises, deathActs = Traits.onDeath(m, now)
		if rises then
			m.hp = 1
			return false
		end
		runActs(m, deathActs, now)
		monsters[m.id] = nil
		return true
	end
	if not m.target and not m.leashing and targetable(attacker) then
		m.target = attacker
		m.nextAttack = os.clock() + 0.6
	end
	return false
end

function MonsterService.Alive(m: Monster): boolean
	return monsters[m.id] ~= nil
end

function MonsterService.Get(id: string): Monster?
	return monsters[id]
end

-- Monsters (not walking home) within r studs of pos, nearest first.
function MonsterService.InRange(pos: Vector3, r: number): { Monster }
	local out = {}
	for _, m in monsters do
		if not m.leashing and flatDist(m.pos, pos) <= r and not Traits.untargetable(m, os.clock()) then
			table.insert(out, m)
		end
	end
	table.sort(out, function(a, b)
		return flatDist(a.pos, pos) < flatDist(b.pos, pos)
	end)
	return out
end

-- Monsters currently attacking a pawn.
function MonsterService.Attackers(pawn: any): { Monster }
	local out = {}
	for _, m in monsters do
		if m.target == pawn then
			table.insert(out, m)
		end
	end
	return out
end

function MonsterService.Snapshot(): { any }
	local out = {}
	for _, m in monsters do
		table.insert(out, { k = m.id, kind = m.def.id, x = math.floor(m.pos.X * 10) / 10, z = math.floor(m.pos.Z * 10) / 10, hp = math.max(0, math.ceil(m.hp)), mh = m.def.hp, ak = m.atk })
	end
	return out
end

-- ===================== Lost Packs =====================

-- Drops a Lost Pack (a party wipe's share of the bag) that any party can loot for 5 minutes.
function MonsterService.DropPack(pos: Vector3, bag: { any }, owner: string)
	if #bag == 0 then
		return
	end
	counter += 1
	local folder = workspace:FindFirstChild("Vale") or workspace
	local cf = CFrame.new(pos.X, 1.25, pos.Z)
	local model = Greybox.asset(folder, "Props.LostPack", cf, Vector3.new(3, 2.5, 3), function()
		return Greybox.part(folder, "LostPack", Vector3.new(3, 2.5, 3), cf, Color3.fromRGB(150, 105, 60), Enum.Material.Fabric)
	end)
	model.Name = "LostPack"
	local host = if model:IsA("BasePart") then model else AssetLoader.LargestPart(model)
	if host then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(200, 40)
		bb.StudsOffset = Vector3.new(0, 3, 0)
		bb.MaxDistance = 200
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.TextColor3 = Color3.fromRGB(255, 205, 90)
		l.TextStrokeTransparency = 0.3
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.Text = `Lost Pack ({owner})`
		l.Parent = bb
		bb.Parent = host
	end
	table.insert(packs, { id = "pack" .. counter, pos = Vector3.new(pos.X, 0, pos.Z), bag = bag, owner = owner, expiresAt = os.clock() + Combat.LOST_PACK_SECONDS, model = model })
end

function MonsterService.Packs(): { Pack }
	return packs
end

function MonsterService.PackNear(pos: Vector3, r: number): Pack?
	for _, p in packs do
		if flatDist(p.pos, pos) <= r then
			return p
		end
	end
	return nil
end

-- Removes a pack from the world (it was emptied or expired).
function MonsterService.RemovePack(pack: Pack)
	local i = table.find(packs, pack)
	if i then
		table.remove(packs, i)
		pack.model:Destroy()
	end
end

-- Mini bosses stand at their lair with their escort; 30 s after one dies it comes back.
tickLairs = function(now: number)
	for _, def in Monsters.list do
		if def.boss == "mini" and def.lair then
			local s = lairBoss[def.id] or { m = nil, respawnAt = 0 }
			lairBoss[def.id] = s
			if s.m and not monsters[s.m.id] then
				removeAdds(s.m.id)
				for id, o in monsters do
					if o.lair == def.id then
						monsters[id] = nil
					end
				end
				s.m, s.respawnAt = nil, now + LAIR_RESPAWN
			end
			local lair = lairById[def.lair]
			if not s.m and now >= s.respawnAt and lair then
				local b = spawnAt(def, lair.zone, lair.pos)
				b.fixed, b.lair = true, def.id
				s.m = b
				local escort = def.escort or {}
				for i, kind in escort do
					local ed = Monsters.byId[kind]
					if ed then
						local ang = i / #escort * math.pi * 2
						local e = spawnAt(ed, lair.zone, lair.pos + Vector3.new(math.cos(ang), 0, math.sin(ang)) * 10)
						e.fixed, e.lair = true, def.id
					end
				end
			end
		end
	end
end

-- ===================== Tick (called by ExpeditionService at 4 Hz) =====================

function MonsterService.Tick(dt: number, pawns: { any }, now: number)
	for i = #packs, 1, -1 do
		if now >= packs[i].expiresAt then
			MonsterService.RemovePack(packs[i])
		end
	end

	-- Spawn anchors: standing adventurers and player characters. Spawning only happens in zones that hold one.
	local anchors: { { pos: Vector3 } } = {}
	for _, t in pawns do
		if targetable(t) then
			table.insert(anchors, t)
		end
	end
	local players = refreshPlayerTargets()
	for _, t in players do
		if targetable(t) then
			table.insert(anchors, t)
		end
	end
	local byZone: { [string]: { any } } = {}
	for _, t in anchors do
		local z = ValeBuilder.zoneAt(t.pos)
		if z then
			local l = byZone[z] or {}
			byZone[z] = l
			table.insert(l, t)
		end
	end
	local alive: { [string]: number } = {}
	for _, m in monsters do
		if not m.fixed and not m.summoned then
			alive[m.zone] = (alive[m.zone] or 0) + 1
		end
	end
	for zoneId, list in byZone do
		local zone = Zones.byId[zoneId]
		local cfg = zone and zone.monsters
		local cap = if cfg then cfg.cap * SPAWN_MULT else 0
		if cfg and #cfg.kinds > 0 and (alive[zoneId] or 0) < cap and now >= (nextSpawn[zoneId] or 0) then
			nextSpawn[zoneId] = now + SPAWN_GAP
			local def = Monsters.byId[cfg.kinds[rng:NextInteger(1, #cfg.kinds)]]
			local near = list[rng:NextInteger(1, #list)]
			local p = def and spotNear(near.pos, zoneId, anchors, def.aggro + 5)
			if def and p then
				local n = if def.group then rng:NextInteger(def.group[1], def.group[2]) else 1
				n = math.min(n, cap - (alive[zoneId] or 0))
				for i = 1, n do
					spawnAt(def, zoneId, if i == 1 then p else p + Vector3.new(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6)))
				end
			end
		end
	end

	local targets = table.clone(pawns)
	table.move(players, 1, #players, #targets + 1, targets)
	currentPawns = targets
	tickLairs(now)
	-- Per-monster context for the trait engine: nearby orcs / kin, and adds each boss has out.
	local list: { Monster } = {}
	for _, m in monsters do
		m.st.allies, m.st.kin, m.st.owned = 0, 0, {}
		table.insert(list, m)
	end
	for i, a in list do
		if a.summoned and a.owner then
			local boss = monsters[a.owner]
			if boss then
				boss.st.owned[a.def.id] = (boss.st.owned[a.def.id] or 0) + 1
			else
				monsters[a.id] = nil
			end
		end
		for j = i + 1, #list do
			local b = list[j]
			if flatDist(a.pos, b.pos) <= 20 then
				if a.def.id == b.def.id then
					a.st.kin += 1
					b.st.kin += 1
				end
				if string.sub(a.def.id, 1, 4) == "orc_" and string.sub(b.def.id, 1, 4) == "orc_" then
					a.st.allies += 1
					b.st.allies += 1
				end
			end
		end
	end
	for _, m in list do
		local id = m.id
		if not monsters[id] then
			continue
		end
		tickMonster(m, targets, dt, now)
		-- Despawn when no adventurer or player has been near for a while.
		local near = m.target ~= nil or m.fixed == true
		if not near then
			for _, t in anchors do
				if flatDist(t.pos, m.pos) <= DESPAWN_RANGE then
					near = true
					break
				end
			end
		end
		if near then
			m.lonelySince = now
		elseif now - m.lonelySince > DESPAWN_AFTER then
			monsters[id] = nil
		end
	end
	MonsterService.OnTick(now)
end

-- The nearest living boss in a zone (the "Hunt a boss" focus), or nil.
function MonsterService.BossIn(zone: string, from: Vector3): Monster?
	local best, bestD = nil, math.huge
	for _, m in monsters do
		if m.def.boss and m.zone == zone and not m.leashing and not Traits.untargetable(m, os.clock()) then
			local d = flatDist(m.pos, from)
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best
end

-- A monster that stays put and never despawns (world bosses). Returns it.
function MonsterService.SpawnFixed(def: Monsters.Def, zone: string, pos: Vector3): Monster
	local m = spawnAt(def, zone, pos)
	m.fixed = true
	return m
end

function MonsterService.Remove(m: Monster)
	monsters[m.id] = nil
	removeAdds(m.id)
end

function MonsterService.Init()
	for _, def in Monsters.list do
		MonsterService.Template(def.id, def.asset, function()
			return greyboxMonster(def)
		end)
	end
end

return MonsterService
