"""Meadow Slime (Monsters.Slime): hero model and the slime family base. Reference: reference/slime.png.
Run: blender --background --python tools/mobs/slime.py -- <round> [final]   (final = colour + rig + FBX export)
Spec: Slime family, 4 w x 3 h x 4 d studs, budget 500-1500. Smooth glossy half-dome with a soft rolled foot,
two tall black oval eyes on the front (-Y). Hook: the clean dome + big oval eyes (no mouth)."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import mobkit as K

# Proportions (studs). Variants (Bramble/Moss/Brook/Spore) reuse body() and override these.
P = dict(radius=2.0, height=3.0, foot=0.3, foot_tuck=0.15, fullness=2.15, seg=24, rings=12,
         eye_z=1.75, eye_turn=19, eye_size=(0.48, 0.7), eye_pop=0.06)
PALETTE = {"body": "#2EA84A", "eye": "#0A0A0A"}  # reference/slime.png
BONES = [("Root", (0, 0, 0), (0, 0, 0.3), None), ("Body", (0, 0, 0.3), (0, 0, 1.7), "Root"),
         ("Top", (0, 0, 1.7), (0, 0, 3.0), "Body")]  # squash/stretch + bounce


def body(p=P, name="body"):
    """Dome: a short rolled foot, then a quarter-superellipse up to the crown (fullness 2 = ellipse, higher = broader shoulders)."""
    r, h, f, t = p["radius"], p["height"], p["foot"], p["foot_tuck"]
    prof = [(0, 0), (r - t, 0), (r - t * 0.25, f * 0.35), (r, f)]
    for i in range(1, p["rings"] + 1):
        a = i / p["rings"] * math.pi / 2
        e = 2 / p["fullness"]
        prof.append((r * math.cos(a) ** e, f + (h - f) * math.sin(a) ** e))
    prof[-1] = (0, h)
    return K.lathe(name, prof, p["seg"])


def surface(p, z):
    """Point radius and outward normal (in the r-z plane) of the dome at height z."""
    e = 2 / p["fullness"]
    pts = [(p["radius"] * math.cos(a) ** e, p["foot"] + (p["height"] - p["foot"]) * math.sin(a) ** e)
           for a in (i / 400 * math.pi / 2 for i in range(401))]
    i = min(range(400), key=lambda i: abs(pts[i][1] - z))
    (r0, z0), (r1, z1) = pts[i], pts[i + 1]
    n = (z1 - z0, -(r1 - r0))
    k = math.hypot(*n)
    return r0, (n[0] / k, n[1] / k)


def eyes(p=P):
    """Tall glossy ovals on the front (-Y), turned eye_turn degrees apart, sitting proud of the surface by eye_pop.
    Built on +X only; the Mirror modifier makes the other."""
    r, (nr, nz) = surface(p, p["eye_z"])
    a = math.radians(p["eye_turn"])
    out = (math.sin(a) * nr, -math.cos(a) * nr, nz)
    w, h = p["eye_size"]
    e = K.ellipsoid("eye", (0, 0, 0), (w / 2, 0.12, h / 2), seg=10, rings=6, role="eye")
    pos = (math.sin(a) * r + out[0] * p["eye_pop"], -math.cos(a) * r + out[1] * p["eye_pop"], p["eye_z"] + out[2] * p["eye_pop"])
    return K.place(e, pos, out)


def meadow(rnd, final=False):
    K.reset()
    ob = K.build("Monsters.Slime", [body(), eyes()])
    print("dims", K.dims(ob))
    fbx_dir = os.path.join(K.ROOT, "assets", "out", "fbx", "Monsters")
    if final:
        K.apply_palette(ob, PALETTE, fbx_dir)
        K.rig(ob, BONES)
    K.render_views(ob, K.run_dir("slime", rnd), colour=final)
    fbx = os.path.join(fbx_dir, "Slime.fbx") if final else None
    K.validate(ob, "Monsters.Slime", size=(4, 3, 4), fbx_path=fbx)


# ---- v2 (15k-budget remodel): drippy lobed foot, fuller base, plus mouth / cheeks / shine. Variants still use P + body().
P2 = dict(P, foot=0.55, foot_tuck=0.05, seg=48, rings=16, fullness=2.3)
PALETTE2 = dict(PALETTE, mouth="#0A0A0A", cheek="#FF8FA3", shine="#E8FFE8")
DRIP = dict(lobes=8, amp=0.07, height=0.8)  # even lobe count keeps the Mirror seam clean


def drippy_body(p=P2, d=DRIP):
    """body() with the lower rings scalloped into drip lobes (radius wobble fading out by d['height'])."""
    ob = body(p)
    for v in ob.data.vertices:
        w = max(0.0, 1 - v.co.z / d["height"])
        if w:
            k = 1 + d["amp"] * w * math.cos(d["lobes"] * math.atan2(v.co.y, v.co.x))
            v.co.x *= k
            v.co.y *= k
    return ob


def face_part(p, name, role, z, turn, radii, pop, smooth=True):
    """Ellipsoid sitting on the dome front at height z, turned `turn` degrees off -Y (0 = centre)."""
    r, (nr, nz) = surface(p, z)
    a = math.radians(turn)
    out = (math.sin(a) * nr, -math.cos(a) * nr, nz)
    e = K.ellipsoid(name, (0, 0, 0), radii, seg=10, rings=6, role=role, smooth=smooth)
    pos = (math.sin(a) * r + out[0] * pop, -math.cos(a) * r + out[1] * pop, z + out[2] * pop)
    return K.place(e, pos, out)


def meadow2(rnd, stage="body"):
    """stage: body (passes 1-2, clay only) | detail (adds face parts) | final (colour + rig + FBX)."""
    K.reset()
    parts = [drippy_body()]
    if stage != "body":
        parts += [eyes(P2),
                  face_part(P2, "mouth", "mouth", 1.2, 0, (0.38, 0.1, 0.1), 0.0),
                  face_part(P2, "cheek", "cheek", 1.3, 42, (0.34, 0.08, 0.2), 0.0),
                  face_part(P2, "shine", "shine", 2.45, 0, (0.4, 0.1, 0.16), 0.03)]
    ob = K.build("Monsters.Slime", parts)
    print("dims", K.dims(ob))
    fbx_dir = os.path.join(K.ROOT, "assets", "out", "fbx", "Monsters")
    ao = None
    if stage == "final":
        pins = {"Eyes": K.role_verts(ob, {"eye"}), "Mouth": K.role_verts(ob, {"mouth"})}
        K.apply_palette(ob, PALETTE2, fbx_dir)
        ao = K.rig(ob, BONES2, pins, skin)  # K.rig(...) for the other slimes: see slimes_rest.run
    K.render_views(ob, K.run_dir("slime", rnd), colour=stage == "final")
    K.validate(ob, "Monsters.Slime", size=(4, 3, 4), fbx_path=os.path.join(fbx_dir, "Slime.fbx") if stage == "final" else None)
    if ao:
        animate(ob, ao, rnd)


# ---- animation. Roblox Bone.Transform has no scale, so every clip is bone translation only (squash = Top/Body sink,
# blink = Eyes sink into the body). Deltas are Blender-axis offsets (front = -Y) per bone, parent-relative like a pose.
# Idle / Hop / blink are procedural in Luau (src/client/SlimeAnimator.luau); these three are authored here.
def bones2(eye_z=1.75, mouth_z=1.2):
    """Slime rig. Eyes/Mouth heads sit at the real face heights: SlimeAnimator reads them to keep the face on the skin."""
    return BONES + [("Eyes", (0, -1.9, eye_z), (0, -2.2, eye_z), "Top"), ("Mouth", (0, -1.95, mouth_z), (0, -2.2, mouth_z), "Body")]


BONES2 = bones2()
FPS = 30
CLIPS = {  # clip: {bone: [(frame, (dx, dy, dz)), ...]}  (frame 0 = rest; last frame is held by the player)
    "Attack": {"Top": [(0, (0, 0, 0)), (8, (0, 0.3, -0.5)), (12, (0, -1.0, 0.2)), (24, (0, 0, 0))],
               "Body": [(0, (0, 0, 0)), (8, (0, 0.2, -0.2)), (12, (0, -0.5, 0)), (24, (0, 0, 0))],
               "Mouth": [(0, (0, 0, 0)), (12, (0, -0.1, -0.1)), (24, (0, 0, 0))]},
    "Hurt": {"Top": [(0, (0, 0, 0)), (3, (0, 0.5, -0.4)), (14, (0, 0, 0))],
             "Body": [(0, (0, 0, 0)), (3, (0, 0.2, -0.1)), (14, (0, 0, 0))],
             "Eyes": [(0, (0, 0, 0)), (3, (0, 0.25, 0)), (10, (0, 0.25, 0)), (14, (0, 0, 0))],
             "Mouth": [(0, (0, 0, 0)), (3, (0, 0.12, -0.1)), (14, (0, 0, 0))]},
    "Death": {"Top": [(0, (0, 0, 0)), (8, (0, 0.2, -0.6)), (16, (0, 0, -1.3)), (30, (0, 0, -1.3))],
              "Body": [(0, (0, 0, 0)), (16, (0, 0, -0.35)), (30, (0, 0, -0.35))],
              "Eyes": [(0, (0, 0, 0)), (8, (0, 0.25, 0)), (30, (0, 0.25, 0))],
              "Mouth": [(0, (0, 0, 0)), (8, (0, 0.12, -0.1)), (30, (0, 0.12, -0.1))]},
}


def _ss(z, a, b):
    t = max(0.0, min(1.0, (z - a) / (b - a)))
    return t * t * (3 - 2 * t)


def skin_w(z):
    """(root, body, top) weights by height: the foot stays planted, the crown follows Top, smooth in between."""
    wt = _ss(z, 1.2, 2.8)
    wr = 1 - _ss(z, 0.0, 1.0)
    wt *= 1 - wr
    return wr, max(0.0, 1 - wr - wt), wt


def skin(co):
    wr, wb, wt = skin_w(co.z)
    return {"Root": wr, "Body": wb, "Top": wt}


def _at(keys, f):
    """Linear sample of [(frame, (dx, dy, dz))] at frame f."""
    for (f0, a), (f1, b) in zip(keys, keys[1:]):
        if f0 <= f <= f1:
            t = (f - f0) / (f1 - f0)
            return tuple(x + (y - x) * t for x, y in zip(a, b))
    return keys[-1][1]


def with_face(tracks, eye_z=1.75, mouth_z=1.2):
    """Add the Eyes (parent Top, z 1.75) and Mouth (parent Body, z 1.2) offsets that cancel what the dome surface under
    them does, so the face stays glued to the skin; the clip's own Eyes/Mouth entries (blink, flinch) ride on top."""
    zero = [(0, (0, 0, 0))]
    top, body = tracks.get("Top", zero), tracks.get("Body", zero)
    frames = sorted({f for k in (top, body) for f, _ in k})
    out = dict(tracks)
    for name, z, parent in (("Eyes", eye_z, "Top"), ("Mouth", mouth_z, "Body")):
        wr, wb, wt = skin_w(z)
        own = tracks.get(name, zero)
        keys = []
        for f in sorted(set(frames) | {f for f, _ in own}):
            dT, dB, o = _at(top, f), _at(body, f), _at(own, f)
            comp = [(-wr * b - (1 - wt) * t if parent == "Top" else -wr * b + wt * t) for t, b in zip(dT, dB)]
            keys.append((f, tuple(c + x for c, x in zip(comp, o))))
        out[name] = keys
    return out


