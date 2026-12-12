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

FRAMES = 10  # frames for a movement, one way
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


# ---------- the poses (female units; scaled for the man) ----------

STAND_LEGS = dict(ankles=sym(0, 0.067, 0.10), leg_poles=sym(1, 0, 0),
                  toes=sym(0.17, 0.02, 0.11))
CROSSED = dict(ankles=[F(0.17, 0.07, -0.10), F(0.12, 0.12, 0.12)],
               leg_poles=[F(0.3, 0.2, 1), F(0.3, 0.2, -1)],
               toes=[F(0.2, 0.05, -0.27), F(0.15, 0.1, 0.29)])


def mountain(t):
    return dict(char="m", P=F(0, 0.834, 0), s1=d(90), s2=d(90), head=d(90),
                wrists=sym(0.04, 0.80, 0.22), arm_poles=sym(-1, 0, 0.6),
                hands=sym(0.1, -1, 0),
                view=(35, 6), **STAND_LEGS)


def forward_fold(t):
    return dict(char="f", P=F(0, 0.12, 0), s1=d(40), s2=d(14), head=d(-2),
                wrists=sym(0.66, 0.12, 0.1), arm_poles=sym(0, -1, 0.5),
                hands=sym(1, -0.2, 0),
                ankles=sym(0.76, 0.07, 0.09), leg_poles=sym(0, 1, 0),
                toes=sym(0.78, 0.25, 0.1), view=(18, 10))


def cat_cow(t):
    return dict(char="f", P=F(0, 0.42, 0),
                s1=d(lerp(28, -6, t)), s2=d(lerp(-12, 22, t)),
                head=d(lerp(-62, 22, t)),
                wrists=sym(0.42, 0.04, 0.16), arm_poles=sym(-1, 0, 0),
                hands=sym(1, 0, 0),
                ankles=sym(-0.39, 0.06, 0.1), leg_poles=sym(1, -1, 0),
                toes=sym(-0.56, 0.03, 0.1), view=(20, 10))


def child_pose(t):
    return dict(char="f", P=F(0, 0.20, 0), s1=d(-4), s2=d(-24), head=d(-55),
                wrists=sym(0.86, 0.04, 0.14), arm_poles=sym(0, 1, 0.2),
                hands=sym(1, 0, 0),
                ankles=sym(-0.03, 0.05, 0.09), leg_poles=sym(1, -0.2, 0),
                toes=sym(-0.2, 0.03, 0.08), view=(22, 12))


def cobra(t):
    return dict(char="f", P=F(0, 0.10, 0), s1=d(10), s2=d(42), head=d(62),
                wrists=sym(0.38, 0.04, 0.19), arm_poles=sym(-1, 0, 0.3),
                hands=sym(1, 0, 0),
                ankles=sym(-0.75, 0.06, 0.1), leg_poles=sym(0, -1, 0),
                toes=sym(-0.9, 0.035, 0.1), view=(22, 10))


SUPINE = Vector((-1, 0, 0))  # lying on the back: the body's left is world right


def bridge(t):
    up = 1 - t  # starts lifted, lowers, lifts again
    return dict(char="f", side=SUPINE, P=F(0, lerp(0.10, 0.38, up), 0),
                s1=d(lerp(-2, -32, up)), s2=d(lerp(0, -18, up)), head=d(-3),
                wrists=sym(-0.05, 0.04, -0.22), arm_poles=sym(0, 1, 0),
                hands=sym(-1, 0, 0),
                ankles=sym(-0.42, 0.07, -0.11), leg_poles=sym(0, 1, 0),
                toes=sym(-0.25, 0.03, -0.11), view=(20, 14))


def butterfly(t):
    return dict(char="f", P=F(0, 0.12, 0), s1=d(86), s2=d(90), head=d(84),
                wrists=sym(0.33, 0.12, 0.07), arm_poles=sym(0, -0.3, 1),
                ankles=sym(0.30, 0.07, 0.04), leg_poles=sym(0.2, 0.3, 1),
                toes=sym(0.42, 0.04, 0.02), view=(40, 16))


def supine_twist(t):
    return dict(char="f", side=SUPINE, P=F(0, 0.10, 0), s1=d(0), s2=d(0),
                head=d(0), face=F(0, 1, -0.6),
                wrists=sym(0.40, 0.04, -0.56), arm_poles=sym(0, 1, 0),
                hands=sym(0, 0, -1),
                ankles=[F(-0.33, 0.12, 0.17), F(-0.31, 0.07, 0.24)],
                leg_poles=[F(0.5, -0.1, 1), F(0.5, 0.1, 1)],
                toes=[F(-0.47, 0.1, 0.2), F(-0.45, 0.05, 0.27)],
                view=(28, 52))


def legs_up_wall(t):
    # The pelvis is set low; grounding lifts the body until the back
    # rests on the mat, so it lies flat rather than hovering.
    return dict(char="f", side=SUPINE, P=F(0, 0.0, 0), s1=d(0), s2=d(0),
                head=d(-2), wrists=sym(0.12, 0.03, -0.62),
                arm_poles=sym(0, -0.3, -1), hands=sym(0.2, 0, -1),
                ankles=sym(-0.2, 0.76, -0.08), leg_poles=sym(-1, 0, 0),
                toes=sym(-0.16, 0.94, -0.09), view=(20, 12))


