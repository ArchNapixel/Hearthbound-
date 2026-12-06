--!strict
-- Drives a slime model's bones (Root / Body / Top / Eyes / Mouth, see tools/mobs/slime.py).
-- Roblox Bone.Transform has no scale, so everything is translation: squash = Top/Body sink, blink = Eyes sink.
-- Procedural: idle breathing + blink, hop while moving. Authored in Blender (Data/SlimeAnims.json): Attack, Hurt, Death.
-- Models without the bones (the other slimes' older 3-bone rigs) just skip the missing ones.

local Anims = require(script.Parent.Data.SlimeAnims)

local SlimeAnimator = {}

type Rig = {
	model: Model,
	bones: { [string]: Bone },
	rest: { [string]: CFrame }?, -- bone rest rotation in model space, cached on the first Step
	skin: { [string]: { number } }?, -- Eyes / Mouth: { root weight, top weight } of the skin under them
	t: number,
	hopT: number?, -- seconds into the current hop; nil = resting. A hop always finishes (no mid-air reset)
	grace: number, -- keeps hopping this long after the last moving frame, so snapshot gaps don't stop a hop
	clip: string?,
	clipT: number,
	nextBlink: number,
	blinkT: number,
}

local function ss(z: number, a: number, b: number): number
	local t = math.clamp((z - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- Same skin blend as slime.py skin_w: how much of Root / Top the dome surface at height z follows.
local function skinW(z: number): (number, number)
	local wr = 1 - ss(z, 0, 1)
	return wr, ss(z, 1.2, 2.8) * (1 - wr)
end
local HOP = 1.4 -- seconds per hop: crouch 0-15 %, airborne 15-70 %, landing squash 70-100 %
local HOP_HEIGHT = 2.2
local BLINK_SINK = Vector3.new(0, 0, 0.25) -- model space: back into the body (front is -Z)

function SlimeAnimator.new(model: Model): Rig?
	local bones: { [string]: Bone } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	if not bones.Top then
		return nil
	end
	return { model = model, bones = bones, t = math.random() * 10, hopT = nil, grace = 0, clip = nil, clipT = 0, nextBlink = 2 + math.random() * 3, blinkT = 1 }
end

function SlimeAnimator.Play(rig: Rig, clip: "Attack" | "Hurt" | "Death")
	if rig.clip == "Death" then
		return
	end
	rig.clip, rig.clipT = clip, 0
end

local function sample(track: { { number } }, f: number): Vector3
	for i = 1, #track - 1 do
		local a, b = track[i], track[i + 1]
		if f >= a[1] and f <= b[1] then
			local u = (f - a[1]) / (b[1] - a[1])
			return Vector3.new(a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u, a[4] + (b[4] - a[4]) * u)
		end
	end
	local l = track[#track]
	return Vector3.new(l[2], l[3], l[4])
end

-- moving: the model is walking this frame (hop). dt: seconds.
function SlimeAnimator.Step(rig: Rig, dt: number, moving: boolean)
	local bones = rig.bones
	if not rig.rest then
		local rest, skin = {}, {}
		local pivot = rig.model:GetPivot()
		for n, b in bones do
			local cf = pivot:ToObjectSpace(b.WorldCFrame)
			rest[n] = cf.Rotation
			if n == "Eyes" or n == "Mouth" then
				local wr, wt = skinW(cf.Position.Y) -- the bone head sits at the face height
				skin[n] = { wr, wt }
			end
		end
		rig.rest, rig.skin = rest, skin
	end
	rig.t += dt
	local d: { [string]: Vector3 } = {}

	-- Hop: one arc per HOP seconds while walking. Timers always run (even under a clip) so the lift never snaps to the ground.
	rig.grace = if moving then 0.5 else rig.grace - dt
	if not rig.hopT and rig.grace > 0 then
		rig.hopT = 0
	end
	local hTop, hBody, hRoot = 0, 0, 0
	if rig.hopT then
		rig.hopT += dt
		local u = rig.hopT / HOP
		if u >= 1 then
			rig.hopT = nil
		elseif u < 0.15 then
			hTop = -0.5 * math.sin(u / 0.15 * math.pi) -- crouch
		elseif u < 0.7 then
			local s = math.sin((u - 0.15) / 0.55 * math.pi)
			hRoot, hTop = s * HOP_HEIGHT, 0.5 * s -- stretch while airborne
		else
			local s = math.sin((u - 0.7) / 0.3 * math.pi)
			hTop, hBody = -0.6 * s, -0.25 * s -- landing squash
		end
	end

	local clip = if rig.clip then Anims.clips[rig.clip] else nil
	if clip then
		rig.clipT += dt
		local f = rig.clipT * Anims.fps
		for n, track in clip.tracks do
			d[n] = sample(track, f)
		end
		d.Root = Vector3.new(0, hRoot, 0)
		if f >= clip.length and rig.clip ~= "Death" then
			rig.clip = nil
		end
	else
		local breathe = if rig.hopT then 0 else math.sin(rig.t * 2.2) * 0.08 -- breathing while resting
		d.Root, d.Top, d.Body = Vector3.new(0, hRoot, 0), Vector3.new(0, hTop + breathe, 0), Vector3.new(0, hBody, 0)
		rig.nextBlink -= dt
		if rig.nextBlink <= 0 then
			rig.nextBlink, rig.blinkT = 2.5 + math.random() * 3, 0
		end
		rig.blinkT += dt
		if rig.blinkT < 0.16 then
			d.Eyes = (d.Eyes or Vector3.zero) + BLINK_SINK * math.sin(rig.blinkT / 0.16 * math.pi)
		end
	end

	-- Keep the face glued to the skin: cancel the part of Body/Top motion the dome surface under it doesn't follow.
	local dB, dT = d.Body or Vector3.zero, d.Top or Vector3.zero
	local skin = rig.skin :: any
	if skin.Eyes then -- Eyes ride on Top
		d.Eyes = (d.Eyes or Vector3.zero) - skin.Eyes[1] * dB - (1 - skin.Eyes[2]) * dT
	end
	if skin.Mouth then -- Mouth rides on Body
		d.Mouth = (d.Mouth or Vector3.zero) - skin.Mouth[1] * dB + skin.Mouth[2] * dT
	end
	for n, b in bones do
		local v = d[n] or Vector3.zero
		b.Transform = CFrame.new((rig.rest :: any)[n]:Inverse() * v)
	end
end

return SlimeAnimator
