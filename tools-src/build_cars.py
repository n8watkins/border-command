"""The vehicles at the checkpoint.
The bodies and wheels are from "Generic passenger car pack" by Comrade1280 (CC BY 4.0, see the README). They are changed here:
turned to face ahead, their paint made free to choose, the driver's door cut out so that it opens, the blind inside replaced
by a floor, seats, a dashboard and a wheel, plates and a load added, and simpler versions made for a distance.
Run: blender -b --factory-startup -P build_cars.py -- <walk dir> <assets-src dir> [name filter]
Reads assets-src/cars/passenger.glb and the sky scan. Needs ffmpeg for the plates. Writes models/cars.glb, tex/car_*.png and data/cars.json.

Here x is to the right, y ahead, z up, in meters. Every object is one of:
  <kind>_body    seen from near, without the driver's door and without glass
  <kind>_door    the driver's door, which turns around "hinge" in cars.json
  <kind>_glass   the other panes, and <kind>_pane the driver's
  <kind>_mid     all of it in one, windows closed and dark
  <kind>_far     the same with very few faces
"""
import bmesh, bpy, json, math, os, random, subprocess, sys
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

PARTS = ["body", "lamp", "wheel", "plain", "plate", "dark", "glass", "spare"]  # material names, read by walk/traffic.gd

# Colors of what is not in the pack's pictures.
C = {"cloth": (0.115, 0.108, 0.10), "cloth2": (0.070, 0.066, 0.062), "dash": (0.040, 0.040, 0.041), "floor": (0.030, 0.029, 0.028), "black": (0.014, 0.014, 0.015),
	"liner": (0.13, 0.125, 0.115), "steel": (0.20, 0.205, 0.21), "tarp": (0.035, 0.10, 0.20), "tarp2": (0.22, 0.19, 0.13), "rope": (0.42, 0.34, 0.20),
	"cooler": (0.55, 0.56, 0.55), "lid": (0.05, 0.13, 0.32), "can": (0.30, 0.030, 0.020), "wood": (0.26, 0.16, 0.085), "case": (0.12, 0.055, 0.03), "case2": (0.055, 0.065, 0.075), "box": (0.30, 0.205, 0.115)}

# Read off the pack: the seam of the driver's door from the side as (y, z), the window sill, the seats.
KINDS = {
	"sedan": {"of": "sedan", "name": "Sedan", "sill": 1.02, "roof": 1.42, "seat": (0.37, 0.05, 0.50), "rows": [-0.86], "floor": 0.30, "wide": 0.80, "dash": 0.62, "back": -1.12, "front": 1.06, "plates": (0.40, 0.735), "tone": (1.0, 0.98, 0.94),
		"door": [(0.948, 0.309), (0.956, 0.80), (0.955, 0.98), (0.81, 1.015), (0.143, 1.433), (-0.38, 1.447), (-0.245, 1.0), (-0.236, 0.309)]},
	"compact": {"of": "hatchback", "name": "Hatchback", "sill": 1.035, "roof": 1.405, "seat": (0.36, -0.10, 0.50), "rows": [-0.94], "floor": 0.32, "wide": 0.76, "dash": 0.48, "back": -1.24, "front": 0.94, "plates": (0.42, 0.47), "tone": (0.72, 0.76, 0.82),
		"door": [(0.837, 0.329), (0.874, 0.754), (0.823, 1.02), (0.597, 1.15), (0.115, 1.42), (-0.386, 1.433), (-0.324, 1.05), (-0.28, 0.64), (-0.273, 0.329)]},
	"suv": {"of": "suv", "name": "SUV", "sill": 1.30, "roof": 1.83, "seat": (0.42, 0.10, 0.80), "rows": [-0.86], "floor": 0.44, "wide": 0.84, "dash": 0.72, "back": -1.18, "front": 1.14, "plates": (0.60, 1.02), "tone": (0.9, 0.88, 0.84),
		"door": [(1.027, 0.445), (1.084, 0.94), (1.05, 1.28), (1.007, 1.38), (0.50, 1.80), (0.40, 1.83), (-0.168, 1.85), (-0.188, 1.45), (-0.188, 0.45)]},
	"pickup": {"of": "pickup", "name": "Pickup", "sill": 1.29, "roof": 1.83, "seat": (0.42, 0.46, 0.80), "rows": [-0.24], "floor": 0.44, "wide": 0.84, "dash": 1.04, "back": -0.60, "front": 1.42, "plates": (0.60, 0.64), "tone": (1.15, 1.0, 0.8), "load": "bed",
		"door": [(1.31, 0.448), (1.37, 0.946), (1.347, 1.207), (1.29, 1.405), (0.724, 1.81), (0.064, 1.853), (0.064, 1.0), (0.07, 0.448)]},
	"van": {"of": "minivan", "name": "minivan", "sill": 1.27, "roof": 1.81, "seat": (0.42, 0.60, 0.78), "rows": [-0.56, -1.50], "floor": 0.40, "wide": 0.82, "dash": 1.20, "back": -1.96, "front": 1.60, "plates": (0.42, 0.74), "tone": (0.95, 0.95, 0.95),
		"door": [(1.214, 0.306), (1.24, 0.47), (1.327, 0.654), (1.327, 1.0), (1.305, 1.235), (1.242, 1.524), (0.625, 1.836), (0.228, 1.867), (0.242, 1.43), (0.242, 0.306)]},
	"old": {"of": "wagon", "name": "Wagon", "sill": 1.02, "roof": 1.43, "seat": (0.37, 0.0, 0.50), "rows": [-0.92], "floor": 0.30, "wide": 0.80, "dash": 0.57, "back": -1.18, "front": 1.02, "plates": (0.40, 0.62), "tone": (1.25, 1.02, 0.78), "load": "roof",
		"door": [(0.90, 0.309), (0.917, 0.742), (0.908, 0.997), (0.767, 1.025), (0.058, 1.436), (-0.446, 1.45), (-0.30, 1.01), (-0.287, 0.309)]},
}


