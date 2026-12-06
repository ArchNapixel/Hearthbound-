"""Builds Emberhollow into the given collection from hub_layout.json.

Ground, square, roads, plot lots and hills: hub/ground.py. Buildings, landmarks, stalls and lot edging:
hub/landmarks.py, modelled once into an asset library and placed as instances (as in the Vale). The
interaction anchors show as small blue cubes in the review renders.

Hub origin is (0, 0, 0): Roblox (x, y, z) -> Blender (x, -z, y), no offset."""
from geo import M, Geo, box
from hub import ground, landmarks, scatter
from hub.terrain import DIRS, xy
from vale import build_vale
from hub.terrain import Hub

def build(coll, data, make_asset):
    """make_asset(name, lib) -> collection comes from build.py. Returns what the exporter needs."""
    Hb = Hub(data)
    out = {"H": Hb, "tiles": [], "borders": [], "landmarks": []}
    for name, geo in ground.tiles(Hb):
        out["tiles"] += geo.objects(coll, name, split_colors=True)
    for name, geo in ground.borders(Hb):
        out["borders"] += geo.objects(coll, name, split_colors=True)
    lib = build_vale.library(coll)
    out["lib"] = {}
    for name, x, y, rot in landmarks.placements(Hb):
        if name not in out["lib"]:
            out["lib"][name] = make_asset(name, lib)
        build_vale.instance(coll, out["lib"][name], name, x, y, 0.0, rot, 1.0)
        out["landmarks"].append((name, x, y, 0.0, rot))
    out["scatter"] = scatter.place(Hb)
    for a, x, y, z, rot, sc in out["scatter"]:
        if a.startswith("marker_"):
            build_vale.marker(coll, a, x, y, z)
            continue
        if a not in out["lib"]:
            out["lib"][a] = make_asset(a, lib)
        build_vale.instance(coll, out["lib"][a], a, x, y, z, rot, sc)
    out["anchors"] = anchors(coll, data)
    return out


def summary(out):
    return "%d tile pieces, %d border pieces (%d triangles), %d landmarks, %d scatter" % (
        len(out["tiles"]), len(out["borders"]), sum(len(p.vertices) - 2 for o in out["tiles"] + out["borders"] for p in o.data.polygons),
        len(out["landmarks"]), len(out.get("scatter", [])))


# Step 4: hub-only props (one file each in props/) and the backdrop houses. Shown on the contact sheet.
PROPS = ["lamp_post", "bench", "barrel", "crate_stack", "sack_pile", "produce_cart", "planter", "well",
         "notice_board", "banner_pole", "bunting", "woodpile", "hedge", "fence_wood",
         "laundry_line", "hand_cart", "rain_barrel", "dovecote", "drying_rack", "hay_wagon", "ladder_wall", "low_wall_cat",
         "water_trough", "hitching_post", "street_brazier", "chicken_coop", "shop_signpost", "town_flagpole"]
HOUSES = ["Hub_House_" + k for k in "ABCDEFGHIJKLMNOP"]


def anchors(coll, data):
    """The interaction anchors (HubBuilder), as small blue cubes for the review renders. Not exported."""
    H = data["hub"]
    g = Geo()

    def anchor(x, y, z):
        g.add(box(2, 2, 2), "glow_portal", M((x, y, z - 1)))

    wx, wy = xy(H["waygate"]["center"])
    anchor(wx, wy - 8, 4)
    for b in H["buildings"]:
        cx, cy = xy(b["center"])
        fx, fy = DIRS[b["facing"]]
        d = b["size"][2]
        anchor(cx - fx * d / 4 + fx * 4, cy - fy * d / 4 + fy * 4, 4)
    ms = H["marketStalls"]
    mcx, mcy = xy(ms["center"])
    for off in ms["stalls"]:
        anchor(mcx + off[0], mcy - off[2] - 5, 5)
    anchor(mcx + ms["sellStall"][0], mcy - ms["sellStall"][2], 5)
    return g.objects(coll, "HubAnchors")


def bounds(H, margin=60):
    """Render box (Blender x0, y0, x1, y1): the map plus some of the hills."""
    return H.x0 - margin, H.y0 - margin, H.x1 + margin, H.y1 + margin
