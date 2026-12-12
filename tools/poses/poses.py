"""Builds MindMate's 3D pose figures and renders them (assets/poses/).

Each pose is a simple mannequin with real body proportions. Arms and legs
are placed with two-joint inverse kinematics: we say where the hands and
feet go, and the elbows and knees follow, so hands and knees really meet
the floor. Movement practices (cat-cow, bridge, neck release, side bend)
are rendered as short loops of frames.

Run from the repository root:  python3 tools/poses/poses.py [pose ...]
Needs numpy, Pillow, gcc.
"""

import math
import os
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join("assets", "poses")
RENDER = os.path.join("/tmp", "mm_pose_render")
SIZE = 360  # final square size; rendered at 2x then scaled
FRAMES = 12  # frames in a movement loop (one way; played back and forth)

L_UP, L_FORE, L_THIGH, L_SHIN = 0.29, 0.26, 0.43, 0.42


def d(p, r=0.0):
    """Direction: pitch p (degrees, 0 = forward +x, 90 = up) in the side
    plane, leaning r degrees toward the body's left (+z)."""
    p, r = math.radians(p), math.radians(r)
    return np.array([math.cos(r) * math.cos(p), math.cos(r) * math.sin(p),
                     math.sin(r)])


def ik(a, t, l1, l2, pole):
    a, t, pole = map(np.asarray, (a, t, pole))
    v = t - a
    dist = np.linalg.norm(v)
    axis = v / dist
    dist = min(dist, l1 + l2 - 1e-4)
    x = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    h = math.sqrt(max(l1 * l1 - x * x, 0))
    pp = pole - axis * np.dot(pole, axis)
    pp /= np.linalg.norm(pp) + 1e-9
    joint = a + axis * x + pp * h
    end = joint + (t - joint) / np.linalg.norm(t - joint) * l2
    return joint, end


def body(pelvis, spine1, spine2, head, wrists, arm_poles, ankles, leg_poles,
         toes, hands=None, side=(0, 0, 1)):
    """Returns the mannequin's capsules: (a, b, ra, rb)."""
    P = np.array(pelvis, float)
    side = np.array(side, float)
    side /= np.linalg.norm(side)
    mid = P + d(*spine1) * 0.24
    chest = mid + d(*spine2) * 0.24
    neck = chest + d(*spine2) * 0.07
    hc = neck + d(*head) * 0.15
    caps = []
    hips = [P + side * 0.095, P - side * 0.095]
    shs = [chest + side * 0.175, chest - side * 0.175]
    caps.append((hips[0], hips[1], 0.112, 0.112))
    caps.append((P, mid, 0.122, 0.125))
    caps.append((mid, chest, 0.125, 0.13))
    caps.append((shs[0] - side * 0.06, shs[1] + side * 0.06, 0.095, 0.095))
    caps.append((chest, neck + d(*head) * 0.03, 0.05, 0.047))
    caps.append((hc - d(*head) * 0.02, hc + d(*head) * 0.025, 0.098, 0.092))
    for i in range(2):
        elbow, wrist = ik(shs[i], wrists[i], L_UP, L_FORE, arm_poles[i])
        caps.append((shs[i], elbow, 0.052, 0.043))
        caps.append((elbow, wrist, 0.042, 0.033))
        hand_dir = (np.array(hands[i], float) if hands else
                    (wrist - elbow) / np.linalg.norm(wrist - elbow))
        hand_dir /= np.linalg.norm(hand_dir)
        caps.append((wrist, wrist + hand_dir * 0.07, 0.033, 0.03))
        knee, ankle = ik(hips[i], ankles[i], L_THIGH, L_SHIN, leg_poles[i])
        caps.append((hips[i], knee, 0.082, 0.058))
        caps.append((knee, ankle, 0.056, 0.04))
        t = np.array(toes[i], float)
        caps.append((ankle, ankle + (t - ankle) / np.linalg.norm(t - ankle)
                     * 0.19, 0.04, 0.032))
    return caps


def grounded(caps):
    low = min(min(a[1] - ra, b[1] - rb) for a, b, ra, rb in caps)
    shift = np.array([0, -low, 0])
    return [(a + shift, b + shift, ra, rb) for a, b, ra, rb in caps]