# ---------------------------------------------------------------- faces: a list of [corners, part, color], a corner is (place, normal, uv)
def split(f, a, b, axis):
	"""Cut a face by the plane that stands on the line a-b, seen from the side (axis 0) or from above (axis 2). Gives the two halves."""
	i, j = (1, 2) if axis == 0 else (0, 1)
	n = (b[1] - a[1], a[0] - b[0])
	k = math.hypot(*n) or 1.0
	d = [((c[0][i] - a[0]) * n[0] + (c[0][j] - a[1]) * n[1]) / k for c in f[0]]
	if min(d) > -1e-5 or max(d) < 1e-5:
		return [f]
	one, two = [], []
	for q in range(len(d)):
		c, e, u, v = f[0][q], f[0][(q + 1) % len(d)], d[q], d[(q + 1) % len(d)]
		(one if u >= 0 else two).append(c)
		if (u >= 0) != (v >= 0):
			t = u / (u - v)
			m = (c[0].lerp(e[0], t), c[1].lerp(e[1], t).normalized(), tuple(c[2][z] + (e[2][z] - c[2][z]) * t for z in (0, 1)))
			one.append(m)
			two.append(m)
	return [[q, f[1], f[2]] for q in (one, two) if len(q) > 2]


def middle(f):
	return sum((c[0] for c in f[0]), Vector()) / len(f[0])


def flat(f):
	n = Vector()
	p = [c[0] for c in f[0]]
	for i in range(1, len(p) - 1):
		n += (p[i] - p[0]).cross(p[i + 1] - p[0])
	return n.normalized() if n.length > 1e-12 else Vector((0, 0, 1))


def within(poly, y, z):
	hit = False
	for i in range(len(poly)):
		(a, b), (c, d) = poly[i], poly[i - 1]
		if (b > z) != (d > z) and y < (c - a) * (z - b) / (d - b) + a:
			hit = not hit
	return hit


def carve(faces, poly, where):
	"""Split faces along an outline seen from the side: (inside, outside)."""
	inn, out = [], []
	lo = [min(p[k] for p in poly) for k in (0, 1)]
	hi = [max(p[k] for p in poly) for k in (0, 1)]
	for f in faces:
		if not where(f) or max(c[0].y for c in f[0]) < lo[0] or min(c[0].y for c in f[0]) > hi[0] or max(c[0].z for c in f[0]) < lo[1] or min(c[0].z for c in f[0]) > hi[1]:
			out.append(f)
			continue
		bits = [f]
		for i in range(len(poly)):
			a, b = poly[i - 1], poly[i]
			more = []
			for g in bits:
				ys, zs = [c[0].y for c in g[0]], [c[0].z for c in g[0]]
				near = max(ys) > min(a[0], b[0]) - 0.01 and min(ys) < max(a[0], b[0]) + 0.01 and max(zs) > min(a[1], b[1]) - 0.01 and min(zs) < max(a[1], b[1]) + 0.01
				more += split(g, a, b, 0) if near else [g]
			bits = more
		for g in bits:
			m = middle(g)
			(inn if within(poly, m.y, m.z) else out).append(g)
	return inn, out


class Bits:
	"""Simple solids in one color."""

	def __init__(self):
		self.faces = []

	def put(self, t, M, part, col, uv=None):
		nm = M.to_3x3()
		t.normal_update()
		for f in t.faces:
			cs = []
			for l in f.loops:
				n = l.vert.normal if l.vert.normal.dot(f.normal) > 0.75 else f.normal
				cs.append((M @ l.vert.co, (nm @ n).normalized(), (0.0, 0.0)))
			self.faces.append([cs, part, C.get(col, (1, 1, 1))])
		t.free()

	def box(self, c, size, col, bevel=0.0, rot=None, seg=1, part="plain"):
		t = bmesh.new()
		bmesh.ops.create_cube(t, size=1)
		bmesh.ops.scale(t, vec=size, verts=t.verts)
		if bevel:
			bmesh.ops.bevel(t, geom=t.edges[:], offset=min(bevel, min(size) * 0.45), segments=seg, affect="EDGES", profile=0.5)
		self.put(t, Matrix.Translation(c) @ (rot.to_4x4() if rot else Matrix()), part, col)

	def tube(self, a, b, r, col, n=8, caps=True):
		a, b = Vector(a), Vector(b)
		if (b - a).length < 1e-6:
			return
		t = bmesh.new()
		bmesh.ops.create_cone(t, cap_ends=caps, segments=n, radius1=r, radius2=r, depth=(b - a).length)
		self.put(t, Matrix.Translation((a + b) / 2) @ Vector((0, 0, 1)).rotation_difference((b - a).normalized()).to_matrix().to_4x4(), "plain", col)

	def quad(self, pts, col, part="plain", uvs=None, both=False):
		pts = [Vector(p) for p in pts]
		n = flat([[(p,) for p in pts]])
		self.faces.append([[(p, n, uvs[i] if uvs else (0.0, 0.0)) for i, p in enumerate(pts)], part, C.get(col, (1, 1, 1))])
		if both:
			self.quad(pts[::-1], col, part, uvs[::-1] if uvs else None)

	def bundle(self, c, size, col, seed, lumps=0.05):
		"""Something soft tied under a cloth."""
		rnd = random.Random(seed)
		t = bmesh.new()
		bmesh.ops.create_cube(t, size=1)
		bmesh.ops.subdivide_edges(t, edges=t.edges[:], cuts=5, use_grid_fill=True)
		ph = [rnd.uniform(0, 6) for _ in range(6)]
		for v in t.verts:
			q = v.co * 2
			k = 1 - 0.16 * (q.x ** 4 * q.y ** 4 + q.y ** 4 * max(q.z, 0) ** 4 + q.x ** 4 * max(q.z, 0) ** 4)
			w = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2]))
			if q.z > -0.9:
				w += Vector((math.sin(9 * w.y + ph[0]) * 0.4, math.sin(8 * w.x + ph[1]) * 0.4, math.sin(6.5 * w.x + ph[2]) * math.cos(5.5 * w.y + ph[3]) + 0.5 * math.sin(14 * w.y + ph[4]))) * lumps
			v.co = w
		self.put(t, Matrix.Translation(c), "plain", col)


