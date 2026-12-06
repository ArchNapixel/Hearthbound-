"""The goblin family on the shared base (tools/mobs/goblin.py). References: reference/goblin_*.png, boss_*.png.
Run: blender --background --python tools/mobs/goblins.py -- <mob> <round> [colour] [final]
     mob: scout | scrapper | slinger | sneak | bomber | shaman | snaggletooth | skarg   (final: rig + FBX export)
Smooth-shaded, budget up to 20k tris (user, 2026-12-06). Props a hand holds use roles in P["held"] (pinned to that hand)."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.dirname(__file__))
import goblin as G
import mobkit as K
from goblin import B, C, E, L, R, V, at, frame
from mathutils import Matrix

COMMON = {"skin": "#608466", "hand": "#608466", "torso": "#608466", "eye": "#141414", "mouth": "#2A1A16", "tooth": "#E8E0C8",
          "hair": "#7A5233", "cloth": "#6E6A58", "cloth2": "#5F5A4A", "rope": "#B8A47E", "pouch": "#7B5B3E",
          "wrap": "#6B675C", "wrap2": "#8A8577", "wood": "#6B4A32", "metal": "#9A5A34"}


def pal(**kw):
    p = dict(COMMON)
    p.update({k: v for k, v in kw.items()})
    return p


# ------------------------------------------------------------------------------------------------ Scout (hero)

SCOUT = G.spec()
SCOUT_FIST = V((-0.66, -0.1, 0.88))


def dagger(c, f=None, length=0.6, w=0.17, role="metal", grip="wood", guard=True):
    """Dagger through a fist at c; f = the fist frame (identity: blade out along -X, flat face to the front)."""
    f = f or frame((-1, 0, 0))
    n = f @ V((0, 1, 0))
    o = [L("grip", at(c, f, 0.13, 0, 0), at(c, f, -0.11, 0, 0), 0.035, 0.035, seg=12, role=grip),
         E("pommel", at(c, f, 0.14, 0, 0), (0.045,) * 3, seg=12, rings=8, role=role)]
    if guard:
        g = K.box("guard", (0, 0, 0), (0.04, 0.08, 0.24), role=role)
        G.xform([g], Matrix.Translation(at(c, f, -0.125, 0, 0)) @ f.to_4x4())
        o.append(g)
    o.append(B("blade", at(c, f, -0.145, 0, 0), at(c, f, -0.145 - length * 0.76, 0, 0.04 * length / 0.6), w, 0, 0.04,
               normal=n, role=role, widths=[(0.7, w * 0.82)]))
    return o


def scout_parts(P):
    lw, rw = P["arms"]["L"][2], P["arms"]["R"][2]
    return dict(sym=G.head(P) + G.torso(P) + G.scout_outfit(), legs=G.legs(P),
                asym=G.arms(P) + G.fist("R", rw, SCOUT_FIST) + G.open_hand("L", lw, (0.66, -0.08, 0.88)) +
                dagger(SCOUT_FIST))


def plank(name, c, f, x0, x1, w, h, twist=0.0, role="wood"):
    """A box from local x0 to x1 along a fist frame's axis (club planks): w across, h through, twisted about the axis."""
    o = K.box(name, (0, 0, 0), (abs(x1 - x0), w, h), role=role)
    G.xform([o], Matrix.Translation(at(c, f, (x0 + x1) / 2, 0, 0)) @ f.to_4x4() @ Matrix.Rotation(twist, 4, "X"))
    return o


def club(c, f, length=0.95):
    """Blocky splintered plank club through a fist: a round grip, then lashed planks with splinters and nails."""
    o = [R("clubgrip", at(c, f, 0.12, 0, 0), at(c, f, -0.2, 0, 0), 0.045, 0.05, seg=12, role="wood"),
         plank("plank0", c, f, -0.18, -length, 0.17, 0.14, 0.1),
         plank("plank1", c, f, -0.32, -length + 0.07, 0.15, 0.16, 0.9, role="wood2"),
         plank("plank2", c, f, -0.45, -length - 0.05, 0.13, 0.13, -0.5)]
    for i, x in enumerate((-0.3, -0.5)):  # rope lashing round the planks
        o.append(L("lash%d" % i, at(c, f, x + 0.025, 0, 0), at(c, f, x - 0.025, 0, 0), 0.13, 0.13, seg=12, role="lash"))
    for i, (t, dy, dz) in enumerate(((0.62, 1, 0.3), (0.74, -0.6, 0.8), (0.86, 0.2, -1), (0.95, -1, -0.2), (0.98, 0.5, 0.9))):
        n = V((0, dy, dz)).normalized()
        base = at(c, f, *(V((-length * t, 0, 0)) + n * 0.05))
        tip = at(c, f, *(V((-length * t - 0.02, 0, 0)) + n * 0.17))
        o.append(C("splinter%d" % i, base, tip, 0.03, seg=6, role="wood2" if i % 2 else "nail"))
    return o


SCRAPPER = G.spec(
    hair=False, mouth="frown", chest=((0, 0.0, 1.58), (0.34, 0.25, 0.32)), arm_r=1.3, leg_r=1.25, neck_r=0.17,
    armwrap="bracer", hunch=0.08, ear_base=(0.28, 0.02, 2.42), ear_tip=(1.0, 0.12, 2.6), boot_s=1.05,
    arms={"L": ((0.4, 0.0, 1.7), (0.58, 0.04, 1.3), (0.64, -0.04, 0.98)),
          "R": ((-0.4, 0.0, 1.7), (-0.58, 0.0, 1.3), (-0.6, -0.14, 1.0))},
    hands={"L": (0.7, -0.06, 0.86), "R": (-0.6, -0.2, 0.9)}, hip=(0.22, 0.0, 0.9),
    cloth=("leather",), held=(), pins={"helmet": "Head", "rivet": "Head", "scar": "Head", "plate": "Spine",
                                     "plate2": "Spine", "strap": "Spine", "wood": "Hand.R", "wood2": "Hand.R",
                                     "nail": "Hand.R", "lash": "Hand.R"})
SCRAPPER_FIST = V((-0.6, -0.24, 0.9))


