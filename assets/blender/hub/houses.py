"""Emberhollow house kit (Part 2 of HUB_DESIGN.md): 13 townhouse variants driven by one generic builder, plus the
three older hand-built houses (A, B, C in landmarks.py) = 16 in all. Each stands in a row: footprint width <= 16
(lots are 18 apart), front (door, shop, sign) on -Y, base at z = 0, budget 2.5k triangles. One colour scheme each
(a palette-texture mesh can't recolour in Roblox, so the variety is in the shapes and schemes)."""
import math

from mathutils import Vector

from geo import OCTA, Geo, M, box, cyl

FLOWERS = ["flower_pink", "flower_yellow", "flower_blue", "flower_orange"]


def _merge(g, t, ang):
    """Append Geo t into g, rotated about z (used to turn a gable roof so its slope faces the street)."""
    m = M((0, 0, 0), (0, 0, ang))
    o = len(g.v)
    g.v += [tuple(m @ Vector(p)) for p in t.v]
    g.f += [tuple(i + o for i in f) for f in t.f]
    g.c += t.c


def build(rng, s):
    from hub import landmarks as L
    g = Geo()
    w, d = s["w"], s["d"]
    floors = s["floors"]
    jet = s.get("jetty", 0)
    z, ww, dd = 0.0, w, d
    door_x = s.get("door_x", 0)
    for i, (h, col) in enumerate(floors):
        if i == 1 and jet:
            ww, dd = w + jet, d + jet
            g.add(box(ww + 0.8, dd + 0.8, 0.8), "timber", M((0, 0, z - 0.4)))  # jetty beam
        g.add(box(ww, dd, h), L.mixed(rng, col) if isinstance(col, list) else col, M((0, 0, z)))
        for side, (m, ln) in L.sides(ww, dd).items():
            mm = L.face(m)
            n = max(1, round(ln / 5.4))
            if side == "back":
                continue  # rows share party walls; nobody sees the back
            if side in ("left", "right"):
                n = 1
            xs = [-ln / 2 + ln * (k + 0.5) / n for k in range(n)]
            if s.get("frame") and side != "back" and (i > 0 or s["frame"] == "all"):
                L.timber_frame(g, ln, z + 0.4, z + h - 0.2, mm @ M((0, 0.5, 0)), [-ln / 2 + 0.4, ln / 2 - 0.4], [(-ln / 2 + 1, -1), (ln / 2 - 1, 1)])
            for x in xs:
                if side == "front" and i == 0 and (abs(x - door_x) < 4.6 or s.get("shop")):
                    continue
                L.window(g, x, 3, z + h * 0.35, z + h * 0.35 + 3.8, mm, s.get("shut"), pane_y=-0.8)
                if side == "front" and s.get("boxes") and i >= 1:
                    L._flowerbox(g, rng, mm, x, z + h * 0.35 - 0.6, 3.6)
        z += h
    fm = L.face(L.sides(w, d)["front"][0])
    if not s.get("no_door"):
        L._door(g, fm, door_x, s.get("door", "plank_dark"), s.get("door_w", 4.4), s.get("door_h", 7.5))
        g.add(box(6, 2, 0.5), "stone_light", M((door_x, -d / 2 - 1.4, 0)))  # step
    if s.get("shop"):  # wide shop window + striped awning
        sx = -4 if door_x > 0 else 4
        L.window(g, sx, 8, 2, 7.2, fm, None, "plank_dark", pane_y=-0.8)
        a, b = s["shop"]
        for k in range(5):
            g.add(box(w / 5, 4.0, 0.3), a if k % 2 == 0 else b, fm @ M((-w / 2 + w / 5 * (k + 0.5), -2.8, 8.9), (0.45, 0, 0)))
    if s.get("sign"):  # hanging board on a bracket, emblem on both faces
        sx, emblem = (w / 2 - 1.6, s["sign"])
        g.add(box(0.4, 3.4, 0.4), "metal", fm @ M((sx, -1.9, 9.4)))
        g.add(box(0.3, 2.8, 2.4), "plank", fm @ M((sx, -2.8, 7.2)))
        for sg in (-1, 1):
            g.add(OCTA, emblem, fm @ M((sx + sg * 0.25, -2.8, 8.4), s=0.7))
    if s.get("lantern"):
        for sg in (-1, 1):
            L.lantern(g, door_x + sg * 4.2, -d / 2 - 1.6, 6.2, 1.0, M((0, 0, 0)))
    zt = z
    rf = s["roof"]  # (kind, colour, gable colour, rise, overhang)
    kind, rc, gc, rise, over = rf
    tmp = Geo()
    if kind == "side":
        L.gable_roof(tmp, dd, ww, zt, rise, rc, gc, over=over)
        _merge(g, tmp, math.pi / 2)
    else:
        L.gable_roof(g, ww, dd, zt, rise, rc, gc, over=over)
    if s.get("chimney"):
        cx, cy = s["chimney"]
        g.add(box(2.6, 2.6, rise + 3), "stone_dark", M((cx, cy, zt - 1)))
        g.add(box(3.2, 3.2, 0.6), "stone", M((cx, cy, zt + rise + 2)))
    if s.get("extra"):
        s["extra"](g, rng, L, fm, w, d, zt)
    return g


