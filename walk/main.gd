extends Node3D
## Border Command: one map, three areas, and your own two feet. The border itself runs in border.gd and never waits for you.
## mode "map" is the country, "area" the view from above, "ground" your eyes.
## Extra arguments after "--":  --shot=name,area,mode,u,v,yaw,pitch[,do]   --selftest   --bench[=area]   --smooth[=area,weather]   --tour   --run=<seconds the border runs first>
## --clean (shots without any text)   --film=... (camera moves, see film.gd)
## --seed=<n>  the same people and boats every time   --trace  see _trace
## In a shot of an area, yaw is the height of the camera and pitch its turn.

const EYE := 1.42  # chest-mounted camera
const WALK := 2.0
const JOG := 4.4
const NEAR := 13.0  # closer than this and you are standing there
const FAR := 170.0
const CHIEF := {"ca": "vega", "tx": "dalton", "fl": "reyes"}  # who runs each area: at eye level that is you
var chosen := "tx"  # the area the keys point at on the country map
var chief: Person  # the area's chief, seen from above
var chief_at := {}  # area -> where its chief was left standing
var chief_turn := 0.0
var _met := {}

var sim: Border
var worlds := {}
var world: World
var folk: Folk
var shore: Shore
var cam: Camera3D
var post: ShaderMaterial
var post_rect: ColorRect
var hud: Hud
var desk: Desk
var you: You
var scenes: Scenes  # trouble at the line
var routes: Routes  # the ways the next group will take
var skies: Skies  # the weather
var sheet: PapersUi  # someone's papers, held up in front of you
var yard: Yard  # what you had built
var traffic: Traffic  # people who come by car
var drive: Drive  # you at the wheel
var meet: Meet  # who you point at
var kit: Kit  # what is on your belt
var readout: Readout  # F3

var mode := "map"
var here := "tx"
var ready_ := false
var pace := 1.0
var report: Report
var start: Start
const TORCH := 9.0  # its light, and less when you face someone close, or their clothes burn out
var torch: SpotLight3D
var torch_on := true
var quality := 0
var zooming := false
var map_zoom := 0.0
var fly := 1.0  # 0 to 1 while the camera moves between above and your eyes
var fly_from := Transform3D()
var fly_fov := 50.0
var focus := Vector2(-3, 3)  # what the overhead camera looks at
var height := 40.0
var height_to := 40.0
var lean := 0.0  # how much you tilted the view from above
var turn_ := -1.0

var wheel := false
var wheel_pick := Vector2.ZERO
var wheel_who: Border.Agent
var wheel_at := Vector2.ZERO
var talk_with: Border.Group
var talk_who := 0  # which of them
var chat := Chat.new(self)
var small_talk := {"ortiz": 0, "bell": 0}
var ok_n := 0
var later: Array[Dictionary] = []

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
var glitch := 0.0

var sway := 0.7
var effects := 0.85
var mouse := 1.0
var upside := 1.0  # -1 when the mouse looks the other way up and down
var rehearsing := false  # behind the start screen: leave the mouse and the keys to that
var options: Options
var front: Front  # the start screen in a browser, and the music

var auto_move := Vector2.ZERO
var auto := false
var film: Callable  # moves the camera instead of you, see film.gd
var args := {}
var sounds := {}
var lines := {}
var voices: Voices  # what people say to you in person
var voice: AudioStreamPlayer
var steps: Steps
var ambience: Ambience
var _quiet := {}  # radio line -> when it may play again


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	auto = args.has("shot") or args.has("selftest") or args.has("bench") or args.has("tour") or args.has("smooth") or args.has("film") or args.has("measure")
	if auto:
		get_window().unfocusable = true
	cam = Camera3D.new()
	cam.near = 0.06
	cam.far = 6000
	add_child(cam)
	_post()
	_audio()
	options = Options.new(self)
	options.read()
	front = Front.new()
	add_child(front)
	front.build(self)
	sim = Border.new(5 if auto else int(args.get("seed", "0")), args.get("mode", Mode.FIRST))
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	hud.build()
	readout = Readout.add(self, hud)
	desk = Desk.new()
	desk.game = self
	desk.hud = hud
	add_child(desk)
	desk.build()
	report = Report.new()
	add_child(report)
	report.build(self)
	skies = Skies.new()
	add_child(skies)
	skies.build(self)
	torch = SpotLight3D.new()  # on your vest, for the dark
	torch.light_color = Color(1.0, 0.95, 0.86)
	torch.light_energy = TORCH
	torch.spot_range = 34
	torch.spot_angle = 26
	torch.spot_attenuation = 0.8
	torch.position = Vector3(0.12, -0.08, 0)
	torch.visible = false
	cam.add_child(torch)
	shore = Shore.new()
	add_child(shore)
	shore.build(self)
	# a browser has less memory and one thread, so there the other areas wait until you open them
	for k: String in (["tx"] if World.simple() else Border.AREAS):
		await _build(k)
	world = worlds.tx
	folk = Folk.new()
	add_child(folk)
	folk.build(self)
	traffic = Traffic.new()
	add_child(traffic)
	drive = Drive.new()
	add_child(drive)
	traffic.build(self)
	drive.build(self)
	you = You.new()
	add_child(you)
	you.build(self)
	you.visible = false
	scenes = Scenes.new()
	add_child(scenes)
	scenes.build(self)
	routes = Routes.new()
	add_child(routes)
	routes.build(self)
	sheet = PapersUi.new()
	add_child(sheet)
	sheet.build(self)
	kit = Kit.new()
	add_child(kit)
	kit.build(self)
	meet = Meet.new()
	add_child(meet)
	meet.build(self)
	yard = Yard.new()
	add_child(yard)
	yard.build(self)
	start = Start.new()
	add_child(start)
	start.build(self)
	if World.simple():
		await _rehearse()
	_begin()
	await front.entrance()
	ready_ = true
	if not auto and not args.has("meet") and not args.has("mode"):
		start.open()
	if auto:
		_run_auto()
	elif args.has("meet"):
		sheet.meet()


func _build(k: String) -> void:
	desk.load_text("Getting %s ready" % Border.NAMES[k])
	await get_tree().process_frame
	await get_tree().process_frame
	var from := Time.get_ticks_msec()
	var w := World.new()
	add_child(w)
	w.build(k)
	var built := Time.get_ticks_msec()
	shore.furnish(w)
	worlds[k] = w
	var ready_at := Time.get_ticks_msec()
	if World.simple():
		await _warm(w)
	if args.has("measure"):
		print("MEASURE note %s: ground and plants %d ms, boats %d ms, shaders %d ms" % [k, built - from, ready_at - built, Time.get_ticks_msec() - ready_at])
	remove_child(w)
	desk.load_text("")


## A browser prepares each kind of surface the first time it is drawn, and the game stands still meanwhile.
## So draw one of each behind the loading screen.
func _warm(w: World) -> void:
	var all := w.find_children("*", "GeometryInstance3D", true, false)
	var one := {}
	for n: GeometryInstance3D in all:
		var mesh: Mesh
		if n is MeshInstance3D:
			mesh = n.mesh
		elif n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
		if mesh:
			for i in mesh.get_surface_count():
				var m: Material = n.material_override if n.material_override else mesh.surface_get_material(i)
				var kind := (m as ShaderMaterial).shader.resource_path.get_file() if m is ShaderMaterial else _plain(m) if m is StandardMaterial3D else ""
				kind += n.get_class() + ("s" if n.cast_shadow else "")
				if not kind in one:
					one[kind] = n
	var was := {}
	for n: GeometryInstance3D in all:
		was[n] = [n.visible, n.visibility_range_begin, n.visibility_range_end]
		n.visible = false
	var i := 0
	var lights: Array[Node] = w.find_children("*", "SpotLight3D", true, false)
	var lit := lights.map(func(l: Light3D) -> bool: return l.visible)
	lights.append(torch)
	for kind in one:
		i += 1
		desk.load_text("Getting %s ready\n%d of %d" % [Border.NAMES[w.area], i, one.size()])
		await get_tree().process_frame
		var n: GeometryInstance3D = one[kind]
		n.visible = true
		n.visibility_range_begin = 0
		n.visibility_range_end = 0
		n.extra_cull_margin = 16000
		for night in [true, false]:  # in the reach of a lamp and out of it are two different shaders
			for l in lights:
				l.visible = night
			await get_tree().process_frame
			await get_tree().process_frame
		n.visible = false
		n.extra_cull_margin = 0
	for k in lit.size():
		lights[k].visible = lit[k]
	torch.visible = false
	for n: GeometryInstance3D in all:
		n.visible = was[n][0]
		n.visibility_range_begin = was[n][1]
		n.visibility_range_end = was[n][2]


## Everything about a plain material that makes it another shader: its switches and choices, and which pictures it has.
func _plain(m: StandardMaterial3D) -> String:
	if not m in _kinds:
		var s := "plain"
		for p in m.get_property_list():
			if p.usage & PROPERTY_USAGE_STORAGE and p.name != "render_priority":
				if p.type in [TYPE_BOOL, TYPE_INT]:
					s += str(int(m.get(p.name))) + "."
				elif p.type == TYPE_OBJECT and p.name.ends_with("texture"):
					s += "t" if m.get(p.name) else "-"
		_kinds[m] = s
	return _kinds[m]


var _kinds := {}  # material -> what _plain says


## People, your own arms and the bodycam picture need the same: stand at the gate for a moment, then start over.
func _rehearse() -> void:
	rehearsing = true
	desk.load_text("Getting the people ready")
	hud.visible = false
	for i in 400:
		sim.tick(0.1)
	ready_ = true
	sim.cars.fill(sim, sim.areas.tx, 14)  # cars near and far, or the first line you walk up to stops the game
	await _stand("tx", 6, -9.0, -35, -3)
	await _frames(6)
	await _stand("tx", -9.5, 0.5, -88, -3)
	scenes.warm = true
	sheet.rehearse()
	set_process(false)  # keeps the stock from being sent home
	folk.stock()
	meet.rehearse(folk.people["stock mother"])
	routes.rehearse(true)
	var i := 0
	for k: String in folk.people:
		if k.begins_with("stock "):
			folk.people[k].position = pos + Vector3(2.0 + i / 7 * 0.9, 0, -2.4 + i % 7 * 0.8)
			i += 1
	await _frames(3)
	routes.rehearse(false)
	skies.rehearse = true  # after a clear day: storms turn the lamps on
	skies.tick(0.02, true)
	world.set_hour(12.0)
	await _frames(2)
	var lights := world.find_children("*", "SpotLight3D", true, false).filter(func(l: Light3D) -> bool: return l.visible)
	for l: Light3D in lights:  # the same out of the reach of any lamp
		l.visible = false
	await _frames(2)
	for l: Light3D in lights:
		l.visible = true
	world.set_hour(21.0)  # lamps on is another shader for each of them
	torch.visible = true
	await _frames(3)
	set_process(true)
	await _frames(2)
	sim.clock = 15 * Border.HOUR  # and once more in the dark, with your flashlight on
	await _frames(4)
	await _stand("tx", 6, -9.0, -35, -3)
	await _frames(4)
	torch.visible = false
	scenes.warm = false
	skies.rehearse = false
	meet.forget()
	ready_ = false
	rehearsing = false
	folk.clear()
	go_map()
	chief_at.clear()
	map_zoom = 0
	zooming = false
	remove_child(world)
	sim = Border.new(5 if auto else int(args.get("seed", "0")), args.get("mode", Mode.FIRST))
	hud.visible = true
	desk.load_text("")
	if auto:
		print("READY ", Time.get_ticks_msec())


