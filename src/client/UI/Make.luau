--!strict
-- Minimal UI construction helpers. All sizes are in reference pixels (1920x1080);
-- UIController's UIScale maps them to the device. Buttons are large for touch and are
-- Selectable so gamepads can navigate them.

local Make = {}

Make.Theme = {
	bg = Color3.fromRGB(28, 22, 18),
	panel = Color3.fromRGB(52, 40, 32),
	card = Color3.fromRGB(74, 58, 46),
	cardHi = Color3.fromRGB(120, 88, 52),
	button = Color3.fromRGB(150, 98, 48),
	buttonAlt = Color3.fromRGB(88, 70, 58),
	text = Color3.fromRGB(250, 238, 215),
	dim = Color3.fromRGB(190, 170, 145),
	good = Color3.fromRGB(120, 200, 110),
	bad = Color3.fromRGB(230, 95, 80),
	gold = Color3.fromRGB(255, 205, 90),
	title = Enum.Font.Merriweather,
	body = Enum.Font.GothamMedium,
	bold = Enum.Font.GothamBold,
}
local T = Make.Theme

function Make.new(class: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(class :: any)
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(r: number): Instance
	return Make.new("UICorner", { CornerRadius = UDim.new(0, r) })
end

function Make.frame(parent: Instance, size: UDim2, pos: UDim2?, color: Color3?, radius: number?): Frame
	return Make.new("Frame", {
		Parent = parent,
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundColor3 = color or T.panel,
		BorderSizePixel = 0,
	}, { corner(radius or 12) })
end

function Make.text(parent: Instance, text: string, size: UDim2, pos: UDim2?, textSize: number?, color: Color3?, font: Enum.Font?): TextLabel
	return Make.new("TextLabel", {
		Parent = parent,
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color or T.text,
		TextSize = textSize or 26,
		Font = font or T.body,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
	})
end

function Make.button(parent: Instance, text: string, size: UDim2, pos: UDim2?, onClick: () -> (), color: Color3?): TextButton
	local b: TextButton = Make.new("TextButton", {
		Parent = parent,
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundColor3 = color or T.button,
		BorderSizePixel = 0,
		Text = text,
		TextColor3 = T.text,
		TextSize = 26,
		Font = T.bold,
		TextWrapped = true,
		AutoButtonColor = true,
		Selectable = true,
	}, { corner(10) })
	b.Activated:Connect(onClick)
	return b
end

-- Scrolling list with automatic canvas height (or width when horizontal).
function Make.list(parent: Instance, size: UDim2, pos: UDim2?, horizontal: boolean?, padding: number?): ScrollingFrame
	local s: ScrollingFrame = Make.new("ScrollingFrame", {
		Parent = parent,
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 10,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = if horizontal then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
		ScrollingDirection = if horizontal then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
		Selectable = false,
	})
	Make.new("UIListLayout", {
		Parent = s,
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, padding or 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	return s
end

-- Wrapping grid of fixed-size cells.
function Make.grid(parent: Instance, size: UDim2, pos: UDim2?, cell: Vector2): ScrollingFrame
	local s: ScrollingFrame = Make.new("ScrollingFrame", {
		Parent = parent,
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Selectable = false,
	})
	Make.new("UIGridLayout", {
		Parent = s,
		CellSize = UDim2.fromOffset(cell.X, cell.Y),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	return s
end

function Make.clear(container: Instance)
	for _, c in container:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIGridLayout") and not c:IsA("UIPadding") and not c:IsA("UICorner") then
			c:Destroy()
		end
	end
end

-- Horizontal fill bar; returns a setter (fraction 0..1, optional colour).
function Make.bar(parent: Instance, size: UDim2, pos: UDim2?, color: Color3?): (number, Color3?) -> ()
	local back = Make.frame(parent, size, pos, Color3.fromRGB(30, 24, 20), 6)
	local fill = Make.frame(back, UDim2.fromScale(0, 1), nil, color or T.good, 6)
	return function(f: number, c: Color3?)
		fill.Size = UDim2.fromScale(math.clamp(f, 0, 1), 1)
		if c then
			fill.BackgroundColor3 = c
		end
	end
end

function Make.stars(q: number): string
	return string.rep("★", q) .. string.rep("☆", 5 - q)
end

return Make
