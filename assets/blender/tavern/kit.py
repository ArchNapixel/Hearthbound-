"""Player tavern modular kit (TAVERN_DESIGN.md section 3): one mesh per piece, glow faces -> <name>_Glow.

Piece-local frame = the piece's anchor in Data/TavernLayout.luau: x along the wall, outside is -y, z up
from the storey base. Wall pieces sit centred on their grid edge (y = 0), floors on the tile centre with
their top at z = 0, roof pieces on the eave line (z = 0 at Roblox y 33).
The art sits exactly on the greybox colliders in TavernBuilder (art never collides); trim may stand
proud of them by a little. Placed unscaled: Roblox local (x, y, z) = Blender (-x, z, y) after import.

Shell (walls, corners, inner walls, floors, roof) and features (hearth, chimney, stairs, rope, porch,
dormer, yard gate). YardGate is placed by PlotService, not the layout."""
import math

from geo import Geo, M, box, mixed, prism
from hub.landmarks import _flowerbox, ccw, lantern, timber_frame, wall, window

H = 16  # storey height
PLINTH = 3  # stone base of the ground walls
ROOF_RISE, ROOF_RUN = 25, 36
F = M((0, 0.25, 0))  # 1.5-thick wall frame -> the hub helpers' frame (outside face at y = -1)
UP = M((0, -1, 0))  # upper walls are jettied 1 stud out


def ground_color(z):
    return "stone" if z < PLINTH else "plaster"


def _ground(g, rng, openings=()):
    wall(g, 6, H, list(openings), ground_color, M(), thick=1.5, bands=(PLINTH,))
    g.add(box(6, 1.9, 0.5), "stone_dark", M((0, 0, PLINTH - 0.5)))  # plinth cap
    return F


def ground_wall(rng):
    g = Geo()
    f = _ground(g, rng)
    timber_frame(g, 6, PLINTH, H, f, [-2.6, 2.6], [(-2.2, 2.2)])
    return g


def ground_window(rng):
    g = Geo()
    f = _ground(g, rng, [(0, 3.4, 6, 12)])
    timber_frame(g, 6, PLINTH, H, f, [-2.6, 2.6])
    window(g, 0, 3.4, 6, 12, f, None, "timber_dark", pane_y=-0.25)
    g.add(box(0.3, 0.5, 6), "timber_dark", f @ M((0, -0.4, 6)))  # mullion
    _flowerbox(g, rng, f, 0, 4.6, 4)
    return g


def ground_door(rng):
    """12 x 16 front entrance; the doorway is the whole width, 13 high, under an arched timber frame."""
    g = Geo()
    wall(g, 12, H, [(0, 12, 0, 13)], ground_color, M(), thick=1.5)
    for s in (-1, 1):
        g.add(box(0.9, 2.0, 13), "timber_dark", M((s * 5.55, 0, 0)))  # door posts, inside the opening
        for k in range(4):  # arch: four short beams rising from the posts to the crown
            a0, a1 = k / 4 * math.pi / 2, (k + 1) / 4 * math.pi / 2
            x0, z0 = s * 5.1 * math.cos(a0), 11 + 2 * math.sin(a0)
            x1, z1 = s * 5.1 * math.cos(a1), 11 + 2 * math.sin(a1)
            L = math.hypot(x1 - x0, z1 - z0)
            ang = math.atan2(z1 - z0, x1 - x0)
            g.add(box(L + 0.3, 2.0, 0.8), "timber_dark", M(((x0 + x1) / 2, 0, (z0 + z1) / 2), (0, -ang, 0)) @ M((0, 0, -0.4)))
        lantern(g, s * 4.2, -1.6, 13.6, 0.9)
    g.add(box(12.4, 2.0, 0.8), "timber_dark", M((0, 0, 13)))  # lintel
    g.add(box(12, 3, 0.3), "stone_light", M((0, -1.6, 0)))  # threshold stone
    timber_frame(g, 12, 13.8, H, F, [-5.6, 5.6])
    return g


