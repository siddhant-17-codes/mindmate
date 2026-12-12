"""Poses MindMate's yoga mannequin and renders every pose picture.

The mannequin is a rigged MakeHuman body (CC0) with real human proportions,
exported by the ara3d tool from dummy.json in this folder, and rendered as a
smooth, faceless studio dummy in a single satin finish.
This script, run inside Blender's Python, poses them bone by bone: the torso
and head by direction, arms and legs with two-joint inverse kinematics so
hands and feet land exactly where the pose needs them. Then it grounds the
body on a mat and renders it with Cycles, lit softly, on a transparent
background.

Run (Blender 4.2+ as a Python module, or blender -b -P):
    python tools/poses/blender_poses.py -- <dummy.glb> <out dir> [pose ...]
Writes <out dir>/<pose>_<frame>.png; tools/poses/pack_poses.py packs them.
"""

import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

FRAMES = 8  # frames per pose: into the pose (or one way of a movement)
SIZE = 480


# ---------- directions in the character's frame ----------
# Armature space: +X is the character's left, -Y is forward, +Z is up.

def F(fwd, up, left):
    """A point or vector given as (forward, up, left)."""
    return Vector((left, -fwd, up))


def d(p, r=0.0):
    """Direction: pitch p degrees in the side plane (0 forward, 90 up),
    leaning r degrees toward the character's left."""
    p, r = math.radians(p), math.radians(r)
    return F(math.cos(r) * math.cos(p), math.cos(r) * math.sin(p), math.sin(r))


def sym(fwd, up, left):
    """Targets for the rig's left and right limbs."""
    return [F(fwd, up, left), F(fwd, up, -left)]


def lerp(a, b, t):
    return a * (1 - t) + b * t


THIGH, SHIN, HIP_SIDE = 0.375, 0.405, 0.097  # the mannequin's, in pose units


def knee_poles(P, ankles, knees, sg=1):
    """Pole vectors that bend each knee toward where it should be, so a knee
    on the mat stays on the mat. sg is -1 when lying on the back."""
    out = []
    for i in range(2):
        hip = P + F(-0.008, -0.009, sg * HIP_SIDE * (1 if i == 0 else -1))
        axis = (ankles[i] - hip).normalized()
        v = knees[i] - hip
        out.append(v - axis * v.dot(axis))
    return out


# ---------- the poses (in a 1.60 m body's units; scaled to the mannequin) ----
# Every pose is a function of t from 0 to 1: a held pose moves from a
# starting position into the pose; a movement (cat-cow) goes between its two
# ends. The last frame is the pose itself, used for still pictures.
# "contacts" lists the body parts that rest on the floor; the solver moves
# the pelvis and bends the spine until all of them touch it.


def ease(t):
    return t * t * (3 - 2 * t)


def bez(a, m, b, t):
    """A curved path from a to b through m (so a hand goes around the body,
    not through it)."""
    return a * (1 - t) ** 2 + m * (2 * t * (1 - t)) + b * t * t


def mix(a, b, t):
    """Blends two pose dicts: vectors and lists of vectors are blended, the
    rest is taken from the nearer end."""
    out = {}
    for k in set(a) | set(b):
        x, y = a.get(k, b.get(k)), b.get(k, a.get(k))
        if isinstance(x, Vector):
            out[k] = x.lerp(y, t)
        elif isinstance(x, list) and x and isinstance(x[0], Vector):
            out[k] = [p.lerp(q, t) for p, q in zip(x, y)]
        else:
            out[k] = x if t < 0.5 else y
    return out


HANDS_FLOOR = ["LeftHand", "RightHand"]
SHINS = ["LeftLeg", "RightLeg"]
STAND_LEGS = dict(ankles=sym(0, 0.067, 0.10), leg_poles=sym(1, 0, 0),
                  toes=sym(0.17, 0.02, 0.11), soles="down")
CROSSED = dict(ankles=[F(0.17, 0.07, -0.10), F(0.12, 0.12, 0.12)],
               leg_poles=[F(0.3, 0.2, 1), F(0.3, 0.2, -1)],
               toes=[F(0.2, 0.05, -0.27), F(0.15, 0.1, 0.29)],
               contacts=["Hips", "LeftLeg", "RightLeg"])
