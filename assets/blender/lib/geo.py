"""Low-poly mesh building. A Geo collects parts (verts, faces, one palette colour per face) and writes
Blender objects with palette UVs. Faces in glow_* colours go to a separate "<name>_Glow" object.
Blender axes: X east, Y north, Z up. Primitives stand on z = 0 unless noted."""
import math

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

import palette as P


def M(t=(0, 0, 0), r=(0, 0, 0), s=1.0):
    """Transform: translate t, rotate r (radians XYZ), scale s (number or xyz)."""
    s = (s, s, s) if isinstance(s, (int, float)) else s
    return Matrix.LocRotScale(Vector(t), Euler(r), Vector(s))


def box(sx, sy, sz):
    x, y = sx / 2, sy / 2
    v = [(-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0), (-x, -y, sz), (x, -y, sz), (x, y, sz), (-x, y, sz)]
    return v, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def cyl(n, r0, r1, h, caps=True):
    """Tapered cylinder (cone when r1 == 0), n sides, from z = 0 to h."""
    v = [(math.cos(i / n * math.tau) * r0, math.sin(i / n * math.tau) * r0, 0) for i in range(n)]
    if r1 == 0:
        v.append((0, 0, h))
        f = [(i, (i + 1) % n, n) for i in range(n)]
    else:
        v += [(math.cos(i / n * math.tau) * r1, math.sin(i / n * math.tau) * r1, h) for i in range(n)]
        f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        if caps:
            f.append(tuple(range(n, 2 * n)))  # CCW seen from above = facing up
    if caps:
        f.append(tuple(range(n - 1, -1, -1)))
    return v, f


def tube(points, radii, n=6):
    """Bent tube through 3D points (roots, branches, vines). Ends capped."""
    v, f = [], []
    for k, (p, r) in enumerate(zip(points, radii)):
        d = Vector(points[min(k + 1, len(points) - 1)]) - Vector(points[max(k - 1, 0)])
        q = d.to_track_quat("Z", "Y")
        for i in range(n):
            a = i / n * math.tau
            v.append(tuple(Vector(p) + q @ Vector((math.cos(a) * r, math.sin(a) * r, 0))))
    for k in range(len(points) - 1):
        f += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    f.append(tuple(range(n - 1, -1, -1)))
    f.append(tuple(range((len(points) - 1) * n, len(points) * n)))
    return v, f


def prism(poly, y0, y1):
    """Extrude a convex-or-not polygon given in the XZ plane (CCW seen from -Y) from y0 to y1."""
    n = len(poly)
    v = [(x, y0, z) for x, z in poly] + [(x, y1, z) for x, z in poly]
    f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    f += [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    return v, f


_ICO = {}


def ico(r, sub=1):
    """Icosphere centred on the origin (sub 1 = 20 tris, 2 = 80, 3 = 320)."""
    if sub not in _ICO:
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
        _ICO[sub] = ([tuple(x.co) for x in bm.verts], [tuple(x.index for x in fc.verts) for fc in bm.faces])
        bm.free()
    v, f = _ICO[sub]
    return [(x * r, y * r, z * r) for x, y, z in v], f


def lumpy(verts, rng, amt):
    """Jitter verts radially (soft, hand-made silhouettes). Same vertex -> same jitter."""
    out = []
    for x, y, z in verts:
        k = 1 + rng.uniform(-amt, amt)
        out.append((x * k, y * k, z * k))
    return out


OCTA = ([(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)],
        [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)])  # apples, blossoms


def blade(w, h, lean=0.0):
    """Thin triangular prism: a grass/reed/fern blade visible from both sides."""
    t = w * 0.15
    v = [(-w / 2, 0, 0), (w / 2, 0, 0), (0, t, 0), (lean, t / 2, h)]
    return v, [(0, 1, 3), (1, 2, 3), (2, 0, 3), (0, 2, 1)]


def by_height(z0, z1, names):
    """Colour fn: face centroid height z0..z1 picks names[0..] (dark at the bottom, light on top)."""
    def pick(vs):
        z = sum(v[2] for v in vs) / len(vs)
        t = 0 if z1 == z0 else (z - z0) / (z1 - z0)
        return names[min(len(names) - 1, max(0, int(t * len(names))))]
    return pick


def mixed(rng, names, weights=None):
    """Colour fn: random pick per face (stone blocks, plank variation)."""
    return lambda vs: rng.choices(names, weights)[0]


class Geo:
    def __init__(self):
        self.v, self.f, self.c = [], [], []

    def blob(self, rng, c, r, color, squash=(1, 1, 1), sub=2, lump=0.15):
        """Soft lumpy ball (canopies, bushes, rocks) centred at c."""
        v, f = ico(1, sub)
        v = lumpy(v, rng, lump)
        return self.add(([(c[0] + x * r * squash[0], c[1] + y * r * squash[1], c[2] + z * r * squash[2]) for x, y, z in v], f), color)

    def add(self, part, color, m=None):
        """part = (verts, faces); color = palette name/index, or fn(face_verts) -> name/index."""
        verts, faces = part
        if m is not None:
            verts = [tuple(m @ Vector(p)) for p in verts]
        o = len(self.v)
        self.v += verts
        for face in faces:
            col = color([verts[i] for i in face]) if callable(color) else color
            self.f.append(tuple(i + o for i in face))
            self.c.append(P.idx(col) if isinstance(col, str) else col)
        return self

    def tris(self):
        return sum(len(f) - 2 for f in self.f)

    def objects(self, coll, name, loc=(0, 0, 0), split_colors=False):
        """One object for the solid faces, plus "<name>_Glow" if any face is emissive.
        split_colors: one object per palette colour instead, named "<name>__<colour>". Used for the
        huge ground meshes: Roblox shows big parts with a low-res texture, which blurs the palette,
        so ValeBuilder gives these pieces a solid Color (from the name) instead of the texture."""
        if split_colors:
            groups = [(name + "__" + P.NAMES[c], [k for k, kc in enumerate(self.c) if kc == c]) for c in sorted(set(self.c))]
        else:
            groups = [(name + ("_Glow" if glow else ""), [k for k, c in enumerate(self.c) if P.is_glow(c) == glow]) for glow in (False, True)]
        out = []
        for objname, keep in groups:
            if not keep:
                continue
            used = sorted({i for k in keep for i in self.f[k]})
            remap = {old: new for new, old in enumerate(used)}
            me = bpy.data.meshes.new(objname)
            me.from_pydata([self.v[i] for i in used], [], [tuple(remap[i] for i in self.f[k]) for k in keep])
            uvs = []
            for k in keep:
                uvs += P.uv(self.c[k]) * len(self.f[k])
            me.uv_layers.new(name="UVMap").data.foreach_set("uv", uvs)
            me.materials.append(bpy.data.materials.get("HB_Palette") or P.material())
            o = bpy.data.objects.new(me.name, me)
            o.location = loc
            coll.objects.link(o)
            out.append(o)
        return out
