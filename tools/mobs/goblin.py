"""Goblin family base (hero: Goblin Scout, approved 2026-12-06; rules: CLAUDE.md "Blender mob modelling rules").
One parametric goblin: spec() = proportions, pose and outfit switches; each goblin in tools/mobs/goblins.py adds its own
outfit and props. Coordinates are the Scout's, in studs: +X = the goblin's left, front = -Y, feet at z 0.
Build order in make(): upper body drops by P["drop"] (crouches), everything leans forward (hunch), bosses scale up to
P["height"], then mirror + one-sided parts (arms, hands, props) join into one smooth-shaded mesh with the shared rig."""
import math
import os

import bmesh
from mathutils import Matrix, Vector

import mobkit as K

E, L, C, B = K.ellipsoid, K.limb, K.cone, K.blade
V = Vector
D = Matrix.Diagonal((-1, 1, 1))  # mirror x


def R(name, a, b, r0, r1, seg=16, role="skin"):
    """Smooth capsule (rounded ends)."""
    return L(name, a, b, r0, r1, seg=seg, role=role, rounded=True)


def H(name, a, b, r0, r1):
    """Finger/thumb capsule: role "hand" so each hand is pinned rigid to its Hand bone."""
    return L(name, a, b, r0, r1, seg=12, role="hand", rounded=True)  # 12 segs: fingers are tiny, saves ~1.8k tris


def xform(parts, m):
    m = m if len(m) == 4 else m.to_4x4()
    for o in parts:
        o.data.transform(m)
    return parts


def mirror_x(parts):
    """Mirror parts to the other side (a left hand from a right one), keeping normals outward."""
    for o in parts:
        o.data.transform(Matrix.Diagonal((-1, 1, 1, 1)))
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(o.data)
        bm.free()
    return parts


def ring_pt(r, z, ang, depth=0.75):
    """Point on an oval ring around the body (ang 0 = front -Y, pi/2 = +X side)."""
    return V((math.sin(ang) * r, -math.cos(ang) * r * depth, z))


def frame(d, palm=(0, 1, 0)):
    """Rotation for a fist whose held object points along d (blade/club/staff top). Local X = pommel side (-d),
    local Y = palm side (back of the grip), local Z = where the fingers start their curl. Scout: d = -X -> identity."""
    x = -V(d).normalized()
    y = V(palm) - V(palm).dot(x) * x
    y.normalize()
    return Matrix((x, y, x.cross(y))).transposed()


def at(c, f, *p):
    """World point: fist centre c + frame f applied to the local offset p."""
    return V(c) + f @ V(p)


HEAD_C = V((0, -0.05, 2.32))  # Scout head centre: head parts scale about it
LEAF = [(0.25, 0.5), (0.55, 0.36), (0.8, 0.18)]  # ear outline: broad base, bulging, then a long point
SCOUT_TUNIC = [(0, 1.86), (0.24, 1.86), (0.29, 1.74), (0.3, 1.62), (0.28, 1.4), (0.3, 1.25), (0.34, 1.1),
               (0.38, 0.95), (0.42, 0.8), (0.44, 0.68), (0, 0.68)]

BASE = dict(
    hunch=0.14, hunch_z=1.2, drop=0.0, height=None,
    head_c=(0, -0.05, 2.32), head_s=1.0, hair=True, eyes="dot", mouth="grin", tusks=False,
    ear_base=(0.28, 0.02, 2.44), ear_tip=(1.02, 0.14, 2.72), ear_w=0.46,
    chest=((0, 0.0, 1.58), (0.27, 0.2, 0.3)), belly=None, neck_r=0.13,
    arm_r=1.0, leg_r=1.0, armwrap="wrap",
    arms={"L": ((0.32, 0.0, 1.68), (0.5, 0.03, 1.3), (0.62, -0.05, 0.98)),
          "R": ((-0.32, 0.0, 1.68), (-0.5, 0.03, 1.3), (-0.62, -0.05, 0.98))},
    hands={"L": (0.66, -0.08, 0.86), "R": (-0.66, -0.06, 0.88)},  # Hand bone tails (palm centres)
    hip=(0.2, 0.0, 0.9), knee=(0.38, -0.04, 0.56), ankle=(0.42, -0.04, 0.22), feet="boots", boot_s=1.0, foot_s=1.0,
    cloth=("cloth", "cloth2"), held=("wood", "metal"), pins={},
)


