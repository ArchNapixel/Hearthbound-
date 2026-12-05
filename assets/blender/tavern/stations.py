"""Kitchen stations and tavern placeables (INTERIOR_DESIGN.md step 3): Stations.<Name> and Props.MenuBoard.

Unlike the kit, these are fitted by AssetLoader into the greybox box TavernBuilder makes (uniform scale,
centred), so each is authored at exactly that box size: x = width, y = depth, z = height from z 0, centred
on x/y. The front (where the cook / player stands) is -y. MenuBoard's front is -y too (TavernBuilder turns it
to face the room; the menu text is code-drawn on that face).

A station's heat plate (recoloured by KitchenService, food sits on it) is its own object "<Name>_Heat";
TavernBuilder renames it to "Glow". Faces in glow_* colours still become "<Name>_Glow" (Neon)."""
import math

from geo import Geo, M, box, cyl, mixed

TRIS = 2000


def _stove(g, rng, w, d, h):
    """Brick base with an iron top plate and a fire door at the front; returns the top height."""
    g.add(box(w, d, h - 0.4), mixed(rng, ["sq_terracotta", "roof_tile", "sq_terracotta"]))
    g.add(box(w, d, 0.4), "metal", M((0, 0, h - 0.4)))
    g.add(box(2.4, 0.15, 1.2), "ash", M((0, -d / 2, 0.4)))
    g.add(box(2.0, 0.1, 0.8), "glow_fire", M((0, -d / 2 - 0.05, 0.55)))
    return h


def pan(rng):
    """6 x 4 x 5 stove with a big frying pan; the pan's floor is the heat plate."""
    g = Geo()
    top = _stove(g, rng, 6, 5, 3.3)
    g.add(cyl(10, 2.2, 2.4, 0.5), "metal", M((0, 0, top)))
    g.add(box(0.6, 0.4, 0.3), "timber_dark", M((2.7, 0, top + 0.2)))  # handle stub
    return [("Pan", g), ("Pan_Heat", Geo().add(cyl(10, 2.0, 2.0, 0.1), "metal", M((0, 0, top + 0.12))))]


def pot(rng):
    """6 x 4 x 5 low stove with a stock pot; the broth surface is the heat plate."""
    g = Geo()
    top = _stove(g, rng, 6, 5, 2.0)
    g.add(cyl(10, 2.0, 2.2, 2.0), "metal", M((0, 0, top)))
    g.add(cyl(10, 2.3, 2.3, 0.2), "stone_dark", M((0, 0, top + 1.8)))  # rim
    for s in (-1, 1):
        g.add(box(0.5, 0.6, 0.3), "stone_dark", M((s * 2.35, 0, top + 1.4)))  # handles
    return [("Pot", g), ("Pot_Heat", Geo().add(cyl(10, 1.9, 1.9, 0.1), "metal", M((0, 0, top + 1.6))))]


def fryer(rng):
    """6 x 4 x 5 iron fryer cabinet with an oil well and two baskets hung on the back rail."""
    g = Geo()
    g.add(box(6, 5, 3.4), "metal")
    g.add(box(6, 5, 0.3), "stone_dark", M((0, 0, 3.4)))
    g.add(box(4.6, 3.2, 0.2), "ash", M((0, -0.3, 3.55)))  # well rim
    for x in (-1.3, 1.3):
        g.add(box(2, 0.15, 0.4), "metal", M((x, 1.6, 3.6)))
        g.add(box(0.2, 1.0, 0.2), "timber_dark", M((x, 1.9, 3.8)))
    g.add(box(4.6, 0.15, 1.4), "stone_dark", M((0, -2.55, 0.8)))  # front panel
    g.add(box(0.6, 0.1, 0.3), "glow_fire", M((-1.6, -2.65, 2.4)))  # pilot light
    return [("Fryer", g), ("Fryer_Heat", Geo().add(box(4.2, 2.8, 0.1), "metal", M((0, -0.3, 3.6))))]


def oven(rng):
    """6 x 7 x 5 brick dome oven on a stone base; the hearth floor at the mouth is the heat plate."""
    g = Geo()
    st = mixed(rng, ["stone", "stone_light"])
    g.add(box(6, 5, 2.6), st)
    br = mixed(rng, ["sq_terracotta", "roof_tile"])
    g.add(box(6, 5, 2.2), br, M((0, 0, 2.6)))
    for k, (w, d) in enumerate(((5.6, 4.6), (4.6, 3.8), (3.2, 2.6))):  # stepped dome
        g.add(box(w, d, 0.7), br, M((0, 0.2, 4.8 + k * 0.7)))
    g.add(box(1.2, 1.2, 0.5), "stone_dark", M((0, 0.8, 6.5)))  # flue
    g.add(box(3.6, 0.3, 1.8), "ash", M((0, -2.4, 2.75)))  # mouth
    g.add(box(4, 0.4, 0.4), "stone_dark", M((0, -2.45, 4.55)))  # arch lintel
    g.add(box(2.4, 0.2, 0.7), "glow_fire", M((0, -2.0, 2.8)))
    return [("Oven", g), ("Oven_Heat", Geo().add(box(3.4, 1.6, 0.1), "metal", M((0, -1.5, 2.6))))]


