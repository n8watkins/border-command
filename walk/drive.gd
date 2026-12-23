class_name Drive
extends Node3D
## You at the wheel: the keys, the view from the seat and from behind, the lights and the sound. How the car moves is in patrol.gd.

const SEAT_EYE := 0.76  # your eyes over the cushion
const RATE := 22050

var game: Node3D
var on := false
var behind := false  # the view from behind
var brake := false  # for the automatic runs
var _lit := false
var lamps := true  # they come on by themselves in the dark, unless you put them out
var engine: AudioStreamPlayer3D
var tires: AudioStreamPlayer3D
var door: AudioStreamPlayer3D
var bar: MeshInstance3D  # the light bar on the roof
var _revs := 0.0
var _gear := 0.0
var _cam := Vector3.ZERO  # where the view from behind has got to
var _nose := 0.0  # heading a frame ago
var _warm := false


func build(g: Node3D) -> void:
	game = g
	engine = _player(_engine(), 7.0)
	tires = _player(_hiss(), 5.0)
	door = _player(_thud(), 6.0)
	bar = MeshInstance3D.new()
	bar.mesh = _light_bar()
	bar.visible = false
	add_child(bar)


func ride() -> Patrol.Ride:
	return game.sim.patrol.of(game.here) if game.here else null


# ---------------------------------------------------------------- getting in and out
func can_use() -> String:
	var r := ride()
	if on:
		return "Get out" if absf(r.car.speed) < 0.5 else ""
	if r and game.sim.trouble.you_down <= 0 and game.sim.patrol.can_enter(game.here, game.world.uv(game.pos)):
		var to: Vector2 = game.world.uv(game.pos + Vector3(-sin(game.yaw), 0, -cos(game.yaw)) * 0.5)
		if to.distance_to(r.car.mid()) < game.world.uv(game.pos).distance_to(r.car.mid()):  # you look at it, not away
			return "Drive"
	return ""


## E. True when it was about the car.
func use() -> bool:
	var what := can_use()
	if what == "" and not on:
		return false
	if on:
		if what:
			out()
		return true
	game.sim.patrol.enter(game.here)
	on = true
	var r := ride()
	_nose = _heading(r)
	game.yaw = _nose
	game.pitch = -0.04
	game.look = Vector2(game.yaw, game.pitch)
	game.last_look = game.look
	game.look_v = Vector2.ZERO
	game.vel = Vector2.ZERO
	_cam = Vector3.ZERO
	door.position = game.pos
	door.play()
	if not game.auto:
		game.hud.note("WASD drives, Space brakes, V changes the view, F the lights, E gets out.")
	return true


## Out of the car, wherever it is. Also when you leave the ground for the view from above.
func out() -> void:
	if not on:
		return
	on = false
	var at: Vector2 = game.sim.patrol.leave(game.here, game.sim.areas[game.here])
	game.pos = game.world.at(at.x, at.y)
	game.sim.player = at
	game.vel = Vector2.ZERO
	game.look = Vector2(game.yaw, game.pitch)
	game.you.visible = game.mode == "ground"
	door.position = game.pos
	door.play()


## For a picture: at the wheel here, looking this way. what is "drive", "seat" or "behind", and a speed.
func stage(what: String, u: float, v: float, yaw: float) -> void:
	var word := what.split(" ")
	var r := ride()
	r.car.dir = Vector2(-sin(yaw), cos(yaw))
	r.car.axle = Vector2(u, v) + r.car.dir * r.car.size().axles[1]
	r.car.last = []
	game.sim.patrol.enter(game.here)
	r.car.open = 0.0
	on = true
	behind = word[1] == "behind"
	_cam = Vector3.ZERO
	_nose = _heading(r)
	game.yaw = _nose + (deg_to_rad(float(word[2])) if word.size() > 2 else 0.0)
	game.you.visible = false


# ---------------------------------------------------------------- every frame
## In place of walking. want is what the keys say: (right, forward).
func move(want: Vector2, brake: bool, dt: float) -> void:
	var r := ride()
	var c := r.car
	game.sim.patrol.move(game.sim, game.sim.areas[game.here], r, want, brake, dt, _blocks(c))
	var now := _heading(r)
	game.yaw += wrapf(now - _nose, -PI, PI)  # you turn with the car
	_nose = now
	var seat := c.seat()
	var p: Vector3 = game.world.at(seat.x, seat.y)
	game.pos = p
	game.vel = Vector2.ZERO
	game.sim.player = seat


