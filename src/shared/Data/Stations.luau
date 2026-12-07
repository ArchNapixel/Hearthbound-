--!strict
-- Cooking stations. Heat model constants (see Cooking/Cook.luau for the math):
--   maxTemp: medium temperature at knob = 1 (C)
--   tau: seconds for the medium to close ~63% of the gap to its setpoint (heat-up/cool-down)
--   contactK: per-second surface heat transfer (pan contact >> oil > water > oven air)
--   foodDrop: C the medium loses per unit of thickness when a cold item goes in (fryer overcrowding)

export type Def = {
	id: string,
	name: string,
	kind: string, -- "Pan" | "Pot" | "Oven" | "Fryer" | "Smoker"
	maxTemp: number,
	tau: number,
	contactK: number,
	foodDrop: number,
	capacity: number,
	upgrade: string?,
	slot: Vector3, -- position in tavern-local space (x right, z toward the back wall)
}

local list: { Def } = {
	{ id = "Pan1", name = "Stove Pan", kind = "Pan", maxTemp = 290, tau = 28, contactK = 0.09, foodDrop = 18, capacity = 4, slot = Vector3.new(-14, 0, 31) },
	{ id = "Pot1", name = "Stock Pot", kind = "Pot", maxTemp = 160, tau = 45, contactK = 0.06, foodDrop = 6, capacity = 6, slot = Vector3.new(-6, 0, 31) },
	-- alpha: { id = "Pan2", name = "Second Stove", kind = "Pan", maxTemp = 290, tau = 28, contactK = 0.09, foodDrop = 18, capacity = 4, upgrade = "second_stove", slot = Vector3.new(2, 0, 31) },
	{ id = "Oven", name = "Brick Oven", kind = "Oven", maxTemp = 260, tau = 70, contactK = 0.025, foodDrop = 4, capacity = 4, upgrade = "oven", slot = Vector3.new(10, 0, 31) },
	{ id = "Fryer", name = "Fryer", kind = "Fryer", maxTemp = 200, tau = 50, contactK = 0.12, foodDrop = 22, capacity = 3, upgrade = "fryer", slot = Vector3.new(18, 0, 31) },
	{ id = "Smoker", name = "Smoker", kind = "Smoker", maxTemp = 130, tau = 80, contactK = 0.02, foodDrop = 3, capacity = 4, upgrade = "smoker", slot = Vector3.new(26, 0, 31) },
}

local byId: { [string]: Def } = {}
for _, d in list do
	byId[d.id] = d
end

return { list = list, byId = byId }