## Over with this career: choose how hard the next one should be.
func restart() -> void:
	report.visible = false
	go_map()
	start.open()


## A new career.
func begin(how: String) -> void:
	chief_at.clear()
	sim = Border.new(5 if auto else int(args.get("seed", "0")), how)
	folk.clear()
	go_map()
	map_zoom = 0
	_begin()


func _begin() -> void:
	hud.reset()
	scenes.reset()
	kit.reset()
	desk.strip.reset()
	desk.picked = null
	desk.capital.visible = false
	desk.rules_box.visible = false
	report.visible = false
	hush(false)  # the closing screen had quietened everything
	pace = 1.0
	_quiet.clear()
	later.clear()
	voice.stop()
	sim.happened.connect(_heard)
	sim.happened.connect(yard.heard)
	desk.shop.shut()
	if not auto:
		hud.say(1.5, "open_1")
		hud.say(1.5, "open_2")
	set_mouse()


func _exit_tree() -> void:
	for k in worlds:
		if worlds[k].get_parent() == null:
			worlds[k].free()


func _post() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	post_rect = ColorRect.new()
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = load("res://shaders/bodycam.gdshader")
	post.set_shader_parameter("fade", 1.0)
	post_rect.material = post
	layer.add_child(post_rect)


# ---------------------------------------------------------------- sound
func _audio() -> void:
	for n in ["wind", "mic", "breath", "rain", "gale", "thunder0", "thunder1", "radio_on", "radio_off"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % n)
		if n in ["wind", "mic", "breath", "rain", "gale"]:
			p.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			p.stream.loop_end = int(p.stream.get_length() * p.stream.mix_rate)
		add_child(p)
		sounds[n] = p
	for k in ["wind", "mic", "breath", "rain", "gale"]:
		sounds[k].volume_db = -60
		sounds[k].play()
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	voices = Voices.new(self)
	for k in lines:  # the others are read when somebody says them
		if not in_person(k):
			lines[k].stream = load("res://audio/voice/%s.wav" % k)
	lines.merge(Scenes.press_lines())
	voice = AudioStreamPlayer.new()
	add_child(voice)
	steps = Steps.new()  # boots, yours and theirs
	add_child(steps)
	steps.build(self)
	ambience = Ambience.new()  # the place itself
	add_child(ambience)
	ambience.build(self)


## Lines you or people in front of you say. They are in data/voices, once for each voice.
func in_person(key: String) -> bool:
	return lines[key].who == "seven" or Voices.CAST.has(lines[key].who)


## Says a line out loud and returns how long it takes.
func speak(key: String) -> float:
	voice.stream = lines[key].stream
	voice.volume_db = -1.0 if lines[key].who == "seven" else -7.0
	voice.play()
	return voice.stream.get_length()


## You say something: an order, a question.
func shout(key: String) -> float:
	if in_person(key):
		var sec := voices.you(lines[key].text)
		hud.words(lines[key].text, sec + 0.7)
		return sec
	hud.caption(key)
	return speak(key)


## Someone in front of you says a line.
func speak_as(p: Person, key: String) -> float:
	if in_person(key):
		var sec := voices.say(p, Voices.of(p.tag, p.part) if p.tag is Border.Group else "eko", lines[key].text)
		hud.words("%s: %s" % [Chat.CAPTION.get(lines[key].who, ""), lines[key].text], sec + 0.7)
		return sec
	hud.caption(key)
	return p.say(lines[key].stream)


func hush(on: bool) -> void:
	for k in folk.people if folk else {}:
		folk.people[k].mouth.stream_paused = on
	voice.stream_paused = on
	for k in sounds:
		sounds[k].stream_paused = on


func play(n: String, db := 0.0, pitch_ := 1.0) -> void:
	sounds[n].volume_db = db
	sounds[n].pitch_scale = pitch_
	sounds[n].play()


func after(sec: float, f: Callable) -> void:
	later.append({"in": sec, "f": f})


## The chief of an area calls in when something happens where you are not looking.
func _heard(area: String, what: String, who: RefCounted) -> void:
	var yours := mode == "ground" and area == here and sim.driven == null  # you are the chief who would call, so it is only written
	if what == "wave_soon" and yours:
		hud.note(sim.waves.call_text(who).get_slice(" here. ", 1))
	elif what == "wave_soon":
		hud.tell(CHIEF[area], sim.waves.call_text(who))
	elif what == "wave_over":
		desk.strip.over(who)
	# on the ground the screen stays clear: one line says that something is waiting upstairs
	if what in ["report", "order"] and mode == "ground" and (what == "order" or not sim.stakes.card.is_empty()):
		hud.note("New order from Washington. Tab to go up and read it." if what == "order" else "A report needs your answer. Tab to go up and read it.")
	if what == "judged":  # whether you read someone's papers right, as far as anyone can know now
		hud.note(sim.checks.told.text, [Color(1.0, 0.72, 0.64), Hud.PAPER, Desk.TEAL][sim.checks.told.tone + 1])
	elif what == "broken" and mode == "ground":
		hud.note("Washington's order: %s. For half the reward, %s." % [sim.stakes.snag.what, sim.stakes.order.back], Desk.RED)
	if area == "":
		return
	if what in ["boat", "swim"] and mode == "ground":
		hud.note(("" if area == here else Border.NAMES[area] + ": ") + ("A boat is adrift, and there are people in the water." if what == "swim" else "A boat is coming in at %s." % Sea.COAST[area].place))
	if what == "press" and yours:
		hud.note("A news crew is here. They want to talk to you.")
		return
	if auto or (mode != "map" and area == here and what != "press"):
		return
	var key := "%s_%s" % [CHIEF[area], what]
	if key in lines and clock > _quiet.get(key, 0.0):
		_quiet[key] = clock + 75.0
		hud.say(0.4, key)


# ---------------------------------------------------------------- moving between the views
## The border waits while the menu or the day's report is open.
func halted() -> bool:
	return hud.menu_open or report.visible or start.visible


func set_mouse() -> void:
	if not auto and not rehearsing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode == "ground" and not halted() and not sheet.on else Input.MOUSE_MODE_VISIBLE


## Fog and soft shading are for eye level; from above you want to see clearly.
func set_look() -> void:
	var g := mode == "ground"
	world.env.volumetric_fog_enabled = g and quality < 2
	if World.simple():
		world.env.fog_density = 0.0032 if g else 0.0009
	world.env.ssao_enabled = quality < 2
	post_rect.visible = g
	world.see_through(not g)
	world.sun.directional_shadow_max_distance = 170.0 if g else 230.0
	world.get_node("Motes").visible = g


func _show_area(k: String) -> void:
	chosen = k
	if chief:
		chief.fresh = true
	if world and world.get_parent():
		folk.clear()
		remove_child(world)
	here = k
	world = worlds[k]
	add_child(world)
	move_child(world, 0)
	desk.picked = null
	desk.placing = false


## From the map into an area.
func enter(k: String) -> void:
	if not ready_:
		return
	if not k in worlds:
		ready_ = false  # nothing moves while it loads
		await _build(k)
		ready_ = true
	if mode == "ground":
		_leave_ground()
	_show_area(k)
	voices.prepare(k)
	desk.rules_box.visible = false
	mode = "area"
	focus = Vector2(-1, 3)
	turn_ = -1.0
	lean = 0.0
	height = 130.0
	height_to = 40.0
	zooming = map_zoom < 1.0
	fly = 1.0
	set_look()
	set_mouse()


func go_map() -> void:
	if mode == "ground":
		_leave_ground()
	mode = "map"
	desk.rules_box.visible = true
	zooming = true
	desk.placing = false
	set_mouse()


## Be one of the agents: see from their vest, walk where you want, and stop people yourself.
## The name of whoever runs an area.
func chief_name(k: String) -> String:
	return String(CHIEF[k]).capitalize()


## Where this area's chief is, or behind the booths at the start of the day, with the whole gate in view and room to walk.
func chief_spot() -> Vector2:
	if here in sim.cars.chiefs:  # they may have stepped out of a lane
		chief_at[here] = sim.cars.chiefs[here]
	return chief_at.get(here, Vector2(-9.5, -5.5) if Cars.has(here) else Vector2(-9.5, 0.5))  # with the lanes for cars in view, too


## From above you see the chief standing where you left them.
func _show_chief(dt: float) -> void:
	var look_: String = "bell" if CHIEF[here] == "vega" else "ortiz"
	if chief and chief.who != look_:
		chief.queue_free()
		chief = null
	if not chief:
		chief = Person.new()
		add_child(chief)
		chief.setup(look_, look_ == "bell")
	var at := chief_spot()
	chief.visible = true
	var go: Vector2 = sim.cars.aside.get(here, at) - at
	if go.length() > 0.1:
		chief_turn = atan2(-go.x, go.y)
	chief.track(dt, shore.at(at), chief_turn, Cars.HURRY if go.length() > 0.1 else 0.0, "")


func take(g: Border.Agent) -> void:
	if g.order == "off":  # not after what you did
		hud.note("%s does not want to talk to you right now." % g.name)
		return
	desk.placing = false
	turn_ = atan2(-g.heading.x, g.heading.y)
	sim.drive(here, g)
	land(g.pos)


## From above down to your own eyes.
func land(at := Vector2.INF) -> void:
	var p := at if at != Vector2.INF else focus
	fly_from = cam.global_transform
	fly_fov = cam.fov
	fly = 0.0
	mode = "ground"
	desk.flags.close()
	# nobody lands beyond the fence, inside the booth or on a desk
	if p.x > -1.2 and p.x < 1.5:
		p.x = -1.6
	var far: Array = World.LIMITS[here].land
	p = shore.land(p) if here == "fl" and Sea.by_water(here, p) else world.dry(p.clamp(far[0], far[1]))
	if p.x > -6.8 and p.x < -2 and absf(p.y) < 2.8:
		p = Vector2(-7.4, p.y)
	if p.distance_to(Vector2(-4.4, -7.1)) < 2.6:
		p = Vector2(-7.4, -5.5)
	p = Cells.beside(p)
	var clear := world.at(p.x, p.y)
	clear = Vector3(traffic.push(Vector2(clear.x, clear.z)).x, 0, traffic.push(Vector2(clear.x, clear.z)).y)
	p = world.uv(clear)
	for i in 3:  # nor in someone's back
		for q in sim.areas[here].agents + sim.areas[here].groups:
			if q != sim.driven:
				p = _apart(p, q.pos, 1.7)
	pos = world.at(p.x, p.y)
	pos.y = shore.ground(pos.x, pos.z)
	yaw = turn_
	pitch = -0.05
	look = Vector2(yaw, pitch)
	last_look = look
	look_v = Vector2.ZERO
	vel = Vector2.ZERO
	sim.player_area = here
	sim.player = p
	you.visible = true
	if chief:
		chief.visible = false
	if not sim.driven and not here in _met:
		_met[here] = true
		hud.note("You are %s, in charge of %s." % [chief_name(here), Border.TOWNS[here]])
	set_look()
	set_mouse()