def smoker(rng):
    """6 x 7 x 5 timber smokehouse cabinet: firebox below, open rack chamber, roof and stack."""
    g = Geo()
    g.add(box(6, 5, 2), mixed(rng, ["stone", "stone_dark"]))  # firebox
    g.add(box(2.4, 0.1, 1), "glow_fire", M((0, -2.55, 0.4)))
    g.add(box(6, 5, 0.3), "plank_dark", M((0, 0, 2)))
    g.add(box(6, 0.4, 3.6), "plank_dark", M((0, 2.3, 2.3)))  # back
    for s in (-1, 1):
        g.add(box(0.4, 5, 3.6), "plank", M((s * 2.8, 0, 2.3)))
    g.add(box(6, 5, 0.4), "plank_dark", M((0, 0, 5.9)))
    g.add(box(4.6, 4, 0.4), "plank", M((0, 0, 6.3)))
    g.add(cyl(6, 0.4, 0.4, 0.7), "metal", M((1.6, 1.2, 6.3)))  # stack
    for z in (4.6, 5.3):
        g.add(box(5, 0.15, 0.15), "metal", M((0, 0, z)))  # hanging rails
        for x in (-1.6, 0, 1.6):
            g.add(cyl(5, 0.25, 0.3, 0.6), "cap_red", M((x, 0, z - 0.65)))  # sausages
    return [("Smoker", g), ("Smoker_Heat", Geo().add(box(4.6, 3.6, 0.1), "metal", M((0, -0.2, 2.9))))]


def pantry(rng):
    """6 x 6 x 6 open pantry cupboard: shelves of jars, a cheese wheel, sacks below."""
    g = Geo()
    g.add(box(6, 0.4, 6), "plank_dark", M((0, 2.8, 0)))
    for s in (-1, 1):
        g.add(box(0.4, 6, 6), "plank", M((s * 2.8, 0, 0)))
    g.add(box(6, 6, 0.4), "timber_dark", M((0, 0, 5.6)))
    for z in (2.2, 3.9):
        g.add(box(5.2, 5.4, 0.25), "plank", M((0, 0.1, z)))
    for k in range(4):
        g.add(cyl(6, 0.45, 0.4, 0.9), rng.choice(["sq_cream", "honey", "sq_terracotta"]), M((-1.8 + k * 1.2, 0.5, 2.45)))
    g.add(cyl(8, 1.0, 1.0, 0.7), "field_yellow", M((-1.2, 0, 4.15)))  # cheese wheel
    g.add(cyl(6, 0.4, 0.4, 1.0), "leaf_dark", M((1.0, 0.6, 4.15)))
    g.add(cyl(6, 0.4, 0.4, 0.8), "apple", M((2.0, 0.4, 4.15)))
    for x in (-1.3, 1.3):
        g.blob(rng, (x, 0.2, 1), 1.0, rng.choice(["cloth", "hay"]), (1, 1, 0.9), sub=1, lump=0.12)
    return g


def cutting_board(rng):
    """7 x 4 x 5 butcher block table with a board, cleaver, and chopped vegetables."""
    g = Geo()
    for x in (-3, 3):
        for y in (-2, 2):
            g.add(box(0.6, 0.6, 2.8), "plank_dark", M((x, y, 0)))
    g.add(box(6.4, 4.4, 0.25), "plank_dark", M((0, 0, 0.8)))  # lower shelf
    g.add(box(7, 5, 0.6), "wood_light", M((0, 0, 2.8)))
    g.add(box(3.6, 2.6, 0.2), "plank", M((-0.6, -0.4, 3.4)))  # board
    g.add(box(1.4, 0.7, 0.08), "metal", M((-0.2, -0.6, 3.6), (0, 0, 0.3)))  # cleaver
    g.add(box(0.9, 0.3, 0.2), "timber_dark", M((0.9, -0.3, 3.6), (0, 0, 0.3)))
    for k in range(3):
        g.blob(rng, (-1.8 + k * 0.45, 0.2, 3.75), 0.2, "flower_orange", sub=1)
    g.blob(rng, (2.4, -0.6, 3.75), 0.35, "stem", sub=1)
    g.blob(rng, (1.6, 0.6, 1.5), 0.6, "leaf_bright", sub=1)  # cabbage on the shelf
    g.add(cyl(6, 0.6, 0.7, 0.6), "plank_dark", M((-2.6, 1.6, 0.05)))  # bucket on the shelf
    return g