def back_door(rng):
    """Plank door (a closed visual) in a 4 x 9 doorway that stays walkable."""
    g = Geo()
    f = _ground(g, rng, [(0, 4, 0, 9)])
    timber_frame(g, 6, PLINTH, H, f, [-2.6, 2.6])
    for k in range(4):
        g.add(box(0.95, 0.3, 8.8), "plank_dark" if k % 2 else "plank", M((-1.5 + k, -0.6, 0)))
    for z in (2, 7):
        g.add(box(3.6, 0.2, 0.4), "metal", M((0, -0.85, z)))  # hinges
    g.add(box(4.6, 0.6, 0.6), "timber_dark", f @ M((0, -0.4, 9)))  # lintel
    g.add(box(0.4, 0.3, 0.4), "metal", M((1.3, -0.95, 4.4)))  # latch
    return g


def _upper(g, openings=()):
    wall(g, 6, H, list(openings), lambda z: "plaster", UP, thick=1.5)
    g.add(box(6, 2.6, 0.8), "timber_dark", M((0, -0.6, 0)))  # jetty beam over the ground wall
    return UP @ F


def upper_wall(rng):
    g = Geo()
    f = _upper(g)
    timber_frame(g, 6, 0.8, H, f, [-2.6, 0, 2.6], [(-2.4, -0.2), (2.4, 0.2)])
    timber_frame(g, 6, 0.8, 8.4, f @ M((0, 0.05, 0)), [], [(-0.2, -2.4), (0.2, 2.4)])  # lower braces cross the upper ones
    return g


def upper_window(rng):
    g = Geo()
    f = _upper(g, [(0, 3, 5, 11)])
    timber_frame(g, 6, 0.8, H, f, [-2.6, 2.6])
    window(g, 0, 3, 5, 11, f, "roof_teal", "timber_dark", pane_y=-0.25)
    return g


def corner(rng):
    g = Geo()
    g.add(box(2.4, 2.4, PLINTH), mixed(rng, ["stone", "stone_dark"]))
    g.add(box(2, 2, 2 * H - PLINTH), "timber_dark", M((0, 0, PLINTH)))
    return g


def _inner(g, openings=()):
    wall(g, 6, H, list(openings), lambda z: "plaster", M(), thick=1.0)
    for s in (-1, 1):  # both faces: base rail, top rail, half-posts at the edges (a full post with the neighbour)
        g.add(box(6, 0.3, 1), "timber", M((0, s * 0.6, 0)))
        g.add(box(6, 0.3, 0.8), "timber", M((0, s * 0.6, H - 0.8)))
        for x in (-2.75, 2.75):
            g.add(box(0.5, 0.3, H), "timber", M((x, s * 0.6, 0)))


def inner_wall(rng):
    g = Geo()
    _inner(g)
    return g


def inner_doorway(rng):
    g = Geo()
    _inner(g, [(0, 5, 0, 10)])
    g.add(box(5.6, 1.4, 0.8), "timber_dark", M((0, 0, 10)))
    return g


def hatch(rng):
    """Serving hatch, opening 4..10 above the floor; six in a row make one long hatch over the Pass."""
    g = Geo()
    _inner(g, [(0, 6, 4, 10)])
    g.add(box(6, 1.4, 0.8), "timber_dark", M((0, 0, 10)))  # header
    return g


def _planks(g, rng, cols):
    for k in range(6):
        g.add(box(12, 1.96, 1), rng.choice(cols), M((0, -5 + k * 2, -1)))


def floor_plank(rng):
    g = Geo()
    _planks(g, rng, ["plank", "plank", "wood_light"])
    return g


def floor_upper(rng):
    """Upper floor; its underside is the ground floor's ceiling, with two beams."""
    g = Geo()
    _planks(g, rng, ["plank", "plank_dark"])
    for y in (-3, 3):
        g.add(box(12, 1.2, 1.2), "timber_dark", M((0, y, -2.2)))
    return g


