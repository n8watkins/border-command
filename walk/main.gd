extends Node3D
## First-person bodycam walk along the fence.
## With --shot, --do=halt|point|beckon|palm|touch|wheel|talk|walk poses the arms or opens the wheel first.
## Extra arguments after "--": --shot=name,ahead,side,yaw,pitch[,spot]  --demo[=road|wash]  --selftest  --bench  --profile

const EYE := 1.42  # chest-mounted camera
const WALK := 1.55
const JOG := 3.7

var world: World
var cam: Camera3D
var post: ShaderMaterial
var post_rect: ColorRect
var hud: Hud
var you: You
var crew: Crew
var wheel := false
var wheel_known := false  # hides the hint once you have used it
var wheel_pick := Vector2.ZERO
var wheel_who: Person
var wheel_at := Vector3.ZERO
var motes: GPUParticles3D

var pos := Vector3.ZERO  # feet
var vel := Vector2.ZERO
var yaw := 0.0
var pitch := -0.04
var look := Vector2.ZERO  # where the camera really points; trails yaw and pitch
var look_v := Vector2.ZERO
var roll := 0.0
var stride := 0.0
var bump := 0.0
var bump_v := 0.0
var clock := 0.0
var smear := Vector2.ZERO
var last_look := Vector2.ZERO
var flare := 0.0
var inspect := 0.0
var inspecting := false
var inspect_at := Vector3.ZERO
var inspect_left := 0.0
var glitch := 0.0
var fade := 0.0
var foot := 0
var breath := 0.0

var sway := 0.7
var effects := 0.85
var mouse := 1.0

var demo := false
var demo_i := 0
var demo_t := 0.0
var auto_move := Vector2.ZERO
var auto := false
var args := {}

var spots: Array[Dictionary] = []
var spot_i := 0
var done := false
var sounds := {}
var lines := {}
var voice: AudioStreamPlayer


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	world = World.new()
	add_child(world)
	world.build()
	motes = world.get_node("Motes")
	cam = Camera3D.new()
	cam.fov = 74
	cam.near = 0.06
	cam.far = 6000
	add_child(cam)
	you = You.new()
	add_child(you)
	you.build(self)
	crew = Crew.new()
	add_child(crew)
	crew.build(self)
	_post()
	hud = Hud.new()
	add_child(hud)
	hud.game = self
	hud.build()
	_audio()
	_spots()
	restart()
	auto = args.has("shot") or args.has("demo") or args.has("selftest") or args.has("bench") or args.has("profile")
	if not auto:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		get_window().unfocusable = true
		if args.has("bench") or args.has("profile"):
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_run_auto()


func restart() -> void:
	pos = Vector3(world.line(0).x + 0.35, 0, 0)
	yaw = -0.10
	pitch = -0.05
	look = Vector2(yaw, pitch)
	last_look = look
	look_v = Vector2.ZERO
	vel = Vector2.ZERO
	spot_i = 0
	done = false
	inspecting = false
	clock = 0
	fade = 0
	hud.reset()
	crew.reset()
	wheel = false
	if voice:
		voice.stop()
	hud.say(2.2, "open_1")
	hud.say(2.2, "open_2")


func _spots() -> void:
	var st: Array = world.data.steps
	var mid := 0
	for i in st.size():
		if st[i][1] > -68:
			mid = i
	var f := world.find_pos
	spots = [
		{"at": Vector3(st[5][0], 0, st[5][1]), "prompt": "Inspect tracks", "goal": "Find the tracks",
			"note": "tracks_note", "radio": "tracks_radio"},
		{"at": Vector3(st[mid][0], 0, st[mid][1]), "prompt": "Inspect tracks", "goal": "Follow the tracks",
			"note": "heavy_note", "radio": "heavy_radio"},
		{"at": Vector3(f.x - 0.45, 0, f.z + 0.2), "prompt": "Inspect the pack", "goal": "Check the wash",
			"note": "wash_note", "radio": "wash_radio"},
	]
	for s in spots:
		s.at.y = world.ground(s.at.x, s.at.z)


func _post() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = load("res://shaders/bodycam.gdshader")
	r.material = post
	post_rect = r
	layer.add_child(r)