def animate(ob, ao, rnd, name="slime", eye_z=1.75, mouth_z=1.2, export=True):
    """Make a Blender action per clip, render the key poses to renders/slime/anim_<clip>/, and write
    src/shared/Data/SlimeAnims.json (Roblox model axes: x, y up, z front = -Z) for the Luau player."""
    import json
    import bpy
    ao.animation_data_create()
    out = {"fps": FPS, "clips": {}}
    for clip, tracks in CLIPS.items():
        raw, tracks = tracks, with_face(tracks, eye_z, mouth_z)
        act = bpy.data.actions.new(clip)
        ao.animation_data.action = act
        for bone, keys in tracks.items():
            pb = ao.pose.bones[bone]
            m = pb.bone.matrix_local.to_3x3().inverted()
            for f, d in keys:
                pb.location = m @ K.Vector(d)
                pb.keyframe_insert("location", frame=f)
        out["clips"][clip] = {"length": max(f for k in tracks.values() for f, _ in k),
                              "tracks": {b: [[f, -d[0], d[2], d[1]] for f, d in ks] for b, ks in raw.items()}}  # raw: Luau adds the face compensation
        peak = {"Attack": 12, "Hurt": 3, "Death": 30}[clip]
        bpy.context.scene.frame_set(peak)
        K.render_views(ob, K.run_dir(name + "_anim_" + clip, rnd))
    ao.animation_data.action = None
    for pb in ao.pose.bones:
        pb.location = (0, 0, 0)
    if export:  # the clips are shared by every slime; the Meadow Slime run writes them
        path = os.path.join(K.ROOT, "src", "shared", "Data", "SlimeAnims.json")
        with open(path, "w") as fh:
            json.dump(out, fh, indent=1)
        print("wrote", path)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["1"]
    if "v2" in args:
        meadow2(int(args[0]), next((s for s in ("body", "detail", "final") if s in args), "body"))
    else:
        meadow(int(args[0]), final="final" in args)