func _heading(r: Patrol.Ride) -> float:
	var t := Traffic.stand(game.world, r.car.size(), r.car.axle, r.car.dir)
	return t.basis.get_euler().y


## The round things of the world around the car: rocks, posts, walls, towers.
func _blocks(c: Cars.Car) -> Array:
	var w: World = game.world
	var m := c.mid()
	var p := w.at(m.x, m.y)
	var list := []
	var seen := {}
	for x in range(-1, 2):
		for z in range(-1, 2):
			for o: Vector3 in w.solids.get(Vector2i(floori(p.x / 4) + x, floori(p.z / 4) + z), []):
				if not o in seen:
					seen[o] = true
					var q := w.uv(Vector3(o.x, 0, o.y))
					list.append(Vector3(q.x, q.y, o.z * 0.9))
	return list


func camera(dt: float) -> void:
	var r := ride()
	var c := r.car
	var t := Traffic.stand(game.world, c.size(), c.axle, c.dir)  # not where it was drawn last, or the seat trails behind
	var cam: Camera3D = game.cam
	var speed := absf(c.speed)
	var shake: Vector3 = Vector3(sin(game.clock * 31.0), sin(game.clock * 43.0 + 1.0), 0) * 0.0016 * minf(speed / 6.0, 1.6) * game.sway
	if behind:
		var turn := Basis.from_euler(Vector3(clampf(game.pitch, -0.9, 0.35), game.yaw, 0))
		var mid := t * Vector3(0, 1.35, 0)
		var want: Vector3 = mid + turn * Vector3(0, 0.9, 6.6 + speed * 0.06)
		var floor_: float = game.world.surface(want.x, want.z) + 0.5
		want.y = maxf(want.y, floor_)
		_cam = want if _cam == Vector3.ZERO else _cam.lerp(want, 1.0 - exp(-dt * 12.0))
		cam.position = _cam
		cam.basis = Basis.looking_at(mid + Vector3(0, 0.35, 0) - _cam)
	else:
		var s: Array = c.size().seats[0]
		cam.position = t * (Vector3(s[0], s[2] + SEAT_EYE, -s[1] + 0.02) + shake)
		var lean := Basis(t.basis.get_rotation_quaternion()) * Basis.from_euler(Vector3(0, -_nose, 0))
		cam.basis = Basis().slerp(lean.orthonormalized(), 0.7) * Basis.from_euler(Vector3(game.pitch, game.yaw, 0))
	cam.fov = 74.0
	# your own hands on the wheel, the way everybody else drives
	var you: You = game.you
	you.visible = not behind and game.mode == "ground"
	if you.visible:
		Traffic.seat_in(you.body, t, c.size(), 0)
		game.scenes.bend(you.body, "drive", false)
		you.body.track(dt, you.body.position, you.body.heading, 0.0, "")
	game.look = Vector2(game.yaw, game.pitch)
	game.last_look = game.look
	game.look_v = Vector2.ZERO


## Sound and the light bar, whoever drives.
func tick(dt: float) -> void:
	var r := ride()
	if not r or not game.visible or not game.traffic.visible:
		bar.visible = false
		engine.stop()
		tires.stop()
		return
	var c := r.car
	var t: Transform3D = game.traffic.at.get(c.id, Transform3D())
	bar.visible = c.id in game.traffic.at
	bar.transform = t * Transform3D(Basis(), Vector3(0, c.size().high - 0.02, 0.15))
	var running: bool = not r.idle() and game.mode == "ground"
	if running != engine.playing:
		engine.playing = running
		tires.playing = running
		_revs = 0.2
	if not running:
		return
	engine.position = t * Vector3(0, 0.8, -1.4)
	tires.position = t.origin
	var v := absf(c.speed)
	# four gears: the engine climbs, drops back, and climbs again
	var gear := 0 if v < 4.0 else 1 if v < 8.0 else 2 if v < 12.5 else 3
	var turns := 0.24 + 0.62 * clampf((v - [0.0, 2.4, 5.2, 8.6][gear]) / [4.6, 6.4, 8.2, 9.6][gear], 0.0, 1.0)
	_revs = lerpf(_revs, turns, 1.0 - exp(-dt * 5.0))
	var pull := clampf((v - _gear) / maxf(dt, 0.001) / 3.0, 0.0, 1.0)
	_gear = v
	engine.pitch_scale = 0.55 + 1.5 * _revs
	engine.volume_db = lerpf(-17.0, -8.0, _revs) + 3.0 * pull
	tires.pitch_scale = 0.7 + 0.5 * v / Patrol.TOP
	tires.volume_db = -46.0 + 34.0 * sqrt(clampf(v / Patrol.TOP, 0.0, 1.0)) + (5.0 if c.brake and v > 5.0 else 0.0)


