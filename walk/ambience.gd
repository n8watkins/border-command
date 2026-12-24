class_name Ambience
extends Node
## The place itself, quiet, under everything: wind, insects, surf, the harbor, the people waiting at the gate, rain on a roof,
## and now and then a gull, a stamp or a voice on a radio. It follows where you stand, the time and the weather, makes way for
## speech, and drops back in trouble. A fixed number of players; a place's recordings are read when you arrive, one a frame.
## tools-src/ambience.py makes the recordings. Each comes at one loudness, so the numbers here are the whole mix.

enum {AIR, WATER, LIFE, GATE, ROOF, SLOTS}
const SLOT_NAMES := ["air", "water", "life", "gate", "roof"]
# area -> the loop in each slot, "" for none
const BEDS := {
	"tx": ["desert", "", "crickets", "murmur", "roof"],
	"ca": ["desert", "surf", "", "murmur", "roof"],
	"fl": ["rigging", "harbor", "ferry", "murmur", "roof"],
}
# how loud each loop is at its fullest, in dB on top of the recording's own -24
const BED_DB := {"desert": -12.0, "crickets": -14.0, "surf": -6.0, "harbor": -10.0, "rigging": -13.0, "ferry": -10.0, "murmur": -9.0, "roof": -4.0}

enum {GULL, FENCE, HORN, STAMP, PAPER, RADIO, KINDS}
const KIND_NAMES := ["gull", "fence", "horn", "stamp", "paper", "radio"]
const TAKES := [3, 3, 1, 2, 3, 3]
const SHOT_DB := [-10.0, -12.0, -8.0, -9.0, -13.0, -17.0]  # on top of the recording's own -20
const EVERY := [Vector2(4, 12), Vector2(3, 8), Vector2(45, 90), Vector2(3, 7), Vector2(2, 6), Vector2(14, 35)]  # seconds between, from and to
const AREAS := [["ca", "fl"], ["tx", "ca", "fl"], ["fl"], ["tx", "ca", "fl"], ["tx", "ca", "fl"], ["tx", "ca", "fl"]]  # where each is heard
const SHOTS := 3  # how many of them can sound at once

const SPEECH_DB := -9.0  # the beds make way for anyone speaking
const TENSE_DB := -6.0  # and in trouble
const ABOVE_DB := -9.0  # from above there is only a little wind
const UNDER_DB := [-6.0, -11.0]  # the outdoors, under a roof and in the jail

var game: Node3D
var beds: Array[AudioStreamPlayer] = []
var shots: Array[AudioStreamPlayer3D] = []
var target := PackedFloat32Array()  # what each slot is heading for, as loudness
var watching := false  # the self test listens in
var heard := {}  # odd noise -> how often, while watching

var _dice := RandomNumberGenerator.new()
var _gain := PackedFloat32Array()
var _wait := PackedFloat32Array()
var _busy := PackedFloat32Array()  # until when each shot player is taken
var _clock := 0.0
var _area := ""
var _queue := PackedStringArray()  # recordings of this place still to be read
var _streams := {}  # name -> recording, of this place only
var _duck := 1.0
var _cover := 0.0
var _under := 0  # 0 open sky, 1 under a roof, 2 in the jail
var _near_agent: Person
var _waiting := 0  # people in line at the gate
var _recount := 0.0


func build(g: Node3D) -> void:
	game = g
	for i in SLOTS:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80
		add_child(p)
		g.sounds["bed_" + SLOT_NAMES[i]] = p
		beds.append(p)
	for i in SHOTS:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED  # how loud is worked out here; the position only places it left or right
		p.attenuation_filter_cutoff_hz = 20500.0
		p.max_db = 6.0
		add_child(p)
		g.sounds["shot%d" % i] = p
		shots.append(p)
	target.resize(SLOTS)
	_gain.resize(SLOTS)
	_busy.resize(SHOTS)
	_wait.resize(KINDS)
	for k in KINDS:
		_wait[k] = _dice.randf_range(0.3, 1.0) * EVERY[k].x


func _arrive(k: String) -> void:
	_area = k
	_recount = 0.0
	_streams.clear()
	_queue.clear()
	for p in beds:
		p.stop()
		p.stream = null
	_gain.fill(0.0)
	for n: String in BEDS[k]:
		if n:
			_queue.append(n)
	for i in KINDS:
		if k in AREAS[i]:
			for t in TAKES[i]:
				_queue.append("%s%d" % [KIND_NAMES[i], t])