# ---------------------------------------------------------------- the pack
def load(path):
	bpy.ops.import_scene.gltf(filepath=path)
	return [o for o in bpy.context.scene.objects if o.type == "MESH"]


TURN = Matrix(((-0.001, 0, 0, 0), (0, 0, -0.001, 0), (0, -0.001, 0, 0), (0, 0, 0, 1)))


def read(o, M, part):
	"""The faces of an object of the pack, where M puts them."""
	me = o.data
	uv = me.uv_layers[0].data if me.uv_layers else None
	nm = M.to_3x3().inverted().transposed()
	turned = M.to_3x3().determinant() < 0
	out = []
	for p in me.polygons:
		cs = [(M @ me.vertices[me.loops[i].vertex_index].co, (nm @ Vector(me.corner_normals[i].vector)).normalized(), tuple(uv[i].uv) if uv else (0.0, 0.0)) for i in p.loop_indices]
		f = [cs[::-1] if turned else cs, part, (1, 1, 1)]
		if part == "glass" or (cs[1][0] - cs[0][0]).cross(cs[2][0] - cs[0][0]).length > 1e-9:
			out.append(f)
	return out


def pieces(faces):
	"""Sort faces into what hangs together."""
	up = {}

	def root(a):
		while up.setdefault(a, a) != a:
			up[a] = up[up[a]]
			a = up[a]
		return a
	key = lambda c: tuple(round(q, 4) for q in c[0])
	for f in faces:
		r = root(key(f[0][0]))
		for c in f[0][1:]:
			up[root(key(c))] = r
	out = {}
	for f in faces:
		out.setdefault(root(key(f[0][0])), []).append(f)
	return list(out.values())


def picture(o, socket):
	n = o.data.materials[0].node_tree
	for l in n.links:
		if l.to_socket.name == socket:
			k = l.from_node
			while k.type != "TEX_IMAGE":
				k = next(i for i in k.inputs if i.links).links[0].from_node
			im = k.image
			return np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)


lin = lambda a: np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
srgb = lambda a: np.where(a <= 0.0031308, a * 12.92, 1.055 * np.maximum(a, 0) ** (1 / 2.4) - 0.055)