def spec(**kw):
    p = dict(BASE)
    p.update(kw)
    return p


# ------------------------------------------------------------------------------------------------ head

def head_xf(P):
    """Scout head coordinates -> this goblin's head (one-sided head pieces such as a single tusk use it too)."""
    return Matrix.Translation(V(P["head_c"])) @ Matrix.Scale(P["head_s"], 4) @ Matrix.Translation(-HEAD_C)


def head(P, extra=()):
    """Head at Scout coordinates, then moved/scaled to P["head_c"], P["head_s"]. extra: headgear built at Scout coords."""
    o = [
        E("cranium", (0, 0.0, 2.48), (0.34, 0.33, 0.36), seg=24, rings=16, role="skin"),
        E("jaw", (0, -0.1, 2.17), (0.37, 0.33, 0.25), seg=24, rings=14, role="skin"),
        E("cheek", (0.19, -0.3, 2.27), (0.13, 0.1, 0.1), seg=14, rings=10, role="skin"),
        E("brow", (0.14, -0.28, 2.47), (0.15, 0.08, 0.06), seg=16, rings=10, role="skin"),
        R("nose", (0, -0.33, 2.4), (0, -0.66, 2.26), 0.1, 0.03, seg=14),
        B("ear", P["ear_base"], P["ear_tip"], P["ear_w"], 0, 0.1, normal=(0, 1, 0), role="skin", seg=12, smooth=True,
          widths=LEAF),
    ]
    eyes = P["eyes"]
    if eyes == "dot":
        o.append(E("eye", (0.14, -0.35, 2.39), (0.065, 0.03, 0.045), seg=14, rings=10, role="eye"))
    elif eyes == "wide":  # big white eyes with small pupils (Bomber)
        o += [E("eyeball", (0.14, -0.33, 2.4), (0.085, 0.05, 0.09), seg=16, rings=12, role="eyewhite"),
              E("pupil", (0.16, -0.38, 2.4), (0.035, 0.012, 0.04), seg=12, rings=8, role="eye")]
    elif eyes == "glow":  # narrow yellow slits (Sneak)
        o.append(E("eye", (0.14, -0.35, 2.39), (0.075, 0.03, 0.035), seg=14, rings=10, role="glow"))
    if P["mouth"] == "grin":
        o += [E("mouth", (0, -0.4, 2.13), (0.24, 0.06, 0.06), seg=20, rings=10, role="mouth"),
              R("grin", (0.18, -0.36, 2.13), (0.3, -0.25, 2.21), 0.05, 0.03, seg=10, role="mouth"),
              C("tooth", (0.07, -0.45, 2.18), (0.07, -0.47, 2.09), 0.035, seg=8, role="tooth"),
              C("tooth2", (0.18, -0.41, 2.18), (0.18, -0.43, 2.11), 0.03, seg=8, role="tooth")]
    elif P["mouth"] == "frown":  # closed, corners down, two lower fangs pointing up
        o += [R("mouth", (0, -0.43, 2.14), (0.13, -0.4, 2.12), 0.035, 0.03, seg=10, role="mouth"),
              R("mouth2", (0.13, -0.4, 2.12), (0.22, -0.33, 2.07), 0.03, 0.025, seg=10, role="mouth"),
              C("fang", (0.1, -0.42, 2.1), (0.1, -0.44, 2.19), 0.03, seg=8, role="tooth")]
    if P["tusks"]:  # big lower tusks (bosses), curving up past the lip
        o += [R("tusk", (0.17, -0.38, 2.08), (0.22, -0.48, 2.3), 0.055, 0.02, seg=12, role="tooth")]
    if P["hair"]:
        o += [C("hair0", (0, 0.02, 2.78), (0, 0.12, 3.06), 0.07, seg=10, role="hair"),
              C("hair1", (0.08, 0.1, 2.76), (0.2, 0.26, 2.98), 0.06, seg=10, role="hair")]
    o += list(extra)
    hs, hc = P["head_s"], V(P["head_c"])
    xform(o, head_xf(P))
    o.append(R("neck", (0, 0.02, 1.86), hc + V((0, 0.01, -0.27)) * hs, P["neck_r"], P["neck_r"]))
    return o


