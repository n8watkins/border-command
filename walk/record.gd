class_name Record
extends RefCounted
## What Eddie carries with him: trouble (zero to five marks), money, rest, and how each group sees him. docs/DESIGN.md has the tables.
## Plain dictionaries in and out, no drawing, no luck: the same deeds always end the same way.
## A deed only counts when somebody saw it, it was filmed or reported, or he admits it. Nothing here pays for arrests or turning back.
## The order of a day: morning(), then deed(), aim(), amends(), camera(), learn(); then report(), evening(), home().

const MAX := 5
const STEPS := [
	{"id": "", "name": "", "say": ""},
	{"id": "look", "name": "A look", "say": "Ortiz raises an eyebrow."},
	{"id": "talk", "name": "A talking-to", "say": "Vega's office, door closed."},
	{"id": "writeup", "name": "A write-up", "say": "It goes in your file, and you lose a tool for a shift."},
	{"id": "suspended", "name": "Suspended", "say": "A shift without pay. You still have to live through the day."},
	{"id": "fired", "name": "Fired", "say": "Vega puts out a hand for the badge."},
]
const GROUPS := ["partners", "locals", "line", "protesters", "news"]

## marks: trouble once it is known. view: how those who know of it see him after, one number for everybody or one for each group.
## how: known by itself, whoever was there. The rows of zeros are there on purpose: the job itself earns nothing and costs nothing.
const DEEDS := {
	"force": {"marks": 1, "view": -0.25, "force": true},  # laid hands on somebody without a reason
	"force_hard": {"marks": 2, "view": -0.4, "force": true},  # pepper spray or the taser without a reason
	"bad_video": {"marks": 1, "view": -0.1, "how": "filmed"},  # it looks worse than it was; a wrong deed that is filmed is that deed
	"camera_off": {"marks": 1, "view": 0.0, "how": "reported"},  # the camera notes it by itself
	"lie": {"marks": 1, "view": 0.0},  # in a report; report() and learn() use it
	"covered": {"marks": 1, "view": {"partners": 0.15}},  # forgot something because a partner asked
	"told_on": {"marks": 0, "view": {"partners": -0.2}},
	"favor": {"marks": 2, "view": 0.0},  # did not look at something for a friend
	"kept_word": {"marks": 0, "view": 0.15},
	"broke_word": {"marks": 0, "view": -0.2},
	"helped": {"marks": 0, "view": 0.1},
	"rude": {"marks": 0, "view": -0.1},
	"arrest": {"marks": 0, "view": 0.0},
	"turned_back": {"marks": 0, "view": 0.0},
	"let_in": {"marks": 0, "view": 0.0},
	"processed": {"marks": 0, "view": 0.0},
}
const AIMED := "taser_child"  # only aim() makes this one, and only evening() gives its marks
const AIMED_VIEW := -0.4

const HOLD := 0.7  # seconds on a child: shorter is a moment
const APART := 2.0  # seconds off every child, and the next time is a new time
const AT_ONCE := 6.0  # seconds in which saying sorry still helps

const PAY := 190  # for a shift, whatever happened in it
const EXTRA := 30  # for an extra hour
const HOURS := 4  # the most extra hours in a day
const BILLS := {"rent": 40, "food": 20, "truck": 25}

var shift := 0
var phase := "home"  # home, shift, evening
var ended := ""  # "fired"
var marks := 0
var money := 140
var owed := 2400  # two months of rent
var rest := 0.7  # 0 to 1
var bed := "home"  # or "truck": where he slept
var view := {}  # group: -1 to 1
var deeds: Array = []
var file: Array = []  # what is written down about him: {shift, step, why}
var locker := {}  # tool: worked shifts it stays there
var later: Array = []  # {what, who, shift, id}
var off := false  # suspended today
var aimed := 0  # how many times he held the taser on a child, or pressed the trigger
var camera_on := true

var _suspend := false  # the next shift
var _settled := 0  # marks at the last evening
var _gained := false  # any mark since then
var _why: Array = []  # ids of the deeds that came to light since then and were trouble
var _handed_in := false  # today's report
var _caught: Array = []  # shifts whose report is known to be a lie
var _owned: Array = []  # kinds of deeds he owned up to: it helps once for each
var _extra := 0
var _bad_day := false
var _late := false  # the truck was not paid for
var _start := {}  # this shift from its beginning
var _case := {}  # the taser on a child right now: {sec, id, family}
var _off_child := 0.0
var _sorry_for := -1


