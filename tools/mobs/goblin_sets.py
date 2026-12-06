"""Clip sets for every goblin except the scout (whose set lives in goblin_anims.py). One set per mob: each holds a different weapon, so
each has its own ready stance and its own skill clips; Idle / Walk / Sprint / Hurt / Death are built from that stance by the generic
builders below. Axes and the pose vocabulary are explained in goblin_anims.py. Skill clip names = the skill ids in tools/gen_monsters.py
SKILLS, and each clip's contact frame sits at about (wind + 0.1) s * 30 fps, like the scout's.
Imported by goblin_anims.py (which owns the Blender side); this file needs no Blender."""
import math

from animlib import P, add, from_keys, leg, ov

LEGS = ("UpperLeg", "LowerLeg", "Foot")


def body(stance):
    """The stance without its leg keys (the gait and the skills pose the legs themselves)."""
    return {k: v for k, v in stance.items() if not k.startswith(LEGS)}


# ------------------------------------------------------------------------------------------------ generic loops
def idle(st, n=64):
    out = []
    for f in range(n + 1):
        b = math.sin(2 * math.pi * f / n)
        s = math.sin(2 * math.pi * f / n + 0.9)
        out.append(add(st, P(Spine=(1.6 * b, 0, 0.8 * s), Head=(-1.4 * b + 0.4 * s, 0, -1.5 * s), Hips=(0, 0.8 * s, 1.0 * s),
                             UpperArm_L=(1.8 * s, 0, 0), UpperArm_R=(1.0 * b, 0, 0), LowerArm_L=(2.0 * b, 0, 0))))
    return out


def gait(st, n, swing, knee_peak, lean, arm, flight, free="L", u=1.0):
    """Run/walk cycle on top of the stance. Phase 0 = left leg passing under the body moving forward. `free` = the arm that
    swings against the legs; the other keeps holding the weapon (it only bobs a little)."""
    held = "R" if free == "L" else "L"
    out = []
    for f in range(n + 1):
        ph = 2 * math.pi * f / n
        p = dict(body(st))
        for side, off in (("L", 0.0), ("R", math.pi)):
            a = ph + off
            p = add(p, leg(side, swing * math.sin(a) + 4, 6 + knee_peak * max(0.0, math.cos(a)) ** 1.5))
        sw = math.sin(ph)
        p = add(p, {"UpperArm." + free: (arm * sw, 0, 0), "LowerArm." + free: (-14 * sw - arm * 0.4, 0, 0),
                    "UpperArm." + held: (-arm * 0.3 * sw, 0, 0), "LowerArm." + held: (-6 * sw, 0, 0)})
        p = add(p, P(Spine=(lean + 1.5 * math.cos(2 * ph), 0, -0.45 * swing * sw * 0.3), Hips=(0, 1.2 * sw, 0.35 * swing * sw * 0.3),
                     Head=(-lean * 0.9, 0, 0.3 * swing * sw * 0.2)))
        p["lift"] = u * flight * (1 - math.cos(2 * ph)) / 2
        out.append(p)
    return out


def hurt(st, u=1.0):
    hit = add(st, P(Spine=(-14, 0, 8), Head=(18, 0, -10), UpperArm_R=(14, 10, 0), UpperArm_L=(18, -16, 0), Hips=(0, 0, -5)), {"lift": 0.02 * u})
    return from_keys([(0, st, "lin"), (3, hit, "out"), (6, hit, "lin"), (16, st, "smooth")], 16)


def death(st, u=1.0):
    stagger = add(st, P(Spine=(-20, 0, 10), Head=(22, 0, -12), UpperArm_R=(20, 20, 0), UpperArm_L=(28, -26, 0), Hips=(-12, 0, 0)), leg("L", 8, 12), leg("R", -6, 12))
    fall = add(P(Hips=(-84, 0, 0), Spine=(-10, 0, 0), Head=(14, 0, 0), UpperArm_R=(10, 40, 0), UpperArm_L=(10, -40, 0), LowerArm_R=(-10, 0, 0), LowerArm_L=(-10, 0, 0)),
               leg("L", 22, 28), leg("R", 8, 40), {"lift": -0.55 * u})
    return from_keys([(0, st, "lin"), (5, stagger, "out"), (16, fall, "in"), (20, fall, "out"), (24, fall, "lin")], 24)