def scrapper_parts(P):
    helmet = [K.lathe("helmet", [(0, 2.93), (0.18, 2.905), (0.3, 2.84), (0.37, 2.74), (0.39, 2.62), (0.46, 2.57),
                                 (0.46, 2.53), (0, 2.53)], seg=28, role="helmet", scale=(1, 0.95, 1))]
    helmet += [E("rivet%d" % i, G.ring_pt(0.395, 2.62, a, 0.95), (0.03,) * 3, seg=8, rings=6, role="rivet")
               for i, a in enumerate((0.25, 0.9, 1.6, 2.4))]
    helmet += [R("scar_a", (0.15, -0.39, 2.34), (0.27, -0.36, 2.24), 0.013, 0.013, seg=8, role="scar"),
               R("scar_b", (0.15, -0.385, 2.24), (0.27, -0.365, 2.34), 0.013, 0.013, seg=8, role="scar")]
    # stocky tunic: wider than the chest (0.34 x 0.25) so no skin shows through at the sides
    wide = [(0, 1.88), (0.3, 1.88), (0.37, 1.74), (0.38, 1.6), (0.35, 1.4), (0.36, 1.25), (0.4, 1.1), (0.44, 0.95),
            (0.47, 0.8), (0.49, 0.68), (0, 0.68)]
    armour = [K.box("plate_c", (0, -0.31, 1.56), (0.3, 0.05, 0.26), rot=(0.12, 0, 0), role="plate"),
              K.box("plate_u", (0.21, -0.27, 1.68), (0.17, 0.05, 0.15), rot=(0.1, 0, 0.35), role="plate2"),
              K.box("plate_l", (0.22, -0.28, 1.42), (0.16, 0.05, 0.14), rot=(0.05, 0, -0.25), role="plate"),
              R("strap_a", (0.34, -0.17, 1.84), (0.02, -0.34, 1.52), 0.022, 0.022, seg=8, role="strap"),
              R("strap_b", (0.02, -0.34, 1.52), (0.32, -0.26, 1.3), 0.022, 0.022, seg=8, role="strap"),
              E("pauldron", (0.42, 0.0, 1.8), (0.2, 0.21, 0.13), seg=20, rings=12, role="plate2"),
              E("pauldron2", (0.5, 0.0, 1.7), (0.15, 0.18, 0.1), seg=16, rings=10, role="plate")]
    outfit = (G.tunic(wide, role="leather") + G.belt(r=0.37) + armour +
              G.tatters(0.72, 0.47, [0.15, 0.55, 0.9, 2.0, 2.5], "leather"))
    lw, rw = P["arms"]["L"][2], P["arms"]["R"][2]
    f = frame((0.9, -0.35, 0.05))
    return dict(sym=G.head(P, helmet) + G.torso(P) + outfit, legs=G.legs(P),
                asym=G.arms(P) + G.fist("R", rw, SCRAPPER_FIST, (0.9, -0.35, 0.05)) +
                G.open_hand("L", lw, (0.7, -0.06, 0.88)) + club(SCRAPPER_FIST, f))


def chain(name, pts, r, role, seg=8):
    """Capsules through a list of points (cords, straps). Radii alternate a hair so joint rings never coincide."""
    return [R("%s%d" % (name, i), a, b, r * (1.03 if i % 2 else 1.0), r * (1.0 if i % 2 else 1.03), seg=seg, role=role)
            for i, (a, b) in enumerate(zip(pts, pts[1:]))]


def loop(c, rx, rz, n=10, tilt=0.0):
    """Points round an upright ellipse (a coil loop hanging under a hand), in the XZ plane turned by tilt about Z."""
    m = Matrix.Rotation(tilt, 3, "Z")
    return [V(c) + m @ V((math.sin(t) * rx, 0, -math.cos(t) * rz)) for t in (i / n * math.tau for i in range(n + 1))]


SLINGER = G.spec(
    hair=False, mouth="frown", drop=0.3, hunch=0.45, hunch_z=1.05, ear_w=0.36, ear_tip=(0.85, 0.3, 2.85),
    chest=((0, 0.0, 1.58), (0.25, 0.19, 0.29)), arm_r=0.9, leg_r=0.85, armwrap=None,
    arms={"L": ((0.3, 0.0, 1.68), (0.55, -0.08, 1.4), (0.68, -0.3, 1.18)),
          "R": ((-0.3, 0.0, 1.68), (-0.55, -0.1, 1.38), (-0.62, -0.32, 1.12))},
    hands={"L": (0.72, -0.38, 1.12), "R": (-0.64, -0.4, 1.05)},
    hip=(0.2, 0.05, 0.62), knee=(0.48, -0.28, 0.45), ankle=(0.55, 0.0, 0.12), feet="bare",
    cloth=("sack",), held=("wood", "cord", "sling"), pins={"strap": "Spine", "stone": "Hips"})


def slinger_parts(P):
    vest = [(0, 1.88), (0.22, 1.88), (0.28, 1.74), (0.28, 1.55), (0.26, 1.4), (0.29, 1.25), (0.33, 1.1), (0.36, 0.95),
            (0.37, 0.88), (0, 0.88)]
    outfit = (G.tunic(vest, role="sack") + G.belt(1.27, 0.3) + G.shoulder_rags("sack", angles=(0.7, 1.7)) +
              G.tatters(0.92, 0.36, [0.1, 0.45, 0.8, 1.15, 1.6, 2.0, 2.4, 2.8], "sack", length=0.17, w=0.14))
    bag = ([E("bag", (0.34, -0.2, 1.1), (0.15, 0.13, 0.14), seg=16, rings=12, role="pouch")] +
           [E("stone%d" % i, p, (r, r * 0.9, r), seg=12, rings=8, role="stone")
            for i, (p, r) in enumerate((((0.3, -0.24, 1.24), 0.055), ((0.38, -0.2, 1.235), 0.05),
                                        ((0.33, -0.15, 1.25), 0.05)))] +
           chain("strap", [(-0.24, -0.12, 1.86), (-0.05, -0.25, 1.6), (0.18, -0.27, 1.35), (0.32, -0.2, 1.2)],
                 0.025, "strap"))
    rc, lc = V((-0.64, -0.42, 1.05)), V((0.72, -0.4, 1.12))
    fr, fl = frame((0, -0.2, -1)), frame((0, 0, -1), (-1, 0, 0))
    sling = ([R("handle", at(rc, fr, 0.08, 0, 0), at(rc, fr, -0.2, 0, 0), 0.03, 0.026, seg=10, role="wood")] +
             chain("hook", [at(rc, fr, -0.2, 0, 0), at(rc, fr, -0.27, 0.02, 0.05), at(rc, fr, -0.24, 0.0, 0.1)], 0.015,
                   "cord"))
    coil = []
    for k in range(3):  # three loops of cord hanging from the left fist, then the leather pouch weight
        coil += chain("coil%d_" % k, loop(lc + V((0.02 * k, 0.01 * k, -0.17)), 0.1 + 0.015 * k, 0.17 + 0.02 * k,
                                         tilt=0.3 * k), 0.015, "cord", seg=6)
    coil.append(E("weight", lc + V((0.06, 0.0, -0.4)), (0.05, 0.04, 0.06), seg=12, rings=8, role="sling"))
    rw, lw = P["arms"]["R"][2], P["arms"]["L"][2]
    return dict(sym=G.head(P) + G.torso(P) + outfit, legs=G.legs(P),
                asym=G.arms(P) + G.fist("R", rw, rc, (0, -0.2, -1)) + G.fist("L", lw, lc, (0, 0, -1), (-1, 0, 0)) +
                bag + sling + coil)


