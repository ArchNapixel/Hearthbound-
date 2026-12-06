"""Rig check for a goblin: poses arm/leg/head bones and renders 2 views to renders/goblin_<mob>/round_<n>/pose_*.png.
Run: blender --background --python tools/mobs/goblin_pose.py -- <mob> <round>"""
import math
import os
import sys

import bpy
from mathutils import Euler, Vector

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.dirname(__file__))
import goblin as G
import goblins as GS
import mobkit as K

mob, rnd = sys.argv[sys.argv.index("--") + 1:][:2]
asset, P, fn, palette, tier, size = GS.MOBS[mob]
K.reset()
parts = fn(P)
G.hunch(P, parts["sym"] + parts["asym"])
G.hunch(P, parts["legs"], upper=False)
allp = parts["sym"] + parts["legs"] + parts["asym"]
S = 1.0
if P["height"]:
    zs = [v.co.z for o in allp for v in o.data.vertices]
    S = P["height"] / (max(zs) - min(zs))
    G.xform(allp, __import__("mathutils").Matrix.Scale(S, 4))
ob = K.build(asset, parts["sym"] + parts["legs"], asym=parts["asym"], sharp_angle=55)
p = G.pins(P, ob, S)
K.apply_palette(ob, palette, os.environ.get("TEMP", "."))
ao = K.rig(ob, G.bones(P, S), p, pin_only=set())
for n, r in {"UpperArm.R": (-60, 0, -25), "LowerArm.R": (-35, 0, 0), "UpperLeg.L": (-30, 0, 0),
             "LowerLeg.L": (35, 0, 0), "Head": (0, 0, 25), "UpperArm.L": (20, 0, 20), "Spine": (10, 0, 0)}.items():
    b = ao.pose.bones[n]
    b.rotation_mode = "XYZ"
    b.rotation_euler = Euler([math.radians(a) for a in r])
bpy.context.view_layer.update()
cam = K._setup(ob)
bpy.data.objects["_pole"].hide_render = True
w, h, d = K.dims(ob)
cam.data.ortho_scale = h * 1.2
sc = bpy.context.scene
for name, dv in (("pose_34", (1, -1, 0.35)), ("pose_front", (0, -1, 0.1))):
    dv = Vector(dv).normalized()
    cam.location = Vector((0, 0, h / 2)) + dv * 20 * S
    cam.data.clip_end = 100 * S
    cam.rotation_euler = (-dv).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(K.run_dir("goblin_" + mob, int(rnd)), name + ".png")
    bpy.ops.render.render(write_still=True)
