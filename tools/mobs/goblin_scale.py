"""Scale line-up: a boss beside a 5-stud player stand-in and a regular Goblin Scout, front view, colour.
Run: blender --background --python tools/mobs/goblin_scale.py -- <boss mob> <round>"""
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.dirname(__file__))
import mobkit as K

mob, rnd = sys.argv[sys.argv.index("--") + 1:][:2]
K.reset()
fbx = lambda p: (bpy.ops.import_scene.fbx(filepath=p), [o for o in bpy.context.selected_objects if o.type == "MESH"][0])[1]
boss = fbx(os.path.join(K.ROOT, "assets", "out", "fbx", "Bosses", {"snaggletooth": "Snaggletooth", "skarg": "Skarg"}[mob] + ".fbx"))
scout = fbx(os.path.join(K.ROOT, "assets", "out", "fbx", "Monsters", "GoblinScout.fbx"))
bpy.context.view_layer.update()
ws = [boss.matrix_world @ v.co for v in boss.data.vertices]  # world space: the imported FBX carries an axis turn
w, h = max(v.x for v in ws) - min(v.x for v in ws), max(v.z for v in ws)
for o in bpy.context.scene.objects:
    if o.type == "ARMATURE" and o.children and scout in o.children:
        o.location.x += w / 2 + 6
player = K.limb("player", (w / 2 + 2.5, 0, 0), (w / 2 + 2.5, 0, 5), 0.9, 0.9, 16, "_pole", rounded=False)
cam = K._setup(boss)
bpy.data.objects["_pole"].hide_render = True
player.data.materials[0] = K._clay()
cam.data.ortho_scale = max(h, w + 10) * 1.1
cam.data.clip_end = 400
cam.location = Vector((4, -150, h / 2))
cam.rotation_euler = Vector((0, 1, 0)).to_track_quat("-Z", "Y").to_euler()
sc = bpy.context.scene
sc.render.filepath = os.path.join(K.run_dir("goblin_" + mob, int(rnd)), "scale_lineup.png")
bpy.ops.render.render(write_still=True)
print("boss height", h)
