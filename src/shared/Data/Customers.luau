--!strict
-- Tavern customers (P6). Adding an archetype, a reputation tier, a reaction line or request wording
-- is a data edit only. The math that uses these lives in Tavern/Tavern.luau.
--   budget: gold range one visit is willing to spend on a dish (rolled per customer)
--   patience: seconds a seated customer waits for their food after ordering
--   likes: flavor preference weights (compared to a dish's flavor vector by cosine similarity)
--   tiers: weight per dish tier when choosing from the menu (missing tier = 0.2)
--   minReputation: tavern reputation needed before this archetype visits
--   weight: spawn weight among the archetypes your reputation allows
--   tip: share of the price tipped by a delighted customer
--   repWeight: how strongly their verdict moves reputation (critic = big swings)
--   requestChance: chance to ask for an undiscovered dish in vague words (a Journal clue)
--   color: greybox body colour (a part named "Body" in Assets.Props.Customer is tinted with it)

export type Def = {
	id: string,
	name: string,
	budget: { number }, -- { min, max }
	patience: number,
	likes: { [string]: number },
	tiers: { [number]: number },
	minReputation: number,
	weight: number,
	tip: number,
	repWeight: number,
	requestChance: number,
	critic: boolean?,
	color: { number },
}

local list: { Def } = {
	{
		id = "farmer", name = "Farmer", budget = { 12, 32 }, patience = 130,
		likes = { salty = 1, umami = 0.8, fat = 0.8, sweet = 0.4 }, tiers = { [1] = 1, [2] = 0.4, [3] = 0.1 },
		minReputation = 0, weight = 30, tip = 0.05, repWeight = 0.8, requestChance = 0.12, color = { 150, 120, 70 },
	},
	{
		id = "guard", name = "Town Guard", budget = { 18, 42 }, patience = 90,
		likes = { salty = 1, umami = 1, fat = 1, heat = 0.6 }, tiers = { [1] = 1, [2] = 0.7, [3] = 0.2 },
		minReputation = 0, weight = 25, tip = 0.08, repWeight = 1, requestChance = 0.1, color = { 90, 100, 130 },
	},
	{
		id = "adventurer", name = "Adventurer", budget = { 25, 60 }, patience = 110,
		likes = { umami = 1, salty = 0.8, aroma = 0.6, fat = 0.6 }, tiers = { [1] = 0.6, [2] = 1, [3] = 0.6 },
		minReputation = 30, weight = 20, tip = 0.15, repWeight = 1, requestChance = 0.35, color = { 70, 120, 70 },
	},
	{
		id = "merchant", name = "Merchant", budget = { 30, 75 }, patience = 100,
		likes = { sweet = 1, aroma = 0.8, sour = 0.5, fat = 0.5 }, tiers = { [1] = 0.4, [2] = 1, [3] = 0.8 },
		minReputation = 50, weight = 15, tip = 0.12, repWeight = 1.2, requestChance = 0.15, color = { 150, 80, 140 },
	},
	{
		id = "noble", name = "Noble", budget = { 60, 150 }, patience = 80,
		likes = { aroma = 1, umami = 1, sour = 0.6, sweet = 0.6 }, tiers = { [1] = 0.15, [2] = 0.7, [3] = 1 },
		minReputation = 150, weight = 8, tip = 0.2, repWeight = 2, requestChance = 0.1, color = { 200, 170, 60 },
	},
	{
		id = "critic", name = "Food Critic", budget = { 40, 140 }, patience = 150,
		likes = { aroma = 1, umami = 1, salty = 0.6, sour = 0.6, sweet = 0.6, fat = 0.4 }, tiers = { [1] = 0.3, [2] = 0.8, [3] = 1 },
		minReputation = 120, weight = 1, tip = 0, repWeight = 6, requestChance = 0, critic = true, color = { 40, 40, 45 },
	},
}

-- Reputation tiers (shown on the HUD and the Ledger). What each tier unlocks is derived from
-- the customers' minReputation above and the reputation gates in Upgrades.luau.
local tiers = {
	{ rep = 0, name = "Roadside Inn" },
	{ rep = 30, name = "Local Haunt" },
	{ rep = 80, name = "Well Regarded" },
	{ rep = 150, name = "Renowned" },
	{ rep = 300, name = "Legendary" },
}

-- Customer-request wording. A request names the hidden dish's strongest flavor and the category
-- of its first component that has a phrase here ("Something smoky from the river").
local request = {
	flavor = {
		salty = "savoury", sweet = "sweet", sour = "tangy", bitter = "bitter",
		umami = "rich", fat = "buttery", heat = "fiery", aroma = "fragrant",
	},
	place = {
		Meat = "with good meat in it", Fish = "from the river", Shellfish = "from the riverbed",
		Fungi = "from the deep woods", Root = "from the fields", Herb = "with wild herbs",
		Egg = "with eggs", Fruit = "with fruit from the hedgerows", Grain = "fresh from the oven",
		Sweetener = "with honey", Allium = "with plenty of onion",
		Nut = "with toasted nuts", Dairy = "made with cream",
	},
	templates = {
		"I'm craving something {flavor} {place}.",
		"Got anything {flavor} {place}? Can't remember the name...",
		"My gran used to make something {flavor} {place}. Know it?",
		"Surprise me - something {flavor} {place}.",
	},
}

-- Reaction bubbles: emote + one line, picked by Tavern.reaction(satisfaction, parts).
local lines: { [string]: { emote: string, text: { string } } } = {
	great = { emote = "😋", text = { "Best meal in Emberhollow!", "I'll tell everyone!", "Magnificent." } },
	good = { emote = "🙂", text = { "Very nice.", "Hit the spot.", "I'll be back." } },
	bad = { emote = "😖", text = { "Something's off with this...", "Is this cooked?", "Not good." } },
	meh = { emote = "😐", text = { "Not really my taste.", "Hm. Fine, I suppose." } },
	cold = { emote = "🥶", text = { "It's gone cold!", "Lukewarm at best." } },
	slow = { emote = "⌛", text = { "Took forever.", "I nearly left." } },
	pricey = { emote = "💸", text = { "That price is robbery!", "Steep for what it is." } },
	request = { emote = "🤩", text = { "That's exactly what I wanted!", "Just like gran's!" } },
	walkout = { emote = "😠", text = { "Forget it, I'm leaving!", "Too slow!" } },
	nothing = { emote = "🤷", text = { "Nothing here for me.", "Too dear for my purse." } },
	closing = { emote = "👋", text = { "Closing time already?" } },
}

local byId: { [string]: Def } = {}
for _, c in list do
	byId[c.id] = c
end

return { list = list, byId = byId, tiers = tiers, request = request, lines = lines }
