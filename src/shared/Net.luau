--!strict
-- Remote contract + guarded wrappers. The server creates every remote listed in Contract;
-- clients only ever send intents. Every client->server call is rate limited (token bucket),
-- arity/type checked, and NaN/inf/oversized-string sanitized before a handler sees it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type Spec = {
	kind: "Event" | "Function",
	dir: "C2S" | "S2C",
	rate: number?, -- client->server: max sustained calls/sec (burst = 2x)
	args: { string }?, -- client->server: typeof() per argument; suffix "?" = optional
}

local Contract: { [string]: Spec } = {
	-- ===== Server -> Client =====
	State = { kind = "Event", dir = "S2C" }, -- (key: string, value: any) replicated profile slice
	Notify = { kind = "Event", dir = "S2C" }, -- (text: string, tone: "info"|"good"|"bad")
	KitchenState = { kind = "Event", dir = "S2C" }, -- (snapshot) ~4 Hz while cooking
	KitchenOpen = { kind = "Event", dir = "S2C" }, -- (isOpen: boolean)
	CutBeat = { kind = "Event", dir = "S2C" }, -- (compId, style, beatSeconds, taps) start of a cutting minigame
	GradeReveal = { kind = "Event", dir = "S2C" }, -- (result table)
	OpenPanel = { kind = "Event", dir = "S2C" }, -- (panel: string) server-side prompt opened a UI
	ExpeditionState = { kind = "Event", dir = "S2C" }, -- (live party summary | false) ~1 Hz while a party is out
	Field = { kind = "Event", dir = "S2C" }, -- (snapshot) 4 Hz to everyone: pawn + monster positions/HP and hits since the last one
	Diners = { kind = "Event", dir = "S2C" }, -- (list) 4 Hz to everyone: tavern customers { k, c, n, x, y, z, s }
	TavernState = { kind = "Event", dir = "S2C" }, -- (state) ~1 Hz to the owner: day, phase, seconds left, orders, today's books

	-- ===== Client -> Server (intents) =====
	MarketBuy = { kind = "Event", dir = "C2S", rate = 6, args = { "string", "number" } }, -- (ingredientId, units)
	MarketSellDish = { kind = "Event", dir = "C2S", rate = 6, args = { "string" } }, -- (dishUid)
	MarketSellIngredient = { kind = "Event", dir = "C2S", rate = 6, args = { "string", "number" } }, -- (stackUid, count)
	PantryStore = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "string" } }, -- (stackUid, storage)
	PantryPreserve = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "string" } }, -- (stackUid, "Salted"|"Pickled"|"Dried"|"Smoked")

	KitchenClose = { kind = "Event", dir = "C2S", rate = 4, args = {} },
	KitchenTake = { kind = "Event", dir = "C2S", rate = 6, args = { "string" } }, -- (stackUid) -> counter
	KitchenWash = { kind = "Event", dir = "C2S", rate = 4, args = { "string" } }, -- (compId)
	KitchenGut = { kind = "Event", dir = "C2S", rate = 4, args = { "string" } },
	KitchenButcher = { kind = "Event", dir = "C2S", rate = 4, args = { "string" } },
	KitchenGrind = { kind = "Event", dir = "C2S", rate = 4, args = { "string" } },
	KitchenCutStart = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "string" } }, -- (compId, style)
	KitchenCutTap = { kind = "Event", dir = "C2S", rate = 12, args = {} }, -- server timestamps receipt
	KitchenMove = { kind = "Event", dir = "C2S", rate = 6, args = { "string", "string" } }, -- (compId, stationId|"Counter")
	KitchenKnob = { kind = "Event", dir = "C2S", rate = 10, args = { "string", "number" } }, -- (stationId, 0..1)
	KitchenFat = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "string" } }, -- (stationId, fatId)
	KitchenFill = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "string" } }, -- (stationId, liquidId)
	KitchenSeason = { kind = "Event", dir = "C2S", rate = 8, args = { "string", "string" } }, -- (stationId|compId, seasoningId)
	KitchenTaste = { kind = "Function", dir = "C2S", rate = 2, args = { "string" } }, -- (stationId|compId) -> string
	KitchenPlate = { kind = "Event", dir = "C2S", rate = 2, args = { "table", "table", "string?" } }, -- (compIds, positions, garnishCompId)
	KitchenDiscard = { kind = "Event", dir = "C2S", rate = 4, args = { "string" } },
	KitchenWood = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "string" } }, -- (stationId, woodId)

	LibraryRead = { kind = "Event", dir = "C2S", rate = 2, args = { "string" } }, -- (bookId)

	-- ===== Guild, party, equipment (P4) =====
	GuildHire = { kind = "Event", dir = "C2S", rate = 2, args = { "number" } }, -- (board slot 1..4)
	GuildDismiss = { kind = "Event", dir = "C2S", rate = 2, args = { "string" } }, -- (adventurerId)
	GuildBuyGear = { kind = "Event", dir = "C2S", rate = 4, args = { "string" } }, -- (gearId | consumableId)
	PartySet = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "boolean" } }, -- (adventurerId, inParty)
	SpendStat = { kind = "Event", dir = "C2S", rate = 8, args = { "string", "string", "number" } }, -- (adventurerId, stat, points)
	ChoosePerk = { kind = "Event", dir = "C2S", rate = 2, args = { "string", "string" } }, -- (adventurerId, perkId)
	Equip = { kind = "Event", dir = "C2S", rate = 6, args = { "string", "string", "string" } }, -- (adventurerId, gearUid, slot)
	Unequip = { kind = "Event", dir = "C2S", rate = 6, args = { "string", "string" } }, -- (adventurerId, slot)
	TreatInjury = { kind = "Event", dir = "C2S", rate = 2, args = { "string", "string" } }, -- (adventurerId, restorative dishUid)
	-- ===== Expedition (P4) + Overview Map commands (P5) =====
	Dispatch = { kind = "Event", dir = "C2S", rate = 1, args = { "string", "string", "table" } }, -- (zoneId, focus, rationDishUids)
	Recall = { kind = "Event", dir = "C2S", rate = 1, args = {} },
	-- (kind, text?, x?, z?): "move" x z · "gather" nodeId · "focus" Hunt|Forage|Fish|Chop
	-- · "stance" Aggressive|Defensive|Evasive · "retreat" · "recall"
	MapCommand = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "string?", "number?", "number?" } },
	UseReturnScroll = { kind = "Event", dir = "C2S", rate = 1, args = {} },

	-- ===== Tavern day (P6) =====
	MenuSet = { kind = "Event", dir = "C2S", rate = 2, args = { "table" } }, -- (dishIds) during prep
	PriceSet = { kind = "Event", dir = "C2S", rate = 8, args = { "string", "number" } }, -- (dishId, price) during prep
	ServeDish = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "string" } }, -- (customerKey, dishUid)
	BuyUpgrade = { kind = "Event", dir = "C2S", rate = 1, args = { "string" } }, -- (upgradeId) at the Ledger

	-- ===== Studio-only debug (DebugService rejects every call outside Studio) =====
	DebugGold = { kind = "Event", dir = "C2S", rate = 4, args = { "number" } }, -- (amount)
	DebugGive = { kind = "Event", dir = "C2S", rate = 8, args = { "string", "number", "number", "number" } }, -- (id, qty, quality, freshness 0..1)
	DebugUnlockAll = { kind = "Event", dir = "C2S", rate = 1, args = {} },
	DebugJournal = { kind = "Event", dir = "C2S", rate = 1, args = { "string" } }, -- ("reveal"|"reset")
	DebugReset = { kind = "Event", dir = "C2S", rate = 1, args = {} },
	DebugRecruits = { kind = "Event", dir = "C2S", rate = 1, args = {} },
	DebugAdvXP = { kind = "Event", dir = "C2S", rate = 2, args = { "number" } }, -- (xp to every rostered adventurer)
	DebugMonster = { kind = "Event", dir = "C2S", rate = 2, args = { "string" } }, -- (monsterId) spawn near your party
	DebugPartyHp = { kind = "Event", dir = "C2S", rate = 4, args = { "number" } }, -- (+heal / -damage to every standing pawn)
	DebugInjure = { kind = "Event", dir = "C2S", rate = 2, args = { "number" } }, -- (seconds; 0 heals) every party member
	DebugConsumable = { kind = "Event", dir = "C2S", rate = 4, args = { "string", "number" } }, -- (consumableId, count)
	DebugDay = { kind = "Event", dir = "C2S", rate = 2, args = { "string" } }, -- ("open" | "prep": skip to the doors opening / end the day)
	DebugCustomer = { kind = "Event", dir = "C2S", rate = 2, args = { "string" } }, -- (archetypeId) spawn one now, any phase
	DebugReputation = { kind = "Event", dir = "C2S", rate = 2, args = { "number" } }, -- (value)
	ScrapRead = { kind = "Event", dir = "C2S", rate = 2, args = {} },
}

