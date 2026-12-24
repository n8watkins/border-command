class_name Waves
extends RefCounted
## When many people arrive together: the plan for each day, made the evening before, and how each group was looked after.
## No drawing here. border.gd lets the people in and asks how busy it is; strip.gd and routes.gd show the plan.
## Everyone in a wave is a person with a reason to come. The aim is that they are all seen, safe and answered in time.

## How many come each day, and how many of them go around the gate, is in mode.gd.
## between waves this much of the usual number of people comes, everywhere. With 0.66, detaining on a hunch stops being punished.
const QUIET := 0.8
const NIGHT := 12.0  # hours after seven in the morning
const LONG_WAY := Vector2(24, 42)  # where people cross who go around, in meters along the fence
const SHORT_WAY := Vector2(-21, -12)
const CALL := Border.HOUR  # the chief calls this long before the first of them
const IN_TIME := 5.0 * Border.HOUR  # an answer within this long of arriving
const LEAVE := 7.0 * Border.HOUR  # after the last of them came, nobody waits longer than this to say how it went
const APART := 1.4  # hours between the starts of two waves, when there is room
const TOGETHER := 1.0  # two waves in different areas that start within this many hours need you in both at once
const WELL := 0.9  # a wave went well when nobody collapsed and this many of the people in it were seen and answered in time
const THANKS := 1.0  # what the public gives back when a wave went well and everyone in it was let in or heard

## what comes where: the hours it may start (after seven), who is in it, seconds between two groups
const TYPES := {
	"visitors": {"area": "ca", "hours": [1.6, 3.4], "mix": {"visitor": 6.0, "family": 3.0, "worker": 1.0}, "gap": 6.5},
	"weekend": {"area": "ca", "hours": [7.0, 9.0], "mix": {"family": 5.0, "visitor": 4.0, "asylum": 1.0}, "gap": 6.5},
	"coast": {"area": "ca", "hours": [14.3, 17.2], "mix": {"asylum": 4.0, "family": 3.0, "worker": 2.0}, "gap": 6.5},
	"shift": {"area": "tx", "hours": [1.1, 1.6], "mix": {"worker": 8.0, "visitor": 1.0, "family": 1.0}, "gap": 6.0},
	"morning": {"area": "tx", "hours": [3.6, 4.6], "mix": {"family": 6.0, "asylum": 3.0, "worker": 1.0}, "gap": 6.5},
	"evening": {"area": "tx", "hours": [9.5, 10.6], "mix": {"worker": 7.0, "visitor": 2.0, "family": 1.0}, "gap": 6.0},
	"desert": {"area": "tx", "hours": [15.0, 17.6], "mix": {"asylum": 4.0, "family": 3.0, "worker": 3.0}, "gap": 6.5},
	"ferry": {"area": "fl", "hours": [5.0, 7.8], "mix": {"visitor": 5.0, "family": 3.0, "asylum": 2.0}, "gap": 2.2},
	"sundown": {"area": "fl", "hours": [10.2, 11.6], "mix": {"visitor": 4.0, "family": 4.0, "asylum": 2.0}, "gap": 2.2},
	"late": {"area": "fl", "hours": [13.6, 16.4], "mix": {"asylum": 5.0, "family": 3.0, "worker": 1.0}, "gap": 2.2},
}
const FIRST := {"kind": "morning","at": 3.0}  # the first morning: a small one, a minute and a half in
const PLURAL := {"family": "families", "asylum": "people asking for asylum", "worker": "workers", "visitor": "visitors"}
const SHORT := {"family": "families", "asylum": "asylum claims", "worker": "workers", "visitor": "visitors"}
const PLACE := {"ca": "San Diego", "tx": "El Paso", "fl": "Miami"}


class Wave:
	var id := 0
	var day := 1
	var area := ""
	var type := ""
	var at := 0.0  # hours after seven in the morning when the first of them arrive
	var who: Array[Dictionary] = []  # {"kind", "around", "v", "by", "father"}: one for each group, in the order they come; "by" is how they arrive: "foot", or "car" where cars.gd has lanes
	var long_way := true  # which way those take who go around
	var stage := "planned"  # planned, called, coming, here (all have arrived), done
	var came := 0
	var next := 0.0  # seconds until the next group
	var last := 0.0  # when the last group came
	var here := {}  # group id -> {"g", "heads", "since", "down", "around", "out"}
	var result := {}  # see Waves._close()

	## Everyone in it, children counted.
	func people() -> int:
		var n := 0
		for q in who:
			n += Waves.heads(q)
		return n

	func around() -> int:
		var n := 0
		for q in who:
			n += Waves.heads(q) if q.around else 0
		return n


