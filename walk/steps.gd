class_name Steps
extends Node
## The sound of people moving: your boots, your clothes and your breath, and the feet of those near you.
## main.gd says when your foot comes down; the rest is watched from here. The place itself is in ambience.gd.
## The recordings are cut and leveled by tools-src/steps.py, which also writes their credits.

const BOOTS := "a"  # your boots: "a" heavy, "b" softer and closer, "c" ordinary shoes
const AGENT_BOOTS := "b"
const SHOES := "c"  # what visitors wear
const SURFACES := ["dirt", "sand", "gravel", "hard", "wood", "metal", "wet", "water"]
const ECHOES := ["room", "roof"]  # a hard floor in the jail, and under the other roofs
const TAKES := 6  # recordings of each boot on each surface
const SOAKED := 0.35  # how wet the ground has to be to sound wet
const STRIDE := 0.72  # meters from one step of someone else to the next
const NEAR := 12.0  # how far away you still hear them
const OTHERS := 4  # how many of their steps can sound at once
const WALK_DB := -5.0
const JOG_DB := 3.5  # added at a full jog
const ASIDE_DB := -3.0  # walking backward or sideways
const START_DB := -3.0  # the first step from standing
const LED_DB := 1.5  # leading someone, or being led
const SETTLE_DB := -13.0  # the second foot, coming to a stop from a jog
const PUDDLE_DB := -4.0
const SCUFF_DB := -11.0
const THEIRS_DB := -12.0
const SHOES_DB := -4.0  # visitors are softer than agents
const CHILD_DB := -4.0
const CLOTH_DB := -19.0
const BREATH_DB := [-42.0, -17.0]  # at rest, and out of breath
const PANT_DB := -15.0
const TENSE_DB := 4.0  # your own breath and clothes come forward in trouble
const WINDING := 18.0  # seconds of jogging until you are out of breath
const CALMING := 22.0  # seconds until you have it back

var game: Node3D
var takes := {}  # boots -> surface -> its recordings
var scuffs := {}  # "grit" or "board" -> recordings
var mine: Array[AudioStreamPlayer3D] = []  # left and right, a little apart
var under_it: AudioStreamPlayer  # the splash under a step on wet wood or metal
var scuffer: AudioStreamPlayer
var cloth: AudioStreamPlayer
var pant: AudioStreamPlayer
var theirs: Array[AudioStreamPlayer3D] = []
var breath := 0.0  # how hard you breathe right now
var winded := 0.0  # 1 after a long jog
var tension := 0.0  # 1 while there is trouble close to you
var watching := false  # the self test listens in
var heard := []  # [surface, take, side] of your steps, while watching
var others_heard := 0

var _dice := RandomNumberGenerator.new()
var _noise: Image  # where the ground shader puts its puddles
var _last := {}  # surface -> the take you just heard
var _their_last := {}
var _side := 0
var _clock := 0.0
var _free_at := PackedFloat32Array()
var _was_at := {}  # Person -> where they were
var _walked := {}  # Person -> how far since their last step
var _going := false
var _rest := true  # standing: the next step is a first one
var _fast := 0.0  # the fastest you went since you last stood
var _settle := 0.0  # seconds until the second foot comes to rest
var _turned := 0.0
var _yaw := 0.0
var _scuffed_at := -10.0
var _on_ground := false
var _trace := false
var _theirs_seen := {}  # boots heard on others, while watching


func build(g: Node3D) -> void:
	game = g
	_trace = g.args.has("trace")
	_noise = (load("res://tex/noise.png") as Texture2D).get_image()
	if _noise.is_compressed():
		_noise.decompress()
	for b: String in [BOOTS, AGENT_BOOTS, SHOES]:
		takes[b] = {}
		for s: String in SURFACES + ECHOES:
			takes[b][s] = []
			for i in (4 if s in ECHOES else TAKES):
				takes[b][s].append(load("res://audio/steps/%s_%s%d.wav" % [b, s, i]))
	for s: String in SURFACES + ECHOES:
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
	cloth.stream = _looped("res://audio/steps/cloth.wav")
	cloth.volume_db = -60
	cloth.play()
	pant = _flat("pant")
	pant.stream = _looped("res://audio/beds/pant.wav")
	pant.volume_db = -60


