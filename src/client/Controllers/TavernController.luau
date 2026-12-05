--!strict
-- The tavern day UI (P6): HUD day line, Menu panel (Menu Board), Pass panel (serve orders) and
-- Ledger panel (books, reputation tiers, upgrades). The server opens them through OpenPanel
-- ("Menu" / "Pass" / "Ledger") and streams TavernState to the owner at 1 Hz. Every button is an
-- intent; TavernService re-checks phase, ownership, gold and reputation.
-- The Pass rebuilds only when its order keys or the dish uids change. Between rebuilds the
-- patience bars and live plate temperatures (Tavern.dishTemp, server clock) refresh in place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Tavern = require(ReplicatedStorage.Shared.Tavern.Tavern)
local Cook = require(ReplicatedStorage.Shared.Cooking.Cook)
local Dishes = require(ReplicatedStorage.Shared.Data.Dishes)
local Customers = require(ReplicatedStorage.Shared.Data.Customers)
local Upgrades = require(ReplicatedStorage.Shared.Data.Upgrades)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.StateController)

local T = Make.Theme

local MAX_MENU = 6 -- same cap as TavernService (the server enforces it)
local MAX_PRICE_MULT = 4

local TavernController = {}

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function tempColor(temp: number, ideal: number): Color3
	local s = Cook.tempScore(temp, ideal)
	return if s >= 0.8 then T.good elseif s >= 0.5 then T.gold else T.bad
end

-- What a menu item would be served as: the best stored dish of that archetype, else the
-- Journal's best attempt (same rule as TavernService's `expected`). Returns fair value, stock
-- count and the best stored grade (nil when none are in stock).
local function stockOf(dishId: string): (number, number, string?)
	local dish = Dishes.byId[dishId]
	local best, fair, grade, count = -1, dish.basePrice, nil, 0
	for _, item in State.Get("dishes") or {} do
		if item.dish == dishId then
			count += 1
			if item.score > best then
				best, fair, grade = item.score, item.value, item.grade
			end
		end
	end
	if count == 0 then
		local e = (State.Get("journal") or {})[dishId]
		fair = dish.basePrice * (Cook.GRADE_MULT[if e then e.bestGrade else "B"] or 1)
	end
	return math.max(1, math.floor(fair + 0.5)), count, grade
end

