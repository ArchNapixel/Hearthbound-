--!strict
-- Overview Map (M key, HUD button, or the tavern's Scrying Table). A top-down Thornwood Vale built
-- from WorldLayout.Vale: zone tints, roads, river, bridge, lake and the arrival arch, with fog of war
-- over map cells your parties haven't scouted (profile.scouted). Your adventurers are drawn with HP
-- bars; monsters and Lost Packs show only within their Perception (the server filters them).
-- Tap the map to set a waypoint; tap a scouted gathering spot to send the nearest free adventurer.
-- The side panel holds focus, stance, retreat, recall, the Return Scroll, and the live loot panel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.Net)
local Cook = require(ReplicatedStorage.Shared.Cooking.Cook)
local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout)
local Zones = require(ReplicatedStorage.Shared.Data.Zones)
local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Monsters = require(ReplicatedStorage.Shared.Data.Monsters)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.StateController)
local Field = require(script.Parent.FieldController)

local T = Make.Theme
local V = Layout.Vale
local MIN_X, MIN_Z = V.origin.X - V.size.X / 2, V.origin.Z - V.size.Y / 2
local CELL = V.mapCell
local NODE_TAP_PX = 16
local KIND_COLOR: { [string]: Color3 } = {
	Forage = Color3.fromRGB(120, 210, 100),
	Hunt = Color3.fromRGB(200, 150, 90),
	Fish = Color3.fromRGB(110, 180, 240),
	Chop = Color3.fromRGB(160, 110, 70),
}
local FOCUS = { { "Forage", "Forage" }, { "Hunt", "Hunt" }, { "Fish", "Fish" }, { "Chop", "Chop wood" } }
local STANCE = {
	{ "Aggressive", "Aggressive", "Hunts monsters it sees." },
	{ "Defensive", "Defensive", "Fights back and protects allies." },
	{ "Evasive", "Evasive", "Runs from anything that attacks." },
}

local MapController = {}

local function fx(x: number): number
	return (x - MIN_X) / V.size.X
end
local function fz(z: number): number
	return (z - MIN_Z) / V.size.Y
end

-- A frame centred on world (x, z) with a world-space size (studs).
local function block(parent: Instance, x: number, z: number, w: number, h: number, color: Color3, round: boolean?): Frame
	local f = Make.new("Frame", {
		Parent = parent,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(fx(x), fz(z)),
		Size = UDim2.fromScale(w / V.size.X, h / V.size.Y),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	})
	if round then
		Make.new("UICorner", { Parent = f, CornerRadius = UDim.new(0.5, 0) })
	end
	return f
end

-- A fixed-pixel marker (pawns, monsters, packs, waypoint).
local function marker(parent: Instance, px: number, color: Color3): Frame
	local f = Make.new("Frame", {
		Parent = parent,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(px, px),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	})
	Make.new("UICorner", { Parent = f, CornerRadius = UDim.new(0.5, 0) })
	Make.new("UIStroke", { Parent = f, Color = Color3.new(0, 0, 0), Thickness = 2 })
	return f
end

local function layer(parent: Instance, z: number): Frame
	return Make.new("Frame", { Parent = parent, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z })
end

