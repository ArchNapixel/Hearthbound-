--!strict
-- Builds a tavern on a claimed plot. Plot-local frame: -Z faces the street, +Z is the back wall.
-- Station parts are named by their Stations.luau id and tagged with a "Station" attribute so
-- KitchenService can attach prompts and drive visuals without knowing the layout.
-- Each station keeps a root Part (the prompt host / hitbox). When the registry has art for it
-- ("Stations.<kind>"), the root turns invisible and the art is fitted inside its box. Art may
-- carry its own BasePart named "Glow" (heat indicator + food surface); otherwise one is added.

-- The shell is a modular kit (TAVERN_DESIGN.md) placed from Data/TavernLayout. Each piece has
-- invisible box colliders; its art ("Tavern.<piece>") never collides. Without art the colliders
-- are shown as the greybox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Greybox = require(script.Parent.Greybox)
local AssetLoader = require(script.Parent.AssetLoader)
local ArtPlacer = require(script.Parent.ArtPlacer)
local Stations = require(ReplicatedStorage.Shared.Data.Stations)
local Upgrades = require(ReplicatedStorage.Shared.Data.Upgrades)
local TavernLayout = require(ReplicatedStorage.Shared.Data.TavernLayout)
local TavernArt: any = require(script.Parent.Parent.Data.TavernArt)

local WOOD = Color3.fromRGB(120, 85, 55)
local DARK = Color3.fromRGB(70, 55, 45)
local PLASTER = Color3.fromRGB(232, 220, 195)
local TIMBER = Color3.fromRGB(80, 58, 42)
local STONE = Color3.fromRGB(135, 130, 122)
local TEAL = Color3.fromRGB(48, 118, 128)
local PLANK = Color3.fromRGB(150, 108, 70)
local LIT = Color3.fromRGB(255, 200, 120)
local RUG = Color3.fromRGB(150, 50, 45)
local IRON = Color3.fromRGB(55, 55, 60)
local GREEN = Color3.fromRGB(80, 130, 60)
local SACK = Color3.fromRGB(200, 180, 140)

type Box = { cf: CFrame, size: Vector3, wedge: boolean?, hidden: boolean?, color: Color3? }
-- size/offset: the art's box, from the piece's anchor. solids (default: the whole box) and glow are
-- relative to that box's centre. ghost: walk-through (hanging, wall-hung and floor-flat decor).
type Piece = { size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, solids: { Box }?, glow: { Box }?, ghost: boolean? }

