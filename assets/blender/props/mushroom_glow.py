"""Glowing mushrooms (Whisperwood accent: soft blue / purple caps -> Neon in Roblox)."""
from geo import Geo, M, cyl


def build(rng):
    g = Geo()
    for x, y, h, r in ((0, 0, 2.2, 0.9), (1.0, 0.6, 1.4, 0.6), (-0.7, 0.8, 1.1, 0.5), (0.5, -0.9, 1.7, 0.65), (-0.9, -0.5, 0.9, 0.45)):
        g.add(cyl(6, r * 0.25, r * 0.18, h), "stem", M((x, y, 0)))
        glow = rng.choice(["glow_mushroom_blue", "glow_mushroom_purple"])
        g.add(cyl(8, r, r * 0.45, r * 0.45), glow, M((x, y, h - 0.1)))
        g.add(cyl(8, r * 0.45, 0, r * 0.3), glow, M((x, y, h - 0.1 + r * 0.45)))
    return g
