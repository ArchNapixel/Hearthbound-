--!strict
-- Plays the goblin rig's clips (Data/GoblinAnims/<monster id>.json, authored by tools/mobs/goblin_anims.py: one set per goblin, since
-- each carries a different weapon) on a model's Bones.
-- Every clip stores, per bone and per 30 fps frame, a rotation delta about the joint in model axes; Roblox's Bone.Transform is
-- bone-local, so each delta is conjugated by the bone's rest rotation (measured on the first Step), like SlimeAnimator does for
-- translations. Three layers, all blended with quaternion slerps so nothing ever snaps:
--   1. locomotion: Idle <-> Walk <-> Sprint by the entity's measured speed. Walk and Sprint share one gait phase that advances
--      with the distance covered (feet match the ground speed) so they can be mixed at any point of the stride.
--   2. an action clip (a skill, Hurt or Death) faded in over the locomotion and out again at its end.
--   3. a short crossfade from whatever was drawn the frame before an action starts (Hurt in the middle of a Slash, etc.).

local AnimSets = script.Parent.Data.GoblinAnims

local BoneAnimator = {}

type Clip = { length: number, loop: boolean, speed: number?, rot: { [string]: { CFrame } }, root: { Vector3 } }
type Set = { clips: { [string]: Clip }, idle: Clip, walk: Clip, sprint: Clip, strideWalk: number, strideSprint: number }
type Action = { name: string, clip: Clip, t: number, fadeIn: number, fadeOut: number, hold: boolean }
export type Rig = {
	model: Model,
	set: Set,
	bones: { [string]: Bone },
	rest: { [string]: CFrame }?, -- bone rest rotation in model space
	restInv: { [string]: CFrame }?,
	v: number, -- smoothed ground speed, studs/s
	phase: number, -- gait phase 0..1
	idleT: number, -- seconds
	act: Action?,
	pose: { [string]: CFrame }, -- last drawn rotation delta per bone
	rootT: Vector3,
	snap: { [string]: CFrame }?, -- the pose before the last action started, fading out
	snapRoot: Vector3,
	snapW: number,
}

local FPS = 30
local sets: { [string]: Set } = {}