def lens(faces, im):
	"""Give every lamp its middle: red and green of a corner say how far it is from it, blue how large the lamp is. The bulb is painted there."""
	def tint(f):
		u = sum(c[2][0] for c in f[0]) / len(f[0]) % 1
		v = sum(c[2][1] for c in f[0]) / len(f[0]) % 1
		return im[int(v * im.shape[0]) % im.shape[0], int(u * im.shape[1]) % im.shape[1], :3]
	for p in pieces(faces):
		ahead = middle(p[0]).y > 0
		def main(f):
			t = tint(f)
			return t[2] > 0.5 * t[0] and t.max() > 0.12 if ahead else t[1] < 0.45 * t[0] and t[0] > 0.1
		core = [f for f in p if main(f)] or p
		q = [c[0] for f in core for c in f[0]]
		lo, hi = [min(v[i] for v in q) for i in range(3)], [max(v[i] for v in q) for i in range(3)]
		cx, cz = (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2
		big = min(hi[0] - lo[0], hi[2] - lo[2]) / 2
		for f in p:
			f[2] = [(min(1, max(0, (c[0].x - cx) / 0.6 + 0.5)), min(1, max(0, (c[0].z - cz) / 0.6 + 0.5)), min(1, big / 0.2)) for c in f[0]]


def small(a, n):
	k = a.shape[0] // n
	return a.reshape(n, k, n, k, -1).mean((1, 3))


def save(a, path):
	im = bpy.data.images.new("out", a.shape[1], a.shape[0], alpha=True)
	im.alpha_mode = "CHANNEL_PACKED"
	im.pixels = np.clip(a, 0, 1).astype(np.float32).ravel()
	im.filepath_raw = path
	im.file_format = "PNG"
	im.save()


def paint_map(o):
	"""The pack's color picture made neutral. Alpha says what it is: 1 paint (the color is only how shaded it is), below 0.5 how much it shines."""
	a, m = picture(o, "Base Color"), picture(o, "Metallic") if picture(o, "Metallic") is not None else picture(o, "Roughness")
	rough, metal = m[:, :, 1], m[:, :, 2]
	paint = (np.abs(rough - 0.10) < 0.045) & (metal < 0.05)
	top = lin(a[:, :, :3]).max(2)
	k = np.clip(top / np.percentile(top[paint], 96), 0, 1) ** 0.62
	out = np.zeros_like(a)
	out[:, :, :3] = np.where(paint[:, :, None], srgb(k)[:, :, None], a[:, :, :3])
	out[:, :, 3] = np.where(paint, 1.0, np.where((metal > 0.9) & (rough < 0.2), 0.42, np.clip(0.30 * (1 - rough), 0, 0.42)))
	return out


# ---------------------------------------------------------------- out
def make(name, faces, normals=True):
	me = bpy.data.meshes.new(name)
	vs, fs, ns, uvs, cols, ps, seen, done = [], [], [], [], [], [], {}, set()
	for cs, part, col in faces:
		n0 = flat([cs])
		ids = []
		for p, n, uv in cs:
			k = tuple(round(q, 5) for q in p)
			if k not in seen:
				seen[k] = len(vs)
				vs.append(p)
			if seen[k] not in ids:
				ids.append(seen[k])
		if len(ids) < 3 or len(set(ids)) < len(cs):
			if len(ids) < 3 or len(ids) != len(cs):
				# two corners of a sliver fell together
				keep, got = [], set()
				col = col[0] if isinstance(col, list) else col
				for c in cs:
					k = tuple(round(q, 5) for q in c[0])
					if k not in got:
						got.add(k)
						keep.append(c)
				if len(keep) < 3:
					continue
				cs = keep
		if frozenset(ids) in done:  # the back of a face that is seen from both sides
			ids = list(range(len(vs), len(vs) + len(cs)))
			vs += [c[0] for c in cs]
		done.add(frozenset(ids))
		fs.append(ids)
		for i, (p, n, uv) in enumerate(cs):
			ns.append(n if n.dot(n0) > 0.0 else n0)
			uvs.append(uv)
			cols.append((*(col[i] if isinstance(col, list) else col), 1.0))
		ps.append(part)
	me.from_pydata(vs, [], fs)
	used = sorted(set(ps), key=PARTS.index)
	for p in used:
		me.materials.append(bpy.data.materials.get(p) or new_material(p))
	me.polygons.foreach_set("material_index", [used.index(p) for p in ps])
	u = me.uv_layers.new(name="UVMap")
	u.data.foreach_set("uv", [q for t in uvs for q in t])
	c = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
	c.data.foreach_set("color", [q for t in cols for q in t])
	me.shade_smooth()
	if normals:
		me.normals_split_custom_set([tuple(n) for n in ns])
	ob = bpy.data.objects.new(name, me)
	bpy.context.collection.objects.link(ob)
	me.color_attributes.active_color_index = 0
	me.color_attributes.render_color_index = 0
	return ob


def new_material(n):
	m = bpy.data.materials.new(n)
	m.use_nodes = True
	return m


def fewer(ob, faces):
	n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
	bpy.context.view_layer.objects.active = ob
	ob.modifiers.new("t", "TRIANGULATE")
	d = ob.modifiers.new("d", "DECIMATE")
	d.ratio = min(1.0, faces / n)
	dg = bpy.context.evaluated_depsgraph_get()
	me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
	ob.modifiers.clear()
	me.validate()
	ob.data = me
	me.shade_smooth()
	me.set_sharp_from_angle(angle=math.radians(42))
	me.color_attributes.active_color_index = 0
	me.color_attributes.render_color_index = 0


# ---------------------------------------------------------------- one vehicle
def inside(s, B, D, skin):
	"""Floor, dashboard, wheel, seats and the inner sides. B is the car, D the driver's door."""
	sx, sy, sz = s["seat"]
	w, z0, z1, y0, y1, dy = s["wide"], s["floor"], s["sill"] - 0.012, s["back"], s["front"], s["dash"]
	B.quad([(-w, y0, z0), (w, y0, z0), (w, y1, z0), (-w, y1, z0)], "floor")
	B.quad([(-w, y1, z0), (w, y1, z0), (w, y1, z1), (-w, y1, z1)], "floor")
	B.quad([(w, y0, z0), (-w, y0, z0), (-w, y0, z1), (w, y0, z1)], "cloth2")
	d0, d1 = min(p[0] for p in s["door"]), max(p[0] for p in s["door"])
	out = lambda y, z, side: next((side * abs(h[0].x) for h in [skin.ray_cast(Vector((side * 1.6, y, z)), Vector((-side, 0, 0)))] if h[0]), side * 0.9)
	# the sides, with a ledge from the panel out to the glass
	for side, a, b, T in ((1, y0, y1, B), (-1, y0, d0 - 0.015, B), (-1, d1 + 0.01, y1, B), (-1, d0 + 0.02, d1 - 0.03, D)):
		if b - a < 0.02:
			continue
		x = side * w
		q = [(x, a, z0 + 0.03), (x, b, z0 + 0.03), (x, b, z1), (x, a, z1)]
		T.quad(q[::-1] if side > 0 else q, "cloth2")
		n = 6
		for i in range(n):
			u, v = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
			o0, o1 = out(u, z1 - 0.02, side) - side * 0.035, out(v, z1 - 0.02, side) - side * 0.035
			q = [(x, u, z1), (x, v, z1), (o1, v, z1 + 0.012), (o0, u, z1 + 0.012)]
			T.quad(q if side < 0 else q[::-1], "dash", both=True)
		if b - a > 0.5:  # armrest, pull and pocket
			m = min(b - 0.36, max(a + 0.32, sy + 0.12)) if a > d0 - 0.1 or side > 0 else (a + b) / 2
			T.box((x - side * 0.03, m, z1 - 0.20), (0.07, 0.42, 0.05), "dash", 0.015)
			T.box((x - side * 0.012, m + 0.24, z1 - 0.10), (0.02, 0.12, 0.035), "steel", 0.006)
			T.box((x - side * 0.02, m + 0.05, z0 + 0.14), (0.045, 0.50, 0.12), "dash", 0.015)
	# dashboard
	top = z1 + 0.004
	B.box((0, dy + 0.13, top - 0.115), (2 * w, 0.28, 0.21), "dash", 0.05, seg=2)
	B.box((0, dy + 0.30, top - 0.24), (2 * w, 0.20, 0.30), "floor")
	B.box((-sx, dy + 0.06, top - 0.005), (0.36, 0.20, 0.075), "dash", 0.03, seg=2)
	B.box((-sx, dy - 0.034, top - 0.012), (0.29, 0.012, 0.055), "black", 0.004)
	B.box((0, dy - 0.012, top - 0.095), (0.24, 0.016, 0.12), "black", 0.005)
	B.box((0, dy - 0.021, top - 0.070), (0.17, 0.006, 0.045), "case2", 0.002)
	for x in (-0.62 * w / 0.8, 0.62 * w / 0.8, sx):
		B.box((x, dy - 0.012, top - 0.065), (0.13, 0.014, 0.05), "black", 0.004)
	B.box((0, dy - 0.03, (z0 + top) / 2 - 0.10), (0.20, 0.30, top - z0 - 0.26), "dash", 0.03)
	B.box((0, sy + 0.10, z0 + 0.13), (0.17, 0.80, 0.24), "dash", 0.03)
	B.tube((0, sy + 0.34, z0 + 0.24), (0, sy + 0.37, z0 + 0.38), 0.011, "black")
	B.box((0, sy + 0.373, z0 + 0.40), (0.035, 0.035, 0.05), "black", 0.012)
	# steering wheel
	c = Vector((-sx, sy + 0.44, sz + 0.41))
	tilt = Matrix.Rotation(math.radians(62), 3, "X")
	ring = [c + tilt @ Vector((0.185 * math.cos(math.tau * i / 24), 0.185 * math.sin(math.tau * i / 24), 0)) for i in range(25)]
	for i in range(24):
		B.tube(ring[i], ring[i + 1], 0.0135, "black", 6, caps=False)
	for a in (0.05, math.pi - 0.05, -math.pi / 2):
		B.tube(c, c + tilt @ Vector((0.18 * math.cos(a), 0.18 * math.sin(a), 0)), 0.012, "black", 6)
	B.box(c, (0.14, 0.12, 0.045), "dash", 0.02, tilt, 2)
	B.tube(c, (c.x, dy + 0.06, top - 0.06), 0.032, "dash", 10)
	# seats
	for n, (y, xs, wide) in enumerate([(sy, (-sx, sx), 0.50)] + [(y, (0.0,), 2 * w - 0.10) for y in s["rows"]]):
		z = sz if n == 0 else sz + 0.02
		for x in xs:
			lean = Matrix.Rotation(math.radians(14), 3, "X")
			B.box((x, y + 0.10, z - 0.075), (wide, 0.54, 0.15), "cloth", 0.05, Matrix.Rotation(math.radians(6), 3, "X"), 2)
			B.box((x, y - 0.24, z + 0.26), (wide * 0.95, 0.12, 0.62), "cloth", 0.05, lean, 2)
			B.box((x, y + 0.02, (z0 + z - 0.18) / 2), (wide * 0.8, 0.44, max(0.02, z - 0.18 - z0)), "cloth2")
			for hx in (x,) if n == 0 else (-sx, sx):
				if n == 0:  # the raised sides of a front seat
					for g in (-1, 1):
						B.box((hx + g * 0.205, y - 0.195, z + 0.22), (0.06, 0.12, 0.42), "cloth2", 0.025, lean)
				B.box((hx, y - 0.335, z + 0.665), (0.25, 0.085, 0.16), "cloth", 0.035, Matrix.Rotation(math.radians(11), 3, "X"), 2)
				B.tube((hx, y - 0.32, z + 0.50), (hx, y - 0.333, z + 0.62), 0.03, "black", 6)


def frame(s, B, D, skin, panes):
	"""The thickness of the driver's door, and the frame it closes against."""
	low = s["door"]
	n = len(low)
	at = []
	pane = [c[0] for f in panes for c in f[0]]
	low_x, high_x = min(p.x for p in pane) - 0.02, max(p.x for p in pane) - 0.02  # the window leans in towards the roof
	for y, z in low:
		h = skin.ray_cast(Vector((-1.6, y * 0.985 + 0.015 * (low[0][0] + low[-1][0]) / 2, min(z, s["roof"] - 0.03) + 0.01)), Vector((1, 0, 0)))
		x = h[0].x if h[0] and h[0].x < -0.4 else -0.8
		if z > s["sill"] + 0.03:
			lean = low_x + (high_x - low_x) * (z - s["sill"]) / (s["roof"] - s["sill"])
			x = x if abs(x - lean) < 0.05 else lean
		at.append(Vector((x, y, z)))
	for i in range(n):
		a, b = at[i], at[(i + 1) % n]
		deep = 0.10 if max(a.z, b.z) <= s["sill"] + 0.03 else 0.045
		o = Vector((deep, 0, 0))
		e = Vector((0.004, 0, 0))
		cy, cz = sum(p.y for p in at) / n, sum(p.z for p in at) / n
		pull = lambda p, k: Vector((p.x, p.y + (cy - p.y) * k, p.z + (cz - p.z) * k))
		q = [a + e, b + e, b + o, a + o]
		B.quad(q, "black", both=True)
		lip = Vector((0.012, 0, 0))  # behind the gap, or daylight shows through it
		B.quad([pull(a, -0.012) + lip, pull(b, -0.012) + lip, pull(b, 0.022) + lip, pull(a, 0.022) + lip], "black", both=True)
		q = [pull(a, 0.012) + e, pull(b, 0.012) + e, pull(b, 0.012) + o, pull(a, 0.012) + o]
		D.quad(q, "dash", both=True)


def cargo(what, B, s, wheel):
	if what == "bed":  # the floor of the bed is at 0.73, from y -2.75 to -0.80, 1.5 m wide
		z = 0.735
		B.box((-0.02, -1.02, z + 0.24), (1.30, 0.42, 0.46), "steel", 0.02, seg=2)  # tool chest behind the cab
		B.box((-0.02, -1.02, z + 0.482), (1.34, 0.45, 0.03), "steel", 0.012)
		for x in (-0.42, 0.38):
			B.box((x, -1.245, z + 0.42), (0.09, 0.015, 0.06), "black", 0.004)
		B.box((0.44, -1.62, z + 0.18), (0.42, 0.62, 0.34), "cooler", 0.03, seg=2)
		B.box((0.44, -1.62, z + 0.38), (0.44, 0.64, 0.07), "lid", 0.025, seg=2)
		for k in range(4):
			B.box((-0.60 + 0.012 * k, -1.93 + 0.03 * k, z + 0.02 + 0.031 * k), (0.19, 1.30, 0.028), "wood", 0.003, Matrix.Rotation(0.012 * k, 3, "Z"))
		B.box((0.48, -2.22, z + 0.20), (0.17, 0.34, 0.40), "can", 0.03, seg=2)
		B.tube((0.48, -2.29, z + 0.43), (0.48, -2.15, z + 0.43), 0.012, "can")
		B.tube((0.48, -2.34, z + 0.40), (0.48, -2.36, z + 0.45), 0.026, "black")
		B.bundle((0.02, -1.72, z + 0.13), (0.42, 0.50, 0.26), "tarp2", 5, 0.02)
		M = Matrix.Translation((-0.06, -2.28, z + 0.13)) @ Matrix.Rotation(math.radians(90), 4, "Y") @ Matrix.Rotation(0.5, 4, "X")
		B.faces += [[[(M @ p, (M.to_3x3() @ n).normalized(), uv) for p, n, uv in cs], "spare", col] for cs, _, col in wheel]
	if what == "roof":
		z = 1.565
		B.bundle((-0.02, -0.72, z + 0.15), (0.98, 0.92, 0.30), "tarp", 3, 0.022)
		B.box((0.10, -1.47, z + 0.115), (0.80, 0.48, 0.21), "case", 0.035, seg=2)
		B.box((0.06, -1.45, z + 0.31), (0.66, 0.42, 0.17), "case2", 0.03, seg=2)
		for y in (-0.45, -0.95):
			last = None
			for x, h in ((-0.57, 0.0), (-0.51, 0.27), (-0.25, 0.325), (0.0, 0.33), (0.25, 0.325), (0.48, 0.27), (0.57, 0.0)):
				p = Vector((x, y + 0.02 * math.sin(9 * x), z - 0.02 + h))
				if last:
					B.tube(last, p, 0.008, "rope", 6)
				last = p
		for x in (-0.18, 0.34):
			B.tube((x, -1.72, z), (x, -1.70, z + 0.215), 0.007, "rope", 6)
			B.tube((x, -1.70, z + 0.215), (x, -1.67, z + 0.40), 0.007, "rope", 6)
			B.tube((x, -1.67, z + 0.40), (x, -1.23, z + 0.40), 0.007, "rope", 6)


def vehicle(kind, s, obs, walk):
	mine = [o for o in obs if o.name.lower().startswith(s["of"] + " body")]
	body = next(o for o in mine if "_Body" in o.name)
	home = body.matrix_world.inverted()
	B, D = Bits(), Bits()
	shell = read(body, TURN, "body")
	optics = read(next(o for o in mine if "Optics" in o.name), TURN, "lamp")
	lens(optics, picture(next(o for o in mine if "Optics" in o.name), "Base Color"))
	panes = read(next(o for o in mine if "Glass" in o.name), TURN, "glass")
	save(small(paint_map(body), 1024), os.path.join(walk, "tex", f"car_{kind}.png"))
	# wheels: around their own middle, all four on one height and track
	wheels = []
	for o in obs:
		if "heel" in o.name and "_Body" not in o.name:
			M = TURN @ home @ o.matrix_world
			q = [M @ Vector(c) for c in o.bound_box]
			m = sum(q, Vector()) / 8
			if abs(m.x) < 1.1 and abs(m.y) < 2.4 and 0.2 < m.z < 0.5:
				wheels.append((m, max(v.z for v in q) - m.z, read(o, M, "wheel")))
	assert len(wheels) == 4, (kind, len(wheels))
	r = sum(w[1] for w in wheels) / 4
	track = sum(abs(w[0].x) for w in wheels) / 4
	axles = [sum(w[0].y for w in wheels if (w[0].y > 0) == f) / 2 for f in (True, False)]
	rolling = []
	for m, _, fs in wheels:
		to = Vector((math.copysign(track, m.x), axles[0] if m.y > 0 else axles[1], r)) - m
		rolling += [[[(p + to, n, uv) for p, n, uv in cs], part, col] for cs, part, col in fs]
	m0, _, fs0 = next(w for w in wheels if w[0].x > 0)
	loose = [[[(p - m0, n, uv) for p, n, uv in cs], part, col] for cs, part, col in fs0]
	skin = BVHTree.FromPolygons([c[0] for f in shell for c in f[0]], [list(range(i, i + 3)) for i in range(0, 3 * len(shell), 3)])
	# the plates, on the bumper in front and between the lamps behind
	for front, z in zip((True, False), s["plates"]):
		g = 1 if front else -1
		y = max(g * (skin.ray_cast(Vector((x, g * 4, z + e)), Vector((0, -g, 0)))[0] or Vector((0, g * 2.2, 0))).y for x in (-0.14, 0, 0.14) for e in (-0.06, 0.06)) * g
		q = [(-0.155 * g, y + 0.014 * g, z - 0.077), (0.155 * g, y + 0.014 * g, z - 0.077), (0.155 * g, y + 0.014 * g, z + 0.077), (-0.155 * g, y + 0.014 * g, z + 0.077)]
		B.quad(q[::-1], "plate", "plate", [(1, 0), (0, 0), (0, 1), (1, 1)][::-1])
		B.box((0, y + 0.004 * g, z), (0.33, 0.016, 0.172), "black", 0.004)
	if "load" in s:
		cargo(s["load"], B, s, loose)
	extras = list(B.faces)
	whole = shell + optics + [[cs, "dark", col] for cs, _, col in panes] + rolling + extras
	# take the blind inside out
	z1 = s["sill"]
	kept = []
	for p in pieces(shell):
		q = [c[0] for f in p for c in f[0]]
		lo, hi = [min(v[i] for v in q) for i in range(3)], [max(v[i] for v in q) for i in range(3)]
		if len(p) in (60, 20, 18) and lo[2] > z1 - 0.25 and hi[2] < s["roof"] - 0.12 and max(-lo[0], hi[0]) < 0.86 and lo[1] > -2.3 and hi[1] < s["front"] + 0.25:
			continue
		kept += p
	base = picture(body, "Base Color")
	dark = lambda f: all(base[int((c[2][1] % 1) * base.shape[0]) % base.shape[0], int((c[2][0] % 1) * base.shape[1]) % base.shape[1], :3].max() < 0.14 for c in f[0])
	shell = []
	edge = s["dash"] + 0.10
	for f in kept:
		m = middle(f)
		if flat(f).z > 0.55 and z1 - 0.16 < m.z < z1 + 0.13 and abs(m.x) < 0.9 and dark(f) and min(c[0].y for c in f[0]) < edge and max(c[0].y for c in f[0]) > s["back"]:
			for g in split(f, (-1, edge), (1, edge), 2):
				for h in split(g, (-1, s["back"]), (1, s["back"]), 2):
					y = middle(h).y
					if not s["back"] < y < edge:
						shell.append(h)
		else:
			shell.append(f)
	# the driver's door
	flank = lambda f: middle(f).x < -0.50 and not (abs(flat(f).z) > 0.7 and middle(f).z > s["roof"] - 0.12)  # not the ceiling
	door, shell = carve(shell, s["door"], flank)
	lamps, optics = carve(optics, s["door"], flank)
	pane, panes = carve(panes, s["door"], flank)
	inside(s, B, D, skin)
	frame(s, B, D, skin, pane)
	tone = s["tone"]
	for T in (B, D):
		T.faces = [[cs, part, tuple(min(1, a * b) for a, b in zip(col, tone)) if col in (C["cloth"], C["cloth2"], C["liner"]) else col] for cs, part, col in T.faces]
	make(kind + "_body", shell + optics + rolling + B.faces)
	make(kind + "_door", door + lamps + D.faces)
	make(kind + "_glass", panes)
	make(kind + "_pane", pane)
	soft = [[[(p, n, uv) for p, n, uv in cs], part, col] for cs, part, col in whole]
	fewer(make(kind + "_mid", soft, False), 2900)
	fewer(make(kind + "_far", soft, False), 620)
	q = [c[0] for f in shell for c in f[0]]
	pz = [c[0] for f in pane for c in f[0]]
	big = [p for p in pz if p.y < s["door"][0][0] - 0.2]
	return {"len": round(max(p.y for p in q) - min(p.y for p in q), 3), "wide": round(2 * max(abs(p.x) for p in q if p.z < s["sill"] - 0.12), 3), "high": round(max(p.z for p in q), 3),
		"axles": [round(a, 4) for a in axles], "track": round(track, 4), "wheel": round(r, 4),
		"seats": [[-s["seat"][0], s["seat"][1], s["seat"][2]], [s["seat"][0], s["seat"][1], s["seat"][2]]] + [[x, y, s["seat"][2] + 0.02] for y in s["rows"][:1] for x in (-s["seat"][0] + 0.02, s["seat"][0] - 0.02)],
		"window": [round((min(p.y for p in pz) + max(p.y for p in big)) / 2, 3), s["sill"]], "drop": round(max(p.z for p in pz) - min(p.z for p in pz), 3),
		"hinge": [round(-abs(max((c[0] for f in door for c in f[0]), key=lambda p: p.y).x) + 0.03, 3), round(max(p[0] for p in s["door"]) - 0.02, 3)]}


# ---------------------------------------------------------------- the picture of lamps, wheels and plates, 3 by 2 tiles of 512
FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "walk", "fonts", "B612Mono.ttf")


