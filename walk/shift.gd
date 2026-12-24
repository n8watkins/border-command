class_name Shift
extends RefCounted
## The director of one shift: the clock, the briefing, calls that nobody has to take, the big moment and the end.
## It watches how busy and how tense things are, brings in a situation when it is too quiet and holds back when it is too much.
## No drawing here, and it knows nothing about the rest of the game: dictionaries go in and come out.
## The words are in data/shifts.json, and docs/lanes/shift.md says what each key means.
##
##   var s := Shift.new(Shift.book(), "new_guy", seed)
##   for e in s.step(delta, {"busy": 0.4, "tense": 0.1}): show(e)
##   s.take(id); s.look(id); s.answer(id, "taste"); s.summary()

const FILE := "res://data/shifts.json"
const SLICE := 0.5  # seconds; a longer step is cut into these, so a slow computer plays the same shift

const QUIET := Vector2(0.35, 0.3)  # below both, busy and tense, it is quiet
const FULL := Vector2(0.8, 0.7)  # above either it is too much, and nothing new comes ...
const EASED := Vector2(0.6, 0.5)  # ... until it is below both of these, and has been for REST seconds
const REST := 12.0
const FEEL := 5.0  # seconds until the director believes what it sees; one shout is not a riot
const LOAD := 0.9  # what the open situations may add up to, busy or tense
const OPEN := 2  # this many at once at most, so sometimes you have to choose
const GAP := 12.0  # seconds between the starts of two of them
const PATIENCE := Vector2(20, 70)  # how long it may be quiet before something comes
const STEADY := 80.0  # when it is neither quiet nor too much, a call over the radio comes this long after the last start
const BOTH := 30.0  # this long after you had to do with one, another one may call, so that you have to choose ...
const OFTEN := 0.35  # ... this often
const LAST_CHANCE := 60.0  # this long before the big moment the shift must have had its least
const WIND_DOWN := 45.0  # from the end of the big moment to the end of the shift

const KEYS := ["id", "where", "when", "who", "see", "truth", "answers", "later"]
const PLACES := ["station", "crossing", "road", "beach", "hills", "tacos"]

var id := ""
var row: Dictionary  # this shift, from the book
var stage := "opening"  # opening, briefing, work, big, after, over
var t := 0.0  # seconds since the work began
var busy := 0.0  # what the director feels, world and situations together
var tense := 0.0
var flags := {}  # what is known to have happened, also in earlier shifts
var past: Array[Dictionary] = []  # one entry for each situation that came, in the order they came
var on := ""  # the one you are dealing with

var _all := {}  # id -> situation
var _open := {}  # id -> {"s", "truth", "waits", "lasts", "big", "entry"}
var _came := {}  # ids that had their turn
var _fixed: Array = []  # what has to come, the next one first
var _next: Array[String] = []  # what an earlier answer brings
var _later: Array[Dictionary] = []  # what comes back during this shift: {"t", "text", "brings", "from"}
var _home: Array[Dictionary] = []  # ... after work
var _other: Array[Dictionary] = []  # ... in another shift
var _lines: Array = []
var _wait := 0.0  # until the next line of the opening or the briefing
var _quiet := 0.0  # how long it has been quiet
var _held := false
var _eased := 0.0
var _started := -GAP  # when the last one came
var _both := false  # the next one does not wait for this one to be over
var _dealt := 0  # how many came from the pool
var _big_done := 0.0
var _out: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


## Everything in the file: {"shifts": [...], "situations": [...]}.
static func book() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(FILE))


## `carry` is what summary().carry gave at the end of the shift before.
func _init(from: Dictionary, id_: String, seed_ := 0, carry := {}) -> void:
	id = id_
	for q: Dictionary in from.shifts:
		if q.id == id:
			row = q
	for s: Dictionary in from.situations:
		_all[s.id] = s
	if seed_:
		_rng.seed = seed_ * 769 + 5
	else:
		_rng.randomize()
	_fixed = row.fixed.duplicate()
	for f: String in carry.get("flags", []):
		flags[f] = true
	for l: Dictionary in carry.get("later", []):
		if l.at == id:
			_later.append({"t": 0.0, "text": l.text, "brings": l.get("brings", ""), "from": l.from})
		else:
			_other.append(l)
	_lines = row.opening.duplicate()