def lerp(a, b, t):
    return tuple(np.array(a, float) * (1 - t) + np.array(b, float) * t)


def sym(v):
    """Left/right pair from the left one, mirrored across z."""
    v = np.array(v, float)
    return [v, v * np.array([1, 1, -1])]


# ---------- poses (t: 0..1 through a movement; static poses ignore it) ---

STAND_FEET = dict(ankles=sym((0.0, 0.07, 0.1)), leg_poles=sym((1, 0, 0)),
                  toes=sym((0.2, 0.04, 0.11)))


def mountain(t=0):
    return body((0, 0.94, 0), (90,), (90,), (90,),
                wrists=sym((0.03, 0.9, 0.25)), arm_poles=sym((-1, 0, 0.3)),
                **STAND_FEET), dict(yaw=35, pitch=8)


def forward_fold(t=0):
    """Seated forward fold: legs long, folding forward from the hips."""
    return body((0, 0.13, 0), (38,), (12,), (-5,),
                wrists=sym((0.62, 0.13, 0.11)), arm_poles=sym((0, -1, 0.4)),
                hands=sym((1, -0.2, 0)),
                ankles=sym((0.86, 0.07, 0.09)), leg_poles=sym((0, 1, 0)),
                toes=sym((0.9, 0.26, 0.1))), dict(yaw=20, pitch=12)


TABLE_LEGS = dict(ankles=sym((-0.42, 0.06, 0.1)),
                  leg_poles=sym((1, -1, 0)), toes=sym((-0.6, 0.03, 0.1)))


def cat_cow(t=0):
    """t = 0: cat (back rounded up), t = 1: cow (back dipped)."""
    s1 = 34 * (1 - t) + -4 * t
    s2 = -6 * (1 - t) + 30 * t
    hd = -65 * (1 - t) + 30 * t
    return body((0, 0.5, 0), (s1,), (s2,), (hd,),
                wrists=sym((0.47, 0.04, 0.17)), arm_poles=sym((-1, 0, 0)),
                hands=sym((1, 0, 0)), **TABLE_LEGS), dict(yaw=22, pitch=12)


def child_pose(t=0):
    return body((0, 0.26, 0), (-2,), (-20,), (-55,),
                wrists=sym((1.0, 0.04, 0.15)), arm_poles=sym((0, 1, 0.3)),
                hands=sym((1, 0, 0)),
                ankles=sym((-0.05, 0.05, 0.09)), leg_poles=sym((1, -0.2, 0)),
                toes=sym((-0.24, 0.03, 0.08))), dict(yaw=24, pitch=14)


def cobra(t=0):
    return body((0, 0.11, 0), (12,), (45,), (65,),
                wrists=sym((0.42, 0.04, 0.21)), arm_poles=sym((-1, 0, 0.3)),
                hands=sym((1, 0, 0)),
                ankles=sym((-0.84, 0.07, 0.1)), leg_poles=sym((0, -1, 0)),
                toes=sym((-1.03, 0.04, 0.1))), dict(yaw=24, pitch=12)


def bridge(t=1):
    """t = 0: hips lifted, t = 1: lowered, knees still bent."""
    t = 1 - t
    py = 0.12 + 0.3 * t
    s1 = -2 * (1 - t) + -35 * t
    s2 = 0 * (1 - t) + -20 * t
    return body((0, py, 0), (s1,), (s2,), (-3,),
                wrists=sym((-0.05, 0.04, 0.26)), arm_poles=sym((0, 1, 0)),
                hands=sym((-1, 0, 0)),
                ankles=sym((-0.48, 0.07, 0.11)), leg_poles=sym((0, 1, 0)),
                toes=sym((-0.3, 0.03, 0.11))), dict(yaw=22, pitch=16)


SEATED_CROSSED = dict(ankles=[np.array((0.2, 0.07, -0.1)),
                              np.array((0.14, 0.13, 0.12))],
                      leg_poles=sym((0.3, 0.2, 1)),
                      toes=[np.array((0.24, 0.05, -0.3)),
                            np.array((0.18, 0.1, 0.32))])


def butterfly(t=0):
    return body((0, 0.13, 0), (86,), (92,), (85,),
                wrists=sym((0.38, 0.13, 0.07)), arm_poles=sym((0, -0.3, 1)),
                ankles=sym((0.33, 0.07, 0.04)), leg_poles=sym((0.2, 0.3, 1)),
                toes=sym((0.5, 0.04, 0.02))), dict(yaw=40, pitch=18)