def pass_counter(rng):
    """30 x 4 x 4 serving counter in the hatch: panelled body, oak top, a bell and a ticket rail."""
    g = Geo()
    g.add(box(30, 3.6, 3.2), "plank_dark")
    for k in range(10):
        g.add(box(2.4, 0.15, 2.2), "plank", M((-13.5 + k * 3, -1.85, 0.5)))  # panels, both sides
        g.add(box(2.4, 0.15, 2.2), "plank", M((-13.5 + k * 3, 1.85, 0.5)))
    g.add(box(30, 4, 0.3), "wood_light", M((0, 0, 3.2)))
    g.add(cyl(8, 0.45, 0.2, 0.3), "sq_gold", M((-12, -1, 3.5)))  # service bell
    g.add(box(0.15, 0.15, 0.15), "sq_gold", M((-12, -1, 3.8)))
    for k in range(4):
        g.add(cyl(8, 0.9, 0.75, 0.08), "white", M((12.5, 0.6, 3.5 + k * 0.1)))  # plate stack
    return g


def scrying_table(rng):
    """8 x 4 x 8 round table on a carved pedestal, a rune-ringed top and a glowing crystal ball."""
    g = Geo()
    g.add(cyl(8, 2.2, 1.2, 0.6), "stone_grove", M((0, 0, 0)))
    g.add(cyl(8, 0.8, 0.9, 2.0), "stone_grove_dark", M((0, 0, 0.6)))
    g.add(cyl(12, 4, 4, 0.4), "roof_slate", M((0, 0, 2.6)))
    g.add(cyl(12, 3.4, 3.4, 0.05), "stone_grove", M((0, 0, 3.0)))
    for k in range(8):
        a = k / 8 * math.tau
        g.add(box(0.5, 0.15, 0.05), "glow_rune", M((math.cos(a) * 2.8, math.sin(a) * 2.8, 3.02), (0, 0, a + math.pi / 2)))
    g.add(cyl(6, 0.6, 0.4, 0.3), "sq_gold", M((0, 0, 3.0)))
    g.blob(rng, (0, 0, 3.55), 0.45, "glow_portal", sub=2, lump=0)  # ball (top reaches the 4-stud box)
    return g


def ledger(rng):
    """4 x 4 x 3 slanted lectern desk with the open ledger, a quill and an inkpot."""
    g = Geo()
    g.add(box(1.2, 1.2, 2.6), "plank_dark")
    g.add(box(3, 2.2, 0.3), "timber_dark", M((0, 0, 0)))
    tilt = M((0, 0, 2.9), (0.35, 0, 0))
    g.add(box(4, 3, 0.3), "plank", tilt @ M((0, 0, -0.15)))
    for s in (-1, 1):
        g.add(box(1.8, 2.4, 0.15), "sq_cream", tilt @ M((s * 0.95, 0, 0.15), (0, s * 0.06, 0)))  # pages
    g.add(box(0.15, 2.4, 0.2), "banner", tilt @ M((0, 0, 0.1)))  # spine / ribbon
    g.add(cyl(6, 0.25, 0.25, 0.4), "metal", tilt @ M((1.6, 1.2, 0.15)))  # inkpot
    g.add(box(0.1, 0.1, 1.0), "flower_white", tilt @ M((1.6, 1.2, 0.4), (0.4, 0, 0)))  # quill
    return g


def menu_board(rng):
    """10 x 8 x 1 standing chalk slate in a timber frame on two feet; the menu text is code-drawn."""
    g = Geo()
    g.add(box(9, 0.3, 6.4), "lake_water", M((0, -0.1, 1.2)))  # slate (darkest colour in the palette)
    g.add(box(10, 0.8, 0.5), "timber_dark", M((0, 0, 0.8)))
    g.add(box(10, 0.8, 0.5), "timber_dark", M((0, 0, 7.5)))
    for s in (-1, 1):
        g.add(box(0.5, 0.8, 7.2), "timber_dark", M((s * 4.75, 0, 0.8)))
        g.add(box(1.2, 1, 0.8), "timber_dark", M((s * 4.4, 0, 0)))  # feet
    g.add(box(3, 0.2, 0.6), "sq_gold", M((0, -0.45, 7.5)))  # name plate
    return g


BUILDERS = {
    "Pan": (pan, TRIS),
    "Pot": (pot, TRIS),
    "Oven": (oven, TRIS),
    "Fryer": (fryer, TRIS),
    "Smoker": (smoker, TRIS),
    "Pantry": (pantry, TRIS),
    "CuttingBoard": (cutting_board, TRIS),
    "Pass": (pass_counter, TRIS),
    "ScryingTable": (scrying_table, TRIS),
    "Ledger": (ledger, TRIS),
    "MenuBoard": (menu_board, TRIS),
}


def folder(name):
    """Export folder = the registry group and the ServerStorage.Art folder to import into."""
    return "Props" if name == "MenuBoard" else "Stations"


# Where TavernBuilder puts each (tavern-local Roblox x, z; Data/Stations.luau slots + TavernBuilder), for renders.
PLACES = [("Pantry", -34, 31, 0), ("CuttingBoard", -26, 31, 0), ("Pan", -14, 31, 0), ("Pot", -6, 31, 0), ("Pan", 2, 31, 0),
          ("Oven", 10, 31, 0), ("Fryer", 18, 31, 0), ("Smoker", 26, 31, 0), ("Pass", 0, 12, 0),
          ("ScryingTable", 26, -24, 0), ("Ledger", -32, -20, 0), ("MenuBoard", 13, -34, 180)]