def loops(st, u, walk=None, sprint=None):
    """The five clips every set has. walk / sprint override the gait numbers (swing, knee, lean, arm, flight)."""
    w = dict(swing=36, knee_peak=40, lean=8, arm=28, flight=0.0)
    s = dict(swing=62, knee_peak=85, lean=30, arm=60, flight=0.12)
    w.update(walk or {})
    s.update(sprint or {})
    return {
        "Idle": (lambda: idle(st), True, None, [0, 16, 32, 48]),
        "Walk": (lambda: gait(st, 16, u=u, **w), True, 4.8, [0, 4, 8, 12]),
        "Sprint": (lambda: gait(st, 12, u=u, **s), True, 12.0, [0, 3, 6, 9]),
        "Hurt": (lambda: hurt(st, u), False, None, [0, 3, 8]),
        "Death": (lambda: death(st, u), False, None, [0, 5, 12, 24]),
    }


def skill(fn, frames):
    """A one-shot clip: fn() -> poses, frames = the contact frames for the preview sheet."""
    return (fn, False, None, frames)


def S(st, arm=None, lower=None, u=1.0, lift=0.0, **bones):
    """A key pose: the stance with these bones overridden (absolute), legs given as ("L", swing, knee) tuples in `lower`."""
    p = ov(st, P(**bones), arm or {})
    for side, swing, knee in lower or ():
        p = ov(p, leg(side, swing, knee))
    if lift:
        p["lift"] = lift * u
    return p


SETS = {}  # mob -> (monster id, clips); filled by the kits below


# ------------------------------------------------------------------------------------------------ Scrapper: plank club across the belly
U = 1.0
SC = add(leg("L", 6, 14), leg("R", 6, 14), P(Spine=(4, 0, 0), Head=(-5, 0, 0)),
         P(UpperArm_R=(-30, 10, 0), LowerArm_R=(-50, 0, 0), Hand_R=(0, 90, 0), UpperArm_L=(-8, -8, 0), LowerArm_L=(-14, 0, 0)))


def scrapper_clips():
    def bonk():  # a short chopping blow from over the shoulder
        back = S(SC, UpperArm_R=(-110, 28, 0), LowerArm_R=(-55, 0, 0), Hand_R=(0, 90, 0), Spine=(-4, 0, -18), Hips=(0, 0, -8), Head=(-6, 0, 12),
                 lower=[("L", 6, 16), ("R", -6, 24)], lift=-0.04)
        hit = S(SC, UpperArm_R=(-66, 4, 0), LowerArm_R=(-12, 0, 0), Hand_R=(0, 90, 0), Spine=(16, 0, 16), Hips=(0, 0, 10), Head=(-18, 0, -12),
                lower=[("L", 20, 28), ("R", -10, 14)], lift=-0.08)
        return from_keys([(0, SC, "lin"), (8, back, "smooth"), (13, hit, "snap"), (17, hit, "lin"), (29, SC, "smooth")], 29)

    def smash():  # club high over the head, then straight down
        up = S(SC, UpperArm_R=(-165, 8, 0), LowerArm_R=(-60, 0, 0), Hand_R=(0, 90, 0), UpperArm_L=(-90, 28, 0), LowerArm_L=(-70, 0, 0),
               Spine=(-16, 0, 0), Head=(-10, 0, 0), lower=[("L", 4, 22), ("R", -4, 22)], lift=0.0)
        down = S(SC, UpperArm_R=(-72, 2, 0), LowerArm_R=(-6, 0, 0), Hand_R=(0, 90, 0), UpperArm_L=(-50, 22, 0), LowerArm_L=(-40, 0, 0),
                 Spine=(32, 0, 4), Head=(-26, 0, 0), lower=[("L", 24, 40), ("R", -12, 20)], lift=-0.14)
        return from_keys([(0, SC, "lin"), (15, up, "smooth"), (21, down, "snap"), (26, down, "lin"), (42, SC, "smooth")], 42)

    def sweep():  # wound back to the right, then the club across the front
        back = S(SC, UpperArm_R=(-50, 84, 0), LowerArm_R=(-40, 0, 0), Hand_R=(0, 90, 55), Spine=(4, 0, -34), Hips=(0, 0, -14), Head=(-8, 0, 22),
                 UpperArm_L=(-22, 24, 0), lower=[("L", 8, 20), ("R", -8, 28)], lift=-0.05)
        cross = S(SC, UpperArm_R=(-70, -40, 0), LowerArm_R=(-16, 0, 0), Hand_R=(0, 90, 55), Spine=(8, 0, 38), Hips=(0, 0, 16), Head=(-12, 0, -24),
                  UpperArm_L=(8, -30, 0), lower=[("L", -6, 22), ("R", 16, 24)], lift=-0.08)
        return from_keys([(0, SC, "lin"), (11, back, "smooth"), (17, cross, "snap"), (22, cross, "lin"), (34, SC, "smooth")], 34)

    def pound():  # both fists up, club driven into the ground: a shockwave all round
        up = S(SC, UpperArm_R=(-150, 14, 0), LowerArm_R=(-50, 0, 0), Hand_R=(0, 90, 0), UpperArm_L=(-110, 30, 0), LowerArm_L=(-70, 0, 0),
               Spine=(-18, 0, 0), Head=(-14, 0, 0), lower=[("L", 2, 18), ("R", 2, 18)], lift=0.05)
        slam = S(SC, UpperArm_R=(-62, 6, 0), LowerArm_R=(-4, 0, 0), Hand_R=(0, 90, 0), UpperArm_L=(-55, 20, 0), LowerArm_L=(-30, 0, 0),
                 Spine=(40, 0, 0), Head=(-34, 0, 0), lower=[("L", 16, 50), ("R", 16, 50)], lift=-0.3)
        return from_keys([(0, SC, "lin"), (11, up, "smooth"), (18, slam, "snap"), (24, slam, "lin"), (40, SC, "smooth")], 40)

    return {"Bonk": skill(bonk, [0, 8, 13, 29]), "Smash": skill(smash, [0, 15, 21, 42]), "Sweep": skill(sweep, [0, 11, 17, 34]),
            "Pound": skill(pound, [0, 11, 18, 24])}


