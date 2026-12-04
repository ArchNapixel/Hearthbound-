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
local MonsterService = require(script.Parent.MonsterService)
local Consumables = require(ReplicatedStorage.Shared.Data.Consumables)
local TavernService = require(script.Parent.TavernService)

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

	-- P5 combat testing.
	on("DebugMonster", function(player, kind: string)
		local pos = ExpeditionService.PartyPosition(player)
		if not pos then
			say(player, "Dispatch a party first.")
			return
		end
		local m = MonsterService.Spawn(kind, pos)
		say(player, if m then `Spawned a {m.def.name} near your party.` else "Unknown monster " .. kind)
	end)

	on("DebugPartyHp", function(player, amount: number)
		if not ExpeditionService.Get(player) then
			say(player, "Dispatch a party first.")
			return
		end
		ExpeditionService.DebugHp(player, math.clamp(math.floor(amount), -10000, 10000))
		say(player, if amount < 0 then `{-amount} damage to every standing adventurer.` else `Healed {amount} HP.`)
	end)

	on("DebugInjure", function(player, seconds: number)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local now = os.time()
		for _, id in data.party do
			local _, a = GuildService.Find(data, id)
			if a then
				a.injuredUntil = if seconds > 0 then now + math.clamp(math.floor(seconds), 1, 86400) else 0
			end
		end
		DataService.Replicate(player, "roster")
		say(player, if seconds > 0 then `Party members injured for {seconds} s.` else "Party injuries healed.")
	end)

	on("DebugConsumable", function(player, id: string, count: number)
		local data = DataService.Get(player)
		local def = Consumables.byId[id]
		if not data or not def then
			return
		end
		data.consumables[id] = math.max(0, (data.consumables[id] or 0) + math.clamp(math.floor(count), -99, 99))
		DataService.Replicate(player, "consumables")
		say(player, `{def.name}: {data.consumables[id]}`)
	end)

	-- P6 tavern day
	on("DebugDay", function(player, mode: string)
		if mode == "open" or mode == "prep" then
			TavernService.DebugDay(player, mode)
			say(player, if mode == "open" then "Skipped to opening time." else "Day ended; back to prep.")
		end
	end)

	on("DebugCustomer", function(player, id: string)
		if not TavernService.DebugCustomer(player, id) then
			say(player, "No customer: claim a plot first, check the archetype id, or free a seat.")
		end
	end)

	on("DebugReputation", function(player, value: number)
		local data = DataService.Get(player)
		if data then
			TavernService.AddReputation(player, math.clamp(math.floor(value), 0, 100000) - data.reputation)
			say(player, `Reputation set to {data.reputation}.`)
		end
	end)
end

return DebugService