var level: Dictionary  # how hard the game is, see mode.gd
var today: Array[Wave] = []
var tomorrow: Array[Wave] = []
var rng := RandomNumberGenerator.new()  # its own, so nothing you do changes who sets out
var _kin := RandomNumberGenerator.new()  # who has their father with them
var watched := {}  # area -> true while a camera tower stands there
var _id := 0


func _init(seed_ := 0, level_ := Mode.of(Mode.FIRST)) -> void:
	level = level_
	if seed_:
		rng.seed = seed_ * 131 + 9
		_kin.seed = seed_ * 577 + 3
	else:
		rng.randomize()
		_kin.randomize()
	today = _plan(1)
	tomorrow = _plan(2)


## A parent brings a child, sometimes both parents do; everyone else comes alone.
static func heads(q: Dictionary) -> int:
	return 1 if q.kind != "family" else (3 if q.father else 2)


# ---------------------------------------------------------------- the plan
## Who sets out on one day, and when. The same seed gives the same week, whatever you do.
func _plan(day: int) -> Array[Wave]:
	var out: Array[Wave] = []
	if day > level.week.size():
		return out
	var row: Dictionary = level.week[day - 1]
	if day == 1:
		out.append(_wave(day, FIRST.kind, FIRST.at))
		return out
	var best: Array = []
	var room := -INF
	for i in 60:  # some tries, and the one with as many at once as the day should have, and the most room between the others
		var list := _slots(row.waves, row.dark)
		var gap := 24.0
		var pairs := 0
		for k in range(1, list.size()):
			var between: float = list[k][1] - list[k - 1][1]
			if pairs < row.together and between <= TOGETHER and TYPES[list[k][0]].area != TYPES[list[k - 1][0]].area:
				pairs += 1
			else:
				gap = minf(gap, between)
		gap -= 24.0 * (row.together - pairs)
		if gap > room:
			room = gap
			best = list
		if room >= APART:
			break
	for q in best:
		out.append(_wave(day, q[0], q[1]))
	return out


## [type, hour], sorted by hour: every area gets its turn before any gets a second one.
func _slots(many: int, nights: int) -> Array:
	var out := []
	var areas := Border.AREAS.duplicate()
	_shuffle(areas)
	for i in many:
		var night := i < nights
		var k: String = areas[i % 3]
		var fits := TYPES.keys().filter(func(t: String) -> bool:
			return TYPES[t].area == k and (TYPES[t].hours[0] >= NIGHT) == night and not out.any(func(q: Array) -> bool: return q[0] == t))
		var t: String = fits[rng.randi() % fits.size()]
		out.append([t, rng.randf_range(TYPES[t].hours[0], TYPES[t].hours[1])])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[1] < y[1])
	return out


func _wave(day: int, type: String, at: float) -> Wave:
	var w := Wave.new()
	_id += 1
	w.id = _id
	w.day = day
	w.type = type
	w.area = TYPES[type].area
	w.at = at
	w.long_way = rng.randf() < 0.65
	var mix: Dictionary = TYPES[type].mix
	var row: Dictionary = level.week[day - 1]
	var n := rng.randi_range(row.groups[0], row.groups[1])
	var side := LONG_WAY if w.long_way else SHORT_WAY
	var middle := rng.randf_range(side.x + 3.0, side.y - 3.0)
	for i in n:
		w.who.append({"kind": mix.keys()[rng.rand_weighted(PackedFloat32Array(mix.values()))], "around": false, "v": middle + rng.randf_range(-3.0, 3.0), "by": "foot"})
	var order := range(n)
	_shuffle(order)
	for i in roundi(n * row.around[1 if at >= NIGHT else 0]):
		w.who[order[i]].around = true
	for q in w.who:
		q.father = q.kind == "family" and _kin.randf() < Stories.FATHERS
	Cars.plan(w)
	return w


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t


# ---------------------------------------------------------------- what you know about a wave
## The one place that says what is known about a wave right now, for the strip, the map, the report and whatever you build.
## Always: "area" and "hour", which is rough until the chief has called ("called").
## "seen" once the chief has called, or while a camera tower stands in that area: then also "size" in a word,
## "people", how many there are, "kind", who most of them are, "around", how many will go around the gate,
## and "long_way", which side those take.
func known(w: Wave) -> Dictionary:
	var called := w.stage != "planned"
	var out := {"area": w.area, "called": called, "seen": called or watched.get(w.area, false), "hour": fmod(Border.DAWN + (w.at if called else roundf(w.at)), 24.0)}
	if out.seen:
		out.size = size_name(w)
		out.people = w.people()
		out.kind = most(w)
		out.around = w.around()
		out.long_way = w.long_way
	return out