# ---------------------------------------------------------------- time
## Goes on by `delta` seconds of play. `world` is how it looks out there, {"busy", "tense"}, each 0 to 1.
## Gives back what happened, in order; every one has a "type":
## stage {"stage"}, say {"who", "say", "secs"}, call {"id", "where", "who", "first", "radio", "waits", "big"},
## gone {"id", "there", ...}: over without an answer of yours, later {"from", "text"}, end {"summary"}.
func step(delta: float, world := {}) -> Array[Dictionary]:
	var b := _part(world.get("busy", 0.0))
	var n := _part(world.get("tense", 0.0))
	while delta > 0.0 and stage != "over":
		_slice(minf(delta, SLICE), b, n)
		delta -= SLICE
	var out := _out
	_out = []
	return out


static func _part(x: float) -> float:
	return clampf(x, 0.0, 1.0) if is_finite(x) else 0.0


## Past the talking, to the next part of the morning.
func skip_talk() -> void:
	if stage in ["opening", "briefing"]:
		_lines = []
		_wait = 0.0


## What the clock on the wall says, in hours. In the last minute it hurries to the end of the shift.
func hour() -> float:
	var h := _hour_at(t if stage != "after" and stage != "over" else _big_done)
	if stage == "after" or stage == "over":
		h = lerpf(h, row.to, clampf((t - _big_done) / WIND_DOWN, 0.0, 1.0))
	return h


func clock() -> String:
	var m := int(hour() * 60.0 + 0.001)
	return "%d:%02d" % [m / 60 % 24, m % 60]


## "quiet", "fine" or "full", as the director feels it.
func mood() -> String:
	if _held:
		return "full"
	return "quiet" if busy < QUIET.x and tense < QUIET.y else "fine"


func _hour_at(sec: float) -> float:
	return lerpf(row.from, row.to, clampf(sec / row.length, 0.0, 1.0))


func _slice(dt: float, b: float, n: float) -> void:
	if stage in ["opening", "briefing"]:
		_talk(dt)
		return
	t += dt
	_feel(dt, b, n)
	_run_out(dt)
	_come_back()
	match stage:
		"work":
			_direct(dt)
		"big":
			if _open.is_empty():
				_big_done = t
				_go("after")
		"after":
			if t - _big_done >= WIND_DOWN:
				_go("over")
				_out.append({"type": "end", "summary": summary()})


func _talk(dt: float) -> void:
	_wait -= dt
	if _wait > 0.0:
		return
	if _lines.is_empty():
		if stage == "opening":
			_go("briefing")
			_lines = row.briefing.duplicate()
		else:
			_go("work")
		return
	var line: Dictionary = _lines.pop_front()
	_wait = 1.0 + 0.36 * line.say.split(" ").size()
	_out.append({"type": "say", "who": line.who, "say": line.say, "secs": _wait})


func _go(to: String) -> void:
	stage = to
	_out.append({"type": "stage", "stage": to})


# ---------------------------------------------------------------- the director
func _feel(dt: float, b: float, n: float) -> void:
	var own := _load()
	var k := 1.0 - exp(-dt / FEEL)
	busy = lerpf(busy, minf(1.0, b + own.x), k)
	tense = lerpf(tense, minf(1.0, n + own.y), k)
	if busy > FULL.x or tense > FULL.y:
		_held = true
		_eased = 0.0
	elif _held:
		_eased = _eased + dt if busy < EASED.x and tense < EASED.y else 0.0
		_held = _eased < REST
	_quiet = _quiet + dt if mood() == "quiet" else 0.0


func _direct(dt: float) -> void:
	if t - _started < GAP:
		return
	var big: Dictionary = row.big
	var dry: bool = _left() == 0 and _fixed.is_empty() and _quiet >= PATIENCE.y and t >= big.at - LAST_CHANCE  # nothing else to wait for
	if (t >= big.at or dry) and _open.is_empty() and (not _held or t >= big.latest):
		_go("big")
		_bring(big.id, true)
		return
	if not _fixed.is_empty() and t >= _fixed[0].at:
		if _fits(_all[_fixed[0].id]) and (not _held or t >= _fixed[0].latest):
			_bring(_fixed.pop_front().id)
		return
	if t >= big.at:
		return
	var must: bool = _dealt < row.least and t >= big.at - LAST_CHANCE
	if _held and not must:
		return
	var bored := _quiet >= _patience()
	var choose := _both and on != "" and t - _started >= BOTH
	if must or bored or choose or t - _started >= STEADY:
		var pick := _pick(not (must or bored))
		if pick:
			_dealt += 0 if pick in _next else 1
			_next.erase(pick)
			_bring(pick)