def roof_slope(rng):
    """12-wide strip of teal slate from the eave (y = 0, z = 0) to the ridge (y = 36, z = 25)."""
    g = Geo()
    a = math.atan2(ROOF_RISE, ROOF_RUN)
    L = math.hypot(ROOF_RISE, ROOF_RUN)
    tilt = M((0, 0, 0), (a, 0, 0))
    g.add(box(12, L + 1.5, 1), "roof_teal_dark", tilt @ M((0, (L - 1.5) / 2, 0)))  # 1.5 overhang past the eave
    for k in range(10):  # slate courses; one colour, or a repeated mesh would stripe the whole roof
        y = -1.5 + k * (L + 1.5) / 10
        g.add(box(12, 4.6, 0.35), "roof_teal", tilt @ M((0, y + 2.3, 1), (-0.05, 0, 0)))
    return g


def roof_gable(rng):
    """72-wide half-timbered gable triangle under the roof, with a small lit window."""
    g = Geo()
    g.add(prism(ccw([(-36, 0), (36, 0), (0, ROOF_RISE)]), -0.75, 0.75), "plaster")
    g.add(box(72, 2, 0.8), "timber_dark", M((0, 0, 0)))  # tie beam
    for x in (-24, -12, 0, 12, 24):
        h = ROOF_RISE * (1 - abs(x) / 36) - 0.4
        g.add(box(0.8, 1.9, h), "timber_dark", M((x, 0, 0.8)))
    L = math.hypot(36, ROOF_RISE)
    ang = math.atan2(ROOF_RISE, 36)
    for s in (-1, 1):  # barge boards along the roof line
        g.add(box(L + 1, 2.2, 1), "timber_dark", M((s * 18, 0, ROOF_RISE / 2), (0, s * ang, 0)) @ M((0, 0, -0.2)))
        g.add(box(0.6, 1.8, 10), "timber_dark", M((s * 6, 0, 0.8), (0, s * 0.6, 0)))  # braces under the king post
    g.add(box(3, 0.3, 3), "glow_window", M((0, -0.8, 12)))
    g.add(box(4, 0.6, 4), "timber_dark", M((0, -0.6, 11.5)))
    return g


def roof_ridge(rng):
    g = Geo()
    g.add(box(12, 2, 2), "roof_teal_dark", M((0, 0, 24.4), (math.pi / 4, 0, 0)) @ M((0, 0, -1)))
    return g


# --- step 3: features ---------------------------------------------------------------------------
# Note the mirror: Blender +x is Roblox local -x. Pieces with an inside (hearth, stairs) face +y here.

def hearth(rng):
    """14 x 16 x 5 stone fireplace against the wall (back at y 0.75), firebox and mantel facing the room (+y)."""
    g = Geo()
    st = mixed(rng, ["stone", "stone", "stone_light", "stone_dark"])
    y0, y1 = 0.75, 5.75
    g.add(box(14, 1.25, 9), st, M((0, y0 + 0.625, 0)))  # back
    for s in (-1, 1):
        g.add(box(4, y1 - y0 - 1.25, 9), st, M((s * 5, (y0 + 1.25 + y1) / 2, 0)))  # cheeks
    g.add(box(6, y1 - y0 - 1.25, 3.6), st, M((0, (y0 + 1.25 + y1) / 2, 5.4)))  # over the firebox
    g.add(box(15, 2, 0.9), "timber_dark", M((0, y1 - 0.6, 9)))  # mantel shelf
    g.add(box(10, 4, 7), st, M((0, y0 + 2, 9)))  # chimney breast up to the ceiling
    g.add(box(16, 2.4, 0.4), "stone_dark", M((0, y1 + 0.8, 0)))  # hearthstone
    g.add(box(6, 4, 0.5), "ash", M((0, 3.6, 0)))
    for a in (-0.5, 0.5):  # logs
        g.add(box(3.6, 0.7, 0.7), "bark", M((0, 3.8, 0.5), (0, 0, a)))
    g.add(box(3, 1.2, 1.6), "glow_fire", M((0, 3.8, 0.8)))
    for x in (-5, 5):  # mugs on the mantel
        g.add(box(0.8, 0.8, 1), "metal", M((x, y1 - 0.6, 9.9)))
    return g