ON_KNEES = dict(ankles=sym(-0.39, 0.06, 0.1), leg_poles=sym(1, -1, 0),
                toes=sym(-0.56, 0.03, 0.1), soles="up")
SUPINE = Vector((-1, 0, 0))  # lying on the back: the body's left is world right
KNEES_UP = dict(ankles=sym(-0.30, 0.07, -0.1), leg_poles=sym(0, 1, 0),
                toes=sym(-0.47, 0.03, -0.1), soles="down")


def mountain(t):
    a = dict(P=F(0, 0.834, 0), s1=d(84), s2=d(76), head=d(62),
             wrists=sym(0.06, 0.82, 0.22), arm_poles=sym(-1, 0, 0.6),
             hands=sym(0.1, -1, 0), view=(35, 6), **STAND_LEGS)
    b = dict(a, s1=d(90), s2=d(90), head=d(90),
             wrists=sym(0.03, 0.80, 0.22))
    return mix(a, b, ease(t))


def warrior_pose(t):
    a = dict(P=F(0, 0.80, 0), s1=d(90), s2=d(90), head=d(90),
             wrists=sym(0.03, 0.80, 0.22), arm_poles=sym(-1, 0, 1),
             hands=sym(0.1, -1, 0),
             ankles=[F(0.5, 0.067, 0.11), F(-0.5, 0.067, -0.11)],
             leg_poles=[F(1, 0, 0), F(1, 0, 0)],
             toes=[F(0.67, 0.02, 0.12), F(-0.4, 0.02, -0.27)],
             soles="down", view=(55, 8))
    b = dict(a, P=F(0, 0.68, 0), s2=d(93), head=d(95),
             wrists=sym(0.04, 1.72, 0.09), hands=sym(0, 1, 0),
             ankles=[F(0.55, 0.067, 0.11), F(-0.55, 0.067, -0.11)],
             toes=[F(0.72, 0.02, 0.12), F(-0.45, 0.02, -0.27)])
    k = ease(t)
    out = mix(a, b, k)
    # Arms sweep up out to the sides, not through the body.
    out["wrists"] = [bez(a["wrists"][i], F(0.1, 1.3, 0.55 * (1 - 2 * i)),
                         b["wrists"][i], k) for i in range(2)]
    return out


def side_bend(t):
    lean = lerp(-1, 1, ease(t))
    reach = F(0, 1.70 - 0.1 * abs(lean), 0.45 * lean)
    return dict(P=F(0, 0.834, 0), s1=d(90, 16 * lean), s2=d(90, 32 * lean),
                head=d(90, 30 * lean),
                wrists=[reach + F(0, 0, 0.06), reach - F(0, 0, 0.06)],
                arm_poles=sym(-0.5, 0, 1), hands=sym(0, 1, 0),
                view=(90, 6), **STAND_LEGS)


def forward_fold(t):
    legs = dict(ankles=sym(0.76, 0.07, 0.09), leg_poles=sym(0, 1, 0),
                toes=sym(0.78, 0.25, 0.1),
                contacts=["Hips", "LeftUpLeg", "RightUpLeg", "LeftLeg",
                          "RightLeg"])
    a = dict(P=F(0, 0.12, 0), s1=d(88), s2=d(92), head=d(88),
             wrists=sym(0.3, 0.2, 0.12), arm_poles=sym(-1, 0, 0.5),
             hands=sym(1, -0.4, 0), view=(18, 10), **legs)
    b = dict(a, s1=d(40), s2=d(14), head=d(-2),
             wrists=sym(0.66, 0.12, 0.1), arm_poles=sym(0, -1, 0.5),
             hands=sym(1, -0.2, 0))
    return mix(a, b, ease(t))


