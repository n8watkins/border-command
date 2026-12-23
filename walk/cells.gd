class_name Cells
extends Node3D
## The jail near the gate as you see it: the building, its sliding doors, and the list of who is in there. The rules are in jail.gd.

const WALL := Color(0.62, 0.60, 0.55)
const INSIDE := Color(0.74, 0.74, 0.70)
const STEEL := Color(0.20, 0.23, 0.25)
const TEAL := Color(0.05, 0.42, 0.42)
const BACK := Jail.FRONT - 3.0
const PEOPLE := {"mother": "Woman", "elder": "Older man", "youth": "Young man", "worker": "Worker"}

var game: Node3D
var menu := false  # the list is open on the ground
var open := false  # and from above
var doors := {}  # World -> its four doors
var _rows := []


func build(g: Node3D) -> void:
	game = g


func reset() -> void:
	menu = false
	open = false
	_rows = []


## Nobody lands inside the walls.
static func beside(p: Vector2) -> Vector2:
	return Vector2(Jail.FRONT + 1.3, p.y) if Rect2(BACK - 0.8, -7.2, 4.8, 8.0).has_point(p) else p


func jail() -> Jail:
	return game.sim.trouble.jail


# ---------------------------------------------------------------- the building
func _box(list: Array, at: Vector3, size: Vector3, c: Color) -> void:
	list.append([at, size, c])