SETS["scrapper"] = ("goblin_scrapper", {**loops(SC, U), **scrapper_clips()})


# ------------------------------------------------------------------------------------------------ Slinger: ranged, stones from a sling
SL = add(leg("L", 8, 22), leg("R", 8, 22), P(Spine=(4, 0, 0), Head=(-6, 0, 0)),
         P(UpperArm_R=(-26, 12, 0), LowerArm_R=(-46, 0, 0), UpperArm_L=(-22, -12, 0), LowerArm_L=(-34, 0, 0)))


def slinger_clips():
    def throw(wind, hit, spin):  # key poses: sling whirled over the head (wind), arm flung at the target (hit)
        return (S(SL, UpperArm_R=(-125, 26, 0), LowerArm_R=(-30 + spin, 0, 0), UpperArm_L=(-60, -34, 0), LowerArm_L=(-20, 0, 0), Spine=(-12, 0, -14), Head=(-8, 0, 10),
                  lower=[("L", 6, 24), ("R", -6, 30)], lift=-0.05),
                S(SL, UpperArm_R=(-92, 0, 0), LowerArm_R=(-6, 0, 0), UpperArm_L=(-70, -6, 0), LowerArm_L=(-12, 0, 0), Spine=(22, 0, 16), Head=(-24, 0, -10),
                  lower=[("L", 22, 32), ("R", -12, 16)], lift=-0.08))

    def shot():
        wind, hit = throw(0, 0, 0)
        return from_keys([(0, SL, "lin"), (9, wind, "smooth"), (15, hit, "snap"), (19, hit, "lin"), (30, SL, "smooth")], 30)

    def twin():
        wind, hit = throw(0, 0, 0)
        return from_keys([(0, SL, "lin"), (9, wind, "smooth"), (15, hit, "snap"), (19, hit, "lin"), (22, wind, "smooth"), (26, hit, "snap"), (30, hit, "lin"), (41, SL, "smooth")], 41)

    def lash():  # a backhand slap with the sling's handle
        back = S(SL, UpperArm_R=(-50, 84, 0), LowerArm_R=(-40, 0, 0), Spine=(4, 0, -30), Hips=(0, 0, -12), Head=(-8, 0, 20), UpperArm_L=(-22, 24, 0),
                 lower=[("L", 8, 20), ("R", -8, 28)], lift=-0.04)
        cross = S(SL, UpperArm_R=(-70, -40, 0), LowerArm_R=(-16, 0, 0), Spine=(8, 0, 34), Hips=(0, 0, 14), Head=(-12, 0, -22), UpperArm_L=(8, -30, 0),
                  lower=[("L", -6, 22), ("R", 16, 24)], lift=-0.06)
        return from_keys([(0, SL, "lin"), (8, back, "smooth"), (12, cross, "snap"), (16, cross, "lin"), (27, SL, "smooth")], 27)

    return {"Shot": skill(shot, [0, 9, 15, 30]), "TwinShot": skill(twin, [0, 15, 22, 26]), "Lash": skill(lash, [0, 8, 12, 27])}


