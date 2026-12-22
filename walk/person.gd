class_name Person
extends Node3D
## Someone in the world: walks to a place, plays captured moves, looks at things and talks.

static var _moves: AnimationLibrary
static var _speed := {}
static var _mats := {}

var who := ""
var woman := false
var world: World
var anim: AnimationPlayer
var sk: Skeleton3D
var limbs: Limbs
var mouth: AudioStreamPlayer3D
var goal := Vector3.INF  # walking there while set
var face := Vector3.INF  # turn the body toward this while standing
var look: Node3D  # keep the head on this
var look_spot := Vector3.INF
var hurry := false
var vel := Vector3.ZERO
var heading := 0.0
var idle := "idle"
var acting := 0.0
var _playing := ""
var _env := 0.0
var _tick := 0


static func library() -> AnimationLibrary:
	if _moves:
		return _moves
	_moves = AnimationLibrary.new()
	for f in ["idle", "talk", "nod"]:
		var sc: Node = load("res://models/people/moves_%s.glb" % f).instantiate()
		var ap: AnimationPlayer = sc.find_children("*", "AnimationPlayer", true, false)[0]
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/moves_%s.json" % f))
		for n in ap.get_animation_list():
			var key := String(n).get_slice("/", String(n).get_slice_count("/") - 1)
			if not key in info:
				continue
			var a: Animation = ap.get_animation(n).duplicate()
			for t in range(a.get_track_count() - 1, -1, -1):
				var bone := String(a.track_get_path(t).get_concatenated_subnames())
				var kind := a.track_get_type(t)
				# bodies differ in size, so only turns are shared, plus the hips' travel
				if kind == Animation.TYPE_SCALE_3D or (kind == Animation.TYPE_POSITION_3D and bone != "Pelvis") or (key != "report" and bone in ["MJaw"]):
					a.remove_track(t)
				else:
					a.track_set_path(t, NodePath("Skeleton3D:" + bone))
			a.loop_mode = Animation.LOOP_LINEAR
			_moves.add_animation(key, a)
			_speed[key] = info[key]
		sc.free()
	return _moves