def child_pose(t):
    """From hands and knees, the hips sit back onto the heels, the knees slide
    apart, the chest settles between the thighs and the forehead and hands
    rest on the mat (shins, tops of the feet and knees stay on the floor)."""
    k = ease(t)
    ank = -0.41
    kx = lerp(0.10, 0.17, k)                 # knees: hip width, then apart
    knee_f = ank + math.sqrt(SHIN ** 2 - (kx - 0.07) ** 2)
    hz = lerp(0.43, 0.205, k)                # hip joint height
    dx = math.sqrt(max(THIGH ** 2 - (hz - 0.06) ** 2 - (kx - HIP_SIDE) ** 2, 0))
    P = F(knee_f - dx + 0.008, hz + 0.009, 0)
    ankles = sym(ank, 0.06, 0.07)
    knees = sym(knee_f, 0.06, kx)
    wr_f = lerp(0.42, 0.50, k)
    return dict(P=P, s1=d(lerp(11, -1, k)), s2=d(lerp(5, -8, k)),
                head=d(lerp(-20, -70, k)),
                wrists=sym(wr_f, 0.035, 0.16),
                arm_poles=[F(-1, 0, 0).lerp(F(0, 1, 0.2), k),
                           F(-1, 0, 0).lerp(F(0, 1, -0.2), k)],
                hands=sym(1, 0, 0), ankles=ankles,
                leg_poles=knee_poles(P, ankles, knees),
                toes=sym(ank - 0.17, 0.03, 0.05), soles="up", dzw=2.0,
                contacts=SHINS + HANDS_FLOOR + (["Head"] if k > 0.8 else []),
                view=(32, 10))


def cobra(t):
    legs = dict(ankles=sym(-0.75, 0.06, 0.1), leg_poles=sym(0, -1, 0),
                toes=sym(-0.9, 0.035, 0.1), soles="up")
    floor = ["LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg"] + HANDS_FLOOR
    a = dict(P=F(0, 0.10, 0), s1=d(2), s2=d(4), head=d(12),
             wrists=sym(0.32, 0.035, 0.2), arm_poles=sym(-1, 0, 0.3),
             hands=sym(1, 0, 0), contacts=floor + ["Hips", "Spine2"],
             view=(22, 10), **legs)
    b = dict(a, s1=d(10), s2=d(42), head=d(62),
             wrists=sym(0.38, 0.035, 0.19), contacts=floor + ["Hips"])
    return mix(a, b, ease(t))


def cat_cow(t):
    k = ease(t)
    return dict(P=F(0, 0.42, 0),
                s1=d(lerp(28, -6, k)), s2=d(lerp(-12, 22, k)),
                head=d(lerp(-62, 22, k)),
                wrists=sym(0.42, 0.035, 0.16), arm_poles=sym(-1, 0, 0),
                hands=sym(1, 0, 0), contacts=SHINS + HANDS_FLOOR,
                view=(20, 10), **ON_KNEES)


def bridge(t):
    """Feet flat, hip width apart and parallel, heels about a foot from the
    hips; the hips lift until the knees are over the ankles and the body is a
    ramp from the shoulders to the knees. Head, shoulders and arms stay down."""
    up = ease(t)
    ank = -0.26
    hz = lerp(0.10, 0.40, up)
    pitch = -math.degrees(math.asin(max(0.0, min(1.0, (hz - 0.11) / 0.43))))
    hf = 0.43 - 0.43 * math.cos(math.radians(pitch))   # shoulders stay put
    P = F(hf + 0.008, hz + 0.009, 0)
    ankles = sym(ank, 0.07, -0.10)
    arms = dict(wrists=sym(-0.02, 0.035, -0.22), arm_poles=sym(0, 1, 0),
                hands=sym(-1, 0, 0))
    floor = ["Head", "Spine2", "LeftFoot", "RightFoot", "LeftForeArm",
             "RightForeArm"]
    return dict(side=SUPINE, P=P,
                s1=d(0.85 * pitch), s2=d(1.1 * pitch),
                head=d(lerp(-3, 4, up)),
                ankles=ankles, leg_poles=sym(0, 1, 0),
                toes=sym(ank - 0.17, 0.03, -0.10), soles="down",
                contacts=floor + (["Hips"] if up < 0.3 else []),
                view=(20, 14), **arms)


def butterfly(t):
    k = 0.5 - 0.5 * math.cos(t * math.pi)  # knees float up, settle down
    return dict(P=F(0, 0.12, 0), s1=d(86), s2=d(90), head=d(84),
                wrists=sym(0.33, 0.12, 0.07), arm_poles=sym(0, -0.3, 1),
                ankles=sym(0.30, 0.07, 0.04),
                leg_poles=sym(0.2, lerp(0.8, 0.1, k), 1),
                toes=sym(0.42, 0.04, 0.02),
                contacts=["Hips", "LeftFoot", "RightFoot"], view=(40, 16))


