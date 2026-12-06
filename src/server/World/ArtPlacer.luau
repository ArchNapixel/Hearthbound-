--!strict
-- Places art from the Blender pipeline (assets/blender) using a generated Data/*Art module (ValeArt,
-- HubArt): each asset stands on its authored origin, turned and scaled as the pipeline placed it.
-- Shared by ValeBuilder and HubBuilder.

local AssetLoader = require(script.Parent.AssetLoader)
local Greybox = require(script.Parent.Greybox)

local ArtPlacer = {}

-- Studio's 3D importer turns the pipeline's FBX files half a turn about Y (measured: ground tile
-- Vale_Tile_4_7 imported at z -825 instead of +825). Every import is turned the same way, so it is
-- undone here. Set to 0 if the exporter's axis_forward is ever changed and the art re-imported.
ArtPlacer.IMPORT_TURN = 180

-- "*_Glow" parts become Neon; non-solid art doesn't collide, touch or take raycasts.
function ArtPlacer.decorate(inst: Instance, solid: boolean)
	local list = inst:GetDescendants()
	table.insert(list, inst)
	for _, d in list do
		if d:IsA("BasePart") then
			if string.sub(d.Name, -5) == "_Glow" then
				d.Material = Enum.Material.Neon -- lanterns, runes, portal frame, windows, embers
				d.CastShadow = false
			end
			if not solid then
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
			end
		end
	end
end

-- Clones registry art `name` and stands its authored origin (base centre for props/landmarks, the map
-- origin for ground pieces) on `pos`, turned rotY degrees and scaled. `bounds` is the asset's authored
-- box from the Art module. nil when the art isn't loaded.
function ArtPlacer.place(parent: Instance, name: string, bounds: { number }?, asset: string, pos: Vector3, rotY: number, scale: number, solid: boolean): Instance?
	local inst = AssetLoader.Get(name)
	local b = bounds
	if not inst or not b then
		return nil
	end
	if scale ~= 1 then
		if inst:IsA("Model") then
			inst:ScaleTo(inst:GetScale() * scale)
		elseif inst:IsA("BasePart") then
			inst.Size *= scale
		end
	end
	-- Keep the geometry's imported world axes (Studio's import already maps Blender to Roblox axes);
	-- the model's pivot orientation is arbitrary, so never align to it. Move the bounding-box centre
	-- to the origin, turn it rotY about world Y, then put it where the authored centre belongs.
	local rot = CFrame.Angles(0, math.rad(rotY), 0)
	local turn = CFrame.Angles(0, math.rad(rotY + ArtPlacer.IMPORT_TURN), 0) -- applied to the imported geometry
	local target = pos + rot:VectorToWorldSpace(Vector3.new(b[1] + b[4], b[2] + b[5], b[3] + b[6]) * (scale / 2))
	if inst:IsA("Model") then
		local current = inst:GetBoundingBox().Position
		inst:PivotTo(CFrame.new(target) * turn * CFrame.new(-current) * inst:GetPivot())
	elseif inst:IsA("BasePart") then
		inst.CFrame = CFrame.new(target) * turn * CFrame.new(-inst.Position) * inst.CFrame
	end
	inst.Name = asset
	ArtPlacer.decorate(inst, solid)
	inst.Parent = parent
	return inst
end

-- Ground pieces are named "<tile>__<paletteName>": drop the palette texture and use that solid colour.
-- (Roblox shows huge parts with a low-res texture, which blurs the small palette cells to grey.)
function ArtPlacer.solidColors(inst: Instance, colors: { [string]: { number } })
	for _, d in inst:GetDescendants() do
		local key = string.match(d.Name, "__(.+)$")
		local rgb = key and colors[key]
		if rgb and d:IsA("MeshPart") then
			d.TextureID = ""
			d.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		end
	end
end

-- Signpost art (Vale.Vale_Signpost) at its authored size, standing on `pos` and facing `facing`, with
-- the text on its board part (Vale_Signpost_Board: the post's box is bigger, so LargestPart won't do).
-- Not fitted into Greybox.sign's 12 x 10.5 x 1 box: the post's depth would shrink it to ~40 % and
-- leave it floating. nil when the art isn't loaded (the caller builds the greybox sign).
function ArtPlacer.sign(parent: Instance, text: string, pos: Vector3, facing: Vector3, bounds: { number }?): Instance?
	local inst = ArtPlacer.place(parent, "Vale.Vale_Signpost", bounds, "Sign_" .. text, pos, math.deg(math.atan2(facing.X, facing.Z)), 1, false)
	if inst then
		local board = inst:FindFirstChild("Vale_Signpost_Board", true)
		local surface = if board and board:IsA("BasePart") then board else AssetLoader.LargestPart(inst)
		if surface then
			Greybox.signText(surface, text)
		end
	end
	return inst
end

-- Invisible anchor part holding one Attachment per "marker_*" scatter row (future VFX: smoke, embers,
-- butterflies, mist). Returns the part; add markers with ArtPlacer.marker.
function ArtPlacer.markerHost(parent: Instance, origin: Vector3): BasePart
	local p = Instance.new("Part")
	p.Name = "VfxMarkers"
	p.Size = Vector3.one
	p.CFrame = CFrame.new(origin)
	p.Anchored = true
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = parent
	return p
end

function ArtPlacer.marker(host: BasePart, asset: string, pos: Vector3)
	local a = Instance.new("Attachment")
	a.Name = string.sub(asset, 8) -- drop "marker_"
	a.Position = pos - host.Position
	a.Parent = host
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 0
	e.EmissionDirection = Enum.NormalId.Top
	e.Shape = Enum.ParticleEmitterShape.Disc
	if a.Name == "smoke" then -- chimney smoke: slow grey puffs that grow and fade
		e.Color = ColorSequence.new(Color3.fromRGB(200, 198, 195))
		e.Rate, e.Lifetime, e.Speed = 1.5, NumberRange.new(5, 7), NumberRange.new(2.5, 3.5)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 5) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		e.Acceleration = Vector3.new(1.5, 0, 0) -- a light breeze
	elseif a.Name == "embers" then -- forge / brazier sparks
		e.Color = ColorSequence.new(Color3.fromRGB(255, 150, 60))
		e.LightEmission = 1
		e.Rate, e.Lifetime, e.Speed = 5, NumberRange.new(1.5, 3), NumberRange.new(3, 6)
		e.Size = NumberSequence.new(0.3, 0)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	else
		e:Destroy()
		return
	end
	e.Parent = a
end

return ArtPlacer