func _init() -> void:
	for g: String in GROUPS:
		view[g] = 0.0


# ---------------------------------------------------------------- the day
## A new shift: {shift, works, late, bed, locker, due, tired}. due is what comes back today: {what, who, shift, id, sorry}.
func morning() -> Dictionary:
	if ended or phase != "home":
		return {}
	shift += 1
	phase = "shift"
	off = _suspend
	_suspend = false
	camera_on = true
	_handed_in = false
	_drop_case()
	_sorry_for = -1
	_start = data(false)
	return _today()


func _today() -> Dictionary:
	var due := []
	for l: Dictionary in later:
		if l.shift == shift:
			var one := l.duplicate()
			one.sorry = _find(l.id).get("sorry", false)
			due.append(one)
	return {"shift": shift, "works": not off, "late": _late, "bed": bed, "locker": locker.keys(), "due": due, "tired": tired()}


## Back to the start of this shift, also after being fired. The same dictionary as morning().
func again() -> Dictionary:
	if _start.is_empty():
		return {}
	var s := _start
	load_data(s)
	_start = s
	return _today()


## What little rest does: how much slower his hands are, and the odds of a wrong name and of a missed detail.
func tired() -> Dictionary:
	var k := clampf((0.5 - rest) / 0.5, 0.0, 1.0)
	return {"slow": 1.0 + 0.5 * k, "names": 0.3 * k, "miss": 0.35 * k}


## For the screen.
func state() -> Dictionary:
	return {"shift": shift, "marks": marks, "step": STEPS[marks].id, "money": money, "owed": owed, "rest": rest, "bed": bed, "view": view.duplicate(), "locker": locker.keys(), "off": off, "ended": ended}


# ---------------------------------------------------------------- what he does
## Something he did: {what, seen, filmed, reported, reason, on, tool, who}.
## seen: everybody who saw it, as {who, group} or only the group. filmed: by a phone; his own camera films whenever it is on.
## reason: true when force had one. on: "child" or "adult".
## Gives {ok, id, counts, how, marks, trouble}: marks is what it added, trouble what he has now.
func deed(d: Dictionary) -> Dictionary:
	var what: String = d.get("what", "")
	if ended or phase == "home" or not DEEDS.has(what):
		return {"ok": false}
	var row: Dictionary = DEEDS[what]
	if row.has("force") and d.get("on", "") == "child":
		return {"ok": false}  # never happens, whatever the player presses
	var one := _new(what, d)
	one.marks = 0 if row.has("force") and d.get("reason", false) else row.marks
	one.view = 0.0 if row.has("force") and d.get("reason", false) else row.view
	var how := ""
	if one.seen:
		how = "seen"
	elif one.filmed:
		how = "filmed"
	elif d.get("reported", false):
		how = "reported"
	elif row.has("how"):
		how = row.how
	if row.get("how", "") == "filmed":
		one.filmed = true
	return _known(one, how)


## Something that was not known comes out: filmed, reported, admitted, or seen after all. It counts once.
func learn(id: int, how: String, seen := []) -> Dictionary:
	var one := _find(id)
	if ended or one.is_empty() or one.how or not how in ["seen", "filmed", "reported", "admitted"]:
		return {"ok": false}
	one.seen = _witnesses(seen)
	one.filmed = one.filmed or how == "filmed"
	var got := _known(one, how)
	if one.lied:
		_lie_known(one.shift)
	got.trouble = marks
	return got


## The camera on his chest. Switching it off is a mark by itself, once in a shift.
func camera(on: bool) -> Dictionary:
	var was := camera_on
	camera_on = on
	if was and not on and not deeds.any(func(o: Dictionary) -> bool: return o.what == "camera_off" and o.shift == shift):
		return deed({"what": "camera_off"})
	return {"ok": false}


