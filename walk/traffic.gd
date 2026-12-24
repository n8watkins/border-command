class_name Traffic
extends Node3D
## The cars as you see them, with the barriers, the car gate, their lights and the people sitting in them. The rules are in cars.gd.
## All cars of a kind are one draw at each of three distances: the few next to you with an inside, glass, a door that opens and
## people in them; then one closed shape; then the same with very few faces. A car that stands still costs nothing in a frame.

const FULL := 34.0  # at most this far away a car has its inside
const MID := 62.0  # and from here on it has very few faces
const ROOM := 48  # cars of one kind, at most
const PAINTS := [Vector3(0.66, 0.66, 0.64), Vector3(0.33, 0.34, 0.35), Vector3(0.085, 0.09, 0.095), Vector3(0.006, 0.006, 0.007), Vector3(0.185, 0.005, 0.008), Vector3(0.008, 0.026, 0.105), Vector3(0.36, 0.29, 0.20), Vector3(0.028, 0.030, 0.034)]  # white, silver, gray, black, dark red, dark blue, beige, charcoal
const WEAR := {"sedan": 0.30, "compact": 0.42, "suv": 0.36, "pickup": 0.58, "van": 0.46, "old": 1.0}
const PARTS := ["body", "lamp", "wheel", "plain", "plate", "dark", "glass", "spare"]
const TILE_LAMP := [0.0, 0.0, 1.0 / 3.0, 0.5]  # where the lamps are in tex/car_parts.png
const SIT := 0.05  # how far the hips are over the cushion

var game: Node3D
var sets := {}  # name -> MultiMeshInstance3D
var lamps := {}  # kind -> [headlight, tail light] on the right side, as the car sees it
var at := {}  # car id -> its Transform3D now
var state := {}  # car id -> how it is drawn: {"window": how far down, "door": how far open, "dip": how far the nose goes down, "level": 0 full, 1, 2, ...}
var drawn := 0  # how often the cars had to be laid out again, for the tests
var set_up := ""  # the area the barriers stand in
var things: Node3D
var arms: Array[MeshInstance3D] = []
var leaves: Array = []  # [node, open place, closed place, which gate]
var signs: Array[Label3D] = []
var boards: Array[Node3D] = []  # what each of them hangs on
var board: MeshInstance3D
var out_gate := 0.0
var parked: Array[Cars.Car] = []  # cars nobody in the rules knows about, only for looking at them
var _posed: Array[Person] = []  # the people beside them
var shiny: Array[ShaderMaterial] = []  # everything that mirrors the sky
var _count := {}
var _box := AABB()
var _on := 0.0  # how bright the lamps are
var _faced := Vector3.ZERO  # the way you looked when the near cars were chosen
var _sorted := 0.0  # seconds until the distances are looked at again
var _known := 0


