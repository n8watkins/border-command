"""Turns the Rocketbox cast and moves into Godot models that share one skeleton. Run in Blender:
blender -b --factory-startup -P build_people.py -- <walk dir> <person or "moves:a,b,c">...
Bodies stand at the origin and face -Z in Godot. Moves play in place; data/moves_<n>.json holds each one's ground speed."""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "assets-src", "rocketbox", "Assets")
WALK, *JOBS = sys.argv[sys.argv.index("--") + 1 :]
CAST = json.load(open(os.path.join(HERE, "cast.json")))
TURN = Matrix.Rotation(math.pi, 4, "Z")  # they are modeled facing -Y in Blender; -Z in Godot is +Y here
LOOPS = {"idle", "idle_f", "nervous", "nervous_f", "walk", "walk_f", "jog", "jog_f", "talk", "talk_f", "listen", "listen_f", "crouch"}


def find(name):
    for d, _, fs in os.walk(SRC):
        if name in fs:
            return os.path.join(d, name)
    raise SystemExit("missing " + name)


def load(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=find(name))
    return next(o for o in bpy.data.objects if o.type == "ARMATURE")


def short(n):
    return n.split(" ", 1)[1] if n.startswith("Bip0") else n


def body(model):
    """The character with clean transforms, bone names without the prefix, and no animation."""
    arm = load(model + ".fbx")
    for o in list(bpy.data.objects):
        o.animation_data_clear()
        if o.type == "EMPTY":
            bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix()
    bpy.context.view_layer.update()
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for m in meshes:
        w = m.matrix_world.copy()
        m.parent = None
        m.data.transform(TURN @ w)
        m.matrix_world = Matrix()
    arm.data.transform(TURN @ arm.matrix_world)
    arm.matrix_world = Matrix()
    for b in arm.data.bones:
        old = b.name
        b.name = short(old)
        for m in meshes:
            if old in m.vertex_groups:
                m.vertex_groups[old].name = b.name
    for m in meshes:
        m.parent = arm
        for mod in m.modifiers:
            if mod.type == "ARMATURE":
                mod.object = arm
    arm.name = "Rig"
    return arm, meshes


def export(path, anim):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_image_format="NONE", export_materials="EXPORT",
        export_animations=anim, export_animation_mode="ACTIONS", export_force_sampling=False, export_optimize_animation_size=False,
        export_def_bones=False, export_yup=True, export_tangents=False)


def cut(mesh, keep):
    """A copy of the mesh with only the faces whose corners pass keep(strongest bone)."""
    names = {g.index: g.name for g in mesh.vertex_groups}
    strong = [names[max(v.groups, key=lambda g: g.weight).group] if v.groups else "" for v in mesh.data.vertices]
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    bm.verts.ensure_lookup_table()
    drop = [f for f in bm.faces if not all(keep(strong[v.index]) for v in f.verts)]
    bmesh.ops.delete(bm, geom=drop, context="FACES")
    bm.to_mesh(mesh.data)
    bm.free()


def person(who):
    arm, meshes = body(CAST["people"].get(who, CAST["people"]["ortiz"])["model"])
    for i, m in enumerate(meshes):
        m.name = "Body" if i == 0 else f"Body{i}"
        for s in m.data.materials:
            s.name = s.name.split("_")[1]
    if who == "you":  # what the vest camera can see of yourself: no head, no neck
        face = {b.name for b in arm.data.bones["Head"].children_recursive} | {"Head", "Neck"}  # the arms hang off the neck too
        for m in meshes:
            cut(m, lambda n: n not in face)
    toe = next(b for b in arm.data.bones if b.name.startswith("L Toe"))
    assert (toe.head_local - arm.data.bones["L Foot"].head_local).y > 0, "faces the wrong way"
    top = max(v.co.z for m in meshes for v in m.data.vertices)
    export(os.path.join(WALK, "models", "people", who + ".glb"), False)
    print("MADE", who, "height %.2f" % top, "tris", sum(len(p.vertices) - 2 for m in meshes for p in m.data.polygons))


