--!strict
-- Market panel (buy staples / farmer's cart, sell dishes & ingredients) and Pantry panel
-- (storage moves and preservation).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Cook = require(ReplicatedStorage.Shared.Cooking.Cook)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.StateController)

local T = Make.Theme

local InventoryController = {}

-- Freshness on the client uses the server clock so it matches the server's computation.
function InventoryController.Freshness(s: any): number
	local def = Ingredients.byId[s.id]
	if not def then
		return 0
	end
	return Cook.freshness(def.halfLifeHours, s.t, workspace:GetServerTimeNow(), Cook.decayMult(s.s, s.p))
end

local function freshColor(f: number): Color3
	return T.bad:Lerp(T.good, f)
end

function InventoryController.Start()
	-- ===== Market =====
	local _, body = UI.Window("Emberhollow Market", Vector2.new(1500, 900))
	local window = body.Parent :: Frame
	local tab = "Buy"
	local content = Make.new("Frame", { Parent = body, Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 1, -80), BackgroundTransparency = 1 })
	local buyTab, sellTab

	local function renderBuy()
		Make.clear(content)
		local grid = Make.grid(content, UDim2.fromScale(1, 1), nil, Vector2.new(340, 170))
		local pinches = State.Get("pinches") or {}
		for i, def in Ingredients.list do
			if def.marketPrice then
				local card = Make.frame(grid, UDim2.new(), nil, T.card, 10)
				card.LayoutOrder = (if def.cart then 100 else 0) + i
				Make.text(card, def.name, UDim2.new(1, -20, 0, 36), UDim2.fromOffset(12, 8), 28, T.text, T.bold)
				local sub = if def.pinchesPerUnit then `{def.pinchesPerUnit} portions/unit  ·  have {pinches[def.id] or 0}` else (if def.cart then "Farmer's cart · ★★" else "Staple · ★★★")
				Make.text(card, sub, UDim2.new(1, -20, 0, 28), UDim2.fromOffset(12, 46), 20, T.dim)
				Make.text(card, `{def.marketPrice}g`, UDim2.new(0, 120, 0, 30), UDim2.fromOffset(12, 76), 26, T.gold, T.bold)
				Make.button(card, "Buy 1", UDim2.fromOffset(150, 56), UDim2.fromOffset(12, 108), function()
					Net.Send("MarketBuy", def.id, 1)
				end)
				Make.button(card, "Buy 5", UDim2.fromOffset(150, 56), UDim2.fromOffset(176, 108), function()
					Net.Send("MarketBuy", def.id, 5)
				end)
			end
		end
	end

	local function renderSell()
		Make.clear(content)
		local left = Make.list(content, UDim2.new(0.5, -10, 1, 0))
		local right = Make.list(content, UDim2.new(0.5, -10, 1, 0), UDim2.new(0.5, 10, 0, 0))
		Make.text(left, "Dishes", UDim2.new(1, 0, 0, 40), nil, 30, T.gold, T.title)
		for _, d in State.Get("dishes") or {} do
			local row = Make.frame(left, UDim2.new(1, -16, 0, 80), nil, T.card, 10)
			Make.text(row, `<b>{d.name}</b>  [{d.grade}]`, UDim2.new(1, -200, 0, 40), UDim2.fromOffset(12, 4), 24)
			Make.text(row, `{d.value}g`, UDim2.new(1, -200, 0, 30), UDim2.fromOffset(12, 44), 22, T.gold)
			Make.button(row, "Sell", UDim2.fromOffset(160, 60), UDim2.new(1, -172, 0, 10), function()
				Net.Send("MarketSellDish", d.uid)
			end)
		end
		Make.text(right, "Ingredients (40% value)", UDim2.new(1, 0, 0, 40), nil, 30, T.gold, T.title)
		for i, s in State.Get("pantry") or {} do
			local def = Ingredients.byId[s.id]
			if def then
				local row = Make.frame(right, UDim2.new(1, -16, 0, 80), nil, T.card, 10)
				Make.text(row, `<b>{def.name}</b> x{s.n}  {Make.stars(s.q)}`, UDim2.new(1, -330, 0, 40), UDim2.fromOffset(12, 4), 22)
				local set = Make.bar(row, UDim2.new(1, -340, 0, 10), UDim2.fromOffset(12, 52))
				local f = InventoryController.Freshness(s)
				set(f, freshColor(f))
				Make.button(row, "Sell 1", UDim2.fromOffset(140, 60), UDim2.new(1, -304, 0, 10), function()
					Net.Send("MarketSellIngredient", s.uid, 1)
				end, T.buttonAlt)
				Make.button(row, "Sell all", UDim2.fromOffset(140, 60), UDim2.new(1, -152, 0, 10), function()
					Net.Send("MarketSellIngredient", s.uid, s.n)
				end)
			end
		end
	end

	local function render()
		buyTab.BackgroundColor3 = if tab == "Buy" then T.button else T.buttonAlt
		sellTab.BackgroundColor3 = if tab == "Sell" then T.button else T.buttonAlt
		if tab == "Buy" then
			renderBuy()
		else
			renderSell()
		end
	end
	buyTab = Make.button(body, "Buy", UDim2.fromOffset(200, 60), UDim2.fromOffset(0, 0), function()
		tab = "Buy"
		render()
	end)
	sellTab = Make.button(body, "Sell", UDim2.fromOffset(200, 60), UDim2.fromOffset(212, 0), function()
		tab = "Sell"
		render()
	end)
	UI.Register("Market", {
		frame = window,
		onOpen = function(which: string?)
			tab = which or "Buy"
			render()
		end,
	})
	for _, key in { "pinches", "dishes", "pantry" } do
		State.On(key, function()
			if UI.Current() == "Market" then
				render()
			end
		end)
	end

	-- ===== Pantry management =====
	local _, pbody = UI.Window("Pantry & Preserves", Vector2.new(1500, 900))
	local pwindow = pbody.Parent :: Frame
	Make.text(pbody, "Icebox slows decay x4, Cellar x2 (tavern upgrades). Salting, pickling, drying and smoking preserve food and change its flavor.", UDim2.new(1, 0, 0, 60), nil, 22, T.dim)
	local plist = Make.list(pbody, UDim2.new(1, 0, 1, -70), UDim2.fromOffset(0, 70))
	local function renderPantry()
		Make.clear(plist)
		for i, s in State.Get("pantry") or {} do
			local def = Ingredients.byId[s.id]
			if def then
				local row = Make.frame(plist, UDim2.new(1, -16, 0, 96), nil, T.card, 10)
				local tags = if s.p and #s.p > 0 then " · " .. table.concat(s.p, ", ") else ""
				Make.text(row, `<b>{def.name}</b> x{s.n}  {Make.stars(s.q)}  <font color="#bfae91">{s.s}{tags}</font>`, UDim2.new(0.42, 0, 0, 40), UDim2.fromOffset(12, 6), 22)
				local f = InventoryController.Freshness(s)
				local set = Make.bar(row, UDim2.new(0.38, 0, 0, 12), UDim2.fromOffset(12, 56))
				set(f, freshColor(f))
				Make.text(row, `{math.floor(f * 100)}% fresh`, UDim2.fromOffset(160, 30), UDim2.new(0.38, 24, 0, 46), 20, T.dim)
				local x = 0.5
				for _, st in { "Pantry", "Icebox", "Cellar" } do
					Make.button(row, st, UDim2.new(0.08, -6, 0, 40), UDim2.new(x, 0, 0, 6), function()
						Net.Send("PantryStore", s.uid, st)
					end, if s.s == st then T.cardHi else T.buttonAlt)
					x += 0.08
				end
				x = 0.5
				for _, pr in { "Salted", "Pickled", "Dried", "Smoked" } do
					Make.button(row, pr, UDim2.new(0.08, -6, 0, 40), UDim2.new(x, 0, 0, 50), function()
						Net.Send("PantryPreserve", s.uid, pr)
					end)
					x += 0.08
				end
			end
		end
	end
	UI.Register("Pantry", { frame = pwindow, onOpen = renderPantry })
	State.On("pantry", function()
		if UI.Current() == "Pantry" then
			renderPantry()
		end
	end)
end

return InventoryController