func _leave_ground() -> void:
	if not sim.driven:
		chief_at[here] = world.uv(pos)
		if Cars.has(here):
			sim.cars.chiefs[here] = chief_at[here]
		chief_turn = yaw
	drive.out()
	end_talk()
	scenes.shut()
	wheel = false
	sim.undrive()
	sim.player_area = ""
	you.visible = false


func rise() -> void:
	_leave_ground()
	fly_from = cam.global_transform
	fly_fov = cam.fov
	fly = 0.0
	mode = "area"
	focus = world.uv(pos)
	turn_ = yaw
	height = 22
	height_to = 32
	set_look()
	set_mouse()


func meet_press(k: String) -> void:
	if mode != "area" or here != k:
		await enter(k)
		map_zoom = 1.0
		zooming = false
	focus = Border.PRESS
	turn_ = -0.7
	_overhead(0.0)
	land(Border.PRESS + Vector2(1.4, 1.9))
	var to: Vector3 = world.at(Border.PRESS.x, Border.PRESS.y) - pos
	yaw = atan2(-to.x, -to.z)
	look = Vector2(yaw, pitch)
	last_look = look


# ---------------------------------------------------------------- orders
func command(what: String, who: Border.Agent, at: Vector2) -> void:
	if what == "follow" and mode != "ground":
		return
	if what == "spot":
		at = world.dry(at)
	sim.order(here, who, what, at)
	var said := shout("order_" + what)
	var g: Border.Agent = who if who else sim.areas[here].agents[ok_n % 4]
	ok_n += 1
	var key := "%s_ok_%d" % ["bell" if g.woman else "ortiz", ok_n % 3 + 1]
	var area := here
	after(said + 0.2, func() -> void:
		var p := folk.body_of(g)
		if p and mode == "ground" and here == area:
			if g.order == "off":
				chat.agent(p, "off")
			else:
				speak_as(p, key)
		elif mode == "area" and here == area:
			shout(key))


func gate(on: bool) -> void:
	if sim.areas[here].open == on:
		return
	sim.set_open(here, on)
	shout("gate_open" if on else "gate_close")


func open_wheel() -> void:
	kit.wheel_on = false
	if halted() or talk_with:
		return
	scenes.shut()
	wheel = true
	wheel_pick = Vector2.ZERO
	if scenes.wheel_open():
		wheel_who = null
		return
	if kit.wheel_open(meet.at().p):
		wheel_who = null
		return
	var p := folk.aimed(16.0)
	wheel_who = p.tag if p and p.tag is Border.Agent else null
	wheel_at = world.uv(aim())


func close_wheel() -> void:
	if not wheel:
		return
	var i := wheel_choice()
	wheel = false
	if scenes.wheel_on:
		scenes.wheel_pick(i)
		return
	if kit.wheel_on:
		kit.wheel_pick(i)
		return
	if i < 0:
		return
	var what: String = Border.ORDERS[i]
	you.do("right", {"follow": "beckon", "auto": "palm"}.get(what, "point"), 1.7)
	command(what, wheel_who, wheel_at)


## Which slice the mouse is in: 0 is the top one, then clockwise. -1 is the middle.
func wheel_choice() -> int:
	if wheel_pick.length() < 40:
		return -1
	var n := wheel_names().size()
	return posmod(roundi(atan2(wheel_pick.x, -wheel_pick.y) / TAU * n), n) if n else -1


## What is written on the wheel, clockwise from the top: orders, or what to do about the people you are looking at.
func wheel_names() -> Array:
	if scenes.wheel_on:
		return scenes.wheel_list().map(func(q: Array) -> String: return q[2])
	if kit.wheel_on:
		return kit.wheel_names()
	return Border.ORDERS.map(func(o: String) -> String: return Border.ORDER_NAMES[o])


func wheel_can(i: int) -> bool:
	return not scenes.wheel_on or scenes.wheel_list()[i][3]


## Where the middle of the picture meets the ground on this side of the fence, up to 45 m away.
func aim() -> Vector3:
	var p := cam.position
	var d := -cam.basis.z
	for i in 150:
		p += d * 0.3
		if p.x > world.line(-p.z).y - 0.7 or p.y < world.ground(p.x, p.z):
			break
	p.y = world.ground(p.x, p.z)
	return p


## The spot on the ground under the mouse, from above.
func ground_at(m: Vector2) -> Vector3:
	var p := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	for i in 600:
		p += d * 0.4
		if p.y < world.surface(p.x, p.z):
			break
	return p


# ---------------------------------------------------------------- talking
## What E would do right now, in words. Empty when there is nothing.
func can_use() -> String:
	return meet.at().do


func use() -> void:
	if halted() or wheel or talk_with:
		return
	if scenes.menu or scenes.cells.menu:
		scenes.use()
		return
	var to := meet.at()
	if to.do == "":
		if not to.p or not to.p.mouth.playing:
			hud.hint(desk.flags.hint())
		return
	match to.kind:
		"held":
			sim.force.let_go()
			return
		"scene":
			scenes.use()
			return
		"cells":
			scenes.cells.use()
			return
		"shore":
			shore.use()
			return
		"drive":
			drive.use()
			return
	var p: Person = to.p
	if p.tag is Border.Agent:
		var w := "bell" if p.woman else "ortiz"
		small_talk[w] = small_talk[w] % 3 + 1
		you.do("right", "palm", 1.4)
		var a: Border.Agent = p.tag
		a.talking = true
		after(speak_as(p, "%s_chat_%d" % [w, small_talk[w]]) + 0.5, func() -> void: a.talking = false)
		return
	if p.tag.state == "runner":
		you.do("right", "halt", 1.6)
		if to.kind == "shout":
			chat.you("Stop! Stay where you are!")
			sim.shout_stop(here, p.tag)
		else:
			sim.catch_(sim.areas[here], p.tag, sim.driven)
		return
	if p.tag.kind != "press":
		chat.start(p)
		return
	talk_with = p.tag
	talk_who = p.part
	var a: Border.Area = sim.areas[here]
	if "ask_" + a.story in lines:
		speak_as(folk.body_of(talk_with), "ask_" + a.story)
	else:
		chat.say(talk_with, 0, Desk.ASKS[a.story])
	hud.choices("The camera is on you.", [["1", Desk._plain("Stand by it", Newsroom.STAND[Newsroom.firm(a.story)])], ["2", sim.newsroom.terms(sim, a)], ["3", Desk._plain("No comment", Newsroom.NONE)]])


func _tale(g: Border.Group) -> String:
	var k := "%s_%s_%d" % [g.kind, g.looks[0], g.tale]
	return k if k in lines else "%s_%s_0" % [g.kind, g.looks[0]]


func _choices() -> void:
	chat.show()


func choose(n: int) -> void:
	if scenes.choose(n):
		return
	var g := talk_with
	if not g or shore.choose(g, n):
		return
	if g.kind == "press":
		if n > 3 or n == 2 and not sim.newsroom.can_promise(sim, sim.areas[here]):
			return
		var c: String = ["stand", "change", "none"][n - 1]
		var p := folk.body_of(g)
		talk_with = null
		hud.choices("", [])
		if p:
			voices.cut(p)
		var area := here
		after(shout("say_" + c) + 0.3, func() -> void:
			if p and p.tag == g:
				speak_as(p, "ask_none" if c == "none" else "ask_more")
			sim.answer(area, c))
		return
	chat.choose(n)


## You decide about whoever you are talking to.
func _verdict(g: Border.Group, v: String) -> void:
	var p := folk.body_of(g)
	if p:
		voices.cut(p)
	you.do("right", {"in": "beckon", "process": "point", "back": "halt"}[v], 2.2)
	chat.stop()
	talk_with = null
	hud.choices("", [])
	var area := here
	after(shout("you_" + v) + 0.1, func() -> void:
		var say := "%s_%s" % [g.looks[0], v]
		if p and p.tag == g and say in lines:
			if g.car and "walked" in lines[say].text:
				chat.say(g, 0, "Then I drove all this way to be told no by a stranger.")
			else:
				speak_as(p, say)
		sim.decide(area, g, v))


func end_talk() -> void:
	sheet.close()
	chat.stop()
	if talk_with:
		talk_with.talking = false
		talk_with = null
		hud.choices("", [])


# ---------------------------------------------------------------- input
func _input(e: InputEvent) -> void:
	if auto or not ready_ or rehearsing:
		return
	if mode == "ground" and not halted():
		var had := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		# a browser only hands over the mouse on a click or a key, not on the scroll that brought you down here
		if OS.has_feature("web") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and e.is_pressed() and (e is InputEventKey and e.physical_keycode != KEY_ESCAPE or e is InputEventMouseButton and e.button_index <= MOUSE_BUTTON_MIDDLE):
			set_mouse()
		if e is InputEventMouseMotion:
			if wheel:
				wheel_pick = (wheel_pick + e.relative).limit_length(130)
			else:
				yaw -= e.relative.x * 0.0021 * mouse
				pitch = clampf(pitch - e.relative.y * 0.0021 * mouse * upside, -1.25, 0.95)
		elif e is InputEventMouseButton and e.pressed and not wheel:
			match e.button_index:
				MOUSE_BUTTON_WHEEL_UP:
					kit.scroll(-1, e.factor)
				MOUSE_BUTTON_WHEEL_DOWN:
					if not kit.scroll(1, e.factor) and _scrolled_out(e.factor):
						rise()
				MOUSE_BUTTON_LEFT:
					if had:  # the click that only gives the mouse to the game does nothing else
						kit.click()
	if e is InputEventKey and not e.echo:
		_key(e.physical_keycode, e.pressed)


var _out := 0.0
var _out_at := 0


## Scrolling out takes you up, but only on purpose: standing still, and three notches in a row.
func _scrolled_out(notch: float) -> bool:
	var now := Time.get_ticks_msec()
	if _keys() != Vector2.ZERO or vel.length() > 0.3:
		_out = 0.0
		return false
	_out = (_out if now - _out_at < 700 else 0.0) + (minf(notch, 1.0) if notch > 0.0 else 1.0)  # a browser counts one notch as several
	_out_at = now
	if _out < 2.9:
		return false
	_out = 0.0
	return true


## Which way the movement keys point: right and forward. The arrow keys work too.
func _keys() -> Vector2:
	var on := func(a: int, b: int) -> float: return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))
	return Vector2(on.call(KEY_D, KEY_RIGHT) - on.call(KEY_A, KEY_LEFT), on.call(KEY_W, KEY_UP) - on.call(KEY_S, KEY_DOWN))