def supine_twist(t=0):
    return body((0, 0.11, 0), (0,), (0,), (0,),
                wrists=sym((0.47, 0.04, 0.66)), arm_poles=sym((0, 1, 0)),
                hands=sym((0, 0, 1)),
                ankles=[np.array((-0.38, 0.07, -0.25)),
                        np.array((-0.36, 0.16, -0.3))],
                leg_poles=[np.array((0.5, -0.3, -1)),
                           np.array((0.5, 0.2, -1))],
                toes=[np.array((-0.55, 0.05, -0.28)),
                      np.array((-0.53, 0.14, -0.33))]), dict(yaw=30, pitch=55)


def legs_up_wall(t=0):
    return body((0, 0.11, 0), (0,), (0,), (-2,),
                wrists=sym((0.24, 0.04, 0.55)), arm_poles=sym((0, 1, 0)),
                ankles=sym((-0.02, 0.95, 0.08)), leg_poles=sym((-1, 0, 0)),
                toes=sym((0.03, 1.15, 0.09))), dict(yaw=22, pitch=14)


def rest_pose(t=0):
    return body((0, 0.11, 0), (0,), (0,), (-2,),
                wrists=sym((0.02, 0.04, 0.4)), arm_poles=sym((0, 1, 0)),
                hands=sym((-1, 0, 0.3)),
                ankles=sym((-0.85, 0.08, 0.14)), leg_poles=sym((0, 1, 0)),
                toes=sym((-0.9, 0.24, 0.25))), dict(yaw=30, pitch=48)


def neck_release(t=0):
    """Seated; head tilts toward one shoulder and back. t: 0 right, 1 left."""
    tilt = -40 * (1 - t) + 40 * t
    return body((0, 0.13, 0), (90,), (90, tilt * 0.2), (90, tilt),
                wrists=sym((0.22, 0.2, 0.3)), arm_poles=sym((-0.3, 0.2, 1)),
                hands=sym((1, -0.3, 0)), **SEATED_CROSSED), dict(yaw=90,
                                                                  pitch=6)


def chest_opener(t=0):
    return body((0, 0.13, 0), (95,), (102,), (100,),
                wrists=sym((-0.3, 0.3, 0.04)), arm_poles=sym((-0.3, 0, 1)),
                hands=sym((0, -1, 0)), **SEATED_CROSSED), dict(yaw=18,
                                                                pitch=8)


def side_bend(t=0):
    """Standing; reaches up and over. t: 0 to the right, 1 to the left."""
    lean = -1 + 2 * t
    s1, s2 = 18 * lean, 34 * lean
    reach = np.array((0.0, 1.95, 0.0)) + np.array((0, -0.12 * abs(lean),
                                                    0.52 * lean))
    return body((0, 0.94, 0), (90, s1), (90, s2), (90, 32 * lean),
                wrists=[reach + (0, 0, 0.06), reach - (0, 0, 0.06)],
                arm_poles=sym((-0.5, 0, 1)), hands=sym((0, 1, 0)),
                **STAND_FEET), dict(yaw=90, pitch=6)


def warrior_pose(t=0):
    return body((0, 0.76, 0), (90,), (93,), (95,),
                wrists=sym((0.04, 1.93, 0.1)), arm_poles=sym((-1, 0, 1)),
                hands=sym((0, 1, 0)),
                ankles=[np.array((0.6, 0.07, 0.12)),
                        np.array((-0.6, 0.07, -0.12))],
                leg_poles=[np.array((1, 0, 0)), np.array((1, 0, 0))],
                toes=[np.array((0.8, 0.04, 0.13)),
                      np.array((-0.5, 0.04, -0.28))]), dict(yaw=55, pitch=8)


def seated_twist(t=0):
    return body((0, 0.13, 0), (90,), (90,), (90,),
                wrists=[np.array((0.2, 0.3, -0.15)),
                        np.array((-0.25, 0.08, -0.25))],
                arm_poles=[np.array((0.5, 0, 1)), np.array((-1, 0, -0.5))],
                side=(0.45, 0, 1), **SEATED_CROSSED), dict(yaw=60, pitch=10)