local function loadSet(id: string): Set?
	if sets[id] then
		return sets[id]
	end
	local mod = AnimSets:FindFirstChild(id)
	if not mod then
		return nil
	end
	local data: any = require(mod)
	local clips: { [string]: Clip } = {}
	for name, c in data.clips do
		local rot = {}
		for bone, frames in c.rot do
			local out = table.create(#frames)
			for i, q in frames do
				local m = math.sqrt(q[1] ^ 2 + q[2] ^ 2 + q[3] ^ 2 + q[4] ^ 2)
				out[i] = CFrame.new(0, 0, 0, q[1] / m, q[2] / m, q[3] / m, q[4] / m)
			end
			rot[bone] = out
		end
		local root = table.create(#c.root)
		for i, v in c.root do
			root[i] = Vector3.new(v[1], v[2], v[3])
		end
		clips[name] = { length = c.length, loop = c.loop, speed = c.speed, rot = rot, root = root }
	end
	local walk, sprint = clips.Walk, clips.Sprint
	local set = { clips = clips, idle = clips.Idle, walk = walk, sprint = sprint, strideWalk = (walk.speed :: number) * walk.length / FPS, strideSprint = (sprint.speed :: number) * sprint.length / FPS }
	sets[id] = set
	return set
end

local FADE = { Hurt = { 0.04, 0.12 }, Death = { 0.08, 0 } }
local DEFAULT_FADE = { 0.1, 0.18 } -- skills
local MAX_CADENCE = 3.5 -- gait cycles per second
local SNAP_TIME = 0.12
local SPEED_TAU = 0.12 -- seconds: smooths the 4 Hz position steps into a steady speed
local MOVE_FROM, MOVE_TO = 0.4, 2.0 -- Idle -> Walk
local SPRINT_FROM, SPRINT_TO = 6.5, 10 -- Walk -> Sprint

local function ss(x: number, a: number, b: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function rotAt(clip: Clip, bone: string, f: number): CFrame
	local fr = clip.rot[bone]
	if not fr then
		return CFrame.identity
	end
	local i = math.floor(f)
	local u = f - i
	local a = fr[i + 1]
	if u < 1e-4 then
		return a
	end
	return a:Lerp(fr[math.min(i + 2, #fr)], u)
end

local function rootAt(clip: Clip, f: number): Vector3
	local i = math.floor(f)
	local a = clip.root[i + 1]
	return a:Lerp(clip.root[math.min(i + 2, #clip.root)], f - i)
end

-- Frame to sample for a time in a clip: loops wrap, one-shots clamp on their last frame.
local function frameOf(clip: Clip, f: number): number
	if clip.loop then
		return f % clip.length
	end
	return math.clamp(f, 0, clip.length)
end

-- nil unless the model has the goblin rig (Hips, UpperArm.R ...) and `setId` (a monster id) has a clip set.
function BoneAnimator.new(model: Model, setId: string): Rig?
	local set = loadSet(setId)
	if not set then
		return nil
	end
	local bones: { [string]: Bone } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	if not (bones.Hips and bones["UpperArm.R"] and bones.Root) then
		return nil
	end
	return { model = model, set = set, bones = bones, v = 0, phase = math.random(), idleT = math.random() * 2, pose = {}, rootT = Vector3.zero, snapRoot = Vector3.zero, snapW = 0 }
end

-- Seconds a clip lasts.
function BoneAnimator.Length(rig: Rig, clip: string): number
	local c = rig.set.clips[clip]
	return if c then c.length / FPS else 0
end

-- Start an action. Hurt never interrupts a skill; Death interrupts everything and holds its last frame.
function BoneAnimator.Play(rig: Rig, name: string)
	local clip = rig.set.clips[name]
	local cur = rig.act
	if not clip or (cur and cur.hold) then
		return
	end
	if name == "Hurt" and cur and cur.name ~= "Hurt" then
		return
	end
	if rig.rest then -- fade from what is on screen right now
		rig.snap = table.clone(rig.pose)
		rig.snapRoot, rig.snapW = rig.rootT, 1
	end
	local f = FADE[name] or DEFAULT_FADE
	rig.act = { name = name, clip = clip, t = 0, fadeIn = f[1], fadeOut = f[2], hold = name == "Death" } :: Action
end

-- True while a skill clip (not Hurt) is playing: the model should face its target.
function BoneAnimator.Busy(rig: Rig): boolean
	local a = rig.act
	return a ~= nil and a.name ~= "Hurt"
end

-- dt: seconds since the last Step. speed: the model's ground speed this frame (studs/s).
function BoneAnimator.Step(rig: Rig, dt: number, speed: number)
	local bones = rig.bones
	local IDLE, WALK, SPRINT = rig.set.idle, rig.set.walk, rig.set.sprint
	if not rig.rest then
		if not rig.model.Parent then
			return -- the bones' world positions are only meaningful once the model is placed
		end
		local rest, inv = {}, {}
		local pivot = rig.model:GetPivot()
		for n, b in bones do
			local r = pivot:ToObjectSpace(b.WorldCFrame).Rotation
			rest[n], inv[n] = r, r:Inverse()
		end
		rig.rest, rig.restInv = rest, inv
	end
	local rest, restInv = rig.rest :: { [string]: CFrame }, rig.restInv :: { [string]: CFrame }
	dt = math.min(dt, 0.1)

	-- 1. locomotion
	rig.v += (math.min(speed, 16) - rig.v) * (1 - math.exp(-dt / SPEED_TAU))
	local wMove = ss(rig.v, MOVE_FROM, MOVE_TO)
	local wSprint = ss(rig.v, SPRINT_FROM, SPRINT_TO)
	rig.idleT += dt
	if wMove > 0 then
		-- short-legged goblins (the Sneak) would need a frantic cadence to keep their feet on the ground: past MAX_CADENCE the feet skate a little instead
		rig.phase = (rig.phase + math.min(dt * rig.v / (rig.set.strideWalk + (rig.set.strideSprint - rig.set.strideWalk) * wSprint), dt * MAX_CADENCE)) % 1
	end
	local fi = frameOf(IDLE, rig.idleT * FPS)
	local fw, fs = rig.phase * WALK.length, rig.phase * SPRINT.length
	local pose, rootT = rig.pose, Vector3.zero
	local loco: { [string]: CFrame } = {}
	for n in bones do
		local c = rotAt(IDLE, n, fi)
		if wMove > 0 then
			local m = rotAt(WALK, n, fw)
			if wSprint > 0 then
				m = m:Lerp(rotAt(SPRINT, n, fs), wSprint)
			end
			c = c:Lerp(m, wMove)
		end
		loco[n] = c
	end
	rootT = rootAt(IDLE, fi)
	if wMove > 0 then
		local m = rootAt(WALK, fw)
		if wSprint > 0 then
			m = m:Lerp(rootAt(SPRINT, fs), wSprint)
		end
		rootT = rootT:Lerp(m, wMove)
	end

	-- 2. action layer
	local act = rig.act
	local aw, af = 0, 0
	if act then
		act.t += dt
		local len = act.clip.length / FPS
		if act.t >= len and not act.hold then
			rig.act, act = nil, nil
		else
			af = math.min(act.t * FPS, act.clip.length)
			aw = ss(act.t, 0, act.fadeIn)
			if not act.hold and act.fadeOut > 0 then
				aw = math.min(aw, ss(len - act.t, 0, act.fadeOut))
			end
		end
	end
	if act then
		for n in bones do
			loco[n] = loco[n]:Lerp(rotAt(act.clip, n, af), aw)
		end
		rootT = rootT:Lerp(rootAt(act.clip, af), aw)
	end

	-- 3. crossfade from the pose drawn before the action started
	local snap = rig.snap
	if snap then
		rig.snapW -= dt / SNAP_TIME
		if rig.snapW <= 0 then
			rig.snap = nil
		else
			local w = ss(rig.snapW, 0, 1)
			for n in bones do
				loco[n] = loco[n]:Lerp(snap[n] or CFrame.identity, w)
			end
			rootT = rootT:Lerp(rig.snapRoot, w)
		end
	end

	for n, b in bones do
		local d = loco[n]
		pose[n] = d
		if n == "Root" then
			b.Transform = CFrame.new(restInv[n] * rootT)
		else
			b.Transform = restInv[n] * d * rest[n]
		end
	end
	rig.rootT = rootT
end

return BoneAnimator