func _key(k: int, down: bool) -> void:
	if start.visible:
		if down:
			start.key(k)
		return
	if report.visible:
		if sim.stakes.over:  # only Enter or the button, so a stray key does not throw the summary away
			if down and k == KEY_ENTER:
				restart()
		elif down and k in [KEY_ENTER, KEY_SPACE, KEY_E, KEY_ESCAPE]:
			report.close()
		return
	if k == KEY_ESCAPE and down:
		if talk_with and not hud.menu_open:
			end_talk()
		elif (scenes.menu or scenes.cells.menu) and not hud.menu_open:
			scenes.shut()
		elif desk.placing:
			desk.placing = false
		elif desk.capital.visible:
			desk.capital.visible = false
		elif desk.flags.opened:
			desk.flags.close()
		elif desk.shop.visible and not hud.menu_open:
			desk.shop.step_back()
		else:
			hud.menu(not hud.menu_open)
		return
	if k == KEY_F11 and down:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if k == KEY_F3 and down:
		readout.toggle()
	if hud.menu_open:
		return
	if k == KEY_Q and mode == "ground":
		if down:
			open_wheel()
		else:
			close_wheel()
		return
	if not down:
		return
	if mode == "map" and not desk.capital.visible:
		var order: Array = ["ca", "tx", "fl"]
		if k in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
			chosen = order[clampi(order.find(chosen) + (1 if k in [KEY_D, KEY_RIGHT] else -1), 0, 2)]
			return
		if k in [KEY_W, KEY_UP, KEY_E, KEY_ENTER, KEY_TAB]:
			enter(chosen)
			return
	var n := k - KEY_0
	match k:
		KEY_N:
			if mode != "ground" and not zooming:
				desk.flags.key()
		KEY_M:
			go_map()
		KEY_F:
			if drive.on:
				drive.lamps = not drive.lamps
				traffic.stir()
			else:
				torch_on = not torch_on
		KEY_V:
			if drive.on:
				drive.behind = not drive.behind
		KEY_TAB:
			if mode == "ground":
				rise()
			elif mode == "area" and not zooming:
				land(chief_spot())  # back into the chief's boots, wherever they stand
		KEY_G:
			if mode != "map":
				gate(not sim.areas[here].open)
		KEY_E:
			if mode == "ground":
				if talk_with and meet.at().kind == "switch":
					chat.turn_to(meet.at().p.part)
				elif talk_with:
					end_talk()
				else:
					use()
			elif mode == "area" and desk.picked and not zooming:
				take(desk.picked)
		KEY_SPACE:
			if mode != "ground":
				pace = 1.0 if pace == 0 else 0.0
		KEY_T:
			scenes.visit()
		KEY_B:
			desk.shop.toggle()
		KEY_J:
			scenes.cells.open = mode == "area" and not scenes.cells.open
		KEY_6, KEY_7, KEY_8, KEY_9:
			if mode == "ground":
				_number(n)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			if mode == "ground":
				_number(n)
			elif mode == "area":
				desk.give(Border.ORDERS[n - 1])


## A number on the ground: an answer while a list is open, else a tool from the belt.
func _number(n: int) -> void:
	if talk_with or scenes.menu or scenes.cells.menu:
		choose(n)
	else:
		kit.choose(n - 1)


func _unhandled_input(e: InputEvent) -> void:
	if auto or not ready_ or halted() or mode == "ground":
		return
	if e is InputEventMouseMotion and mode == "area" and e.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT):
		turn_ -= e.relative.x * 0.004
		lean = clampf(lean + e.relative.y * 0.003, -0.7, 0.7)
	if not (e is InputEventMouseButton and e.pressed):
		return
	if mode == "map":
		if desk.capital.visible:
			return
		if e.button_index == MOUSE_BUTTON_LEFT and desk.on_dc(e.position):
			desk.open_capital(true)
			return
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_WHEEL_UP]:
			var k := desk.pin_at(e.position)
			if e.button_index == MOUSE_BUTTON_WHEEL_UP and not k:  # scrolling anywhere takes the closest one
				for q: String in Border.AREAS:
					if not k or desk.pin(q).distance_to(e.position) < desk.pin(k).distance_to(e.position):
						k = q
			if k:
				enter(k)
		return
	if zooming:
		return
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if height_to <= NEAR + 0.1:
				land(world.uv(ground_at(e.position)) if height < NEAR + 4 else focus)
			else:
				# zoom toward what the mouse is on
				focus = focus.lerp(world.uv(ground_at(e.position)), 0.22)
				height_to = maxf(NEAR, height_to * 0.84)
		MOUSE_BUTTON_WHEEL_DOWN:
			if height_to >= FAR - 0.1:
				go_map()
			height_to = minf(FAR, height_to * 1.19)
		MOUSE_BUTTON_LEFT:
			if desk.placing:
				desk.placing = false
				var q := world.uv(ground_at(e.position))
				if not Sea.by_water(here, q):
					q.x = minf(q.x, -1.2)
				command("spot", desk.picked, q)
			elif desk.shop.visible:
				desk.shop.click(e.position)
			else:
				desk.picked = desk.agent_at(e.position)


# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	if not ready_ or scenes.frozen:
		return
	if args.has("trace"):
		_trace()
	front.tick()  # the music also goes on while everything else waits
	var real := minf(dt, 0.35)  # on a slow computer you still walk at full speed, only less smoothly
	dt = minf(dt, 0.05)
	if halted():
		return
	clock += dt
	voices.tick(dt)
	Gauge.start()
	sim.tick(dt * (1.0 if mode == "ground" else pace))
	Gauge.lap("rules")
	if sim.stakes.over:  # the career is over, whatever you were doing
		if talk_with:
			end_talk()
		wheel = false
		report.open_end()
		hud.tick(0.0)
		return
	if sim.report and not talk_with and not wheel and (not auto or args.has("report")):
		report.open(sim.report)
		return
	for q in later.duplicate():
		q["in"] -= dt
		if q["in"] <= 0:
			later.erase(q)
			q.f.call()
	map_zoom = move_toward(map_zoom, 0.0 if mode == "map" else 1.0, real / 0.9)
	if (mode == "map" and map_zoom <= 0.0) or (mode != "map" and map_zoom >= 1.0):
		zooming = false
	desk.lay_map(map_zoom, here if map_zoom > 0 else "")
	var seen := world.get_parent() != null and (mode != "map" or map_zoom > 0)
	if mode == "map" and not seen and world.get_parent():
		folk.clear()
		remove_child(world)
	if seen:
		if mode == "ground":
			sim.player = world.uv(pos)
			sim.player_face = Vector2(-sin(yaw), cos(yaw))
			var steps := maxi(1, ceili(real / 0.05))
			for i in steps:
				_move(real / steps)
			_camera(real)
			scenes.shake(cam)
			you.tick(real, 0.0)
			if film:
				film.call()
			if talk_with and (not talk_with in sim.areas[here].groups or folk.person(talk_with, talk_who) and folk.person(talk_with, talk_who).position.distance_to(pos) > 4.6 and folk.body_of(talk_with).position.distance_to(pos) > 4.6):
				end_talk()
		else:
			_overhead(real)
			_show_chief(dt)
		if fly < 1.0:
			fly = minf(1.0, fly + dt / 0.85)
			var k := smoothstep(0.0, 1.0, fly)
			cam.transform = fly_from.interpolate_with(cam.transform, k)
			cam.fov = lerpf(fly_fov, cam.fov, k)
			you.visible = mode == "ground" and fly > 0.93
			post_rect.visible = mode == "ground" and fly > 0.5
		Gauge.lap("camera")
		traffic.sync(dt * (1.0 if mode == "ground" else maxf(pace, 0.0)))
		Gauge.lap("cars")
		folk.sync(dt * (1.0 if mode == "ground" else maxf(pace, 0.0)))
		Gauge.lap("people")
		shore.sync(dt)
		Gauge.lap("shore")
		scenes.tick(dt * (1.0 if mode == "ground" else maxf(pace, 0.0)))
		Gauge.lap("scenes")
		kit.tick(dt)
		meet.tick(real)
		Gauge.lap("hands")
		routes.tick(dt)
		Gauge.lap("routes")
		skies.tick(real, true)
		world.set_hour(sim.hour())
		Gauge.lap("sky")
		yard.tick(dt)
		Gauge.lap("yard")
		var lamps: bool = drive.lamps if drive.on else torch_on
		torch.visible = mode == "ground" and lamps and world.dark > 0.3
		drive.light(torch)
		if torch.visible and not drive.on:
			var near: float = cam.position.distance_to(meet.now.p.position) if meet.now.p else 9.0
			torch.light_energy = move_toward(torch.light_energy, TORCH * lerpf(0.28, 1.0, smoothstep(1.2, 5.5, near)), dt * 14.0)
		drive.tick(dt)
		world.animate(clock, sim.areas[here].open, dt)
		world.get_node("Motes").position = cam.position
	else:
		skies.tick(real, false)
	for k in {"wind": -19.0, "mic": -20.0}:  # low, so that each place's own sounds (ambience.gd) are heard over them
		var want: float = {"wind": -19.0, "mic": -20.0}[k] + ambience.shelter() if mode == "ground" else (-28.0 if mode == "area" and k == "wind" else -60.0)
		sounds[k].volume_db = lerpf(sounds[k].volume_db, want, 1.0 - exp(-dt * 3.0))
	if not auto:
		if sim.washington < 22 and clock > _quiet.get("hayes_low", 20.0):
			_quiet.hayes_low = clock + 240
			hud.say(0.5, "hayes_low")
		if sim.public < 22 and clock > _quiet.get("hayes_public", 20.0):
			_quiet.hayes_public = clock + 240
			hud.say(0.5, "hayes_public")
	Gauge.lap("other")
	hud.tick(dt)
	Gauge.lap("hud")
	desk.tick(dt)
	Gauge.lap("desk")
	Gauge.frames += 1


var _traced := 0