SNEAK = G.spec(
    hair=False, eyes="glow", mouth="grin", drop=0.35, hunch=0.45, hunch_z=1.05, ear_w=0.34,
    ear_base=(0.3, 0.04, 2.42), ear_tip=(0.8, 0.12, 2.58),
    chest=((0, 0.0, 1.58), (0.25, 0.19, 0.29)), arm_r=0.9, leg_r=0.85, armwrap=None,
    arms={"L": ((0.3, 0.0, 1.68), (0.55, -0.05, 1.35), (0.62, -0.3, 1.3)),
          "R": ((-0.3, 0.0, 1.68), (-0.52, 0.0, 1.3), (-0.45, -0.3, 1.25))},
    hands={"L": (0.65, -0.38, 1.28), "R": (-0.42, -0.38, 1.28)},
    hip=(0.2, 0.05, 0.58), knee=(0.5, -0.3, 0.42), ankle=(0.55, 0.0, 0.12), feet="bare",
    cloth=("cloth2",), held=("wood", "steel"), pins={"hood": "Head", "cloak": "Spine"})


def sneak_parts(P):
    # hood drapes down past the jaw to the neck, the face pokes out the front; the peak droops back
    hood = [E("hood", (0, 0.08, 2.42), (0.44, 0.42, 0.52), seg=24, rings=16, role="hood"),
            R("hoodpeak", (0, 0.14, 2.82), (0, 0.42, 2.98), 0.17, 0.03, seg=16, role="hood")]
    vest = [(0, 1.88), (0.22, 1.88), (0.28, 1.74), (0.28, 1.55), (0.26, 1.4), (0.29, 1.25), (0.33, 1.1), (0.35, 0.95),
            (0.36, 0.9), (0, 0.9)]
    cloak = (G.mantle("cloak", r=0.5, z=1.66) + G.cape(1.84, 0.62, "cloak", angles=(1.6, 2.05, 2.5, 2.95), r=0.4, w=0.3, flare=0.3) +
             G.tatters(1.68, 0.48, [0.1, 0.4, 0.7, 1.0, 1.3], "cloak", length=0.24, w=0.2, depth=0.8, name="capelet") +
             G.tatters(0.94, 0.35, [0.2, 0.6, 1.0, 1.5, 2.1, 2.6], "cloth2", length=0.14, w=0.13))
    outfit = G.tunic(vest, role="cloth2") + G.belt(1.27, 0.3, role="strap") + cloak
    rc, lc = V((-0.42, -0.4, 1.28)), V((0.65, -0.4, 1.28))
    dr, dl = V((0.3, -0.5, 0.8)), V((0.1, -0.1, -1))
    knives = (dagger(rc, frame(dr, (1, 0.3, 0)), length=0.5, w=0.12, role="steel", guard=False) +
              dagger(lc, frame(dl, (-1, 0.3, 0)), length=0.45, w=0.11, role="steel", guard=False))
    rw, lw = P["arms"]["R"][2], P["arms"]["L"][2]
    return dict(sym=G.head(P, hood) + G.torso(P) + outfit, legs=G.legs(P),
                asym=G.arms(P) + G.fist("R", rw, rc, dr, (1, 0.3, 0)) + G.fist("L", lw, lc, dl, (-1, 0.3, 0)) + knives)


def on_body(P, q, gap=0.03):
    """Push a point out horizontally from the body axis until it clears the chest/belly ellipsoids (straps on a belly)."""
    q = V(q)
    bodies = [P["chest"]] + ([P["belly"]] if P["belly"] else [])
    axis = V((0, -0.05, q.z))
    d = V((q.x, q.y - axis.y, 0)).normalized()
    inside = lambda p: any(sum(((p[i] - c[i]) / r[i]) ** 2 for i in range(3)) < 1 for c, r in bodies)
    s = 0.0
    while inside(axis + d * s):
        s += 0.005
    return axis + d * (s + gap), d


def spark(name, c, r=0.06, role="spark"):
    """Fuse spark: three crossed points."""
    return [C(name + str(i), V(c) - V(d) * r, V(c) + V(d) * r, r * 0.45, seg=6, role=role)
            for i, d in enumerate(((1, 0, 0.3), (0, 1, -0.3), (-0.3, 0.2, 1)))]


BOMBER = G.spec(
    hair=False, eyes="wide", mouth="grin", head_s=0.95, head_c=(0, -0.1, 2.3), neck_r=0.2, hunch=0.06,
    ear_w=0.4, ear_tip=(0.92, 0.14, 2.62),
    chest=((0, -0.02, 1.62), (0.42, 0.33, 0.38)), belly=((0, -0.14, 1.28), (0.46, 0.4, 0.4)),
    arm_r=1.35, leg_r=1.3, armwrap=None,
    arms={"L": ((0.45, 0.0, 1.78), (0.7, 0.02, 1.4), (0.62, -0.24, 1.16)),
          "R": ((-0.45, 0.0, 1.78), (-0.68, 0.0, 1.38), (-0.62, -0.22, 1.08))},
    hands={"L": (0.56, -0.33, 1.12), "R": (-0.58, -0.3, 1.0)},
    hip=(0.24, 0.0, 0.92), knee=(0.36, -0.04, 0.55), ankle=(0.38, -0.04, 0.22), feet="shoes", boot_s=1.1,
    cloth=(), held=("bomb", "fuse", "spark"),
    pins={"pants": "Hips", "clay": "Spine", "cork": "Spine", "strap": "Spine", "hippot": "Hips", "fuse2": "Hips",
          "spark2": "Hips"})