func _new(what: String, d: Dictionary) -> Dictionary:
	var one := {"id": deeds.size(), "what": what, "shift": shift, "marks": 0, "view": 0.0, "how": "", "seen": _witnesses(d.get("seen", [])), "filmed": bool(d.get("filmed", false)),
		"tape": camera_on and phase == "shift" and not off, "tool": String(d.get("tool", "")), "who": String(d.get("who", "")), "lied": false, "told": false, "took": {}}
	deeds.append(one)
	return one


func _known(one: Dictionary, how: String) -> Dictionary:
	one.how = how
	var before := marks
	if how:
		_mark(one.marks)
		if one.marks > 0 or one.what == AIMED:
			_why.append(one.id)
		_see(one)
	return {"ok": true, "id": one.id, "counts": how != "", "how": how, "marks": marks - before, "trouble": marks}


func _mark(n: int) -> void:
	marks = clampi(marks + n, 0, MAX)
	_gained = _gained or n > 0


## Those who saw it think what they think, and a video on a phone reaches everybody, the others half as much as the news.
func _see(one: Dictionary) -> void:
	for g: String in GROUPS:
		var was_there: bool = one.seen.any(func(w: Dictionary) -> bool: return w.group == g)
		var part := 1.0 if was_there or one.filmed and g == "news" else (0.5 if one.filmed else 0.0)
		var by: float = one.view.get(g, 0.0) if one.view is Dictionary else one.view
		if part * by != 0.0:
			var now := clampf(view[g] + part * by, -1.0, 1.0)
			one.took[g] = now - view[g]
			view[g] = now


func _witnesses(seen: Array) -> Array:
	return seen.map(func(w: Variant) -> Dictionary: return {"who": String(w.get("who", "")), "group": String(w.get("group", ""))} if w is Dictionary else {"who": "", "group": String(w)})


func _find(id: int) -> Dictionary:
	return deeds[id] if id >= 0 and id < deeds.size() else {}


# ---------------------------------------------------------------- the taser and children
## Call it every frame while the taser is out, and once with {away: true} when it goes back.
## {sec, trigger, child, behind, family, group, seen, filmed}: sec since the last call; child: who it points at, "" for no child;
## behind: a child right behind the adult it points at; family: who files the complaint; group: which group the child belongs to.
## Gives {fires, cues}: it never fires at a child or with one behind. cues are {id, who, say}, each given once.
func aim(a: Dictionary) -> Dictionary:
	var cues := []
	var child: String = a.get("child", "")
	if a.get("away", false):
		_drop_case()
		return {"fires": false, "cues": cues}
	if ended or phase == "home":
		return {"fires": false, "cues": cues}
	var sec: float = a.get("sec", 0.0)
	var pressed: bool = a.get("trigger", false)
	if child == "":
		_off_child += sec
		if _off_child >= APART:
			_case = {}
		if a.get("behind", ""):
			if pressed:
				cues.append({"id": "child_behind", "who": "eddie", "say": ""})
			return {"fires": false, "cues": cues}
		return {"fires": pressed, "cues": cues}
	_off_child = 0.0
	var seen := _witnesses(a.get("seen", []))
	var ortiz := seen.any(func(w: Dictionary) -> bool: return w.who == "ortiz")
	if _case.is_empty():
		_case = {"sec": 0.0, "id": -1}
		cues.append({"id": "flicker", "who": "", "say": ""})
		if ortiz:
			cues.append({"id": "warned", "who": "ortiz", "say": "Watch where you point that"})
	_case.sec += sec
	if _case.id < 0 and (_case.sec >= HOLD or pressed):
		_hold(a, child, seen, ortiz, cues)
	if pressed:
		cues.append({"id": "lowers", "who": "eddie", "say": "What am I doing?"})
		_find(_case.id).trigger = true
	return {"fires": false, "cues": cues}


