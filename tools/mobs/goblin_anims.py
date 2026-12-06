"""Goblin animation clips: authored here in Blender, previewed as renders, exported to src/shared/Data/GoblinAnims.json
(played by src/shared/BoneAnimator.luau; every goblin shares the rig, so one set of clips fits all of them).
Run: blender --background --python tools/mobs/goblin_anims.py -- <mob> <round> [clip ...] [f=<frame> ...] [nojson] [nopreview]
     mob: scout | scrapper | slinger | sneak | bomber | shaman | snaggletooth | skarg. Each goblin has its own clip set (it holds a
     different weapon): the scout's is below, the others are in goblin_sets.py. One set = src/shared/Data/GoblinAnims/<monster id>.json.
Renders: renders/goblin_<mob>/round_<n>/anim_<clip>.png (a contact sheet of the clip's key frames, side + 3/4; run montage.py).

Axes: poses are rotation deltas about the joint in MODEL axes (Blender: +X = goblin's left, front = -Y, +Z up), parent first, so
"rx = -30" on a thigh swings it 30 degrees forward and "rx = +30" on the Spine leans the torso forward. The export converts each
delta to Roblox model axes (the axes ride with the parent like any FK chain: a hand "ry -90" aims the dagger along the forearm); BoneAnimator conjugates it by the bone's rest rotation, exactly like the slime's translations.
The Root bone gets a per-frame height that keeps the lowest foot on the ground (so crouches and strides bob for free)."""
import json
import math
import os
import sys

import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.dirname(__file__))
import goblin as G
import goblins as GS
import mobkit as K
import goblin_sets

FPS = 30
TO_ROBLOX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Blender model axes -> Roblox model axes (det +1, a pure rotation)
DEG = math.pi / 180


from animlib import P, add, from_keys, leg, lerp_pose, ov  # noqa: E402


# Ready stance: a goblin crouch, knees bent, dagger arm cocked forward with the blade pointing ahead.
STANCE = add(leg("L", 6, 14), leg("R", 6, 14), P(Spine=(4, 0, 0), Head=(-5, 0, 0)),
             P(UpperArm_R=(-30, 10, 0), LowerArm_R=(-60, 0, 0), Hand_R=(-15, -90, 0), UpperArm_L=(-8, -8, 0), LowerArm_L=(-14, 0, 0)))


# ------------------------------------------------------------------------------------------------ loops
def idle(n=64):
    out = []
    for f in range(n + 1):
        b = math.sin(2 * math.pi * f / n)
        s = math.sin(2 * math.pi * f / n + 0.9)
        out.append(add(STANCE, P(Spine=(1.6 * b, 0, 0.8 * s), Head=(-1.4 * b + 0.4 * s, 0, -1.5 * s), Hips=(0, 0.8 * s, 1.0 * s),
                                  UpperArm_L=(1.8 * s, 0, 0), UpperArm_R=(1.0 * b, 0, 0), LowerArm_L=(2.0 * b, 0, 0))))
    return out


def gait(n, swing, knee_peak, lean, arm, elbow, flight, dagger_hold):
    """Run/walk cycle. Phase 0 = left leg passing under the body moving forward; right is half a cycle behind."""
    out = []
    for f in range(n + 1):
        ph = 2 * math.pi * f / n
        p = {}
        for side, off in (("L", 0.0), ("R", math.pi)):
            a = ph + off
            thigh = swing * math.sin(a) + 4
            knee = 6 + knee_peak * max(0.0, math.cos(a)) ** 1.5
            p = add(p, leg(side, thigh, knee))
        sw = math.sin(ph)
        # arms: opposite to the legs. The right hand holds the dagger up and back (a pumping elbow, blade forward).
        p = add(p, P(UpperArm_L=(arm * sw - 6, -6, 0), LowerArm_L=(-elbow - 14 * sw, 0, 0),
                     UpperArm_R=(-dagger_hold[0] - arm * 0.35 * sw, dagger_hold[1], 0), LowerArm_R=(-dagger_hold[2] - 8 * sw, 0, 0),
                     Hand_R=(dagger_hold[3], -90, 0)))
        p = add(p, P(Spine=(lean + 1.5 * math.cos(2 * ph), 0, -0.45 * swing * sw * 0.3), Hips=(0, 1.2 * sw, 0.35 * swing * sw * 0.3),
                     Head=(-lean * 0.9, 0, 0.3 * swing * sw * 0.2)))
        p["lift"] = flight * (1 - math.cos(2 * ph)) / 2  # airborne at the legs' widest, down as they pass
        out.append(p)
    return out


