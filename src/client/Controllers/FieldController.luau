--!strict
-- Draws adventurer pawns and monsters in Thornwood Vale from the server's 4 Hz Field snapshots.
-- Models are local clones of ReplicatedStorage.FieldModels (the server builds them through
-- AssetLoader). Each snapshot becomes the new target: an entity glides from where it is drawn now
-- to the target over one snapshot period, so motion is smooth with no per-frame server writes.
-- Hits flash the model and float a damage number. MapController reads positions from here.
-- Tavern customers (P6) come from the Diners snapshot and use the same models-and-glide path.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)
local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Monsters = require(ReplicatedStorage.Shared.Data.Monsters)
local Customers = require(ReplicatedStorage.Shared.Data.Customers)
local SlimeAnimator = require(ReplicatedStorage.Shared.SlimeAnimator)

local PERIOD = 0.25 -- server snapshot interval
local DRAW_RANGE = 700 -- models farther than this from the camera are not re-pivoted
local MONSTER_RENDER = 70 -- monsters (model + name + HP bar) show only within this many studs of your character
local MONSTER_RENDER_HYST = 6 -- a shown monster stays until it is this much farther, so edge cases don't flicker

type Entity = {
	model: Model,
	host: BasePart?,
	label: TextLabel,
	hpFill: Frame,
	from: Vector3,
	to: Vector3,
	pos: Vector3,
	t0: number,
	yaw: number,
	data: any, -- last snapshot entry
	isPawn: boolean,
	isDiner: boolean,
	shown: boolean?, -- monsters: currently parented under the field folder (within render distance)
	anim: any?, -- SlimeAnimator rig (slime-family monsters whose model has bones)
	moving: boolean?,
	lastDraw: number?,
}

local FieldController = {}
local entities: { [string]: Entity } = {} -- pawns + monsters (Field snapshot)
local diners: { [string]: Entity } = {} -- tavern customers (Diners snapshot)
local dying: { [Entity]: boolean } = {} -- killed slimes still playing Death
local folder: Folder

-- Interpolated ground position of a pawn (adventurer id) or monster id, if it is in the field.
function FieldController.Position(key: string): Vector3?
	local e = entities[key]
	return if e then e.pos else nil
end

-- Last snapshot entry for an entity: pawns { k, o, n, c, x, z, s, hp, mh }, monsters { k, kind, x, z, hp, mh }.
function FieldController.Info(key: string): any
	local e = entities[key]
	return if e then e.data else nil
end

local function billboard(host: Instance, height: number): (TextLabel, Frame)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 54)
	bb.StudsOffsetWorldSpace = Vector3.new(0, height + 1.5, 0)
	bb.MaxDistance = 160 -- monsters are hidden past MONSTER_RENDER anyway (see draw)
	bb.AlwaysOnTop = false
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 40)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.4
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.Parent = bb
	local back = Instance.new("Frame")
	back.Size = UDim2.new(0.6, 0, 0, 8)
	back.Position = UDim2.new(0.2, 0, 0, 44)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 20)
	back.BorderSizePixel = 0
	back.Parent = bb
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(120, 200, 110)
	fill.BorderSizePixel = 0
	fill.Parent = back
	bb.Parent = host
	return l, fill
end

