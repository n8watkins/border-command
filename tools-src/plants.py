"""Turns the scanned plants and rocks into game-weight models, each with a near and a far version.
Run: blender -b --factory-startup -P plants.py -- <assets-src> <walk/models> [name filter]"""
import sys

import bmesh
import bpy
import numpy as np

SRC, OUT, *ONLY = sys.argv[sys.argv.index("--") + 1 :]
# source folder -> {object name: (output name, near faces, far faces)}
JOBS = {
    "searsia_burchellii": {"searsia_burchellii_medium_LOD0": ("burchellii_medium", 34000, 3200), "searsia_burchellii_small_LOD0": ("burchellii_small", 18000, 1800)},
    "searsia_lucida": {f"searsia_lucida_{c}_LOD0": (f"lucida_{c}", n, 900) for c, n in (("c", 14000), ("d", 11000), ("e", 7500), ("f", 4500))},
    "othonna_cerarioides": {f"othonna_cerarioides_{c}": (f"othonna_{c}", n, 700) for c, n in (("d", 6000), ("e", 3834), ("f", 3138))},
    "wild_rooibos_bush": {f"wild_rooibos_bush_{c}": (f"rooibos_{c}", n, 420) for c, n in (("a", 5500), ("b", 4000), ("c", 3000), ("d", 2300))},
    "grass_medium_02": {f"grass_medium_02_{c}": (f"grass_{c}", n, 260) for c, n in (("c", 1215), ("d", 1500), ("e", 1664))},
    "dry_branches_medium_01": {f"dry_branches_medium_01_{c}": (f"branch_{c}", 700, 120) for c in "abc"},
    "namaqualand_boulder_02": {"boulder_02": ("boulder_2", 11000, 900)},
    "namaqualand_boulder_03": {"boulder_03_LOD0": ("boulder_3", 9000, 900)},
    "namaqualand_boulder_05": {"namaqualand_boulder_05": ("boulder_5", 7000, 600)},
    "namaqualand_boulder_06": {"namaqualand_boulder_06": ("boulder_6", 13000, 600)},
    "namaqualand_boulders_01": {"namaqualand_rocks_01_a": ("rock_a", 5000, 200), "namaqualand_rocks_01_b": ("rock_b", 1500, 150)},
    "namaqualand_rocks_01": {"namaqualand_rocks_02_a": ("rock_c", 900, 100)},
    "namaqualand_stones_01": {f"namaqualand_stones_01_{c}": (f"stone_{c}", 260, 40) for c in "abcd"},
}
ROCKY = ("boulder", "rock", "stone", "branch")


def islands(me):
    """Label connected pieces (single leaves, single twigs) by lowest vertex number."""
    nl = len(me.loops)
    lv = np.empty(nl, int)
    me.loops.foreach_get("vertex_index", lv)
    st = np.empty(len(me.polygons), int)
    me.polygons.foreach_get("loop_start", st)
    face = np.repeat(np.arange(len(st)), np.diff(np.append(st, nl)))
    lab = np.arange(len(me.vertices))
    while True:
        f = np.full(len(st), len(lab))
        np.minimum.at(f, face, lab[lv])
        new = lab.copy()
        np.minimum.at(new, lv, f[face])
        new = new[new]
        if (new == lab).all():
            return lab, f
        lab = new


def thin(ob, target):
    """Drop whole leaves at random and enlarge the rest, so the plant keeps its outline."""
    me = ob.data
    if len(me.polygons) <= target:
        return
    lab, f = islands(me)
    ids, inv, cnt = np.unique(lab, return_inverse=True, return_counts=True)
    big = cnt > len(me.vertices) * 0.03
    rng = np.random.default_rng(1)
    fi = np.searchsorted(ids, f)
    faces = np.bincount(fi, minlength=len(ids))
    order = rng.permutation(len(ids))
    order = np.r_[order[big[order]], order[~big[order]]]
    keep = np.zeros(len(ids), bool)
    keep[order[np.cumsum(faces[order]) <= target]] = True
    if keep.sum() == 0:
        keep[order[0]] = True
    frac = faces[keep & ~big].sum() / max(1, faces[~big].sum())
    grow = min(2.1, max(1.0, frac**-0.42)) if frac > 0 else 1
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    cen = np.stack([np.bincount(inv, co[:, k], len(ids)) / cnt for k in range(3)], -1)
    small = ~big[inv]
    co[small] = cen[inv][small] + (co[small] - cen[inv][small]) * grow
    me.vertices.foreach_set("co", co.ravel())
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    drop = ~keep[inv]
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if drop[v.index]], context="VERTS")
    bm.to_mesh(me)
    bm.free()


