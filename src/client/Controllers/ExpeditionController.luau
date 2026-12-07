--!strict
-- Waygate "Expedition" panel: choose zone, focus and rations, then dispatch; while a party is out
-- it shows live member states, the bag, carry weight and a log, with a Recall button.
-- A small HUD line shows the party status anywhere. Commands and the loot panel live on the
-- Overview Map (MapController, M key).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Zones = require(ReplicatedStorage.Shared.Data.Zones)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.StateController)

local T = Make.Theme
local FOCUS = {
	{ id = "Forage", label = "Forage" },
	{ id = "Hunt", label = "Hunt" },
	{ id = "Fish", label = "Fish" },
	{ id = "Chop", label = "Chop wood" },
	{ id = "Lair", label = "Hunt a boss" },
}

local ExpeditionController = {}

function ExpeditionController.Start()
	local live: any = false
	local zone = "MeadowEdge"
	local focus = "Forage"
	local rations: { string } = {}

	local _, body = UI.Window("Waygate · Expeditions", Vector2.new(1600, 960))
	local window = body.Parent :: Frame
	local content = Make.list(body, UDim2.fromScale(1, 1), nil, false, 10)

	-- HUD status line
	local hud = Make.frame(UI.Layer, UDim2.fromOffset(520, 56), UDim2.fromOffset(20, 190), T.bg, 10)
	hud.BackgroundTransparency = 0.25
	hud.Visible = false
	local hudText = Make.text(hud, "", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(12, 0), 20)

	local function row(h: number): Frame
		local f = Make.frame(content, UDim2.new(1, -16, 0, h), nil, T.panel, 10)
		return f
	end

	local render: () -> ()

	local function renderPlan()
		local roster = State.Get("roster") or {}
		local party = State.Get("party") or {}
		local members = row(150)
		Make.text(members, "<b>Party</b> (set members in the Party panel, P)", UDim2.new(1, -24, 0, 32), UDim2.fromOffset(12, 6), 24, T.gold)
		local names = {}
		local now = workspace:GetServerTimeNow()
		for _, id in party do
			for _, a in roster do
				if a.id == id then
					local hurt = if a.injuredUntil > now then `  <font color="#e65f50">injured {math.ceil((a.injuredUntil - now) / 60)} min - bench or treat in the Party panel</font>` else ""
					table.insert(names, `{a.name} (Lv {a.level} {a.class}, stamina {math.floor(a.stamina)}){hurt}`)
				end
			end
		end
		Make.text(members, if #names > 0 then table.concat(names, "\n") else "Nobody yet - hire adventurers at the Guild Hall.", UDim2.new(1, -24, 0, 100), UDim2.fromOffset(12, 42), 20)

		local zr = row(150)
		Make.text(zr, "<b>Destination</b>", UDim2.new(1, -24, 0, 32), UDim2.fromOffset(12, 6), 24, T.gold)
		for i, z in Zones.list do
			local label = `{z.name}\nT{z.tier} · Lv {z.levels[1]}-{z.levels[2]}` .. (if z.safe then " · safe" else "")
			if not z.dispatchable then
				label = `{z.name}\nTier {z.tier} - coming later`
			end
			local b = Make.button(zr, label, UDim2.fromOffset(330, 90), UDim2.fromOffset(12 + (i - 1) * 342, 46), function()
				if z.dispatchable then
					zone = z.id
					render()
				end
			end, if zone == z.id then T.button elseif z.dispatchable then T.buttonAlt else Color3.fromRGB(60, 50, 45))
			b.TextSize = 20
		end

		local fr = row(130)
		Make.text(fr, "<b>Focus</b>  (what they look for first; they gather anything else when it runs out)", UDim2.new(1, -24, 0, 32), UDim2.fromOffset(12, 6), 22, T.gold)
		for i, f in FOCUS do
			Make.button(fr, f.label, UDim2.fromOffset(200, 64), UDim2.fromOffset(12 + (i - 1) * 212, 50), function()
				focus = f.id
				render()
			end, if focus == f.id then T.button else T.buttonAlt)
		end

		local dishes = State.Get("dishes") or {}
		local rr = row(110 + math.max(1, #dishes) * 46)
		Make.text(rr, `<b>Rations</b> ({#rations}/8). Hungry adventurers eat the best-graded dish: higher grades give bigger gather-speed and morale boosts. Uneaten rations come back.`, UDim2.new(1, -24, 0, 60), UDim2.fromOffset(12, 6), 20, T.gold)
		-- Drop selections for dishes that no longer exist.
		local valid = {}
		for _, uid in rations do
			for _, d in dishes do
				if d.uid == uid then
					table.insert(valid, uid)
				end
			end
		end
		rations = valid
		for i, d in dishes do
			local picked = table.find(rations, d.uid) ~= nil
			local b = Make.button(rr, `{if picked then "✓ " else ""}{d.name} [{d.grade}]`, UDim2.fromOffset(520, 40), UDim2.fromOffset(12 + ((i - 1) % 2) * 540, 70 + ((i - 1) // 2) * 46), function()
				local idx = table.find(rations, d.uid)
				if idx then
					table.remove(rations, idx)
				elseif #rations < 8 then
					table.insert(rations, d.uid)
				end
				render()
			end, if picked then Color3.fromRGB(70, 140, 70) else T.buttonAlt)
			b.TextSize = 18
		end
		if #dishes == 0 then
			Make.text(rr, "No cooked dishes. Rations are optional, but hungry adventurers lose morale.", UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 70), 20, T.dim)
		end

		local go = row(100)
		Make.button(go, "Dispatch!", UDim2.fromOffset(320, 76), UDim2.fromOffset(12, 12), function()
			Net.Send("Dispatch", zone, focus, table.clone(rations))
			rations = {}
		end, Color3.fromRGB(70, 140, 70))
		Make.text(go, "Tip: use \"Enter Thornwood Vale\" on the Waygate to walk in and watch them.", UDim2.new(1, -360, 1, 0), UDim2.fromOffset(350, 0), 20, T.dim)
	end

	local function renderLive()
		local s = live
		local head = row(130)
		Make.text(head, string.format("<b>%s</b> · focus %s · out %d:%02d%s", s.zone, s.focus, s.elapsed // 60, s.elapsed % 60, if s.returning then " · <font color=\"#ffcd5a\">returning</font>" else ""), UDim2.new(1, -260, 0, 36), UDim2.fromOffset(12, 8), 26, T.gold)
		Make.text(head, `Bag {s.weight}/{s.capacity} kg · rations left {s.rations}`, UDim2.new(1, -260, 0, 30), UDim2.fromOffset(12, 50), 22)
		local set = Make.bar(head, UDim2.new(1, -280, 0, 14), UDim2.fromOffset(12, 92), T.gold)
		set(s.weight / math.max(1, s.capacity))
		if not s.returning then
			Make.button(head, "Recall", UDim2.fromOffset(220, 70), UDim2.new(1, -236, 0, 30), function()
				Net.Send("Recall")
			end, T.bad)
		end
		local mem = row(50 + #s.members * 44)
		Make.text(mem, "<b>Members</b>", UDim2.new(1, -24, 0, 32), UDim2.fromOffset(12, 6), 22, T.gold)
		for i, m in s.members do
			local buff = if m.buff > 1 then string.format("  · fed x%.2f", m.buff) else ""
			Make.text(mem, `{m.name} (Lv {m.level} {m.class}) - <b>{m.state}</b>  · HP {m.hp}/{m.maxHp} · stamina {m.stamina} · hunger {m.hunger} · morale {m.morale}{buff}`, UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 6 + i * 44), 20)
		end
		local bag = row(50 + math.max(1, math.ceil(#s.bag / 3)) * 34)
		Make.text(bag, "<b>Carried</b>", UDim2.new(1, -24, 0, 32), UDim2.fromOffset(12, 6), 22, T.gold)
		for i, it in s.bag do
			Make.text(bag, `{it.n}x {it.name} {Make.stars(it.q)}`, UDim2.fromOffset(500, 30), UDim2.fromOffset(12 + ((i - 1) % 3) * 510, 40 + ((i - 1) // 3) * 34), 20)
		end
		local lg = row(60 + #s.log * 28)
		Make.text(lg, "<b>Log</b>", UDim2.new(1, -24, 0, 32), UDim2.fromOffset(12, 6), 22, T.gold)
		for i, line in s.log do
			Make.text(lg, line, UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 10 + i * 28), 18, T.dim)
		end
		local mapRow = row(90)
		Make.button(mapRow, "Open Overview Map (M)", UDim2.fromOffset(360, 66), UDim2.fromOffset(12, 12), function()
			UI.Open("Map")
		end)
		Make.text(mapRow, "Waypoints, stance, retreat, Return Scrolls and the loot panel are on the map (also at your tavern's Scrying Table).", UDim2.new(1, -400, 1, 0), UDim2.fromOffset(390, 0), 18, T.dim)
	end

	render = function()
		if UI.Current() ~= "Expedition" then
			return
		end
		local pos = content.CanvasPosition
		Make.clear(content)
		if live then
			renderLive()
		else
			renderPlan()
		end
		content.CanvasPosition = pos
	end

	Net.Listen("ExpeditionState", function(s: any)
		live = s
		if s then
			hud.Visible = true
			local working, fighting = 0, 0
			for _, m in s.members do
				if m.state == "Gather" or m.state == "ToNode" or m.state == "Seek" then
					working += 1
				elseif m.state == "Fight" or m.state == "Downed" or m.state == "Flee" or m.state == "Revive" then
					fighting += 1
				end
			end
			local doing = if s.returning then "returning" elseif fighting > 0 then `<font color="#e65f50">{fighting} in combat</font>` else working .. " gathering"
			hudText.Text = `Party · {s.zone} · {doing} · {s.weight}/{s.capacity} kg`
		else
			hud.Visible = false
		end
		render()
	end)
	UI.Register("Expedition", { frame = window, onOpen = render })
	for _, k in { "roster", "party", "dishes" } do
		State.On(k, function()
			if not live then
				render()
			end
		end)
	end
end

return ExpeditionController