def bomber_parts(P):
    pants = ([E("seat", (0, 0.02, 1.0), (0.44, 0.37, 0.24), seg=24, rings=12, role="pants")] +
             G.belt(1.06, 0.45, role="pants", depth=0.84, h=0.05) +
             [R("trouser", (0.24, 0.0, 0.98), (0.35, -0.04, 0.64), 0.21, 0.2, role="pants2")] +
             [B("rip%d" % i, V((0.35, -0.04, 0.66)) + V((math.sin(a), -math.cos(a), 0)) * 0.19,
                V((0.35, -0.04, 0.53)) + V((math.sin(a), -math.cos(a), 0)) * 0.21, 0.12, 0, 0.025,
                normal=(math.sin(a), -math.cos(a), 0), role="pants2", seg=6)
              for i, a in enumerate((0.3, 1.4, 2.6, 3.8, 5.0))])
    # bandolier: right hip up across the belly and chest to the left shoulder, eight clay pots on it
    a, b = V((-0.42, -0.2, 1.08)), V((0.34, -0.1, 1.9))
    pts, pots = [], []
    for i in range(11):
        p, n = on_body(P, a.lerp(b, i / 10))
        pts.append(p)
        if 0 < i < 10 and i != 5:
            c = p + n * 0.08
            pots += [E("pot%d" % i, c, (0.085, 0.08, 0.09), seg=10, rings=8, role="clay"),
                     L("cork%d" % i, c + V((0, 0, 0.07)), c + V((0, 0, 0.13)), 0.035, 0.03, seg=6, role="cork")]
    belt = chain("strap", pts, 0.035, "strap") + pots
    rc, lc = V((-0.58, -0.32, 1.0)), V((0.56, -0.34, 1.12))
    held = [E("bomb", rc + V((0, 0, -0.2)), (0.12, 0.12, 0.13), seg=16, rings=12, role="bomb"),
            L("neck", rc + V((0, 0, -0.1)), rc + V((0, 0, 0.05)), 0.045, 0.04, seg=10, role="bomb")]
    held += chain("fuse", [rc + V((0, 0, 0.05)), rc + V((0.04, -0.04, 0.14)), rc + V((0.1, -0.06, 0.2))], 0.014, "fuse")
    held += spark("spark", rc + V((0.12, -0.07, 0.23)))
    hippot = [E("hippot", (0.45, -0.1, 0.98), (0.1, 0.09, 0.11), seg=12, rings=8, role="hippot")]
    hippot += chain("fuseb", [lc + V((0, 0, -0.08)), V((0.5, -0.2, 1.02)), V((0.58, -0.12, 0.88)), V((0.64, -0.04, 0.72)),
                              V((0.66, 0.0, 0.62))], 0.014, "fuse2")
    hippot += spark("sparkb", (0.67, 0.0, 0.59), role="spark2")
    rw, lw = P["arms"]["R"][2], P["arms"]["L"][2]
    return dict(sym=G.head(P) + G.torso(P) + pants, legs=G.legs(P),
                asym=G.arms(P) + G.fist("R", rw, rc, (0, 0, 1), (1, 0.5, 0)) + G.fist("L", lw, lc, (0, 0, -1), (-1, 0.5, 0)) +
                belt + held + hippot)


SHAMAN = G.spec(
    hair=False, mouth="frown", hunch=0.06, ear_w=0.38, ear_tip=(0.85, 0.1, 2.55),
    chest=((0, 0.0, 1.58), (0.26, 0.19, 0.3)), arm_r=0.95, armwrap=None, feet="bare",
    arms={"L": ((0.32, 0.0, 1.7), (0.5, 0.03, 1.3), (0.62, -0.05, 0.98)),
          "R": ((-0.32, 0.0, 1.7), (-0.6, -0.02, 1.45), (-0.68, -0.12, 1.86))},
    hands={"L": (0.66, -0.08, 0.86), "R": (-0.7, -0.16, 1.98)},
    hip=(0.2, 0.0, 0.9), knee=(0.3, -0.04, 0.55), ankle=(0.32, -0.04, 0.14),
    cloth=("robe", "robe2"), held=("staff", "claw", "crystal", "lash"),
    pins={"leather": "Head", "bone": "Head", "feather": "Head", "feather2": "Head", "feather3": "Head",
          "hair2": "Head", "crow": "Head", "beak": "Head", "claw2": "Spine", "trinket": "Hips"})
SHAMAN_FIST = V((-0.7, -0.18, 1.98))


def staff(c, top=3.35):
    """Gnarled staff through a raised fist, bone claws holding a glowing crystal at the top."""
    nodes = [(0.32, 0, 0), (0.7, 0.04, 0.02), (1.0, -0.03, 0), (1.5, 0.03, -0.02), (c.z, 0, 0), (2.5, -0.04, 0.02),
             (3.0, 0.03, 0), (top, 0, 0)]
    pts = [V((c.x + dx, c.y + dy, z)) for z, dx, dy in nodes]
    o = [R("staff%d" % i, a, b, 0.05 - 0.002 * i, 0.05 - 0.002 * (i + 1) + 0.001, seg=6, role="staff")
         for i, (a, b) in enumerate(zip(pts, pts[1:]))]
    o += [E("knot%d" % i, p, (0.06, 0.06, 0.05), seg=8, rings=6, role="staff") for i, p in enumerate(pts[1:4] + pts[5:7])]
    t = pts[-1]
    o += [L("lash%d" % i, t - V((0, 0, 0.2 + 0.09 * i)), t - V((0, 0, 0.15 + 0.09 * i)), 0.062, 0.062, seg=10,
            role="lash") for i in range(2)]
    for i in range(4):  # bone claws curling up round the crystal
        a = i / 4 * math.tau + 0.4
        d = V((math.cos(a), math.sin(a), 0))
        o += chain("claw%d_" % i, [t + d * 0.05, t + d * 0.15 + V((0, 0, 0.2)), t + d * 0.1 + V((0, 0, 0.42))], 0.025,
                   "claw", seg=6)
    m = t + V((0, 0, 0.32))
    # one double-pointed crystal (two cones would share their cap centre: a duplicate vert)
    o.append(K.lathe("crystal", [(0, -0.18), (0.1, 0), (0, 0.32)], seg=6, role="crystal", loc=m, smooth=False))
    return o


