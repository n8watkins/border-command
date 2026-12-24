class_name Yard
extends Node3D
## What you bought, as you see it: building sites, camera towers, light masts and the third lane, the circles around them,
## and the marks over people a camera has spotted. The rules are in works.gd, the panel is in shop.gd.
## In a browser the number of draws counts, so everything that stands still in one place is one mesh with colored corners.

const CONCRETE := Color(0.52, 0.50, 0.46)
const STEEL := Color(0.40, 0.42, 0.43)
const DARK := Color(0.10, 0.11, 0.12)
const WHITE := Color(0.86, 0.86, 0.82)
const TEAL := Color(0.05, 0.42, 0.42)
const ORANGE := Color(0.95, 0.42, 0.06)
const YELLOW := Color(0.80, 0.62, 0.12)
const WOOD := Color(0.55, 0.40, 0.24)
const LAMP := Color(1.0, 0.93, 0.76)
const TALL := [0.0, 7.0, 10.5, 10.5]  # meters of a tower, by level
const DESK := Vector2(-3.35, 3.35)  # the third lane's

var game: Node3D
var marks: Control
var stood := {}  # Works.Thing -> what is drawn for it: {"node", "level", "work", "world", "at", "solid", "head", "poles", "pool"}
var lights := {}  # World -> the lights that follow the masts
var _warm: MeshInstance3D
var _beat := 0.0


func build(g: Node3D) -> void:
	game = g
	marks = Control.new()
	marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.desk.add_child(marks)
	game.desk.move_child(marks, game.desk.over.get_index() + 1)  # over the ground, under every panel
	marks.draw.connect(_draw_marks)


func works() -> Works:
	return game.sim.works


func place(q: Works.Thing) -> Vector2:
	return q.at if q.spot >= 0 else desk(game.here)


## Where the third lane goes: a desk, or a booth where people come by car.
static func desk(k: String) -> Vector2:
	return Vector2(-2.85, Cars.AT[k].lanes[2] - 2.76) if Cars.has(k) else DESK


## A tower in the area you are in has seen someone: a beep and one line, on the ground too.
func heard(area: String, what: String, who: RefCounted) -> void:
	if what != "spotted" or area != game.here or game.mode == "map" or game.auto:
		return
	game.play("radio_on", -8.0)
	game.hud.note("A camera sees someone going around, to the %s of the gate as you face the fence." % ("left" if who.pos.y > 0 else "right"))


# ---------------------------------------------------------------- shapes. Places are (toward the fence, up, back along it)
static func _box(list: Array, at: Vector3, size: Vector3, c: Color, turn := Basis()) -> void:
	list.append([_shape("box"), Transform3D(turn, at) * Transform3D(Basis.from_scale(size), Vector3.ZERO), c, turn])


## One box and one tube of size one, stretched to whatever is needed: a new one for each bar of a tower took a quarter of a second.
static func _shape(what: String) -> Array:
	if not what in _shapes:
		var m: PrimitiveMesh
		if what == "box":
			m = BoxMesh.new()
		else:
			var t := CylinderMesh.new()
			t.top_radius = 1.0
			t.bottom_radius = 1.0
			t.height = 1.0
			t.radial_segments = 14
			t.rings = 1
			m = t
		_shapes[what] = m.get_mesh_arrays()
	return _shapes[what]


static var _shapes := {}


## Turned so that up points from one place to another.
static func _along(a: Vector3, b: Vector3) -> Basis:
	var d := (b - a).normalized()
	var side := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized()
	return Basis(side, d, side.cross(d))


static func _bar(list: Array, a: Vector3, b: Vector3, thick: float, c: Color) -> void:
	_box(list, (a + b) / 2.0, Vector3(thick, (b - a).length(), thick), c, _along(a, b))