def plates():
	"""32 made-up plates of no real state in four designs: 4 by 8, each 128 by 64."""
	rnd = random.Random(11)
	a = np.ones((512, 512, 4), dtype=np.float32)
	words = []
	for i in range(32):
		abc = lambda n: "".join(rnd.choice("BCDFGHJKLMNPRSTVWXYZ") for _ in range(n))
		num = lambda n: "".join(rnd.choice("0123456789") for _ in range(n))
		words.append((abc(3) + "-" + num(4), num(3) + " " + abc(3), abc(2) + "-" + num(2) + "-" + num(3), num(1) + abc(3) + num(3))[i % 4])
	draw = ",".join("drawtext=fontfile=%s:text='%s':fontsize=25:fontcolor=white:x=%d+(128-tw)/2:y=%d+36-ascent/2" % (FONT, w, i % 4 * 128, i // 4 * 64) for i, w in enumerate(words))
	png = os.path.join(bpy.app.tempdir, "plates.png")
	subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "color=black:s=512x512,format=rgb24", "-vf", draw, "-frames:v", "1", png], check=True)
	im = bpy.data.images.load(png)
	ink_at = np.array(im.pixels[:], dtype=np.float32).reshape(512, 512, 4)[::-1, :, :1]
	y, x = np.mgrid[0:64, 0:128]
	for i in range(32):
		k = i % 4
		paper = ((0.88, 0.89, 0.87), (0.84, 0.86, 0.90), (0.90, 0.88, 0.80), (0.85, 0.74, 0.36))[k]
		ink = ((0.05, 0.09, 0.26), (0.42, 0.05, 0.05), (0.03, 0.24, 0.13), (0.06, 0.06, 0.06))[k]
		t = np.ones((64, 128, 3), dtype=np.float32) * paper
		band = [y < 12, (y < 9) | (y > 56), (x < 13), (y > 53)][k]
		t[band] = np.array(ink) * 0.9 + 0.06
		if k == 1:  # low hills behind the numbers
			hill = y > 40 + 5 * np.sin(x / 13.0) + 3 * np.sin(x / 5.0)
			t[hill & ~band] = (0.72, 0.62, 0.52)
		t[(x < 2) | (x > 125) | (y < 2) | (y > 61)] = 0.40
		for bx in (22, 105):
			t[(x - bx) ** 2 + (y - 6) ** 2 < 6] = 0.25
		cy, cx = i // 4 * 64, i % 4 * 128
		m = ink_at[cy:cy + 64, cx:cx + 128]
		a[cy:cy + 64, cx:cx + 128, :3] = t * (1 - m) + np.array(ink) * m
	a[:, :, 3] = 0.25
	return a[::-1]