func _audio() -> void:
	for n in ["wind", "mic", "breath", "radio_on", "radio_off", "step0", "step1", "step2", "step3", "step4", "step5", "gear0", "gear1", "gear2"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % n)
		if n in ["wind", "mic", "breath"]:
			p.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			p.stream.loop_end = int(p.stream.get_length() * p.stream.mix_rate)
		add_child(p)
		sounds[n] = p
	for k in {"wind": -11, "mic": -16, "breath": -44}:
		sounds[k].volume_db = {"wind": -11, "mic": -16, "breath": -44}[k]
		sounds[k].play()
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	for k in lines:
		lines[k].stream = load("res://audio/voice/%s.wav" % k)
	voice = AudioStreamPlayer.new()
	add_child(voice)


## Says a line out loud and returns how long it takes.
func speak(key: String) -> float:
	voice.stream = lines[key].stream
	voice.volume_db = -1.0 if lines[key].who == "seven" else -7.0
	voice.play()
	return voice.stream.get_length()


## You say something short without stopping: an order, a greeting.
func shout(key: String) -> float:
	hud.caption(key)
	return speak(key)


## Someone in the world says a line. Returns how long it takes.
func speak_as(p: Person, key: String, move := "") -> float:
	hud.caption(key)
	return p.say(lines[key].stream, move)


func mouth_busy() -> bool:
	return voice.playing and not voice.stream_paused and hud.talk_left <= 0


## Where the middle of the picture meets the ground on this side of the fence, up to 45 m away.
func aim() -> Vector3:
	var p := cam.position
	var d := -cam.basis.z
	for i in 150:
		p += d * 0.3
		var l := world.line(-p.z)
		if p.x > l.y - 0.7 or p.y < world.ground(p.x, p.z):
			break
	p.y = world.ground(p.x, p.z)
	return p


func open_wheel() -> void:
	if hud.menu_open or inspecting or hud.finished():
		return
	wheel = true
	wheel_known = true
	wheel_pick = Vector2.ZERO
	wheel_who = crew.aimed()
	wheel_at = aim()


func close_wheel() -> void:
	if not wheel:
		return
	wheel = false
	var i := wheel_choice()
	if i < 0:
		return
	var what: String = Crew.ORDERS[i]
	you.do("right", {"follow": "beckon", "hold": "halt"}.get(what, "point"), 1.7)
	crew.order(what, wheel_who, wheel_at)


## Which slice the mouse is in: 0 is the top one, then clockwise. -1 is the middle.
func wheel_choice() -> int:
	if wheel_pick.length() < 40:
		return -1
	return posmod(roundi(atan2(wheel_pick.x, -wheel_pick.y) / TAU * 5.0), 5)


func hush(on: bool) -> void:
	for p in crew.agents:
		p.mouth.stream_paused = on
	voice.stream_paused = on
	for k in sounds:
		sounds[k].stream_paused = on


func play(n: String, db := 0.0, pitch_ := 1.0) -> void:
	sounds[n].volume_db = db
	sounds[n].pitch_scale = pitch_
	sounds[n].play()


func _input(e: InputEvent) -> void:
	if auto:
		return
	if wheel and e is InputEventMouseMotion:
		wheel_pick = (wheel_pick + e.relative).limit_length(130)
	elif e is InputEventKey and e.physical_keycode == KEY_Q and not e.echo:
		if e.pressed:
			open_wheel()
		else:
			close_wheel()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not inspecting:
		yaw -= e.relative.x * 0.0021 * mouse
		pitch = clampf(pitch - e.relative.y * 0.0021 * mouse, -1.25, 0.95)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E:
				use()
			KEY_ESCAPE:
				hud.menu(not hud.menu_open)
			KEY_F11:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func near_spot() -> bool:
	if spot_i >= spots.size() or inspecting:
		return false
	var a: Vector3 = spots[spot_i].at
	return Vector2(a.x - pos.x, a.z - pos.z).length() < 2.6


