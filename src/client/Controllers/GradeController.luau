--!strict
-- Grade reveal: stamp animation, discovery banner, score breakdown, value, hint, mastery.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Net = require(ReplicatedStorage.Shared.Net)
local Assets = require(ReplicatedStorage.Shared.Data.Assets)
local Make = require(script.Parent.Parent.UI.Make)
local UI = require(script.Parent.UIController)

local T = Make.Theme
local GRADE_COLOR: { [string]: Color3 } = {
	S = Color3.fromRGB(255, 210, 80),
	A = Color3.fromRGB(140, 220, 120),
	B = Color3.fromRGB(120, 180, 240),
	C = Color3.fromRGB(220, 220, 220),
	D = Color3.fromRGB(220, 150, 100),
	F = Color3.fromRGB(220, 90, 80),
}
local PART_NAMES = {
	{ "quality", "Ingredients" },
	{ "doneness", "Doneness" },
	{ "flavor", "Flavor" },
	{ "texture", "Texture" },
	{ "temp", "Temperature" },
	{ "plating", "Plating" },
}

local GradeController = {}

local function play(id: string)
	if id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Parent = SoundService
	s.Ended:Connect(function()
		s:Destroy()
	end)
	s:Play()
end

function GradeController.Start()
	local overlay = Make.frame(UI.Layer, UDim2.fromScale(1, 1), nil, Color3.new(0, 0, 0), 0)
	overlay.BackgroundTransparency = 0.3
	overlay.ZIndex = 60
	overlay.Visible = false
	local card = Make.frame(overlay, UDim2.fromOffset(900, 860), UDim2.fromScale(0.5, 0.5), T.bg, 20)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	Make.new("UIStroke", { Parent = card, Color = T.gold, Thickness = 3 })
	local banner = Make.text(card, "", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 16), 34, T.gold, T.title)
	banner.TextXAlignment = Enum.TextXAlignment.Center
	local name = Make.text(card, "", UDim2.new(1, -40, 0, 60), UDim2.fromOffset(20, 66), 44, T.text, T.title)
	name.TextXAlignment = Enum.TextXAlignment.Center
	local stamp = Make.text(card, "", UDim2.fromOffset(220, 220), UDim2.fromOffset(40, 150), 200, T.gold, Enum.Font.Merriweather)
	stamp.TextXAlignment = Enum.TextXAlignment.Center
	stamp.AnchorPoint = Vector2.new(0, 0)
	local scoreL = Make.text(card, "", UDim2.fromOffset(220, 40), UDim2.fromOffset(40, 370), 28, T.dim)
	scoreL.TextXAlignment = Enum.TextXAlignment.Center
	local bars = {}
	for i, p in PART_NAMES do
		local y = 150 + (i - 1) * 46
		Make.text(card, p[2], UDim2.fromOffset(200, 36), UDim2.fromOffset(300, y), 24)
		bars[p[1]] = Make.bar(card, UDim2.fromOffset(340, 18), UDim2.fromOffset(510, y + 10))
	end
	local valueL = Make.text(card, "", UDim2.new(1, -40, 0, 44), UDim2.fromOffset(20, 440), 32, T.gold, T.bold)
	valueL.TextXAlignment = Enum.TextXAlignment.Center
	local hintL = Make.text(card, "", UDim2.new(1, -60, 0, 120), UDim2.fromOffset(30, 490), 26, T.text)
	hintL.TextXAlignment = Enum.TextXAlignment.Center
	local masteryL = Make.text(card, "", UDim2.new(1, -60, 0, 80), UDim2.fromOffset(30, 620), 24, T.dim)
	masteryL.TextXAlignment = Enum.TextXAlignment.Center
	Make.button(card, "Continue", UDim2.fromOffset(260, 70), UDim2.new(0.5, -130, 1, -96), function()
		overlay.Visible = false
	end)

	Net.Listen("GradeReveal", function(r: any)
		overlay.Visible = true
		banner.Text = if r.discovered then "★ NEW RECIPE DISCOVERED ★" elseif r.personalBest then "Personal best!" elseif r.kind == "Rustic" then "A rustic attempt" else ""
		name.Text = r.name
		stamp.Text = r.grade
		stamp.TextColor3 = GRADE_COLOR[r.grade] or T.text
		stamp.TextTransparency = 1
		stamp.Rotation = -25
		stamp.Size = UDim2.fromOffset(440, 440)
		stamp.Position = UDim2.fromOffset(-70, 40)
		scoreL.Text = `{r.score} / 100`
		for key, set in bars do
			set(0)
		end
		valueL.Text = `Worth {r.value}g` .. (if r.stored then "  (stored in your dishes)" else "")
		local hint = r.hint or ""
		if r.hintUnlocked then
			hint ..= `\n<font color="#ffcd5a">New clue: {r.hintUnlocked}</font>`
		end
		hintL.Text = hint
		masteryL.Text = if r.kind == "Dish" then `Mastery {math.floor(r.mastery)}/100  (25: batch cooking · 50: hired cook · 100: signature dish)` else "Ingredients: " .. table.concat(r.ingredients or {}, ", ")
		-- Stamp slams down, then the breakdown fills in.
		task.delay(0.25, function()
			play(Assets.content(Assets.Sounds.GradeStamp))
			TweenService:Create(stamp, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				TextTransparency = 0,
				Rotation = -8,
				Size = UDim2.fromOffset(220, 220),
				Position = UDim2.fromOffset(40, 150),
			}):Play()
			if r.discovered then
				play(Assets.content(Assets.Sounds.Discovery))
			end
			for i, p in PART_NAMES do
				task.delay(0.35 + i * 0.12, function()
					local v = (r.parts and r.parts[p[1]]) or 0
					bars[p[1]](v, T.bad:Lerp(T.good, v))
				end)
			end
		end)
	end)
end

return GradeController
