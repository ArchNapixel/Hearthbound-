"""Bramble Slime (Monsters.BrambleSlime): slime base + thorny vine collar + two berries. Reference: reference/bramble.png.
Run: blender --background --python tools/mobs/bramble.py -- <round>   (passes 1-2, grey only)
Spec: Slime family, 4 w x 3 h x 4 d studs (thorns may add a little), budget 500-1500. Hook: spiked collar + red berries."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.dirname(__file__))
import mobkit as K
import slime as S
from mathutils import Vector

P = dict(S.P2, eye_z=2.35, eye_size=(0.32, 0.44))  # small round eyes above the collar
N = 8  # collar segments per half


def collar_pt(phi, lift=0.0):
    """Point on the collar at angle phi from the front (0 = -Y, pi = back): low at the front, rising to the back."""
    z = 1.4 + 0.45 * (1 - math.cos(phi)) / 2
    r, (nr, nz) = S.surface(P, z)
    r += 0.06 + lift
    return Vector((math.sin(phi) * r, -math.cos(phi) * r, z)), Vector((math.sin(phi) * nr, -math.cos(phi) * nr, nz))


def collar():
    parts = []
    pts = [collar_pt(i / N * math.pi) for i in range(N + 1)]
    for i, ((a, _), (b, _)) in enumerate(zip(pts, pts[1:])):
        parts.append(K.limb("vine%d" % i, a, b, 0.14, 0.14, seg=3, role="vine"))
    for i, (p, n) in enumerate(pts):
        tip = p + n * (0.45 if i % 2 else 0.3) + Vector((0, 0, 0.55 if i % 2 else 0.4))
        parts.append(K.cone("thorn%d" % i, p, tip, 0.15, seg=3, role="thorn"))
    return parts


def berries():
    out = []
    for i, (x, z) in enumerate([(0.3, 1.05)]):  # mirror makes the pair
        r, (nr, nz) = S.surface(P, z)
        y = -math.sqrt(max(r * r - x * x, 0))
        out.append(K.ellipsoid("berry%d" % i, (x, y - 0.12, z), (0.27, 0.27, 0.27), seg=8, rings=6, role="berry"))
    return out


def tendrils():
    """Curled vine tendrils on the +X side (mirror makes the other side): an inward spiral hugging the dome."""
    out = []
    for k, (phi, zc, turns) in enumerate([(math.radians(95), 0.8, 1.3), (math.radians(135), 0.6, 1.1)]):
        pts = []
        for i in range(6):
            t = i / 5
            ang = t * turns * math.tau
            rad = 0.42 * (1 - 0.7 * t)
            u, z = -rad * math.sin(ang) + (0.42 - rad * 0) * 0, zc + rad * (1 - math.cos(ang)) - 0.0
            u = rad * math.sin(ang) + 0.3 * (1 - t)
            r, _ = S.surface(P, min(z, 2.9))
            psi = phi + u / r
            pts.append(Vector((math.sin(psi) * (r + 0.04), -math.cos(psi) * (r + 0.04), z)))
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            out.append(K.limb("tend%d_%d" % (k, i), a, b, 0.08 * (1 - i / 8), 0.08 * (1 - (i + 1) / 8), seg=3, role="tendril"))
    return out


PALETTE = {"body": "#2F8A47", "eye": "#0A0A0A", "vine": "#6B4A32", "thorn": "#8A6040", "berry": "#C8302E", "tendril": "#58A858"}


def bramble(rnd, final=False):
    K.reset()
    parts = [S.drippy_body(P), S.eyes(P)] + collar() + berries()  # tendrils() dropped: unreadable at the 1500-tri budget
    ob = K.build("Monsters.BrambleSlime", parts)
    print("dims", K.dims(ob))
    fbx_dir = os.path.join(K.ROOT, "assets", "out", "fbx", "Monsters")
    ao = None
    if final:
        pins = {"Eyes": K.role_verts(ob, {"eye"})}  # no mouth: the collar and berries sit there
        K.apply_palette(ob, PALETTE, fbx_dir)
        ao = K.rig(ob, S.bones2(P["eye_z"]), pins, S.skin)
    K.render_views(ob, K.run_dir("bramble", rnd), colour=final)
    K.validate(ob, "Monsters.BrambleSlime", size=(4, 3, 4), fbx_path=os.path.join(fbx_dir, "BrambleSlime.fbx") if final else None)
    if ao:
        S.animate(ob, ao, rnd, name="bramble", eye_z=P["eye_z"], export=False)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["1"]
    bramble(int(a[0]), "final" in a)
