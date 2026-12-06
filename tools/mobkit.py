"""Shared Blender helpers for mob modelling (rules: CLAUDE.md "Blender mob modelling rules", plan: docs/MOB_MODELLING_PLAN.md).

Units are studs, Blender Z up, model front = -Y (Blender's own front; imports as Roblox -Z = LookVector, which is how
FieldController faces monsters; see ArtPlacer.IMPORT_TURN for the measured importer turn), origin at the feet. Per-mob scripts live in tools/mobs/<mob>.py and run as
    blender --background --python tools/mobs/<mob>.py -- <round>
Every part is tagged with a material named after its role ("body", "eye", ...); apply_palette() maps roles to hex later.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
ROBLOX_TRI_LIMIT = 20000  # per MeshPart via the 3D importer (devforum/creator hub, checked 2026-12)
BUDGET = {"mob": (500, 15000), "mini": (500, 15000), "world": (500, 20000)}
PLAYER_H = 5.0


# ------------------------------------------------------------------------------------------------ scene

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _mat(role):
    m = bpy.data.materials.get(role) or bpy.data.materials.new(role)
    return m


def _obj(name, bm, role, smooth):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(_mat(role))
    for p in me.polygons:
        p.use_smooth = smooth
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ------------------------------------------------------------------------------------------------ primitives

def lathe(name, profile, seg=16, role="body", loc=(0, 0, 0), scale=(1, 1, 1), smooth=True):
    """Revolve a (radius, z) profile around Z. Endpoints with radius 0 become poles. One clean closed mesh."""
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        if r < 1e-6:
            rings.append([bm.verts.new((0, 0, z))])
        else:
            rings.append([bm.verts.new((r * math.cos(a), r * math.sin(a), z))
                          for a in (i / seg * math.tau for i in range(seg))])
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        for i in range(seg):
            j = (i + 1) % seg
            if len(a) == 1:
                bm.faces.new((a[0], b[j], b[i]))
            elif len(b) == 1:
                bm.faces.new((a[i], a[j], b[0]))
            else:
                bm.faces.new((a[i], a[j], b[j], b[i]))
    for ring in (rings[0], rings[-1]):  # cap open ends
        if len(ring) > 1:
            bm.faces.new(ring if ring is rings[-1] else list(reversed(ring)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(loc) @ Matrix.Diagonal((*scale, 1)), verts=bm.verts)
    return _obj(name, bm, role, smooth)


def ellipsoid(name, loc, radii, seg=12, rings=8, role="body", smooth=True):
    prof = [(math.sin(math.pi * i / rings), -math.cos(math.pi * i / rings)) for i in range(rings + 1)]
    prof[0] = (0, -1)
    prof[-1] = (0, 1)
    return lathe(name, prof, seg, role, loc, radii, smooth)


def cone(name, base, tip, r, seg=6, role="body", smooth=False):
    """Cone from a base centre to a tip point."""
    return limb(name, base, tip, r, 0, seg, role, smooth)


def limb(name, a, b, r0, r1, seg=8, role="body", smooth=True):
    """Tapered capped cylinder from point a to b (capsule-ish limbs, horns, spikes when r1 = 0)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    prof = [(0, 0), (r0, 0), (r1, d.length)] + ([(0, d.length)] if r1 > 0 else [])
    if r1 <= 0:
        prof[-1] = (0, d.length)
    ob = lathe(name, prof, seg, role, smooth=smooth)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    ob.data.transform(Matrix.Translation(a) @ rot)
    return ob


def place(ob, loc, facing):
    """Turn a part built at the origin so its +Y points along `facing` (Z stays as up as possible), then move it to loc.
    For eyes, spikes and other parts that sit on a curved surface."""
    q = Vector(facing).normalized().to_track_quat("Y", "Z")
    ob.data.transform(Matrix.Translation(loc) @ q.to_matrix().to_4x4())
    return ob