SETS["slinger"] = ("goblin_slinger", {**loops(SL, 1.0, walk=dict(swing=48, lean=12), sprint=dict(swing=92, knee_peak=95, lean=34)), **slinger_clips()})


# ------------------------------------------------------------------------------------------------ Sneak: a dagger in each fist
SN = add(leg("L", 10, 26), leg("R", 10, 26), P(Spine=(6, 0, 0), Head=(-8, 0, 0)),
         P(UpperArm_R=(-12, 8, 0), LowerArm_R=(-20, 0, 0), UpperArm_L=(-12, -8, 0), LowerArm_L=(-20, 0, 0)))


def sneak_clips():
    def jab():  # right-hand stab
        coil = S(SN, UpperArm_R=(-8, 18, 0), LowerArm_R=(-70, 0, 0), Spine=(2, 0, -14), Hips=(0, 0, -6), Head=(-8, 0, 10), lower=[("L", 6, 24), ("R", -2, 32)])
        thrust = S(SN, UpperArm_R=(-84, 2, 0), LowerArm_R=(-8, 0, 0), UpperArm_L=(10, -10, 0), Spine=(14, 0, 16), Hips=(0, 0, 10), Head=(-20, 0, -12),
                   lower=[("L", 22, 30), ("R", -12, 14)], lift=-0.1)
        return from_keys([(0, SN, "lin"), (5, coil, "smooth"), (9, thrust, "snap"), (12, thrust, "lin"), (20, SN, "smooth")], 20)

    def double():  # left slash then right slash, crossing
        wind = S(SN, UpperArm_R=(-30, 70, 0), LowerArm_R=(-40, 0, 0), UpperArm_L=(-30, -70, 0), LowerArm_L=(-40, 0, 0), Spine=(6, 0, 0), Head=(-10, 0, 0),
                 lower=[("L", 8, 28), ("R", 4, 30)], lift=-0.06)
        cutL = S(SN, UpperArm_R=(-30, 70, 0), LowerArm_R=(-40, 0, 0), UpperArm_L=(-70, 30, 0), LowerArm_L=(-14, 0, 0), Spine=(10, 0, -26), Hips=(0, 0, -10),
                 Head=(-14, 0, 18), lower=[("L", 14, 28), ("R", -6, 26)], lift=-0.08)
        cutR = S(SN, UpperArm_R=(-70, -30, 0), LowerArm_R=(-14, 0, 0), UpperArm_L=(-30, -70, 0), LowerArm_L=(-40, 0, 0), Spine=(10, 0, 26), Hips=(0, 0, 10),
                 Head=(-14, 0, -18), lower=[("L", -6, 26), ("R", 14, 28)], lift=-0.08)
        return from_keys([(0, SN, "lin"), (7, wind, "smooth"), (10, cutL, "snap"), (13, cutL, "lin"), (16, cutR, "snap"), (19, cutR, "lin"), (31, SN, "smooth")], 31)

    def backstab():  # dash: duck low, spring, land with both blades forward
        coil = S(SN, UpperArm_R=(10, 12, 0), LowerArm_R=(-70, 0, 0), UpperArm_L=(10, -12, 0), LowerArm_L=(-70, 0, 0), Spine=(-2, 0, -10), Head=(6, 0, 8),
                 lower=[("L", 20, 54), ("R", 8, 66)], lift=-0.4)
        leap = S(SN, UpperArm_R=(-92, 4, 0), LowerArm_R=(-2, 0, 0), UpperArm_L=(-80, -4, 0), LowerArm_L=(-8, 0, 0), Spine=(32, 0, 6), Hips=(14, 0, 0), Head=(-40, 0, 0),
                 lower=[("L", 40, 14), ("R", -52, 60)], lift=0.4)
        land = S(SN, UpperArm_R=(-82, 4, 0), LowerArm_R=(-8, 0, 0), UpperArm_L=(-70, -6, 0), LowerArm_L=(-12, 0, 0), Spine=(22, 0, 10), Hips=(0, 0, 6), Head=(-28, 0, 0),
                 lower=[("L", 32, 52), ("R", -16, 30)], lift=-0.1)
        return from_keys([(0, SN, "lin"), (10, coil, "smooth"), (12, coil, "lin"), (14, leap, "snap"), (17, land, "out"), (19, land, "lin"), (29, SN, "smooth")], 29)

    return {"Jab": skill(jab, [0, 5, 9, 20]), "DoubleSlice": skill(double, [0, 7, 10, 16]), "Backstab": skill(backstab, [0, 10, 14, 17])}