def moves(names):
    # world rotation of every bone in every frame, read from the captured files
    caught = {}
    for n in names:
        arm = load(CAST["moves"][n] + ".max.fbx")
        act = arm.animation_data.action
        a, b = int(act.frame_range[0]), int(act.frame_range[1])
        step = 1 if b - a < 80 else 2
        frames = []
        for f in range(a, b + 1, step):
            bpy.context.scene.frame_set(f)
            w = TURN @ arm.matrix_world
            frames.append({short(p.name): (w @ p.matrix) for p in arm.pose.bones if not p.name.endswith("Nub")})
        caught[n] = ([{k: (m.to_quaternion(), m.to_translation()) for k, m in fr.items()} for fr in frames], step)
    arm, meshes = body(CAST["people"]["ortiz"]["model"])
    for m in meshes:
        bpy.data.objects.remove(m)
    info = {}
    rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
    arm.animation_data_create()
    fps = bpy.context.scene.render.fps = 30
    for n, (frames, step) in caught.items():
        p = [fr["Pelvis"][1] for fr in frames]
        dur = (len(frames) - 1) * step / fps
        drift = (p[-1] - p[0]) if n.split("_")[0] in ("walk", "jog") else Vector()
        drift.z = 0
        mid = sum((q - drift * (i / (len(p) - 1)) for i, q in enumerate(p)), Vector()) / len(p)
        info[n] = {"speed": round(drift.length / dur, 3), "len": round(dur, 3), "hip": round(rest["Pelvis"].to_translation().z, 4),
            "away": [round(mid.x, 3), round(mid.y, 3)], "heading": round(math.degrees(math.atan2(drift.x, drift.y))) if drift.length > 0.1 else 0}
        act = bpy.data.actions.new(n)
        for b in arm.data.bones:
            if b.name not in frames[0]:
                continue
            keys = []
            last = None
            for fr in frames:
                q = fr[b.name][0]
                local = (fr[b.parent.name][0].inverted() @ q) if b.parent and b.parent.name in fr else q
                r = (rest[b.parent.name].inverted() @ rest[b.name]) if b.parent else rest[b.name]
                k = r.to_quaternion().inverted() @ local
                if last and last.dot(k) < 0:
                    k.negate()
                last = k
                keys.append(k)
            path = f'pose.bones["{b.name}"].'
            for c in range(4):
                fc = act.fcurves.new(path + "rotation_quaternion", index=c, action_group=b.name)
                fc.keyframe_points.add(len(keys))
                fc.keyframe_points.foreach_set("co", [v for i, k in enumerate(keys) for v in (i * step, k[c])])
                for kp in fc.keyframe_points:
                    kp.interpolation = "LINEAR"
            if b.name == "Pelvis":
                inv = rest["Pelvis"].inverted()
                loc = [inv @ (q - drift * (i / (len(p) - 1)) - Vector((mid.x, mid.y, 0))) for i, q in enumerate(p)]
                for c in range(3):
                    fc = act.fcurves.new(path + "location", index=c, action_group=b.name)
                    fc.keyframe_points.add(len(loc))
                    fc.keyframe_points.foreach_set("co", [v for i, k in enumerate(loc) for v in (i * step, k[c])])
                    for kp in fc.keyframe_points:
                        kp.interpolation = "LINEAR"
        act.use_fake_user = True
        t = arm.animation_data.nla_tracks.new()
        t.name = n
        t.strips.new(n, 0, act)
        print("MOVE", n, info[n])
    tag = names[0]
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(WALK, "models", "people", f"moves_{tag}.glb"), export_format="GLB", use_selection=True,
        export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=False, export_yup=True)
    json.dump(info, open(os.path.join(WALK, "data", f"moves_{tag}.json"), "w"), indent=1)


os.makedirs(os.path.join(WALK, "models", "people"), exist_ok=True)
for j in JOBS:
    moves(j[6:].split(",")) if j.startswith("moves:") else person(j)
