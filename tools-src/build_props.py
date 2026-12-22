"""Models built from scratch: fence, watchtower, patrol SUV, cacti, backpack, jugs, helicopter, officer shadow.
Run: blender -b --factory-startup -P build_props.py -- <walk/models> [name filter]
Blender is z-up; +y here becomes -z (ahead) in Godot."""
import math
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT, *ONLY = sys.argv[sys.argv.index("--") + 1 :]
rnd = random.Random(5)


def mat(name, col, rough=0.6, metal=0.0, emit=None, alpha=1.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = 1.0
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND"
    return m


class Build:
    """Collects simple shapes into one mesh with several materials."""

    def __init__(self, name):
        self.name, self.bm, self.mats = name, bmesh.new(), []
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def face(self, pts, m, uvs=None, smooth=False):
        f = self.bm.faces.new([self.bm.verts.new(p) for p in pts])
        f.material_index = self.mi(m)
        f.smooth = smooth
        for i, l in enumerate(f.loops):
            l[self.uv].uv = uvs[i] if uvs else (0, 0)
        return f

    def box(self, c, s, m, rot=None, bevel=0.0):
        """Box centered at c with full size s; UVs in meters."""
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1)
        bmesh.ops.scale(t, vec=s, verts=t.verts)
        if bevel:
            bmesh.ops.bevel(t, geom=t.edges[:], offset=bevel, segments=2, affect="EDGES", profile=0.5)
        self._add(t, Matrix.Translation(c) @ (rot.to_4x4() if rot else Matrix()), m, bool(bevel))

    def _add(self, t, M, m, smooth=False):
        k = self.mi(m)
        vm = {v: self.bm.verts.new(M @ v.co) for v in t.verts}
        for f in t.faces:
            g = self.bm.faces.new([vm[v] for v in f.verts])
            g.material_index = k
            g.smooth = smooth
            n = f.normal
            a = max(range(3), key=lambda i: abs(n[i]))
            for l, o in zip(g.loops, f.loops):
                c = o.vert.co
                l[self.uv].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[a]
        t.free()

    def tube(self, a, b, r, m, n=8, r2=None, caps=True):
        a, b = Vector(a), Vector(b)
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=caps, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=(b - a).length)
        q = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
        self._add(t, Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4(), m, True)

    def ball(self, c, s, m, seg=16, rot=None):
        t = bmesh.new()
        bmesh.ops.create_uvsphere(t, u_segments=seg, v_segments=max(6, seg // 2), radius=0.5)
        bmesh.ops.scale(t, vec=s, verts=t.verts)
        self._add(t, Matrix.Translation(c) @ (rot.to_4x4() if rot else Matrix()), m, True)

    def done(self, sharp=35):
        me = bpy.data.meshes.new(self.name)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.to_mesh(me)
        for m in self.mats:
            me.materials.append(m)
        me.set_sharp_from_angle(angle=math.radians(sharp))
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.collection.objects.link(ob)
        return ob


def export(name, obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", use_selection=True, export_format="GLB", export_yup=True, export_apply=True)
    print("MADE", name, [(o.name, len(o.data.polygons)) for o in obs], flush=True)


# ------------------------------------------------------------------ fence
def fence():
    rust = mat("rust", (0.30, 0.12, 0.06), 0.85, 0.3)
    conc = mat("concrete", (0.42, 0.36, 0.30), 0.95)
    obs = []
    for name, bev, skip in (("near_fence", 0.012, None), ("far_fence", 0, None), ("near_cut", 0.012, (4, 5))):
        b = Build(name)
        for i in range(10):
            x = -1.125 + i * 0.25
            top = 5.6 + rnd.uniform(-0.012, 0.012)
            if skip and i in skip:  # sawn through near the bottom, bent outward
                b.box((x, 0, -0.55), (0.13, 0.13, 1.9), rust, bevel=bev)
                tilt = Matrix.Rotation(math.radians(-15 - 4 * (i - 4)), 3, "X")
                b.box((x, 0.62, 2.95), (0.13, 0.13, 4.6), rust, tilt, bevel=bev)
                continue
            b.box((x, 0, (top - 1.5) / 2), (0.13, 0.13, top + 1.5), rust, bevel=bev)
        # rails on the far side, near the top
        for z in (5.28, 4.42):
            b.box((0, 0.105, z), (2.5, 0.06, 0.09), rust, bevel=bev / 2)
        if bev:
            for i in range(10):  # weld plates
                b.box((-1.125 + i * 0.25, 0.09, 5.28), (0.19, 0.03, 0.16), rust)
        b.box((0, 0, -0.72), (2.5, 0.62, 1.5), conc, bevel=0.03 if bev else 0)
        obs.append(b.done())
    export("fence", obs)


# ------------------------------------------------------------------ watchtower
def tower():
    st = mat("steel", (0.23, 0.22, 0.19), 0.6, 0.5)
    pan = mat("cabin", (0.30, 0.31, 0.25), 0.7, 0.1)
    gl = mat("darkglass", (0.02, 0.03, 0.035), 0.08, 0.0)
    dark = mat("black", (0.02, 0.02, 0.02), 0.5)
    red = mat("beacon", (0.6, 0.02, 0.01), 0.4, 0, (1.0, 0.05, 0.02))
    b = Build("tower")
    H, w0, w1 = 13.0, 2.5, 1.45
    leg = lambda k, z: Vector(((w0 + (w1 - w0) * z / H) * (1 if k in (0, 3) else -1), (w0 + (w1 - w0) * z / H) * (1 if k < 2 else -1), z))
    zs = [0, 2.8, 5.4, 7.9, 10.4, H]
    for k in range(4):
        b.tube(leg(k, -1.0), leg(k, H), 0.09, st, 8)
        b.box(leg(k, 0) + Vector((0, 0, 0.05)), (0.8, 0.8, 0.5), mat("concrete", (0.42, 0.36, 0.30), 0.95), bevel=0.03)
        for a, c in zip(zs, zs[1:]):
            n = (k + 1) % 4
            b.tube(leg(k, a), leg(n, c), 0.035, st, 6)
            b.tube(leg(n, a), leg(k, c), 0.035, st, 6)
            b.tube(leg(k, c), leg(n, c), 0.05, st, 6)
    # deck, railing, cabin
    b.box((0, 0, H + 0.08), (5.2, 5.2, 0.16), st, bevel=0.02)
    for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for z in (0.55, 1.1):
            p, q = (Vector((sx * 2.55 + sy * -2.55, sy * 2.55 + sx * -2.55, H + z)), Vector((sx * 2.55 + sy * 2.55, sy * 2.55 + sx * 2.55, H + z)))
            b.tube(p, q, 0.025, st, 6)
        for t in range(-3, 4):
            o = t * 0.85
            b.tube((sx * 2.55 + abs(sy) * o, sy * 2.55 + abs(sx) * o, H), (sx * 2.55 + abs(sy) * o, sy * 2.55 + abs(sx) * o, H + 1.1), 0.02, st, 6)
    b.box((0, 0, H + 0.65), (3.3, 3.3, 1.1), pan, bevel=0.02)
    b.box((0, 0, H + 1.7), (3.1, 3.1, 1.1), gl)
    for x in (-1.6, 0, 1.6):
        for y in (-1.6, 0, 1.6):
            if x or y:
                b.box((x, y, H + 1.7), (0.12, 0.12, 1.1), pan)
    b.box((0, 0, H + 2.35), (4.1, 4.1, 0.18), pan, bevel=0.03)
    # mast: camera ball, radar, horns, whip antennas, beacon
    T = H + 2.44
    b.tube((0, 0, T), (0, 0, T + 2.2), 0.07, st)
    b.ball((0, 0, T + 2.45), (0.6, 0.6, 0.6), pan)
    b.ball((0, -0.2, T + 2.45), (0.34, 0.34, 0.34), dark)
    b.box((0, 0, T + 1.5), (1.9, 0.18, 0.3), pan, Matrix.Rotation(0.5, 3, "Z"), bevel=0.04)
    for s in (-1, 1):
        b.tube((s * 1.3, 0.4, T + 0.9), (s * 1.3, -0.5, T + 0.9), 0.08, pan, 14, 0.34)
        b.tube((s * 1.3, 0.2, T), (s * 1.3, 0.2, T + 0.9), 0.04, st)
        b.tube((s * 1.7, 1.6, T), (s * 1.7, 1.6, T + 3.6), 0.02, dark, 6, 0.008)
        b.box((s * 1.8, -1.9, T + 0.25), (0.5, 0.25, 0.35), dark, bevel=0.03)
    b.ball((0, 0, T + 2.85), (0.16, 0.16, 0.2), red, 10)
    # ladder
    for s in (-0.22, 0.22):
        b.tube((s, -2.75, 0), (s, -1.75, H + 0.1), 0.025, st, 6)
    for i in range(42):
        z = 0.3 + i * 0.305
        b.tube((-0.22, -2.75 + z / H, z), (0.22, -2.75 + z / H, z), 0.014, st, 5)
    export("tower", [b.done()])


# ------------------------------------------------------------------ patrol SUV, nose toward +y, wheels on z=0
def suv():
    white = mat("paint", (0.72, 0.71, 0.67), 0.32, 0.0)
    teal = mat("stripe", (0.015, 0.16, 0.13), 0.34)
    gl = mat("carglass", (0.012, 0.016, 0.018), 0.05)
    dark = mat("trim", (0.025, 0.025, 0.026), 0.6)
    tire = mat("tire", (0.03, 0.027, 0.024), 0.95)
    rim = mat("rim", (0.35, 0.34, 0.33), 0.4, 0.8)
    tail = mat("taillight", (0.32, 0.008, 0.008), 0.2)
    head = mat("headlight", (0.75, 0.75, 0.72), 0.12)
    chrome = mat("chrome", (0.6, 0.6, 0.6), 0.2, 0.9)
    bar = mat("lightbar", (0.03, 0.05, 0.18), 0.15)
    # y station, half width at belt, belt z, roof half width, roof z, bottom z
    ST = [(-2.52, 0.93, 1.06, 0.70, 1.08, 0.52), (-2.47, 0.99, 1.12, 0.755, 1.72, 0.45), (-2.36, 1.005, 1.13, 0.775, 1.86, 0.40), (-1.95, 1.01, 1.13, 0.785, 1.90, 0.36),
          (-1.2, 1.015, 1.13, 0.79, 1.92, 0.34), (-0.4, 1.015, 1.125, 0.79, 1.925, 0.34), (0.35, 1.015, 1.12, 0.78, 1.90, 0.34), (0.75, 1.012, 1.12, 0.76, 1.83, 0.34),
          (1.42, 1.005, 1.125, 0.72, 1.14, 0.35), (1.9, 0.99, 1.10, 0.68, 1.115, 0.37), (2.35, 0.95, 1.03, 0.62, 1.05, 0.40), (2.56, 0.86, 0.93, 0.55, 0.95, 0.46)]
    prof = lambda s: [(0, s[5]), (s[1] * 0.86, s[5]), (s[1] * 0.97, s[5] + 0.08), (s[1] * 1.0, 0.72), (s[1] * 0.995, s[2] - 0.05), (s[1] * 0.965, s[2]), (s[3] + 0.03, max(s[2] + 0.005, s[4] - 0.07)), (s[3] - 0.05, max(s[2] + 0.008, s[4] - 0.015)), (0, s[4] + 0.02)]
    hull = bpy.data.meshes.new("hull")
    bm = bmesh.new()
    rows = []
    for s in ST:
        p = prof(s)
        row = [bm.verts.new((x, s[0], z)) for x, z in p] + [bm.verts.new((-x, s[0], z)) for x, z in p[-2:0:-1]]
        rows.append(row)
    n = len(rows[0])
    for a, c in zip(rows, rows[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(hull)
    ob = bpy.data.objects.new("near_suv", hull)
    bpy.context.collection.objects.link(ob)
    hull.materials.append(white)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    # wheel wells
    for y in (-1.5, 1.52):
        bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=0.50, depth=3, location=(0, y, 0.43), rotation=(0, math.pi / 2, 0))
        c = bpy.context.object
        m = ob.modifiers.new("w", "BOOLEAN")
        m.object, m.operation, m.solver = c, "DIFFERENCE", "EXACT"
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="w")
        bpy.data.objects.remove(c)
    m = ob.modifiers.new("b", "BEVEL")
    m.width, m.segments, m.limit_method, m.angle_limit = 0.028, 3, "ANGLE", math.radians(22)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="b")
    for p in hull.polygons:
        p.use_smooth = True
    hull.set_sharp_from_angle(angle=math.radians(40))
    b = Build("suv_parts")

    def side_pt(s, y, t, off=0.012):
        """Point on the slanted window band; t runs 0 at the belt to 1 at the roof."""
        for a, c in zip(ST, ST[1:]):
            if a[0] <= y <= c[0]:
                f = (y - a[0]) / (c[0] - a[0])
                q = [u + (v - u) * f for u, v in zip(a, c)]
                break
        x0, z0, x1, z1 = q[1] * 0.965, q[2], q[3] + 0.03, max(q[2], q[4] - 0.07)
        nx, nz = z1 - z0, x0 - x1
        L = math.hypot(nx, nz) or 1
        return Vector((s * (x0 + (x1 - x0) * t + nx / L * off), y, z0 + (z1 - z0) * t + nz / L * off))

    def body_x(y, z):
        for a, c in zip(ST, ST[1:]):
            if a[0] <= y <= c[0]:
                f = (y - a[0]) / (c[0] - a[0])
                return a[1] + (c[1] - a[1]) * f
        return 1

    for s in (-1, 1):
        # side glass: rear quarter, rear door, front door
        for y0, y1, y0t, y1t in ((-2.2, -1.32, -2.14, -1.32), (-1.22, -0.36, -1.22, -0.36), (-0.24, 1.02, -0.24, 0.55)):
            q = [side_pt(s, y0, 0.10), side_pt(s, (y0 + y1) / 2, 0.10), side_pt(s, y1, 0.10), side_pt(s, y1t, 0.90), side_pt(s, (y0t + y1t) / 2, 0.90), side_pt(s, y0t, 0.90)]
            b.face(q if s > 0 else q[::-1], gl)
        # door seams, handles, rub strip, sill
        for y in (-1.27, -0.30, 1.10):
            for z0, z1 in ((0.46, 0.72), (0.72, 1.08)):
                b.box((s * (body_x(y, 0) + 0.0), y, (z0 + z1) / 2), (0.012, 0.012, z1 - z0), dark)
        for y in (-0.52, 0.0 - 0.12 + 0.02):
            b.box((s * 1.02, y - 0.02, 0.99), (0.05, 0.2, 0.035), dark, bevel=0.01)
        b.box((s * 1.02, -0.02, 0.62), (0.03, 2.0, 0.06), dark, bevel=0.01)
        b.box((s * 0.97, 0.0, 0.36), (0.16, 2.0, 0.07), dark, bevel=0.02)
        # teal slash on the front door and fender
        q = [(s * 1.024, -0.28, 0.44), (s * 1.024, 0.62, 0.44), (s * 1.024, 0.98, 1.06), (s * 1.024, 0.08, 1.06)]
        b.face(q if s > 0 else q[::-1], teal)
        q = [(s * 1.024, 0.68, 0.44), (s * 1.024, 0.78, 0.44), (s * 1.024, 1.09, 1.06), (s * 1.024, 1.04, 1.06)]
        b.face(q if s > 0 else q[::-1], teal)
        # mirror, wheel arch lips, roof rail
        b.box((s * 1.14, 0.86, 1.22), (0.22, 0.12, 0.2), dark, bevel=0.03)
        b.box((s * 1.03, 0.86, 1.14), (0.12, 0.05, 0.05), dark)
        for y in (-1.5, 1.52):
            for k in range(14):
                a0, a1 = math.radians(-5 + k * 190 / 14), math.radians(-5 + (k + 1) * 190 / 14)
                x = s * (body_x(y, 0) + 0.004)
                b.tube((x, y + 0.505 * math.cos(a0), 0.43 + 0.505 * math.sin(a0)), (x, y + 0.505 * math.cos(a1), 0.43 + 0.505 * math.sin(a1)), 0.028, dark, 6)
            # wheel
            w = s * 0.86
            for r, d0, d1, mt in ((0.415, -0.13, 0.13, tire), (0.385, 0.13, 0.145, tire), (0.262, 0.135, 0.15, rim), (0.215, 0.15, 0.152, dark)):
                b.tube((w + s * d0, y, 0.415), (w + s * d1, y, 0.415), r, mt, 36)
            for k in range(6):
                a = k * math.pi / 3 + 0.2
                b.box((w + s * 0.15, y + 0.13 * math.cos(a), 0.415 + 0.13 * math.sin(a)), (0.03, 0.24, 0.07), rim, Matrix.Rotation(a, 3, "X"), bevel=0.01)
            b.tube((w + s * 0.14, y, 0.415), (w + s * 0.175, y, 0.415), 0.065, rim, 16)
            for k in range(40):  # tread blocks
                a = k * math.pi / 20
                b.box((w, y + 0.417 * math.cos(a), 0.415 + 0.417 * math.sin(a)), (0.25, 0.018, 0.04), tire, Matrix.Rotation(a, 3, "X"))
            b.box((s * 0.6, y, 0.55), (0.55, 0.95, 0.6), dark)
        b.tube((s * 0.72, -1.9, 1.955), (s * 0.72, 0.3, 1.965), 0.022, dark, 8)
        for y in (-1.9, -0.8, 0.3):
            b.box((s * 0.72, y, 1.93), (0.04, 0.09, 0.06), dark)
        # lamps
        b.box((s * 0.885, -2.49, 0.98), (0.19, 0.09, 0.42), tail, bevel=0.02)
        b.box((s * 0.885, -2.525, 0.90), (0.15, 0.03, 0.09), head, bevel=0.01)
        b.box((s * 0.70, 2.44, 0.84), (0.36, 0.2, 0.17), head, bevel=0.03)
        b.tube((s * 0.62, -2.5, 0.35), (s * 0.62, -2.62, 0.35), 0.035, chrome, 12)
    # rear: glass, hatch seams, plate, bumper, handle, wiper
    b.face([(-0.74, -2.535, 1.20), (0.74, -2.535, 1.20), (0.64, -2.497, 1.66), (-0.64, -2.497, 1.66)], gl)
    b.box((0, -2.56, 0.56), (1.9, 0.18, 0.2), dark, bevel=0.04)
    b.box((0, -2.535, 0.90), (0.42, 0.02, 0.2), dark, bevel=0.005)
    b.box((0, -2.547, 0.90), (0.34, 0.01, 0.15), white)
    b.box((0, -2.53, 1.04), (0.7, 0.03, 0.045), chrome, bevel=0.01)
    for x in (-0.78, 0.78):
        b.box((x, -2.505, 0.9), (0.01, 0.03, 0.5), dark)
    b.tube((0.05, -2.55, 1.21), (0.42, -2.54, 1.30), 0.009, dark, 5)
    b.box((0, -2.42, 1.90), (1.3, 0.2, 0.035), white, bevel=0.012)
    b.box((0, -2.53, 1.87), (0.32, 0.02, 0.025), tail)
    # windshield, grille, push bumper
    b.face([(-0.84, 1.335, 1.285), (0.84, 1.335, 1.285), (0.68, 0.84, 1.795), (-0.68, 0.84, 1.795)][::-1], gl)
    b.box((0, 2.53, 0.78), (0.95, 0.08, 0.26), dark, bevel=0.02)
    b.box((0, 2.58, 0.50), (1.8, 0.16, 0.18), dark, bevel=0.04)
    for x in (-0.4, 0.4):
        b.box((x, 2.68, 0.72), (0.07, 0.06, 0.55), dark, bevel=0.015)
    for z in (0.55, 0.92):
        b.tube((-0.62, 2.70, z), (0.62, 2.70, z), 0.03, dark, 10)
    # light bar and aerials
    b.box((0, 0.05, 2.02), (1.25, 0.30, 0.10), bar, bevel=0.03)
    b.box((0, 0.05, 1.955), (1.1, 0.2, 0.05), dark)
    b.tube((0.35, -1.7, 1.92), (0.35, -1.95, 2.85), 0.008, dark, 5)
    b.tube((-0.35, -1.2, 1.92), (-0.35, -1.3, 2.5), 0.008, dark, 5)
    b.box((0, 0, 0.36), (1.7, 4.6, 0.12), dark)
    parts = b.done()
    # lettering, both sides and tailgate
    texts = []
    for s in (-1, 1):
        for line, z, size in (("BORDER", 0.84, 0.135), ("COMMAND", 0.71, 0.135)):
            texts.append((line, (s * 1.028, -0.67, z), (math.pi / 2, 0, s * math.pi / 2), size, teal))
        texts.append(("07", (s * 1.004, 2.02, 0.90), (math.pi / 2, 0, s * math.pi / 2), 0.16, dark))
    texts.append(("BORDER COMMAND", (0, -2.55, 1.105), (math.pi / 2, 0, 0), 0.085, teal))
    tobs = []
    for line, loc, rot, size, m in texts:
        cu = bpy.data.curves.new(line, "FONT")
        cu.body, cu.size, cu.align_x, cu.offset, cu.extrude = line, size, "CENTER", 0.004, 0.0015
        t = bpy.data.objects.new(line, cu)
        t.location, t.rotation_euler = loc, rot
        bpy.context.collection.objects.link(t)
        bpy.context.view_layer.update()
        me = bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        me.transform(t.matrix_world)
        me.materials.clear()
        me.materials.append(m)
        o = bpy.data.objects.new("txt", me)
        bpy.context.collection.objects.link(o)
        bpy.data.objects.remove(t)
        tobs.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in [parts, *tobs, ob]:
        o.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.join()
    export("suv", [ob])


# ------------------------------------------------------------------ cacti
def rib_tube(b, path, rad, ribs, m, sub=4, vscale=3.0):
    """Ribbed column along a path; u runs once per rib so the texture puts spines on every crest."""
    n = ribs * sub
    prev, dist = None, 0
    up = Vector((1, 0, 0))
    for i, (p, r) in enumerate(zip(path, rad)):
        d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        a = (up - d * up.dot(d)).normalized()
        c = d.cross(a)
        up = a
        if i:
            dist += (p - path[i - 1]).length
        ring = []
        for k in range(n):
            t = 2 * math.pi * k / n
            rr = r * (1 + 0.13 * math.cos(ribs * t))
            ring.append(b.bm.verts.new(p + (a * math.cos(t) + c * math.sin(t)) * rr))
        if prev:
            for k in range(n):
                f = b.bm.faces.new((prev[0][k], prev[0][(k + 1) % n], ring[(k + 1) % n], ring[k]))
                f.smooth, f.material_index = True, b.mi(m)
                u0, u1 = k / sub + 0.5, (k + 1) / sub + 0.5
                for l, uv in zip(f.loops, ((u0, prev[1]), (u1, prev[1]), (u1, dist * vscale), (u0, dist * vscale))):
                    l[b.uv].uv = uv
        prev = (ring, dist * vscale)


def column(base, h, r, lean=0.02, steps=14):
    ps, rs = [], []
    for i in range(steps):
        t = i / (steps - 1)
        ps.append(Vector((base.x + lean * h * t * t, base.y + lean * 0.5 * h * math.sin(t * 3), base.z + h * t)))
        rs.append(r * (0.82 + 0.22 * math.sin(math.pi * min(1, t * 1.15))) * (1 if t < 0.93 else 0.72))
    for q, k in ((0.35, 0.42), (0.5, 0.05)):  # rounded crown
        ps.append(ps[-1] + Vector((0, 0, r * q)))
        rs.append(r * k)
    return ps, rs


def arm(b, z, ang, out, h, r, m, ribs, sub, body):
    d = Vector((math.cos(ang), math.sin(ang), 0))
    ps, rs = [], []
    for i in range(7):
        a = i / 6 * math.pi / 2
        ps.append(d * (body * 0.6 + out * math.sin(a)) + Vector((0, 0, z + out * 0.75 * (1 - math.cos(a)))))
        rs.append(r * (0.7 + 0.3 * i / 6))
    q, s = column(ps[-1], h, r, 0.015, 8)
    rib_tube(b, ps + q[1:], rs + s[1:], ribs, m, sub)


def saguaro():
    m = mat("saguaro", (0.25, 0.32, 0.16), 0.75)
    for name, h, r, arms in (("saguaro_a", 5.6, 0.24, ((2.0, 0.3, 0.75, 1.7, 0.16), (2.7, 3.5, 0.7, 1.5, 0.15))),
                             ("saguaro_b", 7.2, 0.28, ((2.4, 1.0, 0.8, 2.2, 0.18), (3.2, 2.9, 0.75, 2.4, 0.17), (2.9, 4.7, 0.9, 1.3, 0.16))),
                             ("saguaro_c", 3.6, 0.21, ())):
        obs = []
        for lod, ribs, sub, st in (("near_", 18, 4, 16), ("far_", 9, 2, 7)):
            b = Build(lod + name)
            p, s = column(Vector((0, 0, -0.2)), h, r, 0.02, st)
            rib_tube(b, p, s, ribs, m, sub)
            for z, a, o, ah, ar in arms:
                arm(b, z, a, o, ah, ar, m, ribs - (4 if ribs > 9 else 2), sub, r)
            obs.append(b.done(80))
        export(name, obs)


def spines(b, c, n, count, L, m, w=0.0022):
    """Thin crossed needles fanning out from a point."""
    n = Vector(n).normalized()
    for _ in range(count):
        d = (n + Vector((rnd.gauss(0, 0.6), rnd.gauss(0, 0.6), rnd.gauss(0, 0.6)))).normalized()
        s = d.cross(Vector((rnd.random(), rnd.random(), rnd.random()))).normalized() * w
        e = Vector(c) + d * L * rnd.uniform(0.6, 1.2)
        b.face([Vector(c) - s, Vector(c) + s, e], m)


def cholla():
    core = mat("cholla_core", (0.20, 0.21, 0.09), 0.9)
    old = mat("cholla_bark", (0.09, 0.06, 0.04), 0.95)
    sp = mat("spine", (0.80, 0.66, 0.36), 0.55)
    for name, H in (("cholla_a", 1.25), ("cholla_b", 0.85)):
        segs = [((Vector((0, 0, -0.1)), Vector((0.03, 0.02, H * 0.2)), 0.05), 0)]
        tips = [(Vector((0.03, 0.02, H * 0.2)), Vector((0, 0, 1)), 0)]
        while tips:
            p, d, lv = tips.pop()
            if lv > 3:
                continue
            for _ in range(rnd.choice((3, 4, 4, 5) if lv < 2 else (1, 2, 2, 3))):
                nd = (d * 0.55 + Vector((rnd.gauss(0, 0.75), rnd.gauss(0, 0.75), rnd.uniform(-0.1, 0.8)))).normalized()
                L = rnd.uniform(0.11, 0.2) * H * (1 if lv else 1.2)
                e = p + nd * L
                if e.z < 0.12:
                    continue
                segs.append(((p, e, rnd.uniform(0.021, 0.028)), lv + 1))
                tips.append((e, nd, lv + 1))
        obs = []
        for lod in ("near_", "far_"):
            b = Build(lod + name)
            near = lod == "near_"
            for (a, e, r), lv in segs:
                b.tube(a, e, r * (1 if near or not lv else 1.8), core if lv else old, 7 if near else 4, r * 0.85 * (1 if near or not lv else 1.8))
                if not lv:
                    continue
                ax = (e - a).normalized()
                k = int((e - a).length / (0.017 if near else 0.09))
                for i in range(k * (5 if near else 2)):
                    t = rnd.random()
                    q = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1)))
                    q = (q - ax * q.dot(ax)).normalized()
                    spines(b, a.lerp(e, t) + q * r * 0.9, q, 2 if near else 1, 0.034 if near else 0.05, sp, 0.0016 if near else 0.008)
            obs.append(b.done(60))
        export(name, obs)