func use() -> void:
	if hud.menu_open or wheel:
		return
	if not near_spot():
		var p := crew.aimed(3.2)
		if p and not inspecting and not p.mouth.playing:
			you.do("right", "palm", 1.6)
			crew.talk(p)
		return
	var s := spots[spot_i]
	inspecting = true
	inspect_at = s.at
	you.do("right", "touch", 4.5)
	inspect_left = 1.3 + hud.note(s.note)
	hud.say(inspect_left + 0.2, s.radio)
	play("gear%d" % (randi() % 3), -14)
	spot_i += 1
	if spot_i == spots.size():
		done = true
		hud.finish(inspect_left + lines[s.radio].stream.get_length() + 2.5)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if hud.menu_open:
		return
	clock += dt
	fade = move_toward(fade, 1.0, dt / 1.6)
	_move(dt)
	_camera(dt)
	you.tick(dt, inspect)
	crew.tick(dt)
	world.animate(clock)
	motes.position = cam.position
	hud.tick(dt)


func _move(dt: float) -> void:
	var want := Vector2.ZERO
	var jog := false
	if auto:
		want = auto_move
	else:
		want = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		jog = Input.is_physical_key_pressed(KEY_SHIFT)
	if want.length() > 1:
		want = want.normalized()
	if inspecting:
		want = Vector2.ZERO
	var sp := JOG if jog else WALK
	if want.y < 0:
		sp *= 0.7
	var dir := Vector2(cos(yaw), -sin(yaw)) * want.x + Vector2(-sin(yaw), -cos(yaw)) * want.y
	vel = vel.lerp(dir * sp, 1.0 - exp(-dt * (5.0 if want != Vector2.ZERO else 8.0)))
	var p := Vector2(pos.x, pos.z) + vel * dt
	# stay on this side of the fence, and inside the built stretch
	p.y = clampf(p.y, -205.0, 9.0)
	var l := world.line(-p.y)
	p.x = clampf(p.x, l.x - 30.0, l.y - 0.48)
	for cx in range(-1, 2):
		for cz in range(-1, 2):
			for o in world.solids.get(Vector2i(floori(p.x / 4) + cx, floori(p.y / 4) + cz), []):
				var d := p - Vector2(o.x, o.y)
				var r: float = o.z + 0.25
				if d.length() < r and d.length() > 0.001:
					p = Vector2(o.x, o.y) + d.normalized() * r
	pos.x = p.x
	pos.z = p.y
	var g := world.ground(p.x, p.y)
	pos.y = g if clock < 0.1 else lerpf(pos.y, g, 1.0 - exp(-dt * 14.0))
	# steps
	var v := vel.length()
	var before := stride
	stride += v * dt / (0.76 if v < 2.2 else 1.05)
	if v > 0.4 and floorf(stride) != floorf(before):
		foot ^= 1
		bump_v -= 0.16 + v * 0.10
		play("step%d" % (randi() % 6), -13.0 + v * 1.6, randf_range(0.88, 1.1))
		if randf() < 0.35 + v * 0.1:
			play("gear%d" % (randi() % 3), -30 + v * 2.5, randf_range(0.9, 1.15))
	breath = lerpf(breath, clampf((v - 1.0) / 2.7, 0.0, 1.0), dt * 0.25)
	sounds["breath"].volume_db = lerpf(-42, -17, breath)
	sounds["breath"].pitch_scale = lerpf(0.85, 1.35, breath)