static func _tube(list: Array, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var turn := _along(a, b)
	list.append([_shape("tube"), Transform3D(turn, (a + b) / 2.0) * Transform3D(Basis.from_scale(Vector3(r, (b - a).length(), r)), Vector3.ZERO), c, turn])


## Everything in the list as one mesh. bright: it shines by itself. Whole arrays at a time, because corner by corner stopped the game for a third of a second.
static func _mesh(list: Array, bright := false) -> MeshInstance3D:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	for q: Array in list:
		if q[0] is Array:
			_add(points, normals, colors, order, q[0], q[1], q[3], q[2])
			continue
		var model: Mesh = q[0]  # a model keeps its own colors, and its lamps go into the bright mesh
		for i in model.get_surface_count():
			var skin := model.surface_get_material(i) as BaseMaterial3D
			if (skin.resource_name == "lamp") == bright:
				_add(points, normals, colors, order, model.surface_get_arrays(i), q[1], q[1].basis, skin.albedo_color)
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_COLOR] = colors
	all[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	mesh.surface_set_material(0, _paint(bright))
	return _stand(mesh, bright)


static func _add(points: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, order: PackedInt32Array, from: Array, at: Transform3D, turn: Basis, c: Color) -> void:
	var first := points.size()
	var some: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var tone := PackedColorArray()
	tone.resize(some.size())
	tone.fill(c)
	points.append_array(at * some)
	normals.append_array(Transform3D(turn) * (from[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	colors.append_array(tone)
	var ix: Variant = from[Mesh.ARRAY_INDEX]
	for i: int in ix if ix else range(some.size()):
		order.append(first + i)


static func _stand(mesh: Mesh, bright := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 420.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if bright else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


static var _paints := {}  # bright or not -> the one material for all of it
static var _kept := {}  # what it is -> its mesh, so a second tower costs nothing


static func _paint(bright: bool) -> StandardMaterial3D:
	if not bright in _paints:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.8
		if bright:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_paints[bright] = m
	return _paints[bright]


## The same thing again without making it again.
static func _again(what: String, make: Callable, bright := false) -> MeshInstance3D:
	if not what in _kept:
		var one: MeshInstance3D = make.call()
		_kept[what] = one.mesh
		return one
	return _stand(_kept[what], bright)


## The corners of a square, one after the other.
static func _corner(i: int, r: float, y := 0.0) -> Vector3:
	return Vector3(r if i % 4 in [0, 3] else -r, y, r if i % 4 < 2 else -r)


## A lattice tower with a cabinet and a solar panel at its foot, taller and with more on it at each level.
static func tower(level: int) -> MeshInstance3D:
	var b := []
	var h: float = TALL[level]
	_box(b, Vector3(0, 0.10, 0), Vector3(2.7, 0.7, 2.7), CONCRETE)
	var leg := func(i: int, y: float) -> Vector3: return _corner(i, lerpf(1.02, 0.40, y / h), 0.45 + y)
	var bays := roundi(h / 1.75)
	for i in 4:
		_bar(b, leg.call(i, 0.0), leg.call(i, h), 0.10, STEEL)
		for n in bays:
			var y0 := h * n / bays
			var y1 := h * (n + 1) / bays
			_bar(b, leg.call(i, y0), leg.call(i + 1, y1), 0.045, STEEL)
			_bar(b, leg.call(i, y1), leg.call(i + 1, y1), 0.055, STEEL)
	_box(b, Vector3(0, h + 0.49, 0), Vector3(1.25, 0.08, 1.25), DARK)
	for i in 4:  # a rail around the top
		_bar(b, _corner(i, 0.58, h + 0.5), _corner(i, 0.58, h + 1.0), 0.04, WHITE)
		_bar(b, _corner(i, 0.58, h + 1.0), _corner(i + 1, 0.58, h + 1.0), 0.04, WHITE)
	_bar(b, Vector3(0, h + 0.5, 0), Vector3(0, h + 1.35, 0), 0.12, STEEL)
	_box(b, Vector3(-0.85, 1.10, 0.0), Vector3(0.45, 1.25, 0.85), WHITE)  # the cabinet
	_box(b, Vector3(-1.09, 1.15, 0.0), Vector3(0.03, 1.0, 0.7), TEAL)
	_box(b, Vector3(-0.1, 2.75, 1.25), Vector3(1.7, 0.05, 1.0), Color(0.07, 0.10, 0.20), Basis(Vector3.RIGHT, 0.7))
	_bar(b, Vector3(0, 2.3, 0.7), Vector3(0, 2.75, 1.2), 0.06, STEEL)
	for y: float in [0.36, 0.72]:  # painted bands, so you can tell yours from the old watchtowers
		var w := lerpf(1.02, 0.40, y) * 2.0 + 0.06
		_box(b, Vector3(0, 0.45 + h * y, 0), Vector3(w, 0.14, w), TEAL)
	if level >= 2:  # a dish and two aerials
		_tube(b, Vector3(-0.45, h - 0.55, 0.55), Vector3(-0.55, h - 0.50, 0.75), 0.42, WHITE)
		for s: float in [-1.0, 1.0]:
			_bar(b, Vector3(-0.5, h + 0.5, 0.5 * s), Vector3(-0.5, h + 2.6, 0.5 * s), 0.035, DARK)
	return _mesh(b)


## The camera on top. It turns, so it is a piece of its own. It looks along +x.
static func camera(level: int) -> MeshInstance3D:
	var b := []
	var long := 0.0 if level == 1 else 0.45
	_box(b, Vector3(0.05, 0.0, 0), Vector3(0.75 + long, 0.40, 0.42), WHITE)
	_box(b, Vector3(0.10, 0.23, 0), Vector3(1.0 + long, 0.05, 0.52), TEAL)
	_tube(b, Vector3(0.40 + long / 2, 0, 0), Vector3(0.62 + long, 0, 0), 0.17, DARK)
	_tube(b, Vector3(0.60 + long, 0, 0), Vector3(0.64 + long, 0, 0), 0.13, Color(0.16, 0.30, 0.42))
	if level >= 3:  # a second eye for the heat of a body, between two infrared lamps
		_box(b, Vector3(0.05, -0.42, 0), Vector3(0.7, 0.34, 0.95), DARK)
		_tube(b, Vector3(0.38, -0.42, 0), Vector3(0.50, -0.42, 0), 0.15, Color(0.45, 0.12, 0.42))
	return _mesh(b)


## The lamps of the best camera, which shine.
static func eyes() -> MeshInstance3D:
	var red := []
	for z: float in [-0.33, 0.33]:
		_tube(red, Vector3(0.38, -0.42, z), Vector3(0.44, -0.42, z), 0.12, Color(1.0, 0.16, 0.12))
	_box(red, Vector3(-0.1, 0.42, 0), Vector3(0.20, 0.30, 0.20), Color(1.0, 0.16, 0.12))  # and a red lamp you see from every side
	for z: float in [-0.48, 0.48]:
		_box(red, Vector3(0.05, -0.42, z), Vector3(0.55, 0.08, 0.02), Color(1.0, 0.16, 0.12))
	return _mesh(red, true)


## Orange net around the work, open in the middle of the side toward the road.
static func fence_off(r: float) -> MeshInstance3D:
	var b := []
	for i in 4:
		var a := _corner(i, r)
		var c := _corner(i + 1, r)
		for f: float in [0.0, 0.5]:
			var p := a.lerp(c, f)
			_bar(b, p - Vector3(0, 0.3, 0), p + Vector3(0, 1.15, 0), 0.06, STEEL)
		if i == 1:
			c = a.lerp(c, 0.5)
		for y: float in [0.35, 0.62, 0.89]:
			_bar(b, a + Vector3(0, y, 0), c + Vector3(0, y, 0), 0.10, ORANGE)
	return _mesh(b)


static func supplies() -> MeshInstance3D:
	var b := []
	for i in 3:
		_box(b, Vector3(0, 0.16 + 0.36 * i, 0), Vector3(1.1, 0.30, 0.8 - 0.12 * i), WOOD.darkened(0.12 * i), Basis(Vector3.UP, 0.12 * i))
	for i in 5:
		_bar(b, Vector3(-1.3, 0.10 + 0.05 * (i % 2), 0.95 + 0.13 * i), Vector3(1.3, 0.10 + 0.05 * (i % 2), 0.95 + 0.13 * i), 0.08, STEEL)
	return _mesh(b)


## Poles that grow with the work: made one meter tall and stretched.
static func scaffold(w: float) -> MeshInstance3D:
	var b := []
	for i in 4:
		var a := _corner(i, w)
		var c := _corner(i + 1, w)
		_box(b, a + Vector3(0, 0.5, 0), Vector3(0.07, 1.0, 0.07), YELLOW)
		for y: float in [0.2, 0.4, 0.6, 0.8, 0.99]:
			_box(b, a.lerp(c, 0.5) + Vector3(0, y, 0), Vector3(absf(a.x - c.x) + 0.07, 0.008, absf(a.z - c.z) + 0.07), YELLOW)
	_box(b, Vector3(0, 0.985, 0), Vector3(w * 2, 0.006, w * 2), WOOD)
	return _mesh(b)


static func mast(w: World, bright: bool) -> MeshInstance3D:
	var model: Mesh = w.model("camp")["mast"]
	return _mesh([[model, Transform3D()], [model, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)]], bright)


## The third desk, like the two that were always there.
static func lane() -> MeshInstance3D:
	var b := []
	_box(b, Vector3(0, 0.52, 0), Vector3(0.55, 1.04, 1.25), WHITE)
	_box(b, Vector3(0, 1.07, 0), Vector3(0.68, 0.05, 1.36), TEAL)
	_box(b, Vector3(-0.10, 1.32, -0.34), Vector3(0.04, 0.28, 0.42), DARK, Basis(Vector3.BACK, 0.17))
	_box(b, Vector3(0.10, 1.13, 0.26), Vector3(0.22, 0.06, 0.30), DARK)
	_box(b, Vector3(0.75, 0.02, -0.72), Vector3(3.0, 0.02, 0.12), Color(0.95, 0.70, 0.12))  # where to stand
	return _mesh(b)


## Light lying on the ground around a mast. It costs one draw, where a real lamp would light every stone again.
func _pool(w: World, at: Vector2, r: float) -> MeshInstance3D:
	const RINGS := 20
	const ROUND := 48
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := w.at(at.x, at.y)
	for i in RINGS + 1:
		var f := float(i) / RINGS
		for j in ROUND:
			var p := foot + Vector3(cos(TAU * j / ROUND), 0, sin(TAU * j / ROUND)) * r * f
			p.y = w.surface(p.x, p.z) + 0.10
			st.set_color(Color(1.0, 0.84, 0.58, 0.42 * pow(1.0 - f, 0.8)))
			st.set_normal(Vector3.UP)
			st.add_vertex(p - foot)
	for i in RINGS:
		for j in ROUND:
			var a := i * ROUND + j
			var c := i * ROUND + (j + 1) % ROUND
			for q: int in [a, c, a + ROUND, c, c + ROUND, a + ROUND]:
				st.add_index(q)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	return mi


# ---------------------------------------------------------------- keeping up with the rules
func _raise(q: Works.Thing) -> void:
	var w: World = game.world
	var at := place(q)
	var n := Node3D.new()
	w.add_child(n)
	n.position = w.at(at.x, at.y)
	var d := {"node": n, "level": q.level, "work": q.working(), "world": w, "at": at, "solid": 0.0}
	match q.item:
		"tower":
			d.solid = 1.5
			if q.level:
				n.add_child(_again("tower%d" % q.level, tower.bind(q.level)))
				d.head = _again("camera%d" % q.level, camera.bind(q.level))
				d.head.position.y = TALL[q.level] + 1.5
				if q.level >= 3:
					d.head.add_child(_again("eyes", eyes, true))
				n.add_child(d.head)
		"mast":
			d.solid = 0.5
			if q.level:
				n.add_child(_again("mast", mast.bind(w, false)))
				n.add_child(_again("lamps", mast.bind(w, true), true))
				d.pool = _pool(w, at, Works.level_of(q.item, q.level).range)
				n.add_child(d.pool)
		"lane":
			d.solid = 0.65
			if Cars.has(game.here):  # the booth is there, see World._crossing; only the board in front of it goes
				d.solid = 0.0
			elif q.level:
				n.add_child(_again("lane", lane))
				var s := Label3D.new()
				s.text = "3"
				s.font = game.hud.font
				s.font_size = 96
				s.pixel_size = 0.0036
				s.modulate = TEAL
				s.outline_size = 0
				s.rotation.y = PI / 2
				s.position = Vector3(0.29, 0.62, 0)
				n.add_child(s)
	if q.working():
		var wide := 1.0 if q.item == "lane" else 2.3
		if q.item == "lane" and Cars.has(game.here):
			wide = 1.55
		n.add_child(_again("fence%s" % wide, fence_off.bind(wide)))
		if q.item != "lane":
			var s := _again("supplies", supplies)
			s.position = Vector3(-3.4, 0, 0)
			n.add_child(s)
		var broad := 1.5 if q.item != "lane" else 0.8 if not Cars.has(game.here) else wide - 0.05
		d.poles = _again("poles%s" % broad, scaffold.bind(broad))
		n.add_child(d.poles)
		d.solid = wide
	w._solid(at.x, at.y, d.solid)
	stood[q] = d


func _drop(q: Works.Thing) -> void:
	var d: Dictionary = stood[q]
	var w: World = d.world
	var p := w.at(d.at.x, d.at.y)
	w.solids[Vector2i(floori(p.x / 4), floori(p.z / 4))].erase(Vector3(p.x, p.z, d.solid))
	d.node.queue_free()
	stood.erase(q)


## How high the work is, from the ground to the top.
func _height(q: Works.Thing) -> float:
	match q.item:
		"tower":
			return TALL[mini(q.level + int(q.working()), 3)] + 0.6
		"mast":
			return 8.5
	return 1.6


func tick(dt: float) -> void:
	var w: World = game.world
	_beat += dt
	marks.visible = game.mode == "area" and not game.zooming
	marks.queue_redraw()
	_rehearse(w)
	if not game.here:
		return
	var now: Array = works().things[game.here]
	for q: Works.Thing in stood.keys():
		if stood[q].world == w and not q in now:
			_drop(q)
	for q: Works.Thing in now:
		if q in stood and (stood[q].level != q.level or stood[q].work != q.working()):
			_drop(q)
		if not q in stood:
			_raise(q)
		var d: Dictionary = stood[q]
		if q.working():
			d.poles.scale.y = maxf(0.15, q.done()) * _height(q)
		if "head" in d:
			_aim(q, d, dt)
		if "pool" in d:
			d.pool.visible = w.dark > 0.05
			(d.pool.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(w.dark, w.dark, w.dark)
	_light(w, now)


## The camera sweeps along the fence until it has someone, and then it stays on them.
func _aim(q: Works.Thing, d: Dictionary, dt: float) -> void:
	var to := sin(_beat * 0.35 + q.spot) * 1.1
	var r := _seen_by(q)
	if r:
		var p: Vector2 = r.pos - d.at
		to = atan2(p.y, p.x)
	d.head.rotation.y = lerp_angle(d.head.rotation.y, to, 1.0 - exp(-dt * 3.0))


## The person a tower is following: the nearest one it can see.
func _seen_by(q: Works.Thing) -> Border.Group:
	var best: Border.Group
	if q.item != "tower" or q.level == 0:
		return best
	for g: Border.Group in game.sim.areas[game.here].groups:
		var far: float = place(q).distance_to(g.pos)
		if g.state == "runner" and g.spotted and (not best or far < place(q).distance_to(best.pos)) and works().watches(game.sim, game.here, q, g.pos):
			best = g
	return best


## Real light, so the people under a mast can be seen. A browser gets one lamp, which goes to the mast nearest to where you look.
func _light(w: World, now: Array) -> void:
	var on := now.filter(func(q: Works.Thing) -> bool: return q.item == "mast" and q.level > 0 and w.dark > 0.05)
	if World.simple() and on.size() > 1:
		var here: Vector2 = game.focus if game.mode == "area" else w.uv(game.pos)
		on.sort_custom(func(x: Works.Thing, y: Works.Thing) -> bool: return place(x).distance_to(here) < place(y).distance_to(here))
		on.resize(1)
	var have: Array = lights.get_or_add(w, [])
	while have.size() < on.size():
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.66)
		l.spot_range = 27.0
		l.spot_angle = 70.0
		l.spot_attenuation = 0.7
		l.rotation.x = -PI / 2
		w.add_child(l)
		have.append(l)
	for i in have.size():
		have[i].visible = i < on.size()
		if i < on.size():
			have[i].position = w.at(place(on[i]).x, place(on[i]).y) + Vector3(0, 9.6, 0)
			have[i].light_energy = 10.0 * w.dark


## Behind the loading screen: draw the new kinds of surface once, so the first mast or tower does not stop the game.
func _rehearse(w: World) -> void:
	if game.scenes.warm and not _warm:
		_warm = _pool(w, Vector2(-7, 0.5), 4.0)
		w.add_child(_warm)
		_warm.position = w.at(-7, 0.5)
		_warm.visible = true
		_paints["pool"] = _warm.mesh.surface_get_material(0)  # kept: the shader is thrown away with the last material that uses it
		_warm.add_child(_again("mast", mast.bind(w, false)))
		_warm.add_child(_again("lamps", mast.bind(w, true), true))
		for i in [1, 2, 3]:  # and every shape there is, since the first of each took up to a fifth of a second
			_warm.add_child(_again("tower%d" % i, tower.bind(i)))
			_warm.add_child(_again("camera%d" % i, camera.bind(i)))
		_warm.add_child(_again("eyes", eyes, true))
		_warm.add_child(_again("lane", lane))
		_warm.add_child(_again("supplies", supplies))
		for wide: float in [1.0, 1.55, 2.3]:
			_warm.add_child(_again("fence%s" % wide, fence_off.bind(wide)))
		for broad: float in [0.8, 1.5]:
			_warm.add_child(_again("poles%s" % broad, scaffold.bind(broad)))
	elif _warm and not game.scenes.warm:
		_warm.queue_free()
		_warm = null


# ---------------------------------------------------------------- marks over the area, from above
## Where a place on the ground, and so many meters over it, is on the screen. INF when it is behind you.
func _screen(at: Vector2, up: float) -> Vector2:
	var p: Vector3 = game.world.at(at.x, at.y)
	p.y = game.world.surface(p.x, p.z) + up
	return Vector2.INF if game.cam.is_position_behind(p) else game.cam.unproject_position(p)


## The spot the mouse is on, or -1.
func spot_at(p: Vector2) -> int:
	var best := -1
	var top := 46.0
	for i in Works.SPOTS[game.here].size():
		var q := works().on_spot(game.here, i)
		for up: float in ([0.3] if not q else [0.3, _height(q) * 0.5, _height(q)]):
			var far := _screen(Works.spot_at(game.here, i), up).distance_to(p)
			if far < top:
				top = far
				best = i
	return best


## A circle on the ground. With `sight` it only goes as far as nothing is in the way of a camera or a lamp.
func _ring(at: Vector2, r: float, c: Color, wide := 2.0, dashed := false, fill := 0.0, sight := false) -> void:
	const N := 72
	var last := Vector2.INF
	var mid := _screen(at, 0.3)
	for i in N + 1:
		var way := Vector2.from_angle(TAU * i / N)
		var p := _screen(at + way * (Sight.reach(game.here, at, at + way, r) if sight else r), 0.3)
		if last != Vector2.INF and p != Vector2.INF:
			if fill and mid != Vector2.INF:
				var f := Color(c, fill)
				marks.draw_primitive(PackedVector2Array([mid, last, p]), PackedColorArray([f, f, f]), PackedVector2Array())
			if not dashed or i % 2:
				marks.draw_line(last, p, c, wide, true)
		last = p


## A small sign above a place, with a bar under the words when bar is 0 to 1.
func _chip(p: Vector2, s: String, back: Color, ink: Color, used: Array[Rect2], bar := -1.0) -> void:
	var font: Font = game.hud.font
	var size := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var r := Rect2(p + Vector2(-size.x / 2 - 8, -26), Vector2(size.x + 16, 22 if bar < 0 else 28))
	if not Rect2(Vector2.ZERO, marks.size).has_point(p):
		return
	r.position.x = clampf(r.position.x, 6.0, marks.size.x - r.size.x - 6.0)
	while used.any(func(o: Rect2) -> bool: return o.intersects(r)):
		r.position.y -= 6
	var shop: Shop = game.desk.shop
	if r.position.y < Desk.TOP or shop.visible and r.intersects(shop.get_global_rect()):
		return  # not through a panel
	used.append(r)
	marks.draw_rect(r, back)
	marks.draw_string(font, r.position + Vector2(8, 16), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
	if bar >= 0:
		marks.draw_rect(Rect2(r.position + Vector2(8, 21), Vector2(r.size.x - 16, 3)), Color(1, 1, 1, 0.2))
		marks.draw_rect(Rect2(r.position + Vector2(8, 21), Vector2((r.size.x - 16) * bar, 3)), Desk.AMBER)


## Game time in words.
static func hours(sec: float) -> String:
	var m := ceili(sec / Border.HOUR * 60.0)
	return "%d min" % m if m < 60 else "%d h %02d" % [m / 60, m % 60]


func _draw_marks() -> void:
	if not game.here or not game.ready_:
		return
	var shop: Shop = game.desk.shop
	var used: Array[Rect2] = []
	var k: String = game.here
	var mouse := marks.get_local_mouse_position()
	var hover := spot_at(mouse) if shop.visible and not game.auto and not shop.get_global_rect().has_point(mouse) else -1
	if shop.visible:
		for i in Works.SPOTS[k].size():  # every ring before the first word, so no line runs through one
			if not works().on_spot(k, i):
				var on: bool = i == shop.spot or i == hover
				var closed: bool = Works.SPOTS[k][i].has("later")
				_ring(Works.spot_at(k, i), 1.7, Desk.AMBER if on else Color(Desk.PAPER, 0.5 if closed else 1.0), 3.0 if on else 2.0, closed, 0.35 if on else (0.0 if closed else 0.15))
		for q: Works.Thing in works().things[k]:
			if q.spot >= 0 and q.level and q.spot != shop.spot:
				_ring(place(q), works().reach(q, game.sim.dark(), works().clear_for(game.sim, k, q.item)), Color(Desk.TEAL if q.item == "tower" else Desk.AMBER, 0.55), 1.5, false, 0.0, true)
		var at := shop.spot if shop.spot >= 0 else hover
		if at >= 0:
			_show_range(k, at, shop, used)
	var area: Border.Area = game.sim.areas[k]
	var n := Cars.waiting(area)
	if n and Cars.has(k):  # over the queue, a little behind the booths
		var p := _screen(Vector2(14.0, Cars.AT[k].lanes[0]), 3.0)
		if p != Vector2.INF:
			_chip(p, "%d car%s waiting" % [n, "" if n == 1 else "s"], Color(Desk.INK, 0.82), Desk.AMBER if area.waiting() > 9 else Desk.PAPER, used)
	for i in Works.SPOTS[k].size():
		var at := Works.spot_at(k, i)
		var q := works().on_spot(k, i)
		var on: bool = i == shop.spot or i == hover
		var back := Color(Desk.AMBER, 0.95) if on else Color(Desk.INK, 0.82)
		var ink := Desk.INK if on else Desk.PAPER
		if q:
			if not (shop.visible or q.working()):
				continue
			var top := _screen(at, _height(q) + 1.6)
			if top != Vector2.INF:
				var what: String = Works.ITEMS[q.item].name
				if q.item == "tower" and q.level:
					what += " %d" % q.level
				if q.working():
					what += ", %s left" % hours(q.left)
				_chip(top, "%s  %s" % [Works.LETTERS[i], what], back, ink, used, q.done() if q.working() else -1.0)
		elif shop.visible:
			var p := _screen(at, 0.6)
			if p != Vector2.INF:
				_chip(p, Works.LETTERS[i], back, ink, used)
	for q: Works.Thing in works().things[k]:
		if q.spot < 0 and q.working():
			var p := _screen(place(q), 3.4)
			if p != Vector2.INF:
				_chip(p, "%s, %s left" % [Works.ITEMS[q.item].name, hours(q.left)], Color(Desk.INK, 0.82), Desk.PAPER, used, q.done())
	_draw_spotted(k)


## How far it sees or lights from here: the whole circle, and inside it what is left of that at night.
func _show_range(k: String, i: int, shop: Shop, used: Array[Rect2]) -> void:
	var q := works().on_spot(k, i)
	var item: String = q.item if q else shop.item()
	var l := Works.level_of(item, maxi(1, q.level) if q else 1)
	var at := Works.spot_at(k, i)
	var c := Desk.TEAL if item == "tower" else Desk.AMBER
	var far: float = l.range * works().clear_for(game.sim, k, item)  # fog and dust make it smaller
	_ring(at, far, c, 3.0, false, 0.10, true)
	var say := func(r: float, s: String) -> void:
		var p := _screen(at + Vector2(Sight.reach(k, at, at + Vector2(1, 0), r), 0), 0.3)
		if p != Vector2.INF:
			_chip(p + Vector2(0, 13), s, Color(Desk.INK, 0.82), c, used)
	if item == "tower" and l.dark < 1.0:
		_ring(at, far * l.dark, c, 2.0, true, 0.0, true)
		say.call(far * l.dark, "%d m at night" % roundi(far * l.dark))
		say.call(far, "%d m by day" % roundi(far))
	else:
		say.call(far, "%d m %s" % [roundi(far), "day and night" if item == "tower" else "of light"])


## Someone a camera has seen: a line from the tower, a ring, and an arrow at the edge when they are out of the picture.
func _draw_spotted(k: String) -> void:
	var font: Font = game.hud.font
	for g: Border.Group in game.sim.areas[k].groups:
		if g.state != "runner" or not g.spotted:
			continue
		var p := _screen(g.pos, 1.0)
		if p == Vector2.INF:
			continue
		var beat := fmod(_beat, 1.2) / 1.2
		for q: Works.Thing in works().things[k]:
			if _seen_by(q) == g:
				var from := _screen(place(q), TALL[q.level] + 1.5)
				if from != Vector2.INF:
					marks.draw_dashed_line(from, p, Color(Desk.RED, 0.85), 2.0, 9.0)
		var room := Rect2(Vector2(360, Desk.TOP + 70), marks.size - Vector2(400, Desk.TOP + 130))
		if room.has_point(p):
			marks.draw_arc(p, 16 + beat * 8, 0, TAU, 40, Color(Desk.RED, 1.0 - beat), 3.0, true)
			marks.draw_arc(p, 16, 0, TAU, 40, Desk.RED, 2.5, true)
			continue
		var e := p.clamp(room.position, room.end)
		var way := (p - e).normalized()
		marks.draw_colored_polygon(PackedVector2Array([e + way * 16, e + way.orthogonal() * 9, e - way.orthogonal() * 9]), Desk.RED)
		var s := "On camera"
		var wide := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var at := e - way * 14 - Vector2(wide / 2 + way.x * wide / 2, -5)
		marks.draw_rect(Rect2(at + Vector2(-7, -16), Vector2(wide + 14, 22)), Color(Desk.INK, 0.82))
		marks.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Desk.RED)
