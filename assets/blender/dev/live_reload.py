"""Hearthbound live view. Install once (Edit > Preferences > Add-ons > Install from Disk), set the repo
path in the add-on's preferences, then use the "Hearthbound" tab in the 3D view N-sidebar.

While Watch is on, every second it checks the mtimes of assets/blender/**/*.py and
data/*_layout.json; on change it reloads the pipeline modules, empties the "Generated"
collection and rebuilds the chosen target. Nothing outside "Generated" is touched."""
import json
import os
import sys
import traceback

import bpy

bl_info = {
    "name": "Hearthbound Live View",
    "author": "Hearthbound",
    "version": (1, 0, 0),
    "blender": (4, 2, 0),
    "location": "View3D > Sidebar > Hearthbound",
    "description": "Watches the Hearthbound Blender pipeline and rebuilds on change",
    "category": "Development",
}

GENERATED = "Generated"
_state = {"sig": None, "error": "", "status": ""}


def _blender_dir():
    repo = bpy.context.preferences.addons[__name__].preferences.repo
    return os.path.join(bpy.path.abspath(repo), "assets", "blender")


def _signature(root):
    files = [os.path.join(root, "data", n) for n in ("vale_layout.json", "hub_layout.json")]
    for d, _, names in os.walk(root):
        files += [os.path.join(d, n) for n in names if n.endswith(".py")]
    return tuple(sorted((f, os.path.getmtime(f)) for f in files if os.path.exists(f)))


def _build_module(root):
    """Drop every pipeline module from sys.modules and import build fresh: a full reload that also
    picks up changes in modules build imports (importlib.reload alone keeps stale dependencies)."""
    root = os.path.normcase(os.path.abspath(root))
    for name, m in list(sys.modules.items()):
        f = getattr(m, "__file__", None) or next(iter(getattr(m, "__path__", None) or []), "")
        if f and os.path.normcase(os.path.abspath(f)).startswith(root) and m is not sys.modules.get(__name__):
            del sys.modules[name]
    lib = os.path.join(root, "lib")
    if lib not in sys.path:
        sys.path.insert(0, lib)
    import build
    return build


def _generated():
    coll = bpy.data.collections.get(GENERATED)
    if coll is None:
        coll = bpy.data.collections.new(GENERATED)
        bpy.context.scene.collection.children.link(coll)
    return coll


def _clear(coll):
    meshes = {o.data for o in coll.all_objects if o.type == "MESH"}
    for o in list(coll.all_objects):
        bpy.data.objects.remove(o)
    for c in list(coll.children_recursive):
        bpy.data.collections.remove(c)
    for me in meshes:
        if me.users == 0:
            bpy.data.meshes.remove(me)


def rebuild():
    try:
        root = _blender_dir()
        build = _build_module(root)
        coll = _generated()
        _clear(coll)
        target = bpy.context.window_manager.hb_target
        _state["status"] = build.build(target, coll) or "built %s" % target
        _state["error"] = ""
    except Exception:
        _state["error"] = traceback.format_exc()
        print(_state["error"])
    for w in bpy.context.window_manager.windows:
        for a in w.screen.areas:
            if a.type == "VIEW_3D":
                a.tag_redraw()


def _tick():
    try:
        if bpy.context.window_manager.hb_watch:
            sig = _signature(_blender_dir())
            if sig != _state["sig"]:
                _state["sig"] = sig
                rebuild()
    except Exception:
        _state["error"] = traceback.format_exc()
        print(_state["error"])
    return 1.0


def _cheap_targets():
    root = _blender_dir()
    with open(os.path.join(root, "data", "vale_layout.json"), encoding="utf-8") as f:
        zones = [z["id"] for z in json.load(f)["zones"]]
    props = os.path.join(root, "props")
    return ["vale", "hub"] + zones + sorted(n[:-3] for n in os.listdir(props) if n.endswith(".py") and not n.startswith("_"))


def _target_items(self, context):
    """build.targets() once the pipeline is loaded; before that a cheap listing (redraws must not import)."""
    b = sys.modules.get("build")
    try:
        names = b.targets() if b else _cheap_targets()
    except Exception:
        names = ["vale"]
    # Blender keeps enum strings alive only while referenced: cache them on the function.
    _target_items.cache = [(n, n, "") for n in names]
    return _target_items.cache


def _watch_changed(self, context):
    _state["sig"] = None  # build immediately on the next tick


class HB_Prefs(bpy.types.AddonPreferences):
    bl_idname = __name__
    repo: bpy.props.StringProperty(name="Repo folder", subtype="DIR_PATH",
                                   description="The Hearthbound repo root (the folder that contains assets/)")

    def draw(self, context):
        self.layout.prop(self, "repo")


class HB_OT_rebuild(bpy.types.Operator):
    bl_idname = "hearthbound.rebuild"
    bl_label = "Rebuild"
    bl_description = "Reload the pipeline and rebuild the target into the Generated collection"

    def execute(self, context):
        rebuild()
        return {"FINISHED"}


class HB_PT_panel(bpy.types.Panel):
    bl_label = "Hearthbound"
    bl_space_type = "VIEW_3D"
    bl_region_type = "UI"
    bl_category = "Hearthbound"

    def draw(self, context):
        wm, col = context.window_manager, self.layout.column()
        if not context.preferences.addons[__name__].preferences.repo:
            col.label(text="Set the repo folder in the add-on preferences", icon="ERROR")
            return
        col.prop(wm, "hb_watch", toggle=True, icon="HIDE_OFF" if wm.hb_watch else "HIDE_ON")
        col.prop(wm, "hb_target", text="Target")
        col.operator(HB_OT_rebuild.bl_idname, icon="FILE_REFRESH")
        if _state["error"]:
            box = col.box()
            box.label(text="Build failed (full traceback in the console):", icon="ERROR")
            for line in _state["error"].strip().splitlines()[-5:]:
                box.label(text=line)
        elif _state["status"]:
            col.label(text=_state["status"], icon="CHECKMARK")


CLASSES = (HB_Prefs, HB_OT_rebuild, HB_PT_panel)


def register():
    for c in CLASSES:
        bpy.utils.register_class(c)
    bpy.types.WindowManager.hb_watch = bpy.props.BoolProperty(name="Watch", update=_watch_changed)
    bpy.types.WindowManager.hb_target = bpy.props.EnumProperty(name="Target", items=_target_items)
    bpy.app.timers.register(_tick, first_interval=1.0, persistent=True)


def unregister():
    if bpy.app.timers.is_registered(_tick):
        bpy.app.timers.unregister(_tick)
    del bpy.types.WindowManager.hb_target
    del bpy.types.WindowManager.hb_watch
    for c in reversed(CLASSES):
        bpy.utils.unregister_class(c)
