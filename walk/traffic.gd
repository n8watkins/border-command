class_name Traffic
extends Node3D
## The cars as you see them, with the barriers, the car gate, their lights and the people sitting in them. The rules are in cars.gd.
## All cars of a kind are one draw: near ones with an inside and wheels that turn, far ones simple. Nothing here has a real lamp.

const NEAR := 42.0  # from here on a car is its simple version, and nobody is drawn in it
const ROOM := 48  # cars of one kind, at most
const PAINTS := [Color(0.80, 0.80, 0.78), Color(0.55, 0.57, 0.59), Color(0.27, 0.29, 0.31), Color(0.09, 0.09, 0.10), Color(0.47, 0.09, 0.07), Color(0.13, 0.23, 0.40), Color(0.62, 0.53, 0.40), Color(0.19, 0.29, 0.25)]
const BASE := {"wheel_a": 0.315, "wheel_b": 0.36, "wheel_c": 0.315}  # how large each wheel was made
const SIT := 0.05  # how far the hips are over the cushion

var game: Node3D
var sets := {}  # name -> MultiMeshInstance3D
var lamps := {}  # kind -> [headlight, tail light] on the right side, as the car sees it
var at := {}  # car id -> its Transform3D now
var state := {}  # car id -> {"window": how far down, "dip": how far the nose goes down, "speed", "seen"}
var set_up := ""  # the area the barriers stand in
var things: Node3D
var arms: Array[MeshInstance3D] = []
var leaves: Array = []  # [node, open place, closed place, which gate]
var signs: Array[Label3D] = []
var board: MeshInstance3D
var out_gate := 0.0
var parked: Array[Cars.Car] = []  # cars nobody in the rules knows about, only for looking at them
var _count := {}
var _box := AABB()


func build(g: Node3D) -> void:
	game = g
	var scene: Node = load("res://models/cars.glb").instantiate()
	var parts := {}
	for n: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		parts[String(n.name)] = n.mesh
	scene.free()
	var skin := ShaderMaterial.new()
	skin.shader = load("res://shaders/car.gdshader")
	skin.set_shader_parameter("noise_t", game.world.tex("noise.png"))
	skin.set_shader_parameter("paints", PackedColorArray(PAINTS))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.10, 0.13, 0.14, 0.36)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.8
	for kind: String in Cars.SIZE:
		lamps[kind] = [_middle(parts[kind + "_body"], "head"), _middle(parts[kind + "_body"], "tail")]
		_many(kind + "_body", _one(parts[kind + "_body"], skin), true)
		_many(kind + "_far", _one(parts[kind + "_far"], skin), not World.simple())
		_many(kind + "_glass", _one(parts[kind + "_glass"], glass), false)
		_many(kind + "_window", _one(parts[kind + "_window"], glass), false)
	for w: String in BASE:
		_many(w, _one(parts[w], skin), not World.simple())
	var beam := ShaderMaterial.new()
	beam.shader = load("res://shaders/beam.gdshader")
	_many("beam", _fan(beam), false, true)
	var glare: ShaderMaterial = beam.duplicate()
	glare.set_shader_parameter("glare", 1.0)
	var q := QuadMesh.new()
	q.material = glare
	_many("glare", q, false, true)
	var dim := StandardMaterial3D.new()  # what a car takes away of the light under it
	dim.albedo_texture = _soft()
	dim.albedo_color = Color(0, 0, 0, 0.62)
	dim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var under := PlaneMesh.new()
	under.size = Vector2.ONE
	under.material = dim
	_many("under", under, false)


static func _soft() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_SQUARE
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	t.gradient = g
	return t


## Where the light on the ground falls: from the bumper on, wider with the distance.
static func _fan(m: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	for i in 9:
		var f := i / 8.0
		for x: float in [-1.0, 1.0]:
			st.set_uv(Vector2(0.5 + x * 0.5, f))
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3(x * lerpf(1.3, 4.2, f), 0.05 + 0.05 * f, -f * 17.0))
	for i in 8:
		for k: int in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + k)
	return st.commit()