function MapController.Start()
	local live: any = false
	local _, body = UI.Window("Overview Map · Thornwood Vale", Vector2.new(1820, 1000))
	local window = body.Parent :: Frame

	-- ===================== Map =====================
	local holder = Make.new("Frame", { Parent = body, Size = UDim2.new(0.56, 0, 1, 0), BackgroundTransparency = 1 })
	local map: Frame = Make.new("Frame", {
		Parent = holder,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = V.groundColor,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true,
	})
	Make.new("UIAspectRatioConstraint", { Parent = map, AspectRatio = V.size.X / V.size.Y })
	Make.new("UIStroke", { Parent = map, Color = T.cardHi, Thickness = 3 })

	local ground = layer(map, 1)
	for id, z in V.zones :: { [string]: any } do
		block(ground, z.center.X, z.center.Z, z.size.X, z.size.Y, V.groundColor:Lerp(z.tint, 0.55))
		local zd = Zones.byId[id]
		local name = Make.text(ground, if zd then zd.name else id, UDim2.fromScale(0.3, 0.04), UDim2.fromScale(fx(z.center.X), fz(z.center.Z)), 18, T.text, T.bold)
		name.AnchorPoint = Vector2.new(0.5, 0.5)
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextStrokeTransparency = 0.4
		name.ZIndex = 3
	end
	for _, r in V.roads do
		local d = r.b - r.a
		local mid = (r.a + r.b) / 2
		local f = block(ground, mid.X, mid.Z, r.w, d.Magnitude + r.w, Color3.fromRGB(150, 120, 80))
		f.Rotation = math.deg(math.atan2(-d.X, d.Z))
	end
	local rv = V.river
	block(ground, rv.x, (rv.zFrom + rv.zTo) / 2, rv.width, rv.zTo - rv.zFrom, Color3.fromRGB(70, 130, 190))
	block(ground, V.bridge.X, V.bridge.Z, rv.width + 20, 20, Color3.fromRGB(120, 85, 55))
	block(ground, V.lake.center.X, V.lake.center.Z, V.lake.radius * 2, V.lake.radius * 2, Color3.fromRGB(40, 60, 90), true)
	local arena = block(ground, V.bossArena.center.X, V.bossArena.center.Z, V.bossArena.radius * 2, V.bossArena.radius * 2, Color3.fromRGB(90, 80, 70), true)
	arena.BackgroundTransparency = 0.4
	local arch = block(ground, V.arrival.X, V.arrival.Z, 40, 40, T.gold, true)
	Make.new("UIStroke", { Parent = arch, Color = Color3.new(0, 0, 0), Thickness = 2 })
	local archL = Make.text(ground, "Arch", UDim2.fromOffset(80, 24), UDim2.new(fx(V.arrival.X), 14, fz(V.arrival.Z), -12), 16, T.gold, T.bold)
	archL.TextStrokeTransparency = 0.3

	-- Fog of war: one cell per map cell, hidden once scouted.
	local fogLayer = layer(map, 2)
	local fog: { [string]: Frame } = {}
	for ix = 0, math.ceil(V.size.X / CELL) - 1 do
		for iz = 0, math.ceil(V.size.Y / CELL) - 1 do
			local f = Make.new("Frame", {
				Parent = fogLayer,
				Position = UDim2.fromScale(ix * CELL / V.size.X, iz * CELL / V.size.Y),
				Size = UDim2.fromScale(CELL / V.size.X + 0.001, CELL / V.size.Y + 0.001),
				BackgroundColor3 = Color3.fromRGB(14, 12, 18),
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
			})
			fog[`c{ix}_{iz}`] = f
		end
	end

	-- Gathering nodes (shown once scouted).
	local nodeLayer = layer(map, 3)
	local nodeDots: { [string]: { dot: Frame, x: number, z: number } } = {}
	local function refreshFog()
		local scouted = State.Get("scouted") or {}
		for key, f in fog do
			f.Visible = not scouted[key]
		end
		for id, n in nodeDots do
			n.dot.Visible = scouted[id] == true
		end
	end
	State.On("valeNodes", function(list: any)
		Make.clear(nodeLayer)
		table.clear(nodeDots)
		for _, n in list do
			local dot = marker(nodeLayer, 10, KIND_COLOR[n.kind] or T.dim)
			dot.Position = UDim2.fromScale(fx(n.x), fz(n.z))
			nodeDots[n.id] = { dot = dot, x = n.x, z = n.z }
		end
		refreshFog()
	end)
	State.On("scouted", refreshFog)

	-- Dynamic markers: packs, monsters, your adventurers, waypoint.
	local dyn = layer(map, 4)
	local waypoint = marker(dyn, 18, Color3.fromRGB(255, 255, 255))
	waypoint.Visible = false
	local packMarks: { Frame } = {}
	local monsterMarks: { [string]: { f: Frame, set: (number, Color3?) -> () } } = {}
	local pawnMarks: { [string]: { f: Frame, set: (number, Color3?) -> () } } = {}

	local function hpColor(frac: number): Color3
		return if frac > 0.5 then T.good elseif frac > 0.25 then T.gold else T.bad
	end

	local function withBar(size: number, color: Color3, letter: string?): { f: Frame, set: (number, Color3?) -> () }
		local f = marker(dyn, size, color)
		if letter then
			local l = Make.text(f, letter, UDim2.fromScale(1, 1), nil, size - 6, Color3.new(0, 0, 0), T.bold)
			l.TextXAlignment = Enum.TextXAlignment.Center
		end
		local set = Make.bar(f, UDim2.new(1.6, 0, 0, 6), UDim2.new(-0.3, 0, 1, 4), T.good)
		return { f = f, set = set }
	end

	-- ===================== Side panel =====================
	local side = Make.new("Frame", { Parent = body, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.43, 0, 1, 0), BackgroundTransparency = 1 })
	local cmd = Make.frame(side, UDim2.new(1, 0, 0, 268), nil, T.panel, 10)
	Make.text(cmd, "<b>Focus</b>", UDim2.fromOffset(120, 30), UDim2.fromOffset(12, 8), 20, T.gold)
	local focusBtns: { [string]: TextButton } = {}
	for i, f in FOCUS do
		local b = Make.button(cmd, f[2], UDim2.new(0.25, -10, 0, 52), UDim2.new((i - 1) * 0.25, 6, 0, 38), function()
			Net.Send("MapCommand", "focus", f[1])
		end, T.buttonAlt)
		b.TextSize = 20
		focusBtns[f[1]] = b
	end
	Make.text(cmd, "<b>Stance</b>", UDim2.fromOffset(120, 30), UDim2.fromOffset(12, 96), 20, T.gold)
	local stanceBtns: { [string]: TextButton } = {}
	for i, s in STANCE do
		local b = Make.button(cmd, `{s[2]}\n<font size="14">{s[3]}</font>`, UDim2.new(1 / 3, -10, 0, 62), UDim2.new((i - 1) / 3, 6, 0, 126), function()
			Net.Send("MapCommand", "stance", s[1])
		end, T.buttonAlt)
		b.RichText = true
		b.TextSize = 20
		stanceBtns[s[1]] = b
	end
	Make.button(cmd, "Retreat", UDim2.new(1 / 3, -10, 0, 58), UDim2.new(0, 6, 0, 198), function()
		Net.Send("MapCommand", "retreat")
	end, Color3.fromRGB(150, 120, 60))
	Make.button(cmd, "Recall", UDim2.new(1 / 3, -10, 0, 58), UDim2.new(1 / 3, 6, 0, 198), function()
		Net.Send("MapCommand", "recall")
	end, T.bad)
	local scrollBtn = Make.button(cmd, "Return Scroll (0)", UDim2.new(1 / 3, -10, 0, 58), UDim2.new(2 / 3, 6, 0, 198), function()
		Net.Send("UseReturnScroll")
	end, Color3.fromRGB(90, 90, 160))
	scrollBtn.TextSize = 20

	local info = Make.list(side, UDim2.new(1, 0, 1, -278), UDim2.fromOffset(0, 278), false, 8)

	local function section(title: string, h: number): Frame
		local f = Make.frame(info, UDim2.new(1, -14, 0, h), nil, T.panel, 10)
		Make.text(f, `<b>{title}</b>`, UDim2.new(1, -20, 0, 30), UDim2.fromOffset(12, 6), 22, T.gold)
		return f
	end

	local function renderInfo()
		local pos = info.CanvasPosition
		Make.clear(info)
		local s = live
		local scrolls = (State.Get("consumables") or {}).return_scroll or 0
		scrollBtn.Text = if s and s.scrollLeft then `Reading... {s.scrollLeft}s` else `Return Scroll ({if s then s.scrolls else scrolls})`
		for id, b in focusBtns do
			b.BackgroundColor3 = if s and s.focus == id then T.button else T.buttonAlt
		end
		for id, b in stanceBtns do
			b.BackgroundColor3 = if s and s.stance == id then T.button else T.buttonAlt
		end
		if not s then
			Make.text(info, "No party is out. Dispatch one from the Waygate (north of the square).\n\nTap the map to set a waypoint, or tap a scouted gathering spot to send someone to it.", UDim2.new(1, -14, 0, 160), nil, 22, T.dim)
			return
		end
		local head = section(string.format("%s · out %d:%02d%s", s.zone, s.elapsed // 60, s.elapsed % 60, if s.returning then " · returning" else ""), 96)
		Make.text(head, `Bag {s.weight}/{s.capacity} kg · rations {s.rations}`, UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 38), 20)
		local setW = Make.bar(head, UDim2.new(1, -24, 0, 12), UDim2.fromOffset(12, 70), T.gold)
		setW(s.weight / math.max(1, s.capacity), if s.weight >= s.capacity then T.bad else T.gold)

		local mem = section("Adventurers", 44 + #s.members * 46)
		for i, m in s.members do
			local y = 4 + i * 46
			local st = if m.state == "Downed" then `<font color="#e65f50">Downed ({m.bleed}s)</font>` elseif m.state == "KO" then `<font color="#e65f50">Knocked out</font>` else m.state
			Make.text(mem, `{m.name} · {st}`, UDim2.new(0.6, 0, 0, 26), UDim2.fromOffset(12, y), 19)
			local setH = Make.bar(mem, UDim2.new(0.36, -12, 0, 12), UDim2.new(0.62, 0, 0, y + 7), T.good)
			local frac = m.hp / math.max(1, m.maxHp)
			setH(frac, hpColor(frac))
			Make.text(mem, `{m.hp}/{m.maxHp}`, UDim2.new(0.36, -12, 0, 16), UDim2.new(0.62, 0, 0, y + 20), 14, T.dim)
		end

		local now = workspace:GetServerTimeNow()
		local loot = section("Carried", 44 + math.max(1, #s.bag) * 40)
		for i, it in s.bag do
			local def = Ingredients.byId[it.id]
			local y = 2 + i * 40
			Make.text(loot, `{it.n}x {it.name} <font color="#ffcd5a">{Make.stars(it.q)}</font>`, UDim2.new(0.62, 0, 0, 26), UDim2.fromOffset(12, y), 19)
			local fresh = if def then Cook.freshness(def.halfLifeHours, it.t, now, 1) else 1
			local setF = Make.bar(loot, UDim2.new(0.3, -12, 0, 10), UDim2.new(0.66, 0, 0, y + 8), T.good)
			setF(fresh, if fresh > 0.6 then T.good elseif fresh > 0.3 then T.gold else T.bad)
		end
		if #s.bag == 0 then
			Make.text(loot, "Nothing yet.", UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 40), 19, T.dim)
		end
		local mats = {}
		for id, n in s.materials or {} do
			table.insert(mats, `{n}x {Monsters.materials[id] or id}`)
		end
		if #mats > 0 then
			local mt = section("Materials", 80)
			Make.text(mt, table.concat(mats, " · "), UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 36), 19)
		end
		local lg = section("Log", 44 + #s.log * 24)
		for i, line in s.log do
			Make.text(lg, line, UDim2.new(1, -24, 0, 22), UDim2.fromOffset(12, 14 + i * 24), 16, T.dim)
		end
		info.CanvasPosition = pos
	end

	-- ===================== Live markers =====================
	local function renderMarkers()
		local s = live
		local keepP: { [string]: boolean } = {}
		local keepM: { [string]: boolean } = {}
		if s then
			for _, m in s.members do
				local p = Field.Position(m.id)
				if p and m.state ~= "KO" then
					keepP[m.id] = true
					local mk = pawnMarks[m.id]
					if not mk then
						local class = Classes.byId[m.class]
						local c = if class then Color3.fromRGB(class.color[1], class.color[2], class.color[3]) else T.text
						mk = withBar(22, c, string.sub(m.name, 1, 1))
						pawnMarks[m.id] = mk
					end
					mk.f.Position = UDim2.fromScale(fx(p.X), fz(p.Z))
					local d = Field.Info(m.id)
					local frac = if d then d.hp / math.max(1, d.mh) else 1
					mk.set(frac, hpColor(frac))
				end
			end
			for _, id in s.seen do
				local p = Field.Position(id)
				local d = Field.Info(id)
				if p and d then
					keepM[id] = true
					local mk = monsterMarks[id]
					if not mk then
						mk = withBar(14, Color3.fromRGB(220, 60, 50))
						monsterMarks[id] = mk
					end
					mk.f.Position = UDim2.fromScale(fx(p.X), fz(p.Z))
					mk.set(d.hp / math.max(1, d.mh), T.bad)
				end
			end
		end
		for id, mk in pawnMarks do
			if not keepP[id] then
				mk.f:Destroy()
				pawnMarks[id] = nil
			end
		end
		for id, mk in monsterMarks do
			if not keepM[id] then
				mk.f:Destroy()
				monsterMarks[id] = nil
			end
		end
	end

	local function renderPacks()
		for _, f in packMarks do
			f:Destroy()
		end
		table.clear(packMarks)
		local s = live
		local a = s and s.anchor
		waypoint.Visible = a ~= nil
		if a then
			waypoint.Position = UDim2.fromScale(fx(a.x), fz(a.z))
		end
		for _, pk in (if s then s.packs else {}) :: { any } do
			local f = marker(dyn, 16, Color3.fromRGB(150, 105, 60))
			f.Position = UDim2.fromScale(fx(pk.x), fz(pk.z))
			table.insert(packMarks, f)
		end
	end

	-- Tap: a scouted gathering spot under the finger -> gather; anywhere else -> waypoint.
	map.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
			return
		end
		local rel = Vector2.new(input.Position.X, input.Position.Y) - map.AbsolutePosition
		local size = map.AbsoluteSize
		if rel.X < 0 or rel.Y < 0 or rel.X > size.X or rel.Y > size.Y then
			return
		end
		if not live then
			UI.Toast("No party is out. Dispatch one from the Waygate.", "info")
			return
		end
		local bestId, bestD = nil, NODE_TAP_PX
		for id, n in nodeDots do
			if n.dot.Visible then
				local d = (Vector2.new(fx(n.x) * size.X, fz(n.z) * size.Y) - rel).Magnitude
				if d < bestD then
					bestId, bestD = id, d
				end
			end
		end
		if bestId then
			Net.Send("MapCommand", "gather", bestId)
		else
			local x, z = MIN_X + rel.X / size.X * V.size.X, MIN_Z + rel.Y / size.Y * V.size.Y
			waypoint.Visible = true
			waypoint.Position = UDim2.fromScale(fx(x), fz(z))
			Net.Send("MapCommand", "move", nil, x, z)
		end
	end)

	Net.Listen("ExpeditionState", function(s: any)
		live = s
		if UI.Current() == "Map" then
			renderInfo()
			renderPacks()
		end
	end)
	State.On("consumables", function()
		if UI.Current() == "Map" then
			renderInfo()
		end
	end)
	RunService.RenderStepped:Connect(function()
		if UI.Current() == "Map" then
			renderMarkers()
		end
	end)
	UI.Register("Map", {
		frame = window,
		onOpen = function()
			refreshFog()
			renderInfo()
			renderPacks()
			renderMarkers()
		end,
	})
	UI.HudButton("Map (M)", 3, function()
		UI.Toggle("Map")
	end, Enum.KeyCode.M)
end

return MapController
