--!strict
-- Greybox layout data. 1 stud ~= 0.28 m. North = -Z, East = +X.
-- Builders read only this table, so blocking out the map = editing numbers here.

local Hub = {
	origin = Vector3.new(0, 0, 0),
	size = Vector2.new(640, 820), -- ground extents (x, z)
	groundColor = Color3.fromRGB(106, 140, 82),
	spawn = Vector3.new(0, 1, 24),
	square = { center = Vector3.new(0, 0, 0), size = Vector2.new(120, 120) },
	fountain = { center = Vector3.new(0, 0, 0), radius = 14 },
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
	lake = { center = VALE + Vector3.new(380, 0, -700), radius = 90 },
	bossArena = { center = VALE + Vector3.new(-250, 0, -750), radius = 80 },
}

return { Hub = Hub, Vale = Vale }
