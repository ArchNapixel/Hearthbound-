--!strict
-- Studio-only debug tools. Handlers are registered only when RunService:IsStudio(), and each one
-- re-checks it, so these remotes do nothing in a live server.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Adv = require(ReplicatedStorage.Shared.Expedition.Adv)
local Ingredients = require(ReplicatedStorage.Shared.Data.Ingredients)
local Dishes = require(ReplicatedStorage.Shared.Data.Dishes)
local Upgrades = require(ReplicatedStorage.Shared.Data.Upgrades)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local PlotService = require(script.Parent.PlotService)
local GuildService = require(script.Parent.GuildService)
local ExpeditionService = require(script.Parent.ExpeditionService)

local DebugService = {}

local function on(name: string, fn: (Player, ...any) -> ())
	Net.On(name, function(player, ...)
		if not RunService:IsStudio() then
			return
		end
		fn(player, ...)
	end)
end

local function say(player: Player, text: string)
	Net.Fire("Notify", player, "[Debug] " .. text, "info")
end

function DebugService.Init()
	if not RunService:IsStudio() then
		return
	end

	on("DebugGold", function(player, amount: number)
		local data = DataService.Get(player)
		if data then
			DataService.AddGold(player, math.clamp(math.floor(amount), -data.gold, 1e6))
		end
	end)

	-- Give any ingredient at a chosen quality and freshness (freshness -> back-dated harvest time).
	on("DebugGive", function(player, id: string, qty: number, quality: number, freshness: number)
		local def = Ingredients.byId[id]
		if not def then
			say(player, "Unknown ingredient " .. id)
			return
		end
		qty = math.clamp(math.floor(qty), 1, 99)
		local f = math.clamp(freshness, 0.01, 1)
		-- freshness = 0.5^(hours/halfLife)  =>  hours = halfLife * log(f) / log(0.5)
		local hours = def.halfLifeHours * math.log(f) / math.log(0.5)
		local t = os.time() - math.floor(hours * 3600)
		InventoryService.give(player, id, quality, qty, t)
		say(player, `Gave {qty}x {def.name} q{math.clamp(math.floor(quality), 1, 5)} at {math.floor(f * 100)}% fresh.`)
	end)

	on("DebugUnlockAll", function(player)
		local data = DataService.Get(player)
		if not data then
			return
		end
		for _, u in Upgrades.list do
			data.tavern.upgrades[u.id] = true
		end
		DataService.Replicate(player, "tavern")
		if PlotService.Get(player) then
			PlotService.Rebuild(player)
		end
		say(player, "All stations and upgrades unlocked" .. (if PlotService.Get(player) then "; tavern rebuilt." else " (claim a plot to see them)."))
	end)

	on("DebugJournal", function(player, mode: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		if mode == "reveal" then
			for _, d in Dishes.list do
				if not data.journal[d.id] then
					data.journal[d.id] = { discoveredAt = os.time(), bestScore = 0, bestGrade = "-", cooks = 0, mastery = 0, notes = { "Revealed by debug." } }
				end
			end
			say(player, "Journal revealed.")
		elseif mode == "reset" then
			data.journal = {}
			data.hints = {}
			say(player, "Journal and hints reset.")
		end
		DataService.Replicate(player, "journal", "hints")
	end)

	on("DebugReset", function(player)
		ExpeditionService.Abort(player, false)
		DataService.Reset(player)
		if PlotService.Get(player) then
			PlotService.Rebuild(player)
		end
		GuildService.PushBoard(player)
		say(player, "Profile reset to a fresh save.")
	end)

	on("DebugRecruits", function(player)
		local data = DataService.Get(player)
		if data then
			data.recruitSeed += 1
			GuildService.PushBoard(player)
			say(player, "Recruit board re-rolled.")
		end
	end)

	on("DebugAdvXP", function(player, xp: number)
		local data = DataService.Get(player)
		if not data then
			return
		end
		for _, a in data.roster do
			Adv.addXp(a, math.clamp(xp, 0, 1e6), GuildService.Defs)
		end
		DataService.Replicate(player, "roster")
		say(player, `+{xp} XP to every adventurer.`)
	end)
end

return DebugService
