--!strict
-- Kitchen UI. Renders the server's kitchen snapshots and sends intents only.
-- Columns: Pantry | Counter + actions | Stations + plating tray. Overlays: cutting rhythm, plating grid.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.StateController)
local Inventory = require(script.Parent.InventoryController)

local T = Make.Theme

local KitchenController = {}

type Sel = { kind: string, id: string }

local snap: any = { comps = {}, vessels = {} }
local selected: Sel? = nil
local seasonMode = false
local tray: { string } = {}
local trayLabels: { [string]: string } = {}
local dragging: { [string]: number } = {} -- station id -> local knob value while the player drags

local STAGE_COLOR: { [string]: Color3 } = {
	Raw = Color3.fromRGB(230, 120, 120),
	Rare = Color3.fromRGB(235, 140, 110),
	Medium = Color3.fromRGB(230, 180, 100),
	Done = Color3.fromRGB(140, 200, 110),
	Overcooked = Color3.fromRGB(200, 140, 60),
	Burnt = Color3.fromRGB(120, 110, 100),
}

local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

local function compById(id: string): any
	for _, c in snap.comps do
		if c.id == id then
			return c
		end
	end
	return nil
end

local function vesselById(id: string): any
	for _, v in snap.vessels do
		if v.id == id then
			return v
		end
	end
	return nil
end

