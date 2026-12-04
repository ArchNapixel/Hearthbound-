--!strict
-- Consumable items kept in profile.consumables (id -> count). price > 0 = sold by the Guild
-- Quartermaster (bought through the GuildBuyGear remote, which takes gear or consumable ids).
export type Def = { id: string, name: string, desc: string, price: number }

local list: { Def } = {
	{ id = "return_scroll", name = "Return Scroll", desc = "Instantly brings your party home with everything it carries.", price = 80 },
	{ id = "recipe_scrap", name = "Recipe Scrap", desc = "Dropped by monsters. Read it in the Journal for a recipe clue.", price = 0 },
}

local byId: { [string]: Def } = {}
for _, c in list do
	byId[c.id] = c
end
return { list = list, byId = byId }
