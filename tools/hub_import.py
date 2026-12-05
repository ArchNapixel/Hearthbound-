"""Collects the FBX files the hub uses (from src/server/Data/HubArt.json) into assets/out/hub_import/Hub
and assets/out/hub_import/Vale, one folder per ServerStorage/Art destination, so Studio's Import 3D can
take a whole folder at once (Ctrl+A in the file picker). Run from the repo root after `build.py -- hub`:
    python tools/hub_import.py"""
import json
import os
import shutil

art = json.load(open("src/server/Data/HubArt.json", encoding="utf-8"))
hub_assets = open("src/shared/Data/Assets.luau", encoding="utf-8").read()
names = sorted(n for n in set(art["assets"]) | {"Hub_Ground", "Hub_Border"} if not n.startswith("marker_"))
out = "assets/out/hub_import"
shutil.rmtree(out, ignore_errors=True)
hub_list = hub_assets.split("local HUB_ASSETS")[1].split("}")[0]
for n in names:
    group = "Hub" if f'"{n}",' in hub_list else "Vale"
    os.makedirs(os.path.join(out, group), exist_ok=True)
    shutil.copy(f"assets/out/fbx/{n}.fbx", os.path.join(out, group))
for group in ("Hub", "Vale"):
    d = os.path.abspath(os.path.join(out, group))
    print(f"{len(os.listdir(d))} files -> {d}   (ServerStorage/Art/{group})")
