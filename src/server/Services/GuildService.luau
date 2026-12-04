--!strict
-- Guild Hall: recruit board (4 candidates, 20-min refresh, seeded per player), hiring, roster (max 8),
-- the single active party (max 4), stat points, perks, equipment, the starter-gear Quartermaster,
-- bench upkeep (stamina/morale/hunger recovery, quitting at 0 morale), and wages, which
-- TavernService charges at the end of each tavern day (PayWages).
-- Injuries (P5): injuredUntil is a timestamp; benching rescales the remaining time (faster
-- recovery) and a restorative dish (soups/stews) cuts it by a grade-based share.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Adv = require(ReplicatedStorage.Shared.Expedition.Adv)
local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Traits = require(ReplicatedStorage.Shared.Data.Traits)
local Perks = require(ReplicatedStorage.Shared.Data.Perks)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Consumables = require(ReplicatedStorage.Shared.Data.Consumables)
local Dishes = require(ReplicatedStorage.Shared.Data.Dishes)
local Combat = require(ReplicatedStorage.Shared.Expedition.Combat)
local Names = require(ReplicatedStorage.Shared.Data.Names)
local Types = require(ReplicatedStorage.Shared.Types)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

type Profile = Types.PlayerProfile

local BOARD_SECONDS = 20 * 60
local MAX_ROSTER = 8
local MAX_PARTY = 4
local MAX_GEAR = 60
local GUILD_RANGE = 70
local BENCH_TICK = 10

local GuildService = {}

GuildService.Defs = {
	classes = Classes.byId,
	traits = Traits.byId,
	traitList = Traits.list,
	perks = Perks.byId,
	generalPerks = Perks.general,
	gear = Gear.byId,
	rarities = Gear.rarities,
	names = Names,
} :: Adv.Defs

local CLASS_IDS = {}
for _, c in Classes.list do
	table.insert(CLASS_IDS, c.id)
end

local function notify(player: Player, text: string, tone: string?)
	Net.Fire("Notify", player, text, tone or "info")
end

local function randomRng(r: Random): Adv.Rng
	return function()
		return r:NextNumber()
	end
end

function GuildService.GearOf(data: Profile): (string) -> Types.Gear?
	return function(uid: string): Types.Gear?
		for _, g in data.gearBag do
			if g.uid == uid then
				return g
			end
		end
		return nil
	end
end

function GuildService.Find(data: Profile, advId: string): (number?, Types.Adventurer?)
	for i, a in data.roster do
		if a.id == advId then
			return i, a
		end
	end
	return nil, nil
end

