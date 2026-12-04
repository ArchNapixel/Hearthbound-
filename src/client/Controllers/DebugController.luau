--!strict
-- Studio-only debug panel (HUD "Debug" / F8). Never built outside Studio.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Monsters = require(ReplicatedStorage.Shared.Data.Monsters)
local Customers = require(ReplicatedStorage.Shared.Data.Customers)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)

local T = Make.Theme

local DebugController = {}

local function box(parent: Instance, label: string, default: string, x: number): TextBox
	Make.text(parent, label, UDim2.fromOffset(150, 30), UDim2.fromOffset(x, 0), 20, T.dim)
	return Make.new("TextBox", {
		Parent = parent,
		Size = UDim2.fromOffset(150, 48),
		Position = UDim2.fromOffset(x, 30),
		BackgroundColor3 = T.card,
		TextColor3 = T.text,
		Text = default,
		TextSize = 24,
		Font = T.bold,
		ClearTextOnFocus = false,
	})
end

function DebugController.Start()
	if not RunService:IsStudio() then
		return
	end
	local _, body = UI.Window("Debug (Studio only)", Vector2.new(1500, 920))
	local window = body.Parent :: Frame

	local inputs = Make.new("Frame", { Parent = body, Size = UDim2.new(1, 0, 0, 90), BackgroundTransparency = 1 })
	local qty = box(inputs, "Quantity", "5", 0)
	local q = box(inputs, "Quality 1-5", "3", 170)
	local fresh = box(inputs, "Freshness %", "100", 340)
	Make.text(inputs, "Tap an ingredient below to give it.", UDim2.fromOffset(600, 40), UDim2.fromOffset(520, 30), 22, T.dim)

	local grid = Make.grid(body, UDim2.new(1, 0, 0.55, -100), UDim2.fromOffset(0, 100), Vector2.new(220, 54))
	for _, def in Ingredients.list do
		if def.id ~= "water" then
			local b = Make.button(grid, def.name, UDim2.new(), nil, function()
				Net.Send("DebugGive", def.id, tonumber(qty.Text) or 1, tonumber(q.Text) or 3, (tonumber(fresh.Text) or 100) / 100)
			end, if def.category == "Wood" then Color3.fromRGB(110, 80, 50) else T.buttonAlt)
			b.TextSize = 18
		end
	end

	local actions = Make.grid(body, UDim2.new(1, 0, 0.45, -10), UDim2.new(0, 0, 0.55, 10), Vector2.new(260, 64))
	local function act(label: string, fn: () -> (), color: Color3?)
		Make.button(actions, label, UDim2.new(), nil, fn, color)
	end
	act("+500 gold", function()
		Net.Send("DebugGold", 500)
	end)
	act("+5000 gold", function()
		Net.Send("DebugGold", 5000)
	end)
	act("Unlock all stations", function()
		Net.Send("DebugUnlockAll")
	end)
	act("Reveal journal", function()
		Net.Send("DebugJournal", "reveal")
	end)
	act("Reset journal", function()
		Net.Send("DebugJournal", "reset")
	end, T.buttonAlt)
	act("Re-roll recruits", function()
		Net.Send("DebugRecruits")
	end)
	act("+500 adventurer XP", function()
		Net.Send("DebugAdvXP", 500)
	end)
	act("+5000 adventurer XP", function()
		Net.Send("DebugAdvXP", 5000)
	end)
	-- P5 combat
	for _, def in Monsters.list do
		act("Spawn " .. def.name, function()
			Net.Send("DebugMonster", def.id)
		end, Color3.fromRGB(120, 60, 60))
	end
	act("Damage party 30", function()
		Net.Send("DebugPartyHp", -30)
	end, T.bad)
	act("Heal party", function()
		Net.Send("DebugPartyHp", 10000)
	end, Color3.fromRGB(70, 140, 70))
	act("Injure party 2 min", function()
		Net.Send("DebugInjure", 120)
	end)
	act("Heal injuries", function()
		Net.Send("DebugInjure", 0)
	end)
	act("+1 Return Scroll", function()
		Net.Send("DebugConsumable", "return_scroll", 1)
	end)
	act("+1 Recipe Scrap", function()
		Net.Send("DebugConsumable", "recipe_scrap", 1)
	end)
	-- P6 tavern day
	act("Skip to opening", function()
		Net.Send("DebugDay", "open")
	end, Color3.fromRGB(70, 110, 140))
	act("End day (back to prep)", function()
		Net.Send("DebugDay", "prep")
	end, Color3.fromRGB(70, 110, 140))
	for _, def in Customers.list do
		act("Spawn " .. def.name, function()
			Net.Send("DebugCustomer", def.id)
		end, if def.critic then Color3.fromRGB(40, 40, 45) else Color3.fromRGB(90, 110, 70))
	end
	local repBox: TextBox = Make.new("TextBox", {
		Parent = actions,
		BackgroundColor3 = T.card,
		TextColor3 = T.text,
		PlaceholderText = "reputation",
		Text = "150",
		TextSize = 24,
		Font = T.bold,
		ClearTextOnFocus = false,
	})
	Make.new("UICorner", { Parent = repBox, CornerRadius = UDim.new(0, 10) })
	act("Set reputation", function()
		local v = tonumber(repBox.Text)
		if v then
			Net.Send("DebugReputation", v)
		end
	end)
	local armed = false
	local resetBtn: TextButton
	resetBtn = Make.button(actions, "Reset profile", UDim2.new(), nil, function()
		if not armed then
			armed = true
			resetBtn.Text = "Tap again to WIPE"
			task.delay(3, function()
				armed = false
				resetBtn.Text = "Reset profile"
			end)
			return
		end
		armed = false
		resetBtn.Text = "Reset profile"
		Net.Send("DebugReset")
	end, T.bad)

	UI.Register("Debug", { frame = window })
	UI.HudButton("Debug", 9, function()
		UI.Toggle("Debug")
	end, Enum.KeyCode.F8)
end

return DebugController
