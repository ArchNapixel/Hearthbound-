--!strict
-- Pantry stacks, pinches, dishes. Freshness is never ticked: it is derived from the harvest
-- timestamp and the decay multiplier of the stack's storage + preservation.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Types = require(ReplicatedStorage.Shared.Types)
local Cook = require(ReplicatedStorage.Shared.Cooking.Cook)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)

type Stack = Types.IngredientStack
type Profile = Types.PlayerProfile

local MAX_STACKS = 120
local MAX_DISHES = 60
local MERGE_WINDOW = 600 -- stacks harvested within 10 min of each other merge

local InventoryService = {}

function InventoryService.uid(): string
	return string.sub(HttpService:GenerateGUID(false), 1, 12)
end

function InventoryService.mult(s: Stack): number
	return Cook.decayMult(s.s, s.p)
end

function InventoryService.freshness(s: Stack, now: number?): number
	local def = Ingredients.byId[s.id]
	if not def then
		return 0
	end
	return Cook.freshness(def.halfLifeHours, s.t, now or os.time(), InventoryService.mult(s))
end

local function sameP(a: { string }?, b: { string }?): boolean
	local x: { string }, y: { string } = a or {}, b or {}
	if #x ~= #y then
		return false
	end
	for i, v in x do
		if y[i] ~= v then
			return false
		end
	end
	return true
end

-- Finds a pantry stack by its stable uid.
function InventoryService.find(data: Profile, uid: string): (number?, Stack?)
	for i, s in data.pantry do
		if s.uid == uid then
			return i, s
		end
	end
	return nil, nil
end

-- Adds a stack, merging into a compatible one (keeps the OLDER timestamp: conservative).
-- A stack that doesn't merge keeps its uid if it has one, otherwise gets a new one.
function InventoryService.addStack(data: Profile, stack: Stack): boolean
	for _, s in data.pantry do
		if s.id == stack.id and s.q == stack.q and s.s == stack.s and sameP(s.p, stack.p) and math.abs(s.t - stack.t) <= MERGE_WINDOW then
			s.n += stack.n
			s.t = math.min(s.t, stack.t)
			return true
		end
	end
	if #data.pantry >= MAX_STACKS then
		return false
	end
	if stack.uid == "" or InventoryService.find(data, stack.uid) then
		stack.uid = InventoryService.uid()
	end
	table.insert(data.pantry, stack)
	return true
end

function InventoryService.give(player: Player, id: string, q: number, n: number, harvestedAt: number?): boolean
	local data = DataService.Get(player)
	local def = Ingredients.byId[id]
	if not data or not def then
		return false
	end
	if def.pinchesPerUnit then
		data.pinches[id] = (data.pinches[id] or 0) + def.pinchesPerUnit * n
		DataService.Replicate(player, "pinches")
		return true
	end
	local ok = InventoryService.addStack(data, { uid = "", id = id, q = math.clamp(math.floor(q), 1, 5), t = harvestedAt or os.time(), n = n, s = "Pantry" })
	DataService.Replicate(player, "pantry")
	return ok
end

-- Removes one unit from a pantry stack (by uid); returns a copy describing the unit.
function InventoryService.takeOne(data: Profile, uid: string): Stack?
	local index, s = InventoryService.find(data, uid)
	if not index or not s or s.n < 1 then
		return nil
	end
	s.n -= 1
	local unit: Stack = { uid = "", id = s.id, q = s.q, t = s.t, n = 1, s = s.s, p = s.p }
	if s.n <= 0 then
		table.remove(data.pantry, index)
	end
	return unit
end

function InventoryService.usePinch(player: Player, id: string, count: number): boolean
	local data = DataService.Get(player)
	if not data or (data.pinches[id] or 0) < count then
		return false
	end
	data.pinches[id] -= count
	DataService.Replicate(player, "pinches")
	return true
end

function InventoryService.addDish(player: Player, dish: Types.DishItem): boolean
	local data = DataService.Get(player)
	if not data or #data.dishes >= MAX_DISHES then
		return false
	end
	table.insert(data.dishes, dish)
	DataService.Replicate(player, "dishes")
	return true
end

function InventoryService.removeDish(player: Player, uid: string): Types.DishItem?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	for i, d in data.dishes do
		if d.uid == uid then
			table.remove(data.dishes, i)
			DataService.Replicate(player, "dishes")
			return d
		end
	end
	return nil
end

local STORAGE_UPGRADE: { [string]: string? } = { Pantry = nil, Icebox = "icebox", Cellar = "cellar" }

function InventoryService.Init()
	-- Move a stack between storages. Rebasing the timestamp keeps current freshness, so
	-- cold storage only slows FUTURE decay (no retroactive refreshing).
	Net.On("PantryStore", function(player, uid: string, storage: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, s = InventoryService.find(data, uid)
		if not data or not s or (storage ~= "Pantry" and storage ~= "Icebox" and storage ~= "Cellar") then
			return
		end
		local need = STORAGE_UPGRADE[storage]
		if need and not data.tavern.upgrades[need] then
			Net.Fire("Notify", player, `You need a {storage} first (tavern upgrade).`, "bad")
			return
		end
		local now = os.time()
		local oldMult = InventoryService.mult(s)
		local newMult = Cook.decayMult(storage, s.p)
		s.t = Cook.rebase(s.t, now, oldMult, newMult)
		s.s = storage
		DataService.Replicate(player, "pantry")
	end)

	-- Preserve a whole stack. Cost scales with unit count; changes flavor (Cook.PRESERVE_FLAVOR)
	-- and slows decay (Cook.PRESERVE_MULT). Timestamp is rebased like a storage move.
	Net.On("PantryPreserve", function(player, uid: string, kind: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, s = InventoryService.find(data, uid)
		if not data or not s or not Cook.PRESERVE_MULT[kind] then
			return
		end
		local def = Ingredients.byId[s.id]
		if not def or def.category == "Wood" or def.category == "Seasoning" then
			return
		end
		for _, p in (s.p or {}) :: { string } do
			if p == kind then
				Net.Fire("Notify", player, "Already " .. string.lower(kind) .. ".", "bad")
				return
			end
		end
		if kind == "Salted" and not InventoryService.usePinch(player, "salt", 3 * s.n) then
			Net.Fire("Notify", player, `Salting needs {3 * s.n} pinches of salt.`, "bad")
			return
		elseif kind == "Pickled" and not InventoryService.usePinch(player, "vinegar", 3 * s.n) then
			Net.Fire("Notify", player, `Pickling needs {3 * s.n} splashes of vinegar.`, "bad")
			return
		elseif kind == "Smoked" then
			if not data.tavern.upgrades.smoker then
				Net.Fire("Notify", player, "You need a Smoker (tavern upgrade).", "bad")
				return
			end
			local woodUid: string? = nil
			for _, w in data.pantry do
				local wd = Ingredients.byId[w.id]
				if wd and wd.category == "Wood" then
					woodUid = w.uid
					break
				end
			end
			if not woodUid then
				Net.Fire("Notify", player, "Smoking needs a piece of wood.", "bad")
				return
			end
			InventoryService.takeOne(data, woodUid)
		end
		local now = os.time()
		local oldMult = InventoryService.mult(s)
		local p = table.clone(s.p or {})
		table.insert(p, kind)
		table.sort(p)
		s.t = Cook.rebase(s.t, now, oldMult, Cook.decayMult(s.s, p))
		s.p = p
		DataService.Replicate(player, "pantry")
		Net.Fire("Notify", player, `{def.name} x{s.n} {string.lower(kind)}.`, "good")
	end)
end

return InventoryService