## Spreads what is left over the time that is left.
func _patience() -> float:
	return clampf((row.big.at - t) / (_left() + 1.0) * 0.8, PATIENCE.x, PATIENCE.y)


func _left() -> int:
	return mini(row.most - _dealt, row.pool.filter(func(k: String) -> bool: return not _came.has(k)).size()) + _next.size()


## What comes next: first what an earlier answer brings, then by chance from the pool, rather somewhere else than the last one.
func _pick(radio_only: bool) -> String:
	for k in _next:
		if _can(k) and not (radio_only and not _all[k].when.radio):
			return k
	if _dealt >= row.most:
		return ""
	var last: String = "" if past.is_empty() else past[-1].where
	var fits: Array = row.pool.filter(func(k: String) -> bool: return _can(k) and not (radio_only and not _all[k].when.radio))
	if fits.is_empty():
		return ""
	var weights := PackedFloat32Array(fits.map(func(k: String) -> float: return 0.3 if _all[k].where == last else 1.0))
	return fits[_rng.rand_weighted(weights)]


func _can(k: String) -> bool:
	var s: Dictionary = _all[k]
	var w: Dictionary = s.when
	if _came.has(k) or not _fits(s):
		return false
	if w.has("hours") and (hour() < w.hours[0] or hour() > w.hours[1]):
		return false
	if not w.get("if", []).all(func(f: String) -> bool: return flags.has(f)) or w.get("not", []).any(func(f: String) -> bool: return flags.has(f)):
		return false
	# it must be over before the next thing that has to come, so that never waits and never comes on top
	var until: float = row.big.latest if _fixed.is_empty() else _fixed[0].latest
	return t + tail(s) <= until


func _fits(s: Dictionary) -> bool:
	var own := _load()
	return _open.size() < OPEN and own.x + s.when.busy <= LOAD + 0.001 and own.y + s.when.tense <= LOAD + 0.001


func _load() -> Vector2:
	var v := Vector2.ZERO
	for k: String in _open:
		v += Vector2(_open[k].s.when.busy, _open[k].s.when.tense)
	return v


## The longest a situation can take, whatever you do.
static func tail(s: Dictionary) -> float:
	return s.when.waits + s.when.lasts


func _bring(k: String, big := false) -> void:
	var s: Dictionary = _all[k]
	var odds := PackedFloat32Array(s.truth.map(func(q: Dictionary) -> float: return q.get("odds", 1.0)))
	var truth: Dictionary = s.truth[_rng.rand_weighted(odds)]
	var entry := {"id": k, "where": s.where, "truth": truth.id, "is": truth.is, "at": t, "clock": clock(), "there": false, "answer": "", "say": "", "then": "", "deeds": []}
	past.append(entry)
	_came[k] = true
	_open[k] = {"s": s, "truth": truth.id, "waits": float(s.when.waits), "lasts": float(s.when.lasts), "big": big, "entry": entry}
	_started = t
	_both = _rng.randf() < OFTEN
	_quiet = 0.0
	_out.append({"type": "call", "id": k, "where": s.where, "who": s.who, "first": s.see.first, "radio": s.when.radio, "waits": s.when.waits, "big": big})


# ---------------------------------------------------------------- what you do
## What is waiting for you or being dealt with: [{"id", "where", "radio", "big", "on", "left"}], left in seconds.
func open() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: String in _open:
		var o: Dictionary = _open[k]
		out.append({"id": k, "where": o.s.where, "radio": o.s.when.radio, "big": o.big, "on": k == on, "left": o.lasts if k == on else o.waits})
	return out


## You go there. Whatever you were dealing with waits for you, as long as it still can.
func take(k: String) -> bool:
	if not _open.has(k):
		return false
	on = k
	_open[k].entry.there = true
	return true


## You turn your back on it for now.
func leave() -> void:
	on = ""


