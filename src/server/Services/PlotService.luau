--!strict
-- Six claimable tavern plots. A player claims one per session; the tavern is rebuilt from
-- their saved upgrades. Plots free up when the owner leaves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(script.Parent.Parent.World.Greybox)
local TavernBuilder = require(script.Parent.Parent.World.TavernBuilder)
local Layout = require(ReplicatedStorage.Shared.Data.WorldLayout).Hub
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)

export type Plot = {
	index: number,
	cf: CFrame, -- plot centre, -Z faces the street
	model: Model,
	owner: Player?,
	tavern: Model?,
	prompt: ProximityPrompt,
	signLabel: TextLabel,
}

local PlotService = {}

local plots: { Plot } = {}
local byPlayer: { [Player]: Plot } = {}
local claimedCbs: { (Player, Plot) -> () } = {}
local releasedCbs: { (Player, Plot) -> () } = {}

function PlotService.OnClaimed(cb: (Player, Plot) -> ())
	table.insert(claimedCbs, cb)
end

function PlotService.OnReleased(cb: (Player, Plot) -> ())
	table.insert(releasedCbs, cb)
end

function PlotService.Get(player: Player): Plot?
	return byPlayer[player]
end

-- True if the player's character stands on their own plot (server-side anti-exploit check
-- for every kitchen/tavern intent).
function PlotService.InOwnPlot(player: Player): boolean
	local plot = byPlayer[player]
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not plot or not root then
		return false
	end
	local rel = plot.cf:PointToObjectSpace(root.Position)
	local half = Layout.plotSize / 2 + 4
	return math.abs(rel.X) <= half and math.abs(rel.Z) <= half and rel.Y < 40
end

function PlotService.Rebuild(player: Player)
	local plot = byPlayer[player]
	local data = DataService.Get(player)
	if not plot or not data then
		return
	end
	if plot.tavern then
		plot.tavern:Destroy()
	end
	plot.tavern = TavernBuilder.build(plot.model, plot.cf, player.DisplayName, data.tavern.upgrades)
	for _, cb in claimedCbs do
		task.spawn(cb, player, plot)
	end
end

local function release(player: Player)
	local plot = byPlayer[player]
	if not plot then
		return
	end
	for _, cb in releasedCbs do
		local ok, err = pcall(cb :: any, player, plot)
		if not ok then
			warn("[PlotService] release callback: " .. tostring(err))
		end
	end
	byPlayer[player] = nil
	plot.owner = nil
	if plot.tavern then
		plot.tavern:Destroy()
		plot.tavern = nil
	end
	plot.prompt.Enabled = true
	plot.signLabel.Text = "Vacant Plot"
end

local function claim(player: Player, plot: Plot)
	if plot.owner then
		Net.Fire("Notify", player, "This plot is taken.", "bad")
		return
	end
	if byPlayer[player] then
		Net.Fire("Notify", player, "You already own a tavern here.", "bad")
		return
	end
	if not DataService.Get(player) then
		Net.Fire("Notify", player, "Still loading your save...", "bad")
		return
	end
	plot.owner = player
	byPlayer[player] = plot
	player:SetAttribute("HasPlot", true)
	plot.prompt.Enabled = false
	plot.signLabel.Text = player.DisplayName .. "'s Tavern"
	PlotService.Rebuild(player)
	Net.Fire("Notify", player, "Welcome to your tavern! Visit the Market for staples.", "good")
end

local function buildPlot(index: number, center: Vector3, facing: string): Plot
	local dir = Greybox.dir(facing)
	local cf = CFrame.lookAt(center, center + dir)
	local model = Greybox.model(workspace:WaitForChild("Hub"), "Plot" .. index)
	local s = Layout.plotSize
	Greybox.part(model, "Lot", Vector3.new(s, 0.6, s), cf * CFrame.new(0, 0.3, 0), Color3.fromRGB(125, 115, 90), Enum.Material.Ground)
	-- Low fence on three sides, open to the street.
	local fence = Color3.fromRGB(110, 80, 50)
	Greybox.part(model, "FenceBack", Vector3.new(s, 3, 1), cf * CFrame.new(0, 1.5, s / 2), fence, Enum.Material.Wood)
	Greybox.part(model, "FenceL", Vector3.new(1, 3, s), cf * CFrame.new(-s / 2, 1.5, 0), fence, Enum.Material.Wood)
	Greybox.part(model, "FenceR", Vector3.new(1, 3, s), cf * CFrame.new(s / 2, 1.5, 0), fence, Enum.Material.Wood)
	-- Side-yard fences in line with the tavern's kitchen wall close the back yard off from the front:
	-- a gate on the east side (4-wide gap), a plain fence on the west. 18 = side-yard width.
	local yardZ = 18 -- TavernBuilder.Base (+6) + partition (z 12)
	local yard = s / 2 - 9
	Greybox.asset(model, "Tavern.YardGate", cf * CFrame.new(yard, 2, yardZ), Vector3.new(18, 4, 1), function()
		local g = Greybox.model(model, "YardGate")
		Greybox.part(g, "FenceA", Vector3.new(7, 3, 1), cf * CFrame.new(yard - 5.5, 1.5, yardZ), fence, Enum.Material.Wood)
		Greybox.part(g, "FenceB", Vector3.new(7, 3, 1), cf * CFrame.new(yard + 5.5, 1.5, yardZ), fence, Enum.Material.Wood)
		return g
	end)
	Greybox.part(model, "FenceYardW", Vector3.new(18, 3, 1), cf * CFrame.new(-yard, 1.5, yardZ), fence, Enum.Material.Wood)

	local signPos = (cf * CFrame.new(s / 2 - 14, 0, -s / 2 + 4)).Position
	local board = Greybox.sign(model, "Vacant Plot", signPos, dir)
	local label = (board:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui):FindFirstChildOfClass("TextLabel") :: TextLabel
	-- Keep both faces in sync by pointing the second face at the same text.
	local faces = {}
	for _, g in board:GetChildren() do
		if g:IsA("SurfaceGui") then
			table.insert(faces, g:FindFirstChildOfClass("TextLabel") :: TextLabel)
		end
	end
	label:GetPropertyChangedSignal("Text"):Connect(function()
		for _, l in faces do
			l.Text = label.Text
		end
	end)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Claim Tavern"
	prompt.ObjectText = "Plot " .. index
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = board

	local plot: Plot = { index = index, cf = cf, model = model, owner = nil, tavern = nil, prompt = prompt, signLabel = label }
	prompt.Triggered:Connect(function(player)
		claim(player, plot)
	end)
	return plot
end

function PlotService.Start()
	for i, p in Layout.plots do
		table.insert(plots, buildPlot(i, p.center, p.facing))
	end
	-- Release runs (via DataService) right before the profile is saved and ended.
	DataService.OnReleasing(function(player)
		release(player)
	end)
end

return PlotService
