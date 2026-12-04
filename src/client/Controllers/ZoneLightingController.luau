--!strict
-- Per-zone lighting and fog in Thornwood Vale (client-side, so each player sees the zone they
-- stand in). Outside the Vale the hub's server-set lighting is restored.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Zones = require(ReplicatedStorage.Shared.Data.Zones)
local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout)

local ZoneRects: { [string]: { center: Vector3, size: Vector2 } } = Layout.Vale.zones :: any
local FADE = TweenInfo.new(2.5, Enum.EasingStyle.Sine)

local ZoneLightingController = {}

local function zoneAt(pos: Vector3): string?
	for id, z in ZoneRects do
		if math.abs(pos.X - z.center.X) <= z.size.X / 2 and math.abs(pos.Z - z.center.Z) <= z.size.Y / 2 then
			return id
		end
	end
	return nil
end

function ZoneLightingController.Start()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	task.wait(1) -- let the server's hub lighting replicate before capturing it
	local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
	local hub = {
		light = { ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient },
		atm = { Density = atm.Density, Haze = atm.Haze, Color = atm.Color, Decay = atm.Decay },
	}
	local current = "Hub"
	while true do
		task.wait(0.5)
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local id = zoneAt(root.Position) or (if root.Position.X > Layout.Vale.origin.X - 1100 then "MeadowEdge" else "Hub")
			if id ~= current then
				current = id
				local z = Zones.byId[id]
				local light, air
				if z then
					local L = z.lighting
					light = { ClockTime = L.clockTime, Brightness = L.brightness, Ambient = L.ambient, OutdoorAmbient = L.outdoorAmbient }
					air = { Density = L.density, Haze = L.haze, Color = L.color, Decay = L.decay }
				else
					light, air = hub.light, hub.atm
				end
				TweenService:Create(Lighting, FADE, light):Play()
				TweenService:Create(atm, FADE, air):Play()
			end
		end
	end
end

return ZoneLightingController