def _stable_doors(g, rng, L, fm, w, d, zt):
    g.add(box(8, 0.5, 8), "plank_dark", fm @ M((0, -1.3, 0)))
    g.add(box(0.5, 0.6, 8), "timber", fm @ M((0, -1.6, 0)))
    for x in (-4.4, 4.4):
        g.add(box(0.8, 0.8, 8.6), "timber", fm @ M((x, -1.5, 0)))
    g.add(box(8.8, 0.8, 0.8), "timber", fm @ M((0, -1.5, 8)))
    g.add(box(3, 0.4, 3.4), "plank_dark", fm @ M((0, -1.3, 12)))  # hay loft hatch
    for k in range(3):
        g.add(box(2.4, 0.9, 0.5), "hay", fm @ M((0, -1.9, 12.2 + k * 0.4)))


def _hoist(g, rng, L, fm, w, d, zt):
    g.add(box(0.8, 5.5, 0.8), "timber", fm @ M((-w / 2 + 2, -2.6, zt - 4)))  # beam out over the street
    g.add(box(0.3, 0.3, 4), "rope", fm @ M((-w / 2 + 2, -5.2, zt - 8)))
    g.add(box(2.6, 2.6, 2.6), "plank", fm @ M((-w / 2 + 2, -5.2, zt - 11.2)))
    g.add(box(8, 0.6, 7), "plank_dark", fm @ M((0, -1.3, zt - 11)))  # loft door


def _banners(g, rng, L, fm, w, d, zt):
    for x in (-5.5, 5.5):
        g.add(box(2, 0.3, 6), "banner", fm @ M((x, -1.4, 3.5)))
        g.add(box(2.4, 0.4, 0.4), "metal", fm @ M((x, -1.5, 9.4)))


def _herbs(g, rng, L, fm, w, d, zt):
    for k in range(5):  # drying bundles under the awning
        g.add(box(0.8, 0.8, 1.8), rng.choice(["leaf", "leaf_bright", "flower_pink"]), fm @ M((-6 + k * 2.2, -2.4, 6.1)))


def _balcony(g, rng, L, fm, w, d, zt):
    g.add(box(9, 2.6, 0.5), "stone_light", fm @ M((0, -2.0, 10.4)))
    for x in (-4.4, -1.5, 1.5, 4.4):
        g.add(box(0.3, 0.3, 2.4), "metal", fm @ M((x, -3.1, 10.9)))
    g.add(box(9, 0.3, 0.3), "metal", fm @ M((0, -3.1, 13.2)))


def _turret_lantern(g, rng, L, fm, w, d, zt):
    g.add(box(2.4, 2.4, 2.6), "glow_lantern", M((0, 0, zt + 8.5)))
    g.add(box(3, 3, 0.5), "metal", M((0, 0, zt + 11.1)))


