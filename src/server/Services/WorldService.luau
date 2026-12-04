--!strict
-- Builds the greybox world at boot and sets base lighting. Zone-specific fog/light in the
-- Vale is applied per-client by ZoneLightingController (the server only sets the hub look).

local Lighting = game:GetService("Lighting")
local HubBuilder = require(script.Parent.Parent.World.HubBuilder)

local WorldService = {}

function WorldService.Init()
	local old = workspace:FindFirstChild("Baseplate")
	if old then
		old:Destroy()
	end
	HubBuilder.build()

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