SETS["sneak"] = ("goblin_sneak", {**loops(SN, 1.0, walk=dict(swing=48, lean=12), sprint=dict(swing=92, knee_peak=95, lean=36)), **sneak_clips()})


# ------------------------------------------------------------------------------------------------ Bomber: clay bombs, round and stocky
BM = add(leg("L", 4, 10), leg("R", 4, 10), P(Spine=(2, 0, 0), Head=(-4, 0, 0)),
         P(UpperArm_R=(-20, 10, 0), LowerArm_R=(-50, 0, 0), UpperArm_L=(-14, -8, 0), LowerArm_L=(-30, 0, 0)))


def bomber_clips():
    def lob_pose(arm_back=True):
        back = S(BM, UpperArm_R=(35, 18, 0), LowerArm_R=(-40, 0, 0), UpperArm_L=(-50, -30, 0), LowerArm_L=(-20, 0, 0), Spine=(-14, 0, -12), Head=(-10, 0, 8),
                 lower=[("L", 4, 20), ("R", -6, 30)], lift=-0.06)
        out = S(BM, UpperArm_R=(-125, 6, 0), LowerArm_R=(-10, 0, 0), UpperArm_L=(-70, -20, 0), LowerArm_L=(-20, 0, 0), Spine=(24, 0, 14), Head=(-24, 0, -8),
                lower=[("L", 20, 30), ("R", -12, 14)], lift=-0.1)
        return back, out

    def lob():
        back, out = lob_pose()
        return from_keys([(0, BM, "lin"), (16, back, "smooth"), (24, out, "snap"), (30, out, "lin"), (42, BM, "smooth")], 42)

    def barrage():  # three lobs, arms alternating
        back, out = lob_pose()
        backL = S(BM, UpperArm_L=(35, -18, 0), LowerArm_L=(-40, 0, 0), UpperArm_R=(-50, 30, 0), LowerArm_R=(-20, 0, 0), Spine=(-14, 0, 12), Head=(-10, 0, -8),
                  lower=[("L", -6, 30), ("R", 4, 20)], lift=-0.06)
        outL = S(BM, UpperArm_L=(-125, -6, 0), LowerArm_L=(-10, 0, 0), UpperArm_R=(-70, 20, 0), LowerArm_R=(-20, 0, 0), Spine=(24, 0, -14), Head=(-24, 0, 8),
                 lower=[("L", -12, 14), ("R", 20, 30)], lift=-0.1)
        return from_keys([(0, BM, "lin"), (16, back, "smooth"), (24, out, "snap"), (28, out, "lin"), (32, backL, "smooth"), (37, outL, "snap"), (41, outL, "lin"),
                          (45, back, "smooth"), (51, out, "snap"), (56, out, "lin"), (70, BM, "smooth")], 70)

    def whack():  # swing the bomb like a club
        back = S(BM, UpperArm_R=(-60, 80, 0), LowerArm_R=(-40, 0, 0), Spine=(4, 0, -30), Hips=(0, 0, -12), Head=(-8, 0, 18), lower=[("L", 6, 16), ("R", -6, 22)], lift=-0.04)
        cross = S(BM, UpperArm_R=(-74, -36, 0), LowerArm_R=(-16, 0, 0), Spine=(8, 0, 34), Hips=(0, 0, 14), Head=(-12, 0, -20), lower=[("L", -4, 16), ("R", 14, 20)], lift=-0.06)
        return from_keys([(0, BM, "lin"), (9, back, "smooth"), (14, cross, "snap"), (18, cross, "lin"), (30, BM, "smooth")], 30)

    return {"Lob": skill(lob, [0, 16, 24, 42]), "Barrage": skill(barrage, [0, 24, 32, 37]), "Whack": skill(whack, [0, 9, 14, 30])}


SETS["bomber"] = ("goblin_bomber", {**loops(BM, 1.0, walk=dict(swing=30, lean=6), sprint=dict(swing=54, lean=26)), **bomber_clips()})