static func size_name(w: Wave) -> String:
	return "small" if w.who.size() < 10 else ("big" if w.who.size() < 13 else "very big")


## The kind most of them are, or the two that are.
static func most(w: Wave) -> Array:
	var n := {}
	for q in w.who:
		n[q.kind] = n.get(q.kind, 0) + 1
	var kinds := n.keys()
	kinds.sort_custom(func(x: String, y: String) -> bool: return n[x] > n[y] if n[x] != n[y] else x < y)
	return kinds.slice(0, 1 if kinds.size() < 2 or n[kinds[0]] * 2 > w.who.size() else 2)


static func clock_text(hour: float) -> String:
	var m := roundi(hour * 60.0) % 1440
	return "%d:%02d" % [m / 60, m % 60]


## "A group near El Paso at about 11:00." With a camera tower there: "A big group near El Paso at about 11:00, mostly families:
## 14 people, 4 of them around the gate, on the left."
func forecast(w: Wave, brief := false) -> String:
	var k := known(w)
	var dark := ", in the dark" if w.at >= NIGHT else ""
	if brief:  # for a day with many
		return "%s about %s%s%s" % [PLACE[k.area], clock_text(k.hour), dark, ": %d people, %d around, %s" % [k.people, k.around, side_text(w)] if k.seen else ""]
	return "A %sgroup near %s at about %s%s%s." % [k.size + " " if k.seen else "", PLACE[k.area], clock_text(k.hour), dark,
		", mostly %s: %d people, %d of them around the gate, %s" % [" and ".join(k.kind.map(func(q: String) -> String: return PLURAL[q])), k.people, k.around, side_text(w)] if k.seen else ""]


## How busy a day will be, in a few words.
static func count_text(n: int) -> String:
	return "one group is expected" if n == 1 else "%s groups are expected" % ["no", "one", "two", "three", "four", "five", "six"][mini(n, 6)]


## How the day's groups were looked after, for the evening report.
static func summary(list: Array) -> String:
	if list.is_empty():
		return "No large groups came today."
	return "\n".join(list.map(func(w: Wave) -> String:
		var r := w.result
		return "%s %s: %s" % [PLACE[w.area], clock_text(fmod(Border.DAWN + w.at, 24.0)), "%d people, it went well" % r.people if r.well else "%d of %d seen, %d safe, %d in time" % [r.seen, r.people, r.safe, r.in_time]]))


## What the chief says on the radio an hour before.
func call_text(w: Wave) -> String:
	var from: String = {"ca": "Vega here.", "tx": "Dalton here.", "fl": "Reyes here."}[w.area]
	var what: String = {"shift": "The morning shift is coming in","evening": "The evening shift is on its way", "ferry": "A ferry is coming in", "sundown": "The evening ferry is coming in", "late": "A late ferry is coming in",
		"visitors": "Day visitors are on the road", "weekend": "Families and visitors are on the road", "coast": "A group is coming up the coast in the dark", "morning": "A group is on its way, a long road behind them", "desert": "A group is coming in through the dark"}[w.type]
	var out := "%s %s, about %d people, here at %s." % [from, what, w.people(), clock_text(fmod(Border.DAWN + w.at, 24.0))]
	return out + (" Some of them may go around the gate, %s." % side_text(w) if w.around() else "")


## Which side of the gate that is, seen from our side of the fence.
static func side_text(w: Wave) -> String:
	return "on the left" if w.long_way else "on the right"


# ---------------------------------------------------------------- what is next
## The one people are arriving from now, or the next to come today. Null when the day has no more.
func next(area := "") -> Wave:
	for w in today:
		if w.stage in ["planned", "called", "coming"] and (area == "" or w.area == area):
			return w
	return null


## The one whose ways in are worth showing: announced and not all there yet.
func announced(area: String) -> Wave:
	for w in today:
		if w.area == area and w.stage in ["called", "coming"]:
			return w
	return null


