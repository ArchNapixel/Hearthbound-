--!strict
-- Thornwood Vale zones. Geometry (centre/size) lives in WorldLayout.Vale.zones under the same id.
-- nodes: gathering nodes ValeBuilder scatters inside the zone (placement "river" = along the river
-- banks, "fishing" = WorldLayout fishing spots). kind maps to a party focus (Hunt/Forage/Fish/Chop).
-- lighting is applied on the client by ZoneLightingController when a player is inside the zone.
-- monsters: kinds (Data/Monsters ids) MonsterService spawns near parties in the zone, up to cap alive.
-- PvP flags are read in P7. New nodes go at the END of a zone's list: node ids are <zone>:<index>:<n>.

export type NodeSpec = { kind: string, loot: string, count: number, respawn: number, placement: string?, model: string }
export type Lighting = { clockTime: number, brightness: number, ambient: Color3, outdoorAmbient: Color3, density: number, haze: number, color: Color3, decay: Color3 }
export type Zone = {
	id: string,
	name: string,
	tier: number,
	levels: { number },
	safe: boolean,
	dispatchable: boolean,
	lighting: Lighting,
	trees: number, -- decorative trees scattered by ValeBuilder
	treeScale: { number },
	treeColor: Color3,
	treeAsset: string, -- Data/Assets name used for this zone's decorative trees
	nodes: { NodeSpec },
	monsters: { cap: number, kinds: { string } },
}

local list: { Zone } = {
	{
		id = "MeadowEdge", name = "Meadow Edge", tier = 1, levels = { 1, 8 }, safe = true, dispatchable = true,
		lighting = { clockTime = 14, brightness = 2.4, ambient = Color3.fromRGB(80, 70, 60), outdoorAmbient = Color3.fromRGB(150, 140, 120), density = 0.25, haze = 1, color = Color3.fromRGB(255, 230, 200), decay = Color3.fromRGB(210, 170, 120) },
		trees = 35, treeScale = { 0.8, 1.2 }, treeColor = Color3.fromRGB(90, 150, 70), treeAsset = "Nature.Tree",
		nodes = {
			{ kind = "Forage", loot = "meadow_herbs", count = 26, respawn = 75, model = "Bush" },
			{ kind = "Hunt", loot = "meadow_warren", count = 10, respawn = 120, model = "Warren" },
			{ kind = "Chop", loot = "apple_tree", count = 14, respawn = 150, model = "AppleTree" },
			{ kind = "Forage", loot = "field_roots", count = 12, respawn = 90, model = "RootPatch" },
			{ kind = "Forage", loot = "hazel_thicket", count = 10, respawn = 100, model = "HazelBush" },
		},
		monsters = { cap = 4, kinds = { "slime" } },
	},
	{
		id = "Whisperwood", name = "Whisperwood", tier = 2, levels = { 8, 18 }, safe = false, dispatchable = true,
		lighting = { clockTime = 15.5, brightness = 1.4, ambient = Color3.fromRGB(50, 60, 50), outdoorAmbient = Color3.fromRGB(90, 110, 90), density = 0.45, haze = 2, color = Color3.fromRGB(170, 200, 170), decay = Color3.fromRGB(90, 120, 90) },
		trees = 140, treeScale = { 1.2, 1.9 }, treeColor = Color3.fromRGB(45, 95, 55), treeAsset = "Nature.ForestTree",
		nodes = {
			{ kind = "Forage", loot = "mushrooms", count = 18, respawn = 100, model = "Mushrooms" },
			{ kind = "Forage", loot = "beehive", count = 7, respawn = 180, model = "Beehive" },
			{ kind = "Hunt", loot = "deer_trail", count = 7, respawn = 200, model = "DeerTrail" },
			{ kind = "Chop", loot = "oak_tree", count = 18, respawn = 160, model = "OakTree" },
			{ kind = "Hunt", loot = "pheasant_brush", count = 8, respawn = 160, model = "PheasantBrush" },
			{ kind = "Forage", loot = "blackthorn", count = 12, respawn = 100, model = "Blackthorn" },
		},
		monsters = { cap = 6, kinds = { "wolf", "giant_wasp" } },
	},
	{
		id = "Riverbend", name = "Riverbend", tier = 2, levels = { 8, 18 }, safe = false, dispatchable = true,
		lighting = { clockTime = 13, brightness = 2.0, ambient = Color3.fromRGB(70, 75, 85), outdoorAmbient = Color3.fromRGB(130, 140, 160), density = 0.3, haze = 1.5, color = Color3.fromRGB(210, 225, 240), decay = Color3.fromRGB(140, 160, 190) },
		trees = 40, treeScale = { 0.9, 1.4 }, treeColor = Color3.fromRGB(70, 130, 80), treeAsset = "Nature.RiverTree",
		nodes = {
			{ kind = "Fish", loot = "fishing_spot", count = 4, respawn = 90, placement = "fishing", model = "Dock" },
			{ kind = "Forage", loot = "watercress_bed", count = 12, respawn = 80, placement = "river", model = "Cress" },
		},
		monsters = { cap = 4, kinds = { "river_crab" } },
	},
	{
		id = "OldGrove", name = "Old Grove", tier = 3, levels = { 18, 30 }, safe = false, dispatchable = true,
		lighting = { clockTime = 17.8, brightness = 0.8, ambient = Color3.fromRGB(40, 35, 55), outdoorAmbient = Color3.fromRGB(60, 55, 80), density = 0.6, haze = 3, color = Color3.fromRGB(120, 110, 150), decay = Color3.fromRGB(60, 50, 80) },
		trees = 26, treeScale = { 3, 4.5 }, treeColor = Color3.fromRGB(40, 60, 50), treeAsset = "Nature.AncientTree",
		nodes = {
			{ kind = "Forage", loot = "truffle_patch", count = 8, respawn = 200, model = "TrufflePatch" },
			{ kind = "Hunt", loot = "boar_wallow", count = 5, respawn = 240, model = "BoarWallow" },
			{ kind = "Fish", loot = "black_lake", count = 4, respawn = 120, placement = "lake", model = "LakeDock" },
			{ kind = "Forage", loot = "moonleaf_glade", count = 10, respawn = 150, model = "MoonleafGlade" },
			{ kind = "Chop", loot = "ironbark_tree", count = 10, respawn = 200, model = "IronbarkTree" },
		},
		monsters = { cap = 5, kinds = { "grove_wisp", "mossback_bear" } },
	},
}

local byId: { [string]: Zone } = {}
for _, z in list do
	byId[z.id] = z
end
return { list = list, byId = byId }