LYING = ["Head", "Spine2", "Hips", "LeftForeArm", "RightForeArm"]


def supine_twist(t):
    arms = dict(wrists=sym(0.40, 0.035, -0.6), arm_poles=sym(0, -0.3, -1),
                hands=sym(0, 0, -1))
    a = dict(side=SUPINE, P=F(0, 0.0, 0), s1=d(0), s2=d(0), head=d(0),
             contacts=LYING + HANDS_FLOOR, view=(28, 52), **arms, **KNEES_UP)
    b = dict(a, face=F(0, 1, -0.6),
             ankles=[F(-0.33, 0.12, 0.17), F(-0.31, 0.07, 0.24)],
             leg_poles=[F(0.5, -0.1, 1), F(0.5, 0.1, 1)],
             toes=[F(-0.47, 0.1, 0.2), F(-0.45, 0.05, 0.27)], soles=None)
    return mix(a, b, ease(t))


def legs_up_wall(t):
    """Lying on the back with the hips near the wall; the feet walk up the
    wall until the legs rest against it. The wall is drawn at the back of
    the legs (wall=True)."""
    k = ease(t)
    arms = dict(wrists=sym(0.12, 0.03, -0.62), arm_poles=sym(0, -0.3, -1),
                hands=sym(0.2, 0, -1))
    a = dict(ankles=sym(-0.10, 0.45, -0.10), toes=sym(-0.02, 0.50, -0.10))
    b = dict(ankles=sym(-0.13, 0.87, -0.10), toes=sym(-0.03, 0.94, -0.10))
    return dict(side=SUPINE, P=F(0, 0.0, 0), s1=d(0), s2=d(0), head=d(-2),
                contacts=LYING + HANDS_FLOOR, view=(42, 10), wall=True,
                leg_poles=sym(1, 0.2, 0), soles=None,
                ankles=[x.lerp(y, k) for x, y in zip(a["ankles"], b["ankles"])],
                toes=[x.lerp(y, k) for x, y in zip(a["toes"], b["toes"])],
                **arms)


def rest_pose(t):
    arms = dict(wrists=sym(0.02, 0.035, -0.38), arm_poles=sym(0, 1, 0),
                hands=sym(-1, 0, -0.3))
    a = dict(side=SUPINE, P=F(0, 0.0, 0), s1=d(0), s2=d(0), head=d(-2),
             contacts=LYING + HANDS_FLOOR, view=(28, 44), **arms, **KNEES_UP)
    b = dict(a, ankles=sym(-0.78, 0.07, -0.13), leg_poles=sym(0, 1, 0),
             toes=sym(-0.8, 0.24, -0.22), soles=None,
             contacts=LYING + HANDS_FLOOR + SHINS)
    return mix(a, b, ease(t))


def neck_release(t):
    tilt = lerp(-34, 34, ease(t))
    return dict(P=F(0, 0.12, 0), s1=d(90), s2=d(90, tilt * 0.15),
                head=d(90, tilt),
                wrists=sym(0.21, 0.17, 0.27), arm_poles=sym(-0.3, 0.2, 1),
                hands=sym(1, -0.3, 0), view=(90, 6), **CROSSED)


def chest_opener(t):
    a = dict(P=F(0, 0.12, 0), s1=d(90), s2=d(90), head=d(90),
             wrists=sym(0.21, 0.17, 0.27), arm_poles=sym(-0.3, 0.2, 1),
             hands=sym(1, -0.3, 0), view=(20, 8), **CROSSED)
    b = dict(a, s1=d(95), s2=d(102), head=d(100),
             wrists=sym(-0.24, 0.24, 0.03), arm_poles=sym(-0.3, 0, 1),
             hands=sym(0, -1, 0))
    k = ease(t)
    out = mix(a, b, k)
    out["wrists"] = [bez(a["wrists"][i], F(0, 0.3, 0.42 * (1 - 2 * i)),
                         b["wrists"][i], k) for i in range(2)]
    return out