local function create(set: { [string]: Entity }, key: string, template: string, d: any, isPawn: boolean): Entity?
	local models = ReplicatedStorage:FindFirstChild("FieldModels")
	local t = models and models:FindFirstChild(template)
	if not t or not t:IsA("Model") then
		return nil
	end
	local model = t:Clone()
	model.Name = key
	local isDiner = set == diners
	local tint = if isPawn then Classes.byId[d.c] elseif isDiner then Customers.byId[d.c] else nil
	local body = model:FindFirstChild("Body", true)
	if tint and body and body:IsA("BasePart") then
		body.Color = Color3.fromRGB(tint.color[1], tint.color[2], tint.color[3])
	end
	local _, size = model:GetBoundingBox()
	local host = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	local label, fill = billboard(host or model, size.Y)
	if isDiner then
		-- Customers have no HP bar: a small name line plus a speech bubble on a dark backing (so
		-- long lines don't shrink the name). Drawn on top so walls and tables don't hide orders.
		local hpBack = fill.Parent :: Frame
		hpBack.Visible = false
		local bb = label.Parent :: BillboardGui
		bb.Size = UDim2.fromOffset(340, 100)
		bb.MaxDistance = 70
		bb.AlwaysOnTop = true
		label.Size = UDim2.new(1, 0, 0, 28)
		local bubble = Instance.new("TextLabel")
		bubble.Name = "Bubble"
		bubble.Size = UDim2.new(1, 0, 0, 64)
		bubble.Position = UDim2.fromOffset(0, 32)
		bubble.BackgroundColor3 = Color3.fromRGB(28, 22, 18)
		bubble.BackgroundTransparency = 0.15
		bubble.TextColor3 = Color3.fromRGB(250, 238, 215)
		bubble.Font = Enum.Font.GothamBold
		bubble.TextScaled = true
		bubble.TextWrapped = true
		bubble.Visible = false
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = bubble
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
		pad.Parent = bubble
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = 26
		cap.Parent = bubble
		bubble.Parent = bb
	end
	local pos = Vector3.new(d.x, d.y or 0, d.z)
	model:PivotTo(CFrame.new(pos))
	model.Parent = folder
	local e: Entity = { model = model, host = host, label = label, hpFill = fill, from = pos, to = pos, pos = pos, t0 = os.clock(), yaw = 0, data = d, isPawn = isPawn, isDiner = isDiner }
	if not isPawn and not isDiner then
		e.anim = SlimeAnimator.new(model) -- nil unless the model has the slime bones (Top, Eyes...), whatever its family
	end
	set[key] = e
	return e
end

local function refreshLabel(e: Entity)
	local d = e.data
	if e.isDiner then
		e.label.Text = d.n
		local bubble = (e.label.Parent :: Instance):FindFirstChild("Bubble") :: TextLabel?
		if bubble then
			bubble.Text = d.s
			bubble.Visible = d.s ~= ""
		end
		return
	end
	local frac = math.clamp(d.hp / math.max(1, d.mh), 0, 1)
	e.hpFill.Size = UDim2.fromScale(frac, 1)
	e.hpFill.BackgroundColor3 = if frac > 0.5 then Color3.fromRGB(120, 200, 110) elseif frac > 0.25 then Color3.fromRGB(240, 190, 70) else Color3.fromRGB(230, 90, 80)
	if e.isPawn then
		e.label.Text = `{d.n}\n{d.s}`
	else
		local def = Monsters.byId[d.kind]
		e.label.Text = if def then def.name else d.kind
		e.label.TextColor3 = Color3.fromRGB(255, 170, 150)
	end
end

local function upsert(set: { [string]: Entity }, key: string, template: string, d: any, isPawn: boolean, now: number)
	local e = set[key] or create(set, key, template, d, isPawn)
	if not e then
		return
	end
	if e.anim and e.data.ak and d.ak and d.ak ~= e.data.ak then
		SlimeAnimator.Play(e.anim, "Attack") -- the server counted a new attack by this monster
	end
	e.from = e.pos
	e.to = Vector3.new(d.x, d.y or 0, d.z)
	e.t0 = now
	e.data = d
	refreshLabel(e)
end

local function popNumber(e: Entity, h: any)
	local host = e.host
	if not host then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 50)
	bb.StudsOffsetWorldSpace = Vector3.new(math.random(-10, 10) / 10, 4, 0)
	bb.MaxDistance = 160
	bb.AlwaysOnTop = true
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextStrokeTransparency = 0.2
	l.Text = if h.m then "miss" elseif h.c then `{h.d}!` else tostring(h.d)
	l.TextColor3 = if h.m then Color3.fromRGB(220, 220, 220) elseif h.c then Color3.fromRGB(255, 210, 60) elseif e.isPawn then Color3.fromRGB(255, 110, 100) else Color3.new(1, 1, 1)
	l.Parent = bb
	bb.Parent = host
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(bb, info, { StudsOffsetWorldSpace = bb.StudsOffsetWorldSpace + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(l, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.95, function()
		bb:Destroy()
	end)
	if e.anim and not h.m then
		SlimeAnimator.Play(e.anim, "Hurt")
	end
	if not h.m then
		local hl = Instance.new("Highlight")
		hl.FillColor = Color3.fromRGB(255, 60, 40)
		hl.OutlineTransparency = 1
		hl.FillTransparency = 0.25
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = e.model
		TweenService:Create(hl, TweenInfo.new(0.3), { FillTransparency = 1 }):Play()
		task.delay(0.32, function()
			hl:Destroy()
		end)
	end
end

function FieldController.Start()
	folder = Instance.new("Folder")
	folder.Name = "FieldClient"
	folder.Parent = workspace

	Net.Listen("Field", function(s: any)
		local now = os.clock()
		local seen: { [string]: boolean } = {}
		for _, p in s.p do
			seen[p.k] = true
			upsert(entities, p.k, "Pawn", p, true, now)
		end
		for _, m in s.m do
			seen[m.k] = true
			upsert(entities, m.k, m.kind, m, false, now)
		end
		-- Hits first: a killing blow arrives in the snapshot that no longer lists the monster.
		for _, h in s.h do
			local e = entities[h.k]
			if e then
				popNumber(e, h)
			end
		end
		for key, e in entities do
			if not seen[key] then
				-- Let the last damage number float before the model goes.
				local model = e.model
				entities[key] = nil
				if e.anim then -- slimes play Death (held flat) and keep being drawn for the extra second
					SlimeAnimator.Play(e.anim, "Death")
					dying[e] = true
				end
				task.delay(if e.anim then 1.2 else 0.35, function()
					dying[e] = nil
					model:Destroy()
				end)
			end
		end
	end)

	Net.Listen("Diners", function(list: any)
		local now = os.clock()
		local seen: { [string]: boolean } = {}
		for _, c in list do
			seen[c.k] = true
			upsert(diners, c.k, "Customer", c, false, now)
		end
		for key, e in diners do
			if not seen[key] then
				diners[key] = nil
				e.model:Destroy()
			end
		end
	end)

	local function playerPos(camPos: Vector3): Vector3
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root.Position else camPos
	end

	local function draw(e: Entity, now: number, camPos: Vector3)
		local a = math.clamp((now - e.t0) / PERIOD, 0, 1)
		e.pos = e.from:Lerp(e.to, a)
		local dir = Vector3.new(e.to.X - e.from.X, 0, e.to.Z - e.from.Z) -- face the walk, ignore steps up onto a seat
		e.moving = dir.Magnitude > 0.05 and a < 1
		local dt = math.min(now - (e.lastDraw or now), 0.1)
		e.lastDraw = now
		if dir.Magnitude > 0.05 then
			e.yaw = math.atan2(-dir.X, -dir.Z)
		end
		if (e.pos - camPos).Magnitude <= DRAW_RANGE then
			local cf = CFrame.new(e.pos) * CFrame.Angles(0, e.yaw, 0)
			if e.isPawn and e.data.s == "Downed" then
				cf *= CFrame.Angles(math.rad(-80), 0, 0) -- lying on the ground
			end
			e.model:PivotTo(cf)
			if e.anim then
				SlimeAnimator.Step(e.anim, dt, e.moving == true)
			end
		end
		if not e.isPawn and not e.isDiner then -- monsters: render distance from the player
			local d = (e.pos - playerPos(camPos)).Magnitude
			local show = d <= MONSTER_RENDER + (if e.shown then MONSTER_RENDER_HYST else 0)
			if show ~= e.shown then
				e.shown = show
				e.model.Parent = if show then folder else nil
			end
		end
	end

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local cam = workspace.CurrentCamera
		local camPos = if cam then cam.CFrame.Position else Vector3.zero
		for _, e in entities do
			draw(e, now, camPos)
		end
		for e in dying do
			draw(e, now, camPos)
		end
		for _, e in diners do
			draw(e, now, camPos)
		end
	end)
end

return FieldController
