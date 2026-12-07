--!strict
-- First-10-minutes guide: one line under the HUD naming the next thing to do. Progress is read
-- from the saved profile, so it never shows again once every step has been done.

local Players = game:GetService("Players")

local Make = require(script.Parent.Parent.UI.Make)
local State = require(script.Parent.StateController)
local UI = require(script.Parent.UIController)

local T = Make.Theme

local GuideController = {}

function GuideController.Start()
	local player = Players.LocalPlayer
	local box = Make.frame(UI.Layer, UDim2.fromOffset(330, 200), UDim2.fromOffset(20, 190), T.bg, 12)
	box.BackgroundTransparency = 0.25
	box.Visible = false
	local label = Make.text(box, "", UDim2.new(1, -24, 1, -66), UDim2.fromOffset(12, 8), 22)
	label.TextWrapped = true
	-- ponytail: Skip lasts for this session only; save it in the profile if testers complain.
	local skipped = false
	Make.button(box, "Skip guide", UDim2.new(1, -24, 0, 44), UDim2.new(0, 12, 1, -52), function()
		skipped = true
		box.Visible = false
	end, T.buttonAlt)

	local function refresh()
		local cooked, tavern = State.Get("cookCount"), State.Get("tavern")
		local roster, scouted = State.Get("roster"), State.Get("scouted")
		if skipped or cooked == nil or not tavern or not roster or not scouted then
			return
		end
		local steps = {
			{ cooked > 0, "Cook a dish: buy staples at the Market, then press E at your stove." },
			{ tavern.books.served > 0, "Serve a customer: discover a recipe (Journal has clues), put it on the Menu Board, serve at the Pass." },
			{ #roster > 0, "Hire an adventurer at the Guild Hall." },
			{ next(scouted) ~= nil or not not State.Get("expedition"), "Add them to your party, then send it out from the Waygate." },
		}
		local text: string? = nil
		for _, step in steps do
			if not step[1] then
				text = step[2] :: string
				break
			end
		end
		if text and not player:GetAttribute("HasPlot") then
			text = "Claim a vacant tavern plot (hold E at its sign)."
		end
		box.Visible = text ~= nil
		label.Text = text or ""
	end

	for _, key in { "cookCount", "tavern", "roster", "scouted", "expedition" } do
		State.On(key, refresh)
	end
	player:GetAttributeChangedSignal("HasPlot"):Connect(refresh)

	UI.Toast("Alpha build: found a bug? Report it through the links on the game page.", "info")
end

return GuideController
