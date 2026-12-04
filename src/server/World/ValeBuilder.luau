--!strict
-- Builds Thornwood Vale from WorldLayout.Vale + Zones: zone ground tints, roads, river (+ bridge),
-- fishing docks, lake, boss arena, signposts, decorative trees and gathering nodes.
-- Props, trees and nodes go through AssetLoader (registry art if present, else greybox).
-- Water volumes carry a PathfindingModifier labelled "Water" so adventurer paths avoid them
-- (and cross the river on the bridge).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Greybox = require(script.Parent.Greybox)
local AssetLoader = require(script.Parent.AssetLoader)
local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout).Vale
local Zones = require(ReplicatedStorage.Shared.Data.Zones)

local ZoneRects: { [string]: { center: Vector3, size: Vector2, tint: Color3 } } = Layout.zones :: any

export type Node = {
	id: string,
	zone: string,
	kind: string,
	loot: string,
	respawn: number,
	pos: Vector3,
	marker: Instance, -- faded (AssetLoader.Fade) while the node regrows
}

local WATER = Color3.fromRGB(70, 130, 190)
local DIRT = Color3.fromRGB(140, 110, 75)
local STONE = Color3.fromRGB(120, 120, 125)
local WOOD = Color3.fromRGB(120, 85, 55)

local ValeBuilder = {}