static func material(who_: String, part: String) -> StandardMaterial3D:
	var k := who_ + "_" + part
	if k in _mats:
		return _mats[k]
	var m := StandardMaterial3D.new()
	var base := "res://tex/people/" + k
	if ResourceLoader.exists(base + "_d.png"):
		m.albedo_texture = load(base + "_d.png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.42
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		m.albedo_texture = load(base + "_d.jpg")
	if ResourceLoader.exists(base + "_n.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(base + "_n.jpg")
	m.roughness = {"head": 0.72, "opacity": 0.85, "pistol": 0.42, "equipment": 0.55}.get(part, 0.88)
	m.metallic_specular = 0.35
	if part == "head":
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.12
	_mats[k] = m
	return m


static func dress(mi: MeshInstance3D, who_: String) -> void:
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, material(who_, mi.mesh.surface_get_material(i).resource_name))


func setup(w: World, who_: String, woman_: bool, model := "") -> void:
	world = w
	who = who_
	woman = woman_
	var sc: Node3D = load("res://models/people/%s.glb" % (model if model else who_)).instantiate()
	add_child(sc)
	sk = sc.find_children("*", "Skeleton3D", true, false)[0]
	sk.motion_scale = sk.get_bone_global_rest(sk.find_bone("Pelvis")).origin.y / 0.8952
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		dress(mi, who_)
	for old in sc.find_children("*", "AnimationPlayer", true, false):
		old.free()
	anim = AnimationPlayer.new()
	sk.get_parent().add_child(anim)
	anim.add_animation_library("", library())
	anim.playback_default_blend_time = 0.35
	limbs = Limbs.new()
	sk.add_child(limbs)
	mouth = AudioStreamPlayer3D.new()
	mouth.position = Vector3(0, 1.6, 0)
	mouth.unit_size = 5.0
	mouth.max_distance = 60
	add_child(mouth)
	idle = "idle_f" if woman else "idle"
	play(idle)
	anim.seek(randf() * 5.0)


func pick(base: String) -> String:
	return base + "_f" if woman and base in ["idle", "nervous", "walk", "jog", "talk", "listen"] else base


func play(n: String, rate := 1.0) -> void:
	if n != _playing:
		_playing = n
		anim.play(n)
	anim.speed_scale = rate


## Play a move for a while, then go back to standing.
func act(n: String, sec: float) -> void:
	play(n)
	anim.seek(0)
	acting = sec


func say(stream: AudioStream, move := "") -> float:
	mouth.stream = stream
	mouth.volume_db = 2.0
	mouth.play()
	var sec := stream.get_length()
	if move and goal == Vector3.INF:
		act(move, sec + 0.3)
	return sec


func go(at: Vector3, fast := false) -> void:
	goal = at
	hurry = fast
	acting = 0


func arrived() -> bool:
	return goal == Vector3.INF


func eyes() -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin + Vector3(0, 0.08, 0)


## others: places not to walk through, as Vector3(x, z, radius)
func step(dt: float, others: Array) -> void:
	acting -= dt
	var want := Vector3.ZERO
	if goal != Vector3.INF:
		var d := Vector3(goal.x - position.x, 0, goal.z - position.z)
		if d.length() < 0.22:
			goal = Vector3.INF
		else:
			var top := (2.6 if hurry else 1.45)
			want = d.normalized() * minf(top, 0.35 + d.length() * 1.3)
	vel = vel.lerp(want, 1.0 - exp(-dt * 5.0))
	var p := Vector2(position.x + vel.x * dt, position.z + vel.z * dt)
	var near: Array = others.duplicate()
	for cx in range(-1, 2):
		for cz in range(-1, 2):
			near.append_array(world.solids.get(Vector2i(floori(p.x / 4) + cx, floori(p.y / 4) + cz), []))
	for o in near:
		var c := Vector2(o.x, o.y)
		var r: float = o.z + 0.28
		if p.distance_to(c) < r and p.distance_to(c) > 0.001:
			# slide around, always the same way, so nobody gets stuck pushing
			var out := (p - c).normalized()
			p = c + out * r + out.orthogonal() * dt * minf(vel.length(), 1.0) * 0.9
	var side := world.line(-p.y).y
	p.x = minf(p.x, side - 0.5) if position.x < side else maxf(p.x, side + 0.5)
	position = Vector3(p.x, world.ground(p.x, p.y), p.y)

	var v := vel.length()
	var turn := heading
	if v > 0.25:
		turn = atan2(-vel.x, -vel.z)
	elif face != Vector3.INF:
		turn = atan2(-(face.x - position.x), -(face.z - position.z))
	heading = lerp_angle(heading, turn, 1.0 - exp(-dt * 5.0))
	rotation.y = heading
	if v > 0.18:
		var clip := pick("jog" if v > 1.95 else "walk")
		play(clip, v / (float(_speed[clip].speed) * sk.motion_scale))
	elif acting <= 0:
		play(idle)

	# head
	var to := look_spot
	if look:
		to = look.eyes() if look is Person else look.global_position
	var ok := to != Vector3.INF
	if ok:
		var l := to_local(to)
		ok = absf(atan2(-l.x, -l.z)) < 1.75
		limbs.look_at_ = to if limbs.look_w < 0.02 else limbs.look_at_.lerp(to, 1.0 - exp(-dt * 7.0))
	limbs.look_w = move_toward(limbs.look_w, 0.85 if ok else 0.0, dt * 1.8)
	# mouth: open and close with the speech
	var open := 0.0
	if mouth.playing:
		var t := mouth.get_playback_position()
		open = clampf(0.55 + 0.45 * sin(t * 21.0) + 0.35 * sin(t * 33.7 + 1.0), 0.05, 1.0) * loud(t)
	_env = lerpf(_env, open, 1.0 - exp(-dt * 26.0))
	limbs.jaw = _env


## How loud the voice is right now, read straight from the 16-bit sound.
func loud(t: float) -> float:
	var s := mouth.stream as AudioStreamWAV
	if not s or s.format != AudioStreamWAV.FORMAT_16_BITS:
		return 0.7
	var at := int(t * s.mix_rate)
	var n := s.data.size() / 2
	var top := 0
	for i in range(at, mini(at + 720, n), 24):
		top = maxi(top, absi(s.data.decode_s16(i * 2)))
	return clampf(top / 13000.0, 0.0, 1.0)