# ------------------------------------------------------------------------------------------------ Shaman: staff held high, crystal on top
SH = add(leg("L", 3, 8), leg("R", 3, 8), P(Spine=(2, 0, 0), Head=(-4, 0, 0)),
         P(UpperArm_L=(-10, -8, 0), LowerArm_L=(-16, 0, 0)))


def shaman_clips():
    def hexbolt():  # staff swung down to point at the target, the free hand flicking the curse
        raise_ = S(SH, UpperArm_R=(-20, 20, 0), LowerArm_R=(-18, 0, 0), UpperArm_L=(-110, -24, 0), LowerArm_L=(-40, 0, 0), Spine=(-10, 0, 0), Head=(-10, 0, 0),
                   lower=[("L", 2, 12), ("R", -2, 14)])
        point = S(SH, UpperArm_R=(-50, 6, 0), LowerArm_R=(-50, 0, 0), UpperArm_L=(-90, 0, 0), LowerArm_L=(-8, 0, 0), Spine=(16, 0, 10), Head=(-18, 0, -8),
                  lower=[("L", 14, 22), ("R", -8, 12)], lift=-0.06)
        return from_keys([(0, SH, "lin"), (14, raise_, "smooth"), (21, point, "snap"), (27, point, "lin"), (36, SH, "smooth")], 36)

    def crow():  # the crow is sent flying along the staff: a lunge with the staff thrust forward
        back = S(SH, UpperArm_R=(10, 24, 0), LowerArm_R=(-20, 0, 0), UpperArm_L=(-40, -30, 0), LowerArm_L=(-30, 0, 0), Spine=(-12, 0, -14), Head=(-8, 0, 10),
                 lower=[("L", 4, 18), ("R", -6, 26)])
        thrust = S(SH, UpperArm_R=(-70, 4, 0), LowerArm_R=(-30, 0, 0), UpperArm_L=(-60, -20, 0), LowerArm_L=(-20, 0, 0), Spine=(22, 0, 12), Head=(-24, 0, -8),
                   lower=[("L", 22, 30), ("R", -12, 14)], lift=-0.08)
        return from_keys([(0, SH, "lin"), (11, back, "smooth"), (17, thrust, "snap"), (21, thrust, "lin"), (33, SH, "smooth")], 33)

    def bash():  # staff whipped down onto the target
        up = S(SH, UpperArm_R=(-100, 24, 0), LowerArm_R=(-30, 0, 0), UpperArm_L=(-40, -20, 0), LowerArm_L=(-30, 0, 0), Spine=(-14, 0, -10), Head=(-10, 0, 0),
               lower=[("L", 4, 16), ("R", -4, 22)])
        down = S(SH, UpperArm_R=(-70, 0, 0), LowerArm_R=(-40, 0, 0), UpperArm_L=(-30, -12, 0), LowerArm_L=(-20, 0, 0), Spine=(26, 0, 6), Head=(-24, 0, 0),
                 lower=[("L", 20, 30), ("R", -10, 14)], lift=-0.1)
        return from_keys([(0, SH, "lin"), (10, up, "smooth"), (15, down, "snap"), (20, down, "lin"), (31, SH, "smooth")], 31)

    return {"HexBolt": skill(hexbolt, [0, 14, 21, 36]), "CrowStrike": skill(crow, [0, 11, 17, 33]), "StaffBash": skill(bash, [0, 10, 15, 31])}


SETS["shaman"] = ("goblin_shaman", {**loops(SH, 1.0, walk=dict(swing=30), sprint=dict(swing=52, lean=24)), **shaman_clips()})


# ------------------------------------------------------------------------------------------------ Snaggletooth: cleaver up beside the head
# bosses are ~6x a goblin: `lift` studs scale with U, gaits are slower and heavier
U_SNAG = 5.7
SG = add(leg("L", 4, 12), leg("R", 4, 12), P(Spine=(3, 0, 0), Head=(-4, 0, 0)), P(UpperArm_L=(-8, -8, 0), LowerArm_L=(-14, 0, 0)))