def shaman_parts(P):
    # animal skull worn on the forehead, snout down over the brow, horns curling out to the sides
    dress = [E("skull", (0, -0.22, 2.88), (0.2, 0.2, 0.14), seg=16, rings=10, role="bone"),
             E("snout", (0, -0.44, 2.8), (0.11, 0.15, 0.08), seg=12, rings=8, role="bone"),
             E("socket", (0.1, -0.37, 2.9), (0.05, 0.04, 0.045), seg=8, rings=6, role="mouth")]
    dress += chain("horn", [(0.15, -0.18, 2.94), (0.32, -0.14, 2.97), (0.43, -0.04, 3.07), (0.42, 0.05, 3.18)], 0.045,
                   "bone", seg=6)
    dress += G.belt(2.66, 0.37, role="leather", depth=0.95, h=0.05)
    for i, a in enumerate((0.6, 0.95, 1.3, 1.65, 2.0, 2.35, 2.7)):  # feather fan round the band
        b = G.ring_pt(0.33, 2.74, a, 0.9)
        tip = b + V((math.sin(a) * 0.4, -math.cos(a) * 0.25, 0.45 + 0.06 * (i % 3)))  # fanning out wide
        dress.append(B("feather%d" % i, b, tip, 0.16, 0, 0.02, normal=(math.sin(a), -math.cos(a), 0), seg=6,
                       role=("feather", "feather2", "feather3")[i % 3], widths=[(0.45, 0.2)]))
    dress.append(B("featherc", (0, 0.2, 2.8), (0, 0.34, 3.52), 0.16, 0, 0.02, normal=(0, 1, 0), seg=6, role="feather",
                   widths=[(0.5, 0.17)]))
    for i, y in enumerate((-0.16, -0.06)):  # dreadlocks beside the face, a bone bead on each
        dress += [R("dread%d" % i, (0.31, y, 2.52), (0.34, y - 0.04, 1.98), 0.035, 0.03, seg=8, role="hair2"),
                  E("bead%d" % i, (0.34, y - 0.04, 1.97), (0.045,) * 3, seg=8, rings=6, role="bone")]
    robe = [(0, 1.88), (0.24, 1.88), (0.29, 1.74), (0.3, 1.6), (0.28, 1.45), (0.3, 1.3), (0.34, 1.0), (0.4, 0.6),
            (0.44, 0.3), (0.45, 0.22), (0, 0.22)]
    layer = [(0, 1.5), (0.31, 1.5), (0.35, 1.2), (0.41, 0.8), (0.43, 0.66), (0, 0.66)]
    outfit = (G.tunic(robe, role="robe") + G.tunic(layer, role="robe2", depth=0.78, name="layer") + G.mantle("robe2") +
              G.shoulder_rags("robe2") + G.belt(1.47, 0.32, depth=0.78) +
              G.tatters(0.26, 0.44, [0.15, 0.6, 1.1, 1.7, 2.4, 2.9], "robe", length=0.14) +
              G.tatters(0.7, 0.43, [0.2, 0.6, 1.0, 1.5, 2.2], "robe2", length=0.16, depth=0.78, name="layerhem") +
              [E("pouch", (0.27, -0.21, 1.36), (0.11, 0.09, 0.12), seg=12, rings=8, role="pouch")])
    for i, a in enumerate((0.15, 0.5, 0.85, 1.2)):  # claw necklace
        p = G.ring_pt(0.25, 1.84, a, 0.82)
        outfit.append(C("neckclaw%d" % i, p, p + V((math.sin(a) * 0.02, -math.cos(a) * 0.03, -0.14)), 0.03, seg=6,
                        role="claw2"))
    for i, x in enumerate((0.06, 0.15)):  # charms hanging off the belt
        outfit += chain("charm%d_" % i, [(x, -0.27, 1.43), (x + 0.01, -0.29, 1.3)], 0.012, "lash")
        outfit.append(E("charmb%d" % i, (x + 0.01, -0.29, 1.27), (0.035, 0.025, 0.05), seg=8, rings=6, role="trinket"))
    crow = [E("crowbody", (0.15, 0.03, 3.18), (0.09, 0.15, 0.1), seg=12, rings=8, role="crow"),
            E("crowhead", (0.16, -0.1, 3.28), (0.07,) * 3, seg=12, rings=8, role="crow"),
            C("crowbeak", (0.16, -0.15, 3.27), (0.17, -0.28, 3.24), 0.03, seg=6, role="beak"),
            B("crowtail", (0.15, 0.14, 3.17), (0.14, 0.34, 3.1), 0.12, 0.05, 0.02, normal=(0, 0, 1), role="crow"),
            B("crowwingl", (0.23, -0.02, 3.2), (0.22, 0.2, 3.15), 0.1, 0.02, 0.02, normal=(1, 0, 0), role="crow"),
            B("crowwingr", (0.07, -0.02, 3.2), (0.08, 0.2, 3.15), 0.1, 0.02, 0.02, normal=(-1, 0, 0), role="crow"),
            E("croweye", (0.21, -0.12, 3.3), (0.015,) * 3, seg=6, rings=4, role="eye"),
            E("croweye2", (0.11, -0.12, 3.3), (0.015,) * 3, seg=6, rings=4, role="eye")]
    cb = V((0.15, 0.03, 3.12))  # crow's feet on the headdress: scale it up from there
    G.xform(crow, Matrix.Translation(cb) @ Matrix.Scale(1.4, 4) @ Matrix.Translation(-cb))
    rw, lw = P["arms"]["R"][2], P["arms"]["L"][2]
    return dict(sym=G.head(P, dress) + G.torso(P) + outfit, legs=G.legs(P),
                asym=G.arms(P) + G.fist("R", rw, SHAMAN_FIST, (0, 0, 1), (1, 0.4, 0)) +
                G.open_hand("L", lw, (0.66, -0.08, 0.88)) + staff(SHAMAN_FIST) + crow)


def gear(name, c, r, n=8, thick=0.03, normal=(0, -1, 0), role="iron2"):
    """Flat cog: a disc with square teeth, facing `normal`."""
    m = Matrix.Translation(V(c)) @ V((0, 0, 1)).rotation_difference(V(normal)).to_matrix().to_4x4()
    o = [K.lathe(name, [(0, -thick / 2), (r, -thick / 2), (r, thick / 2), (0, thick / 2)], seg=16, role=role)]
    for i in range(n):
        a = i / n * math.tau
        o.append(K.box(name + "t%d" % i, (math.cos(a) * (r + 0.025), math.sin(a) * (r + 0.025), 0), (0.05, 0.05, thick),
                       rot=(0, 0, a), role=role))
    return G.xform(o, m)