def rest_pose(t):
    return dict(char="f", side=SUPINE, P=F(0, 0.10, 0), s1=d(0), s2=d(0),
                head=d(-2), wrists=sym(0.02, 0.04, -0.36),
                arm_poles=sym(0, 1, 0), hands=sym(-1, 0, -0.3),
                ankles=sym(-0.78, 0.07, -0.13), leg_poles=sym(0, 1, 0),
                toes=sym(-0.8, 0.24, -0.22), view=(28, 44))


def neck_release(t):
    tilt = lerp(-34, 34, t)
    return dict(char="m", P=F(0, 0.12, 0), s1=d(90), s2=d(90, tilt * 0.15),
                head=d(90, tilt),
                wrists=sym(0.21, 0.17, 0.27), arm_poles=sym(-0.3, 0.2, 1),
                hands=sym(1, -0.3, 0), view=(90, 6), **CROSSED)


def chest_opener(t):
    return dict(char="m", P=F(0, 0.12, 0), s1=d(95), s2=d(102), head=d(100),
                wrists=sym(-0.24, 0.24, 0.03), arm_poles=sym(-0.3, 0, 1),
                hands=sym(0, -1, 0), view=(20, 8), **CROSSED)


def seated_twist(t):
    turn = math.radians(-35)  # chest turns to the right
    chest_side = Vector((math.cos(turn), -math.sin(turn), 0))
    return dict(char="m", P=F(0, 0.12, 0), s1=d(90), s2=d(90), head=d(90),
                chest_side=chest_side,
                face=Vector((math.sin(turn), -math.cos(turn), 0)) * -1,
                wrists=[F(0.18, 0.27, -0.14), F(-0.22, 0.08, -0.2)],
                arm_poles=[F(0.5, 0, 1), F(-1, 0, -0.5)],
                view=(60, 10), **CROSSED)


def side_bend(t):
    lean = lerp(-1, 1, t)
    reach = F(0, 1.70 - 0.1 * abs(lean), 0.45 * lean)
    return dict(char="m", P=F(0, 0.834, 0), s1=d(90, 16 * lean),
                s2=d(90, 32 * lean), head=d(90, 30 * lean),
                wrists=[reach + F(0, 0, 0.06), reach - F(0, 0, 0.06)],
                arm_poles=sym(-0.5, 0, 1), hands=sym(0, 1, 0),
                view=(90, 6), **STAND_LEGS)


def warrior_pose(t):
    return dict(char="m", P=F(0, 0.68, 0), s1=d(90), s2=d(93), head=d(95),
                wrists=sym(0.04, 1.72, 0.09), arm_poles=sym(-1, 0, 1),
                hands=sym(0, 1, 0),
                ankles=[F(0.55, 0.067, 0.11), F(-0.55, 0.067, -0.11)],
                leg_poles=[F(1, 0, 0), F(1, 0, 0)],
                toes=[F(0.72, 0.02, 0.12), F(-0.45, 0.02, -0.27)],
                view=(55, 8))


STATIC = {
    "mountain_pose": mountain, "forward_fold": forward_fold,
    "child_pose": child_pose, "cobra": cobra, "butterfly": butterfly,
    "supine_twist": supine_twist, "legs_up_wall": legs_up_wall,
    "rest_pose": rest_pose, "chest_opener": chest_opener,
    "warrior_pose": warrior_pose, "seated_twist": seated_twist,
}
MOVES = {"cat_cow": cat_cow, "bridge": bridge, "neck_release": neck_release,
         "side_bend": side_bend}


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
    return co, mo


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
        P = spec["P"] * scale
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
            self.limb(f"{s}Arm", f"{s}ForeArm", f"{s}Hand",
                      spec["wrists"][i] * k, spec["arm_poles"][i],
                      hands[i], Vector((0, 1, 0)))
            ankle = spec["ankles"][i] * k
            n_rest, n_new = self.limb(f"{s}UpLeg", f"{s}Leg", f"{s}Foot", ankle,
                                      spec["leg_poles"][i], None,
                                      Vector((0, -1, 0)))
            toe = spec["toes"][i] * k
            self.aim(f"{s}Foot", toe - self.head(f"{s}Foot"), n_rest, n_new)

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


def place_mat(mat, pts_list):
    allp = np.vstack(pts_list)
    x0, y0 = allp[:, 0].min() - 0.15, allp[:, 1].min() - 0.15
    x1, y1 = allp[:, 0].max() + 0.15, allp[:, 1].max() + 0.15
    w = max(x1 - x0, 0.62)
    h = max(y1 - y0, 0.62)
    mat.scale = (w, h, 0.012)
    mat.location = ((x0 + x1) / 2, (y0 + y1) / 2, -0.006)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    glb, out = argv[:2]
    wanted = argv[2:] or [*STATIC, *MOVES]
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cam, mat = setup_scene()
    rig = Rig(*load(glb))
    scale = 1.66 / 1.60
    for name in wanted:
        fn = STATIC.get(name) or MOVES[name]
        n = 1 if name in STATIC else FRAMES
        specs = [fn(i / max(n - 1, 1)) for i in range(n)]
        pts = []
        for s in specs:
            rig.pose(s, scale)
            pts.append(rig.ground())
        camera_for(cam, pts, specs[0]["view"])
        place_mat(mat, pts)
        for i, s in enumerate(specs):
            rig.pose(s, scale)
            rig.ground()
            bpy.context.scene.render.filepath = os.path.join(out, f"{name}_{i}.png")
            bpy.ops.render.render(write_still=True)
            print("RENDERED", name, i, flush=True)


if __name__ == "__main__":
    main()
