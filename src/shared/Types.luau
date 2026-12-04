--!strict
-- Shared typed schemas. Persisted shapes (PlayerProfile and everything it contains)
-- must only use plain tables/strings/numbers/booleans so they survive DataStore JSON.

export type FlavorKey = "salty" | "sweet" | "sour" | "bitter" | "umami" | "fat" | "heat" | "aroma"
-- Intensities on a 0..10 scale per dimension.
export type Flavor = { [string]: number }

export type Doneness = "Raw" | "Rare" | "Medium" | "Done" | "Overcooked" | "Burnt"
export type CutStyle = "Whole" | "Slice" | "Dice" | "Mince" | "Fillet" | "Chunk"
export type Method = "Raw" | "Sear" | "Saute" | "Boil" | "Simmer" | "Fry" | "Roast" | "Bake" | "Smoke"
export type Storage = "Pantry" | "Icebox" | "Cellar"
export type Preservation = "Salted" | "Smoked" | "Dried" | "Pickled"

-- ===== Content definitions (data modules) =====

export type IngredientDef = {
	id: string,
	name: string,
	category: string, -- matched by dish archetypes: "Meat","Fish","Shellfish","Veg","Root","Herb","Allium","Fungi","Fruit","Grain","Dairy","Egg","Fat","Liquid","Seasoning","Sweetener","Acid"
	tags: { string }?,
	value: number, -- raw gold value at quality 3, full freshness
	weight: number, -- kg, for carry capacity
	flavor: Flavor,
	moisture: number, -- 0..1; wet foods plateau near 100C at the surface until dried
	toughness: number, -- 0..1; >0.5 needs long moist cooking to tenderize
	protein: boolean, -- sticks to a cold pan, undergoes Maillard browning strongly
	needsWash: boolean,
	needsGut: boolean?, -- whole fish
	halfLifeHours: number, -- freshness half-life in the pantry (fish fast, roots slow)
	-- Core temperatures (C) at which doneness steps are reached.
	doneness: { rare: number, medium: number, done: number, over: number },
	idealDoneness: Doneness, -- what a cook generally aims for (used for components with no dish target)
	pinchesPerUnit: number?, -- seasonings/staples used by the pinch
	smokePoint: number?, -- cooking fats
	butcherInto: { { id: string, count: number } }?,
	marketPrice: number?, -- sold at the Market if set
}