def seated_twist(t):
    k = ease(t)
    turn = math.radians(-35 * k)  # the chest turns to the right
    a_w = sym(0.21, 0.17, 0.27)
    b_w = [F(0.18, 0.27, -0.14), F(-0.22, 0.08, -0.2)]
    wrists = [bez(a_w[0], F(0.3, 0.3, 0.05), b_w[0], k),
              bez(a_w[1], F(0.0, 0.15, -0.4), b_w[1], k)]
    return dict(P=F(0, 0.12, 0), s1=d(90), s2=d(90), head=d(90),
                chest_side=Vector((math.cos(turn), -math.sin(turn), 0)),
                face=Vector((-math.sin(turn), math.cos(turn), 0)) * -1,
                wrists=wrists,
                arm_poles=[F(0.5, 0, 1).lerp(F(-0.3, 0.2, 1), 1 - k),
                           F(-1, 0, -0.5).lerp(F(-0.3, 0.2, -1), 1 - k)],
                view=(60, 10), **CROSSED)


POSES = {
    "mountain_pose": mountain, "forward_fold": forward_fold,
    "child_pose": child_pose, "cobra": cobra, "butterfly": butterfly,
    "supine_twist": supine_twist, "legs_up_wall": legs_up_wall,
    "rest_pose": rest_pose, "chest_opener": chest_opener,
    "warrior_pose": warrior_pose, "seated_twist": seated_twist,
    "cat_cow": cat_cow, "bridge": bridge, "neck_release": neck_release,
    "side_bend": side_bend,
}
STATIC = POSES  # every pose is shown in motion
MOVES = {}


# ---------- scene ----------

def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in new if o.type == "ARMATURE")
    body = max((o for o in new if o.type == "MESH" and o.find_armature() == arm),
               key=lambda o: len(o.data.vertices))
    for o in new:
        if o.type == "MESH" and o.find_armature() is None:
            bpy.data.objects.remove(o)  # helper spheres from the export
    dummy = bpy.data.materials.new("dummy")
    dummy.use_nodes = True
    b = dummy.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.66, 0.66, 0.74, 1)
    b.inputs["Roughness"].default_value = 0.36
    b.inputs["Coat Weight"].default_value = 0.35
    b.inputs["Coat Roughness"].default_value = 0.2
    b.inputs["Subsurface Weight"].default_value = 0.08
    b.inputs["Subsurface Scale"].default_value = 0.01
    for o in bpy.data.objects:
        if o.type == "MESH" and o.find_armature() == arm:
            o.data.materials.clear()
            o.data.materials.append(dummy)
    rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
    return arm, body, rest


def setup_scene():
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = int(os.environ.get("SAMPLES", 48))
    s.cycles.use_adaptive_sampling = True
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 6
    s.render.film_transparent = True
    s.render.resolution_x = SIZE
    s.render.resolution_y = SIZE
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "AgX"
    try:
        s.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        pass
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.05, 0.055, 0.12, 1)
    bg.inputs[1].default_value = 0.6
    s.world = world

    def area(name, loc, energy, size, color):
        L = bpy.data.lights.new(name, "AREA")
        L.energy, L.size, L.color = energy, size, color
        o = bpy.data.objects.new(name, L)
        s.collection.objects.link(o)
        o.location = loc
        o.rotation_euler = (Vector((0, 0, 0.6)) - Vector(loc)).to_track_quat(
            "-Z", "Y").to_euler()
        return o

    area("key", (2.2, -2.6, 3.2), 300, 2.4, (1.0, 0.96, 0.92))
    area("fill", (-2.8, -1.2, 1.6), 80, 3.0, (0.82, 0.86, 1.0))
    area("rim", (-0.6, 2.8, 2.6), 260, 1.6, (0.72, 0.78, 1.0))

    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    co = bpy.data.objects.new("cam", cam)
    s.collection.objects.link(co)
    s.camera = co

    mat = bpy.data.materials.new("mat")
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.035, 0.035, 0.085, 1)
    b.inputs["Roughness"].default_value = 0.85
    bpy.ops.mesh.primitive_cube_add(size=1)
    mo = bpy.context.object
    mo.name = "mat"
    mo.data.materials.append(mat)
    bev = mo.modifiers.new("bevel", "BEVEL")
    bev.width, bev.segments = 0.008, 3

    bpy.ops.mesh.primitive_plane_add(size=20, location=(0, 0, -0.013))
    sc = bpy.context.object
    sc.is_shadow_catcher = True

    wm = bpy.data.materials.new("wall")
    wm.use_nodes = True
    wb = wm.node_tree.nodes["Principled BSDF"]
    wb.inputs["Base Color"].default_value = (0.03, 0.034, 0.08, 1)
    wb.inputs["Roughness"].default_value = 0.9
    bpy.ops.mesh.primitive_cube_add(size=1)
    wall = bpy.context.object
    wall.name = "wall"
    wall.data.materials.append(wm)
    wall.hide_render = True
    return co, mo, wall