def decimate(ob, target):
    if len(ob.data.polygons) <= target:
        return
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)  # the scans have split seams that block simplifying
    bm.to_mesh(ob.data)
    bm.free()
    full = ob.data.copy()

    def collapse():
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = min(1, target / len(ob.data.polygons))
        with bpy.context.temp_override(object=ob, active_object=ob):
            bpy.ops.object.modifier_apply(modifier="d")

    collapse()
    if len(ob.data.polygons) <= target * 1.4:
        return
    # texture seams stopped it: simplify without the texture map, then copy the map back
    ob.data = full.copy()
    name = ob.data.uv_layers[0].name
    ob.data.uv_layers.remove(ob.data.uv_layers[0])
    collapse()
    ob.data.uv_layers.new(name=name)
    ref = bpy.data.objects.new("ref", full)
    bpy.context.collection.objects.link(ref)
    m = ob.modifiers.new("t", "DATA_TRANSFER")
    m.object, m.use_loop_data, m.data_types_loops, m.loop_mapping = ref, True, {"UV"}, "POLYINTERP_NEAREST"
    m.use_object_transform = False
    with bpy.context.temp_override(object=ob, active_object=ob):
        bpy.ops.object.modifier_apply(modifier="t")
    bpy.data.objects.remove(ref)


def version(src, name, target):
    ob = src.copy()
    ob.data = src.data.copy()
    ob.name = ob.data.name = name
    bpy.context.collection.objects.link(ob)
    if name.startswith(ROCKY):
        decimate(ob, target)
    elif len(ob.data.materials) == 1:
        thin(ob, target)
    else:
        # split the woody parts from the leaves: wood is simplified, leaves are thinned
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.mesh.separate(type="MATERIAL")
        parts = list(bpy.context.selected_objects)
        tot = sum(len(p.data.polygons) for p in parts)
        for p in parts:
            t = max(40, int(target * len(p.data.polygons) / tot))
            mat = p.data.materials[p.data.polygons[0].material_index].name
            (thin if mat.endswith(("leaves", "twigs")) else decimate)(p, t)
        bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        ob.name = ob.data.name = name
    return ob


for folder, objs in JOBS.items():
    if ONLY and not any(o in folder for o in ONLY):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"{SRC}/{folder}/{folder}.gltf")
    for on, (name, a, b) in objs.items():
        src = bpy.data.objects[on]
        src.parent = None
        src.location = (0, 0, 0)
        bpy.ops.object.select_all(action="DESELECT")
        src.select_set(True)
        bpy.context.view_layer.objects.active = src
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        # stand it on the ground, centered on its own base
        co = np.empty(len(src.data.vertices) * 3)
        src.data.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        z0 = co[:, 2].min()
        base = co[co[:, 2] < z0 + 0.12 * np.ptp(co[:, 2])].mean(0)
        co -= [base[0], base[1], z0]
        src.data.vertices.foreach_set("co", co.ravel())
        near, far = version(src, name, a), None
        nn = len(near.data.polygons)
        near.name = near.data.name = "near_" + name
        far = version(src, name, b)
        far.name = far.data.name = "far_" + name
        bpy.ops.object.select_all(action="DESELECT")
        near.select_set(True)
        far.select_set(True)
        bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", use_selection=True, export_format="GLB", export_yup=True, export_image_format="NONE")
        print("MADE", name, nn, len(far.data.polygons), flush=True)
        bpy.data.objects.remove(near)
        bpy.data.objects.remove(far)