-- On an expedition right now (can't be re-equipped, benched or dismissed).
function GuildService.IsBusy(data: Profile, advId: string): boolean
	local e = data.expedition
	return e ~= nil and table.find(e.members, advId) ~= nil
end

function GuildService.Derived(data: Profile, a: Types.Adventurer): Adv.Derived
	return Adv.derived(a, GuildService.Defs, GuildService.GearOf(data))
end

-- ===== Recruit board =====

local function boardIndex(): number
	return os.time() // BOARD_SECONDS
end

local function candidates(data: Profile): { any }
	if data.recruitSeed == 0 then
		data.recruitSeed = math.random(1, 2 ^ 30)
	end
	local bi = boardIndex()
	local out = {}
	for slot = 1, 4 do
		local r = Random.new(data.recruitSeed + bi * 7919 + slot * 104729)
		local a = Adv.generate(randomRng(r), `r{bi}-{slot}`, GuildService.Defs, CLASS_IDS)
		table.insert(out, a)
	end
	return out
end

local function isHired(data: Profile, id: string): boolean
	local _, a = GuildService.Find(data, id)
	return a ~= nil
end

function GuildService.PushBoard(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local list = {}
	for slot, a in candidates(data) do
		table.insert(list, { slot = slot, adv = a, fee = Adv.hireFee(a), hired = isHired(data, a.id) })
	end
	data.recruitRefreshAt = (boardIndex() + 1) * BOARD_SECONDS
	Net.Fire("State", player, "recruits", { refreshAt = data.recruitRefreshAt, list = list })
end

function GuildService.Push(player: Player)
	DataService.Replicate(player, "roster", "party", "gearBag", "gold")
end

-- ===== Gear =====

function GuildService.NewGear(id: string, rarity: string, r: Random?): Types.Gear
	local rng = randomRng(r or Random.new())
	local def = Gear.byId[id]
	return { uid = InventoryService.uid(), id = id, rarity = rarity, level = def.level, rolls = Adv.rollGear(rng, rarity, GuildService.Defs) }
end

local function slotFits(defSlot: string, slot: string): boolean
	if defSlot == "Accessory" then
		return slot == "Accessory1" or slot == "Accessory2"
	end
	return defSlot == slot
end

local function equippedBy(data: Profile, uid: string): Types.Adventurer?
	for _, a in data.roster do
		for _, u in a.equipment do
			if u == uid then
				return a
			end
		end
	end
	return nil
end

local function near(player: Player, anchorName: string, range: number): boolean
	local hub = workspace:FindFirstChild("Hub")
	local anchors = hub and hub:FindFirstChild("Anchors")
	local a = anchors and anchors:FindFirstChild(anchorName) :: BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return a ~= nil and root ~= nil and (root.Position - a.Position).Magnitude <= range
end

-- ===== Bench upkeep =====

local function upkeep(player: Player, data: Profile)
	local changed = false
	for i = #data.roster, 1, -1 do
		local a = data.roster[i]
		if not GuildService.IsBusy(data, a.id) then
			-- Benched at the tavern: rest, eat, recover morale.
			a.stamina = math.min(100, a.stamina + 2)
			a.hunger = math.max(0, a.hunger - 2)
			a.morale = math.min(100, a.morale + 1)
			changed = true
		end
		if a.morale <= 0 and not GuildService.IsBusy(data, a.id) then
			GuildService.RemoveAdventurer(data, a.id)
			notify(player, `{a.name} lost heart and quit your guild.`, "bad")
			changed = true
		end
	end
	if changed then
		GuildService.Push(player)
	end
end

-- Day-end wages (called by TavernService when a tavern day ends). Unpaid adventurers lose 20
-- morale. Returns the gold paid.
function GuildService.PayWages(player: Player, data: Profile, day: number): number
	local paid = 0
	for _, a in data.roster do
		if a.lastPaidDay < day then
			a.lastPaidDay = day
			if DataService.AddGold(player, -a.wage) then
				paid += a.wage
			else
				a.morale = math.max(0, a.morale - 20)
				notify(player, `Couldn't pay {a.name}'s wage ({a.wage}g). Morale drops!`, "bad")
			end
		end
	end
	GuildService.Push(player)
	return paid
end

-- Removes an adventurer and unequips their gear (gear stays in the bag).
function GuildService.RemoveAdventurer(data: Profile, advId: string)
	local i = GuildService.Find(data, advId)
	if i then
		table.remove(data.roster, i)
	end
	local p = table.find(data.party, advId)
	if p then
		table.remove(data.party, p)
	end
end

-- ===== Lifecycle =====

function GuildService.Init()
	Net.On("GuildHire", function(player, slot: number)
		local data = DataService.Get(player)
		if not data or slot ~= math.floor(slot) or slot < 1 or slot > 4 or not near(player, "GuildHall", GUILD_RANGE) then
			return
		end
		if #data.roster >= MAX_ROSTER then
			notify(player, `Your roster is full ({MAX_ROSTER}).`, "bad")
			return
		end
		local a = candidates(data)[slot]
		if isHired(data, a.id) then
			return
		end
		local fee = Adv.hireFee(a)
		if not DataService.AddGold(player, -fee) then
			notify(player, "Not enough gold to hire.", "bad")
			return
		end
		-- Starter kit at the adventurer's rarity.
		local class = Classes.byId[a.class]
		local r = Random.new()
		for slotName, gearId in class.kit do
			if #data.gearBag < MAX_GEAR and Gear.byId[gearId] then
				local g = GuildService.NewGear(gearId, a.rarity, r)
				table.insert(data.gearBag, g)
				a.equipment[if slotName == "Accessory" then "Accessory1" else slotName] = g.uid
			end
		end
		a.lastPaidDay = data.tavern.day - 1 -- first wage at the end of today
		table.insert(data.roster, a)
		if #data.party < MAX_PARTY and not data.expedition then
			table.insert(data.party, a.id)
		end
		GuildService.Push(player)
		GuildService.PushBoard(player)
		notify(player, `{a.name} the {a.rarity} {a.class} joins your guild!`, "good")
	end)

	Net.On("GuildDismiss", function(player, advId: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, a = GuildService.Find(data, advId)
		if not data or not a or GuildService.IsBusy(data, advId) then
			return
		end
		GuildService.RemoveAdventurer(data, advId)
		GuildService.Push(player)
		notify(player, `{a.name} leaves the guild. Their gear stays with you.`, "info")
	end)

	Net.On("GuildBuyGear", function(player, gearId: string)
		local data = DataService.Get(player)
		local item = Consumables.byId[gearId]
		if data and item and item.price > 0 and near(player, "GuildHall", GUILD_RANGE) then
			if not DataService.AddGold(player, -item.price) then
				notify(player, "Not enough gold.", "bad")
				return
			end
			data.consumables[item.id] = (data.consumables[item.id] or 0) + 1
			DataService.Replicate(player, "consumables")
			notify(player, `Bought a {item.name}.`, "good")
			return
		end
		local def = Gear.byId[gearId]
		if not data or not def or def.price <= 0 or not near(player, "GuildHall", GUILD_RANGE) then
			return
		end
		if #data.gearBag >= MAX_GEAR then
			notify(player, "Your gear bag is full.", "bad")
			return
		end
		if not DataService.AddGold(player, -def.price) then
			notify(player, "Not enough gold.", "bad")
			return
		end
		table.insert(data.gearBag, GuildService.NewGear(gearId, "Common"))
		GuildService.Push(player)
		notify(player, `Bought {def.name}.`, "good")
	end)

	Net.On("PartySet", function(player, advId: string, inParty: boolean)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, a = GuildService.Find(data, advId)
		if not data or not a then
			return
		end
		if data.expedition then
			notify(player, "Your party is out on an expedition.", "bad")
			return
		end
		local idx = table.find(data.party, advId)
		local now = os.time()
		if inParty and not idx then
			if #data.party >= MAX_PARTY then
				notify(player, `A party holds at most {MAX_PARTY}.`, "bad")
				return
			end
			table.insert(data.party, advId)
			a.injuredUntil = Combat.rebaseInjury(a.injuredUntil, now, Combat.BENCH_RECOVERY, 1)
		elseif not inParty and idx then
			table.remove(data.party, idx)
			a.injuredUntil = Combat.rebaseInjury(a.injuredUntil, now, 1, Combat.BENCH_RECOVERY)
		end
		DataService.Replicate(player, "party", "roster")
	end)

	Net.On("TreatInjury", function(player, advId: string, dishUid: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, a = GuildService.Find(data, advId)
		local now = os.time()
		if not a or a.injuredUntil <= now then
			return
		end
		local dish: Types.DishItem? = nil
		for _, d in data.dishes do
			if d.uid == dishUid then
				dish = d
			end
		end
		local def = dish and Dishes.byId[dish.dish]
		if not dish or not def or not def.restorative then
			notify(player, "Only soups and stews help an injured adventurer recover.", "bad")
			return
		end
		InventoryService.removeDish(player, dishUid)
		a.injuredUntil = Combat.treat(a.injuredUntil, now, dish.grade)
		DataService.Replicate(player, "roster")
		local left = a.injuredUntil - now
		notify(player, `{a.name} ate the {dish.name}.` .. (if left > 0 then ` Recovery: {math.ceil(left / 60)} min left.` else " Fully recovered!"), "good")
	end)

	Net.On("SpendStat", function(player, advId: string, stat: string, points: number)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, a = GuildService.Find(data, advId)
		points = math.floor(points)
		if not data or not a or not Adv.STAT_MODS[stat] or points < 1 or points > a.statPoints then
			return
		end
		a.statPoints -= points
		a.stats[stat] = (a.stats[stat] or 0) + points
		DataService.Replicate(player, "roster")
	end)

	Net.On("ChoosePerk", function(player, advId: string, perkId: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, a = GuildService.Find(data, advId)
		if not data or not a or not a.pendingPerk then
			return
		end
		if not table.find(Adv.perkOptions(a, GuildService.Defs), perkId) then
			return
		end
		table.insert(a.perks, perkId)
		a.pendingPerk = false
		-- Another perk may already be owed (several levels gained at once).
		local earned = a.level // 5
		if #a.perks < earned then
			a.pendingPerk = true
		end
		DataService.Replicate(player, "roster")
		notify(player, `{a.name} learned {Perks.byId[perkId].name}.`, "good")
	end)

	Net.On("Equip", function(player, advId: string, gearUid: string, slot: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, a = GuildService.Find(data, advId)
		if not data or not a or not table.find(Adv.SLOTS, slot) then
			return
		end
		if GuildService.IsBusy(data, advId) then
			notify(player, `{a.name} is out on an expedition.`, "bad")
			return
		end
		local g = GuildService.GearOf(data)(gearUid)
		local def = g and Gear.byId[g.id]
		if not g or not def or not slotFits(def.slot, slot) then
			return
		end
		if g.level > a.level then
			notify(player, `Requires level {g.level}.`, "bad")
			return
		end
		local holder = equippedBy(data, gearUid)
		if holder and (holder :: any) ~= (a :: any) then
			if GuildService.IsBusy(data, holder.id) then
				return
			end
			for s, u in holder.equipment do
				if u == gearUid then
					holder.equipment[s] = nil
				end
			end
		end
		for s, u in a.equipment do
			if u == gearUid then
				a.equipment[s] = nil -- moving between this adventurer's slots
			end
		end
		a.equipment[slot] = gearUid
		DataService.Replicate(player, "roster")
	end)

	Net.On("Unequip", function(player, advId: string, slot: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, a = GuildService.Find(data, advId)
		if not data or not a or GuildService.IsBusy(data, advId) then
			return
		end
		a.equipment[slot] = nil
		DataService.Replicate(player, "roster")
	end)
end

function GuildService.Start()
	local anchors = workspace:WaitForChild("Hub"):WaitForChild("Anchors")
	local guild = anchors:WaitForChild("GuildHall")
	local p = Instance.new("ProximityPrompt")
	p.ActionText = "Recruit Board"
	p.ObjectText = "Guild Hall"
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.Parent = guild
	p.Triggered:Connect(function(player)
		GuildService.PushBoard(player)
		Net.Fire("OpenPanel", player, "Guild")
	end)

	local smith = anchors:WaitForChild("Blacksmith")
	local sp = Instance.new("ProximityPrompt")
	sp.ActionText = "Talk"
	sp.ObjectText = "Blacksmith"
	sp.MaxActivationDistance = 12
	sp.RequiresLineOfSight = false
	sp.Parent = smith
	sp.Triggered:Connect(function(player)
		notify(player, "The forge is cold for now. Gear crafting from monster materials opens in Phase 9.", "info")
	end)

	DataService.OnLoaded(function(player)
		GuildService.PushBoard(player)
	end)

	task.spawn(function()
		local lastBoard = boardIndex()
		while true do
			task.wait(BENCH_TICK)
			local bi = boardIndex()
			for _, player in game:GetService("Players"):GetPlayers() do
				local data = DataService.Get(player)
				if data then
					upkeep(player, data)
					if bi ~= lastBoard then
						GuildService.PushBoard(player)
					end
				end
			end
			lastBoard = bi
		end
	end)
end

return GuildService