## At the wheel your flashlight is the headlights: one light, so the night costs no more than on foot.
func light(torch: SpotLight3D) -> void:
	if on != _lit:
		_lit = on
		torch.spot_angle = 36.0 if on else 26.0
		torch.spot_range = 70.0 if on else 34.0
		torch.light_energy = 40.0 if on else 9.0
		torch.transform = Transform3D(Basis(), Vector3(0.12, -0.08, 0))
	var r := ride()
	if on and r and r.car.id in game.traffic.at:
		torch.global_transform = game.traffic.at[r.car.id] * Transform3D(Basis(Vector3.RIGHT, -0.045), Vector3(0, 0.85, -r.car.size().len / 2 - 0.15))


# ---------------------------------------------------------------- sounds, made here
func _player(s: AudioStreamWAV, size: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.unit_size = size
	p.max_distance = 90.0
	add_child(p)
	return p


static func _wav(list: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(list.size() * 2)
	for i in list.size():
		data.encode_s16(i * 2, int(clampf(list[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = list.size()
	return w


## Half a second of an engine with eight cylinders: every other beat a little different, so that it burbles.
static func _engine() -> AudioStreamWAV:
	var n := RATE / 2
	var out := PackedFloat32Array()
	out.resize(n)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 8
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var x := 0.0
		for q: Array in [[30.0, 0.16, 0.3], [60.0, 0.34, 0.0], [90.0, 0.12, 1.1], [120.0, 0.24, 0.7], [180.0, 0.10, 2.0], [240.0, 0.09, 0.4], [360.0, 0.045, 1.7], [480.0, 0.03, 0.9]]:
			x += q[1] * sin(TAU * q[0] * t + q[2])
		low = lerpf(low, rnd.randf_range(-1.0, 1.0), 0.12)
		var beat := 0.75 + 0.25 * sin(TAU * 60.0 * t)
		out[i] = tanh(x * 1.5) * 0.62 + low * 0.10 * beat * sin(PI * float(i) / n)
	return _wav(out, true)


## Tires on sand and asphalt: soft noise without a seam.
static func _hiss() -> AudioStreamWAV:
	var n := RATE
	var extra := RATE / 8
	var raw := PackedFloat32Array()
	raw.resize(n + extra)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 21
	var a := 0.0
	var b := 0.0
	for i in n + extra:
		a = lerpf(a, rnd.randf_range(-1.0, 1.0), 0.22)
		b = lerpf(b, a, 0.35)
		raw[i] = b * 1.7
	var out := raw.slice(0, n)
	for i in extra:  # the end runs into the beginning
		var f := float(i) / extra
		out[i] = raw[i] * sqrt(f) + raw[n + i] * sqrt(1.0 - f)
	return _wav(out, true)


static func _thud() -> AudioStreamWAV:
	var n := RATE / 4
	var out := PackedFloat32Array()
	out.resize(n)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 5
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		low = lerpf(low, rnd.randf_range(-1.0, 1.0), 0.2)
		out[i] = (0.7 * sin(TAU * (78.0 - 60.0 * t) * t) + low * 0.8) * exp(-t * 22.0)
	return _wav(out, false)


## The bar on the roof of an agency car, dark while there is no reason for it.
static func _light_bar() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[Vector3(0, 0.035, 0), Vector3(1.12, 0.05, 0.26), Color(0.02, 0.02, 0.022)], [Vector3(-0.36, 0.10, 0), Vector3(0.38, 0.09, 0.24), Color(0.30, 0.015, 0.012)],
			[Vector3(0.36, 0.10, 0), Vector3(0.38, 0.09, 0.24), Color(0.012, 0.03, 0.30)], [Vector3(0, 0.10, 0), Vector3(0.32, 0.085, 0.22), Color(0.35, 0.35, 0.36)]]:
		var b := BoxMesh.new()
		b.size = q[1]
		var a := b.get_mesh_arrays()
		for k: int in a[Mesh.ARRAY_INDEX]:
			st.set_color(q[2])
			st.set_normal(a[Mesh.ARRAY_NORMAL][k])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][k] + q[0])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.2
	st.set_material(m)
	return st.commit()
