--!strict
-- Greybox layout data. 1 stud ~= 0.28 m. North = -Z, East = +X.
-- Builders read only this table, so blocking out the map = editing numbers here.

local Hub = {
	origin = Vector3.new(0, 0, 0),
	size = Vector2.new(640, 820), -- ground extents (x, z)
	groundColor = Color3.fromRGB(106, 140, 82),
	spawn = Vector3.new(0, 1, 0), -- inside the hollow willow
	square = { center = Vector3.new(0, 0, 0), size = Vector2.new(120, 120) },
	willow = { center = Vector3.new(0, 0, 0), radius = 23, hollow = 13 }, -- towering willow, hollow base = respawn room
	fountain = { center = Vector3.new(0, 0, 490), radius = 14 },
	menuBoard = Vector3.new(0, 0, -42),
	roads = {
		-- { from, to, width } straight cobble/dirt strips
		{ a = Vector3.new(0, 0, -60), b = Vector3.new(0, 0, -193), w = 24 }, -- main road north to Waygate
		{ a = Vector3.new(60, 0, 0), b = Vector3.new(150, 0, 0), w = 20 }, -- east
		{ a = Vector3.new(-60, 0, 0), b = Vector3.new(-140, 0, 0), w = 20 }, -- west
		{ a = Vector3.new(70, 0, 60), b = Vector3.new(70, 0, 250), w = 18 }, -- south connector
		{ a = Vector3.new(-70, 0, 60), b = Vector3.new(-70, 0, 250), w = 18 },
		{ a = Vector3.new(-210, 0, 250), b = Vector3.new(210, 0, 250), w = 40 }, -- tavern street
	},
	waygate = { center = Vector3.new(0, 0, -203), width = 30, height = 34 },
	spectator = { center = Vector3.new(0, 0, -243), size = Vector3.new(80, 6, 30) },
	buildings = {
		{ id = "GuildHall", name = "Guild Hall", center = Vector3.new(190, 0, -45), size = Vector3.new(70, 30, 56), color = Color3.fromRGB(150, 110, 80), facing = "West" },
		{ id = "Library", name = "Old Library", center = Vector3.new(190, 0, 55), size = Vector3.new(56, 34, 44), color = Color3.fromRGB(120, 120, 150), facing = "West" },
		{ id = "Blacksmith", name = "Blacksmith", center = Vector3.new(-190, 0, 65), size = Vector3.new(50, 24, 44), color = Color3.fromRGB(90, 80, 80), facing = "East" },
	},
	marketStalls = {
		center = Vector3.new(-190, 0, -45),
		stalls = { Vector3.new(-25, 0, -20), Vector3.new(25, 0, -20), Vector3.new(-25, 0, 20), Vector3.new(25, 0, 20) },
		sellStall = Vector3.new(0, 0, 0),
	},
	-- 6 plots in a 3x2 grid along the tavern street (z = 250). Row 1 faces south, row 2 north.
	plotSize = 120,
	plots = {
		{ center = Vector3.new(-140, 0, 170), facing = "South" },
		{ center = Vector3.new(0, 0, 170), facing = "South" },
		{ center = Vector3.new(140, 0, 170), facing = "South" },
		{ center = Vector3.new(-140, 0, 330), facing = "North" },
		{ center = Vector3.new(0, 0, 330), facing = "North" },
		{ center = Vector3.new(140, 0, 330), facing = "North" },
	},
}

export type Signpost = { pos: Vector3, text: string?, zone: string? }

-- Thornwood Vale sits far east of the hub in the same place.
local VALE = Vector3.new(4000, 0, 0)

