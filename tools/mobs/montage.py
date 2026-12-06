"""Tile the _f_<clip>_<frame>_<view>.png previews of a render round into one sheet per clip (anim_<clip>.png), then delete the pieces.
Run: python tools/mobs/montage.py <renders dir>   (system Python with Pillow)"""
import collections
import glob
import os
import sys

from PIL import Image, ImageDraw

d = sys.argv[1]
W = Image.open(glob.glob(os.path.join(d, '_f_*.png'))[0]).width
groups = collections.defaultdict(lambda: collections.defaultdict(dict))
for p in glob.glob(os.path.join(d, "_f_*.png")):
    _, _, clip, frame, view = os.path.basename(p)[:-4].split("_")
    groups[clip][int(frame)][view] = p
for clip, frames in groups.items():
    fs = sorted(frames)
    sheet = Image.new("RGB", (W * len(fs), W * 2), (80, 86, 94))
    dr = ImageDraw.Draw(sheet)
    for i, f in enumerate(fs):
        for j, v in enumerate(("side", "q")):
            sheet.paste(Image.open(frames[f][v]), (W * i, W * j))
        dr.text((W * i + 8, 8), f"{clip} f{f}", fill=(255, 255, 255))
    sheet.save(os.path.join(d, f"anim_{clip}.png"))
    for f in fs:
        for p in frames[f].values():
            os.remove(p)