## All boxes of one part in a single draw. Places are (u, height, v) around the first cell's floor.
func _mesh(list: Array, w: World, bright := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in list:
		var b := BoxMesh.new()
		b.size = Vector3(q[1].x, q[1].y, q[1].z)
		var from := b.get_mesh_arrays()
		var at := Vector3(q[0].x, q[0].y, -q[0].z)
		st.set_color(q[2])
		for i: int in from[Mesh.ARRAY_INDEX]:
			st.set_normal(from[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(from[Mesh.ARRAY_VERTEX][i] + at)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.8
	if bright:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.visibility_range_end = 260.0
	w.add_child(mi)
	mi.position = w.at(0, 0) - Vector3(0, w.at(0, 0).y - w.at(-17.0, -3.0).y, 0)
	return mi


func _raise(w: World) -> void:
	var mid := (Jail.FRONT + BACK) / 2
	var b := []
	_box(b, Vector3(mid + 0.3, 0.02, -3.2), Vector3(4.2, 0.10, 6.9), Color(0.48, 0.47, 0.45))
	_box(b, Vector3(BACK, 1.35, -3.2), Vector3(0.14, 2.7, 6.54), WALL)
	for i in 5:
		var side := i in [0, 4]
		_box(b, Vector3(mid, 1.35, -6.4 + 1.6 * i), Vector3(3.0, 2.7, 0.14 if side else 0.09), WALL if side else INSIDE)
		_box(b, Vector3(Jail.FRONT, 1.35, -6.4 + 1.6 * i), Vector3(0.14, 2.7, 0.16), STEEL)
	_box(b, Vector3(Jail.FRONT, 2.52, -3.2), Vector3(0.12, 0.36, 6.5), STEEL)
	for i in Jail.PLACES:
		var v := Jail.cell_spot(i).y
		_box(b, Vector3(BACK + 0.36, 0.46, v), Vector3(0.56, 0.07, 1.4), Color(0.50, 0.36, 0.22))
		_box(b, Vector3(BACK + 0.36, 0.23, v), Vector3(0.10, 0.40, 1.1), STEEL)
		_box(b, Vector3(BACK + 0.36, 0.54, v + 0.40), Vector3(0.46, 0.09, 0.46), Color(0.24, 0.36, 0.52))  # a folded blanket
		for x: float in [-0.70, -0.58, 0.58, 0.70]:
			_box(b, Vector3(Jail.FRONT, 1.2, v + x), Vector3(0.028, 2.3, 0.028), STEEL)
	_mesh(b, w).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var lit := []
	for i in Jail.PLACES:
		_box(lit, Vector3(mid, 2.64, Jail.cell_spot(i).y), Vector3(0.9, 0.03, 0.16), Color(1.0, 0.93, 0.78))
	_mesh(lit, w, true)
	var roof := []
	_box(roof, Vector3(mid + 0.35, 2.80, -3.2), Vector3(4.6, 0.16, 7.3), Color(0.70, 0.70, 0.68))
	_box(roof, Vector3(mid + 2.66, 2.84, -3.2), Vector3(0.05, 0.34, 7.34), TEAL)
	var lid := _mesh(roof, w)
	w.lids.append(lid)
	lid.visible = game.mode == "ground"  # from above you look inside
	var sign_ := Label3D.new()
	sign_.text = "HOLDING CELLS"
	sign_.font = game.hud.font
	sign_.font_size = 64
	sign_.pixel_size = 0.0036
	sign_.modulate = Color(0.95, 0.94, 0.88)
	sign_.outline_size = 0
	sign_.rotation.y = PI / 2
	sign_.position = Vector3(mid + 2.70, 2.84, 3.2)
	lid.add_child(sign_)
	var list := []
	for i in Jail.PLACES:
		var d := []
		for x in 9:
			_box(d, Vector3(0, 1.2, -0.50 + 0.125 * x), Vector3(0.026, 2.3, 0.026), STEEL)
		for h: float in [0.10, 1.05, 2.30]:
			_box(d, Vector3(0, h, 0), Vector3(0.036, 0.06, 1.06), STEEL)
		_box(d, Vector3(0.01, 1.05, 0.44), Vector3(0.07, 0.18, 0.12), Color(0.55, 0.50, 0.30))  # the lock
		var door := _mesh(d, w)
		door.set_meta("home", door.position + Vector3(Jail.FRONT + 0.05, 0, -Jail.cell_spot(i).y))
		door.position = door.get_meta("home")
		list.append(door)
	doors[w] = list
	for v in 9:  # nobody walks through the walls
		for u: float in [Jail.FRONT, Jail.FRONT - 1.5, BACK]:
			w._solid(u, -6.4 + 0.8 * v, 0.42)


# ---------------------------------------------------------------- every frame
func tick(dt: float) -> void:
	var w: World = game.world
	if not w in doors:
		_raise(w)
	if not game.here:
		return
	var a: Border.Area = game.sim.areas[game.here]
	for i in Jail.PLACES:
		var spot := Vector2(Jail.FRONT, Jail.cell_spot(i).y)
		var wide: bool = a.groups.any(func(g: Border.Group) -> bool: return g.pos.x < -14.0 and absf(g.pos.y - spot.y) < 0.4 and absf(g.pos.x - spot.x) < 1.25)
		var door: MeshInstance3D = doors[w][i]
		var home: Vector3 = door.get_meta("home")
		var to := home.z + ((-1.05 if i < 3 else 1.05) if wide else 0.0)
		door.position.z = move_toward(door.position.z, to, dt * 1.8)
	if game.mode != "area":
		open = false
	if menu:
		if game.mode != "ground" or not near() or _list().is_empty():
			shut()
		else:
			_show()


# ---------------------------------------------------------------- who is in there
func _list() -> Array[Jail.Held]:
	return jail().of_area(game.here)


func line(h: Jail.Held) -> String:
	var how := "on the way" if h.stage != "in" else ("%d h" % floori(h.t / Border.HOUR) if h.t >= Border.HOUR else "less than an hour")
	if h.told:
		how += ", " + ("the case holds up" if h.good else "nothing against them")
	return "%s, %s: %s" % [PEOPLE.get(h.g.looks[0], "Someone"), Jail.WHY[h.why], how]


func title() -> String:
	return "Jail: %d of %d places taken" % [_list().size(), Jail.PLACES]


func text() -> String:
	return "Nobody is in there." if _list().is_empty() else "$%dk an hour for each. After %d hours they are released or handed over.\nWho do you let out?" % [Jail.COST, Jail.HOLD / Border.HOUR]


## Are you standing in front of the cells, looking in?
func near() -> bool:
	if game.mode != "ground" or not game.here:
		return false
	var p: Vector2 = game.sim.player
	var to := Vector2(Jail.FRONT, clampf(p.y, -6.0, -0.4)) - p
	return p.x > Jail.FRONT and to.length() < 4.0 and game.sim.player_face.dot(to.normalized()) > 0.6


func prompt() -> String:
	return "Look into the cells" if not menu and near() and _list().any(func(h: Jail.Held) -> bool: return h.stage == "in") else ""


func use() -> bool:
	if menu:
		shut()
		return true
	if not prompt():
		return false
	menu = true
	_rows = []
	_show()
	return true


func shut() -> void:
	if menu:
		menu = false
		_rows = []
		game.hud.choices("", [])


func _show() -> void:
	var rows := []
	for h in _list():
		rows.append([str(rows.size() + 1), "Let out: " + line(h).to_lower()])
	if rows != _rows:
		_rows = rows
		game.hud.choices(title() + ".\n" + text(), rows + [["E", "Leave it as it is"]])


func choose(n: int) -> bool:
	if not menu:
		return false
	var l := _list()
	if n >= 1 and n <= l.size():
		game.you.do("right", "beckon", 1.6)
		game.scenes.tell("", "You can go. Come with me.")
		jail().let_go(game.sim, l[n - 1])
	return true


## The rows of the panel from above: [words, what].
func rows_above() -> Array:
	return _list().map(func(h: Jail.Held) -> Array: return ["Let out: " + line(h).to_lower(), "cell%d" % h.id]) + [["J  Close", "jail"]]


func from_above(what: String) -> void:
	for h in _list():
		if what == "cell%d" % h.id:
			jail().let_go(game.sim, h)


# ---------------------------------------------------------------- for pictures
## what is jail:<cuffs, walk, care or in>[:menu]. For the first three you stand at off from the person; for "in" where the shot says.
func stage(what: String, off: Vector2, turn: float, tilt: float) -> void:
	var q := what.split(":")
	var b: Border = game.sim
	var k: String = game.here
	var a: Border.Area = b.areas[k]
	b.trouble.on = false
	for h in _list():
		jail().let_go(b, h)
	var got: Array[Jail.Held] = []
	var want := {"in": [false, false, true]}.get(q[1], [q[1] == "care"]) as Array
	for kid: bool in want:
		var g: Border.Group
		for i in 4000:
			for o in a.groups:
				if not g and o.state == "line" and Trouble.child(o) == kid:
					g = o
			if g:
				break
			b.tick(0.1)
		b.trouble.arrest(b, k, g, null, "refused_order" if kid else ("false_papers" if g.papers == "forged" else "violence"), true)
		got.append(b.trouble.jail.find(g))
	var h := got[0]
	var until := func() -> bool:
		match q[1]:
			"in":
				return got.all(func(o: Jail.Held) -> bool: return o.stage == "in" and o.t > 12.0)
			"walk":
				return h.stage == "walk" and h.g.pos.x < -8.5
			"care":
				return h.stage == "walk" and h.g.pos.distance_to(h.kid.pos) > 1.5
		return h.by != null and h.by.pos.distance_to(h.g.pos) < 0.9
	for i in 3000:
		if until.call():
			break
		b.tick(0.1)
	if game.mode == "ground" and q[1] != "in":
		var to := h.kid if q[1] == "care" else h.g
		var c := to.pos + off
		game.pos = game.world.at(c.x, c.y)
		var d: Vector3 = game.world.at(to.pos.x, to.pos.y) - game.pos
		game.yaw = atan2(-d.x, -d.z) + deg_to_rad(turn)
		game.pitch = deg_to_rad(tilt)
		game.look = Vector2(game.yaw, game.pitch)
		game.last_look = game.look
	open = game.mode == "area"
	await get_tree().create_timer(0.7).timeout
	if q.size() > 2:
		use()
	await get_tree().create_timer(0.3).timeout
	b.trouble.on = true
	game.scenes.frozen = true
