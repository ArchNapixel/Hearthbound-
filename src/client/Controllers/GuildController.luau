--!strict
-- Guild panel (recruit board + Quartermaster) and Party panel (P): roster, party membership,
-- stat points, perks, needs, injuries, equipment and the gear bag. All actions are intents to the server.
-- The Party panel rebuilds only when its structure changes (selection, level, stats, gear, party,
-- injury state...); the per-second roster updates during an expedition just refresh values in place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Adv = require(ReplicatedStorage.Shared.Expedition.Adv)
local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Traits = require(ReplicatedStorage.Shared.Data.Traits)
local Perks = require(ReplicatedStorage.Shared.Data.Perks)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Names = require(ReplicatedStorage.Shared.Data.Names)
local Consumables = require(ReplicatedStorage.Shared.Data.Consumables)
local Dishes = require(ReplicatedStorage.Shared.Data.Dishes)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.StateController)

local T = Make.Theme

local DEFS: Adv.Defs = {
	classes = Classes.byId,
	traits = Traits.byId,
	traitList = Traits.list,
	perks = Perks.byId,
	generalPerks = Perks.general,
	gear = Gear.byId,
	rarities = Gear.rarities,
	names = Names,
}

local GuildController = {}

local function rarityColor(r: string): Color3
	local c = (Gear.rarities[r] or Gear.rarities.Common).color
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

local function statLine(stats: { [string]: number }): string
	local parts = {}
	for _, s in Adv.STATS do
		table.insert(parts, `{s} {math.floor(stats[s] or 0)}`)
	end
	return table.concat(parts, "  ")
end

local function traitNames(ids: { string }): string
	local out = {}
	for _, id in ids do
		local t = Traits.byId[id]
		if t then
			table.insert(out, `<font color="{if t.good then "#8fd47a" else "#e6806e"}">{t.name}</font>`)
		end
	end
	return table.concat(out, ", ")
end

