--!strict
-- Hidden recipe discovery, Recipe Journal, hints (near-misses, Library books, recipe scraps)
-- and per-dish mastery.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dishes = require(ReplicatedStorage.Shared.Data.Dishes)
local Library = require(ReplicatedStorage.Shared.Data.Library)
local Cook = require(ReplicatedStorage.Shared.Cooking.Cook)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)

local LIBRARY_RANGE = 40

local RecipeService = {}

export type Record = { discovered: boolean, personalBest: boolean, mastery: number, hintUnlocked: string? }

-- Mastery gain per cook: higher grades teach more (S ~ +5, C ~ +2.6).
local function masteryGain(score: number): number
	return math.max(1, score / 18)
end

function RecipeService.Record(player: Player, result: Cook.Result): Record
	local data = DataService.Get(player)
	local out: Record = { discovered = false, personalBest = false, mastery = 0, hintUnlocked = nil }
	if not data or not result.dishId then
		return out
	end
	local id = result.dishId :: string
	local dish = Dishes.byId[id]
	if result.kind == "Dish" then
		local e = data.journal[id]
		if not e then
			e = { discoveredAt = os.time(), bestScore = 0, bestGrade = "F", cooks = 0, mastery = 0, notes = {} }
			data.journal[id] = e
			out.discovered = true
		end
		local entry = e :: any
		entry.cooks += 1
		entry.mastery = math.min(100, entry.mastery + masteryGain(result.score))
		if result.score > entry.bestScore then
			out.personalBest = not out.discovered
			entry.bestScore = result.score
			entry.bestGrade = result.grade
			-- Note the weakest part of the best attempt so the journal says what to improve.
			local worst, worstV = "", 2
			for k, v in result.parts do
				if v < worstV then
					worst, worstV = k, v
				end
			end
			entry.notes = { `Best: {result.grade} ({result.score}). Weakest: {worst} ({math.floor(worstV * 100)}%).` }
		end
		out.mastery = entry.mastery
		DataService.Replicate(player, "journal")
	elseif result.kind == "Rustic" and dish and not data.journal[id] then
		local n = data.hints[id] or 0
		if n < #dish.hints then
			data.hints[id] = n + 1
			out.hintUnlocked = dish.hints[n + 1]
			DataService.Replicate(player, "hints")
		end
	end
	return out
end

-- Reveals the next hint of an undiscovered dish (optionally limited to a tier, or one dish id).
-- Picks the dish with the fewest hints so clues spread out. Returns the hint text or nil if
-- nothing is left.
function RecipeService.RevealHint(player: Player, tier: number?, dishId: string?): string?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	local best, bestN = nil, math.huge
	for _, d in Dishes.list do
		local n = data.hints[d.id] or 0
		if not data.journal[d.id] and (tier == nil or d.tier == tier) and (dishId == nil or d.id == dishId) and n < #d.hints and n < bestN then
			best, bestN = d, n
		end
	end
	if not best then
		return nil
	end
	data.hints[best.id] = bestN + 1
	DataService.Replicate(player, "hints")
	return best.hints[bestN + 1]
end

local function nearLibrary(player: Player): boolean
	local hub = workspace:FindFirstChild("Hub")
	local anchors = hub and hub:FindFirstChild("Anchors")
	local a = anchors and anchors:FindFirstChild("Library") :: BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return a ~= nil and root ~= nil and (root.Position - a.Position).Magnitude <= LIBRARY_RANGE
end

function RecipeService.Init()
	Net.On("LibraryRead", function(player, bookId: string)
		local book = Library.byId[bookId]
		if not book or not nearLibrary(player) then
			return
		end
		local data = DataService.Get(player)
		if not data then
			return
		end
		-- Check there is something to learn before charging.
		local any = false
		for _, d in Dishes.list do
			if d.tier == book.tier and not data.journal[d.id] and (data.hints[d.id] or 0) < #d.hints then
				any = true
				break
			end
		end
		if not any then
			Net.Fire("Notify", player, "You've learned everything this book can teach.", "info")
			return
		end
		if not DataService.AddGold(player, -book.cost) then
			Net.Fire("Notify", player, "Not enough gold.", "bad")
			return
		end
		local hint = RecipeService.RevealHint(player, book.tier)
		Net.Fire("Notify", player, `From "{book.name}": {hint}`, "good")
	end)

	Net.On("ScrapRead", function(player)
		local data = DataService.Get(player)
		if not data or (data.consumables.recipe_scrap or 0) < 1 then
			return
		end
		local hint = RecipeService.RevealHint(player, nil)
		if not hint then
			Net.Fire("Notify", player, "The scrap is too faded to read anything new.", "info")
			return
		end
		data.consumables.recipe_scrap -= 1
		DataService.Replicate(player, "consumables")
		Net.Fire("Notify", player, `Recipe scrap: {hint}`, "good")
	end)
end

function RecipeService.Start()
	local anchors = workspace:WaitForChild("Hub"):WaitForChild("Anchors")
	local p = Instance.new("ProximityPrompt")
	p.ActionText = "Browse Books"
	p.ObjectText = "Old Library"
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.Parent = anchors:WaitForChild("Library")
	p.Triggered:Connect(function(player)
		Net.Fire("OpenPanel", player, "Library")
	end)
end

return RecipeService
