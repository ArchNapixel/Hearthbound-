--!strict
-- Builds a tavern on a claimed plot. Plot-local frame: -Z faces the street, +Z is the back wall.
-- Station parts are named by their Stations.luau id and tagged with a "Station" attribute so
-- KitchenService can attach prompts and drive visuals without knowing the layout.
-- Each station keeps a root Part (the prompt host / hitbox). When the registry has art for it
-- ("Stations.<kind>"), the root turns invisible and the art is fitted inside its box. Art may
-- carry its own BasePart named "Glow" (heat indicator + food surface); otherwise one is added.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Greybox = require(script.Parent.Greybox)
local AssetLoader = require(script.Parent.AssetLoader)
local Stations = require(ReplicatedStorage.Shared.Data.Stations)
local Upgrades = require(ReplicatedStorage.Shared.Data.Upgrades)

local WOOD = Color3.fromRGB(120, 85, 55)
local DARK = Color3.fromRGB(70, 55, 45)
local W, D, H = 84, 66, 22 -- building width/depth/height

local TavernBuilder = {}

TavernBuilder.SIZE = Vector3.new(W, H, D)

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
		AssetLoader.Place(p, name, p.CFrame, size, function()
			return p
		end)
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
	local shell = Greybox.building(m, "Shell", base.Position, Vector3.new(W, H, D), Color3.fromRGB(165, 120, 80), base.LookVector, "Props.TavernShell")
	for _, p in shell:GetDescendants() do
		if p:IsA("BasePart") and string.sub(p.Name, 1, 4) == "Roof" then
			p.Transparency = 0.6 -- see inside from the default camera; still reads as a roof
			p.CanCollide = false
		end
	end
	Greybox.sign(m, ownerName .. "'s Tavern", (base * CFrame.new(-W / 2 + 6, 0, -D / 2 - 6)).Position, base.LookVector, Color3.fromRGB(110, 60, 40))

	-- Warm interior light
	for _, x in { -24, 0, 24 } do
		local lampInst = Greybox.asset(m, "Props.Lamp", at(x, H - 3, 0), Vector3.new(1.5, 1.5, 1.5), function()
			return Greybox.part(m, "Lamp", Vector3.new(1.5, 1.5, 1.5), at(x, H - 3, 0), Color3.fromRGB(255, 190, 110), Enum.Material.Neon)
		end)
		local lamp = AssetLoader.LargestPart(lampInst)
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 170, 90)
		l.Range = 34
		l.Brightness = 1.4
		l.Shadows = true
		l.Parent = lamp
	end

	-- Kitchen line along the back wall
	local stations = Instance.new("Folder")
	stations.Name = "Stations"
	stations.Parent = m
	local kz = 22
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
	-- The pass: where dishes are plated and wait for customers.
	station(stations, at(0, 1, 10), "Pass", Vector3.new(30, 4, 4), WOOD, Enum.Material.Wood)
	station(stations, at(32, 1, -12), "ScryingTable", Vector3.new(8, 4, 8), Color3.fromRGB(70, 80, 140), Enum.Material.Slate)
	station(stations, at(-32, 1, -20), "Ledger", Vector3.new(4, 4, 3), DARK, Enum.Material.Wood)
	-- Menu board just inside the door, its Front face turned into the room (toward +Z) so people
	-- inside can read it; TavernService writes today's menu on the Front face.
	station(stations, at(20, 1, -26) * CFrame.Angles(0, math.pi, 0), "MenuBoard", Vector3.new(10, 8, 1), Color3.fromRGB(45, 40, 35), Enum.Material.Slate, "Props.MenuBoard")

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
		Greybox.asset(m, "Props.Table", at(x, 2.5, z), Vector3.new(6, 3, 6), function()
			return Greybox.part(m, "Table", Vector3.new(6, 3, 6), at(x, 2.5, z), WOOD, Enum.Material.Wood)
		end)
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