def chimney(rng):
    """Stone stack from the upper floor (z 16) through the roof to z 60; code adds the smoke."""
    g = Geo()
    st = mixed(rng, ["stone", "stone_light", "stone_dark"])
    for k in range(11):
        g.add(box(6, 6, 4), st, M((0, 3, 16 + k * 4)))
    g.add(box(7, 7, 0.8), "stone_dark", M((0, 3, 59.2)))  # cap
    g.add(box(1.6, 1.6, 1.4), "sq_terracotta", M((-1.2, 3, 60)))  # pots
    g.add(box(1.4, 1.4, 1), "sq_terracotta", M((1.2, 3, 60)))
    return g


def stairs(rng):
    """Straight timber stair, 6 wide, from y -12 (z 0) up to y 12 (z 16); rail on the room side (+x)."""
    g = Geo()
    for k in range(16):
        run = 1.5
        g.add(box(5.6, run, k + 1), "plank_dark", M((-0.2, -12 + run * (k + 0.5), 0)))
        g.add(box(5.6, run + 0.1, 0.25), "plank", M((-0.2, -12 + run * (k + 0.5) - 0.05, k + 0.85)))  # tread nosing
    a = math.atan2(16, 24)
    L = math.hypot(16, 24)
    g.add(box(0.5, L, 1.2), "timber_dark", M((2.9, 0, 7.4), (a, 0, 0)))  # stringer
    for k in range(5):  # rail posts
        y = -11 + k * 5.5
        z = (y + 12) * 16 / 24
        g.add(box(0.5, 0.5, 4.2), "timber_dark", M((2.9, y, z)))
    g.add(box(0.5, L + 1, 0.5), "timber", M((2.9, 0, 11.8), (a, 0, 0)))  # handrail
    return g


def stair_rope(rng):
    """Rope barrier on two brass-capped posts (the "Closed for renovation" sign is code-made)."""
    g = Geo()
    for s in (-1, 1):
        g.add(box(0.6, 0.6, 3.6), "timber_dark", M((s * 2.7, 0, 0)))
        g.add(box(0.9, 0.9, 0.4), "sq_gold", M((s * 2.7, 0, 3.6)))
    pts = [(-2.7, 3.2), (-1.3, 2.5), (0, 2.3), (1.3, 2.5), (2.7, 3.2)]
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, z1 - z0)
        g.add(box(L + 0.1, 0.25, 0.25), "awning_red", M(((x0 + x1) / 2, 0, (z0 + z1) / 2 - 0.125), (0, -math.atan2(z1 - z0, x1 - x0), 0)))
    return g


def porch(rng):
    """24 x 14 x 8 front porch: plank deck, two posts, teal awning off the wall, hanging tavern sign, lantern."""
    g = Geo()
    for k in range(6):  # deck
        g.add(box(24, 1.3, 0.4), "plank" if k % 2 else "wood_light", M((0, -0.7 - k * 1.33, -0.4)))
    for s in (-1, 1):
        g.add(box(1, 1, 13), "timber_dark", M((s * 11.5, -7.5, 0)))
        g.add(box(1.4, 1.4, 0.4), "stone", M((s * 11.5, -7.5, 0)))
    g.add(box(24.5, 1, 1), "timber_dark", M((0, -7.5, 12)))  # front beam
    a = math.atan2(1.5, 8)
    for k in range(6):  # striped awning, wall (z 14) down to the beam (z 12.5)
        g.add(box(4, 8.4, 0.3), "roof_teal" if k % 2 == 0 else "sq_cream", M((-10 + k * 4, -4, 13.2), (a, 0, 0)))  # high at the wall (+y)
    g.add(box(24.5, 0.3, 0.8), "roof_teal_dark", M((0, -8.3, 11.9)))  # valance
    # Sign bracket off the +x post (Roblox -x side), board with a gold tankard.
    g.add(box(3.6, 0.3, 0.3), "metal", M((13.2, -7.5, 11)))
    g.add(box(0.15, 0.15, 1), "metal", M((14.2, -7.5, 10)))
    g.add(box(2.8, 0.3, 2.2), "sign_board", M((14.2, -7.5, 7.8)))
    g.add(box(1, 0.4, 1.3), "sq_gold", M((14.0, -7.5, 8.3)))
    lantern(g, -8, -7.5, 9.5, 1.1)
    return g