def around(src, path):
	"""What shines in the paint: the sky over the desert in 256 by 128, ground below."""
	im = bpy.data.images.load(src)
	im.scale(256, 128)
	a = np.array(im.pixels[:], dtype=np.float32).reshape(128, 256, 4)
	up = np.linspace(-1, 1, 128)[:, None]
	sky = a[:, :, :3] / (np.percentile(a[70:, :, :3], 80) * 1.15)
	sky = sky / (1 + 0.35 * sky)
	rnd = np.random.default_rng(4)
	ground = np.array((0.30, 0.20, 0.12)) * (0.75 + 0.5 * np.clip(-up, 0, 1))[:, :, None] * (0.92 + 0.16 * rnd.random((128, 256, 1)))
	line = 0.02 + 0.03 * np.sin(np.arange(256) / 256 * math.tau * 3 + 1) + 0.02 * np.sin(np.arange(256) / 256 * math.tau * 7)  # hills
	k = np.clip((up - line[None, :]) / 0.02, 0, 1)[:, :, None]
	out = np.ones((128, 256, 4), dtype=np.float32)
	out[:, :, :3] = srgb(np.clip(ground * (1 - k) + sky * k, 0, 1))
	save(out, path)


def main():
	argv = sys.argv[sys.argv.index("--") + 1:]
	walk, src = argv[0], argv[1]
	only = argv[2] if len(argv) > 2 else ""
	bpy.ops.wm.read_factory_settings(use_empty=True)
	obs = load(os.path.join(src, "cars", "passenger.glb"))
	bpy.context.view_layer.update()
	around(os.path.join(src, "evening_road_01_puresky.hdr"), os.path.join(walk, "tex", "car_sky.png"))
	sheet = np.zeros((1024, 1536, 4), dtype=np.float32)
	tiles = {}

	def tile(name, a, i):
		x, y = i % 3 * 512, 512 - i // 3 * 512
		sheet[y:y + 512, x:x + 512] = a
		tiles[name] = [x / 1536, 1 - (y + 512) / 1024, 1 / 3, 1 / 2]  # from the left and the top, as the game counts
	lamp = small(picture(next(o for o in obs if "Optics" in o.name), "Base Color"), 512)
	lamp[:, :, 3] = 0.42
	tile("lamp", lamp, 0)
	sizes = {}
	n = 1
	for kind, s in KINDS.items():
		if only and only not in kind:
			continue
		sizes[kind] = vehicle(kind, s, obs, walk)
	seen = {}
	for kind, s in KINDS.items():
		body = next(o for o in obs if o.name.lower().startswith(s["of"] + " body") and "_Body" in o.name)
		home = body.matrix_world.inverted()
		for o in obs:
			m = TURN @ home @ o.matrix_world @ (sum((Vector(c) for c in o.bound_box), Vector()) / 8)
			if "heel" in o.name and "_Body" not in o.name and abs(m.x) < 1.1 and abs(m.y) < 2.4:
				a = picture(o, "Base Color")
				k = round(float(a.sum()))
				if k not in seen:
					mr = picture(o, "Metallic") if picture(o, "Metallic") is not None else picture(o, "Roughness")
					b = a.copy()
					rim = mr[:, :, 2] > 0.85
					b[:, :, :3] = np.where(rim[:, :, None], a[:, :, :3], np.maximum(a[:, :, :3], 0.05))
					b[:, :, 3] = np.where(rim, 0.36, 0.05)
					seen[k] = f"wheel{len(seen)}"
					tile(seen[k], small(b, 512), n)
					n += 1
				if kind in sizes:
					sizes[kind]["tire"] = tiles[seen[k]]
				break
	tile("plate", plates(), 5)
	save(sheet, os.path.join(walk, "tex", "car_parts.png"))
	for o in obs:
		bpy.data.objects.remove(o)
	for o in bpy.context.scene.objects:
		if o.type == "MESH":
			print("%-14s %5d faces" % (o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)))
	bpy.ops.export_scene.gltf(filepath=os.path.join(walk, "models", "cars.glb"), export_format="GLB", export_yup=True, export_normals=True, export_texcoords=True, export_materials="EXPORT",
		export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False)
	with open(os.path.join(walk, "data", "cars.json"), "w") as f:
		json.dump(sizes, f, indent=1)
	print("tiles", tiles)
	print(json.dumps(sizes))


main()