SPECS = {
    # id: (description, spec)
    "D": dict(w=12, d=14, floors=[(10, ["stone", "stone_light"]), (9, "plaster_yellow"), (9, "plaster_yellow")],
              roof=("gable", "roof_slate", "plaster_yellow", 9, 1.4), shut="roof_slate", chimney=(3, 3), boxes=True, door="roof_slate"),
    "E": dict(w=14, d=16, floors=[(9, "plaster"), (9, "plaster"), (8, "plaster")], jetty=1.6, frame="all",
              roof=("gable", "roof_tile", "plaster", 8, 1.4), shut="roof_tile", chimney=(4, 2), door="plank_dark"),
    "F": dict(w=16, d=16, floors=[(9, "sq_cream"), (8, "sq_cream")], shop=("awning_red", "sq_cream"), door_x=5, door="roof_teal",
              roof=("side", "roof_mustard", "sq_cream", 8, 1.6), chimney=(-5, 3), sign="hay", extra=_herbs),
    "G": dict(w=16, d=18, floors=[(10, "plank_dark"), (9, "plaster_peach"), (6, "plaster_peach")], jetty=1.2, frame=True,
              roof=("gable", "roof_plum", "plaster_peach", 9, 1.6), chimney=(5, 4), sign="glow_lantern", lantern=True, door="timber_dark", door_w=5.2),
    "H": dict(w=14, d=14, floors=[(9, "plaster"), (8, "plaster_yellow")], shop=("leaf", "sq_cream"), door_x=-4, door="roof_teal",
              roof=("gable", "roof_teal_dark", "plaster_yellow", 8, 1.4), sign="flower_pink", extra=_herbs, boxes=True),
    "I": dict(w=14, d=15, floors=[(9, "plaster_peach"), (9, "plaster_peach")], shop=("flower_blue", "sq_cream"), door_x=4, door="roof_slate",
              roof=("side", "roof_slate", "plaster_peach", 8, 1.4), chimney=(-4, 2), sign="banner", shut="roof_slate"),
    "J": dict(w=16, d=18, floors=[(8, "plank"), (5, "plank")], door_x=-100, no_door=True, extra=_stable_doors,
              roof=("side", "hay_dark", "plank", 7, 2.0), shut="plank_dark"),
    "K": dict(w=16, d=18, floors=[(12, "stone_light"), (9, "stone_light")], door="plank_dark", door_w=5.4, door_h=9, extra=_hoist,
              roof=("gable", "roof_slate", "stone_light", 6, 1.2), shut="timber"),
    "L": dict(w=16, d=18, floors=[(10, "stone"), (7, "plaster_yellow")], frame=True, extra=_banners, door="plank_dark", door_w=5.2,
              roof=("side", "roof_tile", "plaster_yellow", 7, 1.8), chimney=(5, 3), shut="timber"),
    "M": dict(w=14, d=14, floors=[(8.5, "sq_cream")], door="roof_plum", door_h=7,
              roof=("gable", "hay", "sq_cream", 9, 2.2), chimney=(-3, 2), boxes=True, shut="roof_plum"),
    "N": dict(w=15, d=16, floors=[(9, "plaster_peach"), (8, "plaster_peach")], shop=("awning_gold", "awning_red"), door_x=5, door="timber",
              roof=("side", "roof_tile", "plaster_peach", 7, 1.6), chimney=(-5, -2), sign="apple"),
    "O": dict(w=15, d=16, floors=[(10, "stone"), (9, "stone_light")], door="roof_teal", door_w=4.6, extra=_balcony, shut="roof_teal",
              roof=("gable", "roof_slate", "stone_light", 8, 1.4), chimney=(4, 3), boxes=True),
    "P": dict(w=10, d=12, floors=[(8, "plaster_yellow"), (8, "plaster_yellow"), (8, "plaster_yellow"), (7, "plaster_yellow")],
              roof=("gable", "roof_plum", "plaster_yellow", 11, 1.2), door_w=4, shut="roof_plum", extra=_turret_lantern, boxes=True),
}


def _make(spec):
    return lambda rng: build(rng, spec)


BUILDERS = {"Hub_House_" + k: (_make(v), 2500) for k, v in SPECS.items()}


def _spec_info(spec):
    h = sum(f[0] for f in spec["floors"])
    rise, over = spec["roof"][3], spec["roof"][4]
    jet = spec.get("jetty", 0)
    foot = (spec["w"] + jet + 2, spec["d"] + jet + 1)  # row footprint: body + jetty + half the eave overhang
    chim = (*spec["chimney"], h + rise + 4) if spec.get("chimney") else None
    return foot, chim, h


# name -> ((footprint w, d), chimney (x, y, z) or None, wall height); A, B, C are the older hand-built houses.
INFO = {"Hub_House_A": ((20, 20), (6, 5, 31.4), 19), "Hub_House_B": ((26, 18), (-10, 0, 17.6), 9),
        "Hub_House_C": ((24, 18), (8, 2, 29), 19)}
INFO.update({"Hub_House_" + k: _spec_info(v) for k, v in SPECS.items()})