local function distToSegment(p: Vector3, a: Vector3, b: Vector3): number
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
	local t = math.clamp(ap:Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
	return (ap - ab * t).Magnitude
end

local function nearRoad(p: Vector3, margin: number): boolean
	for _, r in Layout.roads do
		if distToSegment(p, r.a, r.b) < r.w / 2 + margin then
			return true
		end
	end
	return false
end

local function inWater(p: Vector3, margin: number): boolean
	local rv = Layout.river
	if math.abs(p.X - rv.x) < rv.width / 2 + margin and p.Z > rv.zFrom - margin and p.Z < rv.zTo + margin then
		return true
	end
	local lk = Layout.lake
	return Vector3.new(p.X - lk.center.X, 0, p.Z - lk.center.Z).Magnitude < lk.radius + margin
end

ValeBuilder.inWater = inWater
ValeBuilder.BRIDGE_GAP = 12 -- half-width of the dry passage the river volumes leave at the bridge

-- Zone id whose rectangle contains p (nil outside every zone).
function ValeBuilder.zoneAt(p: Vector3): string?
	for id, z in ZoneRects do
		if math.abs(p.X - z.center.X) <= z.size.X / 2 and math.abs(p.Z - z.center.Z) <= z.size.Y / 2 then
			return id
		end
	end
	return nil
end

local function waterBlock(parent: Instance, name: string, size: Vector3, cf: CFrame)
	-- Invisible volume tall enough to cover walking height; paths treat it as impassable.
	local b = Greybox.part(parent, name, size, cf, WATER)
	b.Transparency = 1
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	local mod = Instance.new("PathfindingModifier")
	mod.Label = "Water"
	mod.Parent = b
end

-- Greybox node visuals by model name. Returns the model and the "marker" part that dims while
-- the node regrows.
local function greyboxNode(parent: Instance, model: string, pos: Vector3): (Model, BasePart)
	local m = Greybox.model(parent, model)
	local marker: BasePart
	if model == "Bush" then
		marker = Greybox.part(m, "Marker", Vector3.new(5, 4, 5), CFrame.new(pos + Vector3.new(0, 2, 0)), Color3.fromRGB(80, 150, 70), Enum.Material.Grass, Enum.PartType.Ball)
	elseif model == "Warren" then
		marker = Greybox.part(m, "Marker", Vector3.new(7, 2, 7), CFrame.new(pos + Vector3.new(0, 0.6, 0)), Color3.fromRGB(120, 95, 65), Enum.Material.Ground, Enum.PartType.Ball)
	elseif model == "AppleTree" or model == "OakTree" then
		local t = Greybox.tree(m, pos, if model == "OakTree" then 1.5 else 1, if model == "OakTree" then Color3.fromRGB(55, 110, 55) else Color3.fromRGB(90, 150, 70))
		local canopy = t:FindFirstChild("Canopy")
		marker = if canopy and canopy:IsA("BasePart") then canopy else assert(AssetLoader.LargestPart(t))
		if model == "AppleTree" then
			for i = 1, 4 do
				local a = i * math.pi / 2
				Greybox.part(m, "Apple", Vector3.new(1.2, 1.2, 1.2), CFrame.new(pos + Vector3.new(math.cos(a) * 5, 16, math.sin(a) * 5)), Color3.fromRGB(200, 40, 40), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			end
		end
	elseif model == "Mushrooms" then
		for i = 1, 3 do
			local off = Vector3.new((i - 2) * 1.6, 0, (i % 2) * 1.2)
			Greybox.part(m, "Stem", Vector3.new(0.6, 1.5, 0.6), CFrame.new(pos + off + Vector3.new(0, 0.75, 0)), Color3.fromRGB(230, 220, 200))
		end
		marker = Greybox.part(m, "Marker", Vector3.new(4.5, 1, 3), CFrame.new(pos + Vector3.new(0, 1.8, 0.4)), Color3.fromRGB(220, 150, 60), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	elseif model == "Beehive" then
		Greybox.part(m, "Post", Vector3.new(1, 5, 1), CFrame.new(pos + Vector3.new(0, 2.5, 0)), WOOD, Enum.Material.Wood)
		marker = Greybox.part(m, "Marker", Vector3.new(3, 3.5, 3), CFrame.new(pos + Vector3.new(0, 6.5, 0)), Color3.fromRGB(230, 180, 60), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	elseif model == "DeerTrail" then
		Greybox.part(m, "Track", Vector3.new(4, 0.2, 14), CFrame.new(pos + Vector3.new(0, 0.2, 0)), Color3.fromRGB(110, 85, 60), Enum.Material.Ground)
		marker = Greybox.part(m, "Marker", Vector3.new(0.8, 5, 0.8), CFrame.new(pos + Vector3.new(2.5, 2.5, 0)), Color3.fromRGB(200, 170, 120), Enum.Material.Wood)
	elseif model == "Dock" then
		Greybox.part(m, "Planks", Vector3.new(14, 0.8, 8), CFrame.new(pos + Vector3.new(0, 0.4, 0)), WOOD, Enum.Material.WoodPlanks)
		marker = Greybox.part(m, "Marker", Vector3.new(1, 4, 1), CFrame.new(pos + Vector3.new(5, 2.4, 3)), Color3.fromRGB(240, 220, 120), Enum.Material.Neon)
	else -- Cress
		marker = Greybox.part(m, "Marker", Vector3.new(6, 0.6, 6), CFrame.new(pos + Vector3.new(0, 0.3, 0)), Color3.fromRGB(70, 170, 80), Enum.Material.Grass)
	end
	return m, marker
end

-- Footprint (box size; it stands on the ground) each node's art is fitted into.
local NODE_BOX: { [string]: Vector3 } = {
	Bush = Vector3.new(5, 4, 5),
	Warren = Vector3.new(7, 1.6, 7),
	AppleTree = Vector3.new(12, 23, 12),
	OakTree = Vector3.new(18, 34.5, 18),
	Mushrooms = Vector3.new(5, 2.5, 4),
	Beehive = Vector3.new(3, 8.25, 3),
	DeerTrail = Vector3.new(5, 5, 14),
	Dock = Vector3.new(14, 4.4, 8),
	Cress = Vector3.new(6, 0.6, 6),
}

-- Node visuals: registry art ("Nature.<model>", docks are "Props.Dock") or greybox.
-- Returns the node root and the instance that fades while the node regrows.
local function nodeModel(parent: Instance, model: string, pos: Vector3): (Instance, Instance)
	local box = NODE_BOX[model] or Vector3.new(5, 4, 5)
	local marker: Instance? = nil
	local root = AssetLoader.Place(parent, if model == "Dock" then "Props.Dock" else "Nature." .. model, CFrame.new(pos + Vector3.new(0, box.Y / 2, 0)), box, function()
		local m, mk = greyboxNode(parent, model, pos)
		marker = mk
		return m
	end)
	return root, marker or root
end

function ValeBuilder.build(): { nodes: { Node }, arrival: Vector3, folder: Folder }
	local vale = Instance.new("Folder")
	vale.Name = "Vale"
	vale.Parent = workspace
	local o = Layout.origin
	Greybox.part(vale, "Ground", Vector3.new(Layout.size.X, 4, Layout.size.Y), CFrame.new(o + Vector3.new(0, -2, 0)), Layout.groundColor, Enum.Material.Grass)

	-- Zone tints
	for id, z in ZoneRects do
		local p = Greybox.part(vale, "Zone_" .. id, Vector3.new(z.size.X, 0.1, z.size.Y), CFrame.new(z.center + Vector3.new(0, 0.05, 0)), Layout.groundColor:Lerp(z.tint, 0.4), Enum.Material.Grass)
		p.CanQuery = false
	end

	for i, r in Layout.roads do
		Greybox.strip(vale, "Road" .. i, r.a, r.b, r.w, DIRT, Enum.Material.Ground, 0.2)
	end

	-- River (visual water + two impassable volumes leaving a gap for the bridge)
	local rv = Layout.river
	local len = rv.zTo - rv.zFrom
	local mid = (rv.zFrom + rv.zTo) / 2
	local water = Greybox.part(vale, "River", Vector3.new(rv.width, 0.4, len), CFrame.new(rv.x, 0.15, mid), WATER, Enum.Material.Glass)
	water.Transparency = 0.2
	water.CanCollide = false
	local bridge = Layout.bridge
	local gap = ValeBuilder.BRIDGE_GAP
	waterBlock(vale, "RiverBlockN", Vector3.new(rv.width, 10, (bridge.Z - gap) - rv.zFrom), CFrame.new(rv.x, 4, (rv.zFrom + bridge.Z - gap) / 2))
	waterBlock(vale, "RiverBlockS", Vector3.new(rv.width, 10, rv.zTo - (bridge.Z + gap)), CFrame.new(rv.x, 4, (rv.zTo + bridge.Z + gap) / 2))
	Greybox.asset(vale, "Props.Bridge", CFrame.new(bridge + Vector3.new(0, 2, 0)), Vector3.new(rv.width + 20, 4, 20), function()
		local m = Greybox.model(vale, "Bridge")
		Greybox.part(m, "Deck", Vector3.new(rv.width + 20, 1, 20), CFrame.new(bridge + Vector3.new(0, 0.5, 0)), WOOD, Enum.Material.WoodPlanks)
		for _, dz in { -9, 9 } do
			Greybox.part(m, "Rail", Vector3.new(rv.width + 20, 3, 1), CFrame.new(bridge + Vector3.new(0, 2.5, dz)), WOOD, Enum.Material.Wood)
		end
		return m
	end)

	-- Lake (Old Grove)
	local lk = Layout.lake
	local lake = Greybox.part(vale, "Lake", Vector3.new(0.4, lk.radius * 2, lk.radius * 2), CFrame.new(lk.center + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 60, 90), Enum.Material.Glass, Enum.PartType.Cylinder)
	lake.CanCollide = false
	waterBlock(vale, "LakeBlock", Vector3.new(lk.radius * 1.6, 10, lk.radius * 1.6), CFrame.new(lk.center + Vector3.new(0, 4, 0)))

	-- Boss arena (Thornback Boar fight arrives in P9): clearing + ring of standing stones.
	local ba = Layout.bossArena
	Greybox.part(vale, "ArenaFloor", Vector3.new(0.3, ba.radius * 2, ba.radius * 2), CFrame.new(ba.center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(90, 80, 70), Enum.Material.Ground, Enum.PartType.Cylinder)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local stoneCf = CFrame.new(ba.center + Vector3.new(math.cos(a) * ba.radius, 6, math.sin(a) * ba.radius)) * CFrame.Angles(0, -a, 0)
		Greybox.asset(vale, "Nature.StandingStone", stoneCf, Vector3.new(4, 12, 4), function()
			return Greybox.part(vale, "Standing", Vector3.new(4, 12, 4), stoneCf, STONE, Enum.Material.Slate)
		end)
	end
	Greybox.sign(vale, "Thornback Clearing", ba.center + Vector3.new(0, 0, ba.radius + 12), Vector3.new(0, 0, 1))

	-- Arrival point: return arch + anchor for the "Return to Emberhollow" prompt.
	local arrival = Layout.arrival
	Greybox.asset(vale, "Props.ArrivalGate", CFrame.new(arrival + Vector3.new(0, 13, 30)), Vector3.new(33, 26, 5), function()
		local m = Greybox.model(vale, "ArrivalGate")
		for _, dx in { -14, 14 } do
			Greybox.part(m, "ArrivalPillar", Vector3.new(5, 26, 5), CFrame.new(arrival + Vector3.new(dx, 13, 30)), STONE, Enum.Material.Slate)
		end
		return m
	end)
	local portal = Greybox.part(vale, "ArrivalPortal", Vector3.new(22, 24, 1), CFrame.new(arrival + Vector3.new(0, 12, 30)), Color3.fromRGB(120, 200, 255), Enum.Material.Neon)
	portal.Transparency = 0.4
	portal.CanCollide = false
	local anchor = Greybox.part(vale, "ReturnAnchor", Vector3.new(4, 4, 4), CFrame.new(arrival + Vector3.new(0, 4, 24)), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	anchor.CanCollide = false

	-- Signposts at the fork and zone edges.
	local fork = o + Vector3.new(0, 0, 350)
	Greybox.sign(vale, "<- Whisperwood", fork + Vector3.new(-30, 0, 10), Vector3.new(0, 0, 1))
	Greybox.sign(vale, "Riverbend ->", fork + Vector3.new(30, 0, 10), Vector3.new(0, 0, 1))
	Greybox.sign(vale, "Old Grove (danger)", fork + Vector3.new(0, 0, -30), Vector3.new(0, 0, 1))
	Greybox.sign(vale, "Meadow Edge (safe)", arrival + Vector3.new(24, 0, -20), Vector3.new(0, 0, 1))
	for id, z in ZoneRects do
		local zd = Zones.byId[id]
		if zd and id ~= "MeadowEdge" then
			Greybox.sign(vale, `{zd.name} · Lv {zd.levels[1]}-{zd.levels[2]}`, z.center + Vector3.new(0, 0, z.size.Y / 2 - 20), Vector3.new(0, 0, 1))
		end
	end

	-- Decorative trees and gathering nodes, deterministic per zone.
	local trees = Instance.new("Folder")
	trees.Name = "Trees"
	trees.Parent = vale
	local nodesFolder = Instance.new("Folder")
	nodesFolder.Name = "Nodes"
	nodesFolder.Parent = vale
	local nodes: { Node } = {}
	local placed: { Vector3 } = {}
	local function free(p: Vector3, spacing: number): boolean
		if nearRoad(p, 6) or inWater(p, 6) then
			return false
		end
		for _, q in placed do
			if (q - p).Magnitude < spacing then
				return false
			end
		end
		return true
	end
	for zi, zd in Zones.list do
		local z = ZoneRects[zd.id]
		if z then
			local rng = Random.new(1000 + zi)
			local function randomIn(): Vector3
				return z.center + Vector3.new(rng:NextNumber(-z.size.X / 2 + 25, z.size.X / 2 - 25), 0, rng:NextNumber(-z.size.Y / 2 + 25, z.size.Y / 2 - 25))
			end
			for si, spec in zd.nodes do
				for n = 1, spec.count do
					local pos: Vector3? = nil
					if spec.placement == "fishing" then
						pos = Layout.fishingSpots[n]
					elseif spec.placement == "river" then
						for _ = 1, 30 do
							local side = if rng:NextNumber() < 0.5 then -1 else 1
							local p = Vector3.new(Layout.river.x + side * (Layout.river.width / 2 + rng:NextNumber(10, 30)), 0, rng:NextNumber(Layout.river.zFrom + 10, Layout.river.zTo - 10))
							if not nearRoad(p, 6) and math.abs(p.Z - bridge.Z) > 20 then
								pos = p
								break
							end
						end
					else
						for _ = 1, 40 do
							local p = randomIn()
							if free(p, 18) then
								pos = p
								break
							end
						end
					end
					if pos then
						table.insert(placed, pos)
						local id = `{zd.id}:{si}:{n}`
						local model, marker = nodeModel(nodesFolder, spec.model, pos)
						model:SetAttribute("NodeId", id)
						model:SetAttribute("Kind", spec.kind)
						model:SetAttribute("Zone", zd.id)
						table.insert(nodes, { id = id, zone = zd.id, kind = spec.kind, loot = spec.loot, respawn = spec.respawn, pos = pos, marker = marker })
					end
				end
			end
			for _ = 1, zd.trees do
				local p = randomIn()
				if free(p, 10) then
					table.insert(placed, p)
					Greybox.tree(trees, p, rng:NextNumber(zd.treeScale[1], zd.treeScale[2]), zd.treeColor, zd.treeAsset)
				end
			end
		end
	end

	return { nodes = nodes, arrival = arrival, folder = vale }
end

return ValeBuilder
