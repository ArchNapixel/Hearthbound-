--!strict
-- Resolves registry names (Data/Assets.luau) to art. Preload() fetches every asset with an id once
-- (in parallel, with a timeout) and keeps a template; Get/Place never yield: they clone the
-- template, or build the greybox stand-in through the caller's fallback when there is no asset
-- (no id, failed load, or not loaded yet). With every id at 0 the game is pure greybox.
-- Art can also live in the place itself, no upload needed: ServerStorage.Art/<Group>/<Name> mirrors
-- the registry name (Art/Vale/tree_oak = "Vale.tree_oak") and wins over ids. Rojo never touches it.

local AssetService = game:GetService("AssetService")
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Assets = require(ReplicatedStorage.Shared.Data.Assets)

local AssetLoader = {}

local templates: { [string]: Instance } = {}
local NOT_LOADED = { Sounds = true, Icons = true, CUTS = true, content = true }

local function entryOf(name: string): any
	local node: any = Assets
	for part in string.gmatch(name, "[^%.]+") do
		if type(node) ~= "table" then
			return nil
		end
		node = node[part]
	end
	return node
end

local function parseEntry(e: any): (number, string, number?)
	if type(e) == "number" then
		return e, "Model", nil
	elseif type(e) == "table" and type(e.id) == "number" then
		return e.id, e.kind or "Model", e.texture
	end
	return 0, "Model", nil
end

local function anchorAll(inst: Instance)
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	if inst:IsA("BasePart") then
		inst.Anchored = true
	end
end

local function load(name: string, e: any)
	local id, kind, texture = parseEntry(e)
	if id <= 0 then
		return
	end
	local ok, result = pcall(function(): Instance?
		if kind == "Mesh" then
			local mp = AssetService:CreateMeshPartAsync("rbxassetid://" .. id)
			if texture then
				mp.TextureID = "rbxassetid://" .. texture
			end
			return mp
		end
		local container = InsertService:LoadAsset(id)
		local kids = container:GetChildren()
		if #kids == 1 and (kids[1]:IsA("Model") or kids[1]:IsA("BasePart")) then
			local only = kids[1]
			only.Parent = nil
			container:Destroy()
			return only
		end
		return container
	end)
	if ok and result then
		anchorAll(result)
		templates[name] = result
	else
		warn(`[AssetLoader] {name} (id {id}) failed to load, using greybox: {result}`)
	end
end

-- Every loadable registry name with a non-zero id.
local function collect(): { { name: string, entry: any } }
	local out = {}
	local function walk(prefix: string, node: any, depth: number)
		for k, v in node do
			if type(k) == "string" and not (depth == 0 and NOT_LOADED[k]) then
				local name = if prefix == "" then k else prefix .. "." .. k
				local id = parseEntry(v)
				if id > 0 then
					table.insert(out, { name = name, entry = v })
				elseif type(v) == "table" and v.id == nil then
					walk(name, v, depth + 1)
				end
			end
		end
	end
	walk("", Assets, 0)
	return out
end

-- Templates from ServerStorage.Art (models imported straight into the place). Returns the count.
local function loadLocal(): number
	local root = ServerStorage:FindFirstChild("Art")
	local n = 0
	local function walk(prefix: string, folder: Instance)
		for _, c in folder:GetChildren() do
			if c:IsA("Folder") then
				walk(prefix .. c.Name .. ".", c)
			elseif c:IsA("Model") or c:IsA("BasePart") then
				local t = c:Clone()
				anchorAll(t)
				templates[prefix .. c.Name] = t
				n += 1
			end
		end
	end
	if root then
		walk("", root)
	end
	return n
end

-- Loads all assets in parallel; returns after all finish or `timeout` seconds pass.
function AssetLoader.Preload(timeout: number?)
	local localCount = loadLocal()
	if localCount > 0 then
		print(`[AssetLoader] {localCount} assets from ServerStorage.Art`)
	end
	local list = {}
	for _, item in collect() do
		if not templates[item.name] then
			table.insert(list, item)
		end
	end
	if #list == 0 then
		return
	end
	local pending = #list
	for _, item in list do
		task.spawn(function()
			load(item.name, item.entry)
			pending -= 1
		end)
	end
	local deadline = os.clock() + (timeout or 15)
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
	print(`[AssetLoader] {#list - pending}/{#list} assets ready`)
end

