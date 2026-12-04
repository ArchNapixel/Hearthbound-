--!strict
-- Hold Shift (keyboard), L3 (gamepad) or the on-screen button (touch) to sprint.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

local WALK, SPRINT = 16, 26

local SprintController = {}

function SprintController.Start()
	local sprinting = false
	local function apply()
		local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = if sprinting then SPRINT else WALK
		end
	end

	ContextActionService:BindAction("Sprint", function(_, state)
		if state == Enum.UserInputState.Begin then
			sprinting = true
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			sprinting = false
		end
		apply()
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
	ContextActionService:SetTitle("Sprint", "Run")

	-- new character spawns at default speed; keep sprint state consistent
	Players.LocalPlayer.CharacterAdded:Connect(function(char)
		char:WaitForChild("Humanoid")
		apply()
	end)
end

return SprintController