func _hold(a: Dictionary, child: String, seen: Array, ortiz: bool, cues: Array) -> void:
	aimed += 1
	var others := seen.any(func(w: Dictionary) -> bool: return w.group != "partners")
	var family: String = a.get("family", "")
	seen.append({"who": child, "group": String(a.get("group", "line"))})  # the child saw it, so it is never a secret
	var one := _new(AIMED, {"seen": seen, "filmed": others or a.get("filmed", false), "tool": "taser", "who": child})
	one.view = AIMED_VIEW
	one.trigger = false
	one.sorry = false
	one.time = aimed
	one.settled = false
	_known(one, "seen")
	_case.id = one.id
	_sorry_for = one.id
	cues.append({"id": "gasps", "who": "", "say": ""})
	if family:
		cues.append({"id": "between", "who": family, "say": ""})
	if ortiz:
		cues.append({"id": "pushed_down", "who": "ortiz", "say": ""})
	if one.filmed:
		cues.append({"id": "filmed", "who": "", "say": ""})
	for l: Array in [["complaint", 1], ["meet", 2]]:
		later.append({"what": l[0], "who": family if family else child, "shift": shift + l[1], "id": one.id})


func _drop_case() -> void:
	_case = {}
	_off_child = 0.0


## The taser away at once, down on one knee, and sorry: {away, knee, sorry, sec}, sec since it pointed at the child.
## Half of the bad blood goes, and the family knows that he said it. The marks, the file and the locker stay.
func amends(d: Dictionary) -> bool:
	var one := _find(_sorry_for)
	if ended or one.is_empty() or one.sorry or not (d.get("away", false) and d.get("knee", false) and d.get("sorry", false)) or d.get("sec", 0.0) > AT_ONCE:
		return false
	_drop_case()
	one.sorry = true
	for g: String in one.took:
		view[g] = clampf(view[g] - one.took[g] * 0.5, -1.0, 1.0)
	return true


# ---------------------------------------------------------------- the report and the evening
## Today's deeds, for whoever writes the report: {id, what, how, tape}. how is "" when nobody knows; tape: his own camera has it.
func today() -> Array:
	return deeds.filter(func(o: Dictionary) -> bool: return o.shift == shift).map(func(o: Dictionary) -> Dictionary: return {"id": o.id, "what": o.what, "how": o.how, "tape": o.tape})


## {told, lied}: ids of today's deeds. What is in neither was left out.
## A lie is a mark when the deed is known or on his camera, or as soon as it comes out. Leaving something out only leaves it to the camera.
## Telling all of it takes one mark off, once for each kind of deed. Gives {ok, owned, caught, trouble}.
func report(r: Dictionary) -> Dictionary:
	if ended or phase != "shift" or _handed_in:
		return {"ok": false}
	_handed_in = true
	var mine := deeds.filter(func(o: Dictionary) -> bool: return o.shift == shift)
	var told: Array = r.get("told", []).map(func(id: Variant) -> int: return int(id))
	var lied: Array = r.get("lied", []).map(func(id: Variant) -> int: return int(id))
	var fresh := ""  # a kind of deed that was known already and that he owns up to for the first time
	var straight := true
	for o: Dictionary in mine:
		if o.id in lied:
			o.lied = true
			straight = false
		elif o.id in told:
			o.told = true
			if o.how == "":
				_known(o, "admitted")
			elif o.marks > 0 and not o.what in _owned:
				fresh = o.what
		elif (o.marks > 0 or o.what == AIMED) and (o.how or o.tape):
			straight = false
	for o: Dictionary in mine:
		if o.lied and (o.how or o.tape):
			if o.how == "":
				_known(o, "filmed")
			_lie_known(shift)
	var owned := straight and fresh != ""
	if owned:
		_owned.append(fresh)
		marks = maxi(marks - 1, 0)
	return {"ok": true, "owned": owned, "caught": shift in _caught, "trouble": marks}


## One mark for a report that was not true, however many sentences of it.
func _lie_known(of: int) -> void:
	if not of in _caught:
		_caught.append(of)
		var one := _new("lie", {})
		one.marks = DEEDS.lie.marks
		_known(one, "reported")


