"""Builds Thornwood Vale (or one zone of it) into the given collection:
ground tiles + border skirt, river/lake water, landmark and scatter instances.
Props and landmarks are modelled once into an asset library (a child collection excluded from the
view layer) and placed as collection instances, the same way Roblox will clone them."""
import bpy

from vale import ground, lake, landmarks, river, roads, scatter
from vale.terrain import BLEND, Vale

LIB = "HB_AssetLib"


def _layer(lc, coll):
    if lc.collection == coll:
        return lc
    for ch in lc.children:
        found = _layer(ch, coll)
        if found:
            return found
    return None


def library(coll):
    lib = bpy.data.collections.new(LIB)
    coll.children.link(lib)
    lc = _layer(bpy.context.view_layer.layer_collection, lib)
    if lc:
        lc.exclude = True
    return lib


def instance(coll, lib_coll, name, x, y, z, rot, scale):
    o = bpy.data.objects.new(name, None)
    o.instance_type = "COLLECTION"
    o.instance_collection = lib_coll
    o.location = (x, y, z)
    o.rotation_euler = (0, 0, rot)
    o.scale = (scale, scale, scale)
    o.empty_display_size = 1
    coll.objects.link(o)
    return o


def marker(coll, name, x, y, z):
    o = bpy.data.objects.new(name, None)
    o.empty_display_type = "SPHERE" if "mist" in name else "PLAIN_AXES"
    o.empty_display_size = 8 if "mist" in name else 1.5
    o.location = (x, y, z)
    coll.objects.link(o)


def build(coll, data, zone=None, make_asset=None):
    """make_asset(name, lib) -> collection is supplied by build.py (it knows the prop modules).
    Returns what the exporter needs."""
    V = Vale(data)
    roads.setup(V)
    region = None
    if zone:
        cx, cy, hx, hy = V.zones[zone]
        m = BLEND + 200  # include the neighbours' edges so previews show the transitions
        region = (cx - hx - m, cy - hy - m, cx + hx + m, cy + hy + m)
    inside = (lambda x, y: True) if region is None else \
        (lambda x, y: region[0] <= x <= region[2] and region[1] <= y <= region[3])  # noqa: E731

    out = {"V": V, "tiles": [], "borders": [], "water": [], "landmarks": [], "scatter": [], "lib": {}}
    for name, g in ground.tiles(V, region):
        out["tiles"] += g.objects(coll, name, split_colors=True)
    for name, g in ground.borders(V):  # always: zone previews need the valley walls too
        out["borders"] += g.objects(coll, name, split_colors=True)
    if inside(V.river["x"], (V.river["y0"] + V.river["y1"]) / 2):
        out["water"] += river.water(V).objects(coll, "Vale_RiverWater", split_colors=True)
    if inside(*V.lake[0]):
        out["water"] += lake.water(V).objects(coll, "Vale_LakeWater", split_colors=True)

    lib = library(coll)
    got = out["lib"]

    def asset(name):
        if name not in got:
            got[name] = make_asset(name, lib, V)
        return got[name]

    for name, x, y, rot in landmarks.placements(V):
        if inside(x, y):
            instance(coll, asset(name), name, x, y, 0.0, rot, 1.0)
            out["landmarks"].append((name, x, y, 0.0, rot))
    for a, x, y, z, rot, s in scatter.place(V):
        if not inside(x, y):
            continue
        out["scatter"].append((a, x, y, z, rot, s))
        if a.startswith("marker_"):
            marker(coll, a, x, y, z)
        else:
            instance(coll, asset(a), a, x, y, z, rot, s)
    return out


def summary(out):
    n = len(out["scatter"])
    return "%d tiles, %d landmarks, %d scatter" % (len(out["tiles"]), len(out["landmarks"]), n)