export type DishComponentReq = {
	category: string?, -- either category or ingredient must match
	ingredient: string?,
	method: Method, -- how this component must have been cooked
	doneness: Doneness?, -- target doneness (nil = any non-burnt)
	crust: number?, -- target surface browning 0..1.3 (nil = don't care)
	tender: boolean?, -- tough cuts must have been tenderized
	optional: boolean?,
}

export type DishArchetype = {
	id: string,
	name: string,
	tier: number,
	rusticName: string, -- near-miss variant name
	components: { DishComponentReq },
	flavor: Flavor, -- target flavor vector
	serveTemp: number, -- ideal serving temperature (C)
	cutStyle: CutStyle?, -- preferred cut for the main components
	garnish: string?, -- category that counts as a garnish
	basePrice: number,
	hints: { string }, -- shown progressively from Library/scraps/near-misses
}

export type StationDef = {
	id: string,
	name: string,
	kind: "Pan" | "Pot" | "Oven" | "Fryer" | "Smoker",
	maxTemp: number, -- medium temp at knob = 1
	tau: number, -- seconds; first-order heat-up time constant of the vessel/medium
	contactK: number, -- surface heat transfer coefficient (per second)
	capacity: number, -- max components
	method: Method, -- default method this station performs
	upgrade: string?, -- tavern upgrade id that unlocks it (nil = starter)
}

-- ===== Runtime / persisted item instances =====

export type IngredientStack = {
	uid: string, -- stable id (clients target stacks by uid, never by index)
	id: string,
	q: number, -- quality 1..5
	t: number, -- harvest timestamp (os.time)
	n: number, -- count
	s: string, -- Storage: "Pantry" | "Icebox" | "Cellar"
	p: { string }?, -- Preservation list, sorted
}

export type DishItem = {
	uid: string,
	dish: string, -- archetype id
	rustic: boolean,
	name: string,
	grade: string, -- F..S
	score: number, -- 0..100
	value: number,
	cookedAt: number,
	platedAt: number, -- os.time() when plated
	servedTemp: number, -- plate temperature (C) at plating; it cools from here (Tavern.dishTemp)
}

export type JournalEntry = {
	discoveredAt: number,
	bestScore: number,
	bestGrade: string,
	cooks: number,
	mastery: number, -- 0..100
	notes: { string },
}

-- ===== Adventurers (P4+) =====

export type StatKey = "STR" | "AGI" | "END" | "PER" | "FIN"
export type Stats = { [string]: number }
export type GearSlot = "Weapon" | "OffHand" | "Head" | "Body" | "Legs" | "Boots" | "Accessory1" | "Accessory2" | "Tool"

export type Gear = {
	uid: string,
	id: string, -- GearDefs id
	rarity: string,
	level: number, -- requirement
	rolls: Stats, -- rolled stat bonuses
}

export type SkillProgress = { level: number, xp: number }

export type Adventurer = {
	id: string,
	name: string,
	class: string,
	rarity: string,
	level: number,
	xp: number,
	statPoints: number,
	stats: Stats,
	skills: { [string]: SkillProgress }, -- Hunting, Foraging, Fishing, Woodcutting
	traits: { string },
	perks: { string },
	pendingPerk: boolean,
	equipment: { [string]: string }, -- slot -> gear uid
	stamina: number,
	morale: number,
	hunger: number,
	injuredUntil: number,
	wage: number,
	lastPaidDay: number,
}

export type PartyExpedition = {
	id: string,
	members: { string }, -- adventurer ids
	startedAt: number,
	lastSimAt: number,
	mode: "Live" | "Offline" | "Returning",
	focus: string, -- Hunt | Forage | Fish | Chop
	stance: string, -- Aggressive | Defensive | Evasive
	bag: { IngredientStack },
	materials: { [string]: number },
	rations: { DishItem },
	zone: string,
	log: { string },
	lastCombatAt: number?, -- os.time() of the last hit given or taken (combat-log rule, P5)
}

-- Customer archetypes live in Data/Customers.luau (Customers.Def); this is the shape of one.
export type CustomerDef = {
	id: string,
	name: string,
	budget: { number }, -- { min, max } gold per visit
	patience: number, -- seconds waiting for food after ordering
	likes: Flavor, -- preference weights
	tiers: { [number]: number }, -- weight per dish tier
	minReputation: number,
	weight: number,
	tip: number,
	repWeight: number,
	requestChance: number,
	critic: boolean?,
	color: { number },
}

-- One tavern day's books (P6). today accumulates; last is the previous day's (day 0 = none yet).
export type DaySummary = { day: number, sales: number, tips: number, wages: number, rep: number, served: number, lost: number }

export type TavernData = {
	upgrades: { [string]: boolean },
	prices: { [string]: number }, -- dishId -> menu price
	menu: { string }, -- dish ids on today's menu (set during prep)
	day: number, -- tavern day number (advances only while the player is online)
	clock: number, -- seconds into the current day: [0, PREP) prep, [PREP, DAY) open
	today: DaySummary,
	last: DaySummary,
}

-- ===== Profile =====

export type PlayerProfile = {
	version: number,
	gold: number,
	reputation: number,
	firstJoin: number,
	lastSeen: number,
	pantry: { IngredientStack },
	pinches: { [string]: number },
	dishes: { DishItem },
	journal: { [string]: JournalEntry },
	hints: { [string]: number }, -- dishId -> number of hints revealed
	tavern: TavernData,
	roster: { Adventurer },
	party: { string },
	expedition: PartyExpedition?,
	gearBag: { Gear },
	materials: { [string]: number },
	consumables: { [string]: number },
	scouted: { [string]: boolean },
	recruitSeed: number,
	recruitRefreshAt: number,
	gankCount: number,
	bountyUntil: number,
	cookCount: number,
}

return nil