def dormer(rng):
    """Roof dormer on the street slope (anchor = its centre on the roof line, z 0 = eave height)."""
    g = Geo()
    w, front, back = 7, -4, 4
    g.add(box(w, back - front, 7), "plaster", M((0, 0, 5.4)))  # body (lower back buried in the roof)
    g.add(box(w + 0.4, 0.6, 0.6), "timber_dark", M((0, front, 5.4)))
    for s in (-1, 1):
        g.add(box(0.6, 0.6, 6.6), "timber_dark", M((s * (w / 2 - 0.1), front, 5.4)))
    g.add(prism(ccw([(-w / 2 - 0.4, 12.4), (w / 2 + 0.4, 12.4), (0, 15)]), front, back), "plaster")
    for s in (-1, 1):
        poly = [(0, 15), (s * (w / 2 + 1), 12), (s * (w / 2 + 1), 12.6), (0, 15.6)]
        g.add(prism(ccw(poly), front - 0.8, back), "roof_teal")
    g.add(box(3, 0.3, 3.5), "glow_window", M((0, front - 0.1, 7.5)))
    g.add(box(4.2, 0.5, 0.5), "timber_dark", M((0, front - 0.3, 7.2)))  # sill
    g.add(box(4.2, 0.5, 0.5), "timber_dark", M((0, front - 0.3, 11)))
    g.add(box(0.3, 0.4, 3.5), "timber_dark", M((0, front - 0.3, 7.5)))  # mullion
    for s in (-1, 1):
        g.add(box(1.5, 0.3, 3.5), "roof_teal", M((s * 2.4, front - 0.4, 7.5)))  # shutters
    return g


def yard_gate(rng):
    """18 x 4 x 1 side-yard fence with a 4-wide open gateway under a little arch (no gate leaf: walkable)."""
    g = Geo()
    for x0, x1 in ((-9, -2), (2, 9)):
        for x in (x0, (x0 + x1) / 2, x1):
            g.add(box(0.6, 0.6, 3.2), "plank_dark", M((x, 0, 0)))
        for z in (0.8, 2.2):
            g.add(box(x1 - x0, 0.25, 0.4), "plank", M(((x0 + x1) / 2, 0.3, z)))
        for k in range(int(x1 - x0)):
            g.add(box(0.5, 0.15, 2.4), "plank", M((x0 + 0.5 + k, 0, 0.2)))
    for s in (-1, 1):
        g.add(box(0.8, 0.8, 4), "timber_dark", M((s * 2.2, 0, 0)))
    g.add(box(5.2, 0.8, 0.5), "timber_dark", M((0, 0, 3.5)))
    return g


# piece -> (builder, triangle budget). Names match Assets.Tavern / TavernLayout pieces.
WALL_TRIS = 500
BUILDERS = {
    "GroundWall": (ground_wall, WALL_TRIS),
    "GroundWindow": (ground_window, WALL_TRIS),
    "GroundDoor": (ground_door, 1000),
    "BackDoor": (back_door, WALL_TRIS),
    "UpperWall": (upper_wall, WALL_TRIS),
    "UpperWindow": (upper_window, WALL_TRIS),
    "Corner": (corner, WALL_TRIS),
    "InnerWall": (inner_wall, WALL_TRIS),
    "InnerDoorway": (inner_doorway, WALL_TRIS),
    "Hatch": (hatch, WALL_TRIS),
    "FloorPlank": (floor_plank, WALL_TRIS),
    "FloorUpper": (floor_upper, WALL_TRIS),
    "RoofSlope": (roof_slope, WALL_TRIS),
    "RoofGable": (roof_gable, WALL_TRIS),
    "RoofRidge": (roof_ridge, WALL_TRIS),
    "Dormer": (dormer, WALL_TRIS),
    "Hearth": (hearth, 2000),
    "Chimney": (chimney, 2000),
    "Stairs": (stairs, 2000),
    "StairRope": (stair_rope, WALL_TRIS),
    "Porch": (porch, 2000),
    "YardGate": (yard_gate, WALL_TRIS),
}

from tavern.interior import BUILDERS as INTERIOR  # noqa: E402  (furniture and decor, INTERIOR_DESIGN.md)

BUILDERS.update(INTERIOR)