# ------------------------------------------------------------------------------------------------ body + outfit

def torso(P):
    (c, r) = P["chest"]
    # role "torso" (skin colour) is pinned to the Spine: a big chest near the shoulders tore when it took arm weights
    o = [E("chest", c, r, seg=20, rings=12, role="torso")]
    if P["belly"]:
        o.append(E("belly", *P["belly"], seg=24, rings=16, role="torso"))
    return o


def tunic(prof=SCOUT_TUNIC, role="cloth", depth=0.75, name="tunic", y=0.0):
    """Lathe garment round the body; y shifts it forward (-) to wrap a belly that sits ahead of the spine."""
    return [K.lathe(name, prof, seg=24, role=role, scale=(1, depth, 1), loc=(0, y, 0))]


def mantle(role="cloth2", r=0.46, z=1.72):
    return [K.lathe("mantle", [(0, 2.0), (0.16, 2.0), (0.27, 1.94), (r - 0.1, z + 0.12), (r, z), (0, z)], seg=24,
                    role=role, scale=(1, 0.8, 1))]


def belt(z=1.315, r=0.335, role="rope", depth=0.76, h=0.045):
    return [K.lathe("belt", [(0, z + h), (r - 0.005, z + h), (r, z), (r - 0.005, z - h), (0, z - h)], seg=24, role=role,
                    scale=(1, depth, 1))]


def tatters(z, r, angles, role, length=0.2, w=0.16, depth=0.75, name="hem", out=0.06):
    """Ragged strips hanging from an oval ring (hems): pointing down and a little out."""
    o = []
    for i, a in enumerate(angles):
        p = ring_pt(r, z, a, depth)
        o.append(B("%s%d" % (name, i), p, p + V((math.sin(a) * out, -math.cos(a) * out * 0.8, -length - 0.06 * (i % 2))),
                   w, 0, 0.03, normal=(math.sin(a), -math.cos(a) * depth, 0), role=role, seg=6))
    return o


def shoulder_rags(role="cloth2", angles=(0.35, 0.95, 1.55, 2.2), z=1.76, r=0.42):
    o = []
    for i, a in enumerate(angles):
        p = ring_pt(r, z, a, 0.8)
        o.append(B("rag%d" % i, p, p + V((math.sin(a) * 0.14, -math.cos(a) * 0.1, -0.16)), 0.15, 0, 0.03,
                   normal=(math.sin(a), -math.cos(a), 0.4), role=role, seg=6))
    return o


def scout_outfit(cloth="cloth", cloth2="cloth2"):
    return (tunic(role=cloth) + mantle(cloth2) + belt() +
            [E("pouch", (0.26, -0.22, 1.12), (0.13, 0.11, 0.15), seg=14, rings=10, role="pouch")] +
            tatters(0.72, 0.42, [0.15, 0.55, 0.9, 2.0, 2.5], cloth) + shoulder_rags(cloth2))


def cape(z_top=1.8, z_bot=0.55, role="cape", angles=(1.3, 1.75, 2.2, 2.65, 3.1), r=0.4, w=0.4, flare=0.14):
    """Back cape as hanging ragged panels round the back half (mirror completes it): flat faces outward.
    flare: how far the hem swings out from the shoulders (more = sweeping back)."""
    o = []
    for i, a in enumerate(angles):
        top = ring_pt(r, z_top, a, 0.85)
        bot = ring_pt(r + flare, z_bot - 0.05 * (i % 2), a, 0.85)
        o.append(B("cape%d" % i, top, bot, w, w * 0.35, 0.04, normal=(math.sin(a), -math.cos(a), 0), role=role, seg=4,
                   widths=[(0.75, w * 1.05)]))
    return o


