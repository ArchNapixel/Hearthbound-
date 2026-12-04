--!strict
-- Tiny Part factory for greybox blockouts. Everything is anchored and low-poly.

local Greybox = {}

function Greybox.part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

function Greybox.wedge(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = Enum.Material.SmoothPlastic
	w.Parent = parent
	return w
end

function Greybox.model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- Flat strip between two points on the ground (roads, paths).
function Greybox.strip(parent: Instance, name: string, a: Vector3, b: Vector3, width: number, color: Color3, material: Enum.Material, y: number?)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(Vector3.new(mid.X, (y or 0.1), mid.Z), Vector3.new(b.X, (y or 0.1), b.Z))
	return Greybox.part(parent, name, Vector3.new(width, 0.4, len + width), cf, color, material)
end

-- Text sign on a post. Returns the board part.
function Greybox.sign(parent: Instance, text: string, pos: Vector3, facing: Vector3, color: Color3?): Part
	local m = Greybox.model(parent, "Sign_" .. text)
	Greybox.part(m, "Post", Vector3.new(1, 8, 1), CFrame.new(pos + Vector3.new(0, 4, 0)), Color3.fromRGB(100, 70, 45), Enum.Material.Wood)
	local board = Greybox.part(m, "Board", Vector3.new(12, 4, 0.6), CFrame.lookAt(pos + Vector3.new(0, 8.5, 0), pos + Vector3.new(0, 8.5, 0) + facing), color or Color3.fromRGB(150, 110, 70), Enum.Material.Wood)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.PixelsPerStud = 30
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.TextScaled = true
		l.Font = Enum.Font.Fantasy
		l.TextColor3 = Color3.fromRGB(255, 240, 210)
		l.Text = text
		l.Parent = g
		g.Parent = board
	end
	return board
end

-- Box building with a doorway on the facing side and a pitched roof.
-- facing: unit vector the door faces.
function Greybox.building(parent: Instance, name: string, center: Vector3, size: Vector3, color: Color3, facing: Vector3): Model
	local m = Greybox.model(parent, name)
	local base = CFrame.lookAt(center, center + facing) -- local -Z = facing
	local t = 2
	local wallColor = color
	local function wall(n: string, s: Vector3, off: Vector3)
		Greybox.part(m, n, s, base * CFrame.new(off), wallColor, Enum.Material.Brick)
	end
	Greybox.part(m, "Floor", Vector3.new(size.X, 1, size.Z), base * CFrame.new(0, 0.5, 0), Color3.fromRGB(120, 90, 60), Enum.Material.WoodPlanks)
	local h = size.Y
	wall("Back", Vector3.new(size.X, h, t), Vector3.new(0, h / 2, size.Z / 2))
	wall("Left", Vector3.new(t, h, size.Z), Vector3.new(-size.X / 2, h / 2, 0))
	wall("Right", Vector3.new(t, h, size.Z), Vector3.new(size.X / 2, h / 2, 0))
	local door = 12
	local side = (size.X - door) / 2
	wall("FrontL", Vector3.new(side, h, t), Vector3.new(-(door / 2 + side / 2), h / 2, -size.Z / 2))
	wall("FrontR", Vector3.new(side, h, t), Vector3.new(door / 2 + side / 2, h / 2, -size.Z / 2))
	wall("FrontTop", Vector3.new(door, h - 16, t), Vector3.new(0, 16 + (h - 16) / 2, -size.Z / 2))
	local roofH = size.X * 0.3
	local roofColor = Color3.fromRGB(140, 60, 50)
	Greybox.wedge(m, "RoofL", Vector3.new(size.Z + 4, roofH, size.X / 2 + 2), base * CFrame.new(-size.X / 4, h + roofH / 2, 0) * CFrame.Angles(0, math.rad(90), 0), roofColor)
	Greybox.wedge(m, "RoofR", Vector3.new(size.Z + 4, roofH, size.X / 2 + 2), base * CFrame.new(size.X / 4, h + roofH / 2, 0) * CFrame.Angles(0, math.rad(-90), 0), roofColor)
	return m
end

function Greybox.tree(parent: Instance, pos: Vector3, scale: number, canopy: Color3?)
	local m = Greybox.model(parent, "Tree")
	local h = 14 * scale
	Greybox.part(m, "Trunk", Vector3.new(h, 2 * scale, 2 * scale), CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(95, 65, 40), Enum.Material.Wood, Enum.PartType.Cylinder)
	Greybox.part(m, "Canopy", Vector3.one * 12 * scale, CFrame.new(pos + Vector3.new(0, h + 3 * scale, 0)), canopy or Color3.fromRGB(70, 130, 60), Enum.Material.Grass, Enum.PartType.Ball)
	return m
end

-- Facing name -> unit vector.
function Greybox.dir(facing: string): Vector3
	if facing == "North" then
		return Vector3.new(0, 0, -1)
	elseif facing == "South" then
		return Vector3.new(0, 0, 1)
	elseif facing == "East" then
		return Vector3.new(1, 0, 0)
	end
	return Vector3.new(-1, 0, 0)
end

return Greybox
