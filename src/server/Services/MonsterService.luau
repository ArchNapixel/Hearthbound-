--!strict
-- Thornwood Vale monsters and Lost Packs (P5).
-- A monster is a plain server table (position, HP, target): no Humanoid and no server-side model.
-- Clients clone ReplicatedStorage.FieldModels.<monsterId> (built here through AssetLoader, with an
-- AnimationController) and interpolate the positions ExpeditionService streams in its 4 Hz Field
-- snapshot. ExpeditionService drives this module from that loop (Tick) and handles hits on
-- adventurers through the OnHit hook, so this module never requires ExpeditionService.
-- Monsters spawn only near parties (per-zone caps in Data/Zones), despawn when no party is near,
-- chase within their aggro radius, and walk home (healing fully) when pulled past their leash.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monsters = require(ReplicatedStorage.Shared.Data.Monsters)
local Zones = require(ReplicatedStorage.Shared.Data.Zones)
local Combat = require(ReplicatedStorage.Shared.Expedition.Combat)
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
	wander: Vector3?,
	wanderAt: number,
	lonelySince: number,
	leashing: boolean,
}

export type Pack = { id: string, pos: Vector3, bag: { any }, owner: string, expiresAt: number, model: Instance }

local SPAWN_GAP = 6 -- seconds between spawns in one zone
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
		wander = nil,
		wanderAt = 0,
		lonelySince = os.clock(),
		leashing = false,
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

local function tickMonster(m: Monster, pawns: { any }, dt: number, now: number)
	local def = m.def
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
		if d <= Combat.MELEE_RANGE and now >= m.nextAttack then
			m.nextAttack = now + def.interval
			MonsterService.OnHit(t, Combat.roll(roll, def, t.derived), m)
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
	m.hp -= damage
	if m.hp <= 0 then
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
		if not m.leashing and flatDist(m.pos, pos) <= r then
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
		table.insert(out, { k = m.id, kind = m.def.id, x = math.floor(m.pos.X * 10) / 10, z = math.floor(m.pos.Z * 10) / 10, hp = math.max(0, math.ceil(m.hp)), mh = m.def.hp })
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

-- ===================== Tick (called by ExpeditionService at 4 Hz) =====================

function MonsterService.Tick(dt: number, pawns: { any }, now: number)
	for i = #packs, 1, -1 do
		if now >= packs[i].expiresAt then
			MonsterService.RemovePack(packs[i])
		end
	end

	-- Spawning: only in zones that have standing adventurers in them.
	local byZone: { [string]: { any } } = {}
	for _, t in pawns do
		if targetable(t) then
			local z = ValeBuilder.zoneAt(t.pos)
			if z then
				local l = byZone[z] or {}
				byZone[z] = l
				table.insert(l, t)
			end
		end
	end
	local alive: { [string]: number } = {}
	for _, m in monsters do
		alive[m.zone] = (alive[m.zone] or 0) + 1
	end
	for zoneId, list in byZone do
		local zone = Zones.byId[zoneId]
		local cfg = zone and zone.monsters
		if cfg and #cfg.kinds > 0 and (alive[zoneId] or 0) < cfg.cap and now >= (nextSpawn[zoneId] or 0) then
			nextSpawn[zoneId] = now + SPAWN_GAP
			local def = Monsters.byId[cfg.kinds[rng:NextInteger(1, #cfg.kinds)]]
			local near = list[rng:NextInteger(1, #list)]
			local p = def and spotNear(near.pos, zoneId, pawns, def.aggro + 5)
			if def and p then
				spawnAt(def, zoneId, p)
			end
		end
	end

	for id, m in monsters do
		tickMonster(m, pawns, dt, now)
		-- Despawn when no adventurer has been near for a while.
		local near = m.target ~= nil
		if not near then
			for _, t in pawns do
				if targetable(t) and flatDist(t.pos, m.pos) <= DESPAWN_RANGE then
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
end

function MonsterService.Init()
	for _, def in Monsters.list do
		MonsterService.Template(def.id, def.asset, function()
			return greyboxMonster(def)
		end)
	end
end

return MonsterService
