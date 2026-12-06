--!strict
-- Recipe Journal (J): discovered dishes with best grade, mastery and notes; undiscovered
-- dishes appear only as "???" with whatever clues the player has collected.
-- Also the Old Library panel (buy hint books, read recipe scraps).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Dishes = require(ReplicatedStorage.Shared.Data.Dishes)
local Library = require(ReplicatedStorage.Shared.Data.Library)
local Monsters = require(ReplicatedStorage.Shared.Data.Monsters)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.StateController)

local T = Make.Theme

local JournalController = {}

function JournalController.Start()
	local _, body = UI.Window("Recipe Journal", Vector2.new(1400, 940))
	local window = body.Parent :: Frame
	local summary = Make.text(body, "", UDim2.new(1, 0, 0, 70), nil, 24, T.dim)
	local list = Make.list(body, UDim2.new(1, 0, 1, -80), UDim2.fromOffset(0, 80))

	local function render()
		Make.clear(list)
		local journal = State.Get("journal") or {}
		local hints = State.Get("hints") or {}
		local found = 0
		for i, d in Dishes.list do
			local e = journal[d.id]
			local n = hints[d.id] or 0
			if e then
				found += 1
			end
			if e or n > 0 then
				local h = if e then 130 else 60 + n * 30
				local row = Make.frame(list, UDim2.new(1, -16, 0, h), nil, if e then T.card else T.panel, 10)
				row.LayoutOrder = (if e then 0 else 1000) + i
				if e then
					Make.text(row, `<b>{d.name}</b>  <font color="#ffcd5a">Best {e.bestGrade} ({e.bestScore})</font>  · cooked {e.cooks}x · tier {d.tier}`, UDim2.new(1, -20, 0, 36), UDim2.fromOffset(12, 6), 26)
					Make.text(row, "Mastery", UDim2.fromOffset(110, 28), UDim2.fromOffset(12, 50), 20, T.dim)
					local set = Make.bar(row, UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(130, 58), T.gold)
					set(e.mastery / 100)
					Make.text(row, `{math.floor(e.mastery)}/100`, UDim2.fromOffset(120, 28), UDim2.new(0.5, 140, 0, 50), 20, T.dim)
					Make.text(row, table.concat(e.notes or {}, "  "), UDim2.new(1, -20, 0, 34), UDim2.fromOffset(12, 88), 20, T.dim)
				else
					Make.text(row, `<b>??? </b><font color="#bfae91">(tier {d.tier} - undiscovered)</font>`, UDim2.new(1, -20, 0, 36), UDim2.fromOffset(12, 6), 24)
					for k = 1, n do
						Make.text(row, "• " .. d.hints[k], UDim2.new(1, -40, 0, 28), UDim2.fromOffset(28, 14 + k * 30), 20, T.text)
					end
				end
			end
		end
		local names = {}
		for id, n in State.Get("trophies") or {} do
			table.insert(names, (Monsters.trophies[id] or id) .. (if n > 1 then ` x{n}` else ""))
		end
		table.sort(names)
		summary.Text = `Discovered {found} of {#Dishes.list} known dishes of the Vale. Clues come from near-misses, the Old Library, monster recipe scraps and customer requests.`
			.. (if #names > 0 then "\nTrophy Hall: " .. table.concat(names, ", ") else "")
	end
	UI.Register("Journal", { frame = window, onOpen = render })
	for _, k in { "journal", "hints", "trophies" } do
		State.On(k, function()
			if UI.Current() == "Journal" then
				render()
			end
		end)
	end
	UI.HudButton("Journal (J)", 1, function()
		UI.Toggle("Journal")
	end, Enum.KeyCode.J)

	-- Old Library
	local _, lbody = UI.Window("The Old Library", Vector2.new(1100, 700))
	local lwindow = lbody.Parent :: Frame
	Make.text(lbody, "Dusty cookery books hint at dishes you haven't discovered yet.", UDim2.new(1, 0, 0, 40), nil, 24, T.dim)
	for i, b in Library.list do
		local row = Make.frame(lbody, UDim2.new(1, 0, 0, 110), UDim2.fromOffset(0, 50 + (i - 1) * 122), T.card, 10)
		Make.text(row, `<b>{b.name}</b>\nTier {b.tier} recipes`, UDim2.new(1, -300, 1, 0), UDim2.fromOffset(16, 0), 26)
		Make.button(row, `Read ({b.cost}g)`, UDim2.fromOffset(250, 70), UDim2.new(1, -266, 0, 20), function()
			Net.Send("LibraryRead", b.id)
		end)
	end
	local scrapBtn = Make.button(lbody, "Read a recipe scrap (0)", UDim2.fromOffset(400, 70), UDim2.new(0, 0, 0, 50 + #Library.list * 122 + 10), function()
		Net.Send("ScrapRead")
	end, T.buttonAlt)
	State.On("consumables", function(c)
		scrapBtn.Text = `Read a recipe scrap ({(c and c.recipe_scrap) or 0})`
	end)
	UI.Register("Library", { frame = lwindow })
end

return JournalController