## --trace prints where you are ten times a second, so a test that presses real keys can see what they did.
func _trace() -> void:
	var now := Time.get_ticks_msec()
	if now - _traced < 100:
		return
	_traced = now
	print("TRACE ", JSON.stringify({"mode": mode, "clock": snappedf(clock, 0.01), "halted": halted(), "asks": start.visible, "set": options.trace(), "at": hud.pause.trace(), "x": snappedf(pos.x, 0.01), "z": snappedf(pos.z, 0.01), "yaw": snappedf(yaw, 0.001), "pitch": snappedf(pitch, 0.001), "eye": snappedf(cam.position.y, 0.01),
		"u": snappedf(world.uv(pos).x, 0.1) if world else 0.0, "w": snappedf(world.uv(pos).y, 0.1) if world else 0.0,
		"v": snappedf(vel.length(), 0.01), "mouse": Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "fps": Engine.get_frames_per_second(), "height": snappedf(height, 0.1), "zooming": zooming, "fu": snappedf(focus.x, 0.1), "fv": snappedf(focus.y, 0.1), "turn": snappedf(turn_, 0.01), "chosen": chosen, "here": here,
		"story": hud.talk_fact.text if hud.talk_box.visible else "", "sea": shore.trace() if mode != "map" else [],
		"fund": sim.works.fund, "built": sim.works.things.get(here, []).map(func(q: Works.Thing) -> Array: return [q.item, q.spot, q.level, snappedf(q.left, 0.1)]), "shop": desk.shop.visible,
		"flags": desk.flags.list.map(func(q: Dictionary) -> String: return "%s %s" % [q.what, q.area]), "opened": desk.flags.opened.get("what", ""), "trouble": sim.trouble.here(here).kind if here and sim.trouble.here(here) else "", "stage": sim.trouble.here(here).stage if here and sim.trouble.here(here) else "", "day": sim.day, "hour": snappedf(sim.hour(), 0.1), "radio": hud.radio.visible, "urgent": hud.urgent_text.text, "can": meet.now.do, "name": meet.called(meet.now.p) if meet.now.p else "", "tool": kit.tool(), "cuffing": sim.force.cuffing.get("stage", ""), "talk": talk_with != null, "who": talk_who if talk_with else -1,
		"near": folk.people.values().filter(func(p: Person) -> bool: return mode == "ground" and p.tag is Border.Group and p.position.distance_to(pos) < 14.0).map(func(p: Person) -> Array:
			return [p.tag.id, p.part, p.tag.looks[p.part] if p.part < p.tag.looks.size() else "", p.tag.looks.size(), p.tag.state, snappedf(p.position.x, 0.01), snappedf(p.position.y + (0.95 if p.who.begins_with("child") else 1.4), 0.01), snappedf(p.position.z, 0.01), snappedf(p.tag.speed, 0.1), snappedf(p.tag.stun, 0.1)]),
		"reports": sim.stakes.reports.slice(-4).map(func(q: Dictionary) -> String: return "%s: %s" % [q.from, q.text]),
		"voices": [voices.banks.keys(), voices.missing.size(), voices.talking.size()],
		"odd": sim.areas[here].groups.filter(func(g: Border.Group) -> bool: return mode == "ground" and g.story != null and g.story.sit != "").map(func(g: Border.Group) -> Array: return [g.id, g.story.sit, g.story.lie, g.story.souls.map(func(q: Stories.Soul) -> float: return snappedf(q.nerve, 0.01))]) if here else [],
		"public": snappedf(sim.public, 0.1), "said": hud.note_text.text, "cars": _trace_cars()}))


## Where the doors are that you can walk up to: of the patrol car, and of whoever waits at a booth.
func _trace_cars() -> Dictionary:
	if not Cars.has(here):
		return {}
	var c := sim.patrol.of(here).car
	var at := []
	for g in sim.areas[here].groups:
		if g.car and g.seated and g.state in ["line", "check"] and g.car.nose().x < 1.0:
			at.append([snappedf(g.car.door().x, 0.1), snappedf(g.car.door().y, 0.1)])
	return {"on": drive.on, "speed": snappedf(c.speed, 0.1), "at": [snappedf(c.mid().x, 0.1), snappedf(c.mid().y, 0.1)], "door": [snappedf(c.door().x, 0.1), snappedf(c.door().y, 0.1)], "windows": at, "waiting": Cars.words(sim.areas[here])}


func _overhead(dt: float) -> void:
	if not auto and not zooming:
		var w := _keys()
		# screen directions, laid onto the ground: u points right of the fence, v along it
		var f := Vector2(-sin(turn_), cos(turn_))
		var r := Vector2(cos(turn_), sin(turn_))
		focus += (f * w.y + r * w.x) * dt * height * 0.75
		var far: Array = World.LIMITS[here].focus
		focus = focus.clamp(far[0], far[1])
	height = lerpf(height, height_to, 1.0 - exp(-dt * 4.5))
	var tilt := lerpf(deg_to_rad(27), deg_to_rad(50), smoothstep(NEAR, 60.0, height))
	tilt = clampf(tilt + lean, deg_to_rad(12), deg_to_rad(86))
	world.sun.directional_shadow_max_distance = maxf(230.0, height * 2.2)
	var at := world.at(focus.x, focus.y)
	at.y = world.surface(at.x, at.z) + 1.0
	cam.basis = Basis.from_euler(Vector3(-tilt, turn_, 0))
	cam.position = at + cam.basis.z * height
	cam.position.y = maxf(cam.position.y, world.surface(cam.position.x, cam.position.z) + 2.5)
	cam.fov = 48


func _move(dt: float) -> void:
	var want := auto_move
	var jog := false
	if not auto:
		want = _keys()
		jog = Input.is_physical_key_pressed(KEY_SHIFT)
	if sim.trouble.you_down > 0:
		want = Vector2.ZERO
	if drive.on:
		drive.move(want, drive.brake if auto else Input.is_physical_key_pressed(KEY_SPACE), dt)
		return
	if want.length() > 1:
		want = want.normalized()
	var sp := JOG if jog else WALK
	if want.y < 0:
		sp *= 0.7
	var dir := Vector2(cos(yaw), -sin(yaw)) * want.x + Vector2(-sin(yaw), -cos(yaw)) * want.y
	vel = vel.lerp(dir * sp, 1.0 - exp(-dt * (11.0 if want != Vector2.ZERO else 14.0)))
	var was := world.uv(pos)
	var p := Vector2(pos.x, pos.z) + vel * dt
	# the fence stops you; the open gate is the way through
	var far: Dictionary = World.LIMITS[here]
	p.y = clampf(p.y, -far.walk[1], -far.walk[0])
	var l := world.line(-p.y)
	var hole := traffic.way_out(was.y)
	var gateway := hole != Vector2.ZERO
	if gateway and absf(was.x) < 0.7:
		p.y = clampf(p.y, -world.gate - hole.y, -world.gate - hole.x)
	elif was.x <= 0 and not gateway:
		p.x = minf(p.x, l.y - 0.48)
	elif was.x > 0 and not gateway:
		p.x = maxf(p.x, l.y + 0.48)
	p = shore.hold(p, l, far)
	p = world.footing(Vector2(pos.x, pos.z), p)
	for cx in range(-1, 2):
		for cz in range(-1, 2):
			for o in world.solids.get(Vector2i(floori(p.x / 4) + cx, floori(p.y / 4) + cz), []):
				p = _apart(p, Vector2(o.x, o.y), o.z + 0.25)
	p = traffic.push(p)
	for k in folk.people:
		var b: Person = folk.people[k]
		p = _around(p, Vector2(b.position.x, b.position.z), 0.5, dir)
	pos.x = p.x
	pos.z = p.y
	pos.y = lerpf(pos.y, shore.ground(p.x, p.y), 1.0 - exp(-dt * 14.0))
	# steps
	var v := vel.length()
	var before := stride
	stride += v * dt / ((0.76 if v < 2.2 else 1.05) * steps.stride_factor())
	if v > 0.4 and floorf(stride) != floorf(before):
		bump_v -= 0.16 + v * 0.10
		steps.land(v)
	steps.breathe(v, dt)


## Like _apart, but walking straight into someone slides you past them instead of stopping you dead.
func _around(p: Vector2, c: Vector2, r: float, way: Vector2) -> Vector2:
	var d := p - c
	if d.length() >= r or way.length() < 0.1:
		return _apart(p, c, r)
	var side := way.orthogonal().normalized()
	if side.dot(d) < 0.0:
		side = -side
	return c + (d.normalized() + side * 0.06).normalized() * r


func _apart(p: Vector2, c: Vector2, r: float) -> Vector2:
	var d := p - c
	return c + d.normalized() * r if d.length() < r and d.length() > 0.001 else p


func _camera(dt: float) -> void:
	if drive.on:
		drive.camera(dt)
		smear = Vector2.ZERO
		flare = 0.0
		post.set_shader_parameter("flare", 0.0)
		post.set_shader_parameter("smear", smear)
		post.set_shader_parameter("t", fmod(clock, 60.0))
		return
	# the camera is strapped to a vest: it lags behind the turn and overshoots a little
	var target := Vector2(look.x + wrapf(yaw - look.x, -PI, PI), pitch)
	var stiff := lerpf(900.0, 170.0, sway)
	var steps := maxi(1, ceili(dt / 0.008))
	for i in steps:
		var h := dt / steps
		look_v += ((target - look) * stiff - look_v * 2.0 * sqrt(stiff) * 0.72) * h
		look += look_v * h
		bump_v += (-bump * 260.0 - bump_v * 17.0) * h
		bump += bump_v * h
	var v := vel.length()
	var w := clampf(v / WALK, 0.0, 1.7) * sway
	var ph := stride * PI
	var bob := Vector3(sin(ph) * 0.030, -absf(cos(ph)) * 0.034 + 0.02, 0) * w
	var idle := Vector2(sin(clock * 0.9) + 0.5 * sin(clock * 2.3 + 1.0), sin(clock * 1.25 + 2.0) + 0.4 * sin(clock * 3.1)) * 0.0032 * sway
	var hand := Vector2(sin(ph + 0.4) * 0.011 + sin(clock * 5.3) * 0.002, sin(ph * 2.0) * 0.008 + sin(clock * 6.7 + 1.0) * 0.002) * w
	roll = lerpf(roll, clampf(-look_v.x * 0.035, -0.10, 0.10), 1.0 - exp(-dt * 7.0))
	var side := vel.dot(Vector2(cos(yaw), -sin(yaw)))
	var b := Basis.from_euler(Vector3(look.y + idle.y + hand.y + bump * 0.16 * sway, look.x + idle.x + hand.x, roll * sway + sin(ph) * 0.012 * w - side * 0.008 * sway))
	cam.basis = b
	cam.position = pos + Vector3(0, EYE + bump * 0.30 * sway, 0) + b * bob + Vector3(-sin(look.x), 0, -cos(look.x)) * 0.12
	cam.fov = 74.0

	# lens
	var turned := Vector2(wrapf(look.x - last_look.x, -PI, PI), look.y - last_look.y)
	last_look = look
	var shutter := turned * (0.016 / maxf(dt, 0.001)) * 0.42 / deg_to_rad(cam.fov)
	smear = smear.lerp(Vector2(shutter.x * 0.6, shutter.y).limit_length(0.07), 0.6)
	var facing := (-cam.basis.z).dot(world.sun_dir)
	var want := 0.0
	if facing > 0.1:
		post.set_shader_parameter("sun_uv", cam.unproject_position(cam.position + world.sun_dir * 100.0) / get_viewport().get_visible_rect().size)
		want = smoothstep(0.35, 0.95, facing) * _sun_seen() * world.glare
	flare = lerpf(flare, want, 1.0 - exp(-dt * 9.0))
	glitch = maxf(0.0, glitch - dt * 3.0)
	post.set_shader_parameter("flare", flare)
	post.set_shader_parameter("smear", smear)
	post.set_shader_parameter("amount", effects)
	post.set_shader_parameter("clean", 0.0)
	post.set_shader_parameter("glitch", glitch * effects)
	post.set_shader_parameter("t", fmod(clock, 60.0))