func _camera(dt: float) -> void:
	if inspecting:
		inspect_left -= dt
		var eye := pos + Vector3(0, EYE - 0.55, 0)
		var d := inspect_at - eye
		var ty := atan2(-d.x, -d.z)
		var tp := atan2(d.y, Vector2(d.x, d.z).length())
		yaw = lerp_angle(yaw, ty, 1.0 - exp(-dt * 3.2))
		pitch = lerpf(pitch, clampf(tp, -1.15, 0.2), 1.0 - exp(-dt * 3.2))
		if inspect_left <= 0:
			inspecting = false
			pitch = lerpf(pitch, -0.1, 0.35)
	inspect = move_toward(inspect, 1.0 if inspecting else 0.0, dt * 1.3)
	var ease_ := smoothstep(0.0, 1.0, inspect)

	# the camera is strapped to a vest: it lags behind the turn and overshoots a little
	var target := Vector2(yaw, pitch)
	target.x = look.x + wrapf(target.x - look.x, -PI, PI)
	var stiff := lerpf(900.0, 170.0, sway)
	var steps := maxi(1, ceili(dt / 0.008))
	for i in steps:
		var h := dt / steps
		look_v += ((target - look) * stiff - look_v * 2.0 * sqrt(stiff) * 0.72) * h
		look += look_v * h
		bump_v += (-bump * 260.0 - bump_v * 17.0) * h
		bump += bump_v * h

	var v := vel.length()
	var w := clampf(v / WALK, 0.0, 1.7) * sway * (1.0 - ease_ * 0.8)
	var ph := stride * PI
	var bob := Vector3(sin(ph) * 0.030, -absf(cos(ph)) * 0.034 + 0.02, 0) * w
	var idle := Vector2(sin(clock * 0.9) + 0.5 * sin(clock * 2.3 + 1.0), sin(clock * 1.25 + 2.0) + 0.4 * sin(clock * 3.1)) * 0.0032 * sway
	var hand := Vector2(sin(ph + 0.4) * 0.011 + sin(clock * 5.3) * 0.002, sin(ph * 2.0) * 0.008 + sin(clock * 6.7 + 1.0) * 0.002) * w
	roll = lerpf(roll, clampf(-look_v.x * 0.035, -0.10, 0.10), 1.0 - exp(-dt * 7.0))
	var side := vel.dot(Vector2(cos(yaw), -sin(yaw)))
	var b := Basis.from_euler(Vector3(look.y + idle.y + hand.y + bump * 0.16 * sway, look.x + idle.x + hand.x, roll * sway + sin(ph) * 0.012 * w - side * 0.008 * sway))
	cam.basis = b
	cam.position = pos + Vector3(0, EYE - 0.55 * ease_ + bump * 0.30 * sway, 0) + b * bob + Vector3(-sin(look.x), 0, -cos(look.x)) * (0.12 + 0.35 * ease_)
	cam.fov = lerpf(74.0, 58.0, ease_)

	# lens
	var turn := Vector2(wrapf(look.x - last_look.x, -PI, PI), look.y - last_look.y)
	last_look = look
	var shutter := turn * (0.016 / maxf(dt, 0.001)) * 0.42 / deg_to_rad(cam.fov)
	smear = smear.lerp(Vector2(shutter.x * 0.6, shutter.y).limit_length(0.07), 0.6)
	var fwd := -cam.basis.z
	var facing := fwd.dot(world.sun_dir)
	var want := 0.0
	if facing > 0.1:
		var uv := cam.unproject_position(cam.position + world.sun_dir * 100.0) / get_viewport().get_visible_rect().size
		post.set_shader_parameter("sun_uv", uv)
		want = smoothstep(0.35, 0.95, facing) * _sun_seen()
	flare = lerpf(flare, want, 1.0 - exp(-dt * 9.0))
	glitch = maxf(0.0, glitch - dt * 3.0)
	post.set_shader_parameter("flare", flare)
	post.set_shader_parameter("smear", smear)
	post.set_shader_parameter("amount", effects)
	post.set_shader_parameter("clean", ease_)
	post.set_shader_parameter("fade", fade)
	post.set_shader_parameter("glitch", glitch * effects)
	post.set_shader_parameter("t", fmod(clock, 60.0))


## How much of the sun shows past the fence from here: it flickers through the gaps as you walk.
func _sun_seen() -> float:
	var l := world.line(-pos.z)
	var gap := l.y - cam.position.x
	var up := cam.position.y + gap / maxf(world.sun_dir.x, 0.05) * world.sun_dir.y - world.ground(l.y, pos.z)
	if gap < 0 or up > 5.6:
		return 1.0
	var along := cam.position.z + gap / world.sun_dir.x * world.sun_dir.z
	var f := absf(fposmod(along, 0.25) - 0.125) / 0.125
	return 0.45 + 0.35 * smoothstep(0.35, 0.8, f)