def walk():
    return gait(16, 36, 40, 8, 28, 20, 0.0, (30, 10, 60, -15))


def sprint():
    return gait(12, 62, 85, 30, 60, 70, 0.12, (38, 12, 75, -5))


# ------------------------------------------------------------------------------------------------ actions
# Frames are 30 fps. The server lands a hit CAST_PAD (0.25 s) after the windup, the client's picture lags a little behind that,
# so every clip's contact frame sits at about (wind + 0.1) s. Blade forward = Hand_R rz 90 once the forearm points ahead.
def stab():
    coil = ov(STANCE, P(UpperArm_R=(-6, 14, 0), LowerArm_R=(-76, 0, 0), Hand_R=(-10, -90, 0), Spine=(2, 0, -16), Hips=(0, 0, -6), Head=(-6, 0, 10),
                         UpperArm_L=(-14, -10, 0)), leg("L", 4, 16), leg("R", -4, 28))
    thrust = ov(STANCE, P(UpperArm_R=(-84, 2, 0), LowerArm_R=(-8, 0, 0), Hand_R=(-2, -90, 0), Spine=(12, 0, 16), Hips=(0, 0, 10),
                           Head=(-22, 0, -12), UpperArm_L=(16, -6, 0), LowerArm_L=(-36, 0, 0)), leg("L", 22, 30), leg("R", -12, 14), {"lift": -0.1})
    return from_keys([(0, STANCE, "lin"), (6, coil, "smooth"), (10, thrust, "snap"), (14, thrust, "lin"), (24, STANCE, "smooth")], 24)


def slash():
    back = ov(STANCE, P(UpperArm_R=(-50, 84, 0), LowerArm_R=(-40, 0, 0), Hand_R=(-10, -90, 0), Spine=(4, 0, -30), Hips=(0, 0, -12), Head=(-8, 0, 20),
                         UpperArm_L=(-22, 24, 0)), leg("L", 8, 20), leg("R", -8, 28), {"lift": -0.05})
    cross = ov(STANCE, P(UpperArm_R=(-70, -40, 0), LowerArm_R=(-16, 0, 0), Hand_R=(-6, -90, 0), Spine=(8, 0, 34), Hips=(0, 0, 14),
                          Head=(-12, 0, -22), UpperArm_L=(8, -30, 0)), leg("L", -6, 22), leg("R", 16, 24), {"lift": -0.08})
    return from_keys([(0, STANCE, "lin"), (10, back, "smooth"), (14, cross, "snap"), (19, cross, "lin"), (30, STANCE, "smooth")], 30)


def puncture():
    low = ov(STANCE, P(UpperArm_R=(8, 12, 0), LowerArm_R=(-52, 0, 0), Hand_R=(-30, -90, 0), Spine=(16, 0, -12), Hips=(0, 0, -8), Head=(-16, 0, 10),
                        UpperArm_L=(-26, -6, 0), LowerArm_L=(-50, 0, 0)), leg("L", 4, 38), leg("R", -4, 48), {"lift": -0.3})
    drive = ov(STANCE, P(UpperArm_R=(-76, 0, 0), LowerArm_R=(-4, 0, 0), Hand_R=(4, -90, 0), Spine=(28, 0, 18), Hips=(0, 0, 12), Head=(-30, 0, -10),
                          UpperArm_L=(20, -6, 0), LowerArm_L=(-22, 0, 0)), leg("L", 30, 42), leg("R", -14, 14), {"lift": -0.22})
    return from_keys([(0, STANCE, "lin"), (9, low, "smooth"), (13, drive, "snap"), (19, drive, "lin"), (28, STANCE, "smooth")], 28)