## How much of the sun shows past the fence from here: it flickers through the gaps as you walk.
func _sun_seen() -> float:
	var q := world.uv(pos)
	if world.sun_dir.x < 0.05 or q.x > 0:
		return 1.0
	if absf(q.x) < 7.5 and absf(q.y) < 5.5:
		return 0.0  # under the canopy
	var l := world.line(-pos.z)
	var gap := l.y - cam.position.x
	var up := cam.position.y + gap / world.sun_dir.x * world.sun_dir.y - world.ground(l.y, pos.z)
	if up > (3.3 if here == "fl" else 5.6):
		return 1.0
	var along := cam.position.z + gap / world.sun_dir.x * world.sun_dir.z
	var f := absf(fposmod(along, 0.25) - 0.125) / 0.125
	return 0.45 + 0.35 * smoothstep(0.35, 0.8, f)


# ---------------------------------------------------------------- automatic runs
func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run_auto() -> void:
	if args.has("selftest"):
		await _selftest()
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if args.has("hour"):  # start at another time of day
		sim.clock = fposmod(float(args.hour) - Border.DAWN, 24.0) * Border.HOUR
	if args.has("day"):  # on another day of the week, with the arrivals that belong to it
		sim.waves.jump(sim, int(args.day), sim.clock / Border.HOUR)
	if args.has("built"):  # start with these standing in Texas, see Shop.stage
		desk.shop.stage("build:" + args.built)
	for i in int(args.get("run", "45")) * 10:
		sim.tick(0.1)
	if args.has("measure"):
		var m := Measure.new()
		m.game = self
		add_child(m)
		await m.run(args.measure)
	elif args.has("tour"):
		await _tour()
	elif args.has("film"):
		await Film.new().run(self)
	elif args.has("smooth"):
		await _smooth()
	elif args.has("bench"):
		await _bench()
	else:
		for one in args.shot.split(";"):
			await _shot(one.split(","))
	print("DONE")
	get_tree().quit()


func _stand(k: String, u: float, v: float, y: float, p: float) -> void:
	await enter(k)
	map_zoom = 1.0
	zooming = false
	focus = Vector2(u, v)
	_overhead(0.0)
	land(Vector2(u, v))
	fly = 1.0
	you.visible = true
	yaw = deg_to_rad(y)
	pitch = deg_to_rad(p)
	look = Vector2(yaw, pitch)
	last_look = look


## Holds an area's weather still for a picture or a speed run: "storm:1+wind:0.5", or "clear".
func _hold_weather(k: String, what: String) -> void:
	var sky := {}
	for s in what.split("+"):
		sky[s.get_slice(":", 0)] = float(s.get_slice(":", 1))
	sky.wet = sky.get("wet", maxf(sky.get("storm", 0.0), sky.get("rain", 0.0) * 0.75))
	skies.held = sky.has("flash")
	sim.weather.fixed[k] = sky
	sim.weather.step(sim.clock)


func _shot(q: PackedStringArray) -> void:
	if args.has("clean"):
		hud.offset.y = 1e5
		desk.offset.y = 1e5
	scenes.frozen = false
	var what: String = q[7] if q.size() > 7 else ""
	var papers := what if what.begins_with("papers") else ""
	if papers:  # talk to someone first, then see papers_ui.gd
		what = "talk"
		end_talk()
	if what == "press":
		sim.areas[q[1]].press_wait = 0
		sim._call_press(sim.areas[q[1]], "turned")
		for i in 450:
			sim.tick(0.1)
	if what.begins_with("h"):  # at this hour
		sim.clock = fposmod(float(what.substr(1)) - Border.DAWN, 24.0) * Border.HOUR
	if q.size() > 8:  # and this weather: kind:level+kind:level
		_hold_weather(q[1], q[8])
	traffic.stage(what, float(q[3]) - 7.0, float(q[4])) if what.begins_with("cars ") else traffic.parked.clear()  # in front of you
	if what.begins_with("queue"):  # so many cars in the lanes
		sim.cars.fill(sim, sim.areas[q[1]], int(what.get_slice(" ", 1)))
	drive.out()
	if what == "report":  # the end of the first day, played by the rules as they stand
		sim.clock = Border.DAY * sim.day - 1.0
		for i in 20:
			sim.tick(0.1)
		report.open(sim.report)
	if what == "washington":
		desk.open_capital(true)
	if what == "choice":
		sim.stakes.ask(sim, "forged_case" if q[1] == "fl" else ("ranch" if q[1] == "ca" else "hospital"), q[1])
	if what == "hard":  # a bad stretch: strained towns and little trust
		sim.stakes.towns.tx = {"hospitals": 88.0, "costs": 92.0, "media": 40.0}
		sim.stakes.strain.tx = 1
		sim.public = 19.0
		sim.stakes.ask(sim, "rent", "tx")
	if what == "lost" or what == "term":  # a whole career, then the closing screen
		var b: Script = load("res://balance.gd")
		if what == "term":
			b.play(sim, "balanced")
		else:
			b.play(sim, "nothing")
		report.open_end()
	if what == "radio":
		hud.say(0, "vega_slipped")
	if what.begins_with("sea"):
		shore.stage(what, q[1])
	if q[2] == "map":
		here = q[1]
	elif q[2] == "area":
		await enter(q[1])
		map_zoom = 1.0
		zooming = false
		focus = Vector2(float(q[3]), float(q[4]))
		height = float(q[5])
		height_to = height
		turn_ = deg_to_rad(float(q[6]))
		if what == "pick":
			desk.picked = sim.areas[here].agents[1]
		desk.rules_box.visible = what == "rules"
		if what.begins_with("trouble"):
			await scenes.stage(what, Vector2.ZERO, 0, 0)
		elif what.begins_with("jail"):
			await scenes.cells.stage(what, Vector2.ZERO, 0, 0)
	else:
		await _stand(q[1], float(q[3]), float(q[4]), float(q[5]), float(q[6]))
		await _frames(3)
		if what.begins_with("drive"):
			drive.stage(what, float(q[3]), float(q[4]), deg_to_rad(float(q[5])))
		if what.begins_with("trouble"):  # where you stand is then measured from the scene
			await scenes.stage(what, Vector2(float(q[3]), float(q[4])), float(q[5]), float(q[6]))
		elif what.begins_with("jail"):
			await scenes.cells.stage(what, Vector2(float(q[3]), float(q[4])), float(q[5]), float(q[6]))
		elif what.begins_with("kit"):
			await kit.stage(what, Vector2(float(q[3]), float(q[4])), float(q[5]), float(q[6]))
		match what:
			"note":  # something arrives while you are standing there
				sim.stakes.ask(sim, "hospital", here)
				hud.say(0, "vega_slipped")
			"wheel":
				open_wheel()
				wheel_pick = Vector2(95, 10)
			"talk", "press", "point":
				while what != "press" and not sim.areas[here].line().any(func(g: Border.Group) -> bool: return g.state == "line"):
					sim.tick(0.1)
				var l: Array[Border.Group] = sim.areas[here].line().filter(func(g: Border.Group) -> bool: return g.state == "line")
				var g: Border.Group = sim.areas[here].press if what == "press" else l[0]
				await _stand(q[1], g.pos.x + float(q[3]), g.pos.y + float(q[4]), 0, float(q[6]))
				var to: Vector3 = world.at(g.pos.x, g.pos.y) - pos  # look at them
				yaw = atan2(-to.x, -to.z) + deg_to_rad(float(q[5]))
				look = Vector2(yaw, pitch)
				last_look = look
				await _frames(2)
				if what != "point":
					use()
		if what.begins_with("sea"):
			await shore.pose_shot(what, float(q[3]), float(q[4]), float(q[5]), float(q[6]))
	if papers:
		await sheet.stage(papers)
	if what.begins_with("build"):
		desk.shop.stage(what)
	await _frames(int(args.get("warm", "60")))
	if OS.has_feature("web"):  # the test page takes the picture itself
		print("SHOT ", q[0], " people ", folk.people.size())
		await get_tree().create_timer(2.5).timeout
		return
	get_viewport().get_texture().get_image().save_png(q[0] + ".png")
	print("SHOT ", q[0], " people ", folk.people.size())


func _wait(sec: float) -> void:
	var to := clock + sec
	while clock < to:
		await get_tree().process_frame


## Turn smoothly toward a point, the way a hand on the mouse would.
func _face(at: Vector3, sec: float) -> void:
	var from := Vector2(yaw, pitch)
	var d := at - cam.position
	var to := Vector2(yaw + wrapf(atan2(-d.x, -d.z) - yaw, -PI, PI), atan2(d.y, Vector2(d.x, d.z).length()))
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		t = minf(1.0, t + get_process_delta_time() / sec)
		var q := from.lerp(to, smoothstep(0.0, 1.0, t))
		yaw = q.x
		pitch = q.y


## A short film of the real game: map, area, eye level, a decision, and back out. Record it with --write-movie.
func _tour() -> void:
	hud.say(0.3, "open_1")
	await _wait(3.5)
	await enter("tx")
	await _wait(3.5)
	height_to = 24
	await _wait(2.0)
	height_to = 14
	focus = Vector2(-4, 2)
	await _wait(1.6)
	while not sim.areas.tx.line().any(func(q: Border.Group) -> bool: return q.state == "line"):
		await _wait(0.2)
	var g: Border.Group = sim.areas.tx.line().filter(func(q: Border.Group) -> bool: return q.state == "line")[0]
	g.talking = true
	land(g.pos + Vector2(-2.3, 0.4))
	await _wait(1.0)
	await _face(folk.body_of(g).eyes() - Vector3(0, 0.15, 0), 0.9)
	auto_move = Vector2(0, 1)
	while pos.distance_to(folk.body_of(g).position) > 2.2:
		await get_tree().process_frame
	auto_move = Vector2.ZERO
	await _wait(0.5)
	use()
	await _wait(8.0)
	choose(1)
	await _wait(4.5)
	rise()
	await _wait(2.5)
	go_map()
	await _wait(2.0)
	await enter("fl")
	await _wait(3.5)
	go_map()
	await _wait(1.6)
	await enter("ca")
	await _wait(3.5)


## Walks the line, turns around, goes up and comes back down, and reports every frame that took much too long.
func _smooth() -> void:
	var where: PackedStringArray = args.smooth.split(",") if args.smooth else PackedStringArray(["tx"])
	if where.size() > 1:  # --smooth=fl,storm:1+wind:1
		_hold_weather(where[0], where[1])
	var all: Array[float] = []
	for part in ["walk", "turn", "up", "down"]:
		if part == "walk":
			await _stand(where[0], -9.5, -30, 0, -3)
		elif part == "up":
			rise()
		elif part == "down":
			land(Vector2(-8, 3))
		var ms: Array[float] = []
		var notes: Array[String] = []
		var last := Time.get_ticks_usec()
		var from := last
		var sky := world._sky_at
		var bodies := folk.get_child_count()
		while last - from < (12e6 if part == "walk" else 7e6):
			if part == "walk":
				pos.z -= 0.0045 * (ms[-1] if ms else 0.0)
			elif part == "turn":
				yaw += 0.0009 * (ms[-1] if ms else 0.0)
			await get_tree().process_frame
			var n := Time.get_ticks_usec()
			ms.append((n - last) / 1000.0)
			if ms[-1] > 25.0:
				notes.append("%4.0f ms at %.1f s%s%s%s" % [ms[-1], (n - from) / 1e6, " (ways lit)" if routes.visible else ""," (sky)" if world._sky_at != sky else "", " (new body)" if folk.get_child_count() != bodies else ""])
			sky = world._sky_at
			bodies = folk.get_child_count()
			last = n
		all.append_array(ms)
		ms.sort()
		notes.sort()
		notes.reverse()  # the worst first
		print("BENCH SMOOTH %s: middle %.1f ms, slowest 1 in 100 %.1f ms, slowest %.1f ms, %d frames over 25 ms: %s" % [part, ms[ms.size() / 2], ms[int(ms.size() * 0.99)], ms[-1], notes.size(), ", ".join(notes.slice(0, 7))])