# ---------- posing ----------

def frame_from(y, f):
    """3x3 matrix with columns y, f, y x f (f made perpendicular to y)."""
    y = y.normalized()
    f = (f - y * f.dot(y))
    if f.length < 1e-6:
        f = Vector((0, 0, 1)) - y * y.z
    f.normalize()
    return Matrix((y, f, y.cross(f))).transposed()


class Rig:
    def __init__(self, arm, body, rest):
        self.arm, self.body, self.rest = arm, body, rest
        self.pb = arm.pose.bones

    def reset(self):
        for p in self.pb:
            p.matrix_basis = Matrix.Identity(4)
        self.arm.location = (0, 0, 0)
        bpy.context.view_layer.update()

    def head(self, name):
        return self.pb[name].head.copy()

    def aim(self, name, direction, ref_rest, ref_new):
        """Turns bone [name] (about its head) so that it points along
        [direction], with the rest-pose vector [ref_rest] turned to
        [ref_new] around it."""
        R = self.rest[name]
        y_rest = (R.to_3x3() @ Vector((0, 1, 0))).normalized()
        A = frame_from(y_rest, ref_rest)
        B = frame_from(direction, ref_new)
        rot = B @ A.transposed()
        M = (rot @ R.to_3x3()).to_4x4()
        M.translation = self.pb[name].head
        self.pb[name].matrix = M
        bpy.context.view_layer.update()

    def limb(self, upper, lower, end, target, pole, end_dir, rest_pole):
        a = self.head(upper)
        l1 = (self.rest[lower].translation - self.rest[upper].translation).length
        l2 = (self.rest[end].translation - self.rest[lower].translation).length
        v = target - a
        dist = min(v.length, l1 + l2 - 1e-4)
        axis = v.normalized()
        x = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
        h = math.sqrt(max(l1 * l1 - x * x, 0))
        pp = pole - axis * pole.dot(axis)
        pp.normalize()
        joint = a + axis * x + pp * h
        wrist = joint + (a + axis * dist - joint).normalized() * l2
        up_dir = joint - a
        lo_dir = wrist - joint
        # The plane of the limb: from the rest pose, and from the new joint.
        r_up = (self.rest[lower].translation - self.rest[upper].translation)
        r_lo = (self.rest[end].translation - self.rest[lower].translation)
        n_rest = r_up.cross(rest_pole)
        n_new = up_dir.cross(pp)
        self.aim(upper, up_dir, n_rest, n_new)
        self.aim(lower, lo_dir, n_rest, n_new)
        if end_dir is not None:
            self.aim(end, end_dir, n_rest, n_new)
        return n_rest, n_new

    def pose(self, spec, scale):
        self.reset()
        side = spec.get("side", Vector((1, 0, 0)))
        chest_side = spec.get("chest_side", side)
        s1, s2, hd = spec["s1"], spec["s2"], spec["head"]
        dz, a1, a2, dw, da = spec.get("adj", (0.0,) * 5)
        # The solver's small corrections: pelvis height, and how much the
        # lower and upper spine bend, about the body's side-to-side axis.
        s1 = Matrix.Rotation(math.radians(a1), 3, side) @ s1
        s2 = Matrix.Rotation(math.radians(a1 + a2), 3, chest_side) @ s2
        hd = Matrix.Rotation(math.radians(a1 + a2), 3, chest_side) @ hd
        P = spec["P"] * scale + Vector((0, 0, dz))
        hips = self.pb["Hips"]
        M = hips.matrix.copy()
        M.translation = P
        hips.matrix = M
        bpy.context.view_layer.update()
        X = Vector((1, 0, 0))
        mid = (s1 + s2).normalized()
        self.aim("Hips", s1, X, side)
        self.aim("Spine", s1, X, side)
        self.aim("Spine1", mid, X, (side + chest_side).normalized())
        self.aim("Spine2", s2, X, chest_side)
        neck = (s2 + hd).normalized()
        self.aim("Neck", neck, X, chest_side)
        face = spec.get("face")
        if face is not None:
            self.aim("Head", hd, Vector((0, -1, 0)), face)
        else:
            self.aim("Head", hd, X, chest_side)
        k = scale
        hands = spec.get("hands", [None, None])
        for i, s in enumerate(("Left", "Right")):
            wrist = spec["wrists"][i] * k
            if wrist.z < 0.12:  # a hand on the floor: the solver may raise it
                wrist = wrist + Vector((0, 0, dw))
            self.limb(f"{s}Arm", f"{s}ForeArm", f"{s}Hand",
                      wrist, spec["arm_poles"][i],
                      hands[i], Vector((0, 1, 0)))
            ankle = spec["ankles"][i] * k
            if ankle.z < 0.15:  # likewise a foot or shin on the floor
                ankle = ankle + Vector((0, 0, da))
            n_rest, n_new = self.limb(f"{s}UpLeg", f"{s}Leg", f"{s}Foot", ankle,
                                      spec["leg_poles"][i], None,
                                      Vector((0, -1, 0)))
            toe = spec["toes"][i] * k
            soles = spec.get("soles")
            if soles in ("down", "up"):
                # A foot on the floor keeps its sole flat (down), or for
                # kneeling and lying face down, the top of the foot (up).
                down = Vector((0, 0, -1))
                self.aim(f"{s}Foot", toe - self.head(f"{s}Foot"), down,
                         down if soles == "down" else -down)
            else:
                self.aim(f"{s}Foot", toe - self.head(f"{s}Foot"), n_rest,
                         n_new)

    def ground(self):
        dg = bpy.context.evaluated_depsgraph_get()
        ev = self.body.evaluated_get(dg)
        me = ev.to_mesh()
        co = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        ev.to_mesh_clear()
        co = co.reshape(-1, 3)
        W = np.array(self.body.matrix_world)
        pts = co @ W[:3, :3].T + W[:3, 3]
        self.arm.location.z -= pts[:, 2].min()
        bpy.context.view_layer.update()
        return pts - np.array([0, 0, pts[:, 2].min()])