def lunge():
    coil = ov(STANCE, P(UpperArm_R=(10, 12, 0), LowerArm_R=(-70, 0, 0), Hand_R=(-10, -90, 0), Spine=(-2, 0, -12), Head=(6, 0, 8),
                         UpperArm_L=(-22, -10, 0)), leg("L", 20, 52), leg("R", 8, 66), {"lift": -0.4})
    leap = ov(STANCE, P(UpperArm_R=(-92, 2, 0), LowerArm_R=(-2, 0, 0), Hand_R=(0, -90, 0), Spine=(30, 0, 6), Hips=(14, 0, 0), Head=(-40, 0, 0),
                         UpperArm_L=(40, -30, 0), LowerArm_L=(-30, 0, 0)), leg("L", 40, 14), leg("R", -52, 60), {"lift": 0.5})
    land = ov(STANCE, P(UpperArm_R=(-82, 2, 0), LowerArm_R=(-8, 0, 0), Hand_R=(0, -90, 0), Spine=(22, 0, 10), Hips=(0, 0, 6), Head=(-28, 0, 0),
                         UpperArm_L=(24, -14, 0), LowerArm_L=(-26, 0, 0)), leg("L", 32, 52), leg("R", -16, 30), {"lift": -0.1})
    return from_keys([(0, STANCE, "lin"), (12, coil, "smooth"), (16, coil, "lin"), (21, leap, "snap"), (24, land, "out"), (28, land, "lin"), (40, STANCE, "smooth")], 40)


def flurry():
    def swing(side):  # side: +1 slash right-to-left, -1 left-to-right
        return ov(STANCE, P(UpperArm_R=(-66, -34 * side + 8, 0), LowerArm_R=(-16, 0, 0), Hand_R=(-6, -90, 0), Spine=(10, 0, 30 * side), Hips=(0, 0, 10 * side),
                             Head=(-14, 0, -18 * side), UpperArm_L=(6, 10, 0)), leg("L", 8, 22), leg("R", -4, 26), {"lift": -0.1})
    wind = ov(STANCE, P(UpperArm_R=(-46, 70, 0), LowerArm_R=(-36, 0, 0), Hand_R=(-10, -90, 0), Spine=(4, 0, -26), Hips=(0, 0, -10), Head=(-8, 0, 16)),
               leg("L", 6, 20), leg("R", -4, 30))
    return from_keys([(0, STANCE, "lin"), (8, wind, "smooth"), (12, swing(1), "snap"), (15, swing(1), "lin"), (18, swing(-1), "snap"), (21, swing(-1), "lin"),
                      (24, swing(1), "snap"), (28, swing(1), "lin"), (39, STANCE, "smooth")], 39)


def hurt():
    hit = ov(STANCE, P(Spine=(-14, 0, 8), Head=(18, 0, -10), UpperArm_R=(14, 10, 0), UpperArm_L=(18, -16, 0), Hips=(0, 0, -5)), leg("L", 8, 20), leg("R", -4, 20), {"lift": 0.02})
    return from_keys([(0, STANCE, "lin"), (3, hit, "out"), (6, hit, "lin"), (16, STANCE, "smooth")], 16)


def death():
    stagger = ov(STANCE, P(Spine=(-20, 0, 10), Head=(22, 0, -12), UpperArm_R=(20, 20, 0), UpperArm_L=(28, -26, 0), Hips=(-12, 0, 0)), leg("L", 14, 20), leg("R", -10, 22))
    fall = add(P(Hips=(-84, 0, 0), Spine=(-10, 0, 0), Head=(14, 0, 0), UpperArm_R=(10, 40, 0), UpperArm_L=(10, -40, 0), LowerArm_R=(-10, 0, 0), LowerArm_L=(-10, 0, 0)),
               leg("L", 22, 28), leg("R", 8, 40), {"lift": -0.55})
    return from_keys([(0, STANCE, "lin"), (5, stagger, "out"), (16, fall, "in"), (20, fall, "out"), (24, fall, "lin")], 24)