## One recording a frame, so that arriving somewhere never stalls.
func _read() -> void:
	if _queue.is_empty():
		return
	var n := _queue[_queue.size() - 1]
	_queue.remove_at(_queue.size() - 1)
	var s: AudioStreamWAV = load("res://audio/beds/%s.wav" % n)
	if n in BED_DB:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	_streams[n] = s


func _process(dt: float) -> void:
	if game.ready_:
		tick(dt)


func tick(dt: float) -> void:
	_clock += dt
	var seen: bool = game.mode != "map"
	if seen and game.here != _area:
		_arrive(game.here)
	_read()
	if game.halted():  # main.gd has paused every player: starting one now would be heard behind the menu
		if game.start.visible:  # choosing a new career: the place you left is gone
			for p in beds:
				p.stop()
			_gain.fill(0.0)
		return
	_recount -= dt
	if _recount <= 0.0 and seen:  # counting the line makes a list, so only now and then
		_recount = 0.5
		_waiting = mini(game.sim.areas[_area].waiting(), 12)
	var ground: bool = game.mode == "ground"
	var where: String = game.steps.cover(game.cam.position.x, game.cam.position.z) if ground else ""
	_under = 2 if where == "room" else (1 if where == "roof" else 0)
	_cover = move_toward(_cover, 1.0 if _under else 0.0, dt * 3.0)
	game.skies.cover = _cover * 0.9
	var tense: float = game.steps.tension
	var speaking := ground and _speech()
	var want_duck := db_to_linear((SPEECH_DB if speaking else 0.0) + TENSE_DB * tense)
	_duck = lerpf(_duck, want_duck, 1.0 - exp(-dt * (10.0 if want_duck < _duck else 1.8)))  # down fast, back slowly
	_targets(seen, ground)
	for i in SLOTS:
		_gain[i] = lerpf(_gain[i], target[i], 1.0 - exp(-dt * (1.6 if seen else 6.0)))  # quickly off the map: the music is there (front.gd)
		var p := beds[i]
		var g := _gain[i] * _duck
		if g > 0.0025:
			var n: String = BEDS[_area][i]
			if p.stream == null:
				p.stream = _streams.get(n)
			p.volume_db = linear_to_db(g)
			if p.stream and not p.playing:
				p.play(_dice.randf() * p.stream.get_length())
		elif p.playing:
			p.stop()
	if ground and not game.halted():
		_shots(dt, speaking)


## Anyone near you talking, or the radio in your ear.
func _speech() -> bool:
	if game.voice.playing:
		return true
	var ear: Vector3 = game.cam.position
	var people: Dictionary = game.folk.people
	for k: String in people:
		var p: Person = people[k]
		if p.mouth.playing and p.position.distance_squared_to(ear) < 144.0:
			return true
	return false


## How loud each loop wants to be, from where you stand, the hour and the weather.
func _targets(seen: bool, ground: bool) -> void:
	target.fill(0.0)
	if not seen:
		return
	var q: Dictionary = game.sim.weather.now(_area)
	var w: World = game.world
	var here: Vector2 = w.uv(game.pos)
	var wind := clampf(maxf(q.wind, maxf(q.storm, q.dust)), 0.0, 1.0)
	var row: Array = BEDS[_area]
	var air: float = (0.35 + 0.65 * wind) * db_to_linear(BED_DB[row[AIR]])
	if _area == "ca":
		air *= 0.55  # a sea breeze, under the surf
	if not ground:
		target[AIR] = air * db_to_linear(ABOVE_DB)
		return
	var out := db_to_linear(UNDER_DB[_under - 1]) if _under else 1.0
	target[AIR] = air * out
	if _area == "ca":
		var inland := -Sea.off("ca", here)  # meters to the water's edge
		target[WATER] = clampf(1.0 - (inland - 4.0) / 110.0, 0.15, 1.0) * (1.0 + 0.35 * wind) * db_to_linear(BED_DB.surf) * out
	elif _area == "fl":
		var coast: float = Sea.COAST.fl.edge[0].x
		target[WATER] = clampf(1.0 - absf(coast - here.x) / 45.0, 0.12, 1.0) * db_to_linear(BED_DB.harbor) * out
		var ferry := here.distance_to(Vector2(37.2, 4.0))
		target[LIFE] = clampf(1.0 - (ferry - 6.0) / 45.0, 0.08, 1.0) * db_to_linear(BED_DB.ferry) * out
	else:
		target[LIFE] = w.dark * clampf(1.0 - 2.0 * maxf(q.rain, maxf(q.storm, maxf(q.dust, q.wind - 0.3))), 0.0, 1.0) * db_to_linear(BED_DB.crickets) * out
	var from_gate := here.distance_to(Vector2(4.0, 0.0))
	target[GATE] = sqrt(_waiting / 12.0) * clampf(1.2 - from_gate / 32.0, 0.0, 1.0) * db_to_linear(BED_DB.murmur) * (0.5 if _under == 2 else 1.0)
	target[ROOF] = clampf(maxf(q.storm, q.rain * 0.6), 0.0, 1.0) * _cover * db_to_linear(BED_DB.roof)