def pear():
    pad = mat("pear", (0.30, 0.38, 0.16), 0.6)
    fruit = mat("fruit", (0.35, 0.05, 0.06), 0.5)
    sp = mat("spine", (0.80, 0.66, 0.36), 0.55)
    for name, base in (("pear_a", 6), ("pear_b", 4)):
        pads = []

        def grow(p, d, face, size, lv):
            c = p + d * size * 0.5
            pads.append((c, d, face, size))
            if lv >= 3:
                return
            for _ in range(rnd.choice((1, 2, 2, 3)) if lv else rnd.choice((2, 3))):
                a = rnd.uniform(-1.0, 1.0)
                side = d.cross(face)
                q = c + (d * math.cos(a) * 0.5 + side * math.sin(a) * 0.42) * size * 0.95
                nd = (d * math.cos(a * 0.8) + side * math.sin(a * 0.8) + Vector((0, 0, 0.35)) + face * rnd.gauss(0, 0.3)).normalized()
                nf = (face + Vector((rnd.gauss(0, 0.5), rnd.gauss(0, 0.5), 0)))
                nf = (nf - nd * nf.dot(nd)).normalized()
                grow(q, nd, nf, size * rnd.uniform(0.78, 0.98), lv + 1)

        for i in range(base):
            a = i / base * 6.28 + rnd.random()
            d = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 0.9)).normalized()
            f = d.cross(Vector((math.cos(a + 1.5), math.sin(a + 1.5), 0.1))).normalized()
            grow(Vector((math.cos(a) * 0.14, math.sin(a) * 0.14, -0.03)), d, f, rnd.uniform(0.22, 0.29), 0)
        obs = []
        for lod, seg in (("near_", 14), ("far_", 7)):
            b = Build(lod + name)
            for c, d, f, s in pads:
                side = d.cross(f)
                M = Matrix((side, f, d)).transposed()
                t = bmesh.new()
                bmesh.ops.create_uvsphere(t, u_segments=seg, v_segments=max(5, seg // 2 + 2), radius=0.5)
                for v in t.verts:
                    k = v.co.z + 0.5
                    v.co.x *= 0.62 + 0.42 * math.sin(min(1, k * 1.05) * math.pi * 0.62)  # narrow at the stem
                bmesh.ops.scale(t, vec=(s * 0.86, s * 0.13, s * 1.06), verts=t.verts)
                b._add(t, Matrix.Translation(c) @ M.to_4x4(), pad, True)
                if lod == "near_":
                    for i in range(-3, 4):
                        for j in range(-3, 4):
                            u, w = (i + 0.5 * (j % 2)) / 3.6, j / 3.8
                            if u * u + w * w < 0.9:
                                bulge = math.sqrt(max(0, 1 - (u * u + w * w))) * 0.065 * s
                                for sg in (-1, 1):
                                    spines(b, c + side * u * s * 0.43 + d * w * s * 0.53 + f * sg * bulge, f * sg, 2, 0.028, sp, 0.0009)
                    if d.z > 0.5 and rnd.random() < 0.35:
                        for k in range(rnd.randint(1, 3)):
                            a = rnd.uniform(-0.6, 0.6)
                            q = c + (d * math.cos(a) * 0.54 + side * math.sin(a) * 0.44) * s
                            b.ball(q + d * 0.02, (0.035, 0.035, 0.06), fruit, 8, M)
            ob = b.done(80)
            # scale uv so each pad shows one tidy grid of spine clusters
            for l in ob.data.uv_layers[0].data:
                l.uv = (l.uv[0] * 3.2, l.uv[1] * 3.2)
            obs.append(ob)
        export(name, obs)


# ------------------------------------------------------------------ the find: backpack and water jugs
def finds():
    cloth = mat("burlap", (0.045, 0.036, 0.026), 0.97)
    strap = mat("strap", (0.035, 0.032, 0.03), 0.85)
    jug = mat("jug", (0.02, 0.022, 0.024), 0.42)
    cap = mat("cap", (0.05, 0.12, 0.3), 0.5)
    b = Build("backpack")
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1)
    bmesh.ops.subdivide_edges(t, edges=t.edges[:], cuts=9, use_grid_fill=True)
    for v in t.verts:
        p = v.co * 2
        q = p.normalized() * p.length ** 0.0
        r = Vector((p.x, p.y, p.z)).lerp(q * 1.12, 0.30)
        wob = 0.05 * math.sin(p.x * 7 + p.z * 5) + 0.04 * math.sin(p.y * 9 + p.x * 4 + 1) + 0.03 * math.sin(p.z * 13)
        r *= 1 + wob * 1.5
        r.z -= 0.22 * max(0, r.z) * (0.5 + 0.5 * math.sin(p.x * 2.4 + 0.6))  # slumped, half empty
        v.co = Vector((r.x * 0.25, r.y * 0.17, r.z * 0.30 + 0.27))
    b._add(t, Matrix(), cloth, True)
    for z in (0.18, 0.38):
        for k in range(24):
            a, c = k / 24 * 2 * math.pi, (k + 1) / 24 * 2 * math.pi
            P = lambda q: (0.272 * math.copysign(abs(math.cos(q)) ** 0.7, math.cos(q)), 0.192 * math.copysign(abs(math.sin(q)) ** 0.7, math.sin(q)), z + 0.008 * math.sin(3 * q))
            b.tube(P(a), P(c), 0.011, strap, 6)
    for s in (-1, 1):
        pts = [Vector((s * 0.10, -0.15, 0.50)), Vector((s * 0.12, -0.27, 0.42)), Vector((s * 0.15, -0.31, 0.27)), Vector((s * 0.15, -0.26, 0.12)), Vector((s * 0.13, -0.16, 0.06))]
        for p, q in zip(pts, pts[1:]):
            b.tube(p, q, 0.017, strap, 8)
    b.ball((0, 0, 0.58), (0.16, 0.13, 0.08), cloth, 12)
    j = Build("jug")
    pr = [(0, 0), (0.078, 0), (0.086, 0.02), (0.086, 0.15), (0.074, 0.19), (0.035, 0.235), (0.022, 0.245), (0.022, 0.265), (0, 0.265)]
    n = 24
    for (r0, z0), (r1, z1) in zip(pr, pr[1:]):
        for k in range(n):
            a, c = k / n * 2 * math.pi, (k + 1) / n * 2 * math.pi
            q = [(r0 * math.cos(a), r0 * math.sin(a), z0), (r0 * math.cos(c), r0 * math.sin(c), z0), (r1 * math.cos(c), r1 * math.sin(c), z1), (r1 * math.cos(a), r1 * math.sin(a), z1)]
            q = [p for i, p in enumerate(q) if p not in q[:i]]
            if len(q) > 2:
                j.face(q, jug, smooth=True)
    j.tube((0, 0, 0.255), (0, 0, 0.282), 0.027, cap, 16)
    hp = [(0.03, 0.23), (0.075, 0.235), (0.098, 0.20), (0.09, 0.14)]
    for p, q in zip(hp, hp[1:]):
        j.tube((p[0], 0, p[1]), (q[0], 0, q[1]), 0.011, jug, 8)
    export("finds", [b.done(60), j.done(50)])


# ------------------------------------------------------------------ helicopter and the officer's shadow
def extras():
    g = mat("heli", (0.10, 0.12, 0.10), 0.5, 0.2)
    dark = mat("black", (0.02, 0.02, 0.02), 0.5)
    b = Build("heli_body")
    b.ball((0, 1.0, 0), (1.9, 4.6, 1.9), g, 20)
    b.ball((0, 2.1, 0.12), (1.6, 2.2, 1.35), mat("darkglass", (0.02, 0.03, 0.035), 0.08), 16)
    b.tube((0, -0.5, 0.35), (0, -6.4, 0.7), 0.42, g, 12, 0.14)
    b.box((0, -6.4, 1.3), (0.1, 0.9, 1.6), g, Matrix.Rotation(-0.4, 3, "X"))
    b.box((0, -5.5, 0.65), (2.0, 0.45, 0.06), g)
    b.box((0, 0.4, 1.1), (0.8, 2.0, 0.5), g, bevel=0.15)
    b.tube((0, 0.5, 1.2), (0, 0.5, 1.8), 0.09, dark)
    for s in (-1, 1):
        b.tube((s * 0.95, -0.9, -1.35), (s * 0.95, 2.6, -1.35), 0.05, dark)
        for y in (0, 1.7):
            b.tube((s * 0.5, y, -0.7), (s * 0.95, y, -1.35), 0.04, dark)
    r = Build("heli_rotor")
    for k in range(4):
        r.box((0, 0, 0), (0.28, 10.5, 0.03), dark, Matrix.Rotation(k * math.pi / 4 if k < 2 else 0.8 + k, 3, "Z")) if k < 2 else None
    export("heli", [b.done(), r.done()])
    m = mat("cloth", (0.1, 0.12, 0.08), 0.9)
    t = Build("torso")
    t.ball((0, 0, 1.20), (0.50, 0.32, 0.78), m)
    t.ball((0, 0, 1.36), (0.56, 0.36, 0.42), m)
    t.ball((0, 0, 0.93), (0.42, 0.30, 0.30), m)
    t.ball((0, 0.01, 1.70), (0.19, 0.23, 0.27), m)
    t.ball((0, 0.0, 1.78), (0.23, 0.25, 0.17), m)
    t.box((0, 0.16, 1.76), (0.17, 0.14, 0.015), m)
    t.tube((0, 0, 1.45), (0, 0, 1.62), 0.065, m)
    a = Build("arm")
    a.tube((0, 0, 0), (0.03, 0, -0.30), 0.062, m, 10, 0.05)
    a.tube((0.03, 0, -0.30), (0.02, 0.07, -0.57), 0.05, m, 10, 0.038)
    a.ball((0.02, 0.09, -0.64), (0.08, 0.10, 0.17), m, 10)
    l = Build("leg")
    l.tube((0, 0, 0), (0, 0.02, -0.44), 0.092, m, 10, 0.07)
    l.tube((0, 0.02, -0.44), (0, 0, -0.84), 0.07, m, 10, 0.052)
    l.ball((0, 0.06, -0.88), (0.11, 0.30, 0.12), m, 10)
    export("officer", [t.done(), a.done(), l.done()])


for fn in (fence, tower, suv, saguaro, cholla, pear, finds, extras):
    if ONLY and fn.__name__ not in ONLY:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fn()
