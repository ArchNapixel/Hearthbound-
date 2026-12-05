--!strict
-- Asset registry: name -> asset id. 0 means "no asset yet": the game uses its greybox stand-in.
-- Names are dotted paths, e.g. "Stations.Pan", "Nature.Tree", "Food.rabbit_loin.Dice".
--
-- An entry is either a number (an uploaded Model asset, loaded with InsertService) or a table:
--   { id = 123, kind = "Mesh", texture = 456 }  -- a mesh id, built with AssetService:CreateMeshPartAsync
--   { id = 123, kind = "Model" }                -- same as a plain number
-- The asset must be owned by the experience's creator (or be free/public) for the server to load it.
--
-- Placement: AssetLoader scales each asset to fit the greybox footprint it replaces, so authoring
-- scale doesn't matter. Station assets may contain a BasePart named "Glow" (used as the heat
-- indicator / food surface). Food assets are tinted for browning: untextured parts use Color;
-- textured food should use a SurfaceAppearance (its Color property is tinted).
-- Sounds and Icons are plain ids used directly (no loading); 0 = none.

local Ingredients = require(script.Parent.Ingredients)

export type Entry = number | { id: number, kind: string?, texture: number? }

local CUTS = { "Whole", "Chunk", "Fillet", "Slice", "Dice", "Mince" }

-- Food assets per ingredient per cut. Fill in only what you have; missing cuts fall back to
-- the ingredient's "Whole" asset (scaled down), then to a greybox block.
local FoodOverrides: { [string]: { [string]: Entry } } = {
	-- rabbit_loin = { Whole = 1234567890, Dice = 1234567891 },
}

local Food: { [string]: { [string]: Entry } } = {}
for _, def in Ingredients.list do
	local row: { [string]: Entry } = {}
	local o = FoodOverrides[def.id] or {}
	for _, cut in CUTS do
		row[cut] = o[cut] or 0
	end
	Food[def.id] = row
end

-- Thornwood Vale art from the Blender pipeline (assets/blender). Names match the objects in assets/out/fbx
-- and the `asset` field of vale_landmarks.json / vale_scatter.json. Vale_Tiles / Vale_Border / Vale_Water are
-- one Model each (the whole FBX file: 64 tiles, 4 walls, river + lake).
local VALE_ASSETS = {
	"Vale_Tiles",
	"Vale_Border",
	"Vale_Water",
	"Vale_Bridge",
	"Vale_Dock",
	"Vale_ArrivalArch",
	"Vale_Arena",
	"Vale_Signpost",
	"bones",
	"bush_flower",
	"bush_round",
	"campfire",
	"fence_ruin",
	"fern",
	"flower_patch",
	"grass_clump",
	"grass_grove",
	"hay_bale",
	"lily_pad",
	"log_fallen",
	"mushroom_cluster",
	"mushroom_glow",
	"reeds",
	"rock_cliff",
	"rock_large",
	"rock_mossy",
	"rock_small",
	"rock_wet",
	"ruin_pillar",
	"ruin_wall",
	"rune_stone",
	"shrine",
	"standing_stone",
	"stump",
	"tree_ancient",
	"tree_apple",
	"tree_dead",
	"tree_forest",
	"tree_hive",
	"tree_oak",
	"tree_pine",
	"tree_willow",
	"windmill",
}
local Vale: { [string]: Entry } = {}
for _, name in VALE_ASSETS do
	Vale[name] = 0
end

-- Emberhollow (hub) art from the same pipeline (HUB_DESIGN.md). Hub_Ground / Hub_Border are one Model each.
-- Vale props reused in the hub (trees, bushes, rocks, Vale_Signpost) stay under Vale.*.
local HUB_ASSETS = {
	"Hub_Ground",
	"Hub_Border",
	"Hub_Fountain",
	"Hub_Waygate",
	"Hub_Spectator",
	"Hub_GuildHall",
	"Hub_Library",
	"Hub_Blacksmith",
	"Hub_TownBoard",
	"Hub_MarketStall_A",
	"Hub_MarketStall_B",
	"Hub_SellStall",
	"Hub_PlotLot",
	"Hub_House_A",
	"Hub_House_B",
	"Hub_House_C",
	"lamp_post",
	"bench",
	"barrel",
	"crate_stack",
	"sack_pile",
	"produce_cart",
	"planter",
	"well",
	"notice_board",
	"banner_pole",
	"bunting",
	"woodpile",
	"hedge",
	"fence_wood",
}
local Hub: { [string]: Entry } = {}
for _, name in HUB_ASSETS do
	Hub[name] = 0
end

-- Player tavern modular kit (TAVERN_DESIGN.md), placed from Data/TavernLayout. *_Glow parts become Neon.
local TAVERN_ASSETS = {
	"GroundWall", "GroundWindow", "GroundDoor", "BackDoor", "UpperWall", "UpperWindow", "Corner",
	"InnerWall", "InnerDoorway", "Hatch", "FloorPlank", "FloorUpper", "RoofSlope", "RoofGable",
	"RoofRidge", "Dormer", "Hearth", "Chimney", "Stairs", "StairRope", "Porch", "YardGate",
	-- Interior furniture and decor (INTERIOR_DESIGN.md)
	"DiningTable", "Chair", "Rug", "Armchair", "Dresser", "KegRack", "BarrelStack", "Planter", "WallShelf",
	"Trophy", "Tapestry", "Chandelier", "Lantern", "KitchenShelf", "PotRack", "HerbHang", "SackPile",
	"Crates", "Barrel", "WashTub",
}
local Tavern: { [string]: Entry } = {}
for _, name in TAVERN_ASSETS do
	Tavern[name] = 0