func _bench() -> void:
	for q in [["tx", "queue"], ["tx", "queue above"], ["tx", "ground"], ["tx", "line"], ["ca", "ground"], ["fl", "ground"], ["ca", "beach"], ["tx", "area"], ["ca", "area"], ["fl", "area"], ["ca", "shore"]]:
		if args.bench and q[0] != args.bench:  # --bench=ca for one area only
			continue
		if q[1] == "ground":
			await _stand(q[0], -8, -3, -80, -3)
		elif q[1] == "queue":  # beside a full queue
			_hold_weather("tx", "clear")
			sim.cars.fill(sim, sim.areas.tx, 14)
			await _stand("tx", 6, -9.0, -35, -3)
		elif q[1] == "line":  # in front of the first in line, close enough to talk to them
			await _stand(q[0], 0.9, 0.1, 30, 0)
		elif q[1] == "beach":  # back along the beach at the bluff and the crossing
			await _stand(q[0], -40, 128, 160, 0)
		else:
			await enter(q[0])
			map_zoom = 1.0
			if q[1] == "shore":
				focus = Vector2(-60, 90)
				height_to = FAR
				await _frames(200)
		await _frames(50)
		var a := Time.get_ticks_usec()
		var worst := 0
		var last := a
		for i in 240:
			await get_tree().process_frame
			var n := Time.get_ticks_usec()
			worst = maxi(worst, n - last)
			last = n
		var script := Time.get_ticks_usec()
		for i in 60:
			_process(1.0 / 60.0)
		script = Time.get_ticks_usec() - script
		print("BENCH %s %s fps=%.1f worst_ms=%.1f script_ms=%.2f draws=%d tris=%d people=%d" % [q[0], q[1], 240.0 / ((last - a) / 1e6), worst / 1000.0, script / 60000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), folk.people.size()])


## Into the patrol car with E, along the fence, another view, and out again.
func _drive_test(check: Callable, run: Callable) -> void:
	if here != "tx" or mode != "ground":
		await enter("tx")
		run.call(40)
		land(Vector2(-14, 20))
		run.call(30)
	for q in sim.areas.tx.agents:  # nobody else takes it
		q.order = "gate"
	sim.patrol = Patrol.new()
	var c := sim.patrol.of("tx").car
	var at := c.door()
	pos = world.at(at.x - 0.2, at.y)
	var to := world.at(c.mid().x, c.mid().y) - pos
	yaw = atan2(-to.x, -to.z)
	pitch = 0.0
	look = Vector2(yaw, pitch)
	run.call(2)
	check.call(can_use() == "Drive", "at the door of the patrol car you can drive it (%s)" % can_use())
	_key(KEY_E, true)
	run.call(20)
	check.call(drive.on and you.visible and you.body.position.distance_to(world.at(c.seat().x, c.seat().y)) < 1.0 and sim.player.distance_to(c.seat()) < 0.1, "E puts you at the wheel")
	auto_move = Vector2(0, 1)
	run.call(60)
	auto_move = Vector2.ZERO
	check.call(c.speed > 5.0 and c.mid().y > 18.0, "W drives it (%.0f km/h)" % (c.speed * 3.6))
	check.call(can_use() == "", "nobody gets out while it moves")
	_key(KEY_V, true)
	run.call(20)
	check.call(cam.position.distance_to(world.at(c.mid().x, c.mid().y)) > 4.0, "V shows it from behind")
	_key(KEY_V, true)
	drive.brake = true
	run.call(80)
	drive.brake = false
	check.call(c.speed == 0.0 and can_use() == "Get out", "the brake stops it")
	_key(KEY_E, true)
	run.call(5)
	check.call(not drive.on and you.visible and world.uv(pos).distance_to(c.mid()) < 2.6 and world.uv(pos).distance_to(c.mid()) > 1.2, "and E lets you out beside it")
	# going up to the view from above leaves the car where it is
	pos = world.at(c.door().x, c.door().y)
	drive.use() if drive.can_use() else null
	rise()
	run.call(30)
	check.call(mode == "area" and not drive.on and sim.patrol.of("tx").idle(), "and nobody is left at the wheel when you go up")


## From the gate down the patrol road to the ocean, and everything that should stop you there.
func _beach_test(check: Callable, run: Callable) -> void:
	var sea := world.water
	pos = world.at(-9.5, 14)
	var steps := 0
	while world.ground(pos.x, pos.z) > sea + 0.1 and steps < 3500:
		var ahead := world.line(-pos.z + 5.0).x  # keep to the road
		yaw = atan2(pos.x - ahead, 5.0)
		run.call(1)
		steps += 1
	var line: Array = world.data.shore.line
	var here_ := world.uv(pos)
	var off := INF
	for q: Array in line:
		off = minf(off, here_.distance_to(Vector2(q[0], q[1])))
	check.call(off < 6.0, "ca: you can walk from the gate to the water (%d seconds, %.1f m from the waterline in the data)" % [steps / 20, off])
	run.call(900)
	var deep := sea - world.ground(pos.x, pos.z)
	check.call(deep > 0.5 and deep < World.WADE + 0.1, "ca: deep water stops you (%.2f m)" % deep)
	yaw = -PI / 2
	run.call(400)
	check.call(world.uv(pos).x < -0.4 and world.uv(pos).x > -1.5, "ca: the fence stops you in the surf (%.2f)" % world.uv(pos).x)
	var q: Array = line[line.size() / 2]
	pos = world.at(q[0] + q[2] * 20.0, q[1] + q[3] * 20.0)
	yaw = atan2(-q[2], q[3])
	run.call(900)
	check.call(world.ground(pos.x, pos.z) < sea + 7.0, "ca: the bluff is too steep to climb")
	for end: Vector2 in World.LIMITS.ca.land:  # and nobody comes down in the ocean
		land(end)
		check.call(world.ground(pos.x, pos.z) > sea - World.WADE, "ca: you land where you can stand")
	check.call(line.all(func(p: Array) -> bool: return absf(world.at(p[0], p[1]).y - sea) < 0.15), "ca: the waterline in the data is where the water is")


## Goes through every view and control the way a player would. The rules themselves are tested in border_test.gd.
## A script error ends a part of the self test early and says nothing, so it counts as a failure.
class Errors extends Logger:
	var seen: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			seen.append("%s:%d %s" % [file, line, rationale if rationale else code])