## main.gd: how much of the everyday wind a roof keeps off you, in dB.
func shelter() -> float:
	return _cover * UNDER_DB[_under - 1] if _under else 0.0


# ---------------------------------------------------------------- the odd noises
func _shots(dt: float, speaking: bool) -> void:
	var q: Dictionary = game.sim.weather.now(_area)
	for k in KINDS:
		_wait[k] -= dt
		if _wait[k] > 0.0:
			continue
		_wait[k] = _dice.randf_range(EVERY[k].x, EVERY[k].y)
		if not _area in AREAS[k]:
			continue
		var w: World = game.world
		var at := Vector3.ZERO
		var far := 0.0  # dB lost to distance
		var wind := maxf(q.wind, maxf(q.storm, q.dust))
		match k:
			GULL:
				if w.dark > 0.5 or q.storm > 0.3:
					continue
				if _area == "fl":
					_wait[k] *= 1.6
				at = game.cam.position + Vector3(_dice.randf_range(-20, 20), _dice.randf_range(6, 14), _dice.randf_range(-20, 20))
				far = _dice.randf_range(-7.0, 0.0)
			FENCE:
				if wind < 0.45:
					continue
				var v: float = w.uv(game.pos).y + _dice.randf_range(-6, 6)
				at = w.at(0, v) + Vector3(0, 1.5, 0)
				far = _falloff(at, 5.0) + linear_to_db(clampf(wind, 0.45, 1.0))
			HORN:
				at = w.at(60, _dice.randf_range(-40, 60)) + Vector3(0, 6, 0)
			STAMP, PAPER:
				var lane := _checking()
				if lane < 0:
					_wait[k] = 1.0
					continue
				var spot: Vector2 = Border.LANES[lane]
				at = w.at(spot.x - 1.2, spot.y) + Vector3(0, 1.0, 0)
				far = _falloff(at, 3.0)
				if far < -15.0:
					continue
			RADIO:
				if speaking or not _agent_near():
					_wait[k] = 4.0
					continue
				at = _near_agent.position + Vector3(0, 1.4, 0)
				far = _falloff(at, 2.0)
		_play(k, at, SHOT_DB[k] + far)


## Quieter by 6 dB for every doubling of the distance beyond `full` meters.
func _falloff(at: Vector3, full: float) -> float:
	return -linear_to_db(maxf(1.0, at.distance_to(game.cam.position) / full))


## The lane where someone's papers are being looked at, or -1.
func _checking() -> int:
	for g in game.sim.areas[_area].groups:
		if g.state == "check" and g.lane >= 0 and g.path.is_empty():
			return g.lane
	return -1


func _agent_near() -> bool:
	var people: Dictionary = game.folk.people
	for k: String in people:
		var p: Person = people[k]
		if p.tag is Border.Agent and p.position.distance_squared_to(game.cam.position) < 100.0:
			_near_agent = p
			return true
	return false


func _play(k: int, at: Vector3, db: float) -> void:
	var t := _dice.randi_range(0, TAKES[k] - 1)
	var s: AudioStreamWAV = _streams.get("%s%d" % [KIND_NAMES[k], t])
	if not s:
		return
	for i in SHOTS:
		if _busy[i] <= _clock:
			var p := shots[i]
			p.stream = s
			p.position = at
			p.volume_db = db + linear_to_db(_duck) + _dice.randf_range(-2.0, 1.0) + (UNDER_DB[_under - 1] if _under else 0.0)
			p.pitch_scale = _dice.randf_range(0.94, 1.06)
			p.play()
			_busy[i] = _clock + s.get_length()
			if watching:
				heard[KIND_NAMES[k]] = heard.get(KIND_NAMES[k], 0) + 1
			return