func build(g: Node3D) -> void:
	game = g
	var scene: Node = load("res://models/cars.glb").instantiate()
	var parts := {}
	for n: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		parts[String(n.name)] = n.mesh
	scene.free()
	var noise: Texture2D = game.world.tex("noise.png")
	for kind: String in Cars.SIZE:
		var size: Dictionary = Cars.SIZE[kind]
		lamps[kind] = [_middle(parts[kind + "_body"], -1.0), _middle(parts[kind + "_body"], 1.0)]
		var skin := ShaderMaterial.new()
		skin.shader = load("res://shaders/car.gdshader")
		skin.set_shader_parameter("noise_t", noise)
		skin.set_shader_parameter("paints", PackedVector3Array(PAINTS))
		skin.set_shader_parameter("skin", game.world.tex("car_%s.png" % kind))
		skin.set_shader_parameter("parts", game.world.tex("car_parts.png"))
		skin.set_shader_parameter("axles", Vector4(-size.axles[0], -size.axles[1], size.wheel, size.track))
		skin.set_shader_parameter("wear", WEAR[kind])
		skin.set_shader_parameter("seats", Vector4(absf(size.seats[0][0]), size.seats[0][2], -size.seats[0][1], -size.seats[-1][1]))
		skin.set_shader_parameter("sky_t", game.world.tex("car_sky.png"))
		var glass := ShaderMaterial.new()
		glass.shader = load("res://shaders/car_glass.gdshader")
		glass.set_shader_parameter("noise_t", noise)
		glass.set_shader_parameter("wear", WEAR[kind])
		glass.set_shader_parameter("sky_t", game.world.tex("car_sky.png"))
		shiny.append_array([skin, glass])
		for part: String in ["body", "door", "mid", "far"]:
			_many(kind + "_" + part, _one(parts[kind + "_" + part], skin, size.tire), part != "far")
		for part: String in ["glass", "pane"]:
			_many(kind + "_" + part, _one(parts[kind + "_" + part], glass, size.tire), false)
	var beam := ShaderMaterial.new()
	beam.shader = load("res://shaders/beam.gdshader")
	_many("beam", _fan(beam), false, true)
	var glare: ShaderMaterial = beam.duplicate()
	glare.set_shader_parameter("glare", 1.0)
	var q := QuadMesh.new()
	q.material = glare
	_many("glare", q, false, true)
	var dim := ShaderMaterial.new()  # what a car takes away of the light under it
	dim.shader = load("res://shaders/car_shade.gdshader")
	var under := PlaneMesh.new()
	under.size = Vector2.ONE
	under.material = dim
	_many("under", under, false)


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


## The middle of a lamp on the right side, in front (-1) or behind (1).
static func _middle(mesh: Mesh, end: float) -> Vector3:
	var box := AABB()
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_name == "lamp":
			for p: Vector3 in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				if p.x > 0.35 and p.y > 0.56 and p.z * end > 1.0:
					box = box.expand(p) if box.position else AABB(p, Vector3.ZERO)
	return box.get_center()


## All surfaces of a model as one, with what each face is kept in the alpha of its color.
static func _one(mesh: Mesh, m: Material, tire: Array) -> Mesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var what: String = mesh.surface_get_material(i).resource_name
		var part := PARTS.find(what) / 7.0
		var tile: Array = TILE_LAMP if what == "lamp" else (tire if what in ["wheel", "spare"] else [0.0, 0.0, 1.0, 1.0])
		var from := v.size()
		v.append_array(a[Mesh.ARRAY_VERTEX])
		n.append_array(a[Mesh.ARRAY_NORMAL])
		for q: Color in a[Mesh.ARRAY_COLOR]:
			c.append(Color(q.r, q.g, q.b, part))
		for q: Vector2 in a[Mesh.ARRAY_TEX_UV]:
			uv.append(Vector2(tile[0] + q.x * tile[2], tile[1] + q.y * tile[3]))
		for k: int in a[Mesh.ARRAY_INDEX]:
			ix.append(k + from)
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = v
	all[Mesh.ARRAY_NORMAL] = n
	all[Mesh.ARRAY_COLOR] = c
	all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	out.surface_set_material(0, m)
	return out


