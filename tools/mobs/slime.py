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


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["1"]
    meadow(int(args[0]), final="final" in args)