end

local Assets = {
	Food = Food,

	-- Kitchen stations, by station kind / id (see TavernBuilder).
	Stations = {
		Pan = 0 :: Entry,
		Pot = 0 :: Entry,
		Oven = 0 :: Entry,
		Fryer = 0 :: Entry,
		Smoker = 0 :: Entry,
		Pantry = 0 :: Entry,
		CuttingBoard = 0 :: Entry,
		Pass = 0 :: Entry,
		ScryingTable = 0 :: Entry,
		Ledger = 0 :: Entry,
	},

	-- Buildings and set dressing.
	Props = {
		Fountain = 0 :: Entry,
		Sign = 0 :: Entry, -- text is drawn on its largest part (front and back)
		Waygate = 0 :: Entry, -- arch only; the glowing portal plane stays
		SpectatorPlatform = 0 :: Entry,
		GuildHall = 0 :: Entry,
		Library = 0 :: Entry,
		Blacksmith = 0 :: Entry,
		Counter = 0 :: Entry,
		MarketStall = 0 :: Entry,
		SellStall = 0 :: Entry,
		Bridge = 0 :: Entry,
		ArrivalGate = 0 :: Entry,
		Dock = 0 :: Entry,
		Pawn = 0 :: Entry, -- adventurer in the field; a part named "Body" is tinted with the class colour
		LostPack = 0 :: Entry, -- bag left behind by a party wipe
		Customer = 0 :: Entry, -- tavern customer; a part named "Body" is tinted with the archetype colour
		MenuBoard = 0 :: Entry, -- the tavern's menu board (the menu text is drawn on its largest part)
	},

	-- Trees, rocks and gathering nodes.
	Nature = {
		Tree = 0 :: Entry, -- hub + Meadow
		ForestTree = 0 :: Entry, -- Whisperwood
		RiverTree = 0 :: Entry, -- Riverbend
		AncientTree = 0 :: Entry, -- Old Grove
		StandingStone = 0 :: Entry,
		Bush = 0 :: Entry,
		Warren = 0 :: Entry,
		AppleTree = 0 :: Entry,
		OakTree = 0 :: Entry,
		Mushrooms = 0 :: Entry,
		Beehive = 0 :: Entry,
		DeerTrail = 0 :: Entry,
		Cress = 0 :: Entry,
		RootPatch = 0 :: Entry, -- Meadow: wild parsnips
		HazelBush = 0 :: Entry, -- Meadow: hazelnuts
		PheasantBrush = 0 :: Entry, -- Whisperwood: pheasants + eggs
		Blackthorn = 0 :: Entry, -- Whisperwood: sloes
		TrufflePatch = 0 :: Entry, -- Old Grove
		BoarWallow = 0 :: Entry, -- Old Grove: golden boar
		LakeDock = 0 :: Entry, -- Old Grove: eel fishing on the black lake
		MoonleafGlade = 0 :: Entry, -- Old Grove
		IronbarkTree = 0 :: Entry, -- Old Grove
	},

	-- Thornwood Vale tiles, landmarks and scatter props (see VALE_ASSETS above). 0 = greybox / not placed yet.
	Vale = Vale,

	-- Emberhollow tiles, buildings, landmarks and props (see HUB_ASSETS above). 0 = greybox.
	Hub = Hub,

	-- Player tavern kit pieces (see TAVERN_ASSETS above). 0 = greybox.
	Tavern = Tavern,

	-- Monster models (Data/Monsters `asset`). Clients clone them from ReplicatedStorage.FieldModels;
	-- an AnimationController + Animator is added if the model has none. P9 adds the mini-boss.
	Monsters = {
		Slime = 0 :: Entry,
		Wolf = 0 :: Entry,
		GiantWasp = 0 :: Entry,
		RiverCrab = 0 :: Entry,
		GroveWisp = 0 :: Entry,
		MossbackBear = 0 :: Entry,
		ThornbackBoar = 0 :: Entry,
	},

	-- Sound ids (must be owned by / shared with the experience). 0 = silent.
	Sounds = {
		Sizzle = 0, -- looped; PlaybackSpeed follows pan temperature
		Boil = 0, -- looped while a pot boils
		Chop = 0, -- each cutting tap
		GradeStamp = 0, -- grade reveal sting
		Discovery = 0, -- new recipe fanfare
		Coins = 0,
	},

	-- Image ids for UI. 0 = text only.
	Icons = {
		Gold = 0,
		Reputation = 0,
		Journal = 0,
		Party = 0,
	},

	CUTS = CUTS,
}

-- "rbxassetid://<id>" for a Sounds/Icons id, or "" when unset.
function Assets.content(id: number?): string
	if not id or id == 0 then
		return ""
	end
	return "rbxassetid://" .. tostring(id)
end

return Assets