func _many(name_: String, mesh: Mesh, shadow: bool, color := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true  # without them the browser's renderer loses the colors of the faces when there is custom data
	mm.use_custom_data = not color
	mm.mesh = mesh
	mm.instance_count = ROOM * (6 if name_ in ["glare", "under"] else 1)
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
	mm.set_instance_color(i, Color.WHITE if mm.use_custom_data else what)
	if mm.use_custom_data:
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
	boards.clear()
	if not Cars.has(w.area):
		return
	var q: Dictionary = Cars.AT[w.area]
	things = Node3D.new()
	add_child(things)
	var middle: float = q.lanes[1] - 0.1
	var plate := BoxMesh.new()
	plate.size = Vector3(0.12, 0.86, 2.6)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.012, 0.014, 0.016)
	plate.material = dark
	for i in 3:
		var v: float = q.lanes[i]
		arms.append(_thing(w, "crossing", "arm", Vector2(-5.38, v - 2.76), 1.0))
		var s := Label3D.new()
		s.font = game.hud.font
		s.font_size = 96
		s.pixel_size = 0.0046
		s.outline_size = 0
		s.rotation.y = PI / 2
		var on := w.at(0, middle) + Vector3(0, 0, middle - v)  # the canopy is straight, the fence is not
		var back := MeshInstance3D.new()
		back.mesh = plate
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hung := Node3D.new()
		hung.position = on + Vector3(2.76, 5.55, 0)
		hung.add_child(back)
		s.position = Vector3(0.08, 0, 0)
		hung.add_child(s)
		things.add_child(hung)
		boards.append(hung)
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
		_known = -1
	visible = Cars.has(w.area)
	if not visible:
		at.clear()
		state.clear()  # or a car that stands still would think it is laid out already
		return
	var a: Border.Area = game.sim.areas[w.area]
	_barriers(w, a, dt)
	var cars: Array[Cars.Car] = a.cars + parked
	var ride: Patrol.Ride = game.sim.patrol.of(w.area)
	if ride:
		cars.append(ride.car)
	var on := clampf(maxf(w.dark * 1.6, w.gloom * 1.3) - 0.25, 0.0, 1.0)
	var new_ := cars.size() != _known or absf(on - _on) > 0.02 or (on != _on and on in [0.0, 1.0])
	_known = cars.size()
	if new_:
		_on = on
		var sky := lerpf(1.0, 0.035, clampf(w.dark, 0.0, 1.0)) * lerpf(1.0, 0.45, clampf(w.gloom, 0.0, 1.0))
		for m in shiny:
			m.set_shader_parameter("daylight", Vector3(sky, sky, sky))
	for c in cars:
		new_ = _move(w, c, dt) or new_
	_sorted -= dt
	if _sorted <= 0.0 or new_ and _sorted < 0.1 or _faced.dot(-game.cam.global_basis.z) < 0.97:  # you turned around
		_sorted = 0.25
		new_ = _levels(cars) or new_
	if new_:
		_draw_all(w, cars)
	if state.size() > cars.size() + 8:
		var here := {}
		for c in cars:
			here[c.id] = true
		for id: int in state.keys():
			if not id in here:
				state.erase(id)
				at.erase(id)


## Lay everything out again, because something about the lights changed.
func stir() -> void:
	_known = -1


## One car a frame on. False when it looks the way it did.
func _move(w: World, c: Cars.Car, dt: float) -> bool:
	var st: Dictionary = state.get_or_add(c.id, {"window": 0.0, "door": 0.0, "dip": 0.0, "speed": c.speed, "level": 2, "calm": false, "brake": false})
	var s: Dictionary = c.size()
	var down := 1.0 if c.window > 0.0 or c.group != null and (c.phase == "lane" and c.plan == "" and c.nose().x < 1.2 or c.group.talking) else 0.0
	var ajar := 1.0 if c.open > 0.0 else 0.0
	var new_: bool = st.window != down or st.door != ajar or st.brake != c.brake
	st.window = move_toward(st.window, down, dt * 0.55)
	st.door = move_toward(st.door, ajar, dt * 1.3)
	st.brake = c.brake
	if st.calm and c.speed == 0.0 and c.axle == st.axle and c.dir == st.dir:
		return new_
	var q := _lay(w, c)
	st.ground = q[0]
	st.roll = fmod(-q[1] / s.wheel, TAU)
	st.turn = q[2]
	if dt > 0.0:
		var push_ := clampf((c.speed - st.speed) / dt, -6.0, 3.0)
		st.speed = c.speed
		st.dip = lerpf(st.dip, push_ * 0.0035, 1.0 - exp(-dt * 5.0))
	st.axle = c.axle
	st.dir = c.dir
	st.calm = c.speed == 0.0 and absf(st.dip) < 0.0002 and (c.last.is_empty() or c.last[0] == c.axle)
	if st.calm:
		st.dip = 0.0
	at[c.id] = q[0] * Transform3D(Basis(Vector3.RIGHT, st.dip), Vector3.ZERO)
	return true


