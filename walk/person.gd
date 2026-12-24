class_name Person
extends Node3D
## Someone's body: goes where the border says, plays captured moves, looks at things and talks.

static var _moves: AnimationLibrary
static var _speed := {}
static var _mats := {}

var who := ""
var woman := false
var tag: RefCounted  # who this is in the border
var look := ""  # the part they play: mother, child and so on
var part := 0  # and which of the people in that group
var fresh := true  # just appeared, so do not glide in from somewhere else
var anim: AnimationPlayer
var sk: Skeleton3D
var limbs: Limbs
var mouth: AudioStreamPlayer3D
var look_spot := Vector3.INF
var heading := 0.0
var idle := "idle"
var _playing := ""
var _env := 0.0
var speech := ""  # how loud what they say is, twenty digits a second; see voices.gd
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


## The light around whoever you point at (see meet.gd), or null to put it out. Hair and lashes are cut from flat cards and stay without.
func light(m: Material) -> void:
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("body"):
			continue
		for i in mi.mesh.get_surface_count():
			var part_: String = mi.mesh.surface_get_material(i).resource_name
			if part_ == "opacity":
				continue
			var own := material(who, part_)
			if m:
				var k := who + "_" + part_ + "_lit"
				if not k in _mats:
					_mats[k] = own.duplicate()
				_mats[k].next_pass = m
				own = _mats[k]
			mi.set_surface_override_material(i, own)


func setup(who_: String, woman_: bool, model := "") -> void:
	who = who_
	woman = woman_
	var sc: Node3D = load("res://models/people/%s.glb" % (model if model else who_)).instantiate()
	add_child(sc)
	sk = sc.find_children("*", "Skeleton3D", true, false)[0]
	sk.motion_scale = sk.get_bone_global_rest(sk.find_bone("Pelvis")).origin.y / 0.8952
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		dress(mi, who_)
		mi.set_meta("body", true)
	for old in sc.find_children("*", "AnimationPlayer", true, false):
		old.free()
	anim = AnimationPlayer.new()
	sk.get_parent().add_child(anim)
	anim.add_animation_library("", library())
	anim.playback_default_blend_time = 0.35
	if World.simple():
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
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


func say(stream: AudioStream) -> float:
	speech = ""
	mouth.stream = stream
	mouth.volume_db = 2.0
	mouth.play()
	return stream.get_length()


func eyes() -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin + Vector3(0, 0.08, 0)


var _owed := 0.0
var _late := randf_range(0.85, 1.15)  # so not everyone moves on the same frame


## A browser has one thread for everything, so there the joints of people far away move 20 to 35 times a second,
## and of people out of the picture 8 times. Everyone still walks at full smoothness.
func _process(dt: float) -> void:
	if anim == null or anim.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL or not is_visible_in_tree():
		return
	_owed += dt
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) * cam.fov / 75.0
	var wait := 0.012 if far < 7.0 else 0.028 if far < 16.0 else 0.045
	if far > 4.0 and not cam.is_position_in_frustum(global_position + Vector3(0, 1, 0)):
		wait = 0.12
	if _owed >= wait * _late:
		Gauge.start()
		anim.advance(_owed)
		Gauge.lap("moving")
		_owed = 0.0


## Follow the border: be at this place, face this way, at this speed. stand is what to do when not walking.
func track(dt: float, at: Vector3, turn: float, v: float, stand: String) -> void:
	if fresh or position.distance_to(at) > 4.0:
		position = at
		heading = turn
		fresh = false
	else:
		position = position.lerp(at, 1.0 - exp(-dt * 11.0))
	var way := angle_difference(heading, turn)
	heading += way * (1.0 - exp(-dt * 6.0)) if v > 0.18 else clampf(way * (1.0 - exp(-dt * 6.0)), -dt * 3.4, dt * 3.4)
	rotation.y = heading
	if v <= 0.18 and absf(way) > 0.55 and stand != "crouch" and dt > 0.0:  # small steps on the spot, or the feet would slide around
		play(pick("walk"), 0.7)
	elif v > 0.18:
		var clip := pick("jog" if v > 1.95 else "walk")
		play(clip, v / (float(_speed[clip].speed) * sk.motion_scale))
	elif mouth.playing and stand != "report":
		play(pick("talk"))
	else:
		play(pick(stand) if stand else idle)

	# head
	var to := look_spot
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
	if speech:
		return int(speech[mini(int(t * 20.0), speech.length() - 1)]) / 9.0
	var s := mouth.stream as AudioStreamWAV
	if not s or s.format != AudioStreamWAV.FORMAT_16_BITS:
		return 0.7
	var at := int(t * s.mix_rate)
	var n := s.data.size() / 2
	var top := 0
	for i in range(at, mini(at + 720, n), 24):
		top = maxi(top, absi(s.data.decode_s16(i * 2)))
	return clampf(top / 13000.0, 0.0, 1.0)