def box(name, loc, size, rot=(0, 0, 0), role="body"):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    from mathutils import Euler
    bmesh.ops.transform(bm, matrix=Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1)),
                        verts=bm.verts)
    return _obj(name, bm, role, False)


# ------------------------------------------------------------------------------------------------ assembly

def build(asset_id, parts, mirror=True, bevel=0, subsurf=0):
    """Join parts into one object named asset_id. mirror: keep +X half and add a Mirror modifier (clip + merge).
    bevel: percent of edge length (light = 4-8), edges sharper than 40° only. Weighted Normals are added as modifiers; export applies them."""
    assert subsurf <= 1, "subdivision at most level 1"
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = ob.data.name = asset_id
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    if mirror:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0),
                               plane_no=(1, 0, 0), clear_inner=True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    if bevel > 0:
        # Weight only edges sharper than 40° that don't touch a spike tip (all-triangle fan of 5+ edges):
        # angle-limited bevels slide far down sharp tips (0.05 width cut 0.4 studs off a cone).
        w = bm.edges.layers.float.get("bevel_weight_edge") or bm.edges.layers.float.new("bevel_weight_edge")
        tip = {v for v in bm.verts if len(v.link_edges) >= 5 and all(len(f.verts) == 3 for f in v.link_faces)}
        for e in bm.edges:
            sharp = len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(40)
            e[w] = 1.0 if sharp and not (set(e.verts) & tip) else 0.0
    bm.to_mesh(ob.data)
    bm.free()
    if mirror:
        m = ob.modifiers.new("Mirror", "MIRROR")
        m.use_clip = m.use_mirror_merge = True
        m.merge_threshold = 1e-4
    if subsurf:
        ob.modifiers.new("Subsurf", "SUBSURF").levels = subsurf
    if bevel > 0:
        m = ob.modifiers.new("Bevel", "BEVEL")
        m.offset_type, m.width_pct, m.segments, m.limit_method = "PERCENT", bevel, 1, "WEIGHT"
        m.harden_normals = False
    m = ob.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    m.keep_sharp = True
    feet(ob)
    return ob


def feet(ob):
    """Origin at the centre of the base: shift mesh so bbox min z = 0 and x/y are centred, object at the origin."""
    deps = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(deps)
    vs = [ev.matrix_world @ v.co for v in ev.data.vertices]
    lo = Vector((min(v[i] for v in vs) for i in range(3)))
    hi = Vector((max(v[i] for v in vs) for i in range(3)))
    shift = Vector(((lo.x + hi.x) / 2 if not ob.modifiers.get("Mirror") else 0, (lo.y + hi.y) / 2, lo.z))
    ob.data.transform(Matrix.Translation(-shift))
    ob.location = (0, 0, 0)
    ob.rotation_euler = (0, 0, 0)
    ob.scale = (1, 1, 1)


def dims(ob):
    """(width x, height z, depth y) of the evaluated mesh in studs, Roblox order."""
    deps = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(deps)
    vs = [v.co for v in ev.data.vertices]
    rng = [max(v[i] for v in vs) - min(v[i] for v in vs) for i in range(3)]
    return round(rng[0], 2), round(rng[2], 2), round(rng[1], 2)


def apply_palette(ob, palette, out_dir):
    """{role: '#RRGGBB'} → one small palette texture (16 px cell per role) and one material; every face is UV-mapped
    to its role's cell centre. Roblox's importer ignores plain material colours, so colour must travel as a texture
    (same approach as assets/blender/lib/palette.py). The PNG is saved to out_dir and embedded in the FBX."""
    roles = [s.material.name for s in ob.material_slots]
    missing = [r for r in roles if r not in palette]
    assert not missing, f"no palette colour for {missing}"
    n, cell = len(roles), 16
    rgb = [[int(palette[r].lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)] for r in roles]
    img = bpy.data.images.new(ob.name.split(".")[-1] + "_palette", cell * n, cell)
    img.pixels = [c for _ in range(cell) for col in rgb for _ in range(cell) for c in (*col, 1.0)]
    os.makedirs(out_dir, exist_ok=True)
    img.filepath_raw = os.path.join(out_dir, img.name + ".png")
    img.file_format = "PNG"
    img.save()
    m = bpy.data.materials.new(ob.name.split(".")[-1] + "_palette")
    m.use_nodes = True
    nt = m.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image, tex.interpolation = img, "Closest"
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.5
    me = ob.data
    uv = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            uv.data[li].uv = ((poly.material_index + 0.5) / n, 0.5)
        poly.material_index = 0
    me.materials.clear()
    me.materials.append(m)
    return img.filepath_raw


