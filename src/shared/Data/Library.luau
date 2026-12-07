--!strict
-- Old Library hint books. Reading one reveals the next hint for an undiscovered dish of that tier.
export type Book = { id: string, name: string, tier: number, cost: number }

local list: { Book } = {
	{ id = "hearth_basics", name = "Hearth & Home Cookery", tier = 1, cost = 25 },
	-- alpha: { id = "forest_larder", name = "The Forest Larder", tier = 2, cost = 70 },
	-- alpha: { id = "grove_codex", name = "Codex of the Old Grove", tier = 3, cost = 200 },
}
local byId: { [string]: Book } = {}
for _, b in list do
	byId[b.id] = b
end
return { list = list, byId = byId }