## Which cars are close enough for an inside, and which so far that a few faces do.
func _levels(cars: Array[Cars.Car]) -> bool:
	var cam: Vector3 = game.cam.position
	var zoom := 74.0 / maxf(game.cam.fov, 20.0) if game.mode == "ground" else 1.0
	var full := 3 if World.simple() else 7
	var ahead: Vector3 = -game.cam.global_basis.z
	_faced = ahead
	var order := []
	for c in cars:
		var st: Dictionary = state[c.id]
		var d: float = at[c.id].origin.distance_to(cam) / zoom
		if c.group and c.group.talking or st.door > 0.0:
			d = 0.0
		elif game.mode == "ground" and (at[c.id].origin - cam).dot(ahead) < -3.0:
			d += 14.0  # behind your back it can do with less
		order.append([d - (1.5 if st.level == 0 else 0.0), c.id])  # what is near stays near a little longer
	order.sort()
	var new_ := false
	for i in order.size():
		var d: float = order[i][0]
		var st: Dictionary = state[order[i][1]]
		var level := 0 if i < full and d < FULL else (1 if d < MID * (0.7 if World.simple() else 1.0) + (3.0 if st.level == 1 else 0.0) else 2)
		new_ = new_ or level != st.level
		st.level = level
		st.far = d
	return new_


func _draw_all(w: World, cars: Array[Cars.Car]) -> void:
	drawn += 1
	_count.clear()
	_box = AABB(w.at(0, -18), Vector3.ZERO)
	var close := []  # only the two nearest cars light the ground
	for c in cars:
		close.append([state[c.id].get("far", 99.0), c.id])
	close.sort()
	close = close.slice(0, 2).map(func(q: Array) -> int: return q[1])
	for c in cars:
		var st: Dictionary = state[c.id]
		var t: Transform3D = at[c.id]
		var s: Dictionary = c.size()
		_box = _box.expand(t.origin)
		var lit: float = _on if c.id != -100 or game.drive.lamps else 0.0
		var look := Color(c.color + 8 * (Patrol.LIVERY + 5 if c.id == -100 else posmod(c.id * 13 + 5, 32)), (2.0 if c.brake else 0.0) + lit, st.roll, st.turn)
		if st.level == 0:
			_add(c.kind + "_body", t, look)
			_add(c.kind + "_glass", t)
			var door := t * Transform3D(Basis(Vector3.UP, -1.15 * smoothstep(0.0, 1.0, st.door)), Vector3.ZERO).translated(Vector3(s.hinge[0], 0, -s.hinge[1])).translated_local(Vector3(-s.hinge[0], 0, s.hinge[1]))
			_add(c.kind + "_door", door, look)
			if st.window < 0.97:
				_add(c.kind + "_pane", door * Transform3D(Basis(), Vector3(0.02 * st.window, -s.drop * st.window, 0)))
		else:
			_add(c.kind + ("_mid" if st.level == 1 else "_far"), t, look)
		if st.level < 2:
			_add("under", st.ground * Transform3D(Basis().scaled(Vector3(s.wide * 1.25, 1, s.len * 1.10)), Vector3(0, 0.03, 0)))
		if lit > 0.0 and c.id in close:
			_add("beam", st.ground * Transform3D(Basis(), Vector3(0, 0, -s.len / 2 - 0.1)), Color(1.0, 0.88, 0.66, 0.42 * _on))
		if lit > 0.0 or c.brake:
			_glare(c, t, lit)
	_box = _box.grow(20.0)
	for name_: String in sets:
		var n: MultiMeshInstance3D = sets[name_]
		var i: int = _count.get(name_, 0)
		n.visible = i > 0
		n.multimesh.visible_instance_count = i
		n.custom_aabb = _box


