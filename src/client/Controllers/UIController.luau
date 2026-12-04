--!strict
-- Root ScreenGui, resolution scaling, HUD (gold/reputation + menu buttons), toasts,
-- and a one-panel-at-a-time manager used by every other controller.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)
local Config = require(ReplicatedStorage.Shared.Config)
local Make = require(script.Parent.Parent.UI.Make)
local State = require(script.Parent.StateController)

local T = Make.Theme

export type Panel = { frame: GuiObject, onOpen: ((...any) -> ())?, onClose: (() -> ())? }

local UIController = {}
local panels: { [string]: Panel } = {}
local current: string? = nil
local gui: ScreenGui
local toastList: Frame
local hudButtons: Frame

function UIController.Root(): ScreenGui
	return gui
end

function UIController.Register(name: string, panel: Panel)
	panel.frame.Visible = false
	panels[name] = panel
end

function UIController.Current(): string?
	return current
end

function UIController.Close()
	local name = current
	if not name then
		return
	end
	local p = panels[name]
	current = nil
	p.frame.Visible = false
	if p.onClose then
		p.onClose()
	end
	GuiService.SelectedObject = nil
end

function UIController.Open(name: string, ...: any)
	local p = panels[name]
	if not p then
		return
	end
	if current and current ~= name then
		UIController.Close()
	end
	current = name
	p.frame.Visible = true
	if p.onOpen then
		p.onOpen(...)
	end
	if UserInputService.GamepadEnabled then
		for _, d in p.frame:GetDescendants() do
			if d:IsA("GuiButton") and d.Visible then
				GuiService.SelectedObject = d
				break
			end
		end
	end
end

function UIController.Toggle(name: string)
	if current == name then
		UIController.Close()
	else
		UIController.Open(name)
	end
end

function UIController.Toast(text: string, tone: string?)
	local color = if tone == "good" then T.good elseif tone == "bad" then T.bad else T.dim
	local f = Make.frame(toastList, UDim2.fromOffset(640, 64), nil, T.panel, 10)
	Make.new("UIStroke", { Parent = f, Color = color, Thickness = 2 })
	local l = Make.text(f, text, UDim2.new(1, -24, 1, 0), UDim2.fromOffset(12, 0), 24)
	l.TextXAlignment = Enum.TextXAlignment.Center
	task.delay(4, function()
		TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		task.wait(0.45)
		f:Destroy()
	end)
end

-- HUD menu button (Journal etc.). key = optional keyboard shortcut.
function UIController.HudButton(label: string, order: number, onClick: () -> (), key: Enum.KeyCode?)
	local b = Make.button(hudButtons, label, UDim2.fromOffset(150, 64), nil, onClick, T.buttonAlt)
	b.LayoutOrder = order
	if key then
		UserInputService.InputBegan:Connect(function(input, processed)
			if not processed and input.KeyCode == key then
				onClick()
			end
		end)
	end
end

function UIController.Init()
	local player = Players.LocalPlayer
	gui = Make.new("ScreenGui", {
		Name = "Hearthbound",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	-- Everything is authored at 1920x1080 and scaled down (with a floor so phones stay tappable).
	local root: Frame = Make.new("Frame", {
		Name = "Root",
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Config.ReferenceResolution.X, Config.ReferenceResolution.Y),
		BackgroundTransparency = 1,
	})
	local scale: UIScale = Make.new("UIScale", { Parent = root })
	local function rescale()
		local cam = workspace.CurrentCamera
		local vp = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
		local s = math.max(Config.MinUIScale, math.min(vp.X / 1920, vp.Y / 1080))
		scale.Scale = s
		root.Size = UDim2.fromOffset(vp.X / s, vp.Y / s)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	gui:SetAttribute("Ready", true)
	UIController.Layer = root

	-- HUD: currency top-left, menu buttons top-right, toasts top-centre.
	local hud = Make.frame(root, UDim2.fromOffset(330, 110), UDim2.fromOffset(20, 70), T.bg, 12)
	hud.BackgroundTransparency = 0.25
	local goldL = Make.text(hud, "Gold: -", UDim2.new(1, -24, 0, 48), UDim2.fromOffset(16, 6), 32, T.gold, T.bold)
	local repL = Make.text(hud, "Reputation: 0", UDim2.new(1, -24, 0, 40), UDim2.fromOffset(16, 58), 26, T.dim)
	State.On("gold", function(v)
		goldL.Text = `Gold: {v}`
	end)
	State.On("reputation", function(v)
		repL.Text = `Reputation: {v}`
	end)

	hudButtons = Make.new("Frame", {
		Parent = root,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 70),
		Size = UDim2.fromOffset(700, 64),
		BackgroundTransparency = 1,
	})
	Make.new("UIListLayout", {
		Parent = hudButtons,
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	toastList = Make.new("Frame", {
		Parent = root,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 150),
		Size = UDim2.fromOffset(640, 400),
		BackgroundTransparency = 1,
		ZIndex = 50,
	})
	Make.new("UIListLayout", { Parent = toastList, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center })

	Net.Listen("Notify", function(text: string, tone: string?)
		UIController.Toast(text, tone)
	end)
	Net.Listen("OpenPanel", function(name: string, ...)
		UIController.Open(name, ...)
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.ButtonB or (not processed and input.KeyCode == Enum.KeyCode.Escape) then
			UIController.Close()
		end
	end)
end

UIController.Layer = (nil :: any) :: Frame

-- Standard window: centred, sized relative to the screen (capped at maxSize), with a title bar
-- and close button. Returns the window and its body frame.
function UIController.Window(title: string, maxSize: Vector2): (Frame, Frame)
	local w = Make.frame(UIController.Layer, UDim2.new(1, -60, 1, -170), UDim2.new(0.5, 0, 0.5, 40), T.bg, 16)
	w.AnchorPoint = Vector2.new(0.5, 0.5)
	w.ZIndex = 10
	Make.new("UISizeConstraint", { Parent = w, MaxSize = maxSize })
	Make.new("UIStroke", { Parent = w, Color = T.cardHi, Thickness = 3 })
	Make.text(w, title, UDim2.new(1, -200, 0, 60), UDim2.fromOffset(24, 8), 40, T.gold, T.title)
	Make.button(w, "Close", UDim2.fromOffset(140, 56), UDim2.new(1, -156, 0, 10), function()
		UIController.Close()
	end, T.buttonAlt)
	local body = Make.new("Frame", {
		Parent = w,
		Position = UDim2.fromOffset(16, 76),
		Size = UDim2.new(1, -32, 1, -92),
		BackgroundTransparency = 1,
	})
	return w, body
end

return UIController
