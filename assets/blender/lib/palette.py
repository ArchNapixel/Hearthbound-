"""The one shared palette texture. Every mesh UV-maps each face to the centre of one palette cell.

Colours are sRGB 0..255. Entries named glow_* are emissive: geometry in those colours is exported as
a separate "<name>_Glow" mesh so Roblox can set it to Neon (ZoneLightingController owns the light)."""
import os

import bpy

CELLS = 16  # 16 x 16 grid
CELL_PX = 16  # 256 x 256 texture; 16 px cells keep mip levels from bleeding
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "out", "palette.png")

# Ground ramps run dark -> light; scatter and ground pick shades by index.
RAMPS = {
    "meadow": [(100, 142, 56), (122, 162, 62), (144, 180, 70), (168, 196, 82), (192, 210, 102)],
    "whisper": [(42, 72, 44), (52, 86, 50), (62, 100, 56), (74, 114, 62), (88, 128, 70)],
    "river": [(82, 142, 76), (100, 158, 84), (118, 174, 94), (138, 188, 104), (160, 200, 118)],
    "grove": [(40, 54, 50), (48, 64, 56), (58, 76, 62), (70, 88, 68), (84, 100, 76)],
    "wilds": [(74, 108, 54), (88, 122, 58), (104, 136, 64), (120, 150, 70), (138, 162, 80)],
    "sand": [(150, 132, 96), (176, 156, 112), (198, 178, 132)],
    "pebble": [(108, 104, 98), (138, 134, 122)],
    "wet": [(46, 46, 44), (62, 60, 54), (80, 76, 66)],
    "mud": [(30, 28, 30), (44, 38, 38)],
    "cliff": [(84, 80, 78), (108, 102, 96), (134, 126, 116)],
    "dirt": [(118, 88, 60), (140, 106, 70), (164, 126, 84)],
    "arena": [(62, 54, 50), (78, 66, 58), (94, 80, 68)],
}

SOLIDS = {
    "river_water": (64, 150, 176), "lake_water": (24, 34, 46),
    "bark": (98, 70, 48), "bark_dark": (66, 48, 36), "bark_ancient": (70, 60, 58), "bark_pale": (150, 140, 124),
    "plank": (150, 112, 72), "plank_dark": (108, 78, 52), "wood_light": (186, 146, 96),
    "leaf_bright": (128, 184, 74), "leaf": (98, 156, 62), "leaf_dark": (66, 120, 52),
    "forest": (50, 98, 56), "forest_dark": (34, 74, 46), "forest_light": (70, 120, 64),
    "pine": (44, 94, 64), "pine_dark": (30, 70, 52),
    "willow": (134, 176, 98), "willow_dark": (100, 146, 80),
    "ancient": (56, 86, 74), "ancient_dark": (38, 62, 56), "ancient_light": (78, 108, 86),
    "moss": (96, 134, 62), "moss_dark": (62, 96, 50), "moss_grove": (52, 82, 64),
    "stone": (150, 146, 138), "stone_dark": (108, 104, 100), "stone_light": (186, 180, 168),
    "stone_grove": (92, 98, 104), "stone_grove_dark": (62, 66, 74), "stone_wet": (58, 62, 64),
    "flower_yellow": (248, 212, 72), "flower_white": (246, 242, 228), "flower_pink": (236, 150, 170),
    "apple": (208, 58, 48), "hay": (224, 188, 98), "hay_dark": (184, 148, 70),
    "cap_red": (198, 84, 62), "cap_brown": (150, 104, 70), "stem": (234, 222, 198),
    "cloth": (190, 174, 142), "rope": (170, 140, 96), "bone": (228, 218, 192), "claw": (34, 28, 28),
    "roof": (160, 72, 56), "lily": (84, 150, 72), "reed": (146, 156, 76), "cattail": (112, 74, 48),
    "fern": (74, 136, 58), "grass": (112, 164, 62), "grass_dark": (80, 128, 50), "grass_grove": (60, 88, 68),
    "metal": (70, 70, 78), "honey": (230, 172, 52), "vine": (66, 124, 56), "ash": (64, 58, 56),
    "sign_board": (176, 132, 84), "white": (240, 240, 236),
}

GLOWS = {
    "glow_mushroom_blue": (110, 196, 255), "glow_mushroom_purple": (192, 132, 255),
    "glow_rune": (130, 255, 212), "glow_lantern": (255, 172, 72),
    "glow_portal": (140, 224, 255), "glow_fire": (255, 140, 52),
}

NAMES = [f"{r}_{i}" for r, shades in RAMPS.items() for i in range(len(shades))] + list(SOLIDS) + list(GLOWS)
assert len(NAMES) <= CELLS * CELLS, len(NAMES)
INDEX = {n: i for i, n in enumerate(NAMES)}
RGB = {**{f"{r}_{i}": c for r, s in RAMPS.items() for i, c in enumerate(s)}, **SOLIDS, **GLOWS}


def idx(name):
    return INDEX[name]


def is_glow(i):
    return NAMES[i].startswith("glow_")


def uv(i):
    """UV at the centre of palette cell i (row 0 at the top of the image)."""
    cx, cy = i % CELLS, i // CELLS
    return ((cx + 0.5) / CELLS, 1 - (cy + 0.5) / CELLS)


def ramp(name, t):
    """Palette index of ramp `name` at t in 0..1 (dark -> light)."""
    n = len(RAMPS[name])
    return INDEX[f"{name}_{min(n - 1, max(0, int(t * n)))}"]


def image():
    """The palette image (created once per session, also saved to assets/out/palette.png)."""
    img = bpy.data.images.get("HB_Palette")
    size = CELLS * CELL_PX
    if img is None:
        img = bpy.data.images.new("HB_Palette", size, size, alpha=False)
    px = [0.0] * (size * size * 4)
    for i, n in enumerate(NAMES):
        r, g, b = (c / 255 for c in RGB[n])  # byte image: pixels are stored sRGB, as Roblox reads them
        cx, cy = i % CELLS, CELLS - 1 - i // CELLS  # Blender images start at the bottom row
        for y in range(cy * CELL_PX, (cy + 1) * CELL_PX):
            row = (y * size + cx * CELL_PX) * 4
            px[row:row + CELL_PX * 4] = [r, g, b, 1.0] * CELL_PX
    img.pixels.foreach_set(px)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.filepath_raw = os.path.abspath(OUT)
    img.file_format = "PNG"
    img.save()
    return img


def material():
    m = bpy.data.materials.get("HB_Palette")
    if m is None:
        m = bpy.data.materials.new("HB_Palette")
        m.use_nodes = True
        nt = m.node_tree
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.interpolation = "Closest"
        bsdf = nt.nodes.get("Principled BSDF")
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.9
    next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE").image = image()  # refresh: palette may have changed
    return m