def crown_parts(r=0.37, z=2.72, plates=((0.0, 0.28), (0.5, 0.2), (1.05, 0.26), (1.6, 0.18), (2.3, 0.22)),
                fangs=(0.35, 1.3), roles=("iron", "rust")):
    """Scrap crown at Scout head coords: a band, upright scrap plates round it, fangs hanging off the band."""
    o = G.belt(z, r, role=roles[0], depth=0.95, h=0.07)
    for i, (a, h) in enumerate(plates):
        p = G.ring_pt(r + 0.01, z + h / 2, a, 0.95)
        o.append(K.box("plate%d" % i, p, (0.15, 0.035, h), rot=(0.12, 0, -a + (0.15 if i % 2 else -0.1)),
                       role=roles[i % 2]))
    for i, a in enumerate(fangs):
        p = G.ring_pt(r + 0.02, z - 0.05, a, 0.95)
        o.append(C("cfang%d" % i, p, p + V((0, -0.02, -0.16)), 0.035, seg=8, role="bone"))
    return o


SNAG = G.spec(
    hair=False, mouth="grin", height=28.0, drop=0.3, hunch=0.05, head_c=(0, -0.14, 2.28), head_s=1.25,
    ear_w=0.32, ear_tip=(0.72, 0.12, 2.56),
    chest=((0, -0.02, 1.64), (0.55, 0.42, 0.42)), belly=((0, -0.15, 1.25), (0.62, 0.52, 0.5)), neck_r=0.28,
    arm_r=1.8, leg_r=1.9, armwrap="bracer",
    arms={"L": ((0.58, 0.0, 1.82), (0.88, 0.05, 1.48), (0.74, -0.12, 1.18)),
          "R": ((-0.58, 0.0, 1.82), (-0.8, -0.15, 1.48), (-0.62, -0.36, 1.82))},
    hands={"L": (0.68, -0.14, 1.08), "R": (-0.58, -0.44, 1.9)},
    hip=(0.3, 0.0, 0.62), knee=(0.36, -0.06, 0.38), ankle=(0.38, -0.04, 0.14), feet="bare", foot_s=1.6,
    cloth=("leather",), held=(),
    pins={"iron": "Head", "rust": "Head", "iron2": "Head", "bone": "Head", "plate": "Spine", "plate2": "Spine",
          "patch": "Spine", "cape": "Spine", "skirt": "Hips", "leather2": "Hips", "sack": "Hips", "chain": "Hips",
          "wood": "Hand.R", "blade": "Hand.R", "wrap2": "Hand.R", "strap": "Spine"})
SNAG_FIST = V((-0.58, -0.46, 1.9))


def snaggletooth_parts(P):
    jaw = [E("underjaw", (0, -0.14, 1.98), (0.42, 0.34, 0.18), seg=16, rings=10, role="skin")]  # under the grin
    hx = G.head_xf(P)
    tusk = G.xform([R("tusk", (-0.25, -0.42, 2.02), (-0.29, -0.53, 2.22), 0.085, 0.078, seg=12, role="tooth"),
                    R("tusk_tip", (-0.29, -0.53, 2.22), (-0.31, -0.52, 2.5), 0.074, 0.012, seg=12, role="tooth")], hx)
    cog = G.xform(gear("gear", (0.2, -0.33, 2.98), 0.12), hx)
    vest = [(0, 1.94), (0.4, 1.94), (0.57, 1.8), (0.6, 1.62), (0.64, 1.42), (0.67, 1.25), (0.63, 1.08), (0, 1.08)]
    skirt = [(0, 1.12), (0.6, 1.12), (0.63, 0.92), (0.58, 0.72), (0, 0.72)]
    # vest, skirt and belt sit 0.12 forward: the belly bulges ahead of the spine
    outfit = (G.tunic(vest, role="leather", depth=0.9, y=-0.12) +
              G.tunic(skirt, role="leather2", depth=0.9, name="skirt", y=-0.1) +
              G.xform(G.belt(1.1, 0.66, depth=0.9, h=0.05), Matrix.Translation((0, -0.12, 0))) +
              G.xform(G.tatters(1.06, 0.64, [0.15, 0.6, 1.05, 1.5, 2.6], "skirt", length=0.34, w=0.24, depth=0.9,
                                name="tasset"), Matrix.Translation((0, -0.1, 0))) +
              G.cape(1.95, 0.4, "cape", angles=(1.2, 1.65, 2.1, 2.55, 3.0), r=0.58, w=0.5, flare=0.25) +
              [E("pauldron", (0.62, 0.0, 1.88), (0.3, 0.32, 0.17), seg=16, rings=10, role="plate"),
               E("pauldron2", (0.72, 0.0, 1.73), (0.24, 0.28, 0.13), seg=12, rings=8, role="plate2"),
               K.box("patch0", (0.24, -0.66, 1.62), (0.24, 0.05, 0.2), rot=(0.25, 0, 0.1), role="patch"),
               K.box("patch1", (0.3, -0.71, 1.3), (0.22, 0.05, 0.18), rot=(0.05, 0, -0.2), role="plate")])
    on = lambda q: on_body(P, q, 0.16)[0]  # clear of the vest too
    strap = chain("strap", [on((0.5, -0.2, 1.88)), on((0.15, -0.45, 1.62)), on((-0.2, -0.5, 1.4)),
                            on((-0.55, -0.35, 1.18))], 0.04, "strap")
    sack = [E("sack", (-0.62, -0.4, 0.98), (0.17, 0.15, 0.2), seg=14, rings=10, role="sack"),
            E("sackknot", (-0.62, -0.4, 1.17), (0.07, 0.06, 0.05), seg=10, rings=6, role="sack")]
    links = [E("link%d" % i, (-0.12, -0.72, 1.0 - 0.075 * i), (0.03, 0.012, 0.05) if i % 2 else (0.012, 0.03, 0.05),
               seg=6, rings=5, role="chain") for i in range(7)]
    c = SNAG_FIST
    d = V((-0.15, 0.2, 1))  # up past the head on its right side
    f = frame(d, (1, 0, 0))
    cleaver = [R("handle", at(c, f, 0.28, 0, 0), at(c, f, -0.45, 0, 0), 0.06, 0.055, seg=12, role="wood"),
               L("wrap", at(c, f, 0.16, 0, 0), at(c, f, 0.24, 0, 0), 0.068, 0.068, seg=12, role="wrap2"),
               plank("cleaver", c, f, -0.4, -1.08, 0.5, 0.06, role="blade")]
    G.xform(cleaver[-1:], Matrix.Translation(f @ V((0, -0.18, 0))))  # broad face to the front, blade out to the side
    rope = [L("ankle_rope", (0.38, -0.04, 0.2), (0.38, -0.04, 0.3), 0.2, 0.2, seg=16, role="rope")]
    rw, lw = P["arms"]["R"][2], P["arms"]["L"][2]
    return dict(sym=G.head(P, jaw + crown_parts()) + G.torso(P) + outfit, legs=G.legs(P) + rope,
                asym=G.arms(P) + G.fist("R", rw, c, d, (1, 0, 0)) +
                G.fist("L", lw, (0.68, -0.14, 1.08), (0, 0, -1), (-1, 0, 0)) + tusk + cog + strap + sack + links + cleaver)


