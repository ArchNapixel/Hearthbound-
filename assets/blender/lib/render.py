"""Preview renders for the review step: Workbench with palette colours, studio light and shadows.
No baked lighting: in Roblox ZoneLightingController owns the mood. Output: assets/out/png/."""
import math
import os

import bpy
from mathutils import Vector

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "out", "png"))


def setup():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light, sh.color_type = "STUDIO", "TEXTURE"
    sh.show_shadows, sh.shadow_intensity = True, 0.45
    sh.show_cavity = True
    sh.use_world_space_lighting = True  # sun-like: lit from above, not from the camera
    sc.display.light_direction = (0.45, -0.35, 0.82)
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.exposure = 0.45  # roughly Roblox daylight brightness
    if sc.world is None:
        sc.world = bpy.data.worlds.new("HB_World")
    sc.world.color = (0.48, 0.66, 0.86)


def shot(name, eye, target, ortho=None, lens=26):
    cam = bpy.data.objects.get("HB_Cam")
    if cam is None:
        cam = bpy.data.objects.new("HB_Cam", bpy.data.cameras.new("HB_Cam"))
        bpy.context.scene.collection.objects.link(cam)
    cam.data.clip_start, cam.data.clip_end = 0.5, 8000
    cam.data.type = "ORTHO" if ortho else "PERSP"
    if ortho:
        cam.data.ortho_scale = ortho
    cam.data.lens = lens
    cam.location = eye
    cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    sc = bpy.context.scene
    sc.camera = cam
    os.makedirs(OUT, exist_ok=True)
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
    return sc.render.filepath


def ground_shot(V, name, eye_xy, look, eye_h=12, look_h=3, lens=26):
    """A 3/4 view from roughly where a player's camera sits. look = (x, y) or (x, y, height above ground)."""
    ex, ey = eye_xy
    lx, ly = look[0], look[1]
    lh = look[2] if len(look) > 2 else look_h
    return shot(name, (ex, ey, V.height(ex, ey) + eye_h), (lx, ly, V.height(lx, ly) + lh), lens=lens)


def top(V, name, x0, y0, x1, y1, light="STUDIO"):
    """light="FLAT" shows the true palette colours (no shading)."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    bpy.context.scene.render.resolution_x = bpy.context.scene.render.resolution_y = 1400
    sh = bpy.context.scene.display.shading
    sh.light = light
    try:
        return shot(name, (cx, cy, 900), (cx, cy, 0), ortho=max(x1 - x0, y1 - y0))
    finally:
        sh.light = "STUDIO"
        bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = 1280, 720


def zone(V, zid):
    """Top-down + three ground-level views aimed at each zone's signature spots."""
    cx, cy, hx, hy = V.zones[zid]
    paths = [top(V, zid + "_top", cx - hx - 40, cy - hy - 40, cx + hx + 40, cy + hy + 40)]
    bx, by = V.bridge
    (ax, ay), ar = V.arena
    (lx, ly), lr = V.lake
    views = {
        "MeadowEdge": [((V.arrival[0] + 6, V.arrival[1] + 8), (cx, cy + 60)),
                       ((V.gate[0] + 25, V.gate[1] + 95), (V.gate[0], V.gate[1], 16)),
                       ((cx + hx * 0.55, cy - hy * 0.2), (cx + hx + 110, cy + hy * 0.1))],
        "Riverbend": [((bx - 60, by - 45), (bx, by)),
                      ((V.river["x"] + 45, V.river["y0"] + 40), (V.river["x"], by)),
                      ((V.docks[0][0] - 35, V.docks[0][1] - 25), V.docks[0])],
        "Whisperwood": [((V.fork[0] - 70, V.fork[1] + 45), (cx, cy)),
                        ((V.shrine[0] + 28, V.shrine[1] - 22), V.shrine),
                        ((V.ring_clearing[0] + 26, V.ring_clearing[1] - 26), V.ring_clearing)],
        "OldGrove": [((0, cy - hy + 30), (0, cy + 60)),
                     ((ax + ar + 45, ay - ar - 30), (ax, ay)),
                     ((lx - lr - 40, ly - lr - 30), (lx, ly))],
    }[zid]
    for i, (eye, look) in enumerate(views, 1):
        paths.append(ground_shot(V, "%s_view%d" % (zid, i), eye, look))
    return paths


def sheet(V, names, make_instance):
    """Contact sheet of every asset, far east of the map so nothing else is in frame."""
    x0, y, col, x = 6000, 0, 0, 6000
    for n in names:
        make_instance(n, x, y)
        col += 1
        x += 45
        if col == 8:
            col, x, y = 0, x0, y - 60
    return shot("assets_sheet", (x0 + 160, y - 140, 190), (x0 + 160, y / 2 - 10, 0), lens=30)