def snag_clips():
    u = U_SNAG

    def chop():  # the forearm (cleaver up at rest) tips back, then whips forward and down through the target
        back = S(SG, UpperArm_R=(14, 22, 0), LowerArm_R=(-52, 0, 0), UpperArm_L=(-30, -12, 0), Spine=(-14, 0, -8), Head=(-8, 0, 6),
                 lower=[("L", 4, 16), ("R", -6, 22)], u=u, lift=-0.02)
        hit = S(SG, UpperArm_R=(-36, 0, 0), LowerArm_R=(96, 0, 0), UpperArm_L=(14, -10, 0), Spine=(28, 0, 10), Hips=(0, 0, 8), Head=(-24, 0, -8),
                lower=[("L", 20, 32), ("R", -10, 16)], u=u, lift=-0.06)
        return from_keys([(0, SG, "lin"), (14, back, "smooth"), (20, hit, "snap"), (26, hit, "lin"), (39, SG, "smooth")], 39)

    def cleave():  # wide horizontal swing
        back = S(SG, UpperArm_R=(-50, 84, 0), LowerArm_R=(-40, 0, 0), Spine=(4, 0, -34), Hips=(0, 0, -14), Head=(-8, 0, 22), UpperArm_L=(-22, 24, 0),
                 lower=[("L", 8, 20), ("R", -8, 28)], u=u, lift=-0.03)
        cross = S(SG, UpperArm_R=(-70, -40, 0), LowerArm_R=(-16, 0, 0), Spine=(8, 0, 38), Hips=(0, 0, 16), Head=(-12, 0, -24), UpperArm_L=(8, -30, 0),
                  lower=[("L", -6, 22), ("R", 16, 24)], u=u, lift=-0.05)
        return from_keys([(0, SG, "lin"), (16, back, "smooth"), (23, cross, "snap"), (29, cross, "lin"), (44, SG, "smooth")], 44)

    def rush():  # lower the head, barrel forward with the cleaver trailing
        coil = S(SG, UpperArm_R=(-20, 20, 0), LowerArm_R=(-60, 0, 0), UpperArm_L=(10, -12, 0), Spine=(10, 0, -8), Head=(8, 0, 0),
                 lower=[("L", 16, 46), ("R", 6, 56)], u=u, lift=-0.1)
        run = S(SG, UpperArm_R=(20, 30, 0), LowerArm_R=(-50, 0, 0), UpperArm_L=(-40, -10, 0), LowerArm_L=(-40, 0, 0), Spine=(30, 0, 6), Hips=(10, 0, 0), Head=(-30, 0, 0),
                lower=[("L", 38, 20), ("R", -44, 60)], u=u, lift=0.12)
        land = S(SG, UpperArm_R=(-130, 14, 0), LowerArm_R=(-40, 0, 0), UpperArm_L=(-30, -12, 0), Spine=(14, 0, 8), Head=(-16, 0, 0),
                 lower=[("L", 26, 40), ("R", -14, 24)], u=u, lift=-0.1)
        return from_keys([(0, SG, "lin"), (14, coil, "smooth"), (18, coil, "lin"), (21, run, "snap"), (26, land, "out"), (30, land, "lin"), (46, SG, "smooth")], 46)

    def stomp():  # lift a foot, raise both fists, slam down: a shockwave
        up = S(SG, UpperArm_R=(-130, 14, 0), LowerArm_R=(-40, 0, 0), UpperArm_L=(-130, -14, 0), LowerArm_L=(-40, 0, 0), Spine=(-16, 0, 0), Head=(-10, 0, 0),
               lower=[("L", 56, 90), ("R", 2, 14)], u=u, lift=0.0)
        slam = S(SG, UpperArm_R=(-60, 8, 0), LowerArm_R=(-10, 0, 0), UpperArm_L=(-40, -8, 0), LowerArm_L=(-10, 0, 0), Spine=(30, 0, 0), Head=(-26, 0, 0),
                 lower=[("L", 6, 34), ("R", 6, 34)], u=u, lift=-0.16)
        return from_keys([(0, SG, "lin"), (17, up, "smooth"), (24, slam, "snap"), (31, slam, "lin"), (49, SG, "smooth")], 49)

    return {"Chop": skill(chop, [0, 14, 20, 39]), "Cleave": skill(cleave, [0, 16, 23, 44]), "Rush": skill(rush, [0, 14, 21, 26]), "Stomp": skill(stomp, [0, 17, 24, 49])}


SETS["snaggletooth"] = ("snaggletooth", {**loops(SG, U_SNAG, walk=dict(swing=26, knee_peak=30, flight=0.0), sprint=dict(swing=40, knee_peak=60, lean=18, arm=40, flight=0.04)), **snag_clips()})


