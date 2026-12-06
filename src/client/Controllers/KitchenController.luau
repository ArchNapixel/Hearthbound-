--!strict
-- Simple, immersive kitchen. Press E at a station and the camera moves over it.
--   Stove:   click an ingredient in the bottom bar and it goes straight into the pan or pot.
--            Press Low / Medium / High (or drag the dial). Click food to take it out. Serve when ready.
--   Board:   pick an ingredient, then choose how to prepare it (butcher, slice, dice, mince, grind).
--   Pass:    click dishes you've set aside, then Serve.
-- The server stays the authority; this file only turns clicks into the existing Kitchen* intents.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Net = require(ReplicatedStorage.Shared.Net)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.StateController)

local T = Make.Theme
local player = Players.LocalPlayer

local KitchenController = {}

local snap: any = { comps = {}, vessels = {} }
local active = false
local ctx = "stove" -- stove | prep | serve
local focus: { id: string, part: BasePart }? = nil
local selId: string? = nil -- prep: the ingredient being prepared
local tray: { string } = {}
local known: { [string]: boolean } = {}
local addQueue: { string } = {} -- stove ids waiting for a freshly taken ingredient to land on the counter
local selectNext = false -- prep: select the next ingredient that appears
local dragging: { id: string, startY: number, startVal: number, val: number, lastSend: number, held: boolean }? = nil

local STAGE_COLOR: { [string]: Color3 } = {
	Raw = Color3.fromRGB(230, 120, 120),
	Rare = Color3.fromRGB(235, 140, 110),
	Medium = Color3.fromRGB(230, 180, 100),
	Done = Color3.fromRGB(140, 200, 110),
	Overcooked = Color3.fromRGB(200, 140, 60),
	Burnt = Color3.fromRGB(120, 110, 100),
}

local STAGES = { "Raw", "Rare", "Medium", "Done", "Overcooked", "Burnt" }

-- Six coloured segments with a marker that slides along them.
local function doneBar(parent: Instance, pos: UDim2): (Frame, (number) -> ())
	local back = Make.frame(parent, UDim2.new(1, -20, 0, 12), pos, Color3.fromRGB(30, 24, 20), 4)
	for i, n in STAGES do
		local seg = Make.frame(back, UDim2.new(1 / 6, -2, 1, -4), UDim2.new((i - 1) / 6, 1, 0, 2), STAGE_COLOR[n], 3)
		seg.BackgroundTransparency = 0.45
	end
	local marker = Make.frame(back, UDim2.new(0, 4, 1, 4), UDim2.new(0, 0, 0, -2), Color3.fromRGB(255, 255, 255), 2)
	return back, function(p: number)
		marker.Position = UDim2.new(math.clamp(p, 0, 1), -2, 0, -2)
	end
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

local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

-- Which kitchen thing a world part belongs to: dial, food (comp id) or station.
local function resolve(inst: Instance): (string?, string?)
	local cur: Instance? = inst
	while cur and cur ~= workspace do
		local d = cur:GetAttribute("Dial")
		if type(d) == "string" then
			return "dial", d
		end
		local c = cur:GetAttribute("CompId")
		if type(c) == "string" then
			return "comp", c
		end
		cur = cur.Parent
	end
	return nil, nil
end

local HEAT: { { name: string, v: number } } = { { name = "Off", v = 0 }, { name = "Low", v = 0.3 }, { name = "Medium", v = 0.6 }, { name = "High", v = 0.9 } }