# ---------------------------------------------------------------- automatic runs
func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _jump(s: float, side: float, y: float, p: float) -> void:
	pos = Vector3(world.line(s).x + side, 0, -s)
	pos.y = world.ground(pos.x, pos.z)
	yaw = deg_to_rad(y)
	pitch = deg_to_rad(p)
	look = Vector2(yaw, pitch)
	last_look = look
	look_v = Vector2.ZERO
	vel = Vector2.ZERO


func _run_auto() -> void:
	if args.has("shot"):
		var warm := int(args.get("warm", "14"))
		for one in args.shot.split(";"):
			var q: PackedStringArray = one.split(",")
			_jump(float(q[1]), float(q[2]), float(q[3]), float(q[4]))
			fade = 1.0
			if q.size() > 5:
				spot_i = int(q[5])
				use()
				for i in 40:
					_process(0.05)  # crouch down without drawing it
			crew.reset()
			var what: String = args.get("do", "")
			if what == "walk":
				auto_move = Vector2(0, 1)
			for i in 30:
				_process(0.03)
			if what == "wheel":
				open_wheel()
				wheel_pick = Vector2(95, -30)
			elif what == "talk":
				crew.agents[0].position = pos + Vector3(-sin(yaw), 0, -cos(yaw)) * 1.7
				crew.job["ortiz"] = "hold"
				crew.spot["ortiz"] = crew.agents[0].position
				crew.talk(crew.agents[0])
			elif what and what != "walk":
				you.do("right", what, 99)
			await _frames(warm)
			get_viewport().get_texture().get_image().save_png(args.get("out", "user://") + q[0] + ".png")
			print("SHOT ", q[0])
		get_tree().quit()
	elif args.has("demo"):
		await _demo()
		get_tree().quit()
	elif args.has("profile"):
		await _profile()
		get_tree().quit()
	elif args.has("bench"):
		await _bench()
		get_tree().quit()
	elif args.has("selftest"):
		await _selftest()


func _wait(sec: float) -> void:
	var end := clock + sec
	while clock < end:
		await get_tree().process_frame


## Turn smoothly while walking. Angles in degrees; move is (sideways, forward).
func _go(sec: float, y: float, p: float, move: Vector2) -> void:
	var y0 := yaw
	var p0 := pitch
	auto_move = move
	var t := 0.0
	while t < sec:
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, clampf(t / minf(sec, 2.4), 0, 1))
		yaw = lerp_angle(y0, deg_to_rad(y), k)
		pitch = lerpf(p0, deg_to_rad(p), k)


func _demo() -> void:
	if args.demo != "wash":
		await _demo_road()
	if args.demo != "road":
		await _demo_wash()


func _demo_road() -> void:
	hud.reset()
	hud.say(0.8, "open_1")
	hud.say(0.8, "open_2")
	await _go(3.0, -8, -4, Vector2(0, 1))
	await _go(2.2, 26, -3, Vector2(0, 0.8))
	await _go(2.6, -30, -24, Vector2(0, 0.7))
	pos = Vector3(spots[0].at.x - 0.5, pos.y, spots[0].at.z + 1.4)
	auto_move = Vector2.ZERO
	use()
	await _wait(inspect_left + 0.2)
	await _go(3.4, -10, -5, Vector2(0, 1))
	await _go(3.0, -66, 3, Vector2(0.75, 0.6))
	await _go(2.4, -12, -6, Vector2(0, 1))


func _demo_wash() -> void:
	hud.reset()
	hud.t = 171.0  # the stamp shows the time that passed while walking there
	fade = 0.0
	spot_i = 2
	_jump(128, 2.6, -24, -8)
	await _go(5.2, -34, -12, Vector2(0, 1))
	var f: Vector3 = spots[2].at
	pos = Vector3(f.x - 1.3, pos.y, f.z + 1.5)
	auto_move = Vector2.ZERO
	use()
	await _wait(inspect_left + 0.2)
	await _go(5.6, -62, 6, Vector2.ZERO)