# ------------------------------------------------------------------------------------------------ limbs

def arms(P):
    """Both arms (one-sided, so poses can differ). Wrap/bracer on the forearm unless P["armwrap"] is None."""
    o, k = [], P["arm_r"]
    for s in ("L", "R"):
        sh, el, wr = (V(p) for p in P["arms"][s])
        o += [R("upperarm" + s, sh, el, 0.1 * k, 0.08 * k),
              E("elbow" + s, el, (0.085 * k,) * 3, seg=14, rings=10, role="skin"),
              R("forearm" + s, el, wr, 0.095 * k, 0.065 * k)]
        if P["armwrap"]:
            big = 1.03 if P["armwrap"] == "bracer" else 1.0
            o.append(R("armwrap" + s, el.lerp(wr, 0.15), el.lerp(wr, 0.6), 0.105 * k * big, 0.09 * k * big,
                       role=P["armwrap"]))
    return o


def legs(P):
    """+X leg (mirrored): thigh, knee, shin and feet: "boots" (wrapped), "shoes" (plain), "bare" (toes)."""
    k = P["leg_r"]
    hip, kn, an = V(P["hip"]), V(P["knee"]), V(P["ankle"])
    o = [R("thigh", hip, kn, 0.13 * k, 0.11 * k), E("knee", kn, (0.12 * k,) * 3, seg=14, rings=10, role="skin"),
         R("shin", kn, an, 0.11 * k, 0.1 * k)]
    x, y, b = an.x, an.y, P["boot_s"]
    if P["feet"] == "boots":
        o += [L("boot", (x, y, 0.1), (x, y, 0.46 * b), 0.16 * b, 0.15 * b, seg=18, role="wrap"),
              L("band0", (x, y, 0.2 * b), (x, y, 0.27 * b), 0.175 * b, 0.175 * b, seg=18, role="wrap2"),
              L("band1", (x, y, 0.38 * b), (x, y, 0.44 * b), 0.17 * b, 0.17 * b, seg=18, role="wrap2"),
              E("foot", (x, y - 0.11, 0.1 * b), (0.17 * b, 0.28 * b, 0.11 * b), seg=18, rings=10, role="wrap")]
    elif P["feet"] == "shoes":
        o += [L("boot", (x, y, 0.08), (x, y, 0.4 * b), 0.155 * b, 0.15 * b, seg=18, role="boot"),
              L("cuff", (x, y, 0.36 * b), (x, y, 0.44 * b), 0.175 * b, 0.18 * b, seg=18, role="boot2"),
              E("foot", (x, y - 0.11, 0.1 * b), (0.17 * b, 0.28 * b, 0.11 * b), seg=18, rings=10, role="boot")]
    else:
        f = P["foot_s"]
        o += [E("foot", (x, y - 0.1 * f, 0.07 * f), (0.12 * f, 0.2 * f, 0.075 * f), seg=16, rings=10, role="skin")]
        for i, dx in enumerate((-0.06, 0.0, 0.06)):
            o.append(R("toe%d" % i, (x + dx * f, y - 0.2 * f, 0.05 * f), (x + dx * 1.3 * f, y - 0.31 * f, 0.035 * f),
                       0.035 * f, 0.028 * f, seg=8))
    return o


# ------------------------------------------------------------------------------------------------ hands