STATIC = {
    "mountain_pose": mountain, "forward_fold": forward_fold,
    "child_pose": child_pose, "cobra": cobra,
    "butterfly": butterfly, "supine_twist": supine_twist,
    "legs_up_wall": legs_up_wall, "rest_pose": rest_pose,
    "chest_opener": chest_opener, "warrior_pose": warrior_pose,
    "seated_twist": seated_twist,
}
MOVES = {"cat_cow": cat_cow, "bridge": bridge,
         "neck_release": neck_release, "side_bend": side_bend}


# ---------- rendering ----------

def build_renderer():
    src = os.path.join(HERE, "render.c")
    subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-o",
                    RENDER, src, "-lm"], check=True)


def frame_box(caps, yaw, pitch):
    cy, sy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    cp, sp = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    fw = np.array([sy * cp, sp, cy * cp])
    right = np.cross([0, 1, 0], fw)
    right /= np.linalg.norm(right)
    up = np.cross(fw, right)
    pts = []
    for a, b, ra, rb in caps:
        for p, r in ((a, ra), (b, rb)):
            pts.append((np.dot(p, right) - r, np.dot(p, up) - r))
            pts.append((np.dot(p, right) + r, np.dot(p, up) + r))
    pts = np.array(pts)
    return pts.min(0), pts.max(0), right, up


def camera(all_caps, view):
    lo = np.array([1e9, 1e9])
    hi = -lo
    for caps in all_caps:
        a, b, right, up = frame_box(caps, view["yaw"], view["pitch"])
        lo, hi = np.minimum(lo, a), np.maximum(hi, b)
    lo[1] -= 0.08  # room for the mat and shadow
    span = max(hi - lo) * 1.12
    cu, cv = (lo + hi) / 2
    centre = right * cu + up * cv
    return span, centre


def render(caps, view, span, centre, mat):
    lines = [f"size {SIZE * 3 // 2} {SIZE * 3 // 2}",
             f"cam {view['yaw']} {view['pitch']} {span} {centre[0]} "
             f"{centre[1]} {centre[2]}"]
    for a, b, ra, rb in caps:
        lines.append("cap " + " ".join(f"{v:.4f}" for v in (*a, *b, ra, rb)))
    lines.append("mat " + " ".join(f"{v:.3f}" for v in mat))
    raw = subprocess.run([RENDER], input="\n".join(lines).encode(),
                         stdout=subprocess.PIPE, check=True).stdout
    im = Image.frombytes("RGBA", (SIZE * 3 // 2, SIZE * 3 // 2), raw)
    return im.resize((SIZE, SIZE), Image.LANCZOS)


def mat_for(all_caps):
    xs = [p[0] for caps in all_caps for a, b, _, _ in caps for p in (a, b)]
    zs = [p[2] for caps in all_caps for a, b, _, _ in caps for p in (a, b)]
    zc = (min(zs) + max(zs)) / 2
    return (min(xs) - 0.18, zc - max(0.34, (max(zs) - min(zs)) / 2 + 0.12),
            max(xs) + 0.18, zc + max(0.34, (max(zs) - min(zs)) / 2 + 0.12))


def save(im, name):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".webp")
    im.save(path, "WEBP", quality=88, method=6)
    return path


def main():
    build_renderer()
    wanted = sys.argv[1:] or [*STATIC, *MOVES]
    for name in wanted:
        if name in STATIC:
            caps, view = STATIC[name]()
            caps = grounded(caps)
            span, centre = camera([caps], view)
            path = save(render(caps, view, span, centre, mat_for([caps])),
                        name)
            print(path, os.path.getsize(path))
        else:
            fn = MOVES[name]
            frames = [grounded(fn(i / (FRAMES - 1))[0]) for i in
                      range(FRAMES)]
            view = fn(0)[1]
            span, centre = camera(frames, view)
            mat = mat_for(frames)
            # One sprite sheet per movement: frames side by side.
            sheet = Image.new("RGBA", (SIZE * FRAMES, SIZE))
            for i, caps in enumerate(frames):
                sheet.paste(render(caps, view, span, centre, mat),
                            (SIZE * i, 0))
            path = save(sheet, name)
            print(path, os.path.getsize(path))


if __name__ == "__main__":
    main()
