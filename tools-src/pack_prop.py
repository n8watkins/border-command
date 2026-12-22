"""The left-behind backpack, used by build_props.py: soft boxes with sag, a lid, pockets, straps and a bedroll."""
import math

import bmesh
from mathutils import Matrix, Vector


def soft_box(b, center, size, mat, bevel, sag=0.0, seed=0.0, rot=None):
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1)
    bmesh.ops.scale(t, vec=size, verts=t.verts)
    bmesh.ops.bevel(t, geom=t.edges[:], offset=bevel, segments=4, affect="EDGES", profile=0.5)
    bmesh.ops.subdivide_edges(t, edges=[e for e in t.edges if e.calc_length() > 0.06], cuts=4, use_grid_fill=True)
    for v in t.verts:
        p = v.co
        k = p.z / size[2] + 0.5  # 0 at the bottom, 1 at the top
        p.x *= 1 + sag * 0.35 * (1 - k)  # contents settle and bulge low down
        p.y *= 1 + sag * 0.6 * math.sin(math.pi * min(1, k * 0.8 + 0.2))
        n = 0.5 * math.sin(p.x * 23 + seed) * math.sin(p.z * 19 + seed * 2) + 0.35 * math.sin(p.z * 41 + p.x * 17 + seed)
        p += p.normalized() * 0.006 * n
    b._add(t, Matrix.Translation(center) @ (rot.to_4x4() if rot else Matrix()), mat, True)


def backpack(b, cloth, dark, strap):
    soft_box(b, (0, 0, 0.27), (0.36, 0.21, 0.50), cloth, 0.065, 0.35, 0.3)
    soft_box(b, (0.01, 0.005, 0.545), (0.38, 0.25, 0.12), dark, 0.045, 0.1, 1.7, Matrix.Rotation(0.10, 3, "Y"))
    soft_box(b, (0, 0.155, 0.19), (0.27, 0.10, 0.25), dark, 0.035, 0.3, 2.9)
    for s in (-1, 1):
        soft_box(b, (s * 0.225, 0.01, 0.17), (0.08, 0.15, 0.22), dark, 0.03, 0.2, 4.0 + s)
        # lid straps with buckles
        pts = [Vector((s * 0.09, 0.136, 0.555)), Vector((s * 0.09, 0.150, 0.47)), Vector((s * 0.09, 0.165, 0.40)), Vector((s * 0.09, 0.212, 0.30))]
        for p, q in zip(pts, pts[1:]):
            d = q - p
            b.box((p + q) / 2, (0.026, 0.007, d.length + 0.01), strap, Matrix.Rotation(math.atan2(d.y, -d.z), 3, "X"))
        b.box((s * 0.09, 0.166, 0.42), (0.04, 0.016, 0.036), strap, bevel=0.004)
        # shoulder straps on the back
        pts = [Vector((s * 0.08, -0.11, 0.50)), Vector((s * 0.10, -0.19, 0.44)), Vector((s * 0.13, -0.21, 0.30)), Vector((s * 0.15, -0.18, 0.16)), Vector((s * 0.14, -0.10, 0.06))]
        for p, q in zip(pts, pts[1:]):
            d = q - p
            b.box((p + q) / 2, (0.055, 0.016, d.length + 0.015), strap, Matrix.Rotation(math.atan2(d.y, -d.z), 3, "X"), bevel=0.005)
    # carry handle, zipper line, bedroll
    b.tube((-0.05, -0.10, 0.60), (0, -0.11, 0.64), 0.009, strap)
    b.tube((0, -0.11, 0.64), (0.05, -0.10, 0.60), 0.009, strap)
    b.tube((-0.11, 0.216, 0.27), (0.11, 0.216, 0.27), 0.005, strap, 6)
    b.tube((-0.25, 0.02, 0.675), (0.25, 0.0, 0.66), 0.068, cloth, 20)
    for x in (-0.13, 0.13):
        b.tube((x - 0.012, 0.012, 0.669), (x + 0.012, 0.011, 0.668), 0.072, strap, 20)
