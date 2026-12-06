"""Pose helpers shared by every goblin clip set (see goblin_anims.py for the axes). No Blender needed."""
import math

DEG = math.pi / 180


# ------------------------------------------------------------------------------------------------ poses
def P(**kw):
    """A pose: bone -> (rx, ry, rz) degrees. Bone names use _ for . (UpperArm_R). lift = extra body height in studs."""
    return {k.replace("_", "."): v for k, v in kw.items()}


def lerp_pose(a, b, u):
    out = {}
    for k in (set(a) | set(b)) - {"lift"}:
        va, vb = a.get(k, (0, 0, 0)), b.get(k, (0, 0, 0))
        out[k] = tuple(x + (y - x) * u for x, y in zip(va, vb))
    out["lift"] = a.get("lift", 0.0) + (b.get("lift", 0.0) - a.get("lift", 0.0)) * u
    return out


def add(*poses):
    out = {}
    for p in poses:
        for k, v in p.items():
            if k == "lift":
                out[k] = out.get(k, 0.0) + v
            else:
                o = out.get(k, (0, 0, 0))
                out[k] = tuple(x + y for x, y in zip(o, v))
    return out


def ov(*poses):
    """Merge poses, later ones replacing earlier ones bone by bone (absolute values, unlike add)."""
    out = {}
    for p in poses:
        out.update(p)
    return out


EASE = {"smooth": lambda u: u * u * (3 - 2 * u), "out": lambda u: 1 - (1 - u) ** 3, "in": lambda u: u ** 3,
        "lin": lambda u: u, "snap": lambda u: 1 - (1 - u) ** 5}


def from_keys(keys, n):
    """keys: [(frame, pose, ease)]; the ease shapes the segment that ENDS on that key. Returns n + 1 poses (frames 0..n)."""
    out = []
    for f in range(n + 1):
        for (f0, p0, _), (f1, p1, e) in zip(keys, keys[1:]):
            if f0 <= f <= f1:
                out.append(lerp_pose(p0, p1, EASE[e]((f - f0) / (f1 - f0))))
                break
        else:
            out.append(keys[-1][1] if f > keys[-1][0] else keys[0][1])
    return out


def leg(side, swing, knee, foot_follow=0.7):
    """Thigh swings `swing` degrees forward, knee flexes `knee`; the foot stays level (follow = how much)."""
    return {"UpperLeg." + side: (-swing, 0, 0), "LowerLeg." + side: (knee, 0, 0), "Foot." + side: ((swing - knee) * foot_follow, 0, 0)}