local MAX_STRING = 64
local MAX_TABLE = 16

local Net = {}
Net.Contract = Contract

local folder: Folder? = nil

local function getFolder(): Folder
	local cached = folder
	if cached then
		return cached
	end
	local f: Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild("Remotes")
		if existing and existing:IsA("Folder") then
			f = existing
		else
			f = Instance.new("Folder")
			f.Name = "Remotes"
			for name, spec in Contract do
				local r = Instance.new(if spec.kind == "Event" then "RemoteEvent" else "RemoteFunction")
				r.Name = name
				r.Parent = f
			end
			f.Parent = ReplicatedStorage
		end
	else
		f = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	end
	folder = f
	return f
end

local function remote(name: string): Instance
	assert(Contract[name], "Unknown remote " .. name)
	return getFolder():WaitForChild(name)
end

-- A table argument is allowed one level deep: strings and finite numbers only.
local function cleanValue(v: any, depth: number): boolean
	local t = typeof(v)
	if t == "number" then
		return v == v and v ~= math.huge and v ~= -math.huge
	elseif t == "string" then
		return #v <= MAX_STRING
	elseif t == "boolean" then
		return true
	elseif t == "table" and depth == 0 then
		local n = 0
		for k, x in v do
			n += 1
			if n > MAX_TABLE or not cleanValue(k, 1) or not cleanValue(x, 1) then
				return false
			end
		end
		return true
	end
	return false
