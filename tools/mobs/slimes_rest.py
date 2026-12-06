"""Moss, Brook and Spore Slimes (Monsters.MossSlime / BrookSlime / SporeSlime), variants of the slime base.
References: reference/moss.png, brook.png, spore.png.
Run: blender --background --python tools/mobs/slimes_rest.py -- <moss|brook|spore> <round> [final]
Spec: 4 x 3 x 4 studs (Brook adds a puddle skirt), budget 500-15000 (v2 drippy body, rig and animation shared with slime.py). Hooks: moss cap + toadstools / puddle + pebble core / mushroom caps + spores."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.dirname(__file__))
import mobkit as K
import slime as S
from mathutils import Vector

P = S.P2  # v2 body (drippy foot); props are placed against it


def on_dome(x, y, lift=0.0):
    """Height of the dome crown surface at horizontal (x, y), for placing props on top."""
    d = math.hypot(x, y)
    e = 2 / P["fullness"]
    c = max(min(d / P["radius"], 1), 0) ** (1 / e)
    a = math.acos(c)
    return P["foot"] + (P["height"] - P["foot"]) * math.sin(a) ** e + lift


def toadstool(name, x, y, h, cap_r, role_stem="stem", role_cap="cap", z0=None, tilt=(0, 0)):
    z0 = on_dome(x, y, -0.1) if z0 is None else z0
    top = (x + tilt[0] * h, y + tilt[1] * h, z0 + h)
    return [K.limb(name + "s", (x, y, z0), top, 0.09 + cap_r * 0.1, 0.07 + cap_r * 0.08, seg=3, role=role_stem),
            K.ellipsoid(name + "c", (top[0], top[1], top[2] + 0.02), (cap_r, cap_r, cap_r * 0.55), seg=7, rings=3, role=role_cap)]


def blob(name, loc, r, role):
    return K.ellipsoid(name, loc, (r, r * 0.85, r * 0.8), seg=7, rings=4, role=role)


def face(mouth=True):
    """Mouth + cheeks from the Meadow Slime v2 (pass mouth=False where a prop sits there)."""
    out = [S.face_part(P, "cheek", "cheek", 1.3, 42, (0.34, 0.08, 0.2), 0.0)]
    return out + ([S.face_part(P, "mouth", "mouth", 1.2, 0, (0.38, 0.1, 0.1), 0.0)] if mouth else [])


def moss():
    parts = [S.drippy_body(P), S.eyes(P)] + face(True)
    # cap: a shell hugging the dome crown (offset 0.13) with a rolled lip, like the reference's hat
    prof = [(0, P["height"] + 0.13)]
    for i in range(1, 7):
        z = P["height"] - i * (P["height"] - 2.1) / 6
        prof.insert(0, (S.surface(P, z)[0] + 0.22, z))
    prof = [(prof[0][0] + 0.12, 1.95)] + prof  # lip flares out and down
    parts.append(K.lathe("cap", prof[::-1][::-1], seg=16, role="moss"))
    parts += toadstool("m1", 0.55, 0.2, 0.75, 0.3, z0=2.75, tilt=(0.1, 0)) + toadstool("m2", 0.0, -0.3, 0.45, 0.2, z0=2.95)
    parts.append(blob("patch", (1.55, -1.1, 0.8), 0.42, "moss"))
    return parts


def brook():
    parts = [S.drippy_body(P), S.eyes(P)] + face(False)
    parts.append(K.lathe("puddle", [(0, 0), (3.0, 0), (3.2, 0.1), (3.0, 0.2), (2.55, 0.17), (2.35, 0.3), (2.0, 0.28), (1.75, 0.4), (0, 0.4)],
                         seg=20, role="puddle"))
    parts.append(K.ellipsoid("pebble", (0, -1.7, 0.85), (0.85, 0.55, 0.65), seg=12, rings=8, role="core"))
    for i, (x, y, z) in enumerate([(1.85, -0.55, 1.3), (1.9, -0.15, 0.95)]):
        parts.append(K.ellipsoid("drip%d" % i, (x, y, z), (0.16, 0.16, 0.26), seg=6, rings=4, role="drip"))
    return parts


def spore():
    parts = [S.drippy_body(P), S.eyes(P)] + face(True)
    # glow patches under the eyes (the reference's lit eyes), merged flat on the surface
    r, (nr, nz) = S.surface(P, 1.5)
    a = math.radians(19)
    g = K.ellipsoid("glow", (0, 0, 0), (0.4, 0.1, 0.3), seg=8, rings=4, role="glow")
    parts.append(K.place(g, (math.sin(a) * r, -math.cos(a) * r, 1.5), (math.sin(a) * nr, -math.cos(a) * nr, nz)))
    parts += toadstool("big", 0.7, 0.3, 0.85, 0.5, "stem", "pink", tilt=(0.15, 0.0))
    parts += toadstool("o1", 1.1, -0.35, 0.3, 0.26, "stem", "orange", z0=1.95, tilt=(0.25, 0))
    parts += toadstool("o2", 0.35, -0.55, 0.28, 0.24, "stem", "orange", tilt=(0, -0.2))
    for i, (x, y, z) in enumerate([(0, 0.2, 4.3), (0.5, 0, 4.0), (0.25, -0.3, 4.55), (0.8, 0.3, 4.4), (0.0, 0.5, 3.9)]):
        parts.append(K.ellipsoid("sp%d" % i, (x, y, z), (0.17, 0.17, 0.17), seg=5, rings=3, role="spore"))
    return parts


MOBS = {
    "moss": ("Monsters.MossSlime", "MossSlime", moss, (4, 3.9, 4),
             {"body": "#9AB84A", "eye": "#0A0A0A", "moss": "#4F7A2E", "stem": "#E8D7B0", "cap": "#D2603A", "mouth": "#0A0A0A", "cheek": "#E8A06A"}),
    "brook": ("Monsters.BrookSlime", "BrookSlime", brook, (6.4, 3, 6.4),
              {"body": "#5FB3D9", "eye": "#0A0A0A", "puddle": "#8FD0EA", "core": "#CFEFFA", "drip": "#8FD0EA", "cheek": "#F2A0C0"}),
    "spore": ("Monsters.SporeSlime", "SporeSlime", spore, (4, 4.6, 4),
              {"body": "#4F6F63", "eye": "#0A0A0A", "glow": "#F2E36B", "stem": "#C9A98A", "pink": "#C96AA8",
               "orange": "#D98C3F", "spore": "#EFE4B8", "mouth": "#0A0A0A", "cheek": "#E8809A"}),
}


def run(key, rnd, final):
    aid, fname, fn, size, pal = MOBS[key]
    K.reset()
    ob = K.build(aid, fn())
    print("dims", K.dims(ob))
    fbx_dir = os.path.join(K.ROOT, "assets", "out", "fbx", "Monsters")
    ao = None
    if final:
        pins = {"Eyes": K.role_verts(ob, {"eye"}), "Mouth": K.role_verts(ob, {"mouth"})}
        K.apply_palette(ob, pal, fbx_dir)
        ao = K.rig(ob, S.bones2(P["eye_z"]), pins, S.skin)
    K.render_views(ob, K.run_dir(key, rnd), colour=final)
    K.validate(ob, aid, size=size, fbx_path=os.path.join(fbx_dir, fname + ".fbx") if final else None)
    if ao:
        S.animate(ob, ao, rnd, name=key, eye_z=P["eye_z"], export=False)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    run(a[0], int(a[1]), "final" in a)