# clip: (builder, loop, authored speed in studs/s or None, contact frames for the preview sheet)
CLIPS = {
    "Idle": (idle, True, None, [0, 16, 32, 48]),
    "Walk": (walk, True, 4.8, [0, 4, 8, 12]),
    "Sprint": (sprint, True, 12.0, [0, 3, 6, 9]),
    "Stab": (stab, False, None, [0, 6, 10, 24]),
    "Slash": (slash, False, None, [0, 10, 14, 19]),
    "Puncture": (puncture, False, None, [0, 9, 13, 19]),
    "Lunge": (lunge, False, None, [0, 12, 21, 24]),
    "Flurry": (flurry, False, None, [0, 8, 12, 18, 24]),
    "Hurt": (hurt, False, None, [0, 3, 8]),
    "Death": (death, False, None, [0, 5, 12, 24]),
}
SETS = {"scout": ("goblin_scout", CLIPS), **goblin_sets.SETS}  # mob -> (monster id, clips)


# ------------------------------------------------------------------------------------------------ rig
def build(mob):
    asset, Pp, fn, palette, tier, size = GS.MOBS[mob]
    K.reset()
    parts = fn(Pp)
    G.hunch(Pp, parts["sym"] + parts["asym"])
    G.hunch(Pp, parts["legs"], upper=False)
    allp = parts["sym"] + parts["legs"] + parts["asym"]
    S = G.MOB_SCALE
    if Pp["height"]:  # bosses: scaled so feet-to-top matches the height, like goblin.make
        zs = [v.co.z for o in allp for v in o.data.vertices]
        S = Pp["height"] / (max(zs) - min(zs))
    G.xform(allp, Matrix.Scale(S, 4))
    ob = K.build(asset, parts["sym"] + parts["legs"], bevel=0, asym=parts["asym"], sharp_angle=55)
    pins = G.pins(Pp, ob, S)
    K.apply_palette(ob, palette, os.environ.get("TEMP", "."))
    ao = K.rig(ob, G.bones(Pp, S), pins, pin_only=set())
    return ob, ao, S