function AssetLoader.Has(name: string): boolean
	return (templates :: { [string]: any })[name] ~= nil
end

-- A fresh clone of the asset, else the fallback's result (or nil without a fallback).
function AssetLoader.Get(name: string, fallback: (() -> Instance)?): Instance?
	local t = templates[name]
	if t then
		return t:Clone()
	end
	return if fallback then fallback() else nil
end

-- Fits an instance into the box `size` centred at `cf` (uniform scale for models, Size for parts).
function AssetLoader.Fit(inst: Instance, cf: CFrame, size: Vector3)
	if inst:IsA("BasePart") then
		inst.Size = size
		inst.CFrame = cf
	elseif inst:IsA("Model") then
		local ext = inst:GetExtentsSize()
		local f = math.min(size.X / math.max(ext.X, 0.01), size.Y / math.max(ext.Y, 0.01), size.Z / math.max(ext.Z, 0.01))
		if f > 0 and math.abs(f - 1) > 1e-3 then
			inst:ScaleTo(inst:GetScale() * f)
		end
		-- Move the bounding-box centre (not the pivot) onto cf.
		local bb = inst:GetBoundingBox()
		inst:PivotTo(cf * bb:ToObjectSpace(inst:GetPivot()))
	end
end

-- Moves an already-fitted instance so its bounding-box centre sits on cf (no rescale).
function AssetLoader.Move(inst: Instance, cf: CFrame)
	if inst:IsA("BasePart") then
		inst.CFrame = cf
	elseif inst:IsA("Model") then
		local bb = inst:GetBoundingBox()
		inst:PivotTo(cf * bb:ToObjectSpace(inst:GetPivot()))
	end
end

-- Asset fitted into the greybox footprint (cf = centre, size = box), or the greybox itself.
-- The fallback builds the greybox (already parented and positioned) and returns it.
function AssetLoader.Place(parent: Instance, name: string, cf: CFrame, size: Vector3, fallback: () -> Instance): Instance
	local t = templates[name]
	if not t then
		return fallback()
	end
	local inst = t:Clone()
	inst.Name = string.match(name, "[^%.]+$") or name
	AssetLoader.Fit(inst, cf, size)
	inst.Parent = parent
	return inst
end

-- Food: the cut-specific asset, else the ingredient's Whole asset, else nil (caller uses greybox).
function AssetLoader.FoodName(ingredientId: string, cut: string): string?
	local exact = `Food.{ingredientId}.{cut}`
	if templates[exact] then
		return exact
	end
	local whole = `Food.{ingredientId}.Whole`
	return if templates[whole] then whole else nil
end

local function parts(inst: Instance): { BasePart }
	local out = {}
	if inst:IsA("BasePart") then
		table.insert(out, inst)
	end
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end

-- Recolours every part from its ORIGINAL colour (remembered on first use) via fn(base) -> colour.
-- SurfaceAppearance (textured meshes) is tinted through its Color property, starting from white.
function AssetLoader.Tint(inst: Instance, fn: (Color3) -> Color3)
	for _, p in parts(inst) do
		local base = p:GetAttribute("BaseColor")
		if typeof(base) ~= "Color3" then
			base = p.Color
			p:SetAttribute("BaseColor", base)
		end
		p.Color = fn(base :: Color3)
	end
	for _, d in inst:GetDescendants() do
		if d:IsA("SurfaceAppearance") then
			pcall(function()
				(d :: any).Color = fn(Color3.new(1, 1, 1))
			end)
		end
	end
end

-- Fades an instance: alpha 0 = as authored, 1 = invisible (original transparency remembered).
function AssetLoader.Fade(inst: Instance, alpha: number)
	for _, p in parts(inst) do
		local base = p:GetAttribute("BaseTransparency")
		if type(base) ~= "number" then
			base = p.Transparency
			p:SetAttribute("BaseTransparency", base)
		end
		local b = base :: number
		p.Transparency = b + (1 - b) * alpha
	end
end

-- Largest part by volume (sign text surface, prompt hosts on models).
function AssetLoader.LargestPart(inst: Instance): BasePart?
	local best, bestV = nil, -1
	for _, p in parts(inst) do
		local v = p.Size.X * p.Size.Y * p.Size.Z
		if v > bestV then
			best, bestV = p, v
		end
	end
	return best
end

AssetLoader.entryOf = entryOf

return AssetLoader
