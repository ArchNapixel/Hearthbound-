--!strict
-- Ambient wildlife (Doc 15 §9): tiny cosmetic critters drifting near the player in the Vale. Client only,
-- no collision, can't be attacked. Greybox specks until the `Wildlife.*` models in Data/Assets get ids.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout)
local ZoneRects: { [string]: { center: Vector3, size: Vector2 } } = Layout.Vale.zones :: any

-- name, colour, size, height above ground, speed; per zone
local KINDS: { [string]: { { any } } } = {
	MeadowEdge = { { "Butterflies", Color3.fromRGB(255, 190, 80), 0.5, 4, 3 }, { "Bumblebees", Color3.fromRGB(240, 210, 60), 0.4, 3, 5 }, { "Songbirds", Color3.fromRGB(90, 130, 200), 0.7, 14, 8 } },
	Whisperwood = { { "Fireflies", Color3.fromRGB(200, 255, 120), 0.3, 5, 2 }, { "Squirrels", Color3.fromRGB(150, 100, 60), 0.9, 0.5, 6 } },
	Riverbend = { { "Damselflies", Color3.fromRGB(80, 200, 220), 0.4, 3, 4 }, { "Frogs", Color3.fromRGB(70, 150, 70), 0.7, 0.4, 3 }, { "Ducks", Color3.fromRGB(190, 160, 110), 1, 0.4, 3 } },
	OldGrove = { { "Moths", Color3.fromRGB(220, 220, 255), 0.5, 5, 3 }, { "Ravens", Color3.fromRGB(30, 30, 40), 1, 16, 9 } },
}
local COUNT, RADIUS = 14, 70

local WildlifeController = {}

local function zoneAt(pos: Vector3): string?
	for id, z in ZoneRects do
		if math.abs(pos.X - z.center.X) <= z.size.X / 2 and math.abs(pos.Z - z.center.Z) <= z.size.Y / 2 then
			return id
		end
	end
	return nil
end

function WildlifeController.Start()
	local folder = Instance.new("Folder")
	folder.Name = "Wildlife"
	folder.Parent = workspace
	local crit: { { part: Part, home: Vector3, speed: number, h: number, phase: number } } = {}
	local zone: string? = nil
	local function fill(root: Vector3)
		for _, c in crit do
			c.part:Destroy()
		end
		table.clear(crit)
		local kinds = if zone then KINDS[zone] else nil
		if not kinds then
			return
		end
		for i = 1, COUNT do
			local k = kinds[(i - 1) % #kinds + 1]
			local p = Instance.new("Part")
			p.Name = k[1]
			p.Size = Vector3.one * k[3]
			p.Color = k[2]
			p.Material = Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Parent = folder
			local a, r = math.random() * math.pi * 2, math.random() * RADIUS
			table.insert(crit, { part = p, home = root + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), speed = k[5], h = k[4], phase = math.random() * 6 })
		end
	end
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		local z = zoneAt(root.Position)
		if z ~= zone or (#crit > 0 and (crit[1].home - root.Position).Magnitude > RADIUS * 2) then
			zone = z
			fill(root.Position)
		end
		for _, c in crit do
			local a = t * c.speed * 0.15 + c.phase
			c.part.Position = c.home + Vector3.new(math.cos(a) * 8, c.h + math.sin(a * 2.3) * 1.2, math.sin(a) * 8)
		end
	end)
end

return WildlifeController