def role_verts(ob, roles):
    """Vertex indices of every face whose material slot is one of `roles` (call before apply_palette, which clears slots)."""
    idx = {i for i, s in enumerate(ob.material_slots) if s.material.name in roles}
    return {v for p in ob.data.polygons if p.material_index in idx for v in p.vertices}


def rig(ob, bones, pins=None, weight_fn=None):
    """pins: {bone: set(vertex idx)} get weight 1.0 on that bone (rigid parts such as eyes, so they don't smear into the body)."""
    pinned = {v: b for b, vs in (pins or {}).items() for v in vs}
    """One skinned mesh: an armature from [(name, head, tail, parent or None)] and smooth weights by distance to each
    bone segment (top 2 influences; Roblox allows 4). Weights go on the half mesh; the Mirror modifier copies them.
    Centre-line bones only for now: add .L/.R mirroring when a limbed mob needs it."""
    arm = bpy.data.armatures.new(ob.name + "_Rig")
    ao = bpy.data.objects.new(ob.name + "_Rig", arm)
    bpy.context.scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode="EDIT")
    for name, head, tail, parent in bones:
        b = arm.edit_bones.new(name)
        b.head, b.tail = head, tail
        if parent:
            b.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    segs = [(n, Vector(h), Vector(t)) for n, h, t, _ in bones if n not in (pins or {})]  # pinned bones only drive their own verts
    groups = {n: ob.vertex_groups.new(name=n) for n, _, _, _ in bones}
    for v in ob.data.vertices:
        if v.index in pinned:
            groups[pinned[v.index]].add([v.index], 1.0, "REPLACE")
            continue
        if weight_fn:  # {bone: weight} from the vertex position, for smooth squash blends
            for n, w in weight_fn(v.co).items():
                if w > 1e-4:
                    groups[n].add([v.index], w, "REPLACE")
            continue
        d = []
        for n, h, t in segs:
            ab = t - h
            k = max(0.0, min(1.0, (v.co - h).dot(ab) / ab.length_squared))
            d.append((max((v.co - (h + ab * k)).length, 1e-3), n))
        d.sort()
        top = d[:2]
        ws = [1 / x ** 2 for x, _ in top]  # soft falloff: sharper powers made the dome tear when a bone moved a stud
        for (x, n), w in zip(top, ws):
            groups[n].add([v.index], w / sum(ws), "REPLACE")
    ob.parent = ao
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = ao
    return ao


# ------------------------------------------------------------------------------------------------ render

def _clay():
    m = bpy.data.materials.get("_clay") or bpy.data.materials.new("_clay")
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (0.55, 0.55, 0.55, 1)
    b.inputs["Roughness"].default_value = 0.7
    return m


