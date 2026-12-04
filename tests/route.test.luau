-- Run: luau tests/route.test.luau   (straight-line moves avoid the river and the lake; no Studio needed)
local Route = require("../src/shared/Expedition/Route")

-- Same shape as WorldLayout.Vale (origin 4000, 0): river at x 4520, bridge at z 0, lake at (4380, -700).
local W = { riverX = 4520, riverW = 50, riverZ0 = -300, riverZ1 = 300, bridgeZ = 0, gap = 12, lakeX = 4380, lakeZ = -700, lakeR = 90 }

local function wet(x, z)
	if math.abs(x - W.riverX) < W.riverW / 2 and z > W.riverZ0 and z < W.riverZ1 and math.abs(z - W.bridgeZ) >= W.gap then
		return true
	end
	return (x - W.lakeX) ^ 2 + (z - W.lakeZ) ^ 2 < W.lakeR ^ 2
end

-- Walks the whole route in 1-stud steps; returns true if any step is in the water.
local function crossesWater(ax, az, pts)
	local px, pz = ax, az
	for _, q in pts do
		local dx, dz = q[1] - px, q[2] - pz
		local n = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz)))
		for i = 0, n do
			if wet(px + dx * i / n, pz + dz * i / n) then
				return true
			end
		end
		px, pz = q[1], q[2]
	end
	return false
end

-- Same bank: straight line, a single waypoint.
local r = Route.plan(4300, 100, 4400, -150, W)
assert(#r == 1 and r[1][1] == 4400 and r[1][2] == -150, "same bank goes straight")

-- Across the river away from the bridge: detours over the bridge, ends at the target.
r = Route.plan(4450, 200, 4600, 180, W)
assert(#r == 3, "river crossing adds two bridge points, got " .. #r)
assert(r[1][2] == 0 and r[2][2] == 0 and r[1][1] < W.riverX and r[2][1] > W.riverX, "bridge points on each bank in the right order")
assert(r[3][1] == 4600 and r[3][2] == 180, "ends at the target")
assert(not crossesWater(4450, 200, r), "river route stays dry")

-- East to west works too.
r = Route.plan(4600, -250, 4430, -100, W)
assert(r[1][1] > W.riverX and r[2][1] < W.riverX, "east bank first when starting east")
assert(not crossesWater(4600, -250, r), "east-west route stays dry")

-- Crossing on the bridge itself, or past the river's end: no detour.
assert(#Route.plan(4450, 2, 4600, -3, W) == 1, "already on the bridge line")
assert(#Route.plan(4450, 400, 4600, 420, W) == 1, "beyond the river's north end")

-- Through the lake: skirts the shore, every step dry.
r = Route.plan(4380, -560, 4380, -840, W)
assert(#r > 2, "lake detour adds shore points")
assert(not crossesWater(4380, -560, r), "lake route stays dry")
r = Route.plan(4250, -700, 4510, -690, W)
assert(not crossesWater(4250, -700, r), "lake route west-east stays dry")

-- Random fuzz: any two dry points in the eastern half are joined by a dry route.
local seed = 4242
local function rnd(a, b)
	seed = (seed * 1103515245 + 12345) % 2147483648
	return a + (b - a) * seed / 2147483648
end
local tested = 0
while tested < 400 do
	local ax, az, bx, bz = rnd(4150, 4900), rnd(-950, 400), rnd(4150, 4900), rnd(-950, 400)
	if not wet(ax, az) and not wet(bx, bz) and math.abs(ax - W.riverX) > 30 and math.abs(bx - W.riverX) > 30 then
		tested += 1
		local pts = Route.plan(ax, az, bx, bz, W)
		assert(pts[#pts][1] == bx and pts[#pts][2] == bz, "route ends at the target")
		assert(not crossesWater(ax, az, pts), string.format("wet route %.0f,%.0f -> %.0f,%.0f", ax, az, bx, bz))
	end
end

print("route tests passed")