def contact_groups(body):
    """Vertex indices for each bone, from the skin weights (a hand includes
    its fingers)."""
    n = len(body.data.vertices)
    names = {g.index: g.name for g in body.vertex_groups}
    groups = {}
    for v in body.data.vertices:
        for g in v.groups:
            if g.weight >= 0.5:
                name = names[g.group]
                for key in ("LeftHand", "RightHand"):
                    if name.startswith(key):
                        name = key
                groups.setdefault(name, []).append(v.index)
    return {k: np.array(v) for k, v in groups.items()}, n


def solve(rig, spec, scale, groups, start):
    """Moves the pelvis and bends the spine a little until every body part
    in spec["contacts"] rests on the floor."""
    contacts = spec.get("contacts") or []
    if not contacts:
        rig.pose(spec, scale)
        return (0.0,) * 5, rig.ground()
    idx = [groups[c] for c in contacts if c in groups]

    def cost(x):
        rig.pose(dict(spec, adj=tuple(x)), scale)
        pts = rig.ground()
        c = sum(float(pts[i, 2].min()) ** 2 for i in idx)
        c += 2e-6 * (x[1] ** 2 + x[2] ** 2)
        c += 1e-5 * sum((a - b) ** 2 for a, b in zip(x[1:3], start[1:3]))
        c += 1e-3 * (x[3] ** 2 + x[4] ** 2)
        c += spec.get("dzw", 0.0) * x[0] ** 2
        return c

    x = list(start)
    best = cost(x)
    steps = [0.06, 8.0, 8.0, 0.03, 0.03]
    limits = [(-0.3, 0.3), (-30, 30), (-30, 30), (-0.04, 0.15), (-0.04, 0.15)]
    while steps[0] > 0.003:
        improved = False
        for j in range(5):
            for sgn in (1, -1):
                y = list(x)
                y[j] = min(max(y[j] + sgn * steps[j], limits[j][0]),
                           limits[j][1])
                c = cost(y)
                if c < best - 1e-9:
                    best, x, improved = c, y, True
        if not improved:
            steps = [st / 2 for st in steps]
    rig.pose(dict(spec, adj=tuple(x)), scale)
    pts = rig.ground()
    gaps = {c: round(float(pts[groups[c], 2].min()), 3)
            for c in contacts if c in groups}
    print("SOLVED", [round(v, 3) for v in x], gaps, flush=True)
    return tuple(x), pts


