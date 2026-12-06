"""Every skill id in Data/Monsters.luau must have a clip in that monster's GoblinAnims set. Run: python tools/mobs/check_sets.py"""
import json
import os
import re

root = os.path.join(os.path.dirname(__file__), "..", "..")
src = open(os.path.join(root, "src/shared/Data/Monsters.luau"), encoding="utf-8").read()
bad = []
for m in re.finditer(r'\n\t\tid = "(\w+)", name = "[^"]*".*?(?=\n\t\tid = "|\Z)', src, flags=re.S):
    ids = re.findall(r'skill\{ id = "(\w+)"', m.group(0))
    if not ids:
        continue
    path = os.path.join(root, "src/shared/Data/GoblinAnims", m.group(1) + ".json")
    clips = json.load(open(path))["clips"] if os.path.exists(path) else {}
    bad += [f"{m.group(1)}: no clip {i}" for i in ids + ["Idle", "Walk", "Sprint", "Hurt", "Death"] if i not in clips]
    print(m.group(1), len(ids), "skills ok" if not bad else bad)
assert not bad, bad