## The middle of a lamp on the right side.
static func _middle(mesh: Mesh, part: String) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_name == part:
			for p: Vector3 in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				if p.x > 0.35:
					sum += p
					n += 1
	return sum / maxi(1, n)


## All surfaces of a model as one, with what each face is kept in the alpha of its color.
static func _one(mesh: Mesh, m: Material) -> Mesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var part := maxf(0.0, ["paint", "trim", "head", "tail"].find(mesh.surface_get_material(i).resource_name) / 3.0)
		var from := v.size()
		v.append_array(a[Mesh.ARRAY_VERTEX])
		n.append_array(a[Mesh.ARRAY_NORMAL])
		for q: Color in a[Mesh.ARRAY_COLOR]:
			c.append(Color(q.r, q.g, q.b, part))
		for k: int in a[Mesh.ARRAY_INDEX]:
			ix.append(k + from)
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = v
	all[Mesh.ARRAY_NORMAL] = n
	all[Mesh.ARRAY_COLOR] = c
	all[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	out.surface_set_material(0, m)
	return out


func _many(name_: String, mesh: Mesh, shadow: bool, color := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = color
	mm.use_custom_data = not color
	mm.mesh = mesh
	mm.instance_count = ROOM * (4 if name_.begins_with("wheel") or name_ == "glare" else 1)
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	sets[name_] = n


func _add(name_: String, t: Transform3D, what := Color.BLACK) -> void:
	var mm: MultiMesh = sets[name_].multimesh
	var i: int = _count.get(name_, 0)
	if i >= mm.instance_count:
		return
	mm.set_instance_transform(i, t)
	if mm.use_colors:
		mm.set_instance_color(i, what)
	else:
		mm.set_instance_custom_data(i, what)
	_count[name_] = i + 1


# ---------------------------------------------------------------- the crossing
func _stage(w: World) -> void:
	set_up = w.area
	if things:
		things.queue_free()
		things = null
	arms.clear()
	leaves.clear()
	signs.clear()
	if not Cars.has(w.area):
		return
	var q: Dictionary = Cars.AT[w.area]
	things = Node3D.new()
	add_child(things)
	for i in 3:
		var v: float = q.lanes[i]
		arms.append(_thing(w, "crossing", "arm", Vector2(-5.38, v - 2.76), 1.0))
		var s := Label3D.new()
		s.font = game.hud.font
		s.font_size = 96
		s.pixel_size = 0.0040
		s.outline_size = 0
		s.rotation.y = PI / 2
		s.position = w.at(0, v) + Vector3(2.79, 5.45, 0)
		things.add_child(s)
		signs.append(s)
	board = _thing(w, "crossing", "closed", Vector2(4.2, q.lanes[2]))
	for i in 2:
		var g: Vector2 = q.gate[i]
		var n := 4 if i == 0 else 1
		var wide := (g.y - g.x) / n
		for k in n:
			var shut := g.x + wide * (k + 0.5)
			# each half slides behind the fence beside it, one leaf in front of the other
			var low := k * 2 < n
			var open := g.x - wide * 0.5 - 0.1 if low else g.y + wide * 0.5 + 0.1
			var u := 0.24 + 0.16 * (k if low else n - 1 - k)
			var leaf := _thing(w, "gatehouse", "leaf", Vector2(u, shut))
			leaf.scale.z = wide / 4.7
			leaves.append([leaf, Vector2(u, open), Vector2(u, shut), i])


func _thing(w: World, file: String, name_: String, p: Vector2, up := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = w.model(file)[name_]
	n.position = w.at(p.x, p.y) + Vector3(0, up, 0)
	things.add_child(n)
	return n


# ---------------------------------------------------------------- every frame
## Where a car is drawn: between its last two steps, its axles on the ground. With how far it rolled and how its wheels are turned.
func _lay(w: World, c: Cars.Car) -> Array:
	var f := clampf(game.sim._left / Border.STEP, 0.0, 1.0)
	var axle: Vector2 = c.axle
	var dir: Vector2 = c.dir
	var rolled := c.rolled
	var turn := c.turn
	if c.last and c.last[0].distance_to(axle) < 4.0:
		axle = c.last[0].lerp(axle, f)
		dir = c.last[1].lerp(dir, f).normalized()
		rolled = lerpf(c.last[2], rolled, f)
		turn = lerpf(c.last[3], turn, f)
	return [stand(w, c.size(), axle, dir), rolled, turn]


## A vehicle of this size on the ground, with its rear axle here.
static func stand(w: World, s: Dictionary, axle: Vector2, dir: Vector2) -> Transform3D:
	var mid: Vector2 = axle - dir * s.axles[1]
	var side := Vector2(dir.y, -dir.x) * float(s.track)
	var ahead: Vector2 = mid + dir * s.axles[0]
	var front := w.at(ahead.x, ahead.y)
	var back := w.at(axle.x, axle.y)
	var right := w.at(mid.x + side.x, mid.y + side.y)
	var left := w.at(mid.x - side.x, mid.y - side.y)
	var z := (back - front).normalized()
	var x := (right - left).normalized()
	var y := z.cross(x).normalized()
	x = y.cross(z)
	return Transform3D(Basis(x, y, z), back.lerp(front, -s.axles[1] / (s.axles[0] - s.axles[1])))


func sync(dt: float) -> void:
	var w: World = game.world
	if set_up != w.area:
		_stage(w)
	visible = Cars.has(w.area)
	at.clear()
	if not visible:
		return
	var a: Border.Area = game.sim.areas[w.area]
	_barriers(w, a, dt)
	_count.clear()
	var cam: Vector3 = game.cam.position
	var on := clampf(maxf(w.dark * 1.6, w.gloom * 1.3) - 0.25, 0.0, 1.0)
	_box = AABB(w.at(0, -18), Vector3.ZERO)
	for c: Cars.Car in a.cars + parked:
		var q := _lay(w, c)
		var t: Transform3D = q[0]
		var s: Dictionary = c.size()
		_box = _box.expand(t.origin)
		var st: Dictionary = state.get_or_add(c.id, {"window": 0.0, "dip": 0.0, "speed": c.speed, "seen": 0})
		st.seen = Engine.get_process_frames()
		if dt > 0.0:
			var push_ := clampf((c.speed - st.speed) / dt, -6.0, 3.0)
			st.speed = c.speed
			st.dip = lerpf(st.dip, push_ * 0.0035, 1.0 - exp(-dt * 5.0))
		var ground := t
		t.basis = t.basis * Basis(Vector3.RIGHT, st.dip)
		at[c.id] = t
		var look := Color(c.color, 1.0 if c.brake else 0.0, on, fmod(c.id * 0.37, 1.0))
		if near(c):
			_add(c.kind + "_body", t, look)
			_add(c.kind + "_glass", t)
			var open := c.window > 0.0 or c.group != null and (c.phase == "lane" and c.plan == "" and c.nose().x < 1.2 or c.group.talking)
			st.window = move_toward(st.window, 1.0 if open else 0.0, dt * 0.55)
			if st.window < 0.99:
				_add(c.kind + "_window", t * Transform3D(Basis(), Vector3(0.012 * st.window, -s.drop * st.window, 0)))
			_wheels(s, ground, q[1], q[2], look)
		else:
			_add(c.kind + "_far", t, look)
		if t.origin.distance_to(cam) < 90.0:
			_add("under", ground * Transform3D(Basis().scaled(Vector3(s.wide * 1.22, 1, s.len * 1.06)), Vector3(0, 0.035, 0)))
		if on > 0.0:
			_add("beam", ground * Transform3D(Basis(), Vector3(0, 0, -s.len / 2 - 0.1)), Color(1.0, 0.88, 0.66, 0.42 * on))
		if on > 0.0 or c.brake:
			_glare(c, t, cam, on)
	_box = _box.grow(20.0)
	for name_: String in sets:
		var n: MultiMeshInstance3D = sets[name_]
		var i: int = _count.get(name_, 0)
		n.visible = i > 0
		n.multimesh.visible_instance_count = i
		n.custom_aabb = _box
	for id: int in state.keys():
		if state[id].seen < Engine.get_process_frames() - 600:
			state.erase(id)


func _wheels(s: Dictionary, ground: Transform3D, rolled: float, turn: float, look: Color) -> void:
	var k: float = s.wheel / BASE[s.wheels]
	for i in 4:
		var left := i % 2 == 0
		var spin := Basis(Vector3.RIGHT, fmod(-rolled / s.wheel, TAU))
		if i < 2:
			spin = Basis(Vector3.UP, turn) * spin
		if left:
			spin = spin * Basis(Vector3.UP, PI)
		_add(s.wheels, ground * Transform3D(spin.scaled_local(Vector3(k, k, k)), Vector3(-s.track if left else s.track, s.wheel, -s.axles[i / 2])), look)


func _glare(c: Cars.Car, t: Transform3D, cam: Vector3, on: float) -> void:
	var fwd := -t.basis.z
	for i in 2:
		var lamp: Vector3 = lamps[c.kind][i]
		for side: float in [-1.0, 1.0]:
			var p := t * Vector3(lamp.x * side, lamp.y, lamp.z)
			var facing := maxf(0.0, (cam - p).normalized().dot(fwd if i == 0 else -fwd))
			var power := on * pow(facing, 3.0) if i == 0 else (0.30 * on + (0.55 if c.brake else 0.0)) * pow(facing, 1.2) * lerpf(0.25, 1.0, on)
			if power > 0.02:
				var size := 1.15 if i == 0 else 0.55
				_add("glare", Transform3D(Basis().scaled(Vector3(size, size, size)), p), Color(1.0, 0.86, 0.62, power) if i == 0 else Color(1.0, 0.05, 0.02, power))


func _barriers(w: World, a: Border.Area, dt: float) -> void:
	var cars: Cars = game.sim.cars
	var bought: int = game.sim.works.lanes(a.key)
	for i in 3:
		arms[i].rotation.x = 1.45 * smoothstep(0.0, 1.0, cars.arms[a.key][i])
		var open: bool = a.open and i < bought
		signs[i].text = "%d   %s" % [i + 1, "OPEN" if open else "CLOSED"]
		signs[i].modulate = Color(0.45, 0.95, 0.60) if open else Color(1.0, 0.42, 0.34)
	board.visible = bought < 3
	var leaving := a.cars.any(func(c: Cars.Car) -> bool: return c.mid().y < -30.0 and c.mid().x > -34.0 and c.mid().x < 8.0 and c.dir.x > 0.3)
	out_gate = move_toward(out_gate, 1.0 if leaving else 0.0, dt * 0.45)
	for q: Array in leaves:
		var f: float = smoothstep(0.0, 1.0, cars.gates[a.key] if q[3] == 0 else out_gate)
		var p: Vector2 = q[2].lerp(q[1], f)
		q[0].position = w.at(p.x, p.y)
		q[0].position.y = w.at(0, q[2].y).y


## For a picture: one of every kind side by side in the open, or only one of them, each with a person beside it.
## what is "cars" and a kind or "all", and after that a color, for example "cars pickup 5".
func stage(what: String, u: float, v: float) -> void:
	parked.clear()
	var word := what.split(" ")
	var kinds: Array = Cars.SIZE.keys() if word[1] == "all" else [word[1]]
	for i in kinds.size():
		var c := Cars.Car.new()
		c.id = -1 - i
		c.kind = kinds[i]
		c.color = int(word[2]) if word.size() > 2 else [1, 5, 2, 0, 6, 4][i]
		c.dir = Vector2(-1, 0).rotated(deg_to_rad(float(word[3]) if word.size() > 3 else 0.0))
		c.axle = Vector2(u, v + 3.6 * i) + c.dir * c.size().axles[1]
		c.phase = "bay"
		c.turn = 0.35
		c.window = 1.0
		parked.append(c)
		var p := Person.new()
		add_child(p)
		p.setup(["worker", "mother", "youth2", "worker2", "mother2", "elder"][i], i in [1, 4])
		var at_ := c.place(-c.size().wide / 2 - 0.55, 0.9)
		p.track(0.0, game.world.at(at_.x, at_.y), atan2(-c.dir.x, c.dir.y) - 0.5, 0.0, "")


# ---------------------------------------------------------------- people in cars, called from folk.gd
func near(c: Cars.Car) -> bool:
	if not c.id in at:
		return false
	var far := NEAR * (0.7 if World.simple() else 1.0) * (74.0 / maxf(game.cam.fov, 20.0) if game.mode == "ground" else 1.3)
	return at[c.id].origin.distance_to(game.cam.position) < far


## Which seat: the driver, someone beside them, and children in the back.
static func place(g: Border.Group, i: int) -> int:
	return 0 if i == 0 else (2 if g.looks[i] == "child" else 1)


## Put a body in its seat.
func sit(p: Person, c: Cars.Car, seat: int) -> void:
	seat_in(p, at[c.id], c.size(), seat)


static func seat_in(p: Person, t: Transform3D, size: Dictionary, seat: int) -> void:
	var s: Array = size.seats[seat]
	var hips := 0.8952 * p.sk.motion_scale
	t = t * Transform3D(Basis(), Vector3(s[0], s[2] + SIT - hips, -s[1] + 0.03))
	p.position = t.origin
	p.heading = t.basis.get_euler().y
	p.fresh = false
	p.set_meta("hips", hips)
	p.set_meta("sill", size.window[1] - s[2] - SIT + hips)  # how high the bottom of the window is, from where the body stands
	p.set_meta("door", size.wide / 2 + s[0])  # and how far to the left it is


## What someone sitting in a car does with their hands.
func act(g: Border.Group, i: int) -> String:
	if g.state == "down":
		return "slump"
	if i > 0:
		return "ride"
	if g.talking:
		return "sill" if g.asked or game.sheet.on else "hand"
	return "hand" if g.state == "check" and g.t < 5.0 else "drive"


## You cannot walk through a car. p is (x, z) in the world.
func push(p: Vector2) -> Vector2:
	if not visible:
		return p
	for c: Cars.Car in game.sim.areas[game.world.area].cars:
		if not c.id in at:
			continue
		var t: Transform3D = at[c.id]
		var l := t.affine_inverse() * Vector3(p.x, t.origin.y, p.y)
		var s: Dictionary = c.size()
		var over := Vector2(s.wide / 2 + 0.36 - absf(l.x), s.len / 2 + 0.36 - absf(l.z))
		if over.x <= 0.0 or over.y <= 0.0:
			continue
		if over.x < over.y:
			l.x += over.x * (signf(l.x) if l.x else 1.0)
		else:
			l.z += over.y * (signf(l.z) if l.z else 1.0)
		var out := t * l
		p = Vector2(out.x, out.z)
	return p


## The opening in the fence at this place along it that you can go through now, as (from, to). (0, 0) when there is none.
func way_out(v: float) -> Vector2:
	if absf(v) < 4.3:
		return Vector2(-4.25, 4.25) if game.world.leaf_at > 0.9 else Vector2.ZERO
	if visible:
		for i in 2:
			var g: Vector2 = Cars.AT[game.world.area].gate[i]
			if v > g.x and v < g.y and (game.sim.cars.gates[game.world.area] if i == 0 else out_gate) > 0.9:
				return g + Vector2(0.3, -0.3)
	return Vector2.ZERO