# ---------------------------------------------------------------- the day going on
func step(b: Border, dt: float) -> void:
	var now := b.clock - (b.day - 1) * Border.DAY
	for k: String in Border.AREAS:
		watched[k] = b.works.has(k, "tower") > 0
	for w in today:
		match w.stage:
			"planned":
				if now >= w.at * Border.HOUR - CALL:
					w.stage = "called"
					b._note(w.area, "About %d people are on their way, here at %s." % [w.people(), clock_text(fmod(Border.DAWN + w.at, 24.0))], 0)
					b.happened.emit(w.area, "wave_soon", w)
			"called":
				if now >= w.at * Border.HOUR:
					w.stage = "coming"
					b.happened.emit(w.area, "wave", w)
			"coming":
				w.next -= dt
				if w.next <= 0.0:
					w.next = TYPES[w.type].gap
					var g := b._arrive(b.areas[w.area], w.who[w.came])
					w.here[g.id] = {"g": g, "heads": g.looks.size(), "since": b.clock, "down": false, "around": false, "out": ""}
					w.came += 1
					if w.came == w.who.size():
						w.stage = "here"
						w.last = b.clock
		if w.stage in ["coming", "here"] and fmod(b.clock, 0.5) < dt:
			_look(b, w)


## How everyone in a wave is doing.
func _look(b: Border, w: Wave) -> void:
	var left := 0
	for id: int in w.here:
		var q: Dictionary = w.here[id]
		if q.out:
			continue
		var g: Border.Group = q.g
		q.down = q.down or g.state == "down"
		if g.state in ["custody", "care"]:
			q.out = "apart"  # someone detained counts neither for you nor against you
		elif g.verdict:
			q.out = g.verdict if b.clock - q.since <= IN_TIME else "late"
		elif not g in b.areas[w.area].groups:
			q.out = "past" if q.around else "apart"
		q.around = g.state == "runner"
		if q.out:
			q.g = null
		else:
			left += 1
	if w.stage == "here" and (left == 0 or b.clock - w.last > LEAVE):
		_close(b, w)


## How far along it is: how many people have come, and how many of them have their answer.
func progress(w: Wave) -> Dictionary:
	var out := {"people": w.people(), "came": 0, "answered": 0}
	for id: int in w.here:
		out.came += w.here[id].heads
		out.answered += w.here[id].heads if w.here[id].out else 0
	return out


## Everyone has come and been answered, or went their own way: this is how it went.
func _close(b: Border, w: Wave) -> void:
	var r := {"people": 0, "seen": 0, "safe": 0, "in_time": 0, "heard": 0, "well": false, "thanks": 0.0}
	for id: int in w.here:
		var q: Dictionary = w.here[id]
		if q.out == "apart":
			continue
		r.people += q.heads
		r.seen += q.heads if q.out != "past" else 0
		r.safe += q.heads if not q.down else 0
		r.in_time += q.heads if q.out in Border.VERDICTS else 0
		r.heard += q.heads if q.out in ["in", "process"] else 0
	w.here.clear()
	w.stage = "done"
	w.result = r
	# thanks are for people let in or heard; nothing here is ever earned by detaining anyone or turning them back
	if r.people and r.safe == r.people and mini(r.seen, r.in_time) >= WELL * r.people and r.heard:
		r.well = true
		r.thanks = THANKS * r.heard / r.people
		b._mood(r.thanks, 0.0)
	b._note(w.area, result_text(w) + (" People in %s noticed: public trust is up." % PLACE[w.area] if r.well else ""), 0)
	b.happened.emit(w.area, "wave_over", w)


static func result_text(w: Wave) -> String:
	var r := w.result
	if not r.people:
		return "The group at %s is through." % clock_text(fmod(Border.DAWN + w.at, 24.0))
	if mini(mini(r.seen, r.safe), r.in_time) == r.people:
		return "All %d people who came at %s were seen, safe and answered in time." % [r.people, clock_text(fmod(Border.DAWN + w.at, 24.0))]
	return "Of the %d people who came at %s, %d were seen, %d stayed safe and %d were answered in time." % [r.people, clock_text(fmod(Border.DAWN + w.at, 24.0)), r.seen, r.safe, r.in_time]


## For pictures and measurements: straight to a day and an hour (after seven), as if what came before had gone by.
func jump(b: Border, day: int, hours: float) -> void:
	b.day = day
	b.clock = (day - 1) * Border.DAY + hours * Border.HOUR
	today = _plan(day)
	tomorrow = _plan(day + 1)
	for w in today:
		if w.at < hours:
			_close(b, w)


## The evening: today's waves are over, tomorrow's plan becomes the day's, and the one after is made.
## Returns what the report needs: how today's went, and what is known about tomorrow's.
func day_end(b: Border) -> Dictionary:
	for w in today:
		if w.stage in ["coming", "here"]:
			_close(b, w)
	var out := {"today": today, "tomorrow": tomorrow.map(func(w: Wave) -> String: return forecast(w, tomorrow.size() > 3))}
	today = tomorrow
	tomorrow = _plan(b.day + 2)
	return out