function KitchenController.Start()
	local _, body = UI.Window("Kitchen", Vector2.new(1880, 1000))
	local window = body.Parent :: Frame

	-- ===== Columns =====
	local left = Make.frame(body, UDim2.new(0.22, -8, 1, 0), nil, T.panel, 12)
	local mid = Make.frame(body, UDim2.new(0.34, -8, 1, 0), UDim2.new(0.22, 4, 0, 0), T.panel, 12)
	local right = Make.frame(body, UDim2.new(0.44, -8, 1, 0), UDim2.new(0.56, 8, 0, 0), T.panel, 12)

	Make.text(left, "Pantry", UDim2.new(1, -150, 0, 44), UDim2.fromOffset(14, 6), 30, T.gold, T.title)
	Make.button(left, "Manage", UDim2.fromOffset(130, 44), UDim2.new(1, -142, 0, 6), function()
		UI.Open("Pantry")
	end, T.buttonAlt)
	local pantryList = Make.list(left, UDim2.new(1, -16, 1, -64), UDim2.fromOffset(8, 58), false, 6)

	Make.text(mid, "Counter", UDim2.new(1, -20, 0, 44), UDim2.fromOffset(14, 6), 30, T.gold, T.title)
	local counterList = Make.list(mid, UDim2.new(1, -16, 0.55, -56), UDim2.fromOffset(8, 54), false, 6)
	local actions = Make.frame(mid, UDim2.new(1, -16, 0.45, -16), UDim2.new(0, 8, 0.55, 8), T.bg, 10)
	local actionTitle = Make.text(actions, "Select something on the counter or a station.", UDim2.new(1, -20, 0, 40), UDim2.fromOffset(10, 4), 22, T.dim)
	local actionGrid = Make.grid(actions, UDim2.new(1, -16, 1, -52), UDim2.fromOffset(8, 48), Vector2.new(170, 64))

	local trayBar = Make.frame(right, UDim2.new(1, -16, 0, 84), UDim2.fromOffset(8, 8), T.bg, 10)
	local trayText = Make.text(trayBar, "Plate tray: empty", UDim2.new(1, -380, 1, 0), UDim2.fromOffset(12, 0), 22, T.dim)
	local stationList = Make.list(right, UDim2.new(1, -16, 1, -108), UDim2.fromOffset(8, 100), false, 8)

	local renderActions: () -> ()
	local openPlating: () -> ()

	local function select(kind: string, id: string)
		local cur = selected
		if cur and cur.kind == kind and cur.id == id then
			selected = nil
		else
			selected = { kind = kind, id = id }
		end
		seasonMode = false
		renderActions()
	end

	local function updateTray()
		-- Drop tray entries that no longer exist.
		local keep = {}
		for _, id in tray do
			if compById(id) or vesselById(id) then
				table.insert(keep, id)
			end
		end
		tray = keep
		if #tray == 0 then
			trayText.Text = "Plate tray: empty - add items with 'Add to plate'."
		else
			local names = {}
			for _, id in tray do
				table.insert(names, trayLabels[id] or id)
			end
			trayText.Text = "Plate: " .. table.concat(names, ", ")
		end
	end

	Make.button(trayBar, "Clear", UDim2.fromOffset(140, 64), UDim2.new(1, -364, 0, 10), function()
		tray = {}
		updateTray()
		renderActions()
	end, T.buttonAlt)
	Make.button(trayBar, "Plate It!", UDim2.fromOffset(200, 64), UDim2.new(1, -212, 0, 10), function()
		if #tray > 0 then
			openPlating()
		end
	end, Color3.fromRGB(70, 140, 70))

	local function toggleTray(id: string, label: string)
		local i = table.find(tray, id)
		if i then
			table.remove(tray, i)
		elseif #tray < 6 then
			table.insert(tray, id)
			trayLabels[id] = label
		end
		updateTray()
		renderActions()
	end

	local function taste(id: string)
		task.spawn(function()
			local text = Net.Invoke("KitchenTaste", id)
			if text then
				UI.Toast("Taste: " .. text, "info")
			end
		end)
	end

	-- ===== Action panel =====
	renderActions = function()
		Make.clear(actionGrid)
		local sel = selected
		local function act(label: string, fn: () -> (), color: Color3?)
			Make.button(actionGrid, label, UDim2.new(), nil, fn, color)
		end
		if not sel then
			actionTitle.Text = "Select something on the counter or a station."
			return
		end
		if seasonMode then
			actionTitle.Text = "Season: each tap is one pinch."
			local pinches = State.Get("pinches") or {}
			for _, def in Ingredients.list do
				if def.pinchFlavor and not def.liquid then
					act(`{def.name} ({pinches[def.id] or 0})`, function()
						Net.Send("KitchenSeason", sel.id, def.id)
					end)
				end
			end
			act("Done", function()
				seasonMode = false
				renderActions()
			end, T.buttonAlt)
			return
		end
		if sel.kind == "comp" then
			local c = compById(sel.id)
			if not c then
				selected = nil
				actionTitle.Text = "Select something on the counter or a station."
				return
			end
			actionTitle.Text = `<b>{c.name}</b> - {c.loc == "Counter" and "on the counter" or "in " .. c.loc}`
			if c.loc == "Counter" then
				if c.needsWash and not c.washed then
					act("Wash", function()
						Net.Send("KitchenWash", c.id)
					end)
				end
				if c.needsGut and not c.gutted then
					act("Gut", function()
						Net.Send("KitchenGut", c.id)
					end)
				end
				if c.butcher then
					act("Butcher", function()
						Net.Send("KitchenButcher", c.id)
					end)
				end
				if not c.butcher and c.cut == "Whole" then
					local styles = { "Slice", "Dice", "Mince", "Chunk" }
					if c.category == "Fish" then
						table.insert(styles, "Fillet")
					end
					for _, st in styles do
						act(st, function()
							Net.Send("KitchenCutStart", c.id, st)
						end, T.buttonAlt)
					end
				end
				if (c.category == "Herb" or c.category == "Allium") and not c.ground then
					act("Grind", function()
						Net.Send("KitchenGrind", c.id)
					end, T.buttonAlt)
				end
				if not c.butcher then
					for _, v in snap.vessels do
						act("→ " .. v.name, function()
							Net.Send("KitchenMove", c.id, v.id)
						end, Color3.fromRGB(110, 80, 60))
					end
					act(if table.find(tray, c.id) then "Remove from plate" else "Add to plate", function()
						toggleTray(c.id, c.name)
					end, Color3.fromRGB(70, 140, 70))
				end
			else
				act("Back to counter", function()
					Net.Send("KitchenMove", c.id, "Counter")
				end)
			end
			act("Season", function()
				seasonMode = true
				renderActions()
			end)
			act("Taste", function()
				taste(c.id)
			end)
			act("Discard", function()
				Net.Send("KitchenDiscard", c.id)
				selected = nil
			end, T.bad)
		else
			local v = vesselById(sel.id)
			if not v then
				selected = nil
				return
			end
			actionTitle.Text = `<b>{v.name}</b>`
			act("Season", function()
				seasonMode = true
				renderActions()
			end)
			act("Taste", function()
				taste(v.id)
			end)
			act(if table.find(tray, v.id) then "Remove from plate" else "Plate everything in it", function()
				toggleTray(v.id, v.name .. " (all)")
			end, Color3.fromRGB(70, 140, 70))
		end
	end

	-- ===== Pantry column =====
	local function renderPantry()
		Make.clear(pantryList)
		local pinches = State.Get("pinches") or {}
		local plist = {}
		for _, def in Ingredients.list do
			local n = pinches[def.id]
			if n and n > 0 then
				table.insert(plist, `{def.name} {n}`)
			end
		end
		local pin = Make.text(pantryList, "<b>Staples:</b> " .. (if #plist > 0 then table.concat(plist, " · ") else "none - visit the Market"), UDim2.new(1, -12, 0, 70), nil, 18, T.dim)
		pin.LayoutOrder = 0
		for i, s in State.Get("pantry") or {} do
			local def = Ingredients.byId[s.id]
			if def and def.category ~= "Wood" then
				local card = Make.button(pantryList, "", UDim2.new(1, -12, 0, 78), nil, function()
					Net.Send("KitchenTake", s.uid)
				end, T.card)
				card.LayoutOrder = i
				Make.text(card, `<b>{def.name}</b> x{s.n}`, UDim2.new(1, -16, 0, 30), UDim2.fromOffset(10, 4), 22)
				Make.text(card, Make.stars(s.q), UDim2.new(1, -16, 0, 24), UDim2.fromOffset(10, 32), 18, T.gold)
				local f = Inventory.Freshness(s)
				local set = Make.bar(card, UDim2.new(1, -20, 0, 8), UDim2.fromOffset(10, 62))
				set(f, T.bad:Lerp(T.good, f))
			end
		end
	end
	State.On("pantry", function()
		if UI.Current() == "Kitchen" then
			renderPantry()
		end
	end)
	State.On("pinches", function()
		if UI.Current() == "Kitchen" then
			renderPantry()
			if seasonMode then
				renderActions()
			end
		end
	end)

	-- ===== Counter cards (keyed, updated in place) =====
	local counterCards: { [string]: { frame: TextButton, title: TextLabel, info: TextLabel, brown: (number, Color3?) -> () } } = {}
	local function renderCounter()
		local present: { [string]: boolean } = {}
		for i, c in snap.comps do
			if c.loc == "Counter" then
				present[c.id] = true
				local card = counterCards[c.id]
				if not card then
					local f = Make.button(counterList, "", UDim2.new(1, -12, 0, 100), nil, function()
						select("comp", c.id)
					end, T.card)
					local title = Make.text(f, "", UDim2.new(1, -16, 0, 30), UDim2.fromOffset(10, 4), 22)
					local info = Make.text(f, "", UDim2.new(1, -16, 0, 44), UDim2.fromOffset(10, 34), 18, T.dim)
					local brown = Make.bar(f, UDim2.new(1, -20, 0, 8), UDim2.fromOffset(10, 84), Color3.fromRGB(150, 90, 40))
					card = { frame = f, title = title, info = info, brown = brown }
					counterCards[c.id] = card
				end
				local cc = card :: any
				cc.frame.LayoutOrder = i
				local sel = selected
				cc.frame.BackgroundColor3 = if sel and sel.id == c.id then T.cardHi else T.card
				local cut = if c.cut ~= "Whole" then ` · {c.cut} {c.cons}%` else ""
				local plateMark = if table.find(tray, c.id) then "  🍽" else ""
				cc.title.Text = `<b>{c.name}</b>{cut}  <font color="{hex(STAGE_COLOR[c.stage] or T.text)}">{c.stage}</font>{plateMark}`
				local warn = {}
				if c.needsWash and not c.washed then
					table.insert(warn, "unwashed")
				end
				if c.needsGut and not c.gutted then
					table.insert(warn, "not gutted")
				end
				if c.stuck then
					table.insert(warn, "stuck")
				end
				if c.tender < 100 then
					table.insert(warn, `tender {c.tender}%`)
				end
				cc.info.Text = `Core {c.Tc}°C · Surface {c.Ts}°C · {c.method} · {Make.stars(c.q)} {c.fresh}%` .. (if #warn > 0 then `\n<font color="#e6806e">{table.concat(warn, ", ")}</font>` else "")
				cc.brown(c.brown / 1.35)
			end
		end
		for id, card in counterCards do
			if not present[id] then
				card.frame:Destroy()
				counterCards[id] = nil
			end
		end
	end

	-- ===== Station cards =====
	local stationCards: { [string]: any } = {}
	local function sendKnob(id: string, value: number)
		dragging[id] = value
		Net.Send("KitchenKnob", id, value)
	end

	local function buildStation(v: any, order: number)
		local f = Make.frame(stationList, UDim2.new(1, -12, 0, 236), nil, T.card, 10)
		f.LayoutOrder = order
		local selBtn = Make.button(f, "", UDim2.new(0.55, 0, 0, 50), UDim2.fromOffset(8, 6), function()
			select("vessel", v.id)
		end, T.buttonAlt)
		local title = Make.text(selBtn, "", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(10, 0), 24)
		local temp = Make.text(f, "", UDim2.new(0.45, -24, 0, 50), UDim2.new(0.55, 12, 0, 6), 34, T.gold, T.bold)
		temp.TextXAlignment = Enum.TextXAlignment.Right
		local setTemp = Make.bar(f, UDim2.new(1, -16, 0, 12), UDim2.fromOffset(8, 62))

		-- Knob: [-] slider [+]; slider supports click/touch drag; buttons for gamepad.
		local slider = Make.frame(f, UDim2.new(1, -196, 0, 44), UDim2.fromOffset(92, 82), Color3.fromRGB(30, 24, 20), 8)
		local fill = Make.frame(slider, UDim2.fromScale(0, 1), nil, Color3.fromRGB(220, 110, 40), 8)
		local knobLabel = Make.text(slider, "", UDim2.fromScale(1, 1), nil, 20)
		knobLabel.TextXAlignment = Enum.TextXAlignment.Center
		Make.button(f, "−", UDim2.fromOffset(76, 44), UDim2.fromOffset(8, 82), function()
			local cur = dragging[v.id] or (vesselById(v.id) or v).knob
			sendKnob(v.id, math.max(0, cur - 0.05))
		end, T.buttonAlt)
		Make.button(f, "+", UDim2.fromOffset(76, 44), UDim2.new(1, -92, 0, 82), function()
			local cur = dragging[v.id] or (vesselById(v.id) or v).knob
			sendKnob(v.id, math.min(1, cur + 0.05))
		end, T.buttonAlt)
		local held = false
		local lastSend = 0
		local function setFromX(x: number)
			local rel = math.clamp((x - slider.AbsolutePosition.X) / slider.AbsoluteSize.X, 0, 1)
			rel = math.floor(rel * 100 + 0.5) / 100
			dragging[v.id] = rel
			if os.clock() - lastSend > 0.12 then
				lastSend = os.clock()
				Net.Send("KitchenKnob", v.id, rel)
			end
		end
		slider.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				held = true
				setFromX(input.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if held and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setFromX(input.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if held and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				held = false
				local val = dragging[v.id]
				if val then
					Net.Send("KitchenKnob", v.id, val)
				end
			end
		end)

		-- Utility row per station kind.
		local util = Make.new("Frame", { Parent = f, Position = UDim2.fromOffset(8, 134), Size = UDim2.new(1, -16, 0, 48), BackgroundTransparency = 1 })
		Make.new("UIListLayout", { Parent = util, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) })
		local function utilBtn(label: string, fn: () -> ())
			local b = Make.button(util, label, UDim2.fromOffset(130, 48), nil, fn, Color3.fromRGB(110, 80, 60))
			b.TextSize = 20
		end
		if v.kind == "Pan" then
			utilBtn("Add Oil", function()
				Net.Send("KitchenFat", v.id, "oil")
			end)
			utilBtn("Add Butter", function()
				Net.Send("KitchenFat", v.id, "butter")
			end)
		elseif v.kind == "Pot" then
			utilBtn("Fill Water", function()
				Net.Send("KitchenFill", v.id, "water")
			end)
			utilBtn("Fill Milk", function()
				Net.Send("KitchenFill", v.id, "milk")
			end)
			utilBtn("Empty", function()
				Net.Send("KitchenFill", v.id, "empty")
			end)
		elseif v.kind == "Fryer" then
			utilBtn("Fill Oil (4)", function()
				Net.Send("KitchenFill", v.id, "oil")
			end)
			utilBtn("Empty", function()
				Net.Send("KitchenFill", v.id, "empty")
			end)
		elseif v.kind == "Smoker" then
			for _, w in { { "apple_wood", "Apple" }, { "oak_wood", "Oak" }, { "ironbark", "Ironbark" } } do
				utilBtn(w[2] .. " wood", function()
					Net.Send("KitchenWood", v.id, w[1])
				end)
			end
		end

		local chips = Make.list(f, UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 188), true, 6)
		stationCards[v.id] = { frame = f, title = title, temp = temp, setTemp = setTemp, fill = fill, knobLabel = knobLabel, chips = chips, sel = selBtn, chipKey = "" }
	end

	local function renderStations()
		for i, v in snap.vessels do
			if not stationCards[v.id] then
				buildStation(v, i)
			end
			local sc = stationCards[v.id]
			local status = {}
			if v.boiling then
				table.insert(status, "boiling")
			end
			if v.smoking then
				table.insert(status, "<font color=\"#e6806e\">fat smoking!</font>")
			end
			if v.fat then
				table.insert(status, v.fat)
			end
			if v.liquid then
				table.insert(status, `{v.liquid.id} {v.liquid.vol}L`)
			end
			if v.wood then
				table.insert(status, `wood {v.wood}s`)
			end
			sc.title.Text = `<b>{v.name}</b> {v.count}/{v.capacity}` .. (if #status > 0 then `  <font color="#bfae91">{table.concat(status, " · ")}</font>` else "")
			sc.temp.Text = `{v.temp}°C`
			sc.setTemp(v.temp / 300, Color3.fromRGB(80, 80, 200):Lerp(Color3.fromRGB(255, 90, 30), math.clamp(v.temp / 250, 0, 1)))
			local knob = dragging[v.id] or v.knob
			if dragging[v.id] and math.abs(dragging[v.id] - v.knob) < 0.011 then
				dragging[v.id] = nil
			end
			sc.fill.Size = UDim2.fromScale(knob, 1)
			sc.knobLabel.Text = `Heat {math.floor(knob * 100)}%`
			local sel = selected
			sc.sel.BackgroundColor3 = if sel and sel.id == v.id then T.cardHi else T.buttonAlt
			-- Content chips (rebuild only when the set/stages change).
			local key = ""
			local items = {}
			for _, c in snap.comps do
				if c.loc == v.id then
					key ..= c.id .. c.stage .. ";"
					table.insert(items, c)
				end
			end
			if key ~= sc.chipKey then
				sc.chipKey = key
				Make.clear(sc.chips)
				for _, c in items do
					local b = Make.button(sc.chips, `{c.name}: {c.stage}`, UDim2.fromOffset(220, 44), nil, function()
						select("comp", c.id)
					end, Color3.fromRGB(90, 70, 55))
					b.TextSize = 18
					b.TextColor3 = STAGE_COLOR[c.stage] or T.text
				end
			end
		end
	end

	-- ===== Plating overlay =====
	local plating = Make.frame(window, UDim2.fromScale(1, 1), nil, Color3.fromRGB(15, 12, 10), 16)
	plating.ZIndex = 20
	plating.Visible = false
	plating.BackgroundTransparency = 0.05
	local platingTitle = Make.text(plating, "", UDim2.new(1, -40, 0, 60), UDim2.fromOffset(30, 20), 34, T.gold, T.title)
	local gridFrame = Make.frame(plating, UDim2.fromOffset(500, 500), UDim2.new(0.5, -250, 0, 100), Color3.fromRGB(235, 230, 220), 250)
	local positions: { number } = {}
	local cellButtons: { TextButton } = {}
	local renderPlating: () -> ()
	for cell = 1, 9 do
		local col = (cell - 1) % 3
		local row = math.floor((cell - 1) / 3)
		local b = Make.button(gridFrame, "", UDim2.fromOffset(140, 140), UDim2.fromOffset(30 + col * 150, 30 + row * 150), function()
			if #positions < #tray then
				table.insert(positions, cell)
				renderPlating()
			end
		end, Color3.fromRGB(210, 200, 185))
		b.TextColor3 = Color3.fromRGB(60, 40, 30)
		b.TextSize = 18
		cellButtons[cell] = b
	end
	local serveBtn
	renderPlating = function()
		local nextItem = tray[#positions + 1]
		platingTitle.Text = if nextItem then `Place: {trayLabels[nextItem] or nextItem}  (garnish goes last)` else "Looks good? Serve it!"
		for cell, b in cellButtons do
			local names = {}
			for i, p in positions do
				if p == cell then
					table.insert(names, trayLabels[tray[i]] or "?")
				end
			end
			b.Text = table.concat(names, "\n")
		end
		serveBtn.Visible = #positions == #tray
	end
	Make.button(plating, "Reset", UDim2.fromOffset(200, 70), UDim2.new(0.5, -320, 0, 630), function()
		positions = {}
		renderPlating()
	end, T.buttonAlt)
	Make.button(plating, "Cancel", UDim2.fromOffset(200, 70), UDim2.new(0.5, -100, 0, 630), function()
		plating.Visible = false
	end, T.buttonAlt)
	serveBtn = Make.button(plating, "Serve!", UDim2.fromOffset(200, 70), UDim2.new(0.5, 120, 0, 630), function()
		local last = tray[#tray]
		local lastComp = last and compById(last)
		local garnish = if lastComp and lastComp.category == "Herb" then last else nil
		Net.Send("KitchenPlate", table.clone(tray), table.clone(positions), garnish)
		tray = {}
		positions = {}
		plating.Visible = false
		updateTray()
		renderActions()
	end, Color3.fromRGB(70, 140, 70))
	openPlating = function()
		positions = {}
		plating.Visible = true
		renderPlating()
	end

	-- ===== Cutting rhythm overlay =====
	local cutting = Make.frame(UI.Layer, UDim2.fromScale(1, 1), nil, Color3.new(0, 0, 0), 0)
	cutting.BackgroundTransparency = 0.35
	cutting.ZIndex = 40
	cutting.Visible = false
	local cutTitle = Make.text(cutting, "", UDim2.new(1, 0, 0, 70), UDim2.fromScale(0, 0.12), 44, T.gold, T.title)
	cutTitle.TextXAlignment = Enum.TextXAlignment.Center
	local target = Make.frame(cutting, UDim2.fromOffset(160, 160), UDim2.fromScale(0.5, 0.42), Color3.fromRGB(240, 200, 120), 80)
	target.AnchorPoint = Vector2.new(0.5, 0.5)
	local ring = Make.frame(cutting, UDim2.fromOffset(400, 400), UDim2.fromScale(0.5, 0.42), Color3.new(1, 1, 1), 200)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundTransparency = 1
	local ringStroke = Make.new("UIStroke", { Parent = ring, Color = Color3.new(1, 1, 1), Thickness = 6 })
	local feedback = Make.text(cutting, "", UDim2.new(1, 0, 0, 60), UDim2.fromScale(0, 0.62), 40, T.text, T.bold)
	feedback.TextXAlignment = Enum.TextXAlignment.Center
	local cut = { active = false, beat = 0.5, taps = 0, done = 0, t0 = 0, style = "" }
	local function chop()
		if not cut.active then
			return
		end
		Net.Send("KitchenCutTap")
		cut.done += 1
		-- Local timing feedback only (the server judges from its own receipt times).
		local phase = ((os.clock() - cut.t0) % cut.beat) / cut.beat
		local err = math.min(phase, 1 - phase)
		feedback.Text = if err < 0.1 then "Perfect!" elseif err < 0.22 then "Good" else "Off-beat"
		feedback.TextColor3 = if err < 0.1 then T.good elseif err < 0.22 then T.gold else T.bad
		target.Size = UDim2.fromOffset(185, 185)
		TweenService:Create(target, TweenInfo.new(0.12), { Size = UDim2.fromOffset(160, 160) }):Play()
		cutTitle.Text = `{cut.style}: {cut.done}/{cut.taps}`
		if cut.done >= cut.taps then
			cut.active = false
			task.delay(0.5, function()
				cutting.Visible = false
			end)
		end
	end
	local chopBtn = Make.button(cutting, "CHOP", UDim2.fromOffset(420, 160), UDim2.new(0.5, -210, 0.72, 0), chop, Color3.fromRGB(170, 70, 50))
	chopBtn.TextSize = 54
	UserInputService.InputBegan:Connect(function(input, processed)
		if cut.active and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.ButtonR2) then
			chop()
		end
		if processed then
			return
		end
	end)
	RunService.RenderStepped:Connect(function()
		if not cut.active then
			return
		end
		-- The ring shrinks onto the target once per beat: tap as it lands.
		local phase = ((os.clock() - cut.t0) % cut.beat) / cut.beat
		local s = 160 + (1 - phase) * 260
		ring.Size = UDim2.fromOffset(s, s)
		ringStroke.Transparency = phase * 0.3
	end)
	Net.Listen("CutBeat", function(_compId: string, style: string, beat: number, taps: number)
		cut.active = true
		cut.beat = beat
		cut.taps = taps
		cut.done = 0
		cut.style = style
		cut.t0 = os.clock()
		cutTitle.Text = `{style}: tap on the beat (0/{taps})`
		feedback.Text = ""
		cutting.Visible = true
	end)

	-- ===== Wiring =====
	Net.Listen("KitchenState", function(s: any)
		snap = s
		if UI.Current() ~= "Kitchen" then
			return
		end
		renderCounter()
		renderStations()
		updateTray()
		local sel = selected
		if sel and sel.kind == "comp" and not compById(sel.id) then
			selected = nil
			renderActions()
		end
		if not s.cut and cut.active and os.clock() - cut.t0 > 1 then
			cut.active = false
			cutting.Visible = false
		end
	end)
	-- Rebuild the action panel when the selected item's state changes in ways that alter actions.
	local lastSelKey = ""
	Net.Listen("KitchenState", function()
		local sel = selected
		local c = sel and sel.kind == "comp" and compById(sel.id)
		local key = if c then `{c.id}{c.loc}{c.cut}{tostring(c.washed)}{tostring(c.gutted)}{tostring(c.ground)}` else ""
		if key ~= lastSelKey then
			lastSelKey = key
			if not seasonMode then
				renderActions()
			end
		end
	end)
	Net.Listen("KitchenOpen", function(open: boolean)
		if open then
			UI.Open("Kitchen")
		end
	end)
	UI.Register("Kitchen", {
		frame = window,
		onOpen = function()
			renderPantry()
			renderCounter()
			renderStations()
			renderActions()
			updateTray()
		end,
		onClose = function()
			plating.Visible = false
			Net.Send("KitchenClose")
		end,
	})
end

return KitchenController
