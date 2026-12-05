--!strict
-- Default tavern shell (TAVERN_DESIGN.md): one entry per kit piece ("Tavern.<piece>" in Data/Assets),
-- placed by TavernBuilder. This is the only place piece positions live; the build feature will later
-- edit a per-player copy of this list.
--
-- Tavern-local frame: -Z faces the street, +Z is the back wall. Footprint 84 x 72 on a 6-stud grid.
-- x, z: the piece's anchor (wall pieces sit centred on their grid edge, floors on their tile centre).
-- rot: degrees about Y; 0 = the piece's outward face looks at -Z (the street).
-- storey: 0 = ground (base y 1), 1 = upper (base y 17), 2 = roof (eaves at y 33).

export type Entry = { piece: string, x: number, z: number, rot: number, storey: number }

local W2, D2 = 42, 36 -- half width / depth
local list: { Entry } = {}

local function add(piece: string, x: number, z: number, rot: number, storey: number)
	table.insert(list, { piece = piece, x = x, z = z, rot = rot, storey = storey })
end

-- Wall cells along one side: `win` cells get windows, `skip` cells are left for doors.
local function side(storey: number, prefix: string, fixed: number, alongX: boolean, rot: number, win: { [number]: boolean }, skip: { [number]: boolean }?)
	local half = if alongX then W2 else D2
	for c = -half + 3, half - 3, 6 do
		if not (skip and skip[c]) then
			local piece = prefix .. (if win[c] then "Window" else "Wall")
			if alongX then
				add(piece, c, fixed, rot, storey)
			else
				add(piece, fixed, c, rot, storey)
			end
		end
	end
end

-- Ground storey. The hearth takes west cells z -15 / -9; the stairs run along the east wall.
side(0, "Ground", -D2, true, 0, { [-33] = true, [-21] = true, [-9] = true, [21] = true, [33] = true }, { [-3] = true, [3] = true })
add("GroundDoor", 0, -D2, 0, 0)
side(0, "Ground", D2, true, 180, { [-27] = true, [-9] = true, [9] = true }, { [33] = true })
add("BackDoor", 33, D2, 180, 0)
side(0, "Ground", -W2, false, 90, { [-27] = true, [3] = true, [27] = true })
side(0, "Ground", W2, false, -90, { [-27] = true, [27] = true })

-- Upper storey (jettied, locked for now).
local upperX = { [-33] = true, [-21] = true, [-9] = true, [9] = true, [21] = true, [33] = true }
side(1, "Upper", -D2, true, 0, upperX)
side(1, "Upper", D2, true, 180, upperX)
side(1, "Upper", -W2, false, 90, { [-27] = true, [9] = true, [27] = true })
side(1, "Upper", W2, false, -90, { [-27] = true, [-9] = true, [9] = true, [27] = true })

for _, x in { -W2, W2 } do
	for _, z in { -D2, D2 } do
		add("Corner", x, z, 0, 0)
	end
end

-- Kitchen partition at z = 12: doorway at the west end, the Pass hatch in the middle.
for x = -W2 + 3, W2 - 3, 6 do
	add(if x == -39 then "InnerDoorway" elseif math.abs(x) <= 15 then "Hatch" else "InnerWall", x, 12, 0, 0)
end

-- Floors (12 x 12 tiles). The upper slab is the ground floor's ceiling; open over the stairs.
for x = -W2 + 6, W2 - 6, 12 do
	for z = -D2 + 6, D2 - 6, 12 do
		add("FloorPlank", x, z, 0, 0)
		if not (x == 36 and math.abs(z) == 6) then
			add("FloorUpper", x, z, 0, 1)
		end
	end
end

-- Roof: ridge along X, 7 strips per side, gable ends, two street-side dormers.
for x = -W2 + 6, W2 - 6, 12 do
	add("RoofSlope", x, -D2, 0, 2)
	add("RoofSlope", x, D2, 180, 2)
	add("RoofRidge", x, 0, 0, 2)
end
add("RoofGable", -W2, 0, 90, 2)
add("RoofGable", W2, 0, -90, 2)
add("Dormer", -18, -24, 0, 2)
add("Dormer", 18, -24, 0, 2)

-- Features.
add("Hearth", -W2, -12, 90, 0)
add("Chimney", -W2, -12, 90, 0)
add("Stairs", 39, 0, 0, 0) -- z -12..12, up toward the back
add("StairRope", 39, -13, 0, 0)
add("Porch", 0, -D2, 0, 0)

-- Interior furniture and decor (INTERIOR_DESIGN.md). Dining tables and chairs are not here: their count
-- follows the seat upgrades (TavernBuilder.tableAt). Keep clear: the customers' aisle (z -31, x 0..-17),
-- the gaps beside the table columns, the kitchen doorway (x -39), the Pass and the back door (x 33).
-- Wall-backed rot: west wall 90, east wall -90, front wall 0, back wall 180; partition: 180 dining side, 0 kitchen side.
-- Dining room
add("Rug", -32, -12, 0, 0) -- in front of the hearth
add("Armchair", -31, -15, -90, 0)
add("Armchair", -31, -9, -90, 0)
add("Trophy", -W2, -12, 90, 0)
add("Dresser", -27, 12, 180, 0)
add("KegRack", 25, 12, 180, 0)
add("BarrelStack", 37, -31, 0, 0)
add("Planter", -39, -33, 0, 0)
add("Planter", 33, -17, 0, 0)
add("WallShelf", -27, -D2, 0, 0)
add("WallShelf", 27, -D2, 0, 0)
add("Tapestry", W2, -21, -90, 0)
add("Tapestry", -W2, -3, 90, 0)
for _, x in { -24, 0, 24 } do
	add("Chandelier", x, -12, 0, 0)
end
-- Kitchen
add("Lantern", 0, 24, 0, 0)
add("KitchenShelf", -18, D2, 180, 0)
add("KitchenShelf", 21, D2, 180, 0)
add("KitchenShelf", -27, 12, 0, 0)
add("KitchenShelf", 27, 12, 0, 0)
add("PotRack", -6, 27, 0, 0) -- over the pans and pot
add("HerbHang", -30, 22, 0, 0)
add("HerbHang", 30, 22, 0, 0)
add("WashTub", -W2, 22, 90, 0)
add("Crates", 38, 17, 0, 0)
add("Barrel", 39, 24, 0, 0)
add("SackPile", 39, 32, 0, 0)

return {
	SIZE = Vector3.new(W2 * 2, 58, D2 * 2),
	STOREY = 16,
	list = list,
}