## The end of a shift: {extra, bad_day}: extra hours worked, and whether it was a hard day for another reason than trouble.
## Gives {marks, step, name, say, why, clean, paid, ended}; step is "" when nothing follows tonight.
func evening(e := {}) -> Dictionary:
	if ended or phase != "shift":
		return {}
	phase = "evening"
	_drop_case()
	_sorry_for = -1
	for o: Dictionary in deeds.duplicate():
		if o.shift == shift and o.how == "" and o.tape:
			_known(o, "filmed")  # somebody looks at what his camera has
	var level := 0
	var pointed := false
	for o: Dictionary in deeds:
		if o.what == AIMED and not o.settled:
			o.settled = true
			pointed = true
			_mark(2)
			var time: int = o.time
			marks = maxi(marks, [0, 0, 4, MAX][mini(time, 3)])
			level = maxi(level, mini(time + 2, MAX))
	var why := []
	for id: int in _why:
		if not deeds[id].what in why:
			why.append(deeds[id].what)
	var clean := not _gained and not off
	if clean:
		marks = maxi(marks - 1, 0)
	if marks > _settled:
		level = maxi(level, marks)
	_bad_day = _gained or e.get("bad_day", false)
	_extra = 0 if off else clampi(int(e.get("extra", 0)), 0, HOURS)
	var paid := 0 if off else PAY + EXTRA * _extra
	money += paid
	if not off:
		for t: String in locker.keys():
			locker[t] -= 1
			if locker[t] <= 0:
				locker.erase(t)
	if level >= 3:
		file.append({"shift": shift, "step": STEPS[level].id, "why": why})
	if pointed:
		locker["taser"] = 1
	elif level == 3:
		locker[_tool_used()] = 1
	_suspend = level == 4
	if level == MAX:
		ended = "fired"
	_settled = marks
	_gained = false
	_why.clear()
	var s: Dictionary = STEPS[level]
	return {"marks": marks, "step": s.id, "name": s.name, "say": s.say, "why": why, "clean": clean, "paid": paid, "ended": ended}


## The tool he misused last, or the taser.
func _tool_used() -> String:
	for i in range(_why.size() - 1, -1, -1):
		if deeds[_why[i]].tool in ["cuffs", "spray", "taser"]:
			return deeds[_why[i]].tool
	return "taser"


## Bills and sleep: {pay, owed, favor}: which bills he pays, in that order (all of them when left out), how much of the old rent, and money for a friend.
## Rent he does not pay is added to what he owes, and he sleeps in the truck. Gives {paid, unpaid, money, owed, bed, rest}.
func home(h := {}) -> Dictionary:
	if ended or phase != "evening":
		return {}
	phase = "home"
	var paid := []
	for b: String in h.get("pay", ["rent", "food", "truck"]):
		if BILLS.has(b) and not b in paid and money >= BILLS[b]:
			money -= BILLS[b]
			paid.append(b)
	var back := clampi(int(h.get("owed", 0)), 0, mini(money, owed))
	money -= back
	owed -= back
	money -= clampi(int(h.get("favor", 0)), 0, money)
	if not "rent" in paid:
		owed += BILLS.rent
	bed = "home" if "rent" in paid else "truck"
	_late = not "truck" in paid
	var by := (0.15 if _extra == 0 else -0.08 * _extra) if bed == "home" else -0.2 - 0.08 * _extra
	by -= 0.0 if "food" in paid else 0.08
	by -= 0.2 if _bad_day else 0.0
	rest = clampf(rest + by, 0.0, 1.0)
	return {"paid": paid, "unpaid": BILLS.keys().filter(func(b: String) -> bool: return not b in paid), "money": money, "owed": owed, "bed": bed, "rest": rest}


# ---------------------------------------------------------------- keeping it
const KEPT := ["shift", "phase", "ended", "marks", "money", "owed", "rest", "bed", "view", "deeds", "file", "locker", "later", "off", "aimed", "camera_on", "_suspend", "_settled", "_gained", "_why", "_handed_in", "_caught", "_owned", "_extra", "_bad_day", "_late"]


## Everything, as plain data that can go through JSON.
func data(with_start := true) -> Dictionary:
	var d := {}
	for k: String in KEPT:
		var v: Variant = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	if with_start:
		d["_start"] = _start.duplicate(true)
	return d


func load_data(d: Dictionary) -> void:
	for k: String in KEPT:
		if d.has(k):
			set(k, _whole(d[k]))
	_start = _whole(d.get("_start", {}))
	_drop_case()
	_sorry_for = -1


## A copy in which whole numbers are whole again: JSON has only one kind of number.
static func _whole(v: Variant) -> Variant:
	if v is Dictionary:
		var d := {}
		for k: Variant in v:
			d[k] = _whole(v[k])
		return d
	if v is Array:
		return v.map(_whole)
	return int(v) if v is float and v == floorf(v) else v