function TavernController.Start()
	local st: any = nil -- last TavernState
	local stAt = 0 -- os.clock() when it arrived (for local countdowns)

	-- ===================== HUD day line =====================
	local hud = Make.frame(UI.Layer, UDim2.fromOffset(480, 50), UDim2.fromOffset(360, 70), T.bg, 12)
	hud.BackgroundTransparency = 0.25
	hud.Visible = false
	local hudL = Make.text(hud, "", UDim2.new(1, -24, 1, 0), UDim2.fromOffset(12, 0), 24)

	local function refreshHud()
		if not st then
			return
		end
		hud.Visible = true
		local left = st.left - (os.clock() - stAt)
		if st.phase == "Prep" then
			hudL.Text = `<b>Day {st.day}</b> · <font color="#bfae91">Prep</font> · opens in {clock(left)}`
		else
			local n = #st.orders
			hudL.Text = `<b>Day {st.day}</b> · <font color="#8fd47a">Open</font> · closes in {clock(left)}` .. (if n > 0 then ` · <font color="#ffcd5a">{n} order{if n == 1 then "" else "s"}</font>` else "")
		end
	end

	-- ===================== Menu panel =====================
	local _, mbody = UI.Window("Menu Board", Vector2.new(1500, 920))
	local mwindow = mbody.Parent :: Frame
	local notice = Make.text(mbody, "", UDim2.new(1, 0, 0, 40), nil, 22, T.dim)
	local mlist = Make.list(mbody, UDim2.new(1, 0, 1, -50), UDim2.fromOffset(0, 50), false, 8)
	local lastPhase = ""

	local function refreshNotice()
		if not st then
			notice.Text = ""
		elseif st.phase == "Prep" then
			notice.Text = `Prep: choose up to {MAX_MENU} dishes and set their prices. Doors open in {clock(st.left - (os.clock() - stAt))}.`
		else
			notice.Text = "<font color=\"#e6806e\">Doors are open: the menu and prices are locked until the next prep.</font>"
		end
	end

	local function renderMenu()
		Make.clear(mlist)
		refreshNotice()
		local tv = State.Get("tavern")
		local journal = State.Get("journal") or {}
		if not tv then
			return
		end
		local prep = st == nil or st.phase == "Prep"
		local menu: { string } = tv.menu or {}
		local order = 0
		for _, dish in Dishes.list do
			if journal[dish.id] then
				order += 1
				local on = table.find(menu, dish.id) ~= nil
				local price = (tv.prices or {})[dish.id] or dish.basePrice
				local fair, count, grade = stockOf(dish.id)
				local row = Make.frame(mlist, UDim2.new(1, -14, 0, 96), nil, if on then T.cardHi else T.card, 10)
				row.LayoutOrder = if on then order else 100 + order
				Make.text(row, `<b>{dish.name}</b>  <font color="#bfae91">tier {dish.tier}</font>`, UDim2.new(0.4, 0, 0, 36), UDim2.fromOffset(14, 8), 24)
				local ratio = price / fair
				local priceNote = if ratio > Tavern.OVERPRICE_REP then ` <font color="#e65f50">(overpriced: costs reputation)</font>` elseif ratio > Tavern.OVERPRICE_FREE then ` <font color="#ffcd5a">(above fair)</font>` else ""
				Make.text(row, `Fair ~{fair}g · stock {count}` .. (if grade then ` (best {grade})` else " (cook some!)") .. priceNote, UDim2.new(0.45, 0, 0, 30), UDim2.fromOffset(14, 52), 18, T.dim)
				local x0 = 0.45
				if prep then
					local function priceBtn(label: string, delta: number, i: number)
						local b = Make.button(row, label, UDim2.fromOffset(66, 56), UDim2.new(x0, (i - 1) * 74, 0, 20), function()
							Net.Send("PriceSet", dish.id, math.clamp(price + delta, 1, dish.basePrice * MAX_PRICE_MULT))
						end, T.buttonAlt)
						b.TextSize = 22
					end
					priceBtn("−5", -5, 1)
					priceBtn("−1", -1, 2)
					local pl = Make.text(row, `<b>{price}g</b>`, UDim2.fromOffset(110, 56), UDim2.new(x0, 2 * 74, 0, 20), 28, T.gold)
					pl.TextXAlignment = Enum.TextXAlignment.Center
					priceBtn("+1", 1, 4.5)
					priceBtn("+5", 5, 5.5)
					Make.button(row, if on then "On menu ✓" else "Add", UDim2.fromOffset(190, 56), UDim2.new(1, -204, 0, 20), function()
						local nextMenu = table.clone(menu)
						local i = table.find(nextMenu, dish.id)
						if i then
							table.remove(nextMenu, i)
						elseif #nextMenu >= MAX_MENU then
							UI.Toast(`At most {MAX_MENU} dishes on the menu. Remove one first.`, "bad")
							return
						else
							table.insert(nextMenu, dish.id)
						end
						Net.Send("MenuSet", nextMenu)
					end, if on then Color3.fromRGB(70, 140, 70) else T.button)
				else
					local pl = Make.text(row, `<b>{price}g</b>` .. (if on then "  · on today's menu" else ""), UDim2.new(0.5, -20, 0, 56), UDim2.new(x0, 0, 0, 20), 26, if on then T.gold else T.dim)
					pl.TextXAlignment = Enum.TextXAlignment.Right
				end
			end
		end
		if order == 0 then
			Make.text(mlist, "No dishes discovered yet. Cook in the kitchen: every new dish you make can go on the menu.", UDim2.new(1, -14, 0, 80), nil, 24, T.dim)
		end
	end
	UI.Register("Menu", { frame = mwindow, onOpen = renderMenu })

	-- ===================== Pass panel =====================
	local _, pbody = UI.Window("The Pass: Serve Orders", Vector2.new(1600, 940))
	local pwindow = pbody.Parent :: Frame
	local plist = Make.list(pbody, UDim2.fromScale(1, 1), nil, false, 10)
	local passSig = ""
	local dyn: { () -> () } = {} -- in-place updaters (patience, temperatures)

	local function passSignature(): string
		local parts = {}
		for _, o in (if st then st.orders else {}) :: { any } do
			table.insert(parts, o.k)
		end
		table.insert(parts, "|")
		for _, item in State.Get("dishes") or {} do
			table.insert(parts, item.uid)
		end
		return table.concat(parts, ",")
	end

	local function renderPass()
		Make.clear(plist)
		table.clear(dyn)
		local orders: { any } = if st then st.orders else {}
		local dishes: { any } = State.Get("dishes") or {}
		if #orders == 0 then
			local why = if not st then ""
				elseif not st.hasPlot then " Claim a plot to open a tavern."
				elseif st.phase == "Prep" then " The doors open after prep."
				else " Customers order once they are seated."
			Make.text(plist, "No orders waiting." .. why, UDim2.new(1, -14, 0, 60), nil, 24, T.dim)
			return
		end
		for i, o in orders do
			local want = if o.dish then Dishes.byId[o.dish] else nil
			local matches = {}
			for _, item in dishes do
				if want == nil or item.dish == o.dish then
					table.insert(matches, item)
				end
			end
			local card = Make.frame(plist, UDim2.new(1, -14, 0, 196), nil, T.card, 12)
			card.LayoutOrder = i
			local head = if want then `<b>{o.who}</b> ordered <b>{want.name}</b>  <font color="#ffcd5a">{o.price}g</font>`
				else `<b>{o.who}</b> asks: <i>"{o.request or "something special"}"</i>  <font color="#bfae91">(serve any dish that fits)</font>`
			Make.text(card, head, UDim2.new(1, -260, 0, 36), UDim2.fromOffset(14, 8), 22)
			local setBar = Make.bar(card, UDim2.fromOffset(200, 12), UDim2.new(1, -230, 0, 22), T.good)
			local leftL = Make.text(card, "", UDim2.fromOffset(200, 26), UDim2.new(1, -230, 0, 38), 18, T.dim)
			local got, left0, patience = stAt, o.left, math.max(1, o.patience)
			table.insert(dyn, function()
				local left = math.max(0, left0 - (os.clock() - got))
				local f = left / patience
				setBar(f, if f > 0.5 then T.good elseif f > 0.25 then T.gold else T.bad)
				leftL.Text = `{math.ceil(left)}s of patience left`
			end)
			local row = Make.list(card, UDim2.new(1, -28, 0, 120), UDim2.fromOffset(14, 66), true, 10)
			if #matches == 0 then
				Make.text(row, if want then `No {want.name} on hand: cook and serve one at the Pass.` else "No dishes on hand: cook and serve something.", UDim2.fromOffset(900, 60), nil, 20, T.bad)
			end
			for j, item in matches do
				local def = Dishes.byId[item.dish]
				local ideal = if def then def.serveTemp else 60
				local b = Make.button(row, "", UDim2.fromOffset(300, 104), nil, function()
					Net.Send("ServeDish", o.k, item.uid)
				end)
				b.LayoutOrder = j
				Make.text(b, `<b>{item.name}</b> [{item.grade}]`, UDim2.new(1, -20, 0, 50), UDim2.fromOffset(10, 6), 20)
				local tl = Make.text(b, "", UDim2.new(1, -20, 0, 36), UDim2.fromOffset(10, 60), 20)
				table.insert(dyn, function()
					local temp = Tavern.dishTemp(item.servedTemp or Tavern.AMBIENT, item.platedAt or 0, workspace:GetServerTimeNow())
					tl.Text = `{math.floor(temp)}°C (best {ideal}°C)`
					tl.TextColor3 = tempColor(temp, ideal)
				end)
			end
		end
		for _, fn in dyn do
			fn()
		end
	end

	local function refreshPass(force: boolean?)
		local sig = passSignature()
		if force or sig ~= passSig then
			passSig = sig
			local pos = plist.CanvasPosition
			renderPass()
			plist.CanvasPosition = pos
		else
			for _, fn in dyn do
				fn()
			end
		end
	end
	UI.Register("Pass", {
		frame = pwindow,
		onOpen = function()
			refreshPass(true)
		end,
	})

	-- ===================== Ledger panel =====================
	local _, lbody = UI.Window("Ledger", Vector2.new(1600, 940))
	local lwindow = lbody.Parent :: Frame
	local llist = Make.list(lbody, UDim2.fromScale(1, 1), nil, false, 10)

	local function section(title: string, h: number, order: number): Frame
		local f = Make.frame(llist, UDim2.new(1, -14, 0, h), nil, T.panel, 10)
		f.LayoutOrder = order
		Make.text(f, `<b>{title}</b>`, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(12, 6), 24, T.gold)
		return f
	end

	local function books(s: any): string
		local net = s.sales + s.tips - s.wages
		return `Served {s.served} · walked out / left {s.lost}\nSales {s.sales}g · tips {s.tips}g · wages {s.wages}g · net <b>{net}g</b> · reputation {if s.rep >= 0 then "+" else ""}{s.rep}`
	end

	local function renderLedger()
		Make.clear(llist)
		local tv = State.Get("tavern")
		if not tv then
			return
		end
		local rep = State.Get("reputation") or 0
		local gold = State.Get("gold") or 0
		local tiers = Customers.tiers
		local ti, tier = Tavern.tier(rep, tiers)
		local nextTier = tiers[ti + 1]

		local r = section(`Reputation {rep} · {tier.name}`, 90, 1)
		Make.text(r, if nextTier then `{nextTier.rep - rep} more reputation to reach {nextTier.name}.` else "The highest tier. Keep the critics happy.", UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 44), 20, T.dim)

		local b = section("Books", 190, 2)
		Make.text(b, `<b>Today (day {tv.day})</b>  <font color="#bfae91">wages are charged at closing</font>\n` .. books(tv.today), UDim2.new(1, -24, 0, 76), UDim2.fromOffset(12, 40), 20)
		Make.text(b, if tv.last and tv.last.day > 0 then `<b>Last day (day {tv.last.day})</b>\n` .. books(tv.last) else "<b>Last day</b>\nNo day closed yet.", UDim2.new(1, -24, 0, 76), UDim2.fromOffset(12, 112), 20, T.dim)

		local u = section(`Upgrades  <font color="#bfae91">(gold {gold})</font>`, 60 + math.ceil(#Upgrades.list / 2) * 110, 3)
		for i, def in Upgrades.list do
			local col, rowN = (i - 1) % 2, (i - 1) // 2
			local card = Make.frame(u, UDim2.new(0.5, -18, 0, 100), UDim2.new(col * 0.5, 12, 0, 44 + rowN * 110), T.card, 10)
			Make.text(card, `<b>{def.name}</b>  <font color="#bfae91">{def.desc}</font>`, UDim2.new(1, -230, 0, 60), UDim2.fromOffset(12, 6), 20)
			Make.text(card, `{def.cost}g · needs {def.reputation} rep`, UDim2.new(1, -230, 0, 28), UDim2.fromOffset(12, 66), 18, T.dim)
			local pos, size = UDim2.new(1, -212, 0, 20), UDim2.fromOffset(200, 60)
			if tv.upgrades[def.id] then
				Make.text(card, "Built ✓", size, pos, 24, T.good, T.bold).TextXAlignment = Enum.TextXAlignment.Center
			elseif rep < def.reputation then
				Make.text(card, `Needs {def.reputation} rep`, size, pos, 20, T.bad, T.bold).TextXAlignment = Enum.TextXAlignment.Center
			else
				Make.button(card, `Buy {def.cost}g`, size, pos, function()
					Net.Send("BuyUpgrade", def.id)
				end, if gold >= def.cost then T.button else T.buttonAlt)
			end
		end

		local t = section("Reputation tiers", 50 + #tiers * 56, 4)
		for i, tr in tiers do
			local upTo = if tiers[i + 1] then tiers[i + 1].rep else math.huge
			local unlocks = {}
			for _, c in Customers.list do
				if c.minReputation >= tr.rep and c.minReputation < upTo and c.minReputation > 0 then
					table.insert(unlocks, (if c.critic then "the " else "") .. c.name .. (if c.critic then "" else "s"))
				end
			end
			for _, up in Upgrades.list do
				if up.reputation >= tr.rep and up.reputation < upTo and up.reputation > 0 then
					table.insert(unlocks, up.name)
				end
			end
			local here = i == ti
			Make.text(t, `{if here then "▶ " else ""}<b>{tr.name}</b> ({tr.rep}+): ` .. (if #unlocks > 0 then table.concat(unlocks, ", ") else "farmers and town guards"), UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 40 + (i - 1) * 56), 19, if here then T.gold elseif rep >= tr.rep then T.text else T.dim)
		end
	end
	UI.Register("Ledger", { frame = lwindow, onOpen = renderLedger })

	-- ===================== Wiring =====================
	Net.Listen("TavernState", function(s: any)
		st, stAt = s, os.clock()
		refreshHud()
		local cur = UI.Current()
		if cur == "Pass" then
			refreshPass()
		elseif cur == "Menu" then
			if s.phase ~= lastPhase then
				renderMenu()
			else
				refreshNotice()
			end
		end
		lastPhase = s.phase
	end)
	for _, k in { "tavern", "journal", "dishes" } do
		State.On(k, function()
			local cur = UI.Current()
			if cur == "Menu" then
				local pos = mlist.CanvasPosition
				renderMenu()
				mlist.CanvasPosition = pos
			elseif cur == "Pass" then
				refreshPass()
			elseif cur == "Ledger" then
				renderLedger()
			end
		end)
	end
	for _, k in { "reputation", "gold" } do
		State.On(k, function()
			if UI.Current() == "Ledger" then
				local pos = llist.CanvasPosition
				renderLedger()
				llist.CanvasPosition = pos
			end
		end)
	end
	-- Countdowns and plate temperatures tick between server updates.
	task.spawn(function()
		while true do
			task.wait(0.5)
			refreshHud()
			local cur = UI.Current()
			if cur == "Pass" then
				for _, fn in dyn do
					fn()
				end
			elseif cur == "Menu" then
				refreshNotice()
			end
		end
	end)
end

return TavernController
