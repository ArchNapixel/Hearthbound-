"""Loads data/vale_layout.json (written by tools/export_layout.luau). Never edit the layout here.

Blender works in Vale-local space: Roblox world (x, y, z) -> Blender (x - ox, -(z - oz), y).
So Blender +Y = north (Roblox -Z), and the Vale origin sits at Blender (0, 0, 0)."""
import json
import os

PATH = os.path.join(os.path.dirname(__file__), "..", "data", "vale_layout.json")
HUB_PATH = os.path.join(os.path.dirname(__file__), "..", "data", "hub_layout.json")


def load():
    with open(PATH, encoding="utf-8") as f:
        data = json.load(f)
    data["zones_by_id"] = {z["id"]: z for z in data["zones"]}
    return data


def load_hub():
    with open(HUB_PATH, encoding="utf-8") as f:
        return json.load(f)


def to_bl(layout, p):
    """Roblox world [x, y, z] -> Blender local (x, y, z)."""
    ox, oy, oz = layout["vale"]["origin"]
    return (p[0] - ox, -(p[2] - oz), p[1] - oy)


def rgb(c):
    """[r, g, b] sRGB 0..255 (as in Roblox) -> Blender linear RGBA."""
    lin = lambda s: s / 12.92 if s <= 0.04045 else ((s + 0.055) / 1.055) ** 2.4  # noqa: E731
    return (lin(c[0] / 255), lin(c[1] / 255), lin(c[2] / 255), 1.0)
