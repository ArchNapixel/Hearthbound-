"""Roblox FBX export. Blender is Z-up, Roblox is Y-up:
Blender (x, y, z) -> Roblox (x, z, -y). Layout (x, z) studs -> Blender (x, -z, 0)."""
import os

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "assets", "out")
OUT_FBX = os.path.join(OUT, "fbx")

# Calibration knob: FBX global scale so 1 Blender unit = 1 stud in Studio.
# Verified 2026-12-05: Studio's 3D importer normalizes FBX units (1.0 and 0.01 both
# imported a 1-stud cube), axes X->X, up->Y. Re-run `build.py -- calibrate` if that changes.
STUD_SCALE = 1.0


def rbx(p):
    """Blender vector -> Roblox axes (no origin shift)."""
    return (p[0], p[2], -p[1])


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def info(o):
    """Triangle count and Roblox-axes bounding box relative to the object's origin."""
    pts = [rbx(v.co) for v in o.data.vertices]
    return {"tris": tris(o), "min": [round(min(p[k] for p in pts), 3) for k in range(3)],
            "max": [round(max(p[k] for p in pts), 3) for k in range(3)]}


MAX_PART = 2048  # Roblox MeshPart size limit (studs, any axis); bigger meshes get shrunk on import


def check(objs, limit):
    for o in objs:
        if tris(o) > limit:
            raise ValueError("%s has %d triangles (limit %d)" % (o.name, tris(o), limit))
        if max(o.dimensions) > MAX_PART:
            raise ValueError("%s is %.0f studs long (Roblox limit %d)" % (o.name, max(o.dimensions), MAX_PART))


def export_fbx(objs, name, scale=None):
    """Apply rot/scale, triangulate (via modifier, source mesh untouched), export selection."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        if not any(m.type == "TRIANGULATE" for m in o.modifiers):
            o.modifiers.new("Tri", "TRIANGULATE")
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    path = os.path.join(OUT_FBX, name + ".fbx")  # name may hold a sub-folder (tavern/GroundWall)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        object_types={"MESH"},
        use_mesh_modifiers=True,
        mesh_smooth_type="FACE",  # flat-shaded low poly
        global_scale=STUD_SCALE if scale is None else scale,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        add_leaf_bones=False,
        bake_anim=False,
        path_mode="COPY",
        embed_textures=True,
    )
    print("exported", path)
    return path
