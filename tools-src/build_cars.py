"""The vehicles at the checkpoint: six made-up models, modeled from scratch. No real make, badge or plate.
Run: blender -b --factory-startup -P build_cars.py -- <walk dir> [name filter]
Writes models/cars.glb (per vehicle: body, glass, the driver's window, a far version; and three wheels) and data/cars.json (sizes and seats).
Blender is z-up; +y is ahead, which becomes -z in Godot. The origin is on the ground, halfway along the body.

A body is a skin drawn over cross sections: every line below (roof, belt, width...) is a list of (y, value) along the car.
Windows, doors, lamps and wheel arches are then cut into that skin, so their edges are exact and the curve of the skin stays."""
import json
import math
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

WALK, *ONLY = sys.argv[sys.argv.index("--") + 1 :]

# ---------------------------------------------------------------- materials: paint, trim (its colors are in the vertices), glass, head, tail
COLORS = dict(
    black=(0.012, 0.012, 0.013), rubber=(0.020, 0.020, 0.021), seam=(0.004, 0.004, 0.004), chrome=(0.55, 0.56, 0.57), under=(0.010, 0.010, 0.010),
    cloth=(0.085, 0.080, 0.075), cloth2=(0.055, 0.053, 0.052), dash=(0.028, 0.028, 0.030), liner=(0.30, 0.285, 0.26), lens=(0.42, 0.44, 0.46),
    amber=(0.60, 0.20, 0.01), plate=(0.62, 0.60, 0.54), ink=(0.05, 0.09, 0.20), rim=(0.36, 0.37, 0.38), rimdark=(0.05, 0.05, 0.053), tire=(0.017, 0.016, 0.0155),
    bed=(0.075, 0.075, 0.078), white=(0.70, 0.70, 0.68), red=(0.20, 0.008, 0.008), mirror=(0.16, 0.17, 0.18),
)


def mat(name, rough, metal=0.0, alpha=1.0, col=(0.8, 0.8, 0.8)):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if name in ("trim", "far"):
        v = m.node_tree.nodes.new("ShaderNodeVertexColor")
        v.layer_name = "Color"
        m.node_tree.links.new(v.outputs["Color"], b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = (*col, 1)
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND"
    return m


MATS = ["paint", "trim", "head", "tail", "glass"]
LOOK = dict(paint=(0.28, 0.0, 1, (0.55, 0.06, 0.05)), trim=(0.55, 0.0, 1, (1, 1, 1)), head=(0.15, 0, 1, (0.8, 0.8, 0.76)), tail=(0.2, 0, 1, (0.30, 0.01, 0.01)), glass=(0.04, 0.0, 0.42, (0.02, 0.028, 0.03)))


def material(n):
    r, m, a, c = LOOK[n]
    return mat(n, r, m, a, c)


# ---------------------------------------------------------------- curves
def curve(keys):
    """A smooth line through the keys that never overshoots them."""
    k = sorted(keys)
    x, y = np.array([p[0] for p in k], float), np.array([p[1] for p in k], float)
    h, d = np.diff(x), np.diff(y) / np.diff(x)
    m = np.zeros(len(x))
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(x) - 1):
        if d[i - 1] * d[i] > 0:
            a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (a + b) / (a / d[i - 1] + b / d[i])

    def f(q):
        i = int(np.clip(np.searchsorted(x, q) - 1, 0, len(x) - 2))
        t = min(1.0, max(0.0, (q - x[i]) / h[i]))
        return float((1 + 2 * t) * (1 - t) ** 2 * y[i] + t * (1 - t) ** 2 * h[i] * m[i] + t * t * (3 - 2 * t) * y[i + 1] + t * t * (t - 1) * h[i] * m[i + 1])

    return f