function KitchenController.Start()
	local camera = workspace.CurrentCamera
	local layer = UI.Layer
	local root = Make.frame(layer, UDim2.fromScale(1, 1), nil, Color3.new(0, 0, 0), 0)
	root.BackgroundTransparency = 1
	root.ZIndex = 20
	root.Visible = false

	-- ===== Instruction line =====
	local hintBox = Make.frame(root, UDim2.new(0.56, 0, 0, 74), UDim2.new(0.22, 0, 0, 120), T.bg, 14)
	hintBox.BackgroundTransparency = 0.1
	local hint = Make.text(hintBox, "", UDim2.new(1, -24, 1, 0), UDim2.fromOffset(12, 0), 30, T.text, T.bold)
	hint.TextXAlignment = Enum.TextXAlignment.Center

	-- ===== Side panel =====
	local panel = Make.frame(root, UDim2.fromOffset(400, 600), UDim2.new(1, -420, 0, 210), T.panel, 14)
	panel.BackgroundTransparency = 0.08
	local panelTitle = Make.text(panel, "", UDim2.new(1, -20, 0, 46), UDim2.fromOffset(14, 8), 32, T.gold, T.title)

	local heatRow = Make.frame(panel, UDim2.new(1, -20, 0, 100), UDim2.fromOffset(10, 58), T.bg, 10)
	Make.text(heatRow, "Heat", UDim2.new(1, -16, 0, 30), UDim2.fromOffset(10, 4), 24, T.dim)
	local heatBtns: { [string]: TextButton } = {}
	local rows = Make.list(panel, UDim2.new(1, -20, 0, 250), UDim2.fromOffset(10, 168), false, 8)
	local optGrid = Make.grid(panel, UDim2.new(1, -20, 0, 330), UDim2.fromOffset(10, 120), Vector2.new(180, 64))
	local btnRow = Make.new("Frame", { Parent = panel, Size = UDim2.new(1, -20, 0, 64), Position = UDim2.new(0, 10, 1, -138), BackgroundTransparency = 1 })
	Make.new("UIListLayout", { Parent = btnRow, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10) })

	-- ===== Bottom bar =====
	local bar = Make.frame(root, UDim2.new(1, -40, 0, 190), UDim2.new(0, 20, 1, -206), T.panel, 14)
	bar.BackgroundTransparency = 0.08
	local barList = Make.list(bar, UDim2.new(1, -16, 1, -12), UDim2.fromOffset(8, 6), true, 10)

	local refresh: () -> ()
	local leave: () -> ()

	local function stoveItems(id: string): { any }
		local out = {}
		for _, c in snap.comps do
			if c.loc == id then
				table.insert(out, c)
			end
		end
		return out
	end

	local function setKnob(id: string, val: number)
		dragging = { id = id, startY = 0, startVal = val, val = val, lastSend = 0, held = false }
		Net.Send("KitchenKnob", id, math.floor(val * 100 + 0.5) / 100)
		task.delay(0.8, function()
			local d = dragging
			if d and not d.held and d.val == val then
				dragging = nil
			end
		end)
		refresh()
	end

	local function taste(id: string)
		task.spawn(function()
			local text = Net.Invoke("KitchenTaste", id)
			if text then
				UI.Toast("Taste: " .. text, "info")
			end
		end)
	end

	local function panelButton(label: string, fn: () -> (), color: Color3?, w: number?)
		local b = Make.button(btnRow, label, UDim2.fromOffset(w or 180, 64), nil, fn, color)
		b.TextSize = 28
		return b
	end

	-- ===== Bottom bar cards =====
	local function header(text: string)
		local f = Make.new("Frame", { Parent = barList, Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1 })
		local t = Make.text(f, text, UDim2.fromScale(1, 1), nil, 26, T.gold, T.title)
		t.TextXAlignment = Enum.TextXAlignment.Center
	end
	local function card(title: string, sub: string, color: Color3, fn: () -> ())
		local b = Make.button(barList, "", UDim2.fromOffset(190, 150), nil, fn, color)
		Make.text(b, `<b>{title}</b>`, UDim2.new(1, -16, 0, 80), UDim2.fromOffset(10, 8), 26)
		Make.text(b, sub, UDim2.new(1, -16, 0, 50), UDim2.fromOffset(10, 92), 22, T.gold)
	end

	local function renderBar()
		Make.clear(barList)
		local pantry = State.Get("pantry") or {}
		local pinches = State.Get("pinches") or {}
		local f = focus
		local v = f and vesselById(f.id)

		local function ingredientCards()
			for _, s in pantry do
				local def = Ingredients.byId[s.id]
				if def and def.category ~= "Wood" and not (ctx == "stove" and def.category == "Carcass") then
					card(def.name, `x{s.n}  {Make.stars(s.q)}`, Color3.fromRGB(70, 95, 65), function()
						if ctx == "stove" and f then
							table.insert(addQueue, f.id)
						elseif ctx == "prep" then
							selectNext = true
						end
						Net.Send("KitchenTake", s.uid)
					end)
				end
			end
			for _, c in snap.comps do
				if c.loc == "Counter" and not (ctx == "stove" and c.butcher) then
					local sub = if c.cut ~= "Whole" then c.cut else "ready"
					card(c.name, sub, Color3.fromRGB(110, 85, 60), function()
						if ctx == "stove" and f then
							Net.Send("KitchenMove", c.id, f.id)
						elseif ctx == "prep" then
							selId = c.id
							refresh()
						elseif ctx == "serve" and not c.butcher then
							local i = table.find(tray, c.id)
							if i then
								table.remove(tray, i)
							elseif #tray < 6 then
								table.insert(tray, c.id)
							end
							refresh()
						end
					end)
				end
			end
		end

		if ctx == "serve" then
			header("On the counter")
			ingredientCards()
			return
		end
		header("Ingredients")
		ingredientCards()
		if ctx == "stove" and v then
			header("Extras")
			local function extra(def: any, sendName: string)
				local n = pinches[def.id]
				local free = def.liquid and def.pinchesPerUnit == nil
				if free or (n and n > 0) then
					card(def.name, if free then "unlimited" else `{n} left`, Color3.fromRGB(95, 75, 55), function()
						Net.Send(sendName, v.id, def.id)
					end)
				end
			end
			for _, def in Ingredients.list do
				if def.liquid and v.kind == "Pot" then
					extra(def, "KitchenFill")
				elseif def.fat and (v.kind == "Pan" or v.kind == "Pot") then
					extra(def, "KitchenFat")
				elseif def.pinchFlavor and not def.fat and not def.liquid then
					local n = pinches[def.id]
					if n and n > 0 then
						card(def.name, `{n} left · tap to add`, Color3.fromRGB(95, 75, 55), function()
							Net.Send("KitchenSeason", v.id, def.id)
						end)
					end
				end
			end
			if v.kind == "Smoker" then
				for _, s in pantry do
					local def = Ingredients.byId[s.id]
					if def and def.category == "Wood" then
						card(def.name, `x{s.n}`, Color3.fromRGB(95, 75, 55), function()
							Net.Send("KitchenWood", v.id, def.id)
						end)
					end
				end
			end
		end
	end

	-- ===== Side panel content =====
	local rowCards: { [string]: { frame: TextButton, text: TextLabel, set: (number) -> () } } = {}
	local function renderRows(items: { any }, onClick: (any) -> ())
		local present: { [string]: boolean } = {}
		for i, c in items do
			present[c.id] = true
			local rc = rowCards[c.id]
			if not rc then
				local fr = Make.button(rows, "", UDim2.new(1, -12, 0, 92), nil, function()
					local cur = compById(c.id)
					if cur then
						onClick(cur)
					end
				end, T.card)
				local tx = Make.text(fr, "", UDim2.new(1, -16, 0, 40), UDim2.fromOffset(10, 6), 26)
				local _, set = doneBar(fr, UDim2.fromOffset(10, 58))
				rc = { frame = fr, text = tx, set = set }
				rowCards[c.id] = rc
			end
			local row = rc :: any
			row.frame.LayoutOrder = i
			local cut = if c.cut ~= "Whole" then " (" .. c.cut:lower() .. ")" else ""
			row.text.Text = `<b>{c.name}</b>{cut}  <font color="{hex(STAGE_COLOR[c.stage] or T.text)}">{c.stage}</font>`
			row.set(c.pos)
		end
		for id, rc in rowCards do
			if not present[id] then
				rc.frame:Destroy()
				rowCards[id] = nil
			end
		end
	end

	local function clearRows()
		for id, rc in rowCards do
			rc.frame:Destroy()
			rowCards[id] = nil
		end
	end

	local function renderPanel()
		Make.clear(btnRow)
		local f = focus
		heatRow.Visible = ctx == "stove"
		rows.Visible = ctx ~= "prep"
		optGrid.Visible = ctx == "prep"
		if ctx == "stove" and f then
			local v = vesselById(f.id)
			panelTitle.Text = v and v.name or "Stove"
			local knob = if dragging then dragging.val else (v and v.knob or 0)
			for _, h in HEAT do
				local b = heatBtns[h.name]
				if b then
					b.BackgroundColor3 = if math.abs(knob - h.v) < 0.16 then Color3.fromRGB(220, 110, 40) else T.buttonAlt
				end
			end
			renderRows(stoveItems(f.id), function(c)
				Net.Send("KitchenMove", c.id, "Counter") -- take it out
			end)
			panelButton("Taste", function()
				taste(f.id)
			end, T.buttonAlt, 120)
			panelButton("Serve", function()
				Net.Send("KitchenPlate", { f.id })
			end, Color3.fromRGB(70, 140, 70), 130)
		elseif ctx == "serve" then
			panelTitle.Text = "On the plate"
			local items = {}
			local keep = {}
			for _, id in tray do
				local c = compById(id)
				if c and c.loc == "Counter" then
					table.insert(items, c)
					table.insert(keep, id)
				end
			end
			tray = keep
			renderRows(items, function(c)
				local i = table.find(tray, c.id)
				if i then
					table.remove(tray, i)
				end
				refresh()
			end)
			panelButton("Serve", function()
				if #tray > 0 then
					Net.Send("KitchenPlate", table.clone(tray))
					tray = {}
					refresh()
				end
			end, Color3.fromRGB(70, 140, 70), 130)
			panelButton("Clear", function()
				tray = {}
				refresh()
			end, T.buttonAlt, 120)
		else
			clearRows()
			panelTitle.Text = "Prepare"
			Make.clear(optGrid)
			local c = selId and compById(selId)
			if selId and not c then
				selId = nil
			end
			if c and c.loc == "Counter" then
				local function opt(label: string, fn: () -> (), color: Color3?)
					Make.button(optGrid, label, UDim2.new(), nil, fn, color)
				end
				local t = Make.text(optGrid, `<b>{c.name}</b>`, UDim2.new(1, -8, 0, 40), nil, 28)
				t.LayoutOrder = -1
				if c.butcher then
					opt("Butcher", function()
						Net.Send("KitchenButcher", c.id)
					end, Color3.fromRGB(170, 80, 60))
				elseif c.cut == "Whole" then
					local styles = { "Slice", "Dice", "Mince", "Chunk" }
					if c.category == "Fish" then
						table.insert(styles, "Fillet")
					end
					for _, st in styles do
						opt(st, function()
							Net.Send("KitchenCutStart", c.id, st)
						end)
					end
					if (c.category == "Herb" or c.category == "Allium") and not c.ground then
						opt("Grind", function()
							Net.Send("KitchenGrind", c.id)
						end)
					end
				end
				opt("Done", function()
					selId = nil
					refresh()
				end, T.buttonAlt)
			end
		end
	end

	local function renderHint()
		local f = focus
		local text = ""
		if ctx == "stove" and f then
			local v = vesselById(f.id)
			local items = stoveItems(f.id)
			local burning = false
			for _, c in items do
				burning = burning or c.stage == "Burnt"
			end
			if #items == 0 then
				text = "Click an ingredient in the bottom bar to put it in the " .. (if v and v.kind == "Pot" then "pot" else "pan")
			elseif burning then
				text = "It's burning! Click the food to take it out"
			elseif v and v.knob < 0.05 then
				text = "Now press Low, Medium or High to start cooking"
			else
				text = "Watch the colour bar. Click the food to take it out, or press Serve"
			end
		elseif ctx == "prep" then
			text = if selId then "Choose how to prepare it (right)" else "Click an ingredient in the bottom bar"
		else
			text = "Click dishes in the bottom bar to put them on the plate, then press Serve"
		end
		hint.Text = text
	end

	refresh = function()
		if not active then
			return
		end
		renderBar()
		renderPanel()
		renderHint()
	end

	-- ===== Camera focus =====
	local dialBase: CFrame? = nil
	local savedFov = 70
	local function setControls(on: boolean)
		pcall(function()
			local controls = (require :: any)(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
			if on then
				controls:Enable()
			else
				controls:Disable()
			end
		end)
	end
	local function hideCharacter(hide: boolean)
		local ch = player.Character
		if ch then
			for _, d in ch:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = if hide then 1 else 0
				end
			end
		end
	end

	local function enter(part: BasePart?)
		active = true
		root.Visible = true
		focus = nil
		selId = nil
		tray = {}
		addQueue = {}
		selectNext = false
		clearRows()
		if part then
			local id = part:GetAttribute("Station")
			local sid = if type(id) == "string" then id else ""
			focus = { id = sid, part = part }
			ctx = if vesselById(sid) then "stove" elseif sid == "Pass" then "serve" else "prep"
			camera.CameraType = Enum.CameraType.Scriptable
			-- First-person: the camera sits at eye height just in front of the station, looking down at it.
			local top = part.Size.Y / 2
			local target = CFrame.lookAt((part.CFrame * CFrame.new(0, top + 3.4, -5)).Position, (part.CFrame * CFrame.new(0, top - 0.2, 0.2)).Position)
			savedFov = camera.FieldOfView
			TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = target, FieldOfView = 62 }):Play()
			local dial = part:FindFirstChild("Dial") :: BasePart?
			dialBase = if dial then dial.CFrame else nil
			setControls(false)
			hideCharacter(true)
			ProximityPromptService.Enabled = false
		end
		refresh()
	end

	leave = function()
		if not active then
			return
		end
		active = false
		root.Visible = false
		dragging = nil
		local f = focus
		if f then
			local dial = f.part:FindFirstChild("Dial") :: BasePart?
			if dial and dialBase then
				dial.CFrame = dialBase
				local notch = dial:FindFirstChild("Notch") :: BasePart?
				if notch then
					notch.CFrame = dialBase * CFrame.new(0.3, 0.6, 0)
				end
			end
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = savedFov
			setControls(true)
			hideCharacter(false)
			ProximityPromptService.Enabled = true
		end
		focus = nil
		Net.Send("KitchenClose")
	end

	local leaveBtn = Make.button(panel, "Leave  (X)", UDim2.new(1, -20, 0, 60), UDim2.new(0, 10, 1, -68), function()
		leave()
	end, T.buttonAlt)
	leaveBtn.TextSize = 28

	-- Heat buttons (built once)
	for i, h in HEAT do
		local b = Make.button(heatRow, h.name, UDim2.new(0.25, -8, 0, 56), UDim2.new((i - 1) * 0.25, 6, 0, 36), function()
			local f = focus
			if f then
				setKnob(f.id, h.v)
			end
		end, T.buttonAlt)
		b.TextSize = 24
		heatBtns[h.name] = b
	end

	-- ===== Input: click food to take it out, drag the dial =====
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	local function pick(): (string?, string?)
		local f = focus
		if not f then
			return nil, nil
		end
		local m = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(m.X, m.Y)
		rayParams.FilterDescendantsInstances = { player.Character :: Instance }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 120, rayParams)
		if not hit or not hit.Instance:IsDescendantOf(f.part) then
			return nil, nil
		end
		return resolve(hit.Instance)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if not active then
			return
		end
		if input.KeyCode == Enum.KeyCode.X then
			leave()
			return
		end
		if processed or ctx ~= "stove" then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local kind, id = pick()
			if kind == "dial" and id then
				local v = vesselById(id)
				local start = if v then v.knob else 0
				dragging = { id = id, startY = input.Position.Y, startVal = start, val = start, lastSend = 0, held = true }
			elseif kind == "comp" and id then
				local c = compById(id)
				if c and c.loc ~= "Counter" then
					Net.Send("KitchenMove", c.id, "Counter")
				end
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		local d = dragging
		if d and d.held and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			d.val = math.clamp(d.startVal + (d.startY - input.Position.Y) / 220, 0, 1)
			if os.clock() - d.lastSend > 0.12 then
				d.lastSend = os.clock()
				Net.Send("KitchenKnob", d.id, math.floor(d.val * 100 + 0.5) / 100)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local d = dragging
		if d and d.held and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			d.held = false
			Net.Send("KitchenKnob", d.id, math.floor(d.val * 100 + 0.5) / 100)
			task.delay(0.8, function()
				if dragging == d then
					dragging = nil
				end
			end)
		end
	end)

	-- Turn the dial prop to match the heat.
	RunService.RenderStepped:Connect(function()
		local f = focus
		if active and f then
			hideCharacter(true) -- accessories can reappear; keep the avatar out of the first-person view
		end
		if not active or not f or ctx ~= "stove" then
			return
		end
		local v = vesselById(f.id)
		local dial = f.part:FindFirstChild("Dial") :: BasePart?
		if dial and dialBase and v then
			local knob = if dragging then dragging.val else v.knob
			local cf = dialBase * CFrame.Angles(math.rad(-135 + 270 * knob), 0, 0)
			dial.CFrame = cf
			local notch = dial:FindFirstChild("Notch") :: BasePart?
			if notch then
				notch.CFrame = cf * CFrame.new(0.3, 0.6, 0)
			end
		end
	end)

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
	local lastKey = ""
	Net.Listen("KitchenState", function(s: any)
		snap = s
		-- New counter items: a stove click waits to drop its ingredient in; a prep click selects it.
		for _, c in s.comps do
			if c.loc == "Counter" and not known[c.id] then
				if #addQueue > 0 then
					local stove = table.remove(addQueue, 1) :: string
					if not c.butcher then
						Net.Send("KitchenMove", c.id, stove)
					end
				elseif selectNext then
					selectNext = false
					selId = c.id
				end
			end
		end
		known = {}
		for _, c in s.comps do
			known[c.id] = true
		end
		if active then
			-- Rebuild the bottom bar only when what it shows changes (clicks need stable buttons).
			local key = ctx
			for _, c in s.comps do
				if c.loc == "Counter" then
					key ..= c.id .. c.cut .. ";"
				end
			end
			if key ~= lastKey then
				lastKey = key
				refresh()
			else
				renderPanel()
				renderHint()
			end
		end
		if not s.cut and cut.active and os.clock() - cut.t0 > 1 then
			cut.active = false
			cutting.Visible = false
		end
	end)
	State.On("pantry", function()
		refresh()
	end)
	State.On("pinches", function()
		refresh()
	end)
	Net.Listen("KitchenOpen", function(open: boolean, part: BasePart?)
		if open then
			if active then
				leave()
			end
			enter(part)
		end
	end)
end

return KitchenController
