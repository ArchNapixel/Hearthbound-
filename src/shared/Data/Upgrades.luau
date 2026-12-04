--!strict
-- Tavern upgrades: bought at the tavern Ledger (TavernService, BuyUpgrade) with gold once the
-- tavern's reputation reaches the gate. seats = extra customer tables.
export type Def = { id: string, name: string, cost: number, reputation: number, seats: number?, desc: string }

local list: { Def } = {
	{ id = "oven", name = "Brick Oven", cost = 400, reputation = 0, desc = "Roast and bake." },
	{ id = "second_stove", name = "Second Stove", cost = 600, reputation = 50, desc = "Two pans at once." },
	{ id = "fryer", name = "Fryer", cost = 700, reputation = 80, desc = "Deep frying." },
	{ id = "icebox", name = "Icebox", cost = 500, reputation = 40, desc = "Store ingredients cold: decay x0.25." },
	{ id = "cellar", name = "Cellar", cost = 450, reputation = 60, desc = "Cool dark storage: decay x0.5." },
	{ id = "smoker", name = "Smoker", cost = 900, reputation = 120, desc = "Smoke with wood; preserve by smoking." },
	{ id = "seats_1", name = "Extra Tables", cost = 300, reputation = 30, seats = 2, desc = "+2 customer seats." },
	{ id = "seats_2", name = "Dining Hall", cost = 900, reputation = 150, seats = 4, desc = "+4 customer seats." },
}

local byId: { [string]: Def } = {}
for _, d in list do
	byId[d.id] = d
end
return { list = list, byId = byId }