# ---------------------------------------------------------------- the self test
func _listen(seconds: float) -> void:
	for i in int(seconds / 0.1):
		tick(0.1)


func _stand(u: float, v: float) -> void:
	var at: Vector3 = game.world.at(u, v)
	game.pos = Vector3(at.x, game.shore.ground(at.x, at.z), at.z)
	game.cam.position = game.pos + Vector3(0, 1.4, 0)


## Part of --selftest: go to each place and listen.
func selftest(check: Callable, run: Callable) -> void:
	watching = true
	for k: String in BEDS:
		await game.enter(k)
		run.call(40)
		game.land(Vector2(-7.5, 3))
		run.call(40)
		game.voice.stop()
		var w: World = game.world
		game.sim.weather.fixed[k] = {"wind": 1.0, "rain": 0.0, "storm": 0.0, "dust": 0.0}
		game.sim.weather.step(game.sim.clock)
		_stand(6, 3)
		w.dark = 0.0
		heard.clear()
		_listen(120.0)
		var wanted: Array = BEDS[k].filter(func(n: String) -> bool: return n != "")
		var read := wanted.all(func(n: String) -> bool: return n in _streams)
		var others := _streams.keys().filter(func(n: String) -> bool: return n in BED_DB and not n in wanted)
		check.call(read and others.is_empty() and _queue.is_empty(), "%s: its own recordings are read, and no other place's loops" % k)
		check.call(beds[AIR].playing and beds[AIR].stream == _streams[BEDS[k][AIR]], "%s: the wind is there" % k)
		if k == "tx":
			check.call(heard.has("fence") and not beds[LIFE].playing, "tx: by day the fence rattles in the wind and no insects sing (%s)" % [heard])
			game.sim.weather.fixed[k] = {"wind": 0.0, "rain": 0.0, "storm": 0.0, "dust": 0.0}
			game.sim.weather.step(game.sim.clock)
			w.dark = 1.0
			_listen(6.0)
			check.call(beds[LIFE].playing and beds[LIFE].stream == _streams.crickets, "tx: insects at night")
		elif k == "ca":
			check.call(heard.has("gull"), "ca: gulls by day (%s)" % [heard])
			var at_gate := target[WATER]
			var edge: Vector2 = Sea.entry(k, Vector2(0, 140)) - Sea.up(k) * 5.0
			_stand(edge.x, edge.y)
			_listen(1.0)
			check.call(beds[WATER].playing and target[WATER] > at_gate, "ca: the surf is louder near the water (%.2f then %.2f)" % [at_gate, target[WATER]])
		else:
			check.call(heard.has("horn") and beds[WATER].playing and beds[LIFE].playing, "fl: water, the ferry's hum and its horn (%s)" % [heard])
		_stand(6, 3)
		_listen(4.0)
		var waiting: int = game.sim.areas[k].waiting()
		check.call(waiting == 0 or beds[GATE].playing, "%s: a murmur for the %d waiting" % [k, waiting])
		var open := beds[AIR].volume_db
		game.voice.stream = game.lines.values()[0].stream
		game.voice.play()
		_listen(1.0)
		var ducked := beds[AIR].volume_db
		game.voice.stop()
		check.call(ducked < open - 6.0, "%s: the beds make way for speech (%.1f dB under)" % [k, open - ducked])
		game.sim.weather.fixed[k] = {"wind": 1.0, "rain": 1.0, "storm": 1.0, "dust": 0.0}
		game.sim.weather.step(game.sim.clock)
		_listen(4.0)
		var sky := target[AIR]
		_stand(-3.6, 0)
		_listen(3.0)
		check.call(beds[ROOF].playing and game.skies.cover > 0.8 and target[AIR] < sky, "%s: under the roof the rain is overhead and the wind is shut out" % k)
		game.sim.weather.fixed.erase(k)
		game.sim.weather.step(game.sim.clock)
	var players := get_child_count()
	check.call(players == SLOTS + SHOTS, "a fixed number of players (%d)" % players)
	watching = false
	game.rise()
	run.call(20)
	_listen(6.0)
	check.call(beds[AIR].volume_db < -18.0 and not beds[LIFE].playing and not beds[GATE].playing, "from above there is little but the wind")
	game.go_map()
	run.call(30)
	_listen(8.0)
	check.call(beds.all(func(p: AudioStreamPlayer) -> bool: return not p.playing), "the country map is quiet")
