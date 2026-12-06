"""Jellyking Plop (Bosses.JellykingPlop), mini boss. Reference: reference/jellyking.png.
Run: blender --background --python tools/mobs/jellyking.py -- <round>   (passes 1-2, grey only)
Spec: slime family, ~7 w x 7 h x 6 d studs, budget 500-2500. Faceted flat-shaded (low segment counts, smooth=False).
Hook: orange crystal crown + toothy mouth + clawed arms. Pass 3 adds drips, vines, purple crystals, glowing eyes."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import mobkit as K
from mathutils import Vector

SEG = 10
PROF = [(0, 0), (3.1, 0), (3.0, 0.45), (2.4, 1.5), (1.95, 2.8), (2.2, 3.6), (2.75, 4.4), (2.7, 5.3), (2.0, 6.1), (0, 6.6)]


def rad(z):
    """Torso radius at height z (linear between profile points)."""
    for (r0, z0), (r1, z1) in zip(PROF, PROF[1:]):
        if z0 <= z <= z1 and z1 > z0:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return 0.0


def torso():
    return K.lathe("torso", PROF, SEG, smooth=False)


def arm():
    """+X arm raised out and forward, with a chunky hand and three claws curving down."""
    sh, el, hand = Vector((2.2, 0, 3.7)), Vector((3.0, -0.5, 4.0)), Vector((3.4, -1.7, 3.5))
    out = [K.limb("upper", sh, el, 1.0, 0.8, seg=5, smooth=False), K.limb("fore", el, hand, 0.8, 0.65, seg=5, smooth=False),
           K.ellipsoid("palm", hand, (0.7, 0.85, 0.45), seg=6, rings=4, smooth=False)]
    for i, dx in enumerate((-0.4, 0.0, 0.4)):
        b = hand + Vector((dx, -0.7, 0))
        out.append(K.cone("claw%d" % i, b, b + Vector((dx * 0.7, -0.9, -0.9)), 0.2, seg=4, role="claw"))
    return out


def face():
    ym = -(rad(4.7) - 0.05)
    out = [K.ellipsoid("mouth", (0, ym, 4.7), (1.2, 0.55, 0.95), seg=8, rings=4, role="mouth", smooth=False)]
    for i, x in enumerate((0.3, 0.85)):  # teeth: top row points down, bottom row points up (mirror doubles them)
        out.append(K.cone("tt%d" % i, (x, ym - 0.25, 5.4), (x, ym - 0.3, 4.6), 0.2, seg=3, role="tooth"))
        out.append(K.cone("tb%d" % i, (x, ym - 0.25, 4.05), (x, ym - 0.3, 4.7), 0.2, seg=3, role="tooth"))
    out.append(K.ellipsoid("eye", (0.7, -(rad(5.7) - 0.05), 5.7), (0.38, 0.14, 0.17), seg=6, rings=3, role="eye", smooth=False))
    return out


def crown():
    """Orange crystals ringing the head; the one on the centre line is the tallest."""
    out = [K.cone("c0", (0, -0.5, 6.1), (0, -0.5, 7.9), 0.55, seg=5, role="crystal")]
    for i, ang in enumerate((40, 90, 140)):
        a = math.radians(ang)
        base = Vector((math.sin(a) * 1.15, -math.cos(a) * 1.15, 6.0))
        out.append(K.cone("c%d" % (i + 1), base, base + Vector((math.sin(a) * 0.4, -math.cos(a) * 0.4, 1.4)), 0.45,
                          seg=5, role="crystal"))
    return out


def shoulder():
    out = []
    for i, (dx, dy, h) in enumerate([(0, 0, 1.4), (0.5, 0.5, 1.0), (0.5, -0.5, 1.0)]):
        b = Vector((2.5 + dx * 0.3, dy, 4.1))
        out.append(K.cone("sc%d" % i, b, b + Vector((0.4 + dx, dy * 0.5, h)), 0.5, seg=5, role="crystal"))
    return out


def skirt():
    r = [(0, 0), (3.5, 0), (3.7, 0.15), (3.3, 0.35), (2.5, 0.7), (0, 0.9)]
    return K.lathe("skirt", r, 12, role="shade", smooth=False)


def at(z, ang, lift=0.0):
    """Point on the torso at height z, angle ang from the front (0 = -Y, +90 = +X), lift studs out."""
    r = rad(z) + lift
    return Vector((math.sin(math.radians(ang)) * r, -math.cos(math.radians(ang)) * r, z))


def details():
    out = []
    # purple crystals: two in the crown ring, two on the shoulder cluster
    for i, (x, y, z, dx, dz) in enumerate([(0.55, -0.9, 6.2, 0.1, 1.1), (1.5, 0.7, 5.9, 0.5, 0.9),
                                           (2.6, -0.4, 4.2, 0.2, 1.2), (2.9, 0.4, 4.0, 0.7, 0.8)]):
        out.append(K.cone("pc%d" % i, (x, y, z), (x + dx, y, z + dz), 0.25, seg=4, role="crystal2"))
    # drips hanging from the forearm, hand and chin
    for i, (x, y, z, h) in enumerate([(3.0, -0.8, 3.7, 1.0), (3.4, -1.6, 3.3, 0.8), (0.0, -2.3, 4.0, 0.7), (1.9, -1.7, 3.6, 0.9)]):
        out.append(K.cone("drip%d" % i, (x, y, z), (x, y, z - h), 0.2, seg=4))
    # vine winding up the front-right of the torso, with a purple bud halfway
    pts = [at(1.2 + 0.35 * i, 25 + 18 * math.sin(i * 1.3) + 10 * i, -0.08) for i in range(7)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        out.append(K.limb("vine%d" % i, a, b, 0.12, 0.12, seg=3, role="vine"))
    out.append(K.ellipsoid("bud", pts[3], (0.2, 0.2, 0.2), seg=5, rings=3, role="crystal2"))
    # wavy puddle edge: flat lobes around the skirt rim
    for i, ang in enumerate((20, 55, 95, 130, 165)):
        a = math.radians(ang)
        out.append(K.ellipsoid("lobe%d" % i, (math.sin(a) * 3.4, -math.cos(a) * 3.4, 0.15), (0.75, 0.75, 0.2), seg=6, rings=3, role="shade"))
    return out


PALETTE = {"body": "#3FAF8F", "shade": "#2C8A6E", "crystal": "#E07A3A", "crystal2": "#A070D0", "vine": "#4B3A5E",
           "tooth": "#DCCBA4", "eye": "#F5EC7A", "mouth": "#17463A", "claw": "#6BD1AE"}
BONES = [("Root", (0, 0, 0), (0, 0, 0.9), None), ("Body", (0, 0, 0.9), (0, 0, 4.4), "Root"), ("Head", (0, 0, 4.4), (0, 0, 6.6), "Body")]


def jellyking(rnd, final=False, detail=True, rigged=True):
    K.reset()
    ob = K.build("Bosses.JellykingPlop", [torso(), skirt()] + arm() + face() + crown() + shoulder() + (details() if detail else []))
    print("dims", K.dims(ob))
    fbx_dir = os.path.join(K.ROOT, "assets", "out", "fbx", "Bosses")
    if final:
        K.apply_palette(ob, PALETTE, fbx_dir)
        if rigged:
            K.rig(ob, BONES)
    K.render_views(ob, K.run_dir("jellyking", rnd), colour=final)
    K.validate(ob, "Bosses.JellykingPlop", tier="mini", size=(8, 7.9, 7),
               fbx_path=os.path.join(fbx_dir, ("JellykingPlop.fbx" if rigged else "JellykingPlop_norig.fbx")) if final else None)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["1"]
    jellyking(int(a[0]), "final" in a, rigged="norig" not in a)