local function gearName(g: any): string
	local def = Gear.byId[g.id]
	local rolls = {}
	for k, v in g.rolls or {} do
		table.insert(rolls, `+{v} {k}`)
	end
	return `<font color="{hex(rarityColor(g.rarity))}">{if def then def.name else g.id}</font>` .. (if #rolls > 0 then " (" .. table.concat(rolls, ", ") .. ")" else "")
end

function GuildController.Start()
	-- ===================== Guild panel =====================
	local _, body = UI.Window("Guild Hall", Vector2.new(1600, 940))
	local window = body.Parent :: Frame
	local tab = "Recruits"
	local content = Make.new("Frame", { Parent = body, Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 1, -76), BackgroundTransparency = 1 })
	local recruitTab, shopTab
	local timer = Make.text(body, "", UDim2.fromOffset(600, 60), UDim2.new(1, -620, 0, 0), 22, T.dim)
	timer.TextXAlignment = Enum.TextXAlignment.Right

	local function renderRecruits()
		Make.clear(content)
		local board = State.Get("recruits")
		local roster = State.Get("roster") or {}
		Make.text(content, `Roster {#roster}/8. Recruits start at level 1 with their class kit. Wages are paid each tavern day (12 min online).`, UDim2.new(1, 0, 0, 36), nil, 22, T.dim)
		local grid = Make.grid(content, UDim2.new(1, 0, 1, -44), UDim2.fromOffset(0, 44), Vector2.new(380, 420))
		for _, c in (board and board.list or {}) :: { any } do
			local a = c.adv
			local card = Make.frame(grid, UDim2.new(), nil, T.card, 12)
			Make.new("UIStroke", { Parent = card, Color = rarityColor(a.rarity), Thickness = 3 })
			local class = Classes.byId[a.class]
			Make.text(card, `<b>{a.name}</b>`, UDim2.new(1, -24, 0, 36), UDim2.fromOffset(12, 10), 28)
			Make.text(card, `<font color="{hex(rarityColor(a.rarity))}">{a.rarity}</font> {a.class}`, UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 48), 24)
			Make.text(card, if class then class.desc else "", UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 80), 18, T.dim)
			Make.text(card, statLine(a.stats), UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 134), 20)
			Make.text(card, "Traits: " .. traitNames(a.traits), UDim2.new(1, -24, 0, 60), UDim2.fromOffset(12, 170), 20)
			local descs = {}
			for _, id in a.traits do
				local t = Traits.byId[id]
				if t then
					table.insert(descs, t.desc)
				end
			end
			Make.text(card, table.concat(descs, " "), UDim2.new(1, -24, 0, 80), UDim2.fromOffset(12, 228), 17, T.dim)
			Make.text(card, `Hire {c.fee}g · wage {a.wage}g/day`, UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 310), 22, T.gold, T.bold)
			if c.hired then
				Make.text(card, "Hired", UDim2.new(1, -24, 0, 60), UDim2.fromOffset(12, 346), 26, T.good, T.bold)
			else
				Make.button(card, "Hire", UDim2.new(1, -24, 0, 60), UDim2.fromOffset(12, 346), function()
					Net.Send("GuildHire", c.slot)
				end)
			end
		end
	end

	local function renderShop()
		Make.clear(content)
		Make.text(content, "Quartermaster: basic starter gear. Better gear is forged by the Blacksmith (Phase 9).", UDim2.new(1, 0, 0, 36), nil, 22, T.dim)
		local grid = Make.grid(content, UDim2.new(1, 0, 1, -44), UDim2.fromOffset(0, 44), Vector2.new(360, 150))
		for _, def in Gear.list do
			if def.price > 0 then
				local card = Make.frame(grid, UDim2.new(), nil, T.card, 10)
				Make.text(card, `<b>{def.name}</b>  <font color="#bfae91">{def.slot}</font>`, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(10, 6), 22)
				local bits = {}
				for k, v in def.stats do
					table.insert(bits, `+{v} {k}`)
				end
				if def.attack then
					table.insert(bits, `ATK {def.attack}`)
				end
				if def.defense then
					table.insert(bits, `DEF {def.defense}`)
				end
				if def.tool then
					table.insert(bits, `{def.tool.skill} power +{def.tool.power}`)
				end
				Make.text(card, table.concat(bits, " · "), UDim2.new(1, -20, 0, 40), UDim2.fromOffset(10, 40), 18, T.dim)
				Make.button(card, `Buy {def.price}g`, UDim2.fromOffset(180, 50), UDim2.fromOffset(10, 90), function()
					Net.Send("GuildBuyGear", def.id)
				end)
			end
		end
		local owned = State.Get("consumables") or {}
		for _, c in Consumables.list do
			if c.price > 0 then
				local card = Make.frame(grid, UDim2.new(), nil, T.card, 10)
				Make.text(card, `<b>{c.name}</b>  <font color="#bfae91">owned {owned[c.id] or 0}</font>`, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(10, 6), 22)
				Make.text(card, c.desc, UDim2.new(1, -20, 0, 44), UDim2.fromOffset(10, 40), 17, T.dim)
				Make.button(card, `Buy {c.price}g`, UDim2.fromOffset(180, 50), UDim2.fromOffset(10, 90), function()
					Net.Send("GuildBuyGear", c.id)
				end, Color3.fromRGB(90, 90, 160))
			end
		end
	end

	local function render()
		recruitTab.BackgroundColor3 = if tab == "Recruits" then T.button else T.buttonAlt
		shopTab.BackgroundColor3 = if tab == "Shop" then T.button else T.buttonAlt
		if tab == "Recruits" then
			renderRecruits()
		else
			renderShop()
		end
	end
	recruitTab = Make.button(body, "Recruit Board", UDim2.fromOffset(240, 60), UDim2.fromOffset(0, 0), function()
		tab = "Recruits"
		render()
	end)
	shopTab = Make.button(body, "Quartermaster", UDim2.fromOffset(240, 60), UDim2.fromOffset(252, 0), function()
		tab = "Shop"
		render()
	end)
	Make.button(body, "Manage Party", UDim2.fromOffset(240, 60), UDim2.fromOffset(504, 0), function()
		UI.Open("Party")
	end, T.buttonAlt)
	UI.Register("Guild", { frame = window, onOpen = render })
	for _, k in { "recruits", "roster", "consumables" } do
		State.On(k, function()
			if UI.Current() == "Guild" then
				render()
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local board = State.Get("recruits")
			if board and UI.Current() == "Guild" then
				local left = math.max(0, board.refreshAt - workspace:GetServerTimeNow())
				timer.Text = string.format("New recruits in %d:%02d", left // 60, left % 60)
			end
		end
	end)

	-- ===================== Party panel =====================
	local _, pbody = UI.Window("Party & Roster", Vector2.new(1800, 980))
	local pwindow = pbody.Parent :: Frame
	local rosterList = Make.list(pbody, UDim2.new(0.28, -8, 1, 0), nil, false, 6)
	local detail = Make.list(pbody, UDim2.new(0.72, -8, 1, 0), UDim2.new(0.28, 8, 0, 0), false, 8)
	local selected: string? = nil
	local dismissArmed = false
	-- In-place updaters for values that tick while a party is out (needs, XP, injury countdown).
	local dyn: { () -> () } = {}
	local lastSig = ""

	local function findAdv(id: string?): any
		for _, x in State.Get("roster") or {} do
			if x.id == id then
				return x
			end
		end
		return nil
	end

	local renderParty: (boolean?) -> ()

	local function clock(seconds: number): string
		seconds = math.max(0, math.floor(seconds))
		return string.format("%d:%02d", seconds // 60, seconds % 60)
	end

	local function gearOf(uid: string): any
		for _, g in State.Get("gearBag") or {} do
			if g.uid == uid then
				return g
			end
		end
		return nil
	end

	local function section(title: string, h: number): Frame
		local f = Make.frame(detail, UDim2.new(1, -16, 0, h), nil, T.panel, 10)
		Make.text(f, `<b>{title}</b>`, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(12, 6), 24, T.gold)
		return f
	end

	local function renderDetail()
		Make.clear(detail)
		local roster = State.Get("roster") or {}
		local party = State.Get("party") or {}
		local exp = State.Get("expedition")
		local a: any = nil
		for _, x in roster do
			if x.id == selected then
				a = x
			end
		end
		if not a then
			Make.text(detail, "Select an adventurer. Hire more at the Guild Hall's recruit board.", UDim2.new(1, 0, 0, 60), nil, 24, T.dim)
			return
		end
		local busy = exp and table.find(exp.members, a.id) ~= nil
		local stats, _, _ = Adv.totals(a, DEFS, gearOf)
		local d = Adv.derived(a, DEFS, gearOf)

		local head = section(`{a.name}  ·  {a.rarity} {a.class}  ·  Level {a.level}`, 150)
		local need = Adv.xpToNext(a.level)
		local setXp = Make.bar(head, UDim2.new(0.6, 0, 0, 14), UDim2.fromOffset(12, 50), T.gold)
		local xpL = Make.text(head, "", UDim2.fromOffset(240, 28), UDim2.new(0.6, 20, 0, 42), 20, T.dim)
		local advId = a.id
		local function xpUpdate()
			local x = findAdv(advId)
			if x then
				setXp(if x.level >= Adv.MAX_LEVEL then 1 else x.xp / need)
				xpL.Text = if x.level >= Adv.MAX_LEVEL then "Max level" else `{math.floor(x.xp)}/{need} XP`
			end
		end
		xpUpdate()
		table.insert(dyn, xpUpdate)
		Make.text(head, `Wage {a.wage}g/day` .. (if busy then "  ·  <font color=\"#ffcd5a\">on expedition</font>" else ""), UDim2.new(0.6, 0, 0, 28), UDim2.fromOffset(12, 74), 20, T.dim)
		local inParty = table.find(party, a.id) ~= nil
		Make.button(head, if inParty then "In party ✓" else "Benched", UDim2.fromOffset(200, 56), UDim2.new(1, -440, 0, 84), function()
			Net.Send("PartySet", a.id, not inParty)
		end, if inParty then Color3.fromRGB(70, 140, 70) else T.buttonAlt)
		Make.button(head, if dismissArmed then "Confirm dismiss" else "Dismiss", UDim2.fromOffset(200, 56), UDim2.new(1, -224, 0, 84), function()
			if dismissArmed then
				dismissArmed = false
				Net.Send("GuildDismiss", a.id)
			else
				dismissArmed = true
				renderParty()
				task.delay(3, function()
					dismissArmed = false
				end)
			end
		end, T.bad)

		-- Stats with point spending
		local st = section(`Stats` .. (if a.statPoints > 0 then `  <font color="#8fd47a">({a.statPoints} points to spend)</font>` else ""), 130)
		for i, s in Adv.STATS do
			local x = 12 + (i - 1) * 190
			Make.text(st, `{s} <b>{math.floor(stats[s])}</b>`, UDim2.fromOffset(120, 40), UDim2.fromOffset(x, 46), 26)
			if a.statPoints > 0 then
				Make.button(st, "+", UDim2.fromOffset(50, 44), UDim2.fromOffset(x + 120, 44), function()
					Net.Send("SpendStat", a.id, s, 1)
				end)
			end
		end

		local dv = section("Derived", 110)
		Make.text(dv, string.format("HP %d · Attack %d · Defense %d · Crit %d%% · Dodge %d%% · Move %.1f · Carry %d kg", d.hp, d.attack, d.defense, d.crit * 100, d.dodge * 100, d.moveSpeed, d.carry), UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 40), 21)
		Make.text(dv, `Perception {60 + math.floor(stats.PER) * 3} studs (scouting and spotting monsters on the map).`, UDim2.new(1, -24, 0, 28), UDim2.fromOffset(12, 72), 18, T.dim)

		-- Injury: recovery countdown, bench hint, restorative dishes to speed it up.
		if a.injuredUntil > workspace:GetServerTimeNow() then
			local treats = {}
			for _, dish in State.Get("dishes") or {} do
				local def = Dishes.byId[dish.dish]
				if def and def.restorative and #treats < 6 then
					table.insert(treats, dish)
				end
			end
			local inj = section("Injured", if #treats > 0 then 170 else 110)
			local injL = Make.text(inj, "", UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 40), 20, T.bad)
			local function injUpdate()
				local x = findAdv(advId)
				if x then
					local left = x.injuredUntil - workspace:GetServerTimeNow()
					injL.Text = if left > 0 then `Recovering: {clock(left)} left · can't be dispatched` .. (if inParty then " · bench them to recover 1.5x faster" else " · benched (1.5x faster)") else "Recovered!"
				end
			end
			injUpdate()
			table.insert(dyn, injUpdate)
			if #treats > 0 then
				Make.text(inj, "Feed a soup or stew (better grade = faster recovery):", UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 72), 18, T.dim)
				for i, dish in treats do
					local b = Make.button(inj, `{dish.name} [{dish.grade}]`, UDim2.fromOffset(250, 52), UDim2.fromOffset(12 + (i - 1) * 260, 104), function()
						Net.Send("TreatInjury", advId, dish.uid)
					end, Color3.fromRGB(70, 140, 70))
					b.TextSize = 17
				end
			else
				Make.text(inj, "Soups and stews shorten recovery: cook one and feed it here.", UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 72), 18, T.dim)
			end
		end

		local sk = section("Gathering skills", 140)
		for i, s in Adv.SKILLS do
			local sp = a.skills[s] or { level = 1, xp = 0 }
			local y = 40 + (i - 1) * 24
			Make.text(sk, string.format("%s Lv %d  ·  power %.1f  ·  speed x%.2f", s, sp.level, d.gatherPower[s], d.gatherSpeed[s]), UDim2.new(1, -24, 0, 24), UDim2.fromOffset(12, y), 20)
		end

		local nd = section("Needs", 90)
		local needs: { { name: string, key: string, c: Color3 } } = {
			{ name = "Stamina", key = "stamina", c = T.good },
			{ name = "Morale", key = "morale", c = T.gold },
			{ name = "Hunger", key = "hunger", c = T.bad },
		}
		for i, n in needs do
			local x = 12 + (i - 1) * 300
			local l = Make.text(nd, "", UDim2.fromOffset(140, 28), UDim2.fromOffset(x, 40), 20)
			local set = Make.bar(nd, UDim2.fromOffset(140, 12), UDim2.fromOffset(x + 140, 48), n.c)
			local function needUpdate()
				local adv = findAdv(advId)
				if adv then
					l.Text = `{n.name} {math.floor(adv[n.key])}`
					set(adv[n.key] / 100)
				end
			end
			needUpdate()
			table.insert(dyn, needUpdate)
		end

		local tp = section("Traits & perks", if a.pendingPerk then 190 else 120)
		local perkNames = {}
		for _, p in a.perks do
			local pd = Perks.byId[p]
			if pd then
				table.insert(perkNames, pd.name)
			end
		end
		Make.text(tp, "Traits: " .. traitNames(a.traits) .. "\nPerks: " .. (if #perkNames > 0 then table.concat(perkNames, ", ") else "none yet (one every 5 levels)"), UDim2.new(1, -24, 0, 60), UDim2.fromOffset(12, 40), 20)
		if a.pendingPerk then
			Make.text(tp, "<b>Choose a perk:</b>", UDim2.fromOffset(200, 30), UDim2.fromOffset(12, 108), 20, T.good)
			for i, pid in Adv.perkOptions(a, DEFS) do
				local pd = Perks.byId[pid]
				if pd then
					local b = Make.button(tp, `{pd.name}: {pd.desc}`, UDim2.fromOffset(380, 60), UDim2.fromOffset(12 + (i - 1) * 392, 122), function()
						Net.Send("ChoosePerk", a.id, pid)
					end)
					b.TextSize = 18
				end
			end
		end

		local eq = section("Equipment", 60 + #Adv.SLOTS * 40)
		for i, slot in Adv.SLOTS do
			local y = 40 + (i - 1) * 40
			local uid = a.equipment[slot]
			local g = uid and gearOf(uid)
			Make.text(eq, `<font color="#bfae91">{slot}</font>   ` .. (if g then gearName(g) else "-"), UDim2.new(1, -200, 0, 34), UDim2.fromOffset(12, y), 20)
			if g and not busy then
				local b = Make.button(eq, "Unequip", UDim2.fromOffset(150, 34), UDim2.new(1, -166, 0, y), function()
					Net.Send("Unequip", a.id, slot)
				end, T.buttonAlt)
				b.TextSize = 18
			end
		end

		-- Gear bag: everything not worn by this adventurer.
		local worn: { [string]: string } = {}
		for _, x in roster do
			for _, u in x.equipment do
				worn[u] = x.name
			end
		end
		local bag = State.Get("gearBag") or {}
		local bagSec = section(`Gear bag ({#bag}/60)`, 60 + math.max(1, #bag) * 44)
		local row = 0
		for _, g in bag do
			local def = Gear.byId[g.id]
			if def and worn[g.uid] ~= a.name then
				local y = 40 + row * 44
				row += 1
				local owner = worn[g.uid]
				Make.text(bagSec, `{gearName(g)}  <font color="#bfae91">{def.slot}{if owner then " · worn by " .. owner else ""}</font>`, UDim2.new(1, -360, 0, 38), UDim2.fromOffset(12, y), 19)
				if not busy then
					local slots: { string } = if def.slot == "Accessory" then { "Accessory1", "Accessory2" } else { def.slot :: string }
					for k, s in slots do
						local b = Make.button(bagSec, if #slots > 1 then `Equip {k}` else "Equip", UDim2.fromOffset(160, 38), UDim2.new(1, -170 * (#slots - k + 1), 0, y), function()
							Net.Send("Equip", a.id, g.uid, s)
						end)
						b.TextSize = 18
					end
				end
			end
		end
		if row == 0 then
			Make.text(bagSec, "No spare gear. Buy some from the Quartermaster.", UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 40), 20, T.dim)
		end
	end

	local function renderRoster()
		Make.clear(rosterList)
		local roster = State.Get("roster") or {}
		local party = State.Get("party") or {}
		if not selected and roster[1] then
			selected = roster[1].id
		end
		for i, a in roster do
			local inParty = table.find(party, a.id) ~= nil
			local card = Make.button(rosterList, "", UDim2.new(1, -12, 0, 96), nil, function()
				selected = a.id
				dismissArmed = false
				renderParty()
			end, if selected == a.id then T.cardHi else T.card)
			card.LayoutOrder = i
			Make.text(card, `<b>{a.name}</b>  Lv {a.level}`, UDim2.new(1, -16, 0, 30), UDim2.fromOffset(10, 6), 22)
			local badges = `<font color="{hex(rarityColor(a.rarity))}">{a.rarity}</font> {a.class}` .. (if inParty then "  · <font color=\"#8fd47a\">party</font>" else "")
			if a.statPoints > 0 or a.pendingPerk then
				badges ..= "  <font color=\"#ffcd5a\">★ level-up</font>"
			end
			if a.injuredUntil > workspace:GetServerTimeNow() then
				badges ..= "  <font color=\"#e65f50\">injured</font>"
			end
			Make.text(card, badges, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(10, 36), 18)
			local set = Make.bar(card, UDim2.new(1, -20, 0, 8), UDim2.fromOffset(10, 76), T.good)
			local id = a.id
			local function staminaUpdate()
				local x = findAdv(id)
				if x then
					set(x.stamina / 100)
				end
			end
			staminaUpdate()
			table.insert(dyn, staminaUpdate)
		end
		if #roster == 0 then
			Make.text(rosterList, "No adventurers yet. Visit the Guild Hall (east of the square).", UDim2.new(1, -12, 0, 80), nil, 22, T.dim)
		end
	end

	-- Everything that changes the panel's layout. Values outside it (needs, XP, injury countdown)
	-- are refreshed in place by the `dyn` updaters.
	local function signature(): string
		local now = workspace:GetServerTimeNow()
		local parts = { selected or "-", tostring(dismissArmed), table.concat(State.Get("party") or {}, ",") }
		local exp = State.Get("expedition")
		table.insert(parts, if exp then table.concat(exp.members, ",") else "home")
		for _, g in State.Get("gearBag") or {} do
			table.insert(parts, g.uid)
		end
		for _, dish in State.Get("dishes") or {} do
			local def = Dishes.byId[dish.dish]
			if def and def.restorative then
				table.insert(parts, dish.uid)
			end
		end
		for _, a in State.Get("roster") or {} do
			local st = {}
			for _, k in Adv.STATS do
				table.insert(st, tostring(a.stats[k]))
			end
			local eq = {}
			for _, slot in Adv.SLOTS do
				table.insert(eq, a.equipment[slot] or "")
			end
			table.insert(parts, `{a.id}|{a.level}|{a.statPoints}|{a.pendingPerk}|{table.concat(st, ",")}|{#a.perks}|{table.concat(eq, ",")}|{a.injuredUntil > now}`)
		end
		return table.concat(parts, ";")
	end

	renderParty = function(force: boolean?)
		local sig = signature()
		if not force and sig == lastSig then
			for _, fn in dyn do
				fn()
			end
			return
		end
		lastSig = sig
		table.clear(dyn)
		local rs, ds = rosterList.CanvasPosition, detail.CanvasPosition
		renderRoster()
		renderDetail()
		rosterList.CanvasPosition = rs
		detail.CanvasPosition = ds
	end
	UI.Register("Party", {
		frame = pwindow,
		onOpen = function()
			renderParty(true)
		end,
	})
	for _, k in { "roster", "party", "gearBag", "expedition", "dishes" } do
		State.On(k, function()
			if UI.Current() == "Party" then
				renderParty()
			end
		end)
	end
	-- Injury countdowns tick even when nothing replicates.
	task.spawn(function()
		while true do
			task.wait(1)
			if UI.Current() == "Party" then
				renderParty()
			end
		end
	end)
	UI.HudButton("Party (P)", 2, function()
		UI.Toggle("Party")
	end, Enum.KeyCode.P)
end

return GuildController