def _setup(ob):
    sc = bpy.context.scene
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            pass
    sc.render.resolution_x = sc.render.resolution_y = 768
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.get("_bg") or bpy.data.worlds.new("_bg")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.34, 0.37, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    sc.world = w
    if "_sun" not in bpy.data.objects:
        sun = bpy.data.objects.new("_sun", bpy.data.lights.new("_sun", "SUN"))
        sun.data.energy = 3.5
        sun.data.angle = math.radians(8)
        sun.rotation_euler = (math.radians(50), 0, math.radians(35))
        sc.collection.objects.link(sun)
    if "_pole" not in bpy.data.objects:  # 5-stud player-height reference, behind-left of the mob
        w_, h_, d_ = dims(ob)
        p = limb("_pole", (-(w_ / 2 + 1.5), d_ / 2, 0), (-(w_ / 2 + 1.5), d_ / 2, PLAYER_H), 0.25, 0.25, 8, "_pole")
        p.data.materials[0] = _clay()
    if "_cam" not in bpy.data.objects:
        cam = bpy.data.objects.new("_cam", bpy.data.cameras.new("_cam"))
        cam.data.type = "ORTHO"
        sc.collection.objects.link(cam)
        sc.camera = cam
    return sc.camera


VIEWS = {"front": (0, -1, 0), "side": (1, 0, 0), "top": (0, 0, 1), "threequarter": (1, -1, 0.7)}


def render_views(ob, outdir, colour=False):
    """4 clay views (front, side, top, 3/4), same camera rig every time. colour=True adds threequarter_colour.png."""
    os.makedirs(outdir, exist_ok=True)
    cam = _setup(ob)
    w, h, d = dims(ob)
    span = max(w + 3.5, h, d + 1, PLAYER_H) * 1.25  # fits mob + pole
    cam.data.ortho_scale = max(8.0, span)
    centre = Vector((-1.5, 0, max(h, PLAYER_H) / 2))
    sc = bpy.context.scene
    shots = [(k, v, True) for k, v in VIEWS.items()] + ([("threequarter_colour", VIEWS["threequarter"], False)] if colour else [])
    out = []
    for name, direc, clay in shots:
        sc.view_layers[0].material_override = _clay() if clay else None
        dv = Vector(direc).normalized()
        cam.location = centre + dv * 40
        up = Vector((0, 1, 0)) if name == "top" else Vector((0, 0, 1))
        cam.rotation_euler = (-dv).to_track_quat("-Z", "Y" if name == "top" else "Y").to_euler()
        if name == "top":
            cam.location = Vector((centre.x, 0, 40))
            cam.rotation_euler = (0, 0, 0)
        sc.render.filepath = os.path.join(outdir, name + ".png")
        bpy.ops.render.render(write_still=True)
        out.append(sc.render.filepath)
    sc.view_layers[0].material_override = None
    return out


# ------------------------------------------------------------------------------------------------ validate / export

FBX = dict(use_selection=True, object_types={"MESH", "ARMATURE"}, use_mesh_modifiers=True, mesh_smooth_type="OFF",
           global_scale=1.0, apply_scale_options="FBX_SCALE_ALL", bake_space_transform=True,  # axis conversion into the data: skinned meshes ignore a -90 deg node rotation in Roblox
           axis_forward="-Z", axis_up="Y",
           add_leaf_bones=False, bake_anim=False, path_mode="COPY", embed_textures=True)


def export_fbx(ob, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    for c in ob.children:
        c.select_set(True)
    if ob.parent:
        ob.parent.select_set(True)
    bpy.ops.export_scene.fbx(filepath=path, **FBX)
    return path


def _islands(bm):
    seen, out = set(), []
    for f in bm.faces:
        if f.index in seen:
            continue
        stack, isl = [f], []
        seen.add(f.index)
        while stack:
            g = stack.pop()
            isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index)
                        stack.append(h)
        out.append(isl)
    return out