class Rig:
    def __init__(self, ao):
        self.ao = ao
        self.rest = {b.name: b.matrix_local.to_3x3() for b in ao.data.bones}
        for pb in ao.pose.bones:
            pb.rotation_mode = "QUATERNION"
        self.ob = ao.children[0]
        bpy.context.view_layer.update()
        self.rest_low = self.mesh_low()

    def mesh_low(self):
        """Lowest point of the skinned mesh right now (soles when standing, the back when lying)."""
        me = self.ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        z = min(v.co.z for v in me.vertices)
        self.ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh_clear()
        return z

    def apply(self, pose):
        """Set every bone for this pose, then drop the body so the lowest foot rests on the ground (plus the pose's lift)."""
        for pb in self.ao.pose.bones:
            r = pose.get(pb.name, (0, 0, 0))
            d = Euler([a * DEG for a in r], "ZYX").to_matrix()
            rest = self.rest[pb.name]
            pb.rotation_quaternion = (rest.inverted() @ d @ rest).to_quaternion()
            pb.location = (0, 0, 0)
        bpy.context.view_layer.update()
        low = self.mesh_low() - self.rest_low
        root = self.ao.pose.bones["Root"]
        root.location = self.rest["Root"].inverted() @ Vector((0, 0, -low + pose.get("lift", 0.0)))
        bpy.context.view_layer.update()

    def key(self, f):
        for pb in self.ao.pose.bones:
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)

    def stance_speed(self, poses):
        """Studs/s the stance foot slides back under the body over a loop: the ground speed this gait matches (no foot skating)."""
        ys = []
        for p in poses:
            self.apply(p)
            lo = min("LR", key=lambda s: self.ao.pose.bones["Foot." + s].head.z)
            ys.append((lo, self.ao.pose.bones["Foot." + lo].head.y))
        v = sorted((b[1] - a[1]) * FPS for a, b in zip(ys, ys[1:]) if a[0] == b[0])
        return v[len(v) // 2] if v else 0.0

    def sample(self):
        """(rotation quaternions in Roblox axes per bone, Root offset in Roblox axes) for the current pose."""
        rot = {}
        for pb in self.ao.pose.bones:
            rest = self.rest[pb.name]
            d = rest @ pb.rotation_quaternion.to_matrix() @ rest.inverted()
            q = (TO_ROBLOX @ d @ TO_ROBLOX.inverted()).to_quaternion()
            rot[pb.name] = [round(q.x, 3), round(q.y, 3), round(q.z, 3), round(q.w, 3)]
        root = self.ao.pose.bones["Root"]
        v = TO_ROBLOX @ (self.rest["Root"] @ root.location)
        return rot, [round(x, 3) for x in v]


def export(rig, clips):
    out = {"fps": FPS, "clips": {}}
    for name, (fn, loop, speed, _) in clips.items():
        poses = fn()
        act = bpy.data.actions.new(name)
        rig.ao.animation_data_create().action = act
        rot = {b: [] for b in rig.rest}
        root = []
        for f, p in enumerate(poses):
            rig.apply(p)
            rig.key(f)
            r, v = rig.sample()
            for b in rot:
                rot[b].append(r[b])
            root.append(v)
        ident = [0, 0, 0, 1]
        tracks = {b: fr for b, fr in rot.items() if b != "Root" and any(max(abs(a - c) for a, c in zip(q, ident)) > 1e-3 for q in fr)}
        if loop and speed:  # the speed the legs actually cover, so the client's stride sync leaves no foot skating
            measured = rig.stance_speed(poses)
            print("%s: authored for %.1f studs/s, legs cover %.2f" % (name, speed, measured))
            speed = round(measured, 2)
        out["clips"][name] = {"length": len(poses) - 1, "loop": loop, "speed": speed, "rot": tracks, "root": root}
    return out


# ------------------------------------------------------------------------------------------------ preview
def preview(ob, rig, clips, mob, rnd, only=None, res=420):
    sc = bpy.context.scene
    cam = K._setup(ob)
    bpy.data.objects["_pole"].hide_render = True
    sc.render.resolution_x = sc.render.resolution_y = res
    w, h, d = K.dims(ob)
    cam.data.ortho_scale = h * 1.5
    cam.data.clip_end = 400
    outdir = K.run_dir("goblin_" + mob, rnd)
    os.makedirs(outdir, exist_ok=True)
    views = (("side", (-1, 0, 0.12)), ("q", (-1, -1, 0.3)))
    for name, (fn, loop, speed, frames) in clips.items():
        poses = fn()
        for f in (only or frames):
            rig.apply(poses[min(f, len(poses) - 1)])
            for vn, dv in views:
                dv = Vector(dv).normalized()
                cam.location = Vector((0, 0, h * 0.48)) + dv * 40
                cam.rotation_euler = (-dv).to_track_quat("-Z", "Y").to_euler()
                sc.render.filepath = os.path.join(outdir, "_f_%s_%02d_%s.png" % (name, f, vn))
                bpy.ops.render.render(write_still=True)
        print("previewed", name)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    mob, rnd = a[0], int(a[1])
    sid, ALL = SETS[mob]
    names = [x for x in a[2:] if x in ALL]
    clips = {n: ALL[n] for n in (names or ALL)}
    ob, ao, _ = build(mob)
    rig = Rig(ao)
    if "nopreview" not in a:
        fr = [int(x[2:]) for x in a if x.startswith("f=")]
        preview(ob, rig, clips, mob, rnd, fr or None, 640 if fr else 420)
    if "nojson" not in a and not names:  # the JSON always holds the full set
        data = export(rig, ALL)
        path = os.path.join(K.ROOT, "src", "shared", "Data", "GoblinAnims", sid + ".json")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as fh:
            json.dump(data, fh, separators=(",", ":"))
        print("wrote", path, os.path.getsize(path), "bytes")
