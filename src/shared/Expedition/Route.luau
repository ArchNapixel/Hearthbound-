--!strict
-- PURE water avoidance for straight-line moves in Thornwood Vale: chases, flights, revives and the
-- fallback when PathfindingService finds no route. A move that would cross the river goes over the
-- bridge; a move that would cut through the lake follows its shore. No Roblox APIs (tested by
-- tests/route.test.luau): points are { x, z } pairs and the caller converts them to Vector3.

export type Water = {
	riverX: number, -- river centre line (it runs north-south)
	riverW: number,
	riverZ0: number, -- river extent along Z
	riverZ1: number,
	bridgeZ: number,
	gap: number, -- half-width of the dry passage at the bridge
	lakeX: number,
	lakeZ: number,
	lakeR: number,
}

local Route = {}

Route.BANK = 14 -- studs past the river's edge where a crossing lines up with the bridge
Route.SHORE = 22 -- extra radius when walking around the lake
local STEP = math.pi / 4 -- arc step around the lake (keeps every chord clear of the water)

-- Points on a circle of radius R + SHORE from a's bearing to b's bearing (the short way round),
-- when the segment a->b passes through the lake. Empty when it doesn't.
local function lakeDetour(ax: number, az: number, bx: number, bz: number, w: Water): { { number } }
	local dx, dz = bx - ax, bz - az
	local len2 = dx * dx + dz * dz
	local t = if len2 > 0 then math.clamp(((w.lakeX - ax) * dx + (w.lakeZ - az) * dz) / len2, 0, 1) else 0
	local cx, cz = ax + dx * t - w.lakeX, az + dz * t - w.lakeZ
	if cx * cx + cz * cz >= (w.lakeR + 4) ^ 2 then
		return {}
	end
	local r = w.lakeR + Route.SHORE
	local a0 = math.atan2(az - w.lakeZ, ax - w.lakeX)
	local a1 = math.atan2(bz - w.lakeZ, bx - w.lakeX)
	local delta = a1 - a0
	if delta > math.pi then
		delta -= 2 * math.pi
	elseif delta < -math.pi then
		delta += 2 * math.pi
	end
	local n = math.max(1, math.ceil(math.abs(delta) / STEP))
	local out = {}
	for i = 0, n do
		local a = a0 + delta * i / n
		table.insert(out, { w.lakeX + math.cos(a) * r, w.lakeZ + math.sin(a) * r })
	end
	return out
end

local function append(dst: { { number } }, src: { { number } })
	for _, q in src do
		table.insert(dst, q)
	end
end

-- The two bridge-head points when the segment a->b would cross the river, else nil.
local function bridgeHeads(ax: number, az: number, bx: number, bz: number, w: Water): ({ number }?, { number }?)
	local half = w.riverW / 2
	local sa, sb = ax - w.riverX, bx - w.riverX
	if (sa < 0) == (sb < 0) or bx == ax then
		return nil, nil
	end
	-- The Z span the segment covers while it is over the river's width.
	local function zAt(x: number): number
		return az + (bz - az) * math.clamp((x - ax) / (bx - ax), 0, 1)
	end
	local z1, z2 = zAt(w.riverX - half), zAt(w.riverX + half)
	local lo, hi = math.min(z1, z2), math.max(z1, z2)
	local overRiver = hi > w.riverZ0 - 4 and lo < w.riverZ1 + 4
	local onBridge = lo > w.bridgeZ - w.gap + 3 and hi < w.bridgeZ + w.gap - 3
	if not overRiver or onBridge then
		return nil, nil
	end
	local s = if sa < 0 then -1 else 1
	return { w.riverX + s * (half + Route.BANK), w.bridgeZ }, { w.riverX - s * (half + Route.BANK), w.bridgeZ }
end

local function plan(ax: number, az: number, bx: number, bz: number, w: Water, depth: number): { { number } }
	if depth > 6 then
		return { { bx, bz } }
	end
	local h1, h2 = bridgeHeads(ax, az, bx, bz, w)
	if h1 and h2 then
		-- Walk to the near bridge head, cross (the deck is dry), then on to b.
		local out = plan(ax, az, h1[1], h1[2], w, depth + 1)
		append(out, plan(h1[1], h1[2], h2[1], h2[2], w, depth + 1))
		append(out, plan(h2[1], h2[2], bx, bz, w, depth + 1))
		return out
	end
	local arc = lakeDetour(ax, az, bx, bz, w)
	if #arc > 0 then
		-- Shore chords are dry; the legs onto and off the shore are checked again.
		local out = plan(ax, az, arc[1][1], arc[1][2], w, depth + 1)
		for i = 2, #arc do
			table.insert(out, arc[i])
		end
		append(out, plan(arc[#arc][1], arc[#arc][2], bx, bz, w, depth + 1))
		return out
	end
	return { { bx, bz } }
end

-- Waypoints from a to b (b is always the last one) that stay out of the river and the lake.
function Route.plan(ax: number, az: number, bx: number, bz: number, w: Water): { { number } }
	return plan(ax, az, bx, bz, w, 0)
end

return Route