def camera_for(cam, pts_list, view):
    yaw, pitch = map(math.radians, view)
    # Direction from the body to the camera, in the character's frame.
    to_cam = F(math.cos(pitch) * math.sin(yaw), math.sin(pitch),
               math.cos(pitch) * math.cos(yaw))
    to_cam.normalize()
    rot = to_cam.to_track_quat("Z", "Y")
    right = rot @ Vector((1, 0, 0))
    up = rot @ Vector((0, 1, 0))
    allp = np.vstack(pts_list)
    u = allp @ np.array(right)
    v = allp @ np.array(up)
    lo = np.array([u.min(), v.min() - 0.06])
    hi = np.array([u.max(), v.max()])
    centre3 = Vector(right) * ((lo[0] + hi[0]) / 2) + Vector(up) * (
        (lo[1] + hi[1]) / 2)
    cam.data.ortho_scale = float(max(hi - lo)) * 1.14
    cam.location = centre3 + to_cam * 8
    cam.rotation_euler = rot.to_euler()
    cam.data.clip_end = 30


def place_wall(wall, pts, on):
    """A wall touching the back of the legs: the mat stops at its foot."""
    wall.hide_render = not on
    if not on:
        return None
    legs = pts[pts[:, 2] > 0.35]
    y = float(legs[:, 1].max()) + 0.004
    top = float(pts[:, 2].max()) + 0.12
    wall.scale = (1.5, 0.05, top)
    wall.location = (float(pts[:, 0].mean()), y + 0.025, top / 2 - 0.013)
    return y


def place_mat(mat, pts_list, y_max=None):
    allp = np.vstack(pts_list)
    x0, y0 = allp[:, 0].min() - 0.15, allp[:, 1].min() - 0.15
    x1, y1 = allp[:, 0].max() + 0.15, allp[:, 1].max() + 0.15
    if y_max is not None:
        y1 = y_max
    w = max(x1 - x0, 0.62)
    h = max(y1 - y0, 0.62)
    mat.scale = (w, h, 0.012)
    mat.location = ((x0 + x1) / 2, (y0 + y1) / 2, -0.006)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    glb, out = argv[:2]
    wanted = argv[2:] or list(POSES)
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cam, mat, wall = setup_scene()
    rig = Rig(*load(glb))
    groups, _ = contact_groups(rig.body)
    scale = 1.66 / 1.60
    for name in wanted:
        fn = POSES[name]
        n = int(os.environ.get("FRAMES", FRAMES))
        specs = [fn(i / max(n - 1, 1)) for i in range(n)]
        pts, adj = [], (0.0,) * 5
        for i, s in enumerate(specs):
            adj, p = solve(rig, s, scale, groups, adj)
            specs[i] = dict(s, adj=adj)
            pts.append(p)
        view = specs[0]["view"]
        if os.environ.get("VIEW"):  # debugging: VIEW="yaw,pitch"
            view = tuple(float(v) for v in os.environ["VIEW"].split(","))
        camera_for(cam, pts, view)
        wall_y = place_wall(wall, pts[-1], bool(specs[0].get("wall")))
        place_mat(mat, pts, wall_y)
        for i, s in enumerate(specs):
            rig.pose(s, scale)
            rig.ground()
            bpy.context.scene.render.filepath = os.path.join(out, f"{name}_{i}.png")
            bpy.ops.render.render(write_still=True)
            print("RENDERED", name, i, flush=True)


if __name__ == "__main__":
    main()
