--!strict
-- Builds the greybox world (hub + Thornwood Vale) at boot and sets the hub's base lighting.

local Lighting = game:GetService("Lighting")
local HubBuilder = require(script.Parent.Parent.World.HubBuilder)
local ValeBuilder = require(script.Parent.Parent.World.ValeBuilder)
local AssetLoader = require(script.Parent.Parent.World.AssetLoader)

local WorldService = {}

-- Filled in Init: Thornwood Vale gathering nodes + arrival point (used by ExpeditionService).
WorldService.Vale = (nil :: any) :: { nodes: { ValeBuilder.Node }, arrival: Vector3, folder: Folder }

function WorldService.Init()
	local old = workspace:FindFirstChild("Baseplate")
	if old then
		old:Destroy()
	end
	AssetLoader.Preload(15) -- no-op while every id in Data/Assets is 0 (pure greybox)
	HubBuilder.build()
	WorldService.Vale = ValeBuilder.build()

	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(70, 60, 55)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 125, 110)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.6
	local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atm.Density = 0.25
	atm.Haze = 1
	atm.Color = Color3.fromRGB(255, 225, 190)
	atm.Decay = Color3.fromRGB(200, 150, 110)
	atm.Parent = Lighting
end

return WorldService