## What you can see and do, once you are there. What is really going on is not in it.
func look(k: String) -> Dictionary:
	if k != on or not _open.has(k):
		return {}
	var o: Dictionary = _open[k]
	var see := [o.s.see.first]
	for q: Dictionary in o.s.see.closer:
		if q.get("if", o.truth) == o.truth:
			see.append(q.say)
	return {"id": k, "where": o.s.where, "who": o.s.who, "see": see, "answers": o.s.answers.map(func(a: Dictionary) -> Dictionary: return {"id": a.id, "say": a.say})}


## Your answer. Doing nothing can be said from anywhere, the others only when you are there.
## Gives back {"id", "answer", "say", "then", "deeds"}, or nothing when it cannot be.
func answer(k: String, a: String) -> Dictionary:
	if not _open.has(k):
		return {}
	for q: Dictionary in _open[k].s.answers:
		if q.id == a and (k == on or q.get("nothing", false)):
			return _close(k, q)
	return {}


func _close(k: String, a: Dictionary) -> Dictionary:
	var o: Dictionary = _open[k]
	var how: Dictionary = a.duplicate()
	how.merge(a.get("by", {}).get(o.truth, {}), true)  # the same answer can end in another way, by what is really going on
	var deeds: Array = how.get("deeds", []).duplicate(true)
	o.entry.merge({"answer": a.id, "say": a.say, "then": how.then, "deeds": deeds}, true)
	for f: String in how.get("sets", []):
		flags[f] = true
	for l: Dictionary in o.s.later:
		if a.id in l.get("after", [a.id]) and l.get("if", o.truth) == o.truth:
			_plan_later(l, k)
	_open.erase(k)
	if on == k:
		on = ""
	return {"id": k, "answer": a.id, "say": a.say, "then": how.then, "deeds": deeds}


func _plan_later(l: Dictionary, from: String) -> void:
	if l.at is String:
		var q := {"at": l.at, "text": l.text, "from": from}
		if l.has("brings"):
			q.brings = l.brings
		(_home if l.at == "home" else _other).append(q)
	else:
		_later.append({"t": t + l.at, "text": l.text, "brings": l.get("brings", ""), "from": from})


## Nobody waits for ever, and what you leave alone goes on without you.
func _run_out(dt: float) -> void:
	for k: String in _open.keys():
		var o: Dictionary = _open[k]
		var which := "lasts" if k == on else "waits"
		o[which] -= dt
		if o[which] <= 0.0:
			var nothing: Dictionary = o.s.answers.filter(func(a: Dictionary) -> bool: return a.get("nothing", false))[0]
			var gone := {"type": "gone", "there": o.entry.there}
			gone.merge(_close(k, nothing))
			_out.append(gone)


func _come_back() -> void:
	for l: Dictionary in _later.duplicate():
		if t >= l.t:
			_later.erase(l)
			if l.text:
				_out.append({"type": "later", "from": l.from, "text": l.text})
			if l.brings and not _came.has(l.brings) and not l.brings in _next:
				_next.append(l.brings)


## Everything the report, the way home and the next shift need.
func summary() -> Dictionary:
	var home := _home.duplicate(true)
	for l in _later:  # it did not make it before the shift was over
		if l.text:
			home.append({"at": "home", "text": l.text, "from": l.from})
	return {"id": id, "name": row.name, "clock": clock(), "log": past.duplicate(true), "home": home,
		"carry": {"flags": flags.keys(), "later": _other.duplicate(true)}}