func _glare(c: Cars.Car, t: Transform3D, lit: float) -> void:
	for i in 2:
		var power := lit if i == 0 else (0.30 * lit + (0.55 if c.brake else 0.0)) * lerpf(0.25, 1.0, _on)
		if power < 0.02:
			continue
		var lamp: Vector3 = lamps[c.kind][i]
		var size := 1.15 if i == 0 else 0.55
		var turned := t.basis * (Basis(Vector3.UP, PI) if i == 0 else Basis())  # its z looks away from the car
		for side: float in [-1.0, 1.0]:
			_add("glare", Transform3D(turned.scaled(Vector3(size, size, size)), t * Vector3(lamp.x * side, lamp.y, lamp.z)), Color(1.0, 0.86, 0.62, power) if i == 0 else Color(1.0, 0.05, 0.02, power))


func _barriers(w: World, a: Border.Area, dt: float) -> void:
	var cars: Cars = game.sim.cars
	var bought: int = game.sim.works.lanes(a.key)
	for i in 3:
		arms[i].rotation.x = 1.45 * smoothstep(0.0, 1.0, cars.arms[a.key][i])
		var open: bool = a.open and i < bought
		signs[i].text = "%d %s" % [i + 1, "OPEN" if open else "CLOSED"]
		signs[i].modulate = Color(0.50, 1.0, 0.62) if open else Color(1.0, 0.40, 0.30)
		var eye: Basis = game.cam.global_basis  # from above they turn to you, so you can read them there too
		boards[i].basis = Basis() if game.mode == "ground" else Basis(eye.z, eye.y, -eye.x)
	board.visible = bought < 3
	var leaving := a.cars.any(func(c: Cars.Car) -> bool: return c.mid().y < -30.0 and c.mid().x > -34.0 and c.mid().x < 8.0 and c.dir.x > 0.3)
	out_gate = move_toward(out_gate, 1.0 if leaving or game.sim.patrol.near(a.key, Vector2(0, -34.3), 14.0) else 0.0, dt * 0.45)
	for q: Array in leaves:
		var f: float = smoothstep(0.0, 1.0, cars.gates[a.key] if q[3] == 0 else out_gate)
		var p: Vector2 = q[2].lerp(q[1], f)
		q[0].position = w.at(p.x, p.y)
		q[0].position.y = w.at(0, q[2].y).y


## For a picture: one of every kind side by side in the open, or only one of them, each with a person beside it.
## what is "cars" and a kind or "all", and after that a color, for example "cars pickup 5".
func stage(what: String, u: float, v: float) -> void:
	parked.clear()
	for p in _posed:
		p.queue_free()
	_posed.clear()
	state.clear()
	at.clear()
	var word := what.split(" ")
	u += 3.4 if "near" in word else 0.0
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
		c.window = 1.0 if "down" in word else 0.0
		c.open = 1.0 if "open" in word else 0.0
		parked.append(c)
		var p := Person.new()
		add_child(p)
		_posed.append(p)
		p.setup(["worker", "mother", "youth2", "worker2", "mother2", "elder"][i], i in [1, 4])
		var at_ := c.place(-c.size().wide / 2 - 0.55, 0.9)
		p.track(0.0, game.world.at(at_.x, at_.y), atan2(-c.dir.x, c.dir.y) - 0.5, 0.0, "")


# ---------------------------------------------------------------- people in cars, called from folk.gd
func near(c: Cars.Car) -> bool:
	return c.id in at and c.id in state and state[c.id].level == 0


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
	var ride: Patrol.Ride = game.sim.patrol.of(game.world.area)
	for c: Cars.Car in game.sim.areas[game.world.area].cars + ([ride.car] if ride and not ride.you else []):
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
	if Cars.has(game.world.area):
		for i in 2:
			var g: Vector2 = Cars.AT[game.world.area].gate[i]
			if v > g.x and v < g.y and (game.sim.cars.gates[game.world.area] if i == 0 else out_gate) > 0.9:
				return g + Vector2(0.3, -0.3)
	return Vector2.ZERO
