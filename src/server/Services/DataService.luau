--!strict
-- ProfileStore sessions (session-locked), versioned migrations, and replication of
-- profile slices to the owning client via the "State" remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)

type PlayerProfile = Types.PlayerProfile

local Migrations = require(script.Parent.Parent.Data.Migrations)
local HttpService = game:GetService("HttpService")

local CURRENT_VERSION = Migrations.CURRENT
local STORE_NAME = "Hearthbound_v1"

local function template(): PlayerProfile
	return {
		version = CURRENT_VERSION,
		gold = 150,
		reputation = 0,
		firstJoin = 0,
		lastSeen = 0,
		pantry = {},
		pinches = {},
		dishes = {},
		journal = {},
		hints = {},
		-- day/clock/today/last were added in P6; Reconcile fills them into older profiles.
		tavern = {
			upgrades = {},
			prices = {},
			menu = {},
			day = 1,
			clock = 0,
			today = { day = 1, sales = 0, tips = 0, wages = 0, rep = 0, served = 0, lost = 0 },
			last = { day = 0, sales = 0, tips = 0, wages = 0, rep = 0, served = 0, lost = 0 },
		},
		roster = {},
		party = {},
		expedition = nil,
		gearBag = {},
		materials = {},
		trophies = {},
		consumables = {},
		scouted = {},
		recruitSeed = 0,
		recruitRefreshAt = 0,
		gankCount = 0,
		bountyUntil = 0,
		cookCount = 0,
	}
end

local store = ProfileStore.New(STORE_NAME, template())

local DataService = {}

local profiles: { [Player]: any } = {}
local loadedCallbacks: { (Player, PlayerProfile) -> () } = {}
local releasingCallbacks: { (Player, PlayerProfile) -> () } = {}
local holds: { [Player]: number } = {}
local HOLD_MAX = 45 -- seconds a held session may outlive its player

-- Slices of the profile the client may see. Each maps to a function that builds a
-- client-safe snapshot (keeps internal fields out and payloads small).
local Replicated: { [string]: (PlayerProfile) -> any } = {
	gold = function(d)
		return d.gold
	end,
	reputation = function(d)
		return d.reputation
	end,
	pantry = function(d)
		return d.pantry
	end,
	pinches = function(d)
		return d.pinches
	end,
	dishes = function(d)
		return d.dishes
	end,
	journal = function(d)
		return d.journal
	end,
	hints = function(d)
		return d.hints
	end,
	tavern = function(d)
		return d.tavern
	end,
	consumables = function(d)
		return d.consumables
	end,
	materials = function(d)
		return d.materials
	end,
	trophies = function(d)
		return d.trophies
	end,
	roster = function(d)
		return d.roster
	end,
	party = function(d)
		return d.party
	end,
	gearBag = function(d)
		return d.gearBag
	end,
	-- Overview Map fog of war: scouted map cells ("c<x>_<z>") and gathering node ids.
	scouted = function(d)
		return d.scouted
	end,
	-- Persisted expedition summary only; live member states stream via ExpeditionState.
	expedition = function(d)
		local e = d.expedition
		if not e then
			return false
		end
		return { zone = e.zone, focus = e.focus, startedAt = e.startedAt, members = e.members, rations = #e.rations }
	end,
}

function DataService.OnLoaded(cb: (Player, PlayerProfile) -> ())
	table.insert(loadedCallbacks, cb)
	for player, profile in profiles do
		task.spawn(cb, player, profile.Data)
	end
end

function DataService.OnReleasing(cb: (Player, PlayerProfile) -> ())
	table.insert(releasingCallbacks, cb)
end

-- Called from an OnReleasing callback: keeps the profile loaded (DataService.Get still works)
-- after the player leaves, until the returned function is called or HOLD_MAX passes.
-- Used by the combat-log rule: a party that just fought stays in the world before depositing.
function DataService.Hold(player: Player): () -> ()
	holds[player] = (holds[player] or 0) + 1
	local done = false
	return function()
		if not done then
			done = true
			holds[player] = math.max(0, (holds[player] or 1) - 1)
		end
	end
end

function DataService.Get(player: Player): PlayerProfile?
	local p = profiles[player]
	return if p then p.Data else nil
end

function DataService.Replicate(player: Player, ...: string)
	local data = DataService.Get(player)
	if not data then
		return
	end
	for _, key in { ... } do
		local fn = Replicated[key]
		if fn then
			Net.Fire("State", player, key, fn(data))
		end
	end
end

function DataService.ReplicateAll(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	for key, fn in Replicated do
		Net.Fire("State", player, key, fn(data))
	end
end

-- Replaces a profile's contents with a fresh template (Studio debug only).
function DataService.Reset(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local d = data :: any
	for k in d do
		d[k] = nil
	end
	for k, v in template() :: any do
		d[k] = v
	end
	d.firstJoin = os.time()
	DataService.ReplicateAll(player)
end

-- Gold changes go through here so they are always replicated and never negative.
function DataService.AddGold(player: Player, amount: number): boolean
	local data = DataService.Get(player)
	if not data or data.gold + amount < 0 then
		return false
	end
	data.gold = math.floor(data.gold + amount)
	DataService.Replicate(player, "gold")
	return true
end

local function newUid(): string
	return string.sub(HttpService:GenerateGUID(false), 1, 12)
end

local function migrate(data: any)
	Migrations.run(data, newUid)
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		player:Kick("Your save could not be loaded. Please rejoin.")
		return
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	migrate(profile.Data)
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Your save session ended (opened on another server). Please rejoin.")
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	local data = profile.Data :: PlayerProfile
	if data.firstJoin == 0 then
		data.firstJoin = os.time()
	end
	profiles[player] = profile
	DataService.ReplicateAll(player)
	for _, cb in loadedCallbacks do
		task.spawn(cb, player, data)
	end
end

function DataService.Init()
	Net.Init()
end

function DataService.Start()
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		if not profile then
			return
		end
		local data = profile.Data :: PlayerProfile
		-- Releasing callbacks run synchronously so services can write final state before save.
		for _, cb in releasingCallbacks do
			local ok, err = pcall(cb :: any, player, data)
			if not ok then
				warn("[DataService] release callback failed: " .. tostring(err))
			end
		end
		local deadline = os.clock() + HOLD_MAX
		while (holds[player] or 0) > 0 and os.clock() < deadline do
			task.wait(0.5)
		end
		holds[player] = nil
		data.lastSeen = os.time()
		profiles[player] = nil
		profile:EndSession()
	end)
end

return DataService
