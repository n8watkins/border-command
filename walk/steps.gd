class_name Steps
extends Node
## The sound of boots, yours and those near you. main.gd says when your foot comes down; the rest is watched from here.
## The recordings are cut and leveled by tools-src/steps.py, which also writes their credits.

const BOOTS := "a"  # your boots: "a" heavy, "b" softer and closer, "c" crunchy
const SURFACES := ["dirt", "gravel", "hard", "wood", "metal", "wet", "water"]
const TAKES := 6  # recordings of each boot on each surface
const SOAKED := 0.35  # how wet the ground has to be to sound wet
const STRIDE := 0.72  # meters from one step of someone else to the next
const NEAR := 12.0  # how far away you still hear them
const OTHERS := 4  # how many of their steps can sound at once
const WALK_DB := -5.0
const SCUFF_DB := -11.0
const THEIRS_DB := -12.0

var game: Node3D
var takes := {}  # surface -> its recordings
var scuffs := {}  # "grit" or "board" -> recordings
var mine: Array[AudioStreamPlayer3D] = []  # left and right, a little apart
var under_it: AudioStreamPlayer  # the splash under a step on wet wood or metal
var scuffer: AudioStreamPlayer
var cloth: AudioStreamPlayer
var theirs: Array[AudioStreamPlayer3D] = []
var watching := false  # the self test listens in
var heard := []  # [surface, take, side] of your steps, while watching
var others_heard := 0

var _dice := RandomNumberGenerator.new()
var _last := {}  # surface -> the take you just heard
var _their_last := {}
var _side := 0
var _clock := 0.0
var _free_at := PackedFloat32Array()
var _was_at := {}  # Person -> where they were
var _walked := {}  # Person -> how far since their last step
var _going := false
var _turned := 0.0
var _yaw := 0.0
var _scuffed_at := -10.0
var _on_ground := false
var _trace := false


func build(g: Node3D) -> void:
	game = g
	_trace = g.args.has("trace")
	for s: String in SURFACES:
		takes[s] = []
		for i in TAKES:
			takes[s].append(load("res://audio/steps/%s_%s%d.wav" % [BOOTS, s, i]))
		_last[s] = -1
		_their_last[s] = -1
	for s: String in ["grit", "board"]:
		scuffs[s] = [load("res://audio/steps/scuff_%s0.wav" % s), load("res://audio/steps/scuff_%s1.wav" % s)]
	for side: float in [-1.0, 1.0]:
		var p := _placed("boot%d" % mine.size())
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.position = Vector3(side * 0.3, -1.2, -0.7)
		g.cam.add_child(p)
		mine.append(p)
	for i in OTHERS:
		var p := _placed("near%d" % i)
		p.unit_size = 2.0
		p.max_distance = NEAR
		add_child(p)
		theirs.append(p)
	_free_at.resize(OTHERS)
	under_it = _flat("splash")
	scuffer = _flat("scuff")
	cloth = _flat("cloth")
	cloth.stream = load("res://audio/steps/cloth.wav")
	cloth.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	cloth.stream.loop_end = int(cloth.stream.get_length() * cloth.stream.mix_rate)
	cloth.volume_db = -60
	cloth.play()