def sm(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def rounded(pts, r, n=4):
    """A polygon with its corners rounded; r is one radius or one for each corner."""
    out = []
    k = len(pts)
    for i in range(k):
        p, a, b = Vector(pts[i]), Vector(pts[i - 1]), Vector(pts[(i + 1) % k])
        q = r[i] if isinstance(r, (list, tuple)) else r
        u, v = (a - p).normalized(), (b - p).normalized()
        c = min(q, (a - p).length * 0.45, (b - p).length * 0.45)
        s, e = p + u * c, p + v * c
        for j in range(n + 1):
            t = j / n
            out.append((1 - t) ** 2 * s + 2 * t * (1 - t) * p + t * t * e)
    return out


def grown(poly, d):
    """The polygon moved outward by d."""
    n = len(poly)
    area = sum(poly[i].x * poly[(i + 1) % n].y - poly[(i + 1) % n].x * poly[i].y for i in range(n))
    s = 1 if area > 0 else -1
    out = []
    for i in range(n):
        a, p, b = poly[i - 1], poly[i], poly[(i + 1) % n]
        e, f = (p - a).normalized(), (b - p).normalized()
        n1, n2 = Vector((e.y, -e.x)) * s, Vector((f.y, -f.x)) * s
        m = n1 + n2
        m = m / max(0.35, m.length_squared / 2) if m.length > 1e-6 else n1
        out.append(p + m * d)
    return out


def inside(poly, x, y):
    c = False
    for i in range(len(poly)):
        a, b = poly[i - 1], poly[i]
        if (a.y > y) != (b.y > y) and x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x:
            c = not c
    return c


def ring(cy, cz, r, n=26):
    return [Vector((cy + r * math.cos(math.tau * i / n), cz + r * math.sin(math.tau * i / n))) for i in range(n)]


# ---------------------------------------------------------------- the skin
class Shell:
    def __init__(self, s, inset=0.0, stations=72, fine=2):
        self.s, self.inset = s, inset
        self.f = {k: curve(s[k]) for k in ("top", "belt", "half", "roof", "sill", "crown")}
        L = s["len"] / 2
        self.L = L
        self.fine = fine
        ends = [0.0, 0.004, 0.012, 0.025, 0.045, 0.07, 0.10, 0.135]
        mid = np.linspace(-L + 0.17, L - 0.17, stations)
        self.ys = [-L + e for e in ends] + list(mid) + [L - e for e in reversed(ends)]
        if stations < 50:
            self.ys = [-L, -L + 0.03, -L + 0.10] + list(mid) + [L - 0.10, L - 0.03, L]

    def half(self, y):
        """The right half of one cross section, from the middle of the floor up to the middle of the roof."""
        q = {k: f(y) for k, f in self.f.items()}
        s, L, w = self.s, self.L, q["half"]
        zb, belt, top, wt, cr = q["sill"], q["belt"], q["top"], q["roof"], q["crown"]
        ww = w - 0.022
        edge = top - cr
        flank = max(edge - belt, 0.012)
        rr = min(0.075, flank * 0.5)  # how round the edge of the roof is
        bulge = s.get("bulge", 0.02) * min(1.0, flank / 0.4)
        P0 = (ww - 0.028, belt + 0.008)
        P1 = (wt + rr * 0.42, edge - rr)
        lines = s.get("crease", 0.012)
        pts = [(0, zb), (w * 0.55, zb), (w * 0.90, zb + 0.004), (w * 0.965, zb + 0.030), (w * 0.985, zb + 0.10), (w * 0.997, zb + (belt - zb) * 0.38),
               (w, zb + (belt - zb) * 0.56), (w - 0.002, belt - 0.135), (w - lines, belt - 0.105), (w - 0.012, belt - 0.045), (ww, belt - 0.010), P0]
        for t in (0.25, 0.5, 0.75):
            pts.append((P0[0] + (P1[0] - P0[0]) * t + bulge * 4 * t * (1 - t), P0[1] + (P1[1] - P0[1]) * t))
        pts += [P1, (wt - rr * 0.10, edge - rr * 0.28), (wt - rr * 0.95, edge + cr * 0.10), (wt * 0.70, edge + cr * 0.52), (wt * 0.36, edge + cr * 0.87), (0, top)]
        # rounded nose and tail
        end = min(y + L, L - y)
        R = s.get("nose", 0.15) if y > 0 else s.get("tailr", 0.11)
        f = min(1.0, end / R)
        k = 1 - math.sqrt(max(0.0, 1 - (1 - f) ** 2))
        zc = 0.52
        out = []
        for x, z in pts:
            x *= 1 - k * 0.075
            z = zc + (z - zc) * (1 - k * 0.17)
            out.append(self.warp(x, y, z, w))
        return out

    def warp(self, x, y, z, w):
        """Seen from above the ends are bowed, and seen from the side they lean."""
        s, L = self.s, self.L
        b, lean = (s["bow"][0], s["lean"][0]) if y > 0 else (s["bow"][1], s["lean"][1])
        k = sm(L - 1.0, L, abs(y))
        d = (b * (min(abs(x), w) / w) ** 2.2 + lean * max(0.0, z - 0.5)) * k
        return Vector((x, y - math.copysign(d, y), z))

    def section(self, y):
        c = self.half(y)
        n = self.fine
        out = []
        for i in range(len(c) - 1):
            p0, p1, p2, p3 = c[max(0, i - 1)], c[i], c[i + 1], c[min(len(c) - 1, i + 2)]
            m1, m2 = (p2 - p0) * 0.5, (p3 - p1) * 0.5
            d = (p2 - p1).length
            for m in (m1, m2):  # no loops next to short pieces
                if m.length > d * 1.1:
                    m *= d * 1.1 / m.length
            for j in range(n):
                t = j / n
                a = (1 + 2 * t) * (1 - t) ** 2 * p1 + t * (1 - t) ** 2 * m1 + t * t * (3 - 2 * t) * p2 + t * t * (t - 1) * m2
                out.append(a)
        out.append(c[-1])
        return out

    def build(self):
        bm = bmesh.new()
        rows = []
        for y in self.ys:
            h = self.section(y)
            if self.inset:
                h = [Vector((max(0.0, p.x - self.inset) if i and p.x > 0.05 else p.x, p.y * (1 - self.inset / self.L), p.z + (self.inset if p.z < 0.6 else -self.inset * sm(0.62, 0.9, p.z)))) for i, p in enumerate(h)]
            r = [bm.verts.new(p) for p in h]
            l = [bm.verts.new((-p.x, p.y, p.z)) for p in h[1:-1]]
            rows.append((r, l))
        m = len(rows[0][0])
        for (r0, l0), (r1, l1) in zip(rows, rows[1:]):
            a = r0 + l0[::-1]
            b = r1 + l1[::-1]
            n = len(a)
            for i in range(n):
                bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        for (r, l), flip in ((rows[0], False), (rows[-1], True)):  # close the ends with strips from the floor to the hood
            for side in (r, [r[0]] + l + [r[-1]]):
                lo, hi = 0, m - 1
                while hi - lo > 1:
                    q = [side[lo], side[lo + 1], side[hi - 1], side[hi]]
                    q = list(dict.fromkeys(q))
                    if len(q) > 2:
                        bm.faces.new(q)
                    lo, hi = lo + 1, hi - 1
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if self.inset:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        return bm


AX = {"side": (1, 2), "front": (0, 2), "top": (0, 1)}


class Car:
    def __init__(self, name, s):
        self.name, self.s = name, s
        self.shell = Shell(s)
        self.bm = self.shell.build()
        bmesh.ops.triangulate(self.bm, faces=[f for f in self.bm.faces if len(f.verts) > 4])
        self.tag = self.bm.faces.layers.string.new("part")
        for f in self.bm.faces:
            f[self.tag] = b"paint"
        self.smooth = BVHTree.FromBMesh(self.bm)
        self.normals = [f.normal.copy() for f in self.bm.faces]
        me = bpy.data.meshes.new("ref")
        self.bm.to_mesh(me)
        me.set_sharp_from_angle(angle=math.radians(32))
        self.ref = me
        self.refn = [tuple(c.vector) for c in me.corner_normals]
        self.extra = Parts()
        self.glass = []  # (faces as coordinate lists, name)

    # ------------------------------------------------------------ cutting
    def cut(self, view, poly, where):
        """Cut the outline into the skin and return the faces inside it. where(center, normal) says which part of the skin is meant."""
        a, b = AX[view]
        poly = [Vector(p) for p in poly]
        xs, ys = [p.x for p in poly], [p.y for p in poly]
        box = (min(xs) - 0.02, max(xs) + 0.02, min(ys) - 0.02, max(ys) + 0.02)
        for i in range(len(poly)):
            p, q = poly[i - 1], poly[i]
            if (q - p).length < 1e-5:
                continue
            lo = (min(p.x, q.x) - 1e-4, min(p.y, q.y) - 1e-4)
            hi = (max(p.x, q.x) + 1e-4, max(p.y, q.y) + 1e-4)
            faces = []
            for f in self.bm.faces:
                c = f.calc_center_median()
                if not where(c, f.normal):
                    continue
                u = [v.co[a] for v in f.verts]
                w = [v.co[b] for v in f.verts]
                if max(u) < lo[0] or min(u) > hi[0] or max(w) < lo[1] or min(w) > hi[1]:
                    continue
                faces.append(f)
            if not faces:
                continue
            co, no = [0, 0, 0], [0, 0, 0]
            d = (q - p).normalized()
            co[a], co[b] = p.x, p.y
            no[a], no[b] = -d.y, d.x
            geom = list({e for f in faces for e in f.edges}) + list({v for f in faces for v in f.verts}) + faces
            bmesh.ops.bisect_plane(self.bm, geom=geom, dist=2e-5, plane_co=co, plane_no=no)
        out = []
        for f in self.bm.faces:
            c = f.calc_center_median()
            if box[0] < c[a] < box[1] and box[2] < c[b] < box[3] and where(c, f.normal) and inside(poly, c[a], c[b]):
                out.append(f)
        return out

    def paint(self, faces, part):
        for f in faces:
            f[self.tag] = part.encode()

    def window(self, view, poly, where, name, seal=0.018):
        """Glass a little below the skin, with a black seal around it."""
        poly = [Vector(p) for p in poly]
        self.paint(self.cut(view, grown(poly, seal), where), "black")
        faces = self.cut(view, poly, where)
        data = [[(v.co.copy(), self.normal(f, v)) for v in f.verts] for f in faces]
        self.glass.append((name, data))
        edge = {e for f in faces for e in f.edges if len([q for q in e.link_faces if q in set(faces)]) == 1}
        for e in edge:  # the step down to the glass
            p, q = e.verts[0].co, e.verts[1].co
            n = self.normal(e.link_faces[0], e.verts[0])
            self.extra.face([p, q, q - n * 0.022, p - n * 0.022], "black", both=True)
        bmesh.ops.delete(self.bm, geom=faces, context="FACES")

    def seam(self, view, poly, where, w=0.0035):
        """The gap around a door or the hood."""
        poly = [Vector(p) for p in poly]
        outer = set(self.cut(view, grown(poly, w), where))
        inner = set(self.cut(view, grown(poly, -w), where))
        outer = {f for f in self.bm.faces if f in outer or f in inner} if False else set(self.cut(view, grown(poly, w), where))
        self.paint([f for f in outer if f not in inner and f[self.tag] in (b"paint", b"black")], "seam")

    def normal(self, f, v):
        """The normal of the uncut skin here, so cutting leaves no marks in the reflections."""
        p = v.co.lerp(f.calc_center_median(), 0.08)
        loc, n, i, d = self.smooth.find_nearest(p)
        if i is None:
            return f.normal
        poly = self.ref.polygons[i]
        vs = [self.ref.vertices[k].co for k in poly.vertices]
        w = [1.0 / max(1e-6, (p - c).length) ** 2 for c in vs]
        out = Vector()
        for k, li in enumerate(poly.loop_indices):
            out += Vector(self.refn[li]) * w[k]
        out = out.normalized() if out.length > 1e-9 else f.normal
        return out if out.dot(f.normal) > 0.3 else f.normal

    # ------------------------------------------------------------ one car
    def arches(self):
        s = self.s
        r = s["wheel"] + s.get("gap", 0.055)
        for y in s["axles"]:
            for side in (-1, 1):
                where = lambda c, n, side=side: c.x * side > 0.45
                c = ring(y, s["wheel"], r)
                if s.get("flare"):
                    self.paint(self.cut("side", ring(y, s["wheel"], r + s["flare"]), where), "black")
                faces = self.cut("side", c, where)
                keep = set(faces)
                edges = [e for f in faces for e in f.edges if len(e.link_faces) == 2 and any(q not in keep for q in e.link_faces)]
                for e in set(edges):
                    p, q = e.verts[0].co, e.verts[1].co
                    self.extra.face([p, q, Vector((side * 0.52, q.y, q.z)), Vector((side * 0.52, p.y, p.z))], "under", both=True)
                bmesh.ops.delete(self.bm, geom=faces, context="FACES")
                # a dark inner wall with a brake disc in front of it
                self.extra.disc((side * 0.525, y, s["wheel"]), r * 1.05, side, "under")

    def build(self):
        s = self.s
        L = s["len"] / 2
        self.arches()
        for f in self.bm.faces:
            c = f.calc_center_median()
            if f.normal.z < -0.75 and c.z < s["sill"][0][1] + 0.12:
                f[self.tag] = b"under"
        if s.get("clad"):  # unpainted plastic along the bottom
            for side in (-1, 1):
                band = [(-L, 0.0), (L, 0.0), (L, s["clad"]), (-L, s["clad"])]
                self.paint([f for f in self.cut("side", band, lambda c, n, side=side: c.x * side > 0.4) if f[self.tag] == b"paint"], "black")
            for sg in (-1, 1):
                band = [(-1.1, 0.0), (1.1, 0.0), (1.1, s["clad"] + 0.05), (-1.1, s["clad"] + 0.05)]
                self.paint([f for f in self.cut("front", band, lambda c, n, sg=sg: n.y * sg > 0.45) if f[self.tag] == b"paint"], "black")
        for side in (-1, 1):
            flank = lambda c, n, side=side: n.x * side > 0.25 and c.x * side > 0.3
            for name, poly, r in s["doors"]:
                self.seam("side", rounded(poly, r), flank)
            for name, poly, r in s["windows"]:
                self.window("side", rounded(poly, r), flank, "window" if name == "front" and side < 0 else "glass")
        if "hood" in s:
            self.seam("top", rounded(s["hood"], 0.09), lambda c, n: n.z > 0.2 and c.y > 0.5)
        if "trunk" in s:
            self.seam("top", rounded(s["trunk"], 0.06), lambda c, n: n.z > 0.2 and c.y < -0.8 and c.z < 1.3)
        front = lambda c, n: n.y > 0.12 and c.y > L - 0.75 and c.z < s["cowl"]
        rear = lambda c, n: n.y < -0.12 and c.y < -L + 0.62
        self.window(s["shield"][0], rounded(s["shield"][1], 0.07), lambda c, n: n.y > 0.15 and n.z > 0.1 and c.z > s["cowl"] - 0.02 and c.y < L - 0.6, "glass", 0.03)
        if "back" in s:
            self.window(s["back"][0], rounded(s["back"][1], 0.07), lambda c, n: n.y < -0.12 and c.z > s["back"][2], "glass", 0.025)
        for part, poly, r in s["face"]:
            for sg in ((-1, 1) if part.startswith("2") else (1,)):
                p = rounded([(x * sg, z) for x, z in poly], r)
                self.paint(self.cut("front", p, front), part.lstrip("2"))
        for part, poly, r in s["tail"]:
            for sg in ((-1, 1) if part.startswith("2") else (1,)):
                p = rounded([(x * sg, z) for x, z in poly], r)
                self.paint(self.cut("front", p, rear), part.lstrip("2"))
        if "bed" in s:
            self.bed()
        self.inner()
        self.details()

    def at(self, view, a, b, sign=1):
        """The point of the skin seen from the side, the front or above at these two coordinates, and its normal."""
        i, j = AX[view]
        k = 3 - i - j
        o, d = [0.0] * 3, [0.0] * 3
        o[i], o[j], o[k], d[k] = a, b, 4.0 * sign, -sign
        loc, n, ix, _ = self.smooth.ray_cast(Vector(o), Vector(d))
        return (loc, n) if loc else (Vector((a if i == 0 else 0, a if i == 1 else b if j == 1 else 0, b if j == 2 else 1)), Vector((0, 0, 1)))

    def bed(self):
        """The open box of a pickup."""
        y0, y1, w = self.s["bed"]
        faces = self.cut("top", rounded([(-w, y0), (w, y0), (w, y1), (-w, y1)], 0.05), lambda c, n: n.z > 0.35 and c.y < -0.8)
        rim = [e for f in faces for e in f.edges]
        keep = set(faces)
        for e in {e for e in rim if any(q not in keep for q in e.link_faces)}:
            p, q = e.verts[0].co, e.verts[1].co
            self.extra.face([p, q, Vector((q.x, q.y, 0.66)), Vector((p.x, p.y, 0.66))], "bed", both=True)
        bmesh.ops.delete(self.bm, geom=faces, context="FACES")
        for i in range(12):  # a ribbed floor
            x = -w + (i + 0.5) * 2 * w / 12
            self.extra.box((x, (y0 + y1) / 2, 0.66), (w / 6 - 0.03, y1 - y0, 0.02), "bed")
        self.extra.box((0, (y0 + y1) / 2, 0.65), (2 * w, y1 - y0, 0.015), "bed")
        for x in (-1, 1):
            self.extra.box((x * (w - 0.09), self.s["axles"][1], 0.80), (0.20, 0.86, 0.30), "bed", 0.05)

    def inner(self):
        """The inside of the roof, pillars and doors, seen through the glass."""
        s = self.s
        sh = Shell(s, 0.045, 44, 1)
        me = sh.build()
        keep, self.bm, old = self.bm, me, self.tag
        self.tag = me.faces.layers.string.new("part")
        for f in me.faces:
            f[self.tag] = b"in"
        gone = []
        for side in (-1, 1):
            flank = lambda c, n, side=side: n.x * side < -0.2 and c.x * side > 0.3
            for name, poly, r in s["windows"]:
                gone += self.cut("side", rounded(poly, r, 2), flank)
        gone += self.cut(s["shield"][0], rounded(s["shield"][1], 0.07, 2), lambda c, n: n.y < -0.1 and c.z > s["cowl"] - 0.05 and c.y < s["len"] / 2 - 0.6)
        if "back" in s:
            gone += self.cut(s["back"][0], rounded(s["back"][1], 0.07, 2), lambda c, n: n.y > 0.1 and c.z > s["back"][2] - 0.05)
        for y in s["axles"]:
            for side in (-1, 1):
                gone += self.cut("side", ring(y, s["wheel"], s["wheel"] + s.get("gap", 0.055) + 0.012, 18), lambda c, n, side=side: c.x * side > 0.45)
        y0, y1 = s["cabin"]
        gone += [f for f in me.faces if not y0 < f.calc_center_median().y < y1 or f.calc_center_median().z < 0.30]
        bmesh.ops.delete(me, geom=list(set(f for f in gone if f.is_valid)), context="FACES")
        for f in me.faces:
            c = f.calc_center_median()
            self.extra.face([v.co for v in f.verts], "liner" if c.z > s["belt"][len(s["belt"]) // 2][1] + 0.12 else "cloth2", smooth=True)
        me.free()
        self.bm, self.tag = keep, old

    def details(self):
        s, X = self.s, self.extra
        L = s["len"] / 2
        belt = curve(s["belt"])
        half = curve(s["half"])
        # floor, firewall, dash and wheel
        y0, y1 = s["cabin"]
        w = half(0) - 0.10
        X.box((0, (y0 + y1) / 2, curve(s["sill"])(0) + 0.05), (1.02, y1 - y0, 0.04), "cloth2")
        X.box((0, 0.0, curve(s["sill"])(0) + 0.05), (2 * w, 1.3, 0.04), "cloth2")
        X.box((0, y1 - 0.02, 0.60), (2 * w, 0.05, 0.64), "dash")
        well = lambda y: any(abs(y - a) < s["wheel"] + 0.30 for a in s["axles"])  # beside a wheel there is less room
        X.box((0, y0 + 0.02, 0.60), (1.02 if well(y0) else 2 * w, 0.05, 0.66), "cloth2")
        dy = s["dash"]
        dz = belt(dy) - 0.015
        X.box((0, dy, dz - 0.09), (2 * w - 0.03, 0.40, 0.17), "dash", 0.05)
        X.box((0, dy + 0.22, dz - 0.06), (2 * curve(s["roof"])(dy + 0.3) - 0.22, 0.34, 0.07), "dash", 0.02)
        X.box((-s["seat"][0], dy - 0.13, dz + 0.015), (0.34, 0.16, 0.07), "dash", 0.03)
        X.box((0, dy - 0.205, dz - 0.10), (0.24, 0.02, 0.12), "seam", 0.006)
        sx, sy, sz = s["seat"]
        if not s.get("bench"):
            X.box((0, sy + 0.12, sz - 0.05), (0.18, 0.95, 0.16), "dash", 0.03)
            X.tube((0, sy + 0.32, sz + 0.02), (0, sy + 0.36, sz + 0.14), 0.014, "dash", 8)
        c = Vector((-sx, sy + 0.44, sz + 0.41))
        tilt = Matrix.Rotation(math.radians(62), 3, "X")
        n = 22
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            X.tube(c + tilt @ Vector((0.185 * math.cos(a0), 0.185 * math.sin(a0), 0)), c + tilt @ Vector((0.185 * math.cos(a1), 0.185 * math.sin(a1), 0)), 0.014, "black", 6, caps=False)
        for a in (0.0, math.pi, -math.pi / 2):
            X.tube(c, c + tilt @ Vector((0.18 * math.cos(a), 0.18 * math.sin(a), 0)), 0.013, "black", 6)
        X.ball(c, (0.13, 0.13, 0.05), "black", 12, tilt)
        X.tube(c, (c.x, dy - 0.05, dz - 0.07), 0.03, "dash", 8)
        # seats
        rows = [(sy, [-sx, sx], 0.50)] + [(y, [0.0], 2 * w - 0.16) if wide else (y, [-sx, sx], 0.50) for y, wide in s.get("rows", [])]
        for y, xs, wide in rows:
            if wide > 1.02 and well(y - 0.2):
                X.box((0, y - 0.24, s["wheel"] * 2 + 0.16), (wide, 0.16, 0.12), "cloth2", 0.03, Matrix.Rotation(math.radians(15), 3, "X"))
                wide = 1.02
            for x in xs:
                X.box((x, y + 0.10, sz - 0.075), (wide, 0.54, 0.15), "cloth", 0.05, Matrix.Rotation(math.radians(7), 3, "X"))
                X.box((x, y - 0.235, sz + 0.27), (wide * 0.96, 0.13, 0.62), "cloth", 0.05, Matrix.Rotation(math.radians(15), 3, "X"))
                X.box((x, y, sz - 0.19), (wide * 0.8, 0.40, 0.12), "cloth2")
                for hx in ((x,) if wide < 0.6 else (x - wide * 0.33, x + wide * 0.33)):
                    X.box((hx, y - 0.345, sz + 0.665), (0.25, 0.09, 0.16), "cloth", 0.035, Matrix.Rotation(math.radians(12), 3, "X"))
                    X.tube((hx, y - 0.33, sz + 0.52), (hx, y - 0.34, sz + 0.62), 0.03, "cloth2", 8)
        for side in (-1, 1):
            # mirrors
            my, mz = s["mirror"]
            p, _ = self.at("side", my, mz, side)
            X.box(p + Vector((side * 0.115, -0.01, 0.055)), (0.17, 0.085, 0.125), s.get("mirrormat", "paint"), 0.030)
            X.box(p + Vector((side * 0.115, -0.056, 0.055)), (0.135, 0.006, 0.09), "mirror", 0.002)
            X.box(p + Vector((side * 0.02, 0, 0.005)), (0.10, 0.05, 0.035), "black", 0.012)
            # handles
            for hy, hz in s["handles"]:
                p, n_ = self.at("side", hy, hz, side)
                X.box(p + Vector((side * 0.004, 0, -0.002)), (0.012, 0.21, 0.055), "seam", 0.005)
                X.box(p + Vector((side * 0.024, 0, 0.004)), (0.022, 0.19, 0.030), s.get("handlemat", "paint"), 0.009)
            if s.get("strip"):  # a rubbing strip along the doors
                a, b, z = s["strip"]
                for i in range(16):
                    u0, u1 = a + (b - a) * i / 16, a + (b - a) * (i + 1) / 16
                    p, q = self.at("side", u0, z, side)[0], self.at("side", u1, z, side)[0]
                    o = Vector((side * 0.008, 0, 0))
                    X.tube(p + o, q + o, 0.017, "black", 6, caps=i in (0, 15))
            if s.get("rails"):
                a, b, x = s["rails"]
                zt = curve(s["top"])
                last = None
                for i in range(13):
                    u = a + (b - a) * i / 12
                    z = self.at("top", side * x, u, 1)[0].z + 0.045 * min(1, 3 * min(i, 12 - i) / 12 + 0.15)
                    p = Vector((side * x, u, z))
                    if last:
                        X.tube(last, p, 0.014, "black", 7)
                    last = p
        # wipers
        cy, cz = s["wipe"]
        for x0, x1 in ((-0.52, 0.04), (0.02, 0.58)):
            a = self.at("top", x0, cy, 1)
            b = self.at("top", x1, cy - 0.055, 1)
            X.tube(a[0] + a[1] * 0.012, b[0] + b[1] * 0.012, 0.0075, "black", 5)
        # bumper lines, plates and exhaust
        for sg, z, kind in ((1, s["plates"][0], "front"), (-1, s["plates"][1], "rear")):
            p, n_ = self.at("front", 0.0, z, sg)
            t = Matrix.Rotation(math.atan2(n_.z, abs(n_.y)) * sg, 3, "X")
            if any(b[0] == sg and abs(b[1] - z) < 0.16 for b in s.get("bumper", [])):
                p, t = p + Vector((0, 0.066 * sg, 0)), Matrix.Identity(3)
            X.box(p + Vector((0, 0.002 * sg, 0)), (0.36, 0.012, 0.18), "black", 0.003, t)
            X.box(p + Vector((0, 0.010 * sg, 0)), (0.31, 0.008, 0.15), "plate", 0.0, t)
            for i, bit in enumerate("1101011"):
                if bit == "1":
                    X.box(p + Vector((-0.108 + 0.036 * i, 0.0150 * sg, -0.006)), (0.020, 0.003, 0.066), "ink", 0.0, t)
        X.tube((0.50, -L + 0.60, s["sill"][0][1] - 0.01), (0.50, -L + 0.13, s["sill"][0][1] - 0.015), 0.028, "rimdark", 12)
        X.box((0, 0, s["sill"][0][1] + 0.03), (1.15, s["len"] - 0.7, 0.10), "under")
        if s.get("bumper"):  # steel bumpers standing out from the body
            for sg, z, h, m in s["bumper"]:
                last = None
                for i in range(15):
                    x = -0.95 + 1.9 * i / 14
                    p, _ = self.at("front", x * 0.94, max(z, 0.46), sg)
                    q = Vector((x * half(sg * (L - 0.25)) / 0.95, p.y + 0.055 * sg, z))
                    if last:
                        X.slab(last, q, h, 0.075 * sg, m)
                    last = q
        if s.get("aerial"):
            x, y = s["aerial"]
            p, _ = self.at("top", x, y, 1)
            X.tube(p, p + Vector((0, -0.16, 0.42)), 0.004, "black", 5)

    # ------------------------------------------------------------ out
    def done(self):
        """Body, glass, the driver's window and the far version, as objects."""
        out = []
        P = Parts()
        for f in self.bm.faces:
            P.face([v.co for v in f.verts], f[self.tag].decode(), normals=[self.normal(f, v) for v in f.verts])
        P.join(self.extra)
        out.append(P.object(self.name + "_body"))
        for kind in ("glass", "window"):
            G = Parts()
            for name, data in self.glass:
                if name == kind:
                    for f in data:
                        G.face([c - n * 0.008 for c, n in f], "glass", normals=[n for _, n in f])
            out.append(G.object(f"{self.name}_{kind}"))
        out.append(self.far())
        return out

    def far(self):
        """One simple shape for a distance: the same skin with few faces and the windows painted on."""
        s = self.s
        keep, tag = self.bm, self.tag
        self.bm = Shell(s, 0.0, 26, 1).build()
        self.tag = self.bm.faces.layers.string.new("part")
        L = s["len"] / 2
        for f in self.bm.faces:
            f[self.tag] = b"paint" if f.normal.z > -0.6 else b"under"
        for side in (-1, 1):
            flank = lambda c, n, side=side: n.x * side > 0.25 and c.x * side > 0.3
            for name, poly, r in s["windows"]:
                self.paint(self.cut("side", poly, flank), "seam")
            for y in s["axles"]:
                bmesh.ops.delete(self.bm, geom=self.cut("side", ring(y, s["wheel"], s["wheel"] + 0.05, 10), flank), context="FACES")
        self.paint(self.cut(s["shield"][0], s["shield"][1], lambda c, n: n.y > 0.1 and c.z > s["cowl"] - 0.02 and c.y < L - 0.6), "seam")
        if "back" in s:
            self.paint(self.cut(s["back"][0], s["back"][1], lambda c, n: n.y < -0.1 and c.z > s["back"][2]), "seam")
        if "bed" in s:
            y0, y1, w = s["bed"]
            self.paint(self.cut("top", [(-w, y0), (w, y0), (w, y1), (-w, y1)], lambda c, n: n.z > 0.35 and c.y < -0.8), "bed")
        for group, sg in ((s["face"], 1), (s["tail"], -1)):
            for part, poly, r in group:
                if part.lstrip("2") in ("head", "tail", "black", "lens"):
                    for m in ((-1, 1) if part.startswith("2") else (1,)):
                        self.paint(self.cut("front", [(x * m, z) for x, z in poly], lambda c, n: n.y * sg > 0.12 and abs(c.y) > L - 0.75 and c.z < 1.4), part.lstrip("2"))
        P = Parts()
        for f in self.bm.faces:
            P.face([v.co for v in f.verts], f[self.tag].decode(), smooth=True)
        self.bm.free()
        self.bm, self.tag = keep, tag
        P.box((0, 0, 0.42), (1.0, s["len"] - 0.5, 0.30), "under")
        return P.object(self.name + "_far", weld=True)


class Parts:
    """Loose faces, each with a part name; becomes one mesh with the five materials."""

    def __init__(self):
        self.faces = []

    def face(self, pts, part, normals=None, smooth=False, both=False):
        self.faces.append(([Vector(p) for p in pts], part, normals, smooth))
        if both:
            self.faces.append(([Vector(p) for p in pts[::-1]], part, normals[::-1] if normals else None, smooth))

    def join(self, o):
        self.faces += o.faces

    def _bm(self, t, M, part):
        nm = M.to_3x3()
        for v in t.verts:
            v.normal_update()
        t.normal_update()
        for f in t.faces:
            smooth = not all(abs(abs(f.normal.dot(l.vert.normal)) - 1) < 0.02 for l in f.loops)
            ns = [(nm @ (l.vert.normal if l.vert.normal.dot(f.normal) > 0.80 else f.normal)).normalized() for l in f.loops] if smooth else None
            self.faces.append(([M @ v.co for v in f.verts], part, ns, False))
        t.free()

    def box(self, c, size, part, bevel=0.0, rot=None):
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1)
        bmesh.ops.scale(t, vec=size, verts=t.verts)
        if bevel:
            bmesh.ops.bevel(t, geom=t.edges[:], offset=min(bevel, min(size) * 0.45), segments=1 if part in ("cloth", "cloth2", "dash", "bed", "seam", "black") else 2, affect="EDGES", profile=0.5)
        self._bm(t, Matrix.Translation(c) @ (rot.to_4x4() if rot else Matrix()), part)

    def tube(self, a, b, r, part, n=8, r2=None, caps=True):
        a, b = Vector(a), Vector(b)
        if (b - a).length < 1e-6:
            return
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=caps, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=(b - a).length)
        q = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
        self._bm(t, Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4(), part)

    def ball(self, c, size, part, seg=12, rot=None):
        t = bmesh.new()
        bmesh.ops.create_uvsphere(t, u_segments=seg, v_segments=max(6, seg // 2), radius=0.5)
        bmesh.ops.scale(t, vec=size, verts=t.verts)
        self._bm(t, Matrix.Translation(c) @ (rot.to_4x4() if rot else Matrix()), part)

    def disc(self, c, r, side, part, n=20):
        pts = [Vector((c[0], c[1] + r * math.cos(math.tau * i / n), c[2] + r * math.sin(math.tau * i / n))) for i in range(n)]
        self.face(pts if side > 0 else pts[::-1], part, both=True)

    def slab(self, a, b, h, d, part):
        """A piece of bumper from a to b: h high, d deep."""
        up, back = Vector((0, 0, h / 2)), Vector((0, -d, 0))
        soft = Vector((0, -d * 0.25, 0))
        P = lambda p: [p + back + up, p + soft + up, p + up * 0.75, p - up * 0.75, p + soft - up, p + back - up]
        A, B = P(a), P(b)
        for i in range(5):
            q = [A[i], B[i], B[i + 1], A[i + 1]]
            self.face(q if d < 0 else q[::-1], part)
        self.face(A if d > 0 else A[::-1], part, both=True)
        self.face(B if d < 0 else B[::-1], part, both=True)

    def lathe(self, prof, part, n=28, side=1):
        """A ring around the axle (x): prof is a list of (x, radius)."""
        for i in range(n):
            a, b = math.tau * i / n, math.tau * (i + 1) / n
            at = lambda q, e: Vector((q[0], q[1] * math.cos(e), q[1] * math.sin(e)))
            for k in range(len(prof) - 1):
                p, q = prof[k], prof[k + 1]
                d = Vector((q[1] - p[1], p[0] - q[0])).normalized()
                nn = lambda e: Vector((d.x, d.y * math.cos(e), d.y * math.sin(e)))
                f = [at(p, a), at(p, b), at(q, b), at(q, a)]
                ns = [nn(a), nn(b), nn(b), nn(a)]
                g = (f[1] - f[0]).cross(f[3] - f[0])
                if g.length < 1e-9:
                    g = (f[2] - f[1]).cross(f[3] - f[1])
                if g.dot(ns[0]) < 0:
                    f, ns = f[::-1], ns[::-1]
                f2 = list(dict.fromkeys(tuple(v) for v in f))
                if len(f2) < 3:
                    continue
                ns = [ns[[tuple(v) for v in f].index(v)] for v in f2]
                self.faces.append(([Vector(v) for v in f2], part, ns, False))

    def object(self, name, weld=False):
        """Normals are given for every corner; vertices with the same place, normal and color become one again on export."""
        bm = bmesh.new()
        col = bm.loops.layers.float_color.new("Color")
        want = []
        spots, near = {}, {}
        for pts, part, ns, smooth in self.faces:  # corners that almost agree get exactly the same normal, so that they can share a vertex
            for i, n in enumerate(ns or []):
                group = near.setdefault((tuple(round(q, 4) for q in pts[i]), part), [])
                for g in group:
                    if g.dot(n) > 0.985:
                        ns[i] = g
                        break
                else:
                    group.append(n)

        def spot(p, part):
            k = (tuple(round(q, 4) for q in p), part)
            if k not in spots:
                spots[k] = bm.verts.new(p)
            return spots[k]

        for pts, part, ns, smooth in self.faces:
            uniq = []
            nn = []
            for i, p in enumerate(pts):
                if not any((p - q).length < 1e-6 for q in uniq):
                    uniq.append(p)
                    nn.append(ns[i] if ns else None)
            if len(uniq) < 3:
                continue
            try:
                f = bm.faces.new([spot(p, part) for p in uniq])
            except ValueError:  # the back of a face that is seen from both sides
                f = bm.faces.new([bm.verts.new(p) for p in uniq])
            f.normal_update()
            if f.calc_area() < 1e-9:
                bm.faces.remove(f)
                continue
            f.material_index = MATS.index(part) if part in MATS else 1
            c = COLORS.get(part, (1, 1, 1))
            for l in f.loops:
                l[col] = (*c, 1)
            f.smooth = True
            want.append((nn, smooth, f.normal.copy()))
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        used = sorted({p.material_index for p in me.polygons})
        for i in used:
            me.materials.append(material(MATS[i]))
        for p in me.polygons:
            p.material_index = used.index(p.material_index)
        normals = [None] * len(me.loops)
        if weld or any(w[1] for w in want):  # smooth where asked, by the angle between faces that touch
            at = {}
            for p, (nn, smooth, fn) in zip(me.polygons, want):
                if smooth:
                    for vi in p.vertices:
                        at.setdefault(tuple(round(q, 4) for q in me.vertices[vi].co), []).append((fn, p.area))
        for p, (nn, smooth, fn) in zip(me.polygons, want):
            for k, li in enumerate(p.loop_indices):
                if smooth:
                    v = Vector()
                    for o, ar in at[tuple(round(q, 4) for q in me.vertices[me.loops[li].vertex_index].co)]:
                        if o.dot(fn) > 0.75:
                            v += o * ar
                    normals[li] = v.normalized() if v.length > 1e-12 else fn
                else:
                    normals[li] = nn[k] if nn[k] is not None and nn[k].dot(fn) > 0.05 else fn
        me.normals_split_custom_set([tuple(n) for n in normals])
        bm.free()
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        me.color_attributes.active_color_index = 0
        me.color_attributes.render_color_index = 0
        return ob


# ---------------------------------------------------------------- wheels: the axle is x, the outside is +x
def wheels():
    out = []
    for name, r, w, rim, style in (("wheel_a", 0.315, 0.195, 0.205, "alloy"), ("wheel_b", 0.36, 0.235, 0.235, "alloy2"), ("wheel_c", 0.315, 0.19, 0.195, "cap")):
        P = Parts()
        h = w / 2
        P.lathe([(-h * 0.80, rim), (-h * 0.99, rim + (r - rim) * 0.35), (-h, rim + (r - rim) * 0.62), (-h * 0.90, r - 0.018), (-h * 0.74, r - 0.004), (-h * 0.1, r), (h * 0.1, r), (h * 0.74, r - 0.004), (h * 0.90, r - 0.018), (h, rim + (r - rim) * 0.62), (h * 0.99, rim + (r - rim) * 0.35), (h * 0.80, rim)], "tire", 36)
        for x in (-0.55, -0.18, 0.18, 0.55):  # grooves
            P.lathe([(h * x - 0.004, r + 0.0008), (h * x + 0.004, r + 0.0008)], "seam", 36)
        P.lathe([(h * 0.80, rim + 0.004), (h * 0.86, rim - 0.004), (h * 0.80, rim - 0.020), (h * 0.30, rim - 0.030), (-h * 0.8, rim - 0.026)], "rim", 36)
        P.lathe([(h * 0.05, rim - 0.028), (h * 0.03, 0.0)], "rimdark", 24)
        P.lathe([(h * 0.22, rim * 0.80), (h * 0.24, rim * 0.40)], "chrome", 24)  # brake disc
        f = h * 0.74
        if style == "cap":  # a steel wheel with a cover
            P.lathe([(h * 0.82, rim - 0.012), (f + 0.012, rim * 0.80), (f + 0.006, rim * 0.62), (f + 0.014, rim * 0.34), (f + 0.010, 0.0)], "rim", 30)
            for i in range(10):
                a = math.tau * i / 10
                P.box((f + 0.010, rim * 0.71 * math.cos(a), rim * 0.71 * math.sin(a)), (0.012, 0.045, 0.020), "seam", 0.004, Matrix.Rotation(a, 3, "X"))
        else:
            k = 5 if style == "alloy" else 6
            for i in range(k):
                a = math.tau * i / k
                for off in ((-0.13, 0.13) if style == "alloy" else (0.0,)):
                    p = Vector((f - 0.004, rim * 0.22 * math.cos(a), rim * 0.22 * math.sin(a)))
                    q = Vector((f + 0.004, (rim - 0.012) * math.cos(a + off), (rim - 0.012) * math.sin(a + off)))
                    d = (q - p)
                    rot = Matrix.Rotation(math.atan2(d.z, d.y), 3, "X")
                    P.box((p + q) / 2, (0.030, d.length, 0.026 if style == "alloy" else 0.062), "rim", 0.008, rot)
            P.lathe([(f - 0.02, rim * 0.30), (f + 0.008, rim * 0.27), (f + 0.014, rim * 0.15), (f + 0.014, 0.0)], "rim", 20)
            for i in range(5):
                a = math.tau * (i + 0.5) / 5
                P.tube((f + 0.004, rim * 0.21 * math.cos(a), rim * 0.21 * math.sin(a)), (f + 0.016, rim * 0.21 * math.cos(a), rim * 0.21 * math.sin(a)), 0.009, "rimdark", 6)
        out.append(P.object(name))
    return out


# ---------------------------------------------------------------- the six
def rows(*q):
    return list(q)


CARS = {
    "sedan": dict(
        len=4.72, wheel=0.315, wheels="wheel_a", axles=(1.40, -1.38), track=0.785, bow=(0.24, 0.12), lean=(0.16, 0.10), cowl=0.93,
        top=rows((-2.36, 0.98), (-2.30, 1.035), (-1.95, 1.065), (-1.80, 1.085), (-1.72, 1.115), (-1.10, 1.395), (-0.95, 1.425), (-0.35, 1.475), (0.10, 1.455), (0.30, 1.415), (1.06, 0.985), (1.14, 0.962), (1.55, 0.905), (2.05, 0.79), (2.30, 0.70), (2.36, 0.66)),
        belt=rows((-2.36, 0.90), (-2.0, 0.955), (-1.0, 0.955), (0.0, 0.925), (0.9, 0.885), (1.5, 0.82), (2.1, 0.715), (2.36, 0.62)),
        half=rows((-2.36, 0.82), (-2.0, 0.885), (-1.3, 0.912), (0.0, 0.918), (1.3, 0.908), (1.9, 0.885), (2.36, 0.83)),
        roof=rows((-2.36, 0.70), (-1.95, 0.74), (-1.75, 0.735), (-1.05, 0.575), (-0.3, 0.60), (0.25, 0.605), (1.02, 0.755), (1.2, 0.775), (2.0, 0.74), (2.36, 0.66)),
        sill=rows((-2.36, 0.30), (-1.9, 0.22), (1.9, 0.20), (2.36, 0.24)), crown=rows((-2.36, 0.03), (-1.8, 0.05), (-1.1, 0.06), (0.2, 0.055), (0.9, 0.07), (1.2, 0.045), (2.36, 0.04)),
        windows=[("front", [(0.62, 0.965), (-0.36, 0.985), (-0.36, 1.375), (0.10, 1.362)], [0.05, 0.02, 0.02, 0.06]), ("rear", [(-0.44, 0.987), (-1.06, 1.005), (-1.06, 1.325), (-0.80, 1.365), (-0.44, 1.377)], [0.02, 0.02, 0.03, 0.04, 0.02]),
                 ("quarter", [(-1.11, 1.007), (-1.48, 1.022), (-1.30, 1.200), (-1.11, 1.305)], [0.02, 0.05, 0.03, 0.02])],
        doors=[("front", [(0.93, 0.30), (-0.40, 0.29), (-0.40, 1.41), (0.14, 1.395), (0.76, 0.98), (0.95, 0.86)], [0.10, 0.03, 0.02, 0.08, 0.04, 0.08]), ("rear", [(-0.40, 0.29), (-0.98, 0.31), (-1.30, 0.80), (-1.30, 1.00), (-1.085, 1.34), (-0.82, 1.40), (-0.40, 1.41)], [0.03, 0.2, 0.15, 0.03, 0.05, 0.05, 0.02])],
        hood=[(-0.74, 1.10), (0.74, 1.10), (0.66, 2.06), (-0.66, 2.06)], trunk=[(-0.66, -1.83), (0.66, -1.83), (0.66, -2.31), (-0.66, -2.31)],
        shield=("top", [(-0.70, 1.02), (0.70, 1.02), (0.545, 0.28), (-0.545, 0.28)]), back=("top", [(-0.52, -1.10), (0.52, -1.10), (0.655, -1.71), (-0.655, -1.71)], 0.99),
        face=[("black", [(-0.50, 0.55), (0.50, 0.55), (0.56, 0.665), (-0.56, 0.665)], 0.03), ("chrome", [(-0.50, 0.600), (0.50, 0.600), (0.51, 0.618), (-0.51, 0.618)], 0.004), ("black", [(-0.60, 0.285), (0.60, 0.285), (0.52, 0.415), (-0.52, 0.415)], 0.03),
              ("2lens", [(0.585, 0.585), (0.83, 0.625), (0.83, 0.735), (0.60, 0.678)], 0.02), ("2head", [(0.625, 0.60), (0.715, 0.615), (0.715, 0.695), (0.625, 0.672)], 0.03), ("2amber", [(0.76, 0.632), (0.815, 0.642), (0.815, 0.70), (0.76, 0.688)], 0.01), ("2seam", [(0.64, 0.31), (0.77, 0.33), (0.75, 0.42), (0.63, 0.41)], 0.03)],
        tail=[("2tail", [(0.47, 0.785), (0.90, 0.775), (0.90, 0.91), (0.49, 0.905)], 0.025), ("2white", [(0.50, 0.80), (0.58, 0.80), (0.58, 0.835), (0.50, 0.835)], 0.005), ("seam", [(-0.90, 0.548), (0.90, 0.548), (0.90, 0.554), (-0.90, 0.554)], 0.001), ("black", [(-0.62, 0.27), (0.62, 0.27), (0.56, 0.36), (-0.56, 0.36)], 0.02)],
        cabin=(-1.62, 1.02), dash=0.80, seat=(0.37, -0.02, 0.50), rows=[(-0.92, True)], mirror=(0.60, 0.965), handles=[(-0.22, 0.80), (-1.10, 0.825)], wipe=(1.045, 0.99), plates=(0.485, 0.70), handlemat="paint",
    ),
    "compact": dict(
        len=4.02, wheel=0.300, wheels="wheel_c", axles=(1.26, -1.24), track=0.735, bow=(0.24, 0.10), lean=(0.22, 0.16), cowl=0.97, nose=0.17,
        top=rows((-2.01, 1.05), (-1.985, 1.16), (-1.90, 1.27), (-1.72, 1.435), (-1.55, 1.475), (-0.6, 1.525), (0.05, 1.505), (0.28, 1.460), (1.02, 1.035), (1.10, 1.01), (1.45, 0.94), (1.80, 0.82), (1.96, 0.73), (2.01, 0.69)),
        belt=rows((-2.01, 0.94), (-1.7, 0.985), (-0.8, 0.965), (0.2, 0.93), (0.95, 0.895), (1.4, 0.83), (1.8, 0.73), (2.01, 0.64)),
        half=rows((-2.01, 0.79), (-1.6, 0.845), (-1.0, 0.86), (0.2, 0.86), (1.2, 0.85), (1.7, 0.825), (2.01, 0.78)),
        roof=rows((-2.01, 0.66), (-1.75, 0.60), (-1.3, 0.585), (-0.3, 0.60), (0.25, 0.60), (1.0, 0.715), (1.2, 0.73), (1.7, 0.70), (2.01, 0.62)),
        sill=rows((-2.01, 0.31), (-1.6, 0.225), (1.6, 0.21), (2.01, 0.25)), crown=rows((-2.01, 0.05), (-1.4, 0.05), (0.2, 0.05), (0.9, 0.07), (1.2, 0.045), (2.01, 0.04)),
        windows=[("front", [(0.66, 0.965), (-0.28, 0.99), (-0.28, 1.425), (0.13, 1.41)], [0.05, 0.02, 0.02, 0.06]), ("rear", [(-0.36, 0.992), (-1.02, 1.012), (-1.02, 1.395), (-0.36, 1.427)], [0.02, 0.02, 0.03, 0.02]), ("quarter", [(-1.09, 1.03), (-1.46, 1.075), (-1.42, 1.24), (-1.09, 1.375)], [0.02, 0.05, 0.05, 0.02])],
        doors=[("front", [(0.86, 0.31), (-0.32, 0.30), (-0.32, 1.46), (0.16, 1.445), (0.78, 0.98), (0.88, 0.85)], [0.10, 0.03, 0.02, 0.08, 0.04, 0.08]), ("rear", [(-0.32, 0.30), (-0.86, 0.32), (-1.13, 0.80), (-1.055, 1.01), (-1.055, 1.43), (-0.32, 1.46)], [0.03, 0.2, 0.12, 0.03, 0.04, 0.02])],
        hood=[(-0.69, 1.07), (0.69, 1.07), (0.60, 1.73), (-0.60, 1.73)],
        shield=("top", [(-0.655, 0.985), (0.655, 0.985), (0.54, 0.26), (-0.54, 0.26)]), back=("front", [(-0.62, 1.075), (0.62, 1.075), (0.52, 1.405), (-0.52, 1.405)], 1.0),
        face=[("black", [(-0.42, 0.60), (0.42, 0.60), (0.46, 0.685), (-0.46, 0.685)], 0.03), ("black", [(-0.56, 0.30), (0.56, 0.30), (0.50, 0.47), (-0.50, 0.47)], 0.04), ("2lens", [(0.50, 0.60), (0.79, 0.67), (0.79, 0.83), (0.54, 0.735)], 0.04), ("2head", [(0.555, 0.635), (0.665, 0.66), (0.665, 0.755), (0.565, 0.725)], 0.04), ("2amber", [(0.70, 0.68), (0.765, 0.70), (0.765, 0.775), (0.70, 0.752)], 0.015)],
        tail=[("2tail", [(0.60, 0.80), (0.86, 0.80), (0.86, 1.05), (0.64, 1.05)], 0.04), ("2white", [(0.625, 0.815), (0.70, 0.815), (0.70, 0.86), (0.63, 0.86)], 0.008), ("seam", [(-0.585, 0.60), (0.585, 0.60), (0.585, 0.607), (-0.585, 0.607)], 0.001), ("black", [(-0.58, 0.28), (0.58, 0.28), (0.54, 0.40), (-0.54, 0.40)], 0.02)],
        cabin=(-1.45, 0.98), dash=0.78, seat=(0.35, 0.02, 0.53), rows=[(-0.82, True)], mirror=(0.62, 0.975), handles=[(-0.16, 0.82), (-0.90, 0.845)], wipe=(1.01, 1.03), plates=(0.535, 0.735), handlemat="black", mirrormat="black", aerial=(0.0, -1.2),
    ),
    "suv": dict(
        len=4.70, wheel=0.36, wheels="wheel_b", axles=(1.42, -1.34), track=0.80, bow=(0.22, 0.10), lean=(0.10, 0.12), cowl=1.07, clad=0.40, flare=0.055, gap=0.06, crease=0.016,
        top=rows((-2.35, 1.12), (-2.33, 1.24), (-2.26, 1.40), (-2.12, 1.60), (-1.98, 1.655), (-0.7, 1.725), (0.0, 1.715), (0.22, 1.665), (0.98, 1.16), (1.06, 1.135), (1.6, 1.075), (2.05, 0.98), (2.29, 0.87), (2.35, 0.82)),
        belt=rows((-2.35, 1.01), (-1.9, 1.08), (-0.8, 1.06), (0.2, 1.03), (0.9, 1.00), (1.5, 0.965), (2.1, 0.88), (2.35, 0.78)),
        half=rows((-2.35, 0.86), (-1.9, 0.915), (-1.2, 0.935), (0.1, 0.938), (1.3, 0.93), (1.9, 0.905), (2.35, 0.86)),
        roof=rows((-2.35, 0.72), (-2.1, 0.645), (-1.6, 0.645), (-0.4, 0.66), (0.2, 0.655), (0.95, 0.775), (1.15, 0.80), (2.0, 0.775), (2.35, 0.70)),
        sill=rows((-2.35, 0.38), (-1.9, 0.29), (1.9, 0.28), (2.35, 0.32)), crown=rows((-2.35, 0.05), (-1.8, 0.05), (0.2, 0.05), (0.85, 0.07), (1.2, 0.045), (2.35, 0.04)),
        windows=[("front", [(0.62, 1.095), (-0.36, 1.11), (-0.36, 1.605), (0.08, 1.595)], [0.05, 0.02, 0.02, 0.06]), ("rear", [(-0.44, 1.112), (-1.18, 1.125), (-1.18, 1.58), (-0.44, 1.607)], [0.02, 0.02, 0.03, 0.02]), ("quarter", [(-1.26, 1.13), (-1.93, 1.165), (-1.84, 1.52), (-1.26, 1.572)], [0.02, 0.07, 0.07, 0.02])],
        doors=[("front", [(0.90, 0.42), (-0.40, 0.41), (-0.40, 1.645), (0.12, 1.63), (0.74, 1.11), (0.92, 0.98)], [0.10, 0.03, 0.02, 0.08, 0.04, 0.08]), ("rear", [(-0.40, 0.41), (-0.94, 0.43), (-1.25, 0.86), (-1.215, 1.12), (-1.215, 1.615), (-0.40, 1.645)], [0.03, 0.2, 0.15, 0.03, 0.04, 0.02])],
        hood=[(-0.77, 1.02), (0.77, 1.02), (0.70, 2.10), (-0.70, 2.10)],
        shield=("top", [(-0.71, 0.935), (0.71, 0.935), (0.595, 0.20), (-0.595, 0.20)]), back=("front", [(-0.68, 1.17), (0.68, 1.17), (0.565, 1.57), (-0.565, 1.57)], 1.1),
        face=[("black", [(-0.44, 0.63), (0.44, 0.63), (0.50, 0.86), (-0.50, 0.86)], 0.05), ("chrome", [(-0.45, 0.735), (0.45, 0.735), (0.46, 0.758), (-0.46, 0.758)], 0.004), ("2lens", [(0.555, 0.735), (0.86, 0.765), (0.86, 0.885), (0.575, 0.865)], 0.03), ("2head", [(0.60, 0.752), (0.71, 0.765), (0.71, 0.858), (0.61, 0.85)], 0.035), ("2amber", [(0.75, 0.775), (0.83, 0.785), (0.83, 0.86), (0.75, 0.852)], 0.015), ("2white", [(0.60, 0.50), (0.70, 0.50), (0.70, 0.57), (0.60, 0.57)], 0.034)],
        tail=[("2tail", [(0.665, 0.86), (0.93, 0.86), (0.93, 1.16), (0.71, 1.16)], 0.035), ("2white", [(0.69, 0.875), (0.77, 0.875), (0.77, 0.925), (0.69, 0.925)], 0.008), ("seam", [(-0.66, 0.655), (0.66, 0.655), (0.66, 0.662), (-0.66, 0.662)], 0.001)],
        cabin=(-1.98, 0.95), dash=0.74, seat=(0.38, -0.04, 0.68), rows=[(-1.00, True)], mirror=(0.60, 1.10), handles=[(-0.22, 0.93), (-1.03, 0.95)], wipe=(0.96, 1.16), plates=(0.56, 0.78), rails=(-1.95, 0.0, 0.60), mirrormat="paint", handlemat="paint",
    ),
    "pickup": dict(
        len=5.62, wheel=0.36, wheels="wheel_b", axles=(1.80, -1.62), track=0.82, bow=(0.15, 0.03), lean=(0.04, 0.02), cowl=1.14, gap=0.075, flare=0.0, nose=0.12, tailr=0.05, crease=0.010, bulge=0.012,
        top=rows((-2.81, 1.115), (-2.76, 1.15), (-1.45, 1.16), (-1.12, 1.17), (-1.08, 1.20), (-0.94, 1.70), (-0.86, 1.765), (-0.3, 1.80), (0.30, 1.785), (0.48, 1.74), (1.14, 1.24), (1.22, 1.205), (1.8, 1.165), (2.45, 1.095), (2.74, 1.01), (2.81, 0.97)),
        belt=rows((-2.81, 1.07), (-1.3, 1.10), (-0.2, 1.10), (0.8, 1.08), (1.6, 1.055), (2.4, 1.00), (2.81, 0.90)),
        half=rows((-2.81, 0.93), (-2.2, 0.95), (-1.0, 0.955), (0.6, 0.96), (1.8, 0.955), (2.4, 0.94), (2.81, 0.90)),
        roof=rows((-2.81, 0.86), (-1.3, 0.865), (-1.08, 0.85), (-0.88, 0.665), (-0.2, 0.68), (0.46, 0.675), (1.10, 0.82), (1.3, 0.84), (2.3, 0.82), (2.81, 0.76)),
        sill=rows((-2.81, 0.50), (-2.2, 0.42), (-1.0, 0.38), (2.0, 0.38), (2.81, 0.42)), crown=rows((-2.81, 0.012), (-1.2, 0.015), (-0.9, 0.045), (0.4, 0.05), (1.05, 0.065), (1.3, 0.05), (2.81, 0.04)),
        windows=[("front", [(0.86, 1.155), (-0.24, 1.165), (-0.24, 1.67), (0.34, 1.665)], [0.05, 0.02, 0.02, 0.06]), ("rear", [(-0.33, 1.166), (-0.86, 1.17), (-0.80, 1.645), (-0.33, 1.668)], [0.02, 0.04, 0.05, 0.02])],
        doors=[("front", [(1.14, 0.47), (-0.285, 0.47), (-0.285, 1.715), (0.38, 1.705), (0.98, 1.17), (1.16, 1.06)], [0.10, 0.03, 0.02, 0.08, 0.04, 0.08]), ("rear", [(-0.285, 0.47), (-0.93, 0.47), (-0.93, 1.17), (-0.84, 1.69), (-0.285, 1.715)], [0.03, 0.05, 0.02, 0.05, 0.02]), ("box", [(-1.075, 0.40), (-1.060, 0.40), (-1.060, 1.19), (-1.075, 1.19)], 0.002)],
        hood=[(-0.80, 1.20), (0.80, 1.20), (0.77, 2.58), (-0.77, 2.58)],
        shield=("top", [(-0.755, 1.095), (0.755, 1.095), (0.61, 0.46), (-0.61, 0.46)]), back=("front", [(-0.66, 1.235), (0.66, 1.235), (0.575, 1.66), (-0.575, 1.66)], 1.2),
        face=[("black", [(-0.56, 0.70), (0.56, 0.70), (0.56, 0.96), (-0.56, 0.96)], 0.05), ("chrome", [(-0.555, 0.80), (0.555, 0.80), (0.555, 0.835), (-0.555, 0.835)], 0.004), ("chrome", [(-0.555, 0.905), (0.555, 0.905), (0.555, 0.92), (-0.555, 0.92)], 0.004), ("2lens", [(0.60, 0.74), (0.90, 0.74), (0.90, 0.955), (0.60, 0.955)], 0.025), ("2head", [(0.625, 0.785), (0.775, 0.785), (0.775, 0.93), (0.625, 0.93)], 0.03), ("2amber", [(0.80, 0.77), (0.875, 0.77), (0.875, 0.93), (0.80, 0.93)], 0.015)],
        tail=[("2tail", [(0.76, 0.76), (0.95, 0.76), (0.95, 1.06), (0.76, 1.06)], 0.02), ("2white", [(0.775, 0.775), (0.94, 0.775), (0.94, 0.835), (0.775, 0.835)], 0.006), ("seam", [(-0.735, 0.66), (-0.728, 0.66), (-0.728, 1.10), (-0.735, 1.10)], 0.001), ("seam", [(0.728, 0.66), (0.735, 0.66), (0.735, 1.10), (0.728, 1.10)], 0.001), ("black", [(-0.14, 0.945), (0.14, 0.945), (0.14, 1.02), (-0.14, 1.02)], 0.02)],
        bed=(-2.735, -1.13, 0.80), cabin=(-1.00, 1.12), dash=0.92, seat=(0.40, 0.16, 0.76), rows=[(-0.62, True)], mirror=(0.80, 1.17), handles=[(-0.14, 1.00)], wipe=(1.125, 1.24), plates=(0.56, 0.60), mirrormat="black", handlemat="black", bench=True, bumper=[(1, 0.56, 0.20, "chrome"), (-1, 0.57, 0.17, "chrome")], strip=(0.95, -0.85, 0.80),
    ),
    "van": dict(
        len=5.20, wheel=0.330, wheels="wheel_c", axles=(1.72, -1.42), track=0.80, bow=(0.24, 0.07), lean=(0.20, 0.05), cowl=1.10, nose=0.18, gap=0.06, crease=0.008,
        top=rows((-2.60, 1.30), (-2.59, 1.50), (-2.55, 1.74), (-2.47, 1.87), (-2.30, 1.915), (-0.8, 1.965), (0.55, 1.945), (0.82, 1.885), (1.78, 1.20), (1.86, 1.165), (2.15, 1.07), (2.45, 0.93), (2.57, 0.83), (2.60, 0.79)),
        belt=rows((-2.60, 1.07), (-2.2, 1.12), (-0.5, 1.10), (0.6, 1.07), (1.5, 1.03), (2.0, 0.96), (2.4, 0.84), (2.60, 0.74)),
        half=rows((-2.60, 0.92), (-2.1, 0.955), (-0.6, 0.965), (0.8, 0.965), (1.7, 0.95), (2.2, 0.92), (2.60, 0.86)),
        roof=rows((-2.60, 0.80), (-2.3, 0.765), (-0.6, 0.78), (0.7, 0.765), (1.7, 0.80), (1.9, 0.82), (2.3, 0.79), (2.60, 0.68)),
        sill=rows((-2.60, 0.38), (-2.1, 0.27), (2.1, 0.25), (2.60, 0.29)), crown=rows((-2.60, 0.04), (-1.8, 0.045), (0.7, 0.05), (1.5, 0.09), (1.9, 0.05), (2.60, 0.04)),
        windows=[("front", [(1.34, 1.13), (0.40, 1.155), (0.40, 1.775), (0.70, 1.76)], [0.06, 0.02, 0.02, 0.07]), ("middle", [(0.30, 1.157), (-0.92, 1.175), (-0.92, 1.785), (0.30, 1.778)], 0.05), ("rear", [(-1.03, 1.177), (-2.28, 1.195), (-2.24, 1.755), (-1.03, 1.783)], 0.06)],
        doors=[("front", [(1.33, 0.36), (0.35, 0.34), (0.35, 1.82), (0.76, 1.80), (1.42, 1.14), (1.40, 0.90)], [0.20, 0.03, 0.02, 0.10, 0.04, 0.08]), ("slide", [(0.35, 0.34), (-0.97, 0.34), (-0.97, 1.83), (0.35, 1.82)], [0.03, 0.08, 0.05, 0.02]), ("track", [(-1.02, 1.095), (-2.25, 1.105), (-2.25, 1.120), (-1.02, 1.110)], 0.003)],
        hood=[(-0.78, 1.82), (0.78, 1.82), (0.64, 2.34), (-0.64, 2.34)],
        shield=("top", [(-0.745, 1.72), (0.745, 1.72), (0.70, 0.80), (-0.70, 0.80)]), back=("front", [(-0.75, 1.23), (0.75, 1.23), (0.685, 1.77), (-0.685, 1.77)], 1.05),
        face=[("black", [(-0.46, 0.60), (0.46, 0.60), (0.50, 0.745), (-0.50, 0.745)], 0.04), ("black", [(-0.62, 0.33), (0.62, 0.33), (0.56, 0.48), (-0.56, 0.48)], 0.04), ("2lens", [(0.55, 0.62), (0.88, 0.71), (0.88, 0.90), (0.60, 0.785)], 0.04), ("2head", [(0.60, 0.665), (0.72, 0.70), (0.72, 0.80), (0.62, 0.765)], 0.045), ("2amber", [(0.77, 0.72), (0.85, 0.745), (0.85, 0.84), (0.77, 0.81)], 0.02)],
        tail=[("2tail", [(0.80, 0.84), (0.97, 0.84), (0.97, 1.36), (0.83, 1.36)], 0.03), ("2white", [(0.81, 0.86), (0.90, 0.86), (0.90, 0.93), (0.81, 0.93)], 0.008), ("seam", [(-0.78, 0.60), (0.78, 0.60), (0.78, 0.607), (-0.78, 0.607)], 0.001)],
        cabin=(-2.32, 1.66), dash=1.42, seat=(0.42, 0.62, 0.74), rows=[(-0.42, True), (-1.45, True)], mirror=(1.30, 1.15), handles=[(0.52, 0.97), (0.20, 0.97)], wipe=(1.735, 1.21), plates=(0.535, 0.80), mirrormat="black", handlemat="black",
    ),
    "old": dict(
        len=4.86, wheel=0.315, wheels="wheel_c", axles=(1.46, -1.34), track=0.765, bow=(0.05, 0.03), lean=(0.05, 0.03), cowl=0.93, nose=0.06, tailr=0.05, crease=0.014, bulge=0.012, gap=0.06,
        top=rows((-2.43, 0.96), (-2.39, 0.985), (-1.80, 1.00), (-1.62, 1.02), (-1.56, 1.05), (-1.10, 1.375), (-1.0, 1.405), (-0.4, 1.435), (0.10, 1.42), (0.24, 1.385), (0.86, 0.985), (0.94, 0.955), (1.5, 0.925), (2.2, 0.865), (2.40, 0.825), (2.43, 0.80)),
        belt=rows((-2.43, 0.93), (-1.5, 0.945), (0.0, 0.93), (0.9, 0.905), (1.6, 0.87), (2.43, 0.77)),
        half=rows((-2.43, 0.87), (-1.8, 0.885), (0.0, 0.89), (1.6, 0.885), (2.43, 0.86)),
        roof=rows((-2.43, 0.80), (-1.7, 0.79), (-1.5, 0.77), (-1.0, 0.60), (-0.3, 0.625), (0.2, 0.62), (0.82, 0.76), (1.0, 0.78), (2.2, 0.77), (2.43, 0.74)),
        sill=rows((-2.43, 0.38), (-1.9, 0.26), (1.9, 0.25), (2.43, 0.34)), crown=rows((-2.43, 0.02), (-1.5, 0.03), (-1.0, 0.04), (0.2, 0.045), (0.8, 0.05), (1.0, 0.035), (2.43, 0.03)),
        windows=[("front", [(0.50, 0.965), (-0.38, 0.975), (-0.38, 1.335), (0.06, 1.33)], [0.03, 0.02, 0.02, 0.04]), ("rear", [(-0.46, 0.976), (-1.18, 0.985), (-1.04, 1.30), (-0.46, 1.336)], [0.02, 0.03, 0.04, 0.02])],
        doors=[("front", [(0.86, 0.33), (-0.42, 0.33), (-0.42, 1.375), (0.09, 1.365), (0.66, 0.965), (0.86, 0.86)], [0.04, 0.02, 0.02, 0.05, 0.03, 0.04]), ("rear", [(-0.42, 0.33), (-0.94, 0.33), (-1.22, 0.78), (-1.22, 0.98), (-1.08, 1.335), (-0.42, 1.375)], [0.02, 0.1, 0.1, 0.03, 0.05, 0.02])],
        hood=[(-0.745, 0.93), (0.745, 0.93), (0.73, 2.36), (-0.73, 2.36)], trunk=[(-0.72, -1.64), (0.72, -1.64), (0.72, -2.385), (-0.72, -2.385)],
        shield=("top", [(-0.695, 0.835), (0.695, 0.835), (0.56, 0.215), (-0.56, 0.215)]), back=("top", [(-0.555, -1.10), (0.555, -1.10), (0.675, -1.545), (-0.675, -1.545)], 0.95),
        face=[("black", [(-0.52, 0.60), (0.52, 0.60), (0.52, 0.76), (-0.52, 0.76)], 0.012), ("chrome", [(-0.51, 0.655), (0.51, 0.655), (0.51, 0.664), (-0.51, 0.664)], 0.002), ("chrome", [(-0.51, 0.70), (0.51, 0.70), (0.51, 0.709), (-0.51, 0.709)], 0.002), ("2lens", [(0.545, 0.60), (0.775, 0.60), (0.775, 0.76), (0.545, 0.76)], 0.012), ("2head", [(0.56, 0.615), (0.76, 0.615), (0.76, 0.745), (0.56, 0.745)], 0.02), ("2amber", [(0.785, 0.605), (0.865, 0.605), (0.865, 0.755), (0.785, 0.755)], 0.012)],
        tail=[("2tail", [(0.50, 0.70), (0.87, 0.70), (0.87, 0.875), (0.50, 0.875)], 0.012), ("2white", [(0.51, 0.71), (0.60, 0.71), (0.60, 0.785), (0.51, 0.785)], 0.004), ("2amber", [(0.51, 0.80), (0.60, 0.80), (0.60, 0.865), (0.51, 0.865)], 0.004)],
        cabin=(-1.45, 0.80), dash=0.62, seat=(0.36, -0.16, 0.46), rows=[(-0.98, True)], mirror=(0.46, 0.97), handles=[(-0.24, 0.80), (-1.03, 0.81)], wipe=(0.85, 0.99), plates=(0.42, 0.78), mirrormat="black", handlemat="chrome", strip=(1.0, -0.95, 0.62), bumper=[(1, 0.47, 0.15, "black"), (-1, 0.49, 0.15, "black")], aerial=(0.70, 1.10),
    ),
}

def main():
    obs, info = [], {}
    for name, s in CARS.items():
        if ONLY and name not in ONLY:
            continue
        c = Car(name, s)
        c.build()
        o = c.done()
        obs += o
        half = curve(s["half"])
        sx, sy, sz = s["seat"]
        ry = s["rows"][0][0] if s.get("rows") else sy
        win = s["windows"][0][1]
        info[name] = dict(
            len=s["len"], wide=round(2 * max(half(y) for y in np.linspace(-2, 2, 40)), 3), high=max(z for _, z in s["top"]), axles=s["axles"], track=s["track"], wheel=s["wheel"], wheels=s["wheels"],
            seats=[[-sx, sy, sz], [sx, sy, sz], [-sx + 0.02, ry, sz + 0.02], [sx - 0.02, ry, sz + 0.02]], window=[round(sum(p[0] for p in win) / len(win), 3), round(min(p[1] for p in win), 3)], drop=round(max(p[1] for p in win) - min(p[1] for p in win), 3),
        )
        for q in o:
            q.data.calc_loop_triangles()
            print("CAR", q.name, len(q.data.loop_triangles), "triangles", flush=True)
    obs += wheels()
    if ONLY:
        return
    json.dump(info, open(f"{WALK}/data/cars.json", "w"), indent=1)
    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.data.objects:
        o.select_set(o in obs)
    bpy.ops.export_scene.gltf(filepath=f"{WALK}/models/cars.glb", export_format="GLB", use_selection=True, export_yup=True, export_apply=True, export_vertex_color="ACTIVE", export_texcoords=False, export_animations=False, export_materials="EXPORT")


main()