# ---------------------------------------------------------------- is it written right?
## What is wrong with a situation, one sentence each; nothing when it can be played.
static func faults(s: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: String in KEYS:
		if not s.has(k):
			out.append("%s has no %s" % [s.get("id", "?"), k])
	for k: String in s:
		if not k in KEYS:
			out.append("%s has a key nobody reads: %s" % [s.get("id", "?"), k])
	if out:
		return out
	var say := func(ok: bool, what: String) -> void:
		if not ok:
			out.append("%s: %s" % [s.id, what])
	say.call(s.where in PLACES, "there is no place called %s" % s.where)
	for k: String in ["radio", "waits", "lasts", "busy", "tense"]:
		if not s.when.has(k):
			out.append("%s: when has no %s" % [s.id, k])
	if out:
		return out
	say.call(s.when.waits > 0 and s.when.lasts > 0, "it has to end by itself")
	say.call(s.when.busy <= LOAD and s.when.tense <= LOAD, "it is too much even alone")
	say.call(not s.who.is_empty() and s.see.first and not s.see.closer.is_empty(), "somebody is there, and there is more to see when you go closer")
	var truths: Array = s.truth.map(func(q: Dictionary) -> String: return q.id)
	say.call(not truths.is_empty(), "something has to be true")
	var ids: Array = s.answers.map(func(a: Dictionary) -> String: return a.id)
	var nothing: Array = s.answers.filter(func(a: Dictionary) -> bool: return a.get("nothing", false))
	say.call(nothing.size() == 1 and nothing[0].has("fair"), "doing nothing is one of the answers, with a reason")
	say.call(s.answers.filter(func(a: Dictionary) -> bool: return a.has("fair")).size() >= 2, "two answers can be defended")
	for a: Dictionary in s.answers:
		say.call(a.has("then") or truths.all(func(q: String) -> bool: return a.get("by", {}).get(q, {}).has("then")), "%s leads nowhere" % a.id)
		say.call(ids.count(a.id) == 1, "%s is there twice" % a.id)
		say.call(a.get("by", {}).keys().all(func(q: String) -> bool: return q in truths), "%s knows a truth that is not there" % a.id)
		for d: Dictionary in _deeds(a):
			say.call(d.has("deed") and d.has("seen"), "%s has a deed without a name or without who saw it" % a.id)
	for q: Dictionary in s.see.closer + s.later:
		say.call(q.get("if", truths[0]) in truths, "something hangs on a truth that is not there")
	for l: Dictionary in s.later:
		say.call(l.has("at") and l.has("text") and l.get("after", []).all(func(a: String) -> bool: return a in ids), "what comes back hangs on an answer that is not there")
	say.call(not s.later.is_empty(), "nothing comes back later")
	return out


static func _deeds(a: Dictionary) -> Array:
	var out: Array = a.get("deeds", []).duplicate()
	for q: Dictionary in a.get("by", {}).values():
		out.append_array(q.get("deeds", []))
	return out


## The same for a whole shift. Without any of these it always comes to an end, and always has something in it.
static func faults_of_shift(from: Dictionary, id_: String) -> Array[String]:
	var out: Array[String] = []
	var all := {}
	for s: Dictionary in from.situations:
		if all.has(s.id):
			out.append("%s is there twice" % s.id)
		all[s.id] = s
	var rows: Array = from.shifts.filter(func(q: Dictionary) -> bool: return q.id == id_)
	if rows.size() != 1:
		out.append("there is no one shift called " + id_)
		return out
	var r: Dictionary = rows[0]
	var used: Array = r.pool + r.fixed.map(func(q: Dictionary) -> String: return q.id) + [r.big.id]
	for k: String in used:
		if not all.has(k):
			out.append("there is no situation called " + k)
		if used.count(k) > 1:
			out.append(k + " is in the shift twice")
	for s: Dictionary in from.situations:
		for l: Dictionary in s.later:
			if l.has("brings") and not all.has(l.brings):
				out.append("%s brings %s, which is not there" % [s.id, l.brings])
	if out:
		return out
	var before := 0.0  # when the last thing that has to come is surely over
	for q: Dictionary in r.fixed + [r.big]:
		if q.latest < q.at or q.latest < before:
			out.append(q.id + " can come on top of what has to come before it")
		before = q.latest + GAP + tail(all[q.id])
	if before + WIND_DOWN > r.length:
		out.append("the shift can last longer than it should")
	if not r.fixed.is_empty() and r.fixed[-1].latest + GAP + tail(all[r.fixed[-1].id]) > r.big.at - LAST_CHANCE:
		out.append("there is no time left between what has to come and the big moment")
	var sure: Array = r.pool.filter(func(k: String) -> bool:
		var w: Dictionary = all[k].when
		return not (w.has("hours") or w.has("if") or w.has("not")) and r.big.at - LAST_CHANCE + GAP + tail(all[k]) <= r.big.latest)
	if sure.size() < r.least or r.least < 1 or r.most < r.least:
		out.append("the pool cannot fill the shift")
	return out