def fist(side, wrist, c, d=(-1, 0, 0), palm=(0, 1, 0)):
    """A hand closed round a grip through c that points along d (see frame()). side "R" or "L"; give world values,
    the left hand is built as a right one and mirrored so the thumb sits on the right side."""
    wrist, c, d, palm = V(wrist), V(c), V(d), V(palm)
    if side == "L":
        wrist, c, d, palm = D @ wrist, D @ c, D @ d, D @ palm
    f = frame(d, palm)
    o = [R("wrist" + side, wrist, at(c, f, 0.01, 0.06, 0.06), 0.065, 0.075),
         E("palm" + side, (0, 0.06, 0.01), (0.1, 0.055, 0.09), seg=16, rings=12, role="hand")]
    loc = [o[1]]
    for i, dx in enumerate((-0.068, -0.023, 0.023, 0.068)):  # index finger next to the guard (-local X)
        # each finger a hair thicker than the last: identical neighbours can land verts on each other (duplicates)
        r = (0.03 if i < 3 else 0.026) * (1 + 0.02 * i)
        k0, k1, k2, k3 = (V((dx, y, z)) for y, z in ((0.05, 0.075), (-0.035, 0.07), (-0.07, -0.0), (-0.03, -0.065)))
        # each next segment starts a hair thinner: equal joint rings land on the same points (duplicate verts)
        loc += [H("f%d_a%s" % (i, side), k0, k1, r, r), H("f%d_b%s" % (i, side), k1, k2, r * 0.97, r * 0.95),
                H("f%d_c%s" % (i, side), k2, k3, r * 0.92, r * 0.85)]
    loc += [H("thumb_a" + side, (0.09, 0.05, -0.03), (0.07, -0.03, -0.07), 0.035, 0.032),
            H("thumb_b" + side, (0.07, -0.03, -0.07), (0.02, -0.08, -0.04), 0.03, 0.028)]
    xform(loc, Matrix.Translation(c) @ f.to_4x4())
    o += loc[1:]
    return mirror_x(o) if side == "L" else o


def open_hand(side, wrist, c, turn=0.0):
    """Relaxed open hand: palm facing the body, fingers hanging and curling in. turn: degrees about Z (a hand laid
    flat on a belly: -90 for the left hand). World values; the right hand is the mirrored left."""
    wrist, c = V(wrist), V(c)
    if side == "R":
        wrist, c = D @ wrist, D @ c
    loc = [E("palm" + side, (0, 0, 0), (0.06, 0.1, 0.1), seg=16, rings=12, role="hand")]
    for i, dy in enumerate((-0.075, -0.027, 0.02, 0.064)):
        r = (0.03 if i < 3 else 0.026) * (1 + 0.02 * i)
        k0, k1, k2 = (V((x, dy, z)) for x, z in ((0.01, -0.07), (0.0, -0.16), (-0.04, -0.22)))
        loc += [H("lf%d_a%s" % (i, side), k0, k1, r, r), H("lf%d_b%s" % (i, side), k1, k2, r * 0.97, r * 0.85)]
    loc.append(H("lthumb" + side, (-0.02, -0.08, 0.0), (-0.05, -0.15, -0.08), 0.035, 0.028))
    rot = Matrix.Rotation(math.radians(turn), 4, "Z")
    xform(loc, Matrix.Translation(c) @ rot)
    o = [R("wrist" + side, wrist, c + rot.to_3x3() @ V((0, 0, 0.04)), 0.065, 0.07)] + loc
    return mirror_x(o) if side == "R" else o


# ------------------------------------------------------------------------------------------------ assembly, rig

def _lean(P, p, upper=True):
    p = V(p)
    d = P["drop"] if upper else 0.0
    z0 = P["hunch_z"] - P["drop"]
    p = V((p.x, p.y, p.z - d))
    return V((p.x, p.y - P["hunch"] * max(0.0, p.z - z0), p.z))


def bones(P, S=1.0):
    """The goblin rig: (name, head, tail, parent). .L = +X side."""
    up = lambda p: _lean(P, p) * S
    lo = lambda p: _lean(P, p, False) * S
    hc, hs = V(P["head_c"]), P["head_s"]
    o = [("Root", (0, 0, 0), (0, 0, 0.3 * S), None),
         ("Hips", lo((0, 0.05, P["hip"][2])), up((0, 0.02, 1.3)), "Root"),
         ("Spine", up((0, 0.02, 1.3)), up((0, 0.0, 1.86)), "Hips"),
         ("Head", up((0, -0.02, 1.9)), up(hc + V((0, -0.03, 0.43)) * hs), "Spine")]
    for s, m in (("L", 1), ("R", -1)):
        f = lambda v: V((abs(v[0]) * m, v[1], v[2]))
        sh, el, wr = P["arms"][s]
        an = f(P["ankle"])
        o += [("UpperArm." + s, up(sh), up(el), "Spine"),
              ("LowerArm." + s, up(el), up(wr), "UpperArm." + s),
              ("Hand." + s, up(wr), up(P["hands"][s]), "LowerArm." + s),
              ("UpperLeg." + s, lo(f(P["hip"])), lo(f(P["knee"])), "Hips"),
              ("LowerLeg." + s, lo(f(P["knee"])), lo(an), "UpperLeg." + s),
              ("Foot." + s, lo(an), lo(V((an.x, an.y - 0.36, 0.08))), "LowerLeg." + s)]
    return o