SKARG = G.spec(
    hair=False, mouth="grin", tusks=True, height=32.0, drop=0.3, hunch=0.05, head_c=(0, -0.14, 2.28), head_s=1.25,
    ear_w=0.3, ear_tip=(0.7, 0.12, 2.52),
    chest=((0, -0.02, 1.64), (0.55, 0.42, 0.42)), belly=((0, -0.15, 1.25), (0.6, 0.5, 0.48)), neck_r=0.28,
    arm_r=1.8, leg_r=1.9, armwrap="bracer",
    arms={"L": ((0.58, 0.0, 1.82), (0.82, -0.12, 1.45), (0.52, -0.5, 1.2)),
          "R": ((-0.58, 0.0, 1.82), (-0.82, -0.12, 1.5), (-0.5, -0.52, 1.3))},
    hands={"L": (0.42, -0.6, 1.16), "R": (-0.44, -0.62, 1.26)},
    hip=(0.3, 0.0, 0.62), knee=(0.36, -0.06, 0.38), ankle=(0.38, -0.04, 0.14), feet="bare", foot_s=1.6,
    cloth=("leather",), held=(),
    pins={"iron": "Head", "rust": "Head", "bone": "Head", "eyeplate": "Head", "plate": "Spine", "plate2": "Spine",
          "spike": "Spine", "cape": "Spine", "strap": "Spine", "skirt": "Hips", "leather2": "Hips", "chain": "Hips",
          "axe": "Hand.R", "axeedge": "Hand.R", "shaft": "Hand.R", "chain2": "Hand.R"})


def skarg_parts(P):
    hx = G.head_xf(P)
    crown = crown_parts(r=0.38, plates=((0.0, 0.42), (0.45, 0.32), (0.95, 0.38), (1.45, 0.26), (2.2, 0.3)), fangs=())
    crown += chain("horn", [(0.33, -0.06, 2.76), (0.52, -0.06, 2.8), (0.64, -0.04, 2.96), (0.62, -0.02, 3.16)], 0.075,
                   "bone", seg=10)[:2] + [R("horntip", (0.64, -0.04, 2.96), (0.6, -0.02, 3.22), 0.06, 0.01, seg=10,
                                            role="bone")]
    eye = G.xform([E("eyeplate", (-0.15, -0.38, 2.42), (0.15, 0.04, 0.15), seg=16, rings=8, role="eyeplate")] +
                  [E("evrivet%d" % i, (-0.15 + dx, -0.42, 2.42 + dz), (0.022,) * 3, seg=6, rings=4, role="iron")
                   for i, (dx, dz) in enumerate(((0.1, 0.06), (-0.1, 0.06), (0.0, -0.11)))] +
                  [K.box("evslit", (-0.15, -0.42, 2.42), (0.12, 0.02, 0.025), role="mouth")], hx)
    vest = [(0, 1.94), (0.4, 1.94), (0.57, 1.8), (0.6, 1.62), (0.64, 1.42), (0.66, 1.25), (0.62, 1.08), (0, 1.08)]
    skirt = [(0, 1.12), (0.6, 1.12), (0.63, 0.92), (0.58, 0.72), (0, 0.72)]
    pauldron = [E("pauldron", (0.66, 0.0, 1.9), (0.34, 0.36, 0.2), seg=12, rings=8, role="plate"),
                E("pauldron2", (0.76, 0.0, 1.74), (0.26, 0.3, 0.14), seg=10, rings=6, role="plate2")]
    # spikes fan up and out over the shoulder (front, top, side, back)
    for i, n in enumerate(((0.4, -0.5, 0.8), (0.9, -0.2, 0.5), (0.8, 0.4, 0.6), (0.25, 0.1, 1), (1, 0, 0.1),
                           (0.5, -0.8, 0.3))):
        n = V(n).normalized()
        b = V((0.66, 0.0, 1.9)) + V((n.x * 0.3, n.y * 0.32, n.z * 0.18))
        pauldron.append(C("spike%d" % i, b - n * 0.03, b + n * 0.32, 0.065, seg=6, role="spike"))
    outfit = (G.tunic(vest, role="leather", depth=0.9, y=-0.12) +
              G.tunic(skirt, role="leather2", depth=0.9, name="skirt", y=-0.1) +
              G.xform(G.belt(1.1, 0.66, depth=0.9, h=0.05), Matrix.Translation((0, -0.12, 0))) +
              G.xform(G.tatters(1.06, 0.64, [0.15, 0.55, 0.95, 1.35, 1.8, 2.6], "skirt", length=0.38, w=0.26,
                                depth=0.9, name="tasset"), Matrix.Translation((0, -0.1, 0))) +
              G.cape(1.95, 0.4, "cape", angles=(1.2, 1.65, 2.1, 2.55, 3.0), r=0.58, w=0.5, flare=0.28) + pauldron +
              [K.box("cplate0", (0.0, -0.69, 1.6), (0.36, 0.06, 0.28), rot=(0.25, 0, 0), role="plate"),
               K.box("cplate1", (0.3, -0.62, 1.66), (0.24, 0.06, 0.22), rot=(0.25, 0, 0.3), role="plate2"),
               K.box("cplate2", (0.26, -0.72, 1.3), (0.26, 0.06, 0.2), rot=(0.05, 0, -0.15), role="plate")])
    on = lambda q: on_body(P, q, 0.17)[0]
    straps = (chain("strap", [on((0.5, -0.2, 1.9)), on((0.2, -0.45, 1.62)), on((-0.2, -0.5, 1.38)),
                              on((-0.58, -0.3, 1.16))], 0.04, "strap") +
              [E("dlink%d" % i, on((-0.5 + 0.11 * i, -0.5, 1.02 + 0.015 * (i % 2))), (0.05, 0.02, 0.03) if i % 2 else
                 (0.05, 0.03, 0.02), seg=6, rings=4, role="chain") for i in range(8)])
    # double-bit battle axe held across the body in both fists, chain wrapped round the haft
    a0, a1 = V((-1.25, -0.64, 1.3)), V((0.8, -0.58, 1.12))
    ax = (a1 - a0).normalized()
    rc, lc = a0.lerp(a1, 0.39), a0.lerp(a1, 0.81)
    axe = [R("haft", a0 - ax * 0.05, a1, 0.065, 0.06, seg=12, role="shaft"),
           K.box("cap", a1 + ax * 0.04, (0.14, 0.14, 0.14), role="axe"),
           C("axespike", a0 - ax * 0.04, a0 - ax * 0.26, 0.07, seg=8, role="axe")]
    # one bit, outline (along haft, out from haft): narrow neck flaring to a wide crescent edge with two nicks
    edge = [(0.46 * (1 - 2 * i / 8), 0.6 + 0.14 * (1 - (1 - 2 * i / 8) ** 2) - (0.06 if i == 5 else 0))
            for i in range(9)]
    side = [(0.08, 0.07), (0.1, 0.22), (0.2, 0.4), (0.33, 0.52)]
    bit = side + edge + [(-x, z) for x, z in reversed(side)]
    bt = [0.11, 0.09, 0.07, 0.05] + [0.02] * 9 + [0.05, 0.07, 0.09, 0.11]  # thick at the haft, thin at the edge
    up = (V((0, 0, 1)) - ax * ax.z).normalized()
    hc = a0 + ax * 0.12
    axe.append(K.slab("axehead", bit + [(x, -z) for x, z in reversed(bit)], bt + bt[::-1], hc, ax, up, role="axe"))
    for k, s in enumerate((1, -1)):  # bright honed band along each edge
        band = [(x, s * z) for x, z in edge] + [(0.85 * x, s * (z - 0.11)) for x, z in reversed(edge)]
        axe.append(K.slab("axeedge%d" % k, band, [0.028] * 9 + [0.05] * 9, hc, ax, up, role="axeedge"))
    for i in range(6):
        t = 0.15 + 0.12 * i + (0.1 if i > 2 else 0)
        p = a0.lerp(a1, t)
        axe.append(L("wrapc%d" % i, p - ax * 0.025, p + ax * 0.025, 0.085, 0.085, seg=10, role="chain2"))
    rw, lw = P["arms"]["R"][2], P["arms"]["L"][2]
    return dict(sym=G.head(P, crown) + G.torso(P) + outfit, legs=G.legs(P),
                asym=G.arms(P) + G.fist("R", rw, rc, -ax, (0, 0.4, 1)) + G.fist("L", lw, lc, -ax, (0, 0.4, 1)) +
                eye + straps + axe)


