class_name Routes
extends Node3D
## The ways a group will take, lit softly on the ground from the moment the chief calls it in. Only in the view from above.

const GATE_WIDE := 2.4
const LANES_WIDE := 7.0
const AROUND_WIDE := 6.0
const ACROSS := 4  # pieces across a ribbon, so it lies on uneven ground

var game: Node3D
var gate: MeshInstance3D
var side: MeshInstance3D
var _shown := 0  # the wave these were made for
var _light := 0.0
var _area := ""


func build(g: Node3D) -> void:
	game = g
	gate = _ribbon(Color(Desk.TEAL, 0.50))
	side = _ribbon(Color(Desk.AMBER, 0.55))
	visible = false


func _ribbon(tint: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/route.gdshader")
	m.set_shader_parameter("tint", tint)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## From where people first appear to the front of the line.
static func to_gate(area: String) -> Array[Vector2]:
	if Cars.has(area):  # most of them come by car
		var q: Dictionary = Cars.AT[area]
		var v: float = (q.lanes[0] + q.lanes[1]) / 2.0
		return [Vector2(90, v), Vector2(31, v), Vector2(4, v)] as Array[Vector2]
	return [Border.COME[area], Vector2(31, 0), Vector2(22, 0), Vector2(4, 0)] as Array[Vector2]


## Around the gate: over the open ground, across the fence and away.
static func around(w: Waves.Wave) -> Array[Vector2]:
	var v := 0.0
	var n := 0
	for q in w.who:
		if q.around:
			v += q.v
			n += 1
	v = v / n if n else 0.0
	if Cars.has(w.area):  # through the open desert, all the way
		return Cars.around(v)
	return [Vector2(31, 0), Vector2(20, v), Vector2(0, v), Vector2(-18, v + 4.5)] as Array[Vector2]


func tick(dt: float) -> void:
	var w: Waves.Wave = game.sim.waves.announced(game.here) if game.mode == "area" else null
	_light = move_toward(_light, 1.0 if w else 0.0, dt * 0.8) if game.mode == "area" else 0.0
	if game.here != _area:  # what was lit elsewhere does not follow you
		_area = game.here
		_light = 0.0
		_shown = 0
	if w and w.id != _shown:
		_shown = w.id
		_light = 0.0
		gate.mesh = _lay(to_gate(w.area), LANES_WIDE if Cars.has(w.area) else GATE_WIDE)
		side.mesh = _lay(around(w), AROUND_WIDE)
		side.visible = game.sim.waves.known(w).around > 0
	visible = _light > 0.0
	if visible:
		for mi in [gate, side]:
			mi.material_override.set_shader_parameter("show", _light)


## A ribbon along a way, laid on the ground. UV.y counts the meters.
func _lay(way: Array[Vector2], wide: float) -> ArrayMesh:
	var points: Array[Vector2] = []
	for i in way.size() - 1:
		var steps := maxi(1, ceili(way[i].distance_to(way[i + 1])))
		for k in steps:
			points.append(way[i].lerp(way[i + 1], float(k) / steps))
	points.append(way[-1])
	for turn in 3:  # round the corners
		var was := points.duplicate()
		for i in range(2, points.size() - 2):
			points[i] = (was[i - 2] + was[i - 1] + was[i] + was[i + 1] + was[i + 2]) / 5.0
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var gone := 0.0
	for i in points.size():
		var ahead := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var across := ahead.orthogonal().normalized() * wide
		if i:
			gone += points[i].distance_to(points[i - 1])
		for k in ACROSS + 1:
			var f := float(k) / ACROSS
			var p := points[i] + across * (f - 0.5)
			at.append(game.world.at(p.x, p.y) + Vector3(0, 0.14, 0))
			uv.append(Vector2(f, gone))
			if i and k:
				var n := at.size() - 1
				index.append_array([n - ACROSS - 2, n - ACROSS - 1, n - 1, n - 1, n - ACROSS - 1, n])
	var list := []
	list.resize(Mesh.ARRAY_MAX)
	list[Mesh.ARRAY_VERTEX] = at
	list[Mesh.ARRAY_TEX_UV] = uv
	list[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, list)
	return m


## A browser prepares a surface the first time it is drawn: do that behind the loading screen.
func rehearse(on: bool) -> void:
	if on:
		gate.mesh = _lay([Vector2(-7, -3), Vector2(-7, 3), Vector2(-7, 9)] as Array[Vector2], GATE_WIDE)
		gate.material_override.set_shader_parameter("show", 1.0)
	visible = on
	side.visible = false
	_shown = 0