def pins(P, ob, S=1.0):
    """Rigid parts: face and headgear ride the Head, clothing the body, each hand and what it holds its Hand bone."""
    vs = ob.data.vertices
    co = lambda ids, test: {i for i in ids if test(vs[i].co)}
    neck = (P["head_c"][2] - 0.34 * P["head_s"] - P["drop"]) * S
    split = (1.3 - P["drop"]) * S
    cloth = K.role_verts(ob, set(P["cloth"]))
    p = {"Head": K.role_verts(ob, {"eye", "eyewhite", "glow", "mouth", "tooth", "hair"}) |
         co(K.role_verts(ob, {"skin"}), lambda c: c.z > neck),
         "Spine": co(cloth, lambda c: c.z > split) | K.role_verts(ob, {"torso"}), "Hips": co(cloth, lambda c: c.z <= split) |
         K.role_verts(ob, {"rope", "pouch"})}
    held = K.role_verts(ob, {"hand"} | set(P["held"]))
    p["Hand.L"], p["Hand.R"] = co(held, lambda c: c.x > 0), co(held, lambda c: c.x < 0)
    for role, bone in P["pins"].items():  # explicit role pins win over the defaults above
        ids = K.role_verts(ob, {role})
        for b in p:
            p[b] -= ids
        p[bone] = p.get(bone, set()) | ids
    return p


def hunch(P, parts, upper=True):
    d = P["drop"] if upper else 0.0
    z0 = P["hunch_z"] - P["drop"]
    for o in parts:
        for v in o.data.vertices:
            v.co.z -= d
            if v.co.z > z0:
                v.co.y -= P["hunch"] * (v.co.z - z0)
    return parts


MOB_SCALE = 1.6  # 3.1 built height * 1.6 ≈ 4.9 to the ear tips, ~4.5 to the head top


def make(mob, asset, P, parts_fn, palette, rnd, colour=False, final=False, tier="mob", size=None):
    """parts_fn(P) -> dict(sym=[upper body, mirrored], legs=[mirrored], asym=[arms, hands, props])."""
    K.reset()
    parts = parts_fn(P)
    hunch(P, parts["sym"] + parts["asym"])
    hunch(P, parts["legs"], upper=False)
    allp = parts["sym"] + parts["legs"] + parts["asym"]
    S = MOB_SCALE  # regular goblins: built at 3.1 studs, scaled up ~1.6x (player is 5)
    if P["height"]:  # bosses: built at goblin size, scaled to tower over the player (feet to top)
        zs = [v.co.z for o in allp for v in o.data.vertices]
        S = P["height"] / (max(zs) - min(zs))
    if S != 1.0:
        xform(allp, Matrix.Scale(S, 4))
    ob = K.build(asset, parts["sym"] + parts["legs"], bevel=0, asym=parts["asym"], sharp_angle=55)
    print("dims", K.dims(ob), "scale", round(S, 3))
    fbx_dir = os.path.join(K.ROOT, "assets", "out", "fbx", asset.split(".")[0])
    p = pins(P, ob, S) if final else None
    if colour or final:
        K.apply_palette(ob, palette, fbx_dir)
    if final:
        K.rig(ob, bones(P, S), p, pin_only=set())
    K.render_views(ob, K.run_dir(mob, rnd), colour=colour or final, close=True)
    K.validate(ob, asset, tier=tier, size=size,
               fbx_path=os.path.join(fbx_dir, asset.split(".")[1] + ".fbx") if final else None)
    return ob
