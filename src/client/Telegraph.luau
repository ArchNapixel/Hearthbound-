--!strict
-- Red ground marks that warn where a monster's skill is about to land (cone or dash lane). They fill in over the windup,
-- flash on impact and fade. Purely visual: the server decides who is hit, from the same shape (MonsterService.castHit).

local RunService = game:GetService("RunService")

local Telegraph = {}

local COLOR = Color3.fromRGB(255, 70, 50)
local T_START, T_END, T_FLASH = 0.8, 0.35, 0.12 -- part transparency: when it appears, when it lands, after the flash fades
local ARC_STEP = 12 -- degrees per triangle of a cone
local LIFT = 0.2 -- studs above the ground

local function mark(parent: Instance, size: Vector3, cf: CFrame, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = COLOR
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- A flat triangle from two wedges (a, b, c all at the same height).
local function triangle(parent: Instance, a: Vector3, b: Vector3, c: Vector3, out: { BasePart })
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	for i = 1, 2 do
		local w = Instance.new("WedgePart")
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, false
		w.Material = Enum.Material.Neon
		w.Color = COLOR
		w.Transparency = 1
		if i == 1 then
			w.Size = Vector3.new(0.05, height, math.abs(ab:Dot(back)))
			w.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
		else
			w.Size = Vector3.new(0.05, height, math.abs(ac:Dot(back)))
			w.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
		end
		w.Parent = parent
		table.insert(out, w)
	end
end

-- The point on the ground under `at`, lifted a little. The marks are built from points like this (not one flat height), so
-- they follow slopes instead of sinking into them.
local function ground(at: Vector3, fallbackY: number): Vector3
	local hit = workspace:Raycast(Vector3.new(at.X, fallbackY + 30, at.Z), Vector3.new(0, -80, 0))
	return Vector3.new(at.X, (if hit then hit.Position.Y else fallbackY) + LIFT, at.Z)
end

-- Fill over `seconds`, then flash and fade; destroys the parts itself.
local function animate(parts: { BasePart }, root: Instance, seconds: number)
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		local tr
		if t < seconds then
			tr = T_START + (T_END - T_START) * (t / seconds)
		elseif t < seconds + T_FLASH then
			tr = T_END * (1 - (t - seconds) / T_FLASH) -- flash to solid at the moment of impact
		elseif t < seconds + T_FLASH + 0.25 then
			tr = (t - seconds - T_FLASH) / 0.25
		else
			conn:Disconnect()
			root:Destroy()
			return
		end
		for _, p in parts do
			p.Transparency = tr
		end
	end)
end

-- A cone in front of `origin` (flat unit `dir`): `arc` degrees wide, `reach` long.
function Telegraph.Arc(parent: Instance, origin: Vector3, dir: Vector3, reach: number, arc: number, seconds: number)
	local root = Instance.new("Folder")
	root.Name = "Telegraph"
	local o = ground(origin, origin.Y)
	local base = math.atan2(dir.X, dir.Z)
	local half = math.rad(arc) / 2
	local steps = math.max(1, math.ceil(arc / ARC_STEP))
	local parts: { BasePart } = {}
	local prev = ground(o + Vector3.new(math.sin(base - half), 0, math.cos(base - half)) * reach, o.Y)
	for i = 1, steps do
		local a = base - half + (2 * half) * i / steps
		local nxt = ground(o + Vector3.new(math.sin(a), 0, math.cos(a)) * reach, o.Y)
		triangle(root, o, prev, nxt, parts)
		prev = nxt
	end
	root.Parent = parent
	animate(parts, root, seconds)
end

-- A dash lane: `length` from `origin` along `dir`, `width` across.
function Telegraph.Lane(parent: Instance, origin: Vector3, dir: Vector3, length: number, width: number, seconds: number)
	local root = Instance.new("Folder")
	root.Name = "Telegraph"
	local o = ground(origin, origin.Y)
	local e = ground(o + dir * length, o.Y) -- tilt the lane along the slope between its ends
	local p = mark(root, Vector3.new(width, 0.1, (e - o).Magnitude), CFrame.lookAt((o + e) / 2, e))
	root.Parent = parent
	animate({ p :: BasePart }, root, seconds)
end

return Telegraph