MOBS = {
    "scout": ("Monsters.GoblinScout", SCOUT, scout_parts, pal(), "mob", (3.65, 4.9, 1.9)),
    "scrapper": ("Monsters.GoblinScrapper", SCRAPPER, scrapper_parts,
                 pal(leather="#6E4A33", plate="#9A5E3C", plate2="#7C766C", helmet="#7F776B", rivet="#55504A",
                     scar="#3F5A44", bracer="#7E5A45", strap="#4E3626", wood="#7A5233", wood2="#9B7550", nail="#5A5550", lash="#B8A47E"),
                 "mob", None),
    "slinger": ("Monsters.GoblinSlinger", SLINGER, slinger_parts,
                pal(sack="#C9B48A", strap="#6B4A32", stone="#6E7FB8", cord="#7A5233", sling="#5E4330"), "mob", None),
    "sneak": ("Monsters.GoblinSneak", SNEAK, sneak_parts,
              pal(hood="#4A4236", cloak="#4A4236", cloth2="#3F3A30", strap="#3A2C20", steel="#4A4E58", glow="#E8C030",
                  wood="#4A3324"), "mob", None),
    "bomber": ("Monsters.GoblinBomber", BOMBER, bomber_parts,
               pal(eyewhite="#F2F0E8", pants="#6E4A33", pants2="#6E4A33", boot="#6B4A32", boot2="#5A3D2A",
                   clay="#9A6040", cork="#C8A878", strap="#5A3F2C", bomb="#9A6040", fuse="#C8B58A", fuse2="#C8B58A",
                   spark="#FFD25A", spark2="#FFD25A", hippot="#9A6040"), "mob", None),
    "shaman": ("Monsters.GoblinShaman", SHAMAN, shaman_parts,
               pal(robe="#A89A78", robe2="#8C7E62", leather="#5A3F2C", bone="#E6DCC4", feather="#D8CBB0",
                   feather2="#5FA89A", feather3="#3E4A48", hair2="#3F4A34", crow="#2E3138", beak="#3A3A3A",
                   staff="#7A5A3E", claw="#E6DCC4", crystal="#7FF0D8", lash="#B8A47E", claw2="#E6DCC4",
                   trinket="#9A7A5A"), "mob", None),
    "snaggletooth": ("Bosses.Snaggletooth", SNAG, snaggletooth_parts,
                     pal(iron="#7C7468", rust="#9A5A34", iron2="#8A7F70", bone="#E6DCC4", leather="#7A6450",
                         leather2="#6A5644", patch="#8E7A62", plate="#9A5E3C", plate2="#7C766C", cape="#6B5440",
                         skirt="#8A6A55", sack="#A89070", chain="#5A5A5A", blade="#8C8C88", strap="#5A3F2C",
                         bracer="#7A5A45"), "mini", None),
    "skarg": ("Bosses.Skarg", SKARG, skarg_parts,
              pal(iron="#7C7468", rust="#9A5A34", bone="#E6DCC4", eyeplate="#8A6A55", leather="#6A5444",
                  leather2="#5A4838", plate="#9A5E3C", plate2="#7C766C", spike="#6E6860", cape="#8A7A5E",
                  skirt="#8A6A55", chain="#5A5A5A", chain2="#5A5A5A", strap="#4E3626", axe="#6F6C68", axeedge="#ABA9A3", shaft="#5A3F2C",
                  bracer="#7A5A45"), "mini", None),
}

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["scout", "1"]
    asset, P, fn, palette, tier, size = MOBS[a[0]]
    G.make("goblin_" + a[0], asset, P, fn, palette, int(a[1]), "colour" in a, "final" in a, tier, size)