func _selftest() -> void:
	var errors := Errors.new()
	OS.add_logger(errors)
	get_window().size = Vector2i(1600, 900)  # without a screen it is square, and everything fits
	var bad: Array[String] = []
	var check := func(ok: bool, what: String) -> void:
		print("PASS " if ok else "FAIL ", what)
		if not ok:
			bad.append(what)
	var run := func(n: int) -> void:
		for i in n:
			_process(0.05)
	for l in lines:
		if not in_person(l) and not lines[l].stream:
			check.call(false, "voice for " + l)
	for k: String in Border.KINDS:  # nobody may be left without words
		for look_: String in {"family": ["mother"], "asylum": ["elder", "youth"], "worker": ["worker"], "visitor": ["youth", "elder", "mother"]}[k]:
			for end in ["0", "ask_y", "ask_n"]:
				check.call("%s_%s_%s" % [k, look_, end] in lines, "%s %s has the line %s" % [k, look_, end])
	if args.selftest == "people":  # only this part, for a quick look
		await enter("tx")
		run.call(40)
		await meet.selftest(check, run)
		await meet.selftest_each(check, run)
		await kit.selftest(check, run)
		await scenes.selftest(check, run)
		check.call(errors.seen.is_empty(), "no script errors %s" % [errors.seen])
		print("SELFTEST PEOPLE ", "OK" if bad.is_empty() else "FAILED %d" % bad.size())
		get_tree().quit(0 if bad.is_empty() else 1)
		return
	run.call(20)
	check.call(mode == "map" and desk.map.visible and world.get_parent() == null, "you start on the map")
	for k: String in Border.AREAS:
		var others := Border.AREAS.filter(func(o: String) -> bool: return o != k)
		await enter(k)
		run.call(40)
		check.call(mode == "area" and not zooming and folk.people.size() >= 4, "%s: zoomed in, %d people" % [k, folk.people.size()])
		var g: Border.Agent = sim.areas[k].agents[0]
		check.call(folk.body_of(g).position.distance_to(world.at(g.pos.x, g.pos.y)) < 0.5, "%s: bodies are where the border says" % k)
		var before: float = sim.areas[others[0]].count["in"] + sim.areas[others[1]].count["in"] + sim.areas[others[0]].count.process + sim.areas[others[1]].count.process
		land(Vector2(-7.5, 3))
		run.call(1200)
		await get_tree().process_frame  # steps without a real frame pile up work, and thousands of them take minutes to catch up on
		var now: float = sim.areas[others[0]].count["in"] + sim.areas[others[1]].count["in"] + sim.areas[others[0]].count.process + sim.areas[others[1]].count.process
		check.call(now > before, "%s: the other two kept working (%d more people)" % [k, now - before])
		# walk into the fence
		pos = world.at(-3, -45 if Cars.has(k) else -14)
		yaw = -PI / 2
		auto_move = Vector2(0, 1)
		run.call(140)
		check.call(world.uv(pos).x < -0.4, "%s: the fence stops you" % k)
		# out through the open gate
		pos = world.at(-1.4, 0)
		run.call(60)
		check.call(world.uv(pos).x > 1.0, "%s: the open gate lets you through" % k)
		if k == "ca":
			_beach_test(check, run)
		auto_move = Vector2.ZERO
		rise()
		run.call(20)
		check.call(mode == "area" and sim.player_area == "" and not you.visible, "%s: back up" % k)
		go_map()
		run.call(30)
		check.call(mode == "map" and world.get_parent() == null, "%s: back to the map" % k)
		await get_tree().process_frame
	await shore.test(check, run)
	await get_tree().process_frame
	await steps.selftest(check, run)
	await get_tree().process_frame
	await ambience.selftest(check, run)
	await get_tree().process_frame
	begin(Mode.FIRST)
	# orders by wheel and from above
	await enter("tx")
	run.call(40)
	land(Vector2(-8, 4))
	wheel = true
	wheel_who = null
	wheel_at = Vector2(-10, -6)
	wheel_pick = Vector2.from_angle(TAU * 4 / 6 - PI / 2) * 100
	close_wheel()
	run.call(900)
	check.call(sim.areas.tx.agents.all(func(g: Border.Agent) -> bool: return g.pos.distance_to(Vector2(-10, -6)) < 4), "the wheel sends everyone to a spot")
	check.call(sim.areas.ca.agents.all(func(g: Border.Agent) -> bool: return g.order == "auto"), "California keeps its own orders")
	rise()
	desk.picked = null
	desk.give("auto")
	run.call(200)
	check.call(sim.areas.tx.agents.any(func(g: Border.Agent) -> bool: return g.task == "gate"), "they go back to work from above")
	# be an agent
	var bell: Border.Agent = sim.areas.tx.agents[1]
	desk.picked = bell
	_key(KEY_E, true)
	run.call(30)
	check.call(mode == "ground" and sim.driven == bell and folk.body_of(bell) == null, "E makes you the agent you picked")
	pos = world.at(-6, -30)
	run.call(60)
	check.call(bell.pos.distance_to(Vector2(-6, -30)) < 1.0 and bell.task == "you", "the agent goes where you go")
	check.call(sim.areas.tx.agents.any(func(q: Border.Agent) -> bool: return q != bell and q.task == "gate"), "the others keep the gate going without them")
	var r: Border.Group = sim.areas.tx.groups[0]
	sim.cars.abandon(r)
	r.state = "runner"
	r.path = [Vector2(-7, -10)] as Array[Vector2]
	r.pos = Vector2(-6, -28)
	run.call(1)
	yaw = atan2(-(folk.body_of(r).position.x - pos.x), -(folk.body_of(r).position.z - pos.z))
	look = Vector2(yaw, pitch)
	look_v = Vector2.ZERO
	run.call(1)
	check.call(can_use() == "Stop them", "an agent can stop a runner (%s)" % can_use())
	use()
	check.call(r.state == "caught", "and they are brought to the gate")
	rise()
	run.call(60)
	check.call(sim.driven == null and bell.order == "auto" and folk.body_of(bell) != null, "back up, the agent carries on alone")
	desk.picked = null
	# talk to the next person in line and decide, with no quarrel beside them to step into
	sim.trouble.on = false
	var tries := 0
	var stands := func(q: Border.Group) -> bool: return q.state == "line" and q.path.is_empty()  # and is not still walking up
	while (sim.trouble.here("tx") or not sim.areas.tx.line().any(stands)) and tries < 80:
		run.call(40)
		await get_tree().process_frame
		tries += 1
	var g: Border.Group = sim.areas.tx.line().filter(stands)[0]
	land(Cars.beside(g) if g.seated else g.pos + Vector2(0, 1.6))
	yaw = 0
	g.talking = true  # hold them there while the camera comes down
	run.call(25)
	pos = world.at(Cars.beside(g).x, Cars.beside(g).y) if g.seated else world.at(g.pos.x, g.pos.y - 1.5)
	run.call(2)
	yaw = atan2(-(folk.body_of(g).position.x - pos.x), -(folk.body_of(g).position.z - pos.z))
	look = Vector2(yaw, pitch)
	look_v = Vector2.ZERO
	voices.cut(folk.body_of(g))  # you cannot cut in while they say something
	run.call(1)
	check.call(can_use().begins_with("Talk to "), "you can talk to someone in line (%s)" % can_use())
	use()
	run.call(20)
	check.call(talk_with == g and g.talking and hud.talk_box.visible, "they stop and listen")
	await sheet.selftest(check, run)
	choose(1)
	run.call(120)
	check.call(g.verdict == "in" and talk_with == null, "your decision counts")
	await sheet.selftest_detain(check, run)
	await meet.selftest(check, run)
	await meet.selftest_each(check, run)
	await kit.selftest(check, run)
	sim.trouble.on = true
	await scenes.selftest(check, run)
	await _drive_test(check, run)
	# the news in person
	rise()
	sim.areas.fl.press_wait = 0
	sim.set_rule("family", "back")
	sim.answer("fl", "none")
	sim.areas.fl.press_wait = 0
	sim.newsroom = Newsroom.new()
	sim._call_press(sim.areas.fl, "turned")
	run.call(900)
	await meet_press("fl")
	run.call(25)
	check.call(here == "fl" and can_use() == "Answer the news", "you can meet the news crew (%s)" % can_use())
	use()
	choose(2)
	run.call(160)
	check.call(sim.areas.fl.press == null and sim.rules.family == "process", "your answer changes the rule")
	hud.menu(true)
	var c := sim.clock
	run.call(5)
	check.call(sim.clock == c, "the menu pauses everything")
	hud.menu(false)
	await hud.pause.test(check)
	# the end of a day
	sim.clock = Border.DAY * sim.day - 1.0
	run.call(40)
	check.call(not sim.report.is_empty(), "a day ends with a report")
	report.open(sim.report)
	check.call(sim.report.waves.tomorrow.size() == sim.waves.today.size() and report.rows.get_children().any(func(q: Node) -> bool: return q is Label and q.text == "\n".join(sim.report.waves.tomorrow)), "the report ends with who is expected tomorrow")
	await get_tree().process_frame
	await get_tree().process_frame
	check.call(get_viewport().get_visible_rect().encloses(report.box.get_global_rect()) and report.box.get_global_rect().encloses(report.foot.get_global_rect()), "and all of it is on the screen, with the button to go on")
	c = sim.clock
	run.call(5)
	check.call(sim.clock == c and halted(), "the border waits while you read it")
	_key(KEY_E, true)
	run.call(5)
	check.call(sim.clock > c and sim.report.is_empty(), "then the next day starts")
	# a group is announced: on the strip, on the radio and on the ground
	var group: Waves.Wave = sim.waves.today[0]
	await enter(group.area)
	run.call(5)
	check.call(desk.strip.visible and desk.strip.bar.size.x > 1500 and not routes.visible, "a strip along the top says who comes today")
	sim.clock = (sim.day - 1) * Border.DAY + group.at * Border.HOUR - Border.HOUR + 0.1
	run.call(20)
	check.call(group.stage == "called" and routes.visible and (hud.radio.visible or hud.queue.any(func(q: Dictionary) -> bool: return q.key == "")), "the chief calls an hour before, and the ways they come are lit")
	go_map()
	run.call(40)
	sim.clock = (sim.day - 1) * Border.DAY + 15 * Border.HOUR
	await enter("tx")
	run.call(30)
	land(Vector2(-8, 4))
	run.call(30)
	check.call(world.dark > 0.9 and torch.visible, "at night your flashlight comes on")
	var old := sim
	restart()
	run.call(5)
	check.call(start.visible and halted() and sim == old, "before a new career you choose how hard it is, and the border waits")
	_key(KEY_2, true)
	run.call(5)
	check.call(not halted() and sim != old and sim.level.name == "Hard" and sim.works.fund == Mode.of("hard").fund, "2 starts one in hard mode")
	restart()
	(start.find_child("normal", true, false) as Button).pressed.emit()
	run.call(30)
	check.call(mode == "map" and sim.clock < 5 and sim.level.name == "Normal", "a new shift starts over, in normal mode")
	# Washington, the money and a report that needs an answer
	check.call(desk.on_dc(desk.map_pic.position + Desk.DC * desk.map_pic.size.x / 1400.0) and desk.dc_card.visible, "Washington is on the map")
	desk.open_capital(true)
	run.call(10)
	check.call(desk.capital.visible and desk.capital.order_text.text == sim.stakes.order.text, "it opens with today's order")
	desk.capital.town_buttons.tx[2].pressed.emit()
	desk.capital.pay_buttons[2].pressed.emit()
	desk.capital.care_buttons[0].pressed.emit()
	check.call(sim.stakes.support.tx == 2 and sim.stakes.pay == 2 and sim.stakes.care == 0, "its buttons set the money")
	_key(KEY_ESCAPE, true)
	run.call(10)
	check.call(not desk.capital.visible and not hud.menu_open, "Esc closes it")
	sim.stakes.ask(sim, "hospital", "tx")
	run.call(10)
	check.call(not desk.choice.visible and desk.flags.visible and desk.flags.get_child_count() == 1, "a report waits as a flag and opens nothing by itself")
	_key(KEY_N, true)
	run.call(10)
	check.call(desk.choice.visible and desk.choice_rows.get_child_count() == 3, "a report asks for a decision")
	var had := sim.stakes.money
	(desk.choice_rows.get_child(0) as Button).pressed.emit()
	run.call(10)
	check.call(not desk.choice.visible and sim.stakes.money < had - 20, "and the answer costs what it says")
	# losing, and starting again
	await enter("tx")
	run.call(30)
	land(Vector2(-8, 4))
	run.call(30)
	sim.public = 0.0
	run.call(10)
	check.call(report.visible and halted() and sim.stakes.over.title != "", "losing shows why, even on the ground")
	_key(KEY_E, true)
	check.call(report.visible, "a stray key does not close it")
	_key(KEY_ENTER, true)
	check.call(not report.visible and start.visible, "Enter closes it and asks how hard the next one should be")
	_key(KEY_ENTER, true)
	run.call(30)
	check.call(not report.visible and mode == "map" and sim.stakes.over.is_empty() and sim.day == 1 and sim.public > 55, "and Enter starts again")
	await desk.shop.selftest(check, run)
	# what waits never comes up over the build panel
	await enter("tx")
	run.call(40)
	desk.shop.toggle()
	sim.stakes.ask(sim, "hospital", "tx")
	hud.say(0.0, "vega_press")
	run.call(20)
	var shop_at: Rect2 = desk.shop.get_global_rect()
	check.call(desk.shop.visible and not desk.choice.visible and not desk.ask.visible and desk.flags.get_child_count() > 0, "with the build panel open a report stays a flag")
	check.call(not desk.flags.get_global_rect().intersects(shop_at) and not (hud.radio.visible and hud.radio.modulate.a > 0 and hud.radio.get_global_rect().intersects(shop_at)), "and neither the flags nor the radio cover the panel")
	check.call(shop_at in desk.panels(), "and name tags keep off it")
	# a chief's call over each area: readable, and on nothing else
	desk.shop.shut()
	for k: String in Border.AREAS:
		await enter(k)
		run.call(40)
		hud.reset()
		voice.stop()
		hud.tell(CHIEF[k], sim.waves.call_text(sim.waves.today[0]))
		run.call(12)
		await get_tree().process_frame
		await get_tree().process_frame
		var card: Rect2 = hud.radio.get_global_rect()
		check.call(hud.radio.visible and hud.radio.modulate.a == 1.0 and get_viewport().get_visible_rect().encloses(card) and not desk.panels().any(func(r: Rect2) -> bool: return r != card and r.intersects(card)), "%s: a call has a place of its own on the screen" % k)
	await enter("tx")
	run.call(40)
	desk.shop.toggle()
	run.call(5)
	_key(KEY_N, true)
	run.call(10)
	check.call(desk.choice.visible and not desk.shop.visible, "opening the flag puts the build panel away first")
	_key(KEY_B, true)
	run.call(10)
	check.call(desk.shop.visible and not desk.choice.visible and not desk.flags.opened, "and B puts the report away again")
	desk.shop.shut()
	restart()
	run.call(30)
	check.call(errors.seen.is_empty(), "no script errors %s" % [errors.seen])
	print("SELFTEST ", "OK" if bad.is_empty() else "FAILED %d" % bad.size())
	get_tree().quit(0 if bad.is_empty() else 1)