def validate(ob, asset_id, tier="mob", size=None, fbx_path=None):
    """Checks the CLAUDE.md list. Returns (ok, report lines). size: expected (w, h, d) studs, ±20 %."""
    rep, ok = [], True

    def check(cond, msg):
        nonlocal ok
        ok &= bool(cond)
        rep.append(("PASS " if cond else "FAIL ") + msg)

    deps = bpy.context.evaluated_depsgraph_get()
    me = ob.evaluated_get(deps).to_mesh()
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    tris = sum(len(f.verts) - 2 for f in bm.faces)
    lo, hi = BUDGET[tier]
    check(lo <= tris <= hi and tris <= ROBLOX_TRI_LIMIT, f"triangles {tris} (budget {lo}-{hi}, Roblox {ROBLOX_TRI_LIMIT})")
    zs = [v.co.z for v in bm.verts]
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    check(abs(min(zs)) < 1e-3 and abs((min(xs) + max(xs)) / 2) < 0.05 and abs((min(ys) + max(ys)) / 2) < 0.05,
          f"origin at feet (min z {min(zs):.3f}, centre x {(min(xs)+max(xs))/2:.3f} y {(min(ys)+max(ys))/2:.3f})")
    check(tuple(ob.location) == (0, 0, 0) and tuple(ob.rotation_euler) == (0, 0, 0) and tuple(ob.scale) == (1, 1, 1),
          "transforms applied")
    w, h, d = dims(ob)
    if size:
        check(all(abs(a - b) <= 0.2 * b for a, b in zip((w, h, d), size)), f"size {w} x {h} x {d} studs (spec {size})")
    else:
        rep.append(f"INFO size {w} x {h} x {d} studs (w x h x d)")
    loose = sum(1 for v in bm.verts if not v.link_faces) + sum(1 for e in bm.edges if not e.link_faces)
    check(loose == 0, f"loose verts/edges {loose}")
    dbl = bmesh.ops.find_doubles(bm, verts=bm.verts, dist=1e-4)["targetmap"]
    check(not dbl, f"duplicate verts {len(dbl)}")
    nm = sum(1 for e in bm.edges if len(e.link_faces) != 2)
    check(nm == 0, f"non-manifold edges {nm}")
    inverted = 0
    for isl in _islands(bm):
        vol = sum(f.calc_center_median().dot(f.normal) * f.calc_area() for f in isl)
        inverted += vol < 0
    check(inverted == 0, f"inside-out parts {inverted}")
    check(ob.name == asset_id, f"object named {ob.name}")
    if fbx_path:
        check(len(ob.material_slots) == 1 and ob.data.uv_layers, "one palette material + UVs (colour survives Roblox import)")
    if ob.vertex_groups:
        unw = sum(1 for v in ob.data.vertices if sum(g.weight for g in v.groups) < 0.99)
        many = sum(1 for v in ob.data.vertices if len(v.groups) > 4)
        check(unw == 0 and many == 0, f"skin weights: {unw} unweighted verts, {many} with >4 bones")
    bm.free()
    ob.evaluated_get(deps).to_mesh_clear()
    if fbx_path:
        export_fbx(ob, fbx_path)
        before = set(bpy.data.objects)
        bpy.ops.import_scene.fbx(filepath=fbx_path)
        new = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
        rt = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in new)
        check(len(new) == 1 and rt == tris, f"FBX round-trip: {len(new)} mesh, {rt} tris ({fbx_path})")
        for o in new:
            bpy.data.objects.remove(o)
    for line in rep:
        print("[validate]", line)
    return ok, rep


def run_dir(mob, rnd):
    return os.path.join(ROOT, "renders", mob, "round_%d" % rnd)


if __name__ == "__main__":  # self-test on a dummy shape (not a mob)
    reset()
    a = ellipsoid("b", (0, 0, 1), (1.5, 1.2, 1))
    c = cone("c", (0.6, 0, 1.8), (0.9, 0, 3), 0.3)
    k = box("k", (0, 1, 0.5), (1, 1, 1))
    ob = build("Test.Dummy", [a, c, k], bevel=6)
    print(validate(ob, "Test.Dummy", fbx_path=os.path.join(ROOT, "assets", "out", "fbx", "test", "dummy.fbx"))[0])
    print(render_views(ob, os.path.join(ROOT, "assets", "out", "png", "mobkit_test")))