func _looped(path: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load(path)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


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
## What is over (x, z): "room" in the jail, "roof" under the other roofs, or nothing. No rain falls there.
func cover(x: float, z: float) -> String:
	var w: World = game.world
	for lid in w.lids:
		if not is_instance_valid(lid):
			continue
		var box: AABB = lid.global_transform * lid.get_aabb()
		if x < box.position.x or x > box.end.x or z < box.position.z or z > box.end.z:
			continue
		var q := w.uv(Vector3(x, 0, z))
		return "room" if q.x < Jail.FRONT + 1.5 and q.y < 1.0 and q.y > -20.0 else "roof"
	return ""


## What a foot lands on at (x, z): one of SURFACES, "puddle", or one of ECHOES. Rain makes open ground "wet"; wood and metal keep their own ring.
func under(x: float, z: float) -> String:
	var w: World = game.world
	var q := w.uv(Vector3(x, 0, z))
	var y: float = game.shore.ground(x, z)
	var sea := -1000.0
	if game.here in World.SEA:
		sea = game.shore.level()
		if y < sea:
			return "water"
		if game.here == "fl" and Sea.RAMP.grow(0.25).has_point(q):
			return "metal"
		if game.here == "fl" and Sea.DOCK.grow(0.1).has_point(q):
			return "wood"
	var roofed := cover(x, z)
	if roofed:
		return roofed
	if y < sea + (0.6 if game.here == "ca" else 0.3):
		return "wet"
	# the same places the ground is painted: see shaders/ground.gdshader
	var off_road := absf(x - w.line(-z).x)
	var paved: bool = (q.x > -13.0 and q.x < 26.0 and q.y > -9.8 and q.y < 9.4) or (q.x > -20.3 and q.x < -12.3 and q.y > 7.9 and q.y < 18.1)
	paved = paved or Cars.paved(game.here, q.x, q.y) or Cars.has(game.here) and off_road < 3.5 and q.y < -8.5  # the car lanes and the way in
	if game.here == "fl":
		paved = paved or off_road < 3.6 or q.x > -14.5  # beyond the harbor's paving, lawn
	var beach: bool = game.here == "ca" and y < -10.1
	if soaked():
		return "puddle" if not beach and _puddle(x, z, paved) else "wet"
	if paved:
		return "hard"
	if beach:
		return "sand"
	if game.here == "fl" or off_road < 2.7:
		return "dirt"  # packed
	return "sand" if off_road > 4.5 and _drift(x, z) else "gravel"


func soaked() -> bool:
	return game.sim.weather.now(game.here).wet > SOAKED


func _sample(x: float, z: float, scale: float) -> Color:
	return _noise.get_pixel(int(fposmod(x / scale, 1.0) * _noise.get_width()), int(fposmod(z / scale, 1.0) * _noise.get_height()))


## Where loose sand has drifted over the open ground: the patches the shader leaves bare of growth.
func _drift(x: float, z: float) -> bool:
	return _sample(x, z, 9.0).g * 0.6 + _sample(x, z, 41.0).b * 0.5 < 0.5


## The shader's own puddles, so that you splash where you see water.
func _puddle(x: float, z: float, paved: bool) -> bool:
	var soak: float = game.sim.weather.now(game.here).wet
	var big := _sample(x, z, 41.0)
	var mid := _sample(x, z, 9.0)
	var dip := lerpf(big.g * 0.45 + mid.r * 0.55, 0.515 + 0.25 * mid.r, 0.35)
	var flat := 0.03 if paved else 0.0
	return smoothstep(0.68 - 0.17 * soak - flat, 0.74 - 0.17 * soak, dip) * smoothstep(0.25, 0.7, soak) > 0.5


# ---------------------------------------------------------------- your boots
## A recording of this surface, never the one that was just heard on it.
func _take(boots: String, s: String, last: Dictionary) -> AudioStreamWAV:
	var k := "water" if s == "puddle" else s
	var n: int = takes[boots][k].size()
	var was: int = last[k]
	var i: int = _dice.randi_range(0, n - 1) if was < 0 else (was + _dice.randi_range(1, n - 1)) % n
	last[k] = i
	return takes[boots][k][i]


## Walking backward or sideways.
func aside() -> bool:
	var ahead := Vector2(-sin(game.yaw), -cos(game.yaw))
	return game.vel.length() > 0.3 and ahead.dot(game.vel.normalized()) < 0.6


## You have someone by the arms.
func leading() -> bool:
	var s: Trouble.Scene = game.sim.trouble.here(game.here)
	return s != null and s.stage == "held" and s.by == null and s.hold >= 0


## main.gd: how long your stride is, against an ordinary one. Shorter means more steps to the meter.
func stride_factor() -> float:
	return 1.18 if leading() else (0.82 if aside() else 1.0)


## main.gd: a foot comes down at speed v (walking 2, jogging 4.4). `stride` counts steps, and the camera leans with it.
func land(v: float) -> void:
	var s := under(game.pos.x, game.pos.z)
	_side = int(floorf(game.stride)) & 1
	var p := mine[1 - _side]  # the camera sways right after an even step: that was the right boot
	var jog := clampf((v - game.WALK) / 2.0, 0.0, 1.0)
	var db := WALK_DB + 3.0 + jog * JOG_DB  # 3 dB: the middle of the stereo picture shares the sound
	var pitch := 1.0 + jog * 0.02
	if aside():
		db += ASIDE_DB
		pitch += 0.05
	if _rest:
		db += START_DB
		_rest = false
	if leading():
		db += LED_DB
		pitch -= 0.09
	if s == "puddle":
		db += PUDDLE_DB
		pitch += 0.08
	p.stream = _take(BOOTS, s, _last)
	p.volume_db = db + _dice.randf_range(-1.2, 1.2)
	p.max_db = 6.0
	p.pitch_scale = pitch * _dice.randf_range(0.95, 1.05)
	p.play()
	if (s == "wood" or s == "metal") and soaked():
		under_it.stream = _take(BOOTS, "wet", _last)
		under_it.volume_db = WALK_DB - 8.0
		under_it.play()
	if watching:
		heard.append([s, p.stream, 1 - _side])
	if _trace:
		print("STEP ", JSON.stringify({"s": s, "take": _last["water" if s == "puddle" else s], "foot": 1 - _side, "v": snappedf(v, 0.01), "db": snappedf(db, 0.1)}))


## The sole dragging, when you stop, set off or turn on the spot.
func _scuff(db := SCUFF_DB) -> void:
	if _clock - _scuffed_at < 0.7:
		return
	_scuffed_at = _clock
	var s := under(game.pos.x, game.pos.z)
	if s in ["water", "wet", "puddle"]:
		scuffer.stream = _take(BOOTS, s, _last)
	else:
		scuffer.stream = scuffs["board" if s in ["wood", "metal", "hard", "room", "roof"] else "grit"][_dice.randi_range(0, 1)]
	scuffer.volume_db = db + _dice.randf_range(-1.5, 1.0)
	scuffer.pitch_scale = _dice.randf_range(0.92, 1.08)
	scuffer.play()
	if _trace:
		print("SCUFF ", s)


## main.gd, every frame on foot: your breath, quicker with your pace and ragged after a long jog.
func breathe(v: float, dt: float) -> void:
	breath = lerpf(breath, clampf((v - 1.0) / 2.7, 0.0, 1.0), dt * 0.25)
	winded = clampf(winded + (dt / WINDING if v > 3.5 else -dt / CALMING), 0.0, 1.0)
	var hard := maxf(breath, winded)
	var p: AudioStreamPlayer = game.sounds["breath"]
	p.volume_db = lerpf(BREATH_DB[0], BREATH_DB[1], hard) + tension * TENSE_DB
	p.pitch_scale = lerpf(0.85, 1.35, hard)


func _process(dt: float) -> void:
	if game.ready_:
		tick(dt)


## Scuffs, the cloth and gear you carry, your wind, and everyone else's feet.
func tick(dt: float) -> void:
	_clock += dt
	var ground: bool = game.mode == "ground" and not game.halted()
	var v: float = game.vel.length() if ground else 0.0
	if ground and _on_ground:
		_fast = maxf(_fast, v)
		if v > 1.2:
			if not _going:
				_going = true
				_scuff(SCUFF_DB - 6.0)  # pushing off
		elif v < 0.5:
			if _going:
				_going = false
				_scuffed_at = -10.0
				_scuff()
				_settle = 0.17 if _fast > 3.0 else 0.0
			_rest = true
			_fast = 0.0
		_turned = _turned * exp(-dt * 2.5) + (wrapf(game.yaw - _yaw, -PI, PI) if v < 0.5 else 0.0)
		if absf(_turned) > 0.9:  # a quick quarter turn, not looking around
			_turned = 0.0
			_scuff()
	else:
		_going = false
		_rest = true
		_turned = 0.0
		_settle = 0.0
	if _settle > 0.0:
		_settle -= dt
		if _settle <= 0.0:
			var p := mine[_side]
			p.stream = _take(BOOTS, under(game.pos.x, game.pos.z), _last)
			p.volume_db = SETTLE_DB
			p.pitch_scale = 0.96
			p.play()
	_on_ground = ground
	_yaw = game.yaw
	tension = move_toward(tension, 1.0 if ground and _trouble_near() else 0.0, dt * 0.8)
	var want := clampf(v / 2.0, 0.0, 1.6) + tension * 0.35  # even standing, in trouble you hear yourself move
	var now := db_to_linear(cloth.volume_db)
	cloth.volume_db = linear_to_db(maxf(lerpf(now, db_to_linear(CLOTH_DB + tension * TENSE_DB) * want, 1.0 - exp(-dt * 6.0)), 0.001))
	cloth.pitch_scale = 0.94 + minf(want, 1.6) * 0.08
	var out := smoothstep(0.55, 1.0, winded) if ground else 0.0
	if out > 0.0:
		pant.volume_db = PANT_DB + linear_to_db(maxf(out, 0.01)) - (3.0 if v > 3.5 else 0.0)  # your boots cover it while you still run
		pant.pitch_scale = 0.92 + 0.16 * winded
		if not pant.playing:
			pant.play()
	elif pant.playing:
		pant.stop()
	if ground:
		_others(dt)


func _trouble_near() -> bool:
	var t: Trouble = game.sim.trouble
	if t.you_down > 0:
		return true
	var s: Trouble.Scene = t.here(game.here)
	return s != null and not s.who.is_empty() and s.stage in ["on", "held"] and game.world.uv(game.pos).distance_to(s.who[0].pos) < 14.0


## An agent walking someone to the jail, or that someone.
func _escort(tag: RefCounted) -> bool:
	if tag is Border.Group:
		return tag.state == "custody"
	for h in game.sim.trouble.jail.held:
		if h.by == tag and h.stage == "walk":
			return true
	return false


func _others(dt: float) -> void:
	var ear: Vector3 = game.cam.position
	var people: Dictionary = game.folk.people
	for k: String in people:
		var p: Person = people[k]
		if not p.tag or p.tag is Border.Group and p.tag.seated or p.tag is Border.Agent and p.tag.busy == "drive":  # they are driving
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
				_their_step(i, p, child, moved / maxf(dt, 0.001))
				break


func _their_step(i: int, p: Person, child: bool, speed: float) -> void:
	var q := theirs[i]
	var at := p.position
	var agent := p.tag is Border.Agent
	var s := under(at.x, at.z)
	var db := THEIRS_DB + (0.0 if agent else SHOES_DB) + (CHILD_DB if child else 0.0)
	var pitch := (1.0 if agent else 1.04) * (1.18 if child else 1.0)
	if speed > 2.6:  # running
		db += 3.0
	if _escort(p.tag):
		db += LED_DB
		pitch *= 0.91
	q.stream = _take(AGENT_BOOTS if agent else SHOES, s, _their_last)
	q.position = at
	q.volume_db = db + _dice.randf_range(-2.0, 1.0)
	q.pitch_scale = pitch * _dice.randf_range(0.92, 1.06)
	q.play()
	_free_at[i] = _clock + q.stream.get_length() / q.pitch_scale
	others_heard += 1
	if watching:
		_theirs_seen[AGENT_BOOTS if agent else SHOES] = true


# ---------------------------------------------------------------- the self test
## A spot of this surface. Sand, gravel and puddles come in patches too small to walk across, so the test treads on one.
func _find(want: String) -> Vector3:
	var w: World = game.world
	for i in 1200:
		var v := -55.0 + (i % 60) * 1.7
		var off: float = -5.0 - (i / 60) * 1.3
		var at := Vector3(w.line(w.gate + v).x + off, 0, -(w.gate + v))
		if under(at.x, at.z) == want:
			return at
	return Vector3.INF


## Part of --selftest: walk on every surface and listen.
func selftest(check: Callable, run: Callable) -> void:
	watching = true
	# [area, surface, start (u or x from the road, v), turned to, wet]: yaw 0 walks toward +v, -PI / 2 toward +u
	for q: Array in [["tx", "dirt", "road", 40.0, 0.0, 0.0], ["tx", "gravel", "find", 0.0, 0.0, 0.0], ["tx", "sand", "find", 0.0, 0.0, 0.0],
			["tx", "hard", -9.5, -5.0, 0.0, 0.0], ["tx", "roof", -3.6, -3.0, 0.0, 0.0], ["tx", "room", -17.4, -5.0, 0.0, 0.0],
			["tx", "wet", "road", 40.0, 0.0, 0.45], ["tx", "puddle", "find", 0.0, 0.0, 1.0], ["ca", "water", "sea", 0.0, 0.0, 0.0],
			["fl", "hard", "road", -20.0, 0.0, 0.0], ["fl", "metal", 35.6, 38.0, -PI / 2, 0.0], ["fl", "wood", 40.4, 34.0, 0.0, 0.0],
			["fl", "wood", 40.4, 34.0, 0.0, 1.0]]:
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
		elif q[2] == "find":
			at = _find(want)
			check.call(at != Vector3.INF, "%s: there is %s to walk on" % [k, want])
		else:
			at = Vector3(w.line(w.gate + v).x, 0, -(w.gate + v))
		game.pos = Vector3(at.x, game.shore.ground(at.x, at.z), at.z)
		game.yaw = q[4]
		game.vel = Vector2.ZERO
		heard.clear()
		var found := under(at.x, at.z)
		var seen := [found]
		if q[2] is String and q[2] == "find":
			for i in 5:
				game.stride += 1.0
				land(2.0)
		else:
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
		# walking off the end of a small floor is fine, as long as it was heard
		var enough: int = 2 if want in ECHOES else heard.size()
		check.call(found == want and heard.size() >= 3 and right >= enough, "%s sounds like %s (%d steps, heard %s)" % [label, want, heard.size(), seen])
		check.call(range(heard.size()).all(func(i: int) -> bool: return i == 0 or heard[i][2] != heard[i - 1][2]), "%s: left and right take turns" % label)
		var surface := "water" if want == "puddle" else want
		check.call(heard.any(func(h: Array) -> bool: return h[1] in takes[BOOTS][surface]), "%s: the recording that plays is one of that surface" % label)
		if wet and want == "wood":
			check.call(under_it.stream in takes[BOOTS].wet, "%s: with a splash under it" % label)
		for i in 30:  # stop: one scuff
			run.call(1)
			tick(0.05)
		game.sim.weather.fixed.erase(k)
		game.sim.weather.step(game.sim.clock)
	var twice := false
	for s: String in SURFACES + ECHOES:
		var was: AudioStreamWAV = null
		for i in 200:
			var n := _take(BOOTS, s, _last)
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
	game.yaw = 0.0
	game.vel = Vector2(0, 2)  # toward +z, which is behind you
	var back := aside() and stride_factor() < 1.0
	game.vel = Vector2(0, -2)
	check.call(back and not aside() and stride_factor() == 1.0, "walking backward takes shorter steps than walking ahead")
	game.vel = Vector2.ZERO
	winded = 0.0
	for i in 400:
		breathe(4.4, 0.05)
	var spent := winded
	tick(0.05)
	var panting := pant.playing
	for i in 500:
		breathe(0.0, 0.05)
	tick(0.05)
	check.call(spent > 0.99 and panting and winded == 0.0 and not pant.playing, "a long jog leaves you out of breath, and it passes")
	others_heard = 0
	_theirs_seen.clear()
	for i in 600:
		run.call(1)
		tick(0.05)
		if i % 20 == 0:  # stand by whoever is walking: agents and visitors in turn
			for p: Person in game.folk.people.values():
				var agent := p.tag is Border.Agent
				if agent == (i % 200 < 100) and (p.tag.speed > 0.5):
					game.pos = p.position + Vector3(2, 0, 2)
					break
	check.call(others_heard > 0 and theirs.size() == OTHERS, "you hear the steps of people near you (%d), at most %d at once" % [others_heard, OTHERS])
	check.call(_theirs_seen.has(AGENT_BOOTS) and _theirs_seen.has(SHOES), "agents wear boots and visitors wear shoes (heard %s)" % [_theirs_seen.keys()])
	watching = false
	heard.clear()
	game.rise()
	run.call(20)
	game.go_map()
	run.call(30)