## Every player is one of main.gd's sounds, so the menu quiets it with the rest.
func _flat(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	game.sounds[n] = p
	return p


func _placed(n: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_filter_cutoff_hz = 20500.0  # distance makes them quieter, not duller
	game.sounds[n] = p
	return p


# ---------------------------------------------------------------- the ground
## What a boot lands on at (x, z): one of SURFACES. Rain makes open ground "wet"; wood and metal keep their own ring.
func under(x: float, z: float) -> String:
	var w: World = game.world
	var q := w.uv(Vector3(x, 0, z))
	var y: float = game.shore.ground(x, z)
	if game.here in World.SEA:
		var sea: float = game.shore.level()
		if y < sea:
			return "water"
		if game.here == "fl" and Sea.RAMP.grow(0.25).has_point(q):
			return "metal"
		if game.here == "fl" and Sea.DOCK.grow(0.1).has_point(q):
			return "wood"
		if y < sea + 0.3:
			return "wet"
	if soaked():
		return "wet"
	# the same places the ground is painted: see shaders/ground.gdshader
	var off_road := absf(x - w.line(-z).x)
	if (q.x > -13.0 and q.x < 26.0 and q.y > -9.8 and q.y < 9.4) or (q.x > -20.3 and q.x < -12.3 and q.y > 7.9 and q.y < 18.1):
		return "hard"
	if Cars.paved(game.here, q.x, q.y) or Cars.has(game.here) and off_road < 3.5 and q.y < -8.5:  # the car lanes and the way in
		return "hard"
	if game.here == "fl":
		return "hard" if off_road < 3.6 or q.x > -14.5 else "dirt"  # beyond the harbor's paving, lawn
	if game.here == "ca" and y < -10.1:
		return "dirt"  # the beach
	return "dirt" if off_road < 2.7 else "gravel"


func soaked() -> bool:
	return game.sim.weather.now(game.here).wet > SOAKED


# ---------------------------------------------------------------- your boots
## A recording of this surface, never the one that was just heard on it.
func _take(s: String, last: Dictionary) -> int:
	var was: int = last[s]
	var i: int = _dice.randi_range(0, TAKES - 1) if was < 0 else (was + _dice.randi_range(1, TAKES - 1)) % TAKES
	last[s] = i
	return i


## main.gd: a foot comes down at speed v (walking 2, jogging 4.4). `stride` counts steps, and the camera leans with it.
func land(v: float) -> void:
	var s := under(game.pos.x, game.pos.z)
	_side = int(floorf(game.stride)) & 1
	var i := _take(s, _last)
	var p := mine[1 - _side]  # the camera sways right after an even step: that was the right boot
	var jog := clampf((v - game.WALK) / 2.0, 0.0, 1.0)
	p.stream = takes[s][i]
	p.volume_db = WALK_DB + 3.0 + jog * 3.5 + _dice.randf_range(-1.2, 1.2)  # 3 dB: the middle of the stereo picture shares the sound
	p.max_db = 6.0
	p.pitch_scale = _dice.randf_range(0.95, 1.05) + jog * 0.04
	p.play()
	if (s == "wood" or s == "metal") and soaked():
		under_it.stream = takes.wet[_take("wet", _last)]
		under_it.volume_db = WALK_DB - 8.0
		under_it.play()
	if watching:
		heard.append([s, i, 1 - _side])
	if _trace:
		print("STEP ", JSON.stringify({"s": s, "take": i, "foot": 1 - _side, "v": snappedf(v, 0.01)}))


## The sole dragging, when you stop or turn on the spot.
func _scuff() -> void:
	if _clock - _scuffed_at < 0.7:
		return
	_scuffed_at = _clock
	var s := under(game.pos.x, game.pos.z)
	if s in ["water", "wet"]:
		scuffer.stream = takes[s][_take(s, _last)]
	else:
		scuffer.stream = scuffs["board" if s in ["wood", "metal", "hard"] else "grit"][_dice.randi_range(0, 1)]
	scuffer.volume_db = SCUFF_DB + _dice.randf_range(-1.5, 1.0)
	scuffer.pitch_scale = _dice.randf_range(0.92, 1.08)
	scuffer.play()
	if _trace:
		print("SCUFF ", s)


func _process(dt: float) -> void:
	if game.ready_:
		tick(dt)


## Scuffs, the cloth and gear you carry, and everyone else's boots.
func tick(dt: float) -> void:
	_clock += dt
	var ground: bool = game.mode == "ground" and not game.halted()
	var v: float = game.vel.length() if ground else 0.0
	if ground and _on_ground:
		if v > 1.2:
			_going = true
		elif v < 0.5 and _going:
			_going = false
			_scuff()
		_turned = _turned * exp(-dt * 2.5) + (wrapf(game.yaw - _yaw, -PI, PI) if v < 0.5 else 0.0)
		if absf(_turned) > 0.9:  # a quick quarter turn, not looking around
			_turned = 0.0
			_scuff()
	else:
		_going = false
		_turned = 0.0
	_on_ground = ground
	_yaw = game.yaw
	var want := clampf(v / 2.0, 0.0, 1.6)
	var now := db_to_linear(cloth.volume_db)
	cloth.volume_db = linear_to_db(maxf(lerpf(now, db_to_linear(-19.0) * want, 1.0 - exp(-dt * 6.0)), 0.001))
	cloth.pitch_scale = 0.94 + want * 0.08
	if ground:
		_others(dt)


func _others(dt: float) -> void:
	var ear: Vector3 = game.cam.position
	var people: Dictionary = game.folk.people
	for k: String in people:
		var p: Person = people[k]
		if not p.tag or p.tag is Border.Group and p.tag.seated:  # they are driving
			continue
		var at := p.position
		var was: Vector3 = _was_at.get(p, at)
		_was_at[p] = at
		var moved := Vector2(at.x - was.x, at.z - was.z).length()
		if moved < 0.3 * dt or moved > 1.0 or Vector2(at.x - ear.x, at.z - ear.z).length_squared() > NEAR * NEAR:
			continue  # standing, set down somewhere new, or too far to hear
		if p.tag is Border.Group and p.tag.state in ["swim", "towed", "aboard"]:
			continue
		var child := p.who.begins_with("child")
		var far: float = _walked.get(p, 0.0) + moved
		if far < (STRIDE * 0.75 if child else STRIDE):
			_walked[p] = far
			continue
		_walked[p] = 0.0
		for i in OTHERS:
			if _free_at[i] <= _clock:
				var q := theirs[i]
				var s := under(at.x, at.z)
				q.stream = takes[s][_take(s, _their_last)]
				q.position = at
				q.volume_db = THEIRS_DB + _dice.randf_range(-2.0, 1.0) - (4.0 if child else 0.0)
				q.pitch_scale = _dice.randf_range(0.92, 1.06) * (1.18 if child else 1.0)
				q.play()
				_free_at[i] = _clock + q.stream.get_length() / q.pitch_scale
				others_heard += 1
				break


# ---------------------------------------------------------------- the self test
## Part of --selftest: walk on every surface and listen.
func selftest(check: Callable, run: Callable) -> void:
	watching = true
	# [area, surface, start (u or x from the road, v), turned to, wet]: yaw 0 walks toward +v, -PI / 2 toward +u
	for q: Array in [["tx", "dirt", "road", -30.0, 0.0, 0.0], ["tx", "gravel", "off", -30.0, 0.0, 0.0], ["tx", "hard", -9.5, -5.0, 0.0, 0.0],
			["tx", "wet", "road", -30.0, 0.0, 1.0], ["ca", "water", "sea", 0.0, 0.0, 0.0], ["fl", "hard", "road", -20.0, 0.0, 0.0],
			["fl", "metal", 35.6, 38.0, -PI / 2, 0.0], ["fl", "wood", 40.4, 34.0, 0.0, 0.0], ["fl", "wood", 40.4, 34.0, 0.0, 1.0]]:
		var k: String = q[0]
		var want: String = q[1]
		var wet: bool = q[5] > 0.0
		game.sim.weather.fixed[k] = {"wet": q[5]}
		game.sim.weather.step(game.sim.clock)
		if game.here != k or game.mode != "ground":
			await game.enter(k)
			run.call(40)
			game.land(Vector2(-7.5, 3))
			run.call(40)
		var w: World = game.world
		var v: float = q[3]
		var at: Vector3
		if q[2] is float:
			at = w.at(q[2], v)
		elif q[2] == "sea":  # a couple of meters out from where the waves end
			var from: Vector2 = Sea.entry(k, Vector2(0, v)) - Sea.up(k) * 2.5
			at = w.at(from.x, from.y)
		else:
			var road := w.line(w.gate + v)
			at = Vector3(road.x - (6.0 if q[2] == "off" else 0.0), 0, -(w.gate + v))
		game.pos = Vector3(at.x, game.shore.ground(at.x, at.z), at.z)
		game.yaw = q[4]
		game.vel = Vector2.ZERO
		heard.clear()
		var found := under(at.x, at.z)
		var seen := [found]
		game.auto_move = Vector2(0, 1)
		for i in 30:
			run.call(1)
			tick(0.05)
		game.auto_move = Vector2.ZERO
		var right := heard.filter(func(h: Array) -> bool: return h[0] == want).size()
		for h: Array in heard:
			if not h[0] in seen:
				seen.append(h[0])
		var label := "%s: %s%s" % [k, want, " in the rain" if wet else ""]
		check.call(found == want and heard.size() >= 3 and right == heard.size(), "%s sounds like %s (%d steps, heard %s)" % [label, want, heard.size(), seen])
		check.call(range(heard.size()).all(func(i: int) -> bool: return mine[heard[i][2]].stream != null and (i == 0 or heard[i][2] != heard[i - 1][2])), "%s: left and right take turns" % label)
		check.call(mine.any(func(p: AudioStreamPlayer3D) -> bool: return p.stream in takes[want]), "%s: the recording that plays is one of that surface" % label)
		if wet and want == "wood":
			check.call(under_it.stream in takes.wet, "%s: with a splash under it" % label)
		for i in 30:  # stop: one scuff
			run.call(1)
			tick(0.05)
		game.sim.weather.fixed.erase(k)
		game.sim.weather.step(game.sim.clock)
	var twice := false
	for s: String in SURFACES:
		var was := -1
		for i in 200:
			var n := _take(s, _last)
			twice = twice or n == was
			was = n
	check.call(not twice, "no recording is heard twice in a row")
	check.call(game.mode == "ground", "still on the ground")
	_scuffed_at = -10.0
	scuffer.stream = null
	for i in 30:
		game.yaw += 0.15
		tick(0.05)
	check.call(scuffer.stream != null, "turning on the spot drags a sole")
	others_heard = 0
	for i in 400:
		run.call(1)
		tick(0.05)
		if i % 20 == 0:  # stand by whoever is walking
			for p: Person in game.folk.people.values():
				if p.tag is Border.Agent and p.tag.speed > 0.5:
					game.pos = p.position + Vector3(2, 0, 2)
					break
	check.call(others_heard > 0 and theirs.size() == OTHERS, "you hear the steps of people near you (%d), at most %d at once" % [others_heard, OTHERS])
	watching = false
	heard.clear()
	game.rise()
	run.call(20)
	game.go_map()
	run.call(30)