## Turns one feature off at a time and prints what the graphics card spends on a frame without it.
func _profile() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var e := world.env
	var kinds := {}
	for n in world.find_children("*", "MultiMeshInstance3D", true, false):
		var k: String = n.get_meta("kind", "other")
		if not k in kinds:
			kinds[k] = []
		kinds[k].append(n)
	var decals := world.find_children("*", "Decal", true, false)
	var show := func(list: Array, on: bool) -> void:
		for n in list:
			n.visible = on
	var tests := [["everything", func(_on: bool) -> void: pass],
		["volumetric fog", func(on: bool) -> void: e.volumetric_fog_enabled = on],
		["ssao", func(on: bool) -> void: e.ssao_enabled = on],
		["glow", func(on: bool) -> void: e.glow_enabled = on],
		["taa", func(on: bool) -> void: get_viewport().use_taa = on],
		["sun shadows", func(on: bool) -> void: world.sun.shadow_enabled = on],
		["boot prints", func(on: bool) -> void: show.call(decals, on)],
		["lens effect", func(on: bool) -> void: post_rect.visible = on]]
	for k in kinds:
		tests.append([k, func(on: bool) -> void: show.call(kinds[k], on)])
	if args.profile == "2":  # what is left once the soft shading is off, and cheaper kinds of soft shading
		var ground := world.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("ground"))
		var plain := StandardMaterial3D.new()
		plain.albedo_color = Color(0.5, 0.36, 0.25)
		var ssao := func(q: int, half: bool, on: bool) -> void:
			e.ssao_enabled = not on
			RenderingServer.environment_set_ssao_quality(q, half, 0.5, 2, 50, 300)
		tests = [["shading", func(_on: bool) -> void: pass],
			["shading + ground", func(on: bool) -> void: show.call(ground, on)],
			["shading + ground detail", func(on: bool) -> void:
				for n in ground:
					n.material_override = null if on else plain],
			["shading + haze", func(on: bool) -> void: e.volumetric_fog_enabled = on],
			["shading + sky", func(on: bool) -> void: e.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR],
			["shading + soft shadows", func(on: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(3 if on else 0)],
			["shading + auto exposure", func(on: bool) -> void: world.cam_attr.auto_exposure_enabled = on],
			["shading + half the pixels", func(on: bool) -> void: get_viewport().scaling_3d_scale = 1.0 if on else 0.7],
			["(low half-size)", func(on: bool) -> void: ssao.call(1, true, on)],
			["(very low half-size)", func(on: bool) -> void: ssao.call(0, true, on)],
			["(medium half-size)", func(on: bool) -> void: ssao.call(2, true, on)],
			["(medium full-size)", func(on: bool) -> void: ssao.call(2, false, on)]]
		e.ssao_enabled = false
	print("PROFILE at ", get_viewport().get_visible_rect().size, " window ", get_window().size, " screen scale ", DisplayServer.screen_get_scale())
	fade = 1
	_jump(60, 1, 10, -4)
	await _frames(90)
	for t in tests:
		t[1].call(false)
		await _frames(12)
		var gpu := 0.0
		var cpu := 0.0
		for i in 30:
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 30.0
			cpu += (RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()) / 30.0
		print("PROFILE without %-26s gpu %.1f ms  cpu %.1f ms" % [t[0], gpu, cpu])
		t[1].call(true)
		await _frames(4)


func _bench() -> void:
	fade = 1
	await _frames(60)
	for q in [["start", 0.0, 0.3, -8.0], ["mid", 60.0, 1.0, 10.0], ["wash", 125.0, 2.0, -30.0]]:
		_jump(q[1], q[2], q[3], -4)
		await _frames(30)
		var a := Time.get_ticks_usec()
		var worst := 0
		var last := a
		for i in 240:
			await get_tree().process_frame
			var n := Time.get_ticks_usec()
			worst = maxi(worst, n - last)
			last = n
		print("BENCH %s fps=%.1f worst_ms=%.1f draws=%d tris=%d" % [q[0], 240.0 / ((last - a) / 1e6), worst / 1000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


## Plays the whole walk by steering toward each marker, and checks the rules on the way.
func _selftest() -> void:
	var bad: Array[String] = []
	var check := func(ok: bool, what: String) -> void:
		print("PASS " if ok else "FAIL ", what)
		if not ok:
			bad.append(what)
	check.call(not near_spot(), "no prompt at the start")
	# push into the fence for 12 seconds
	yaw = deg_to_rad(-90)
	auto_move = Vector2(0, 1)
	for i in 240:
		_process(0.05)
	check.call(pos.x <= world.line(-pos.z).y - 0.47, "the fence stops you")
	# into the SUV
	_jump(13, 0, 90, 0)
	auto_move = Vector2(0, 1)
	for i in 300:
		_process(0.05)
	check.call(absf(pos.x - world.data.suv[0]) > 1.0 or absf(pos.z - world.data.suv[2]) > 2.0, "the SUV stops you")
	restart()
	for k in 3:
		var t := 0
		while not near_spot() and t < 4000:
			var a: Vector3 = spots[k].at
			var goal := Vector2(a.x, a.z)
			# keep to the road until the marker is close
			if Vector2(pos.x, pos.z).distance_to(goal) > 14:
				goal = Vector2(world.line(-pos.z + 6).x + 1.2, pos.z - 6)
			yaw = atan2(-(goal.x - pos.x), -(goal.y - pos.z))
			auto_move = Vector2(0, 1)
			_process(0.05)
			t += 1
		check.call(near_spot(), "reached marker %d after %d s" % [k + 1, t / 20])
		var at := pos
		use()
		check.call(inspecting, "inspecting marker %d" % (k + 1))
		auto_move = Vector2.ZERO
		for i in 190:
			_process(0.05)
		check.call(not inspecting and Vector2(at.x - pos.x, at.z - pos.z).length() < 4.0, "back in control after marker %d" % (k + 1))
	check.call(done, "the walk finishes")
	for i in 260:
		auto_move = Vector2.ZERO
		_process(0.05)
	check.call(hud.finished(), "the closing card shows")
	restart()
	check.call(spot_i == 0 and not done and not hud.finished(), "restart clears everything")
	# the two agents
	var run := func(n: int) -> void:
		for i in n:
			_process(0.05)
	var far := func(p: Person, at: Vector3) -> float:
		return Vector2(p.position.x - at.x, p.position.z - at.z).length()
	yaw = -0.1
	auto_move = Vector2(0, 1)
	run.call(300)
	auto_move = Vector2.ZERO
	run.call(120)
	for p in crew.agents:
		check.call(far.call(p, pos) < 5.0, "%s keeps up (%.1f m away)" % [p.who, far.call(p, pos)])
	check.call(far.call(crew.agents[0], crew.agents[1].position) > 0.5, "they do not stand inside each other")
	wheel_who = crew.agents[1]
	wheel_at = pos + Vector3(-5, 0, -7)
	wheel = true
	wheel_pick = Vector2.from_angle(TAU / 5 - PI / 2) * 100
	close_wheel()
	run.call(260)
	check.call(crew.job["bell"] == "search" and crew.told["bell"] and far.call(crew.agents[1], wheel_at) < 1.3, "Bell searches where you point and reports")
	check.call(crew.job["ortiz"] == "follow", "an order to Bell leaves Ortiz with you")
	crew.order("hold", null, Vector3.ZERO)
	run.call(60)
	var stood: Vector3 = crew.agents[0].position
	auto_move = Vector2(0, 1)
	run.call(300)
	auto_move = Vector2.ZERO
	check.call(far.call(crew.agents[0], stood) < 1.0 and far.call(crew.agents[0], pos) > 12.0, "they wait when told to")
	crew.order("follow", null, Vector3.ZERO)
	run.call(400)
	for p in crew.agents:
		check.call(far.call(p, pos) < 5.0, "%s comes back (%.1f m away)" % [p.who, far.call(p, pos)])
	crew.order("truck", null, Vector3.ZERO)
	run.call(900)
	for p in crew.agents:
		check.call(far.call(p, Vector3(world.data.suv[0], 0, world.data.suv[2])) < 4.0, "%s gets back to the truck" % p.who)
	restart()
	auto_move = Vector2.ZERO
	hud.menu(true)
	var c := clock
	_process(0.05)
	check.call(clock == c, "the menu pauses the walk")
	hud.menu(false)
	print("SELFTEST ", "OK" if bad.is_empty() else "FAILED %d" % bad.size())
	get_tree().quit(0 if bad.is_empty() else 1)