end

local function validate(spec: Spec, args: { any }, count: number): boolean
	local want: { string } = spec.args or {}
	if count > #want then
		return false
	end
	for i, typ in want do
		local v = args[i]
		local optional = string.sub(typ, -1) == "?"
		local base = if optional then string.sub(typ, 1, -2) else typ
		if v == nil then
			if not optional then
				return false
			end
		elseif typeof(v) ~= base or not cleanValue(v, 0) then
			return false
		end
	end
	return true
end

-- Token bucket per player per remote.
local buckets: { [Player]: { [string]: { tokens: number, at: number } } } = {}

local function allow(player: Player, name: string, rate: number): boolean
	local pb = buckets[player]
	if not pb then
		pb = {}
		buckets[player] = pb
	end
	local now = os.clock()
	local b = pb[name]
	local burst = math.max(1, rate * 2)
	if not b then
		b = { tokens = burst, at = now }
		pb[name] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.at) * rate)
	b.at = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

if RunService:IsServer() then
	Players.PlayerRemoving:Connect(function(p)
		buckets[p] = nil
	end)
end

-- ===== Server API =====

function Net.On(name: string, handler: (Player, ...any) -> ())
	local spec = Contract[name]
	assert(spec and spec.dir == "C2S" and spec.kind == "Event", "Net.On needs a C2S event: " .. name)
	local r = remote(name) :: RemoteEvent
	r.OnServerEvent:Connect(function(player, ...)
		local args = { ... }
		if not allow(player, name, spec.rate or 4) or not validate(spec, args, select("#", ...)) then
			return
		end
		local ok, err = pcall(handler :: any, player, ...)
		if not ok then
			warn(`[Net] {name} handler error: {err}`)
		end
	end)
end

function Net.Handle(name: string, handler: (Player, ...any) -> any)
	local spec = Contract[name]
	assert(spec and spec.dir == "C2S" and spec.kind == "Function", "Net.Handle needs a C2S function: " .. name)
	local r = remote(name) :: RemoteFunction
	r.OnServerInvoke = function(player, ...)
		local args = { ... }
		if not allow(player, name, spec.rate or 2) or not validate(spec, args, select("#", ...)) then
			return nil
		end
		local ok, res = pcall(handler, player, ...)
		if not ok then
			warn(`[Net] {name} handler error: {res}`)
			return nil
		end
		return res
	end
end

-- No-op for a player who already left (a party can linger in the world after its owner leaves).
function Net.Fire(name: string, player: Player, ...: any)
	if player.Parent == nil then
		return
	end
	(remote(name) :: RemoteEvent):FireClient(player, ...)
end

function Net.FireAll(name: string, ...: any)
	(remote(name) :: RemoteEvent):FireAllClients(...)
end

-- ===== Client API =====

function Net.Listen(name: string, fn: (...any) -> ())
	(remote(name) :: RemoteEvent).OnClientEvent:Connect(fn)
end

function Net.Send(name: string, ...: any)
	(remote(name) :: RemoteEvent):FireServer(...)
end

function Net.Invoke(name: string, ...: any): any
	return (remote(name) :: RemoteFunction):InvokeServer(...)
end

-- Server calls this at boot so remotes exist before any client looks.
function Net.Init()
	getFolder()
end

return Net
