--!strict
-- Profile migrations. Pure (no Roblox APIs) so tests/migration.test.luau can run them.
-- Steps[n] upgrades a profile from version n-1 to n. Bump CURRENT with every new step.

local Migrations = {}

Migrations.CURRENT = 5

local Steps: { [number]: (any, () -> string) -> () } = {
	-- v0 -> v1: initial schema; DataService's Reconcile fills every field.
	[1] = function(_data, _uid) end,
	-- v1 -> v2: stable ids on pantry stacks; dishes record serving temperature and plating time.
	[2] = function(data, uid)
		for _, s in data.pantry or {} do
			if type(s.uid) ~= "string" or s.uid == "" then
				s.uid = uid()
			end
		end
		for _, d in data.dishes or {} do
			if type(d.platedAt) ~= "number" then
				d.platedAt = d.cookedAt or 0
			end
			if type(d.servedTemp) ~= "number" then
				d.servedTemp = 22 -- unknown for old dishes: assume they cooled to room temperature
			end
		end
	end,
	-- v2 -> v3 (P6): wages moved to the per-player tavern day counter (tavern.day, starting at 1).
	-- lastPaidDay used to be os.time() // 720, which would never be "behind" the new counter.
	[3] = function(data, _uid)
		for _, a in data.roster or {} do
			a.lastPaidDay = 0
		end
	end,
	-- v3 -> v4: ingredient decay removed. Stacks lose their harvest time (t) and storage (s);
	-- the Icebox and Cellar upgrades are gone and their price is refunded once.
	[4] = function(data, _uid)
		local function strip(stacks: { any }?)
			for _, s in (stacks or {}) :: { any } do
				s.t = nil
				s.s = nil
			end
		end
		strip(data.pantry)
		strip(data.expedition and data.expedition.bag)
		local upgrades = data.tavern and data.tavern.upgrades
		if upgrades then
			for id, cost in { icebox = 500, cellar = 450 } do
				if upgrades[id] then
					upgrades[id] = nil
					data.gold = (data.gold or 0) + cost
				end
			end
		end
	end,
	[5] = function(data, _uid)
		data.trophies = data.trophies or {}
	end,
}
Migrations.Steps = Steps

-- Runs every missing step in order; returns the number of steps applied.
function Migrations.run(data: any, uid: () -> string): number
	local v = data.version or 0
	local applied = 0
	while v < Migrations.CURRENT do
		v += 1
		local step = Steps[v]
		if step then
			step(data, uid)
		end
		applied += 1
	end
	data.version = Migrations.CURRENT
	return applied
end

return Migrations
