--!strict
-- World bosses (Doc 15 §8): always up, one global health pool shared by every server through MemoryStore.
-- Each server fights its own copy; damage is batched into the pool every 2 s and the copy mirrors the
-- pool's HP. The copy can never die on its own (MonsterService.Damage clamps world bosses to 1 HP):
-- when the pool reaches 0 every server pays its own players by share of max HP, then re-arms 60 s later.
-- No MemoryStore (Studio without API access) -> the pool is simply local to this server.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monsters = require(ReplicatedStorage.Shared.Data.Monsters)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local MonsterService = require(script.Parent.MonsterService)

local REARM = 60 -- seconds the boss stays dead
local SYNC = 2
local map = MemoryStoreService:GetSortedMap("WorldBosses")

type Pool = { gen: number, hp: number, deadAt: number }
type Slot = { def: Monsters.Def, lair: any, m: any?, gen: number, hp: number, paid: boolean, deadAt: number }
local slots: { Slot } = {}

local WorldBossService = {}

-- Pays one drop list straight into a player's profile (no expedition bag, no carry weight).
local function grant(player: Player, drops: { Monsters.Drop }, level: number)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local q = math.clamp(2 + math.floor(level / 5), 1, 5)
	for _, d in drops do
		local n = math.random(d.min, d.max)
		if d.kind == "Gold" then
			DataService.AddGold(player, n)
		elseif d.kind == "Ingredient" then
			InventoryService.give(player, d.id, q, n)
		elseif d.kind == "Material" then
			data.materials[d.id] = (data.materials[d.id] or 0) + n
			DataService.Replicate(player, "materials")
		elseif d.kind == "Consumable" then
			data.consumables[d.id] = (data.consumables[d.id] or 0) + n
			DataService.Replicate(player, "consumables")
		end
	end
end

local function pay(s: Slot)
	local m, rw = s.m, s.def.rewards
	if s.paid or not m or not m.wb or not rw then
		return
	end
	s.paid = true
	local ranked = {}
	for uid, dmg in m.wb.dmgBy do
		table.insert(ranked, { uid = uid, share = dmg / s.def.hp })
	end
	table.sort(ranked, function(a, b)
		return a.share > b.share
	end)
	for rank, r in ranked do
		local player = Players:GetPlayerByUserId(r.uid)
		local data = player and DataService.Get(player)
		if player and data and r.share >= 0.01 then
			grant(player, rw.participation, s.def.level)
			local msg = `{s.def.name} has fallen! You dealt {math.floor(r.share * 1000) / 10}% of its health.`
			if r.share >= 0.05 then
				grant(player, rw.contributor, s.def.level)
				local t = s.def.trophy
				if t and (not data.trophies[t] or math.random() < 0.1) then
					data.trophies[t] = (data.trophies[t] or 0) + 1
					DataService.Replicate(player, "trophies")
					msg ..= ` Trophy won: {Monsters.trophies[t] or t}!`
				end
			end
			if rank <= 3 then
				grant(player, rw.top3, s.def.level)
				msg ..= ` Top #{rank} on this server!`
			end
			Net.Fire("Notify", player, msg, "good")
		end
	end
end

local function spawn(s: Slot, hp: number)
	local m = MonsterService.SpawnFixed(s.def, s.lair.zone, s.lair.pos)
	m.lair = s.def.id
	m.wb = { pending = 0, dmgBy = {} }
	m.hp = math.max(1, hp)
	s.m, s.paid = m, false
end

-- One round trip: add this server's damage, read back the pool, re-arm it when it has been dead long enough.
local function sync(s: Slot)
	local m = s.m
	local dmg = if m and m.wb then m.wb.pending else 0
	if m and m.wb then
		m.wb.pending = 0
	end
	local key, max = s.def.id, s.def.hp
	local ok, pool = pcall(function()
		return map:UpdateAsync(key, function(old: Pool?)
			local p: Pool = old or { gen = 1, hp = max, deadAt = 0 }
			if p.hp <= 0 then
				if os.time() - p.deadAt >= REARM then
					return { gen = p.gen + 1, hp = max, deadAt = 0 }
				end
				return p -- the damage landed on a corpse
			end
			p.hp = math.max(0, p.hp - dmg)
			if p.hp == 0 then
				p.deadAt = os.time()
			end
			return p
		end, 90)
	end)
	if not ok then -- no MemoryStore: a local pool
		local hp = math.max(0, s.hp - dmg)
		if hp == 0 and s.hp > 0 then
			s.deadAt = os.time()
		elseif hp == 0 and os.time() - s.deadAt >= REARM then
			hp, s.gen = max, s.gen + 1
		end
		pool = { gen = s.gen, hp = hp, deadAt = s.deadAt }
	end
	s.hp, s.deadAt = pool.hp, pool.deadAt
	if pool.hp <= 0 then
		if m then
			pay(s)
			MonsterService.Remove(m)
			s.m = nil
		end
	elseif not s.m or pool.gen ~= s.gen then
		if s.m then
			MonsterService.Remove(s.m)
		end
		s.gen = pool.gen
		spawn(s, pool.hp)
	else
		m.hp = math.max(1, pool.hp)
	end
end

function WorldBossService.Start()
	for _, def in Monsters.list do
		if def.boss == "world" and def.lair then
			for _, l in require(ReplicatedStorage.Shared.Data.WorldLayout).Vale.lairs do
				if l.id == def.lair then
					table.insert(slots, { def = def, lair = l, m = nil, gen = 0, hp = def.hp, paid = false, deadAt = 0 })
				end
			end
		end
	end
	task.spawn(function()
		while true do
			for _, s in slots do
				local ok, err = pcall(sync, s)
				if not ok then
					warn("WorldBoss sync failed: " .. tostring(err))
				end
			end
			task.wait(SYNC)
		end
	end)
end

return WorldBossService