local function C(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end
local V = Vector3.new
local ROOF_A = math.atan2(25, 36) -- rise 25 over the 36 half-depth
local WINDOW_GLOW = { { cf = C(0, 1, -0.8), size = V(3.5, 6, 0.2) } }

local PIECES: { [string]: Piece } = {
	GroundWall = { size = V(6, 16, 1.5), offset = C(0, 8, 0), color = PLASTER },
	GroundWindow = { size = V(6, 16, 1.5), offset = C(0, 8, 0), color = PLASTER, glow = WINDOW_GLOW },
	GroundDoor = { size = V(12, 16, 1.5), offset = C(0, 8, 0), color = TIMBER, solids = { { cf = C(0, 6.5, 0), size = V(12, 3, 1.5) } } },
	BackDoor = {
		size = V(6, 16, 1.5),
		offset = C(0, 8, 0),
		color = PLASTER,
		solids = { { cf = C(-2.5, 0, 0), size = V(1, 16, 1.5) }, { cf = C(2.5, 0, 0), size = V(1, 16, 1.5) }, { cf = C(0, 4.5, 0), size = V(4, 7, 1.5) } },
	},
	UpperWall = { size = V(6, 16, 1.5), offset = C(0, 8, -1), color = PLASTER },
	UpperWindow = { size = V(6, 16, 1.5), offset = C(0, 8, -1), color = PLASTER, glow = WINDOW_GLOW },
	Corner = { size = V(2, 32, 2), offset = C(0, 16, 0), color = TIMBER },
	InnerWall = { size = V(6, 16, 1), offset = C(0, 8, 0), color = PLASTER },
	InnerDoorway = {
		size = V(6, 16, 1),
		offset = C(0, 8, 0),
		color = PLASTER,
		solids = { { cf = C(-2.75, 0, 0), size = V(0.5, 16, 1) }, { cf = C(2.75, 0, 0), size = V(0.5, 16, 1) }, { cf = C(0, 5, 0), size = V(5, 6, 1) } },
	},
	-- Opening 4..10 above the floor; the Pass counter stands in it.
	Hatch = { size = V(6, 16, 1), offset = C(0, 8, 0), color = PLASTER, solids = { { cf = C(0, -6, 0), size = V(6, 4, 1) }, { cf = C(0, 5, 0), size = V(6, 6, 1) } } },
	FloorPlank = { size = V(12, 1, 12), offset = C(0, -0.5, 0), color = PLANK, material = Enum.Material.WoodPlanks },
	FloorUpper = { size = V(12, 1, 12), offset = C(0, -0.5, 0), color = TIMBER, material = Enum.Material.WoodPlanks },
	-- Eave on the anchor, rising toward +Z to the ridge at z 0.
	RoofSlope = { size = V(12, 1, 44), offset = C(0, 12.5, 18) * CFrame.Angles(-ROOF_A, 0, 0) * C(0, 0.5, 0), color = TEAL, material = Enum.Material.Slate },
	RoofGable = {
		size = V(72, 25, 1.5),
		offset = C(0, 12.5, 0),
		color = PLASTER,
		solids = {
			{ cf = C(-18, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), size = V(1.5, 25, 36), wedge = true },
			{ cf = C(18, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), size = V(1.5, 25, 36), wedge = true },
		},
	},
	RoofRidge = { size = V(12, 2, 3), offset = C(0, 25, 0), color = TIMBER },
	Dormer = { size = V(8, 8, 8), offset = C(0, 10.5, 0), color = PLASTER, glow = { { cf = C(0, 0, -4.1), size = V(4, 4, 0.2) } } },
	-- Back against the wall (-Z), fire facing the room.
	Hearth = { size = V(14, 16, 5), offset = C(0, 8, 3.25), color = STONE, material = Enum.Material.Cobblestone, glow = { { cf = C(0, -5, 2.6), size = V(6, 4, 0.2) } } },
	Chimney = { size = V(6, 44, 6), offset = C(0, 38, 3), color = STONE, material = Enum.Material.Cobblestone },
	Stairs = { size = V(6, 16, 24), offset = C(0, 8, 0), color = PLANK, solids = { { cf = C(0, 0, 0), size = V(6, 16, 24), wedge = true } } },
	-- The hidden blocker covers the whole stair run (the upper floor is locked).
	StairRope = {
		size = V(6, 4, 1),
		offset = C(0, 2, 0),
		color = TIMBER,
		solids = {
			{ cf = C(-2.7, 0, 0), size = V(0.6, 4, 0.6) },
			{ cf = C(2.7, 0, 0), size = V(0.6, 4, 0.6) },
			{ cf = C(0, 1, 0), size = V(5, 0.4, 0.3), color = Color3.fromRGB(190, 160, 110) },
			{ cf = C(0, 6, 12.5), size = V(6, 16, 25), hidden = true },
		},
	},
	Porch = {
		size = V(24, 14, 8),
		offset = C(0, 6.5, -4),
		color = TIMBER,
		solids = { { cf = C(-11.5, -0.5, -3.5), size = V(1, 13, 1) }, { cf = C(11.5, -0.5, -3.5), size = V(1, 13, 1) }, { cf = C(0, 6.5, 0), size = V(24, 1, 8), color = TEAL } },
		glow = { { cf = C(8, 2.5, -3.5), size = V(1, 1.5, 1) } },
	},

	-- Interior furniture and decor (INTERIOR_DESIGN.md). Free-standing pieces are centred on their anchor;
	-- wall-backed ones have their back (-Z) on the wall line, so they sit 0.75 + depth/2 into the room.
	-- Front = +Z. Ceiling is 15 above the anchor.
	DiningTable = { size = V(6, 3, 6), offset = C(0, 1.5, 0), color = WOOD, material = Enum.Material.Wood, glow = { { cf = C(0, 2, 0), size = V(0.4, 1, 0.4) } } },
	-- On the Seat part; faces its table (+Z).
	Chair = { size = V(3, 5, 3), offset = C(0, 2.5, 0), color = DARK, ghost = true, solids = { { cf = C(0, 0.5, -1.25), size = V(3, 4, 0.5) } } },
	Rug = { size = V(8, 0.2, 10), offset = C(0, 0.1, 0), color = RUG, material = Enum.Material.Fabric, ghost = true },
	Armchair = {
		size = V(4, 5, 4),
		offset = C(0, 2.5, 0),
		color = RUG,
		material = Enum.Material.Fabric,
		solids = { { cf = C(0, -1.5, 0), size = V(4, 2, 4) }, { cf = C(0, 1, -1.5), size = V(4, 3, 1) } },
	},
	Dresser = { size = V(10, 9, 3), offset = C(0, 4.5, 2.25), color = WOOD, material = Enum.Material.Wood },
	KegRack = { size = V(10, 7, 4), offset = C(0, 3.5, 2.75), color = WOOD, material = Enum.Material.Wood },
	BarrelStack = { size = V(8, 6, 6), offset = C(0, 3, 0), color = WOOD, material = Enum.Material.Wood },
	Planter = { size = V(3, 5, 3), offset = C(0, 2.5, 0), color = GREEN, material = Enum.Material.Grass },
	WallShelf = { size = V(6, 3, 1.5), offset = C(0, 8.5, 1.5), color = WOOD, ghost = true },
	-- Mounted on the hearth's chimney breast, above the mantel.
	Trophy = { size = V(6, 4, 1), offset = C(0, 12, 6.25), color = SACK, ghost = true },
	Tapestry = { size = V(5, 8, 0.3), offset = C(0, 8, 0.9), color = TEAL, material = Enum.Material.Fabric, ghost = true },
	-- Hanging lights: code adds a PointLight to the Solid.
	Chandelier = { size = V(5, 5, 5), offset = C(0, 12.5, 0), color = IRON, ghost = true, solids = { { cf = C(0, -1.5, 0), size = V(5, 0.5, 5) } }, glow = { { cf = C(0, -1, 0), size = V(1, 1, 1) } } },
	Lantern = { size = V(2, 3, 2), offset = C(0, 13.5, 0), color = IRON, ghost = true, glow = { { cf = C(0, -0.5, 0), size = V(1, 1, 1) } } },
	KitchenShelf = { size = V(8, 3, 1.5), offset = C(0, 9.5, 1.5), color = WOOD, ghost = true },
	PotRack = { size = V(10, 3, 3), offset = C(0, 12.5, 0), color = IRON, ghost = true },
	HerbHang = { size = V(3, 3, 1), offset = C(0, 13.5, 0), color = GREEN, ghost = true },
	SackPile = { size = V(4, 3, 5), offset = C(0, 1.5, 0), color = SACK, material = Enum.Material.Fabric },
	Crates = { size = V(6, 5, 5), offset = C(0, 2.5, 0), color = WOOD, material = Enum.Material.WoodPlanks },
	Barrel = { size = V(3, 4, 3), offset = C(0, 2, 0), color = WOOD, material = Enum.Material.Wood },
	WashTub = { size = V(4, 4, 4), offset = C(0, 2, 2.75), color = WOOD, material = Enum.Material.Wood },
}

local TavernBuilder = {}

TavernBuilder.SIZE = TavernLayout.SIZE
local W, D = TavernLayout.SIZE.X, TavernLayout.SIZE.Z

-- Kit art at its authored size (no fitting: trim stands a little proud of the colliders), standing on
-- the piece's anchor. bounds = the art's box in Roblox axes as authored (Data/TavernArt, written by
-- `build.py -- tavern`). The kit is authored with its outside on Blender -Y, which is half a turn from
-- the piece frame, on top of the importer's own turn (ArtPlacer.IMPORT_TURN).
local function placeArt(parent: Instance, piece: string, anchor: CFrame): boolean
	local b = TavernArt.bounds[piece]
	local inst = b and AssetLoader.Get("Tavern." .. piece)
	if not inst then
		return false
	end
	local centre = Vector3.new(b[1] + b[4], b[2] + b[5], b[3] + b[6]) / 2
	local target = (anchor * CFrame.Angles(0, math.pi, 0)):PointToWorldSpace(centre)
	local turn = anchor.Rotation * CFrame.Angles(0, math.rad(ArtPlacer.IMPORT_TURN + 180), 0)
	if inst:IsA("Model") then
		local current = inst:GetBoundingBox().Position
		inst:PivotTo(CFrame.new(target) * turn * CFrame.new(-current) * inst:GetPivot())
	elseif inst:IsA("BasePart") then
		inst.CFrame = CFrame.new(target) * turn * CFrame.new(-inst.Position) * inst.CFrame
	end
	inst.Name = piece
	ArtPlacer.decorate(inst, false)
	inst.Parent = parent
	return true
end

-- One kit piece: art (non-colliding) plus invisible colliders, or the colliders as greybox.
local function placePiece(parent: Instance, base: CFrame, e: TavernLayout.Entry): Model
	local def = PIECES[e.piece]
	assert(def, "unknown tavern piece " .. e.piece)
	local anchor = base * CFrame.new(e.x, 1 + TavernLayout.STOREY * e.storey, e.z) * CFrame.Angles(0, math.rad(e.rot), 0)
	local cf = anchor * def.offset
	local m = Greybox.model(parent, e.piece)
	local art = placeArt(m, e.piece, anchor)
	for _, s in def.solids or { { cf = CFrame.identity, size = def.size } :: Box } do
		local color = s.color or def.color
		local p: BasePart = if s.wedge then Greybox.wedge(m, "Solid", s.size, cf * s.cf, color) :: BasePart else Greybox.part(m, "Solid", s.size, cf * s.cf, color, def.material)
		if art or s.hidden then
			p.Transparency = 1
		end
		if def.ghost then
			p.CanCollide = false
		end
	end
	if not art then
		for _, g in def.glow or {} do
			local p = Greybox.part(m, "Glow", g.size, cf * g.cf, LIT, Enum.Material.Neon)
			p.CanCollide = false
			p.CastShadow = false
		end
	end
	return m
end

-- The tavern's own frame on a plot (set back a little from the street; -Z faces the street).
function TavernBuilder.Base(plotCf: CFrame): CFrame
	return plotCf * CFrame.new(0, 0, 6)
end

-- Tavern-local x, z of customer table i (4 per row, rows toward the door). Seat i is at z - 5,
-- on the door side of its table. TavernService routes customers with the same grid.
function TavernBuilder.tableAt(i: number): (number, number)
	local col = (i - 1) % 4
	local row = math.floor((i - 1) / 4)
	return -24 + col * 14, -4 - row * 12
end

local function station(folder: Instance, cf: CFrame, id: string, size: Vector3, color: Color3, material: Enum.Material, assetName: string?): Part
	local p = Greybox.part(folder, id, size, cf * CFrame.new(0, size.Y / 2, 0), color, material)
	p:SetAttribute("Station", id)
	local name = assetName or ("Stations." .. id)
	if AssetLoader.Has(name) then
		p.Transparency = 1
		local art = AssetLoader.Place(p, name, p.CFrame, size, function()
			return p
		end)
		ArtPlacer.decorate(art, false) -- the root part stays the collider
		-- The Blender pipeline names the heat plate "<Name>_Heat" (object names must be unique there).
		for _, d in art:GetDescendants() do
			if d:IsA("BasePart") and string.sub(d.Name, -5) == "_Heat" then
				d.Name = "Glow"
				d.Material = Enum.Material.Neon
			end
		end
	end
	return p
end

function TavernBuilder.build(parent: Instance, plotCf: CFrame, ownerName: string, upgrades: { [string]: boolean }): Model
	local m = Greybox.model(parent, "Tavern")
	local base = TavernBuilder.Base(plotCf)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end

	-- Shell
	local shell = Greybox.model(m, "Shell")
	local pieces: { [string]: Model } = {}
	for _, e in TavernLayout.list do
		local pm = placePiece(shell, base, e)
		pieces[e.piece] = pm
		-- Warm interior light from the hanging chandeliers (dining) and lantern (kitchen).
		if e.piece == "Chandelier" or e.piece == "Lantern" then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(255, 170, 90)
			l.Range = 34
			l.Brightness = 1.4
			l.Shadows = true
			l.Parent = pm:FindFirstChild("Solid")
		end
	end
	Greybox.sign(m, ownerName .. "'s Tavern", (base * CFrame.new(-W / 2 + 6, 0, -D / 2 - 6)).Position, base.LookVector, Color3.fromRGB(110, 60, 40))
	local closed = Greybox.part(m, "ClosedSign", Vector3.new(4, 1.5, 0.2), at(39, 5.5, -13.4), DARK, Enum.Material.Wood)
	closed.CanCollide = false
	Greybox.signText(closed, "Closed for renovation")

	-- Hearth fire (flickers while the tavern exists) and chimney smoke.
	local fire = Instance.new("PointLight")
	fire.Color = Color3.fromRGB(255, 140, 60)
	fire.Range = 26
	fire.Shadows = true
	fire.Parent = pieces.Hearth:FindFirstChild("Solid")
	task.spawn(function()
		local rng = Random.new()
		while fire.Parent do
			fire.Brightness = rng:NextNumber(1.2, 2)
			task.wait(0.12)
		end
	end)
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 22, 0)
	top.Parent = pieces.Chimney:FindFirstChild("Solid")
	local smoke = Instance.new("ParticleEmitter")
	smoke.Rate = 4
	smoke.Lifetime = NumberRange.new(3, 5)
	smoke.Speed = NumberRange.new(3, 5)
	smoke.SpreadAngle = Vector2.new(10, 10)
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	smoke.Color = ColorSequence.new(Color3.fromRGB(110, 110, 110))
	smoke.Parent = top

	-- Kitchen line along the back wall
	local stations = Instance.new("Folder")
	stations.Name = "Stations"
	stations.Parent = m
	local kz = 31
	station(stations, at(-34, 1, kz), "Pantry", Vector3.new(6, 6, 6), Color3.fromRGB(100, 70, 40), Enum.Material.WoodPlanks)
	station(stations, at(-26, 1, kz), "CuttingBoard", Vector3.new(7, 4, 5), Color3.fromRGB(190, 160, 110), Enum.Material.Wood)
	for _, def in Stations.list do
		if def.upgrade == nil or upgrades[def.upgrade] then
			local color = if def.kind == "Oven" or def.kind == "Smoker" then Color3.fromRGB(120, 70, 60) else Color3.fromRGB(60, 60, 65)
			local h = if def.kind == "Oven" or def.kind == "Smoker" then 7 else 4
			local p = station(stations, at(def.slot.X, 1, def.slot.Z), def.id, Vector3.new(6, h, 5), color, if def.kind == "Oven" then Enum.Material.Brick else Enum.Material.Metal, "Stations." .. def.kind)
			-- Glow plate shows heat; KitchenService recolours it. Art may provide its own.
			local artGlow = p:FindFirstChild("Glow", true)
			local glow: BasePart
			if artGlow and artGlow:IsA("BasePart") then
				glow = artGlow
			else
				glow = Greybox.part(p, "Glow", Vector3.new(4.5, 0.2, 3.5), p.CFrame * CFrame.new(0, h / 2 + 0.1, 0), Color3.fromRGB(40, 40, 40), Enum.Material.Neon)
			end
			glow.CanCollide = false
			-- Stove dial on the front face: the focused kitchen view drags it to set the heat.
			-- The client turns it (and its Notch) locally; it is just a prop for the server.
			local dialCf = p.CFrame * CFrame.new(0, h / 2 - 1, -2.75) * CFrame.Angles(0, math.rad(90), 0)
			local dial = Greybox.part(p, "Dial", Vector3.new(0.5, 1.8, 1.8), dialCf, Color3.fromRGB(150, 140, 130), Enum.Material.Metal)
			dial.Shape = Enum.PartType.Cylinder
			dial.CanCollide = false
			dial:SetAttribute("Dial", def.id)
			local notch = Greybox.part(dial, "Notch", Vector3.new(0.2, 0.4, 0.2), dialCf * CFrame.new(0.3, 0.6, 0), Color3.fromRGB(255, 120, 40), Enum.Material.Neon)
			notch.CanCollide = false
			notch.CanQuery = false
			for _, name in { "Smoke", "Steam" } do
				local e = Instance.new("ParticleEmitter")
				e.Name = name
				e.Enabled = false
				e.Rate = 8
				e.Lifetime = NumberRange.new(1.5, 2.5)
				e.Speed = NumberRange.new(2, 4)
				e.SpreadAngle = Vector2.new(15, 15)
				e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3) })
				e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
				e.Color = ColorSequence.new(if name == "Smoke" then Color3.fromRGB(60, 60, 60) else Color3.fromRGB(240, 240, 240))
				e.Parent = glow
			end
		end
	end
	-- The pass: where dishes are plated and wait for customers. It stands in the partition's hatch (z 12).
	station(stations, at(0, 1, 12), "Pass", Vector3.new(30, 4, 4), WOOD, Enum.Material.Wood)
	station(stations, at(26, 1, -24), "ScryingTable", Vector3.new(8, 4, 8), Color3.fromRGB(70, 80, 140), Enum.Material.Slate)
	station(stations, at(-32, 1, -20), "Ledger", Vector3.new(4, 4, 3), DARK, Enum.Material.Wood)
	-- Menu board against the front wall right of the door, its Front face turned into the room (toward
	-- +Z) so people inside can read it; TavernService writes today's menu on the Front face. Kept 2.5
	-- studs in front of the customers' aisle (z -31).
	station(stations, at(13, 1, -34) * CFrame.Angles(0, math.pi, 0), "MenuBoard", Vector3.new(10, 8, 1), Color3.fromRGB(45, 40, 35), Enum.Material.Slate, "Props.MenuBoard")

	-- Customer seating: 2 base tables + upgrades.
	local tables = 2
	for _, u in Upgrades.list do
		if upgrades[u.id] and u.seats then
			tables += u.seats
		end
	end
	local seats = Instance.new("Folder")
	seats.Name = "Seats"
	seats.Parent = m
	for i = 1, tables do
		local x, z = TavernBuilder.tableAt(i)
		placePiece(m, base, { piece = "DiningTable", x = x, z = z, rot = 0, storey = 0 })
		placePiece(m, base, { piece = "Chair", x = x, z = z - 5, rot = 0, storey = 0 })
		local seat = Instance.new("Seat")
		seat.Name = "Seat" .. i
		seat.Anchored = true
		seat.Size = Vector3.new(3, 1, 3)
		seat.CFrame = at(x, 1.5, z - 5) * CFrame.Angles(0, math.pi, 0)
		seat.Color = DARK
		seat.Disabled = true -- customers are placed by TavernService; players don't get stuck on them
		seat.Parent = seats
	end

	return m
end

return TavernBuilder