# ------------------------------------------------------------------------------------------------ Skarg: double-bit axe in both fists across the belly
# both hands grip the haft, so both arms always move together (same flex), or a hand would let go of it
U_SKARG = 6.5
SK = add(leg("L", 4, 12), leg("R", 4, 12), P(Spine=(3, 0, 0), Head=(-4, 0, 0)))


def skarg_clips():
    u = U_SKARG

    def arms(up, out=0.0, bend=0.0):
        """Both arms raise the axe together: `up` degrees forward, `out` spread, `bend` elbow."""
        return {"UpperArm.R": (-up, out, 0), "UpperArm.L": (-up, -out, 0), "LowerArm.R": (-bend, 0, 0), "LowerArm.L": (-bend, 0, 0)}

    def chop():  # axe overhead, then down through the target
        back = S(SK, arm=arms(150, 0, 30), Spine=(-14, 0, 0), Head=(-8, 0, 0), lower=[("L", 4, 16), ("R", 4, 16)], u=u, lift=0.0)
        hit = S(SK, arm=arms(66, 0, 8), Spine=(30, 0, 0), Head=(-24, 0, 0), lower=[("L", 18, 34), ("R", 18, 34)], u=u, lift=-0.08)
        return from_keys([(0, SK, "lin"), (15, back, "smooth"), (21, hit, "snap"), (27, hit, "lin"), (40, SK, "smooth")], 40)

    def cross():  # twist right then left, the axe level
        r = S(SK, arm=arms(62, 0, 10), Spine=(6, 0, -36), Hips=(0, 0, -14), Head=(-8, 0, 20), lower=[("L", 8, 22), ("R", -6, 26)], u=u, lift=-0.03)
        l = S(SK, arm=arms(62, 0, 10), Spine=(6, 0, 36), Hips=(0, 0, 14), Head=(-8, 0, -20), lower=[("L", -6, 26), ("R", 8, 22)], u=u, lift=-0.03)
        return from_keys([(0, SK, "lin"), (13, r, "smooth"), (20, l, "snap"), (24, l, "lin"), (28, l, "lin"), (30, r, "snap"), (34, r, "lin"), (52, SK, "smooth")], 52)

    def whirl():  # arms out, the whole body spins twice
        wind = S(SK, arm=arms(70, 0, 10), Spine=(4, 0, -30), Hips=(0, 0, -12), Head=(-8, 0, 12), lower=[("L", 8, 26), ("R", -4, 30)], u=u, lift=-0.05)
        spin = lambda z: S(SK, arm=arms(70, 0, 10), Spine=(8, 0, 0), Hips=(0, 0, z), Head=(-8, 0, 0), lower=[("L", 10, 26), ("R", 10, 26)], u=u, lift=0.04)
        return from_keys([(0, SK, "lin"), (14, wind, "smooth"), (16, spin(-12), "lin"), (66, spin(708), "lin"), (67, SK, "smooth")], 67)

    def charge():  # axe back at the hip, bull rush
        coil = S(SK, arm=arms(-10, 0, 40), Spine=(12, 0, -10), Head=(8, 0, 0), lower=[("L", 16, 46), ("R", 6, 56)], u=u, lift=-0.1)
        run = S(SK, arm=arms(10, 0, 30), Spine=(30, 0, 6), Hips=(10, 0, 0), Head=(-30, 0, 0), lower=[("L", 38, 20), ("R", -44, 60)], u=u, lift=0.12)
        land = S(SK, arm=arms(90, 0, 20), Spine=(14, 0, 8), Head=(-16, 0, 0), lower=[("L", 26, 40), ("R", -14, 24)], u=u, lift=-0.1)
        return from_keys([(0, SK, "lin"), (14, coil, "smooth"), (18, coil, "lin"), (21, run, "snap"), (26, land, "out"), (30, land, "lin"), (46, SK, "smooth")], 46)

    return {"Chop": skill(chop, [0, 15, 21, 40]), "CrossCleave": skill(cross, [0, 13, 20, 30]), "Whirlwind": skill(whirl, [0, 14, 30, 50]), "Charge": skill(charge, [0, 14, 21, 26])}


SETS["skarg"] = ("skarg", {**loops(SK, U_SKARG, walk=dict(swing=26, knee_peak=30, flight=0.0), sprint=dict(swing=40, knee_peak=60, lean=18, arm=40, flight=0.04)), **skarg_clips()})
