--!strict
-- Builds Emberhollow from WorldLayout.Hub. Services attach ProximityPrompts to the named
-- anchor parts afterwards (Hub.Anchors.<Name>), so building and behaviour stay separate.
-- Every prop goes through Greybox.asset/AssetLoader: registry art if present, else greybox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Greybox = require(script.Parent.Greybox)
local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout).Hub

local COBBLE = Color3.fromRGB(150, 145, 135)
local STONE = Color3.fromRGB(125, 125, 130)
local WOOD = Color3.fromRGB(120, 85, 55)

local HubBuilder = {}

function HubBuilder.build(): Model
	local hub = Greybox.model(workspace, "Hub")
	local anchors = Instance.new("Folder")
	anchors.Name = "Anchors"
	anchors.Parent = hub

	local function anchor(name: string, pos: Vector3, size: Vector3?): Part
		local a = Greybox.part(anchors, name, size or Vector3.new(4, 4, 4), CFrame.new(pos), Color3.new(1, 1, 1))
		a.Transparency = 1
		a.CanCollide = false
		a.CanQuery = false
		return a
	end

	local o = Layout.origin
	Greybox.part(hub, "Ground", Vector3.new(Layout.size.X, 4, Layout.size.Y), CFrame.new(o + Vector3.new(0, -2, 150)), Layout.groundColor, Enum.Material.Grass)

	-- Town square + fountain
	local sq = Layout.square
	Greybox.part(hub, "Square", Vector3.new(sq.size.X, 0.4, sq.size.Y), CFrame.new(sq.center + Vector3.new(0, 0.2, 0)), COBBLE, Enum.Material.Cobblestone)
	local f = Layout.fountain
	Greybox.asset(hub, "Props.Fountain", CFrame.new(f.center + Vector3.new(0, 6, 0)), Vector3.new(f.radius * 2, 12, f.radius * 2), function()
		local m = Greybox.model(hub, "Fountain")
		Greybox.part(m, "FountainRim", Vector3.new(3, f.radius * 2, f.radius * 2), CFrame.new(f.center + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), STONE, Enum.Material.Slate, Enum.PartType.Cylinder)
		local water = Greybox.part(m, "FountainWater", Vector3.new(0.4, f.radius * 2 - 3, f.radius * 2 - 3), CFrame.new(f.center + Vector3.new(0, 3.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(80, 150, 210), Enum.Material.Glass, Enum.PartType.Cylinder)
		water.Transparency = 0.3
		Greybox.part(m, "FountainSpire", Vector3.new(3, 12, 3), CFrame.new(f.center + Vector3.new(0, 6, 0)), STONE, Enum.Material.Slate)
		return m
	end)

	-- Town menu board (signature dishes are written onto it later, P9). The anchor marks its text surface.
	local board = Greybox.sign(hub, "Emberhollow Menu", Layout.menuBoard, Vector3.new(0, 0, 1), Color3.fromRGB(60, 45, 35))
	anchor("MenuBoard", board.Position)

	for i, r in Layout.roads do
		Greybox.strip(hub, "Road" .. i, r.a, r.b, r.w, COBBLE, Enum.Material.Cobblestone, 0.15)
	end

	-- Waygate: stone arch + glowing portal plane
	local wg = Layout.waygate
	local gate = Greybox.model(hub, "Waygate")
	local c = wg.center
	Greybox.asset(gate, "Props.Waygate", CFrame.new(c + Vector3.new(0, (wg.height + 6) / 2, 0)), Vector3.new(wg.width + 6, wg.height + 6, 7), function()
		local arch = Greybox.model(gate, "Arch")
		Greybox.part(arch, "PillarL", Vector3.new(6, wg.height, 6), CFrame.new(c + Vector3.new(-wg.width / 2, wg.height / 2, 0)), STONE, Enum.Material.Slate)
		Greybox.part(arch, "PillarR", Vector3.new(6, wg.height, 6), CFrame.new(c + Vector3.new(wg.width / 2, wg.height / 2, 0)), STONE, Enum.Material.Slate)
		Greybox.part(arch, "Lintel", Vector3.new(wg.width + 6, 6, 7), CFrame.new(c + Vector3.new(0, wg.height + 3, 0)), STONE, Enum.Material.Slate)
		return arch
	end)
	local portal = Greybox.part(gate, "Portal", Vector3.new(wg.width - 6, wg.height - 2, 1), CFrame.new(c + Vector3.new(0, wg.height / 2, 0)), Color3.fromRGB(120, 200, 255), Enum.Material.Neon)
	portal.Transparency = 0.4
	portal.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = portal.Color
	light.Range = 30
	light.Brightness = 2
	light.Parent = portal
	anchor("Waygate", c + Vector3.new(0, 4, 8))
	local sp = Layout.spectator
	local spCf = CFrame.new(sp.center + Vector3.new(0, sp.size.Y / 2, 0))
	Greybox.asset(hub, "Props.SpectatorPlatform", spCf, sp.size, function()
		return Greybox.part(hub, "SpectatorPlatform", sp.size, spCf, STONE, Enum.Material.Slate)
	end)
	Greybox.sign(hub, "Thornwood Vale", c + Vector3.new(20, 0, 16), Vector3.new(0, 0, 1))

	-- East / West buildings
	for _, b in Layout.buildings do
		local facing = Greybox.dir(b.facing)
		Greybox.building(hub, b.id, b.center, b.size, b.color, facing)
		local front = b.center + facing * (math.min(b.size.X, b.size.Z) / 2 + 8)
		Greybox.sign(hub, b.name, front + Vector3.new(0, 0, 10), facing)
		-- Interaction anchor inside, near the far wall (a counter/board/shelf stands there).
		local inside = b.center - facing * (b.size.Z / 4)
		local counterCf = CFrame.lookAt(inside + Vector3.new(0, 2, 0), inside + Vector3.new(0, 2, 0) + facing)
		Greybox.asset(hub, "Props.Counter", counterCf, Vector3.new(14, 4, 4), function()
			return Greybox.part(hub, b.id .. "Counter", Vector3.new(14, 4, 4), counterCf, WOOD, Enum.Material.Wood)
		end)
		anchor(b.id, inside + Vector3.new(0, 4, 0) + facing * 4)
	end

	-- Market stalls (staples) + sell-back stall
	local ms = Layout.marketStalls
	for i, off in ms.stalls do
		local p = ms.center + off
		local stallInst = Greybox.asset(hub, "Props.MarketStall", CFrame.new(p + Vector3.new(0, 5.65, 0)), Vector3.new(18, 11.3, 10), function()
			local stall = Greybox.model(hub, "Stall")
			Greybox.part(stall, "Table", Vector3.new(16, 4, 8), CFrame.new(p + Vector3.new(0, 2, 0)), WOOD, Enum.Material.Wood)
			Greybox.part(stall, "Awning", Vector3.new(18, 0.6, 10), CFrame.new(p + Vector3.new(0, 11, 0)), if i % 2 == 0 then Color3.fromRGB(190, 70, 60) else Color3.fromRGB(230, 200, 90), Enum.Material.Fabric)
			for _, dx in { -8, 8 } do
				Greybox.part(stall, "Pole", Vector3.new(0.8, 11, 0.8), CFrame.new(p + Vector3.new(dx, 5.5, 4.5)), WOOD, Enum.Material.Wood)
			end
			return stall
		end)
		stallInst.Name = "Stall" .. i
		anchor("MarketStall" .. i, p + Vector3.new(0, 5, 5))
	end
	local sell = ms.center + ms.sellStall
	local sellCf = CFrame.new(sell + Vector3.new(0, 2, 0))
	Greybox.asset(hub, "Props.SellStall", sellCf, Vector3.new(10, 4, 10), function()
		return Greybox.part(hub, "SellStall", Vector3.new(10, 4, 10), sellCf, Color3.fromRGB(90, 130, 90), Enum.Material.Wood)
	end)
	anchor("SellStall", sell + Vector3.new(0, 5, 0))
	Greybox.sign(hub, "Market", ms.center + Vector3.new(50, 0, 0), Vector3.new(1, 0, 0))

	-- Decorative trees around the edges
	local rng = Random.new(7)
	for _ = 1, 40 do
		local x = rng:NextNumber(-Layout.size.X / 2 + 10, Layout.size.X / 2 - 10)
		local z = rng:NextNumber(-250, 420)
		if math.abs(x) > 250 or z > 400 then
			Greybox.tree(hub, Vector3.new(x, 0, z), rng:NextNumber(0.8, 1.3))
		end
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(Layout.spawn)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = hub

	return hub
end

return HubBuilder