local Vale = {
	origin = VALE,
	size = Vector2.new(2000, 2000),
	mapCell = 100, -- Overview Map fog-of-war cell (studs); scouted keys are "c<ix>_<iz>" from the NW corner
	groundColor = Color3.fromRGB(96, 128, 70),
	arrival = VALE + Vector3.new(0, 0, 900), -- south edge
	arrivalGate = VALE + Vector3.new(0, 0, 930), -- return arch, just behind the arrival point
	-- Signposts (text set by ValeBuilder). zone = sign at that zone's south edge (text = zone name + levels).
	signposts = {
		{ pos = VALE + Vector3.new(-30, 0, 360), text = "<- Whisperwood" },
		{ pos = VALE + Vector3.new(30, 0, 360), text = "Riverbend ->" },
		{ pos = VALE + Vector3.new(0, 0, 320), text = "Old Grove (danger)" },
		{ pos = VALE + Vector3.new(24, 0, 880), text = "Meadow Edge (safe)" },
		{ pos = VALE + Vector3.new(-500, 0, 280), zone = "Whisperwood" },
		{ pos = VALE + Vector3.new(500, 0, 280), zone = "Riverbend" },
		{ pos = VALE + Vector3.new(14, 0, -320), zone = "OldGrove" }, -- beside the north road, not on it
	} :: { Signpost },
	-- Zones are axis-aligned rectangles (center, size) in world space.
	zones = {
		MeadowEdge = { center = VALE + Vector3.new(0, 0, 650), size = Vector2.new(1400, 700), tint = Color3.fromRGB(150, 200, 110) },
		Whisperwood = { center = VALE + Vector3.new(-500, 0, 0), size = Vector2.new(1000, 600), tint = Color3.fromRGB(50, 100, 60) },
		Riverbend = { center = VALE + Vector3.new(500, 0, 0), size = Vector2.new(1000, 600), tint = Color3.fromRGB(80, 140, 190) },
		OldGrove = { center = VALE + Vector3.new(0, 0, -650), size = Vector2.new(2000, 700), tint = Color3.fromRGB(70, 50, 90) },
	},
	roads = {
		{ a = VALE + Vector3.new(0, 0, 900), b = VALE + Vector3.new(0, 0, 350), w = 20 },
		{ a = VALE + Vector3.new(0, 0, 350), b = VALE + Vector3.new(-450, 0, 50), w = 16 },
		{ a = VALE + Vector3.new(0, 0, 350), b = VALE + Vector3.new(450, 0, 50), w = 16 },
		{ a = VALE + Vector3.new(0, 0, 350), b = VALE + Vector3.new(0, 0, -450), w = 16 },
	},
	river = { x = VALE.X + 520, zFrom = VALE.Z - 300, zTo = VALE.Z + 300, width = 50 },
	bridge = VALE + Vector3.new(520, 0, 0),
	bridgeGap = 12, -- half-width of the dry passage the river water volumes leave at the bridge
	fishingSpots = {
		VALE + Vector3.new(490, 0, -220), VALE + Vector3.new(550, 0, -90),
		VALE + Vector3.new(490, 0, 110), VALE + Vector3.new(550, 0, 240),
	},
	-- ===== BEGIN GENERATED (tools/gen_monsters.py) =====
	lairs = {
		{ id = "goblin_burrow", name = "Goblin Burrow", zone = "MeadowEdge", pos = VALE + Vector3.new(-450, 0, 720), boss = "snaggletooth", world = false },
		{ id = "jelly_pond", name = "Jelly Pond", zone = "MeadowEdge", pos = VALE + Vector3.new(400, 0, 560), boss = "jellyking_plop", world = false },
		{ id = "old_reds_den", name = "Old Red's Den", zone = "MeadowEdge", pos = VALE + Vector3.new(-300, 0, 420), boss = "old_red", world = false },
		{ id = "briar_heart", name = "The Briar Heart", zone = "MeadowEdge", pos = VALE + Vector3.new(330, 0, 780), boss = "mother_briar", world = true },
		{ id = "wasp_hollow", name = "Wasp Hollow", zone = "Whisperwood", pos = VALE + Vector3.new(-250, 0, -150), boss = "queen_vespa", world = false },
		{ id = "ashfangs_ridge", name = "Ashfang's Ridge", zone = "Whisperwood", pos = VALE + Vector3.new(-800, 0, 150), boss = "ashfang", world = false },
		{ id = "skargs_hollow", name = "Skarg's Hollow", zone = "Whisperwood", pos = VALE + Vector3.new(-650, 0, -200), boss = "skarg", world = false },
		{ id = "webbed_glade", name = "The Webbed Glade", zone = "Whisperwood", pos = VALE + Vector3.new(-300, 0, 190), boss = "silkmother_vyra", world = false },
		{ id = "thornback_wallow", name = "The Thornback Wallow", zone = "Whisperwood", pos = VALE + Vector3.new(-850, 0, -130), boss = "old_tusk", world = false },
		{ id = "hollowhorns_moonglade", name = "Hollowhorn's Moonglade", zone = "Whisperwood", pos = VALE + Vector3.new(-560, 0, -250), boss = "hollowhorn", world = true },
		{ id = "redhand_camp", name = "Redhand Camp", zone = "Riverbend", pos = VALE + Vector3.new(800, 0, -150), boss = "redhand_rafe", world = false },
		{ id = "mudclaw_shallows", name = "Mudclaw Shallows", zone = "Riverbend", pos = VALE + Vector3.new(610, 0, -40), boss = "mudclaw", world = false },
		{ id = "gars_pool", name = "Gar's Pool", zone = "Riverbend", pos = VALE + Vector3.new(580, 0, -250), boss = "gar", world = false },
		{ id = "snapjaws_deep", name = "Snapjaw's Deep", zone = "Riverbend", pos = VALE + Vector3.new(620, 0, 200), boss = "old_snapjaw", world = true },
		{ id = "orc_palisade", name = "The Orc Palisade", zone = "OldGrove", pos = VALE + Vector3.new(-600, 0, -600), boss = "brakka", world = false },
		{ id = "ruined_chapel", name = "The Ruined Chapel", zone = "OldGrove", pos = VALE + Vector3.new(-300, 0, -480), boss = "sir_aldric", world = false },
		{ id = "lantern_glade", name = "Lantern Glade", zone = "OldGrove", pos = VALE + Vector3.new(250, 0, -520), boss = "lanternbearer", world = false },
		{ id = "moss_bridge", name = "Moss Bridge", zone = "OldGrove", pos = VALE + Vector3.new(650, 0, -480), boss = "grogg", world = false },
		{ id = "barrow_hill", name = "Barrow Hill", zone = "OldGrove", pos = VALE + Vector3.new(-800, 0, -850), boss = "skarn", world = false },
		{ id = "thornfathers_heart", name = "Thornfather's Heart", zone = "OldGrove", pos = VALE + Vector3.new(-250, 0, -750), boss = "thornfather", world = true },
		{ id = "ironjaw_war_camp", name = "The Ironjaw War Camp", zone = "OldGrove", pos = VALE + Vector3.new(700, 0, -880), boss = "gorgrim_ironjaw", world = true },
	},
	-- ===== END GENERATED =====
	lake = { center = VALE + Vector3.new(380, 0, -700), radius = 90 },
	bossArena = { center = VALE + Vector3.new(-250, 0, -750), radius = 80 },
}

return { Hub = Hub, Vale = Vale }
