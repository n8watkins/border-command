class_name Minds
extends RefCounted
## What goes on in everybody: what they need, why they are here, who they care about and what they remember about you.
## It knows nothing about the screen or the rest of the game, and only ever says what people would LIKE to do. Whoever runs the place
## lets them do it (or not) and tells it back with tell(), so one thing leads to the next. Plain dictionaries in and out, ids are text.
## Where somebody comes from and how they look is not in here and can not be put in: add() leaves out every key it does not know.
##
##   var m := Minds.new(7)
##   m.add({"id": "ana", "why": "family", "cares": ["leo"], "at": Vector2(3, 0), "place": 4})
##   for w in m.step(delta, {"heat": 0.8, "you": Vector2.ZERO}):    # {"id", "want", "to", "why", "about", "much", "look"}
##       ...
##   m.tell({"what": "water", "by": "you", "to": "ana"})            # {"deed", "saw", "filmed", "refused"}

const TICK := 0.5  # seconds of play between two thoughts, whatever the frame rate
const BEAT := 1.0  # everybody thinks once in this time, one half of them on every other tick
const NEAR := 4.0  # meters: whose mood rubs off on you, and who you talk to
const CLOSE := 8  # and the most people that can be
const ROUND := 8  # looking around and talking to somebody takes turns: everyone once in so many ticks
const APART := 12.0  # farther than this from somebody you care about, and you worry
const REACH := 10.0  # nobody asks you anything from farther away
const KEEPS := 12  # how many things one person remembers; the strongest stay
const WANTS := ["wait", "complain", "push in", "film", "help", "ask you", "walk off"]

## Why somebody is here. hurry, fear: how they arrive. stay: how hard it is to give up and go, 0 to 1.
const WHY := {
	"family": {"hurry": 0.2, "fear": 0.15, "stay": 0.85},  # somebody waits for them
	"work": {"hurry": 0.55, "fear": 0.1, "stay": 0.75},  # a shift that starts without them
	"doctor": {"hurry": 0.6, "fear": 0.3, "stay": 0.95},
	"safety": {"hurry": 0.1, "fear": 0.5, "stay": 1.0},
	"home": {"hurry": 0.4, "fear": 0.05, "stay": 0.9},
	"sell": {"hurry": 0.45, "fear": 0.1, "stay": 0.6},  # goods that do not keep
	"visit": {"hurry": 0.2, "fear": 0.1, "stay": 0.4},
	"passing": {"hurry": 0.1, "fear": 0.05, "stay": 0.1},  # lives here, walks the dog, wonders what is going on
	"duty": {"hurry": 0.0, "fear": 0.0, "stay": 0.45},  # in uniform. "walk off" is a break for them
}

## What can be done to somebody. like: what they think of whoever did it. The next four are added to what they feel.
## others: how much of all that goes for the ones who only see it. reach: how far away it is noticed. stir: how much it makes them look.
const DEEDS := {
	"calm": {"like": 0.2, "patience": 0.24, "fear": -0.2, "others": 0.45, "reach": 5.0},
	"explain": {"like": 0.2, "patience": 0.28, "fear": -0.1, "others": 0.6, "reach": 7.0},  # why it takes so long
	"water": {"like": 0.35, "patience": 0.12, "fear": -0.08, "thirst": -0.7, "others": 0.3, "reach": 8.0},
	"rest": {"like": 0.3, "patience": 0.12, "tired": -0.4, "others": 0.3, "reach": 8.0},  # a chair, a place in the shade
	"help": {"like": 0.4, "patience": 0.1, "fear": -0.2, "others": 0.4, "reach": 10.0},
	"promise": {"like": 0.1, "patience": 0.3, "fear": -0.1, "others": 0.4, "reach": 5.0},  # anything they take your word for
	"kept": {"like": 0.5, "patience": 0.15, "fear": -0.1, "others": 0.5, "reach": 8.0},
	"broken": {"like": -0.6, "patience": -0.35, "others": 0.6, "reach": 8.0, "stir": 0.2},
	"ignored": {"like": -0.15, "patience": -0.1, "others": 0.2, "reach": 5.0},  # asked you, and you turned away
	"complain": {"patience": -0.02, "others": 1.0, "reach": 7.0, "stir": 0.08},
	"push in": {"like": -0.4, "patience": -0.2, "others": 0.6, "reach": 9.0, "stir": 0.25},  # to: who was passed
	"ask you": {"others": 0.0, "reach": 3.0},  # they asked, whatever you answer
	"film": {"like": -0.05, "others": 0.3, "reach": 5.0, "stir": 0.05},
	"shout": {"like": -0.3, "patience": -0.12, "fear": 0.25, "others": 0.4, "reach": 25.0, "stir": 0.6},
	"shove": {"like": -0.6, "patience": -0.3, "fear": 0.3, "others": 0.5, "reach": 18.0, "stir": 0.8, "force": true},
	"grab": {"like": -0.5, "patience": -0.2, "fear": 0.4, "others": 0.5, "reach": 18.0, "stir": 0.8, "force": true},
	"cuffs": {"like": -0.4, "fear": 0.4, "others": 0.5, "reach": 18.0, "stir": 0.7, "force": true},
	"spray": {"like": -0.8, "patience": -0.3, "fear": 0.6, "others": 0.6, "reach": 25.0, "stir": 1.0, "force": true},
	"taser": {"like": -0.8, "patience": -0.3, "fear": 0.7, "others": 0.6, "reach": 25.0, "stir": 1.0, "force": true},
	"aim": {"like": -0.6, "fear": 0.6, "others": 0.6, "reach": 20.0, "stir": 0.9},  # pointing the taser and nothing more
	"away": {"like": -0.3, "fear": 0.4, "others": 0.4, "reach": 12.0, "stir": 0.4},  # taken somewhere else
}
const AGAIN := 0.45  # what the same thing is worth when it was done to them just now
const FADES := 90.0  # and after so many seconds it counts in full
const SAW := 0.6  # what you saw counts so much of what was done to you
const HEARD := 0.6  # and each time it is told on, so much of that is left
const DEAR := 0.9  # what was done to somebody you care about
const COOL := {"complain": 45.0, "push in": 300.0, "film": 60.0, "help": 20.0, "ask you": 60.0, "walk off": 60.0}


class Mind:
	var id := ""
	var why := "visit"
	var calls := 0.0  # these three from WHY: how fast they get into a hurry, how afraid they are here, how hard it is to give up
	var dread := 0.0
	var stay := 0.0
	var cares: Array[String] = []
	var child := false
	var duty := false
	var phone := true
	var at := Vector2.ZERO
	var place := -1  # in line, 0 is next. -1: not in line
	var shade := false
	var sits := false
	# what they are like, drawn from the same numbers for everyone
	var temper := 0.5
	var bold := 0.5
	var kind := 0.5
	# what they feel, 0 to 1. Only patience is good when it is high
	var thirst := 0.0
	var tired := 0.0
	var fear := 0.0
	var hurry := 0.0
	var patience := 0.8
	var worry := 0.0  # about the ones they care about
	var stir := 0.0  # something is going on over there
	var look := Vector2.ZERO
	var still := 0.0  # seconds since the line moved for them, or somebody spoke to them
	var hope := 0.0  # they saw you give somebody water
	var knows: Array[Dictionary] = []  # {"deed", "what", "by", "to", "w", "how": did, saw or heard, "from", "hands", "t"}
	var likes := {}  # whom -> -1 to 1, counted from what they know
	var near := PackedInt32Array()
	var needy := ""  # who near them needs help the most
	var need := 0.0
	var about := ""
	var want := "wait"
	var since := 0.0
	var says := {}  # what step() gives back for them
	var did := {}  # what they have done already -> when


var now := 0.0
var _seed := 0
var _r := RandomNumberGenerator.new()
var _all: Array[Mind] = []
var _by := {}
var _line := {}  # place -> who stands there
var _left := 0.0
var _turn := 0
var _deeds := 0
var _wants: Array[Dictionary] = []


## Take another seed for every shift: what people bring back from earlier ones is told apart by it.
func _init(s := 1) -> void:
	_seed = s
	_r.seed = hash([s, "minds"])


## Somebody arrives. id is needed. why, cares, child, duty, phone, at, place, shade and sits say who and where they are; temper, bold, kind,
## thirst, tired, fear, hurry and patience are drawn when they are not given; memory is what pack() gave you on an earlier day.
func add(d: Dictionary) -> bool:
	var id := str(d.get("id", ""))
	if id == "" or id == "you" or _by.has(id):
		return false
	var m := Mind.new()
	m.id = id
	m.why = d.get("why", "visit")
	if not WHY.has(m.why):
		m.why = "visit"
	for c: Variant in d.get("cares", []):
		m.cares.append(str(c))
	m.child = d.get("child", false)
	m.duty = d.get("duty", m.why == "duty")
	m.phone = d.get("phone", not m.child)
	var r := RandomNumberGenerator.new()  # their own, so who else is here changes nothing about them
	r.seed = hash([_seed, id])
	var w: Dictionary = WHY[m.why]
	m.calls = w.hurry
	m.dread = w.fear
	m.stay = w.stay
	var own := {"temper": r.randf(), "bold": r.randf(), "kind": r.randf(), "thirst": r.randf_range(0.0, 0.25), "tired": r.randf_range(0.05, 0.3),
		"fear": w.fear + r.randf_range(-0.05, 0.1), "hurry": w.hurry + r.randf_range(-0.1, 0.15), "patience": r.randf_range(0.7, 0.95)}
	for k: String in own:
		m.set(k, clampf(d.get(k, own[k]), 0.0, 1.0))
	for k: Dictionary in d.get("memory", []):
		var e := k.duplicate()
		e.t = now - float(k.get("ago", 0.0))
		e.erase("ago")
		m.knows.append(e)
		_count(m, e.by)
	m.since = now
	m.says = {"id": id, "want": "wait", "to": "", "why": "", "about": "", "much": 0.5}
	_by[id] = m
	_all.append(m)
	put(id, d)
	return true


## Where they are now: at, place, shade, sits. Only what you give changes. A smaller place means the line has moved for them.
func put(id: String, d: Dictionary) -> void:
	var m: Mind = _by.get(id)
	if m == null:
		return
	m.at = d.get("at", m.at)
	m.shade = d.get("shade", m.shade)
	m.sits = d.get("sits", m.sits)
	var p := int(d.get("place", m.place))
	if p != m.place:
		if m.place < 0 or p < 0:
			m.still = 0.0
		elif p < m.place:
			m.still = 0.0
			m.patience = minf(1.0, m.patience + 0.03 * (m.place - p))
		else:
			m.patience = maxf(0.0, m.patience - 0.06)  # somebody got in ahead
		m.place = p


## They are gone. What the others know about them stays.
func leave(id: String) -> void:
	var i := _all.find(_by.get(id))
	if i < 0:
		return
	_all.remove_at(i)
	_by.erase(id)
	for m in _all:
		var n := PackedInt32Array()
		for k in m.near:
			if k != i:
				n.append(k - 1 if k > i else k)
		m.near = n
		if m.needy == id:
			m.needy = ""
			m.need = 0.0
		if m.says.to == id:
			m.says = {"id": m.id, "want": "wait", "to": "", "why": "", "about": "", "much": 0.5}
	_wants = _wants.filter(func(w: Dictionary) -> bool: return w.id != id and w.to != id)


## What somebody takes along to another day. Goes through JSON, and back in with add().
func pack(id: String) -> Dictionary:
	var m: Mind = _by.get(id)
	if m == null:
		return {}
	var mem := []
	for k in m.knows:
		var e := k.duplicate()
		e.ago = now - k.t
		e.erase("t")
		mem.append(e)
	return {"id": id, "why": m.why, "cares": Array(m.cares), "child": m.child, "duty": m.duty, "phone": m.phone, "temper": m.temper, "bold": m.bold, "kind": m.kind, "memory": mem}


## Time goes by. around: heat, wet and dark from 0 to 1, and "you", where you stand (leave it out when you are not here).
## Gives back what everyone would like to do, one entry each: want is one of WANTS, to is whom it is about, why the reason,
## about what they ask or help with, much how strongly from 0 to 1, and look, when there is something to look at, where.
## Between two ticks it is the same list again. Only read it.
func step(dt: float, around := {}) -> Array[Dictionary]:
	_left += dt
	while _left >= TICK - 0.00001:
		_left -= TICK
		_tick(around)
	return _wants


## Something has happened: what (from DEEDS), by whom ("you" or an id), to whom ("" for everybody near), and at, where, if not at whoever it was
## done to. saw says who saw it when you know better than the distance does. Tell it as well when somebody did what they wanted to.
## Gives back the number of it, who saw it, and whose phone was already up. Force on a child is refused and never happens.
func tell(d: Dictionary) -> Dictionary:
	var what: String = d.get("what", "")
	var by := str(d.get("by", "you"))
	var to := str(d.get("to", ""))
	var out := {"deed": "", "saw": [], "filmed": [], "refused": false}
	if not DEEDS.has(what):
		push_warning("Minds: nobody knows what \"%s\" is" % what)
		out.refused = true
		return out
	var q: Dictionary = DEEDS[what]
	var m: Mind = _by.get(to)
	var who: Mind = _by.get(by)
	if q.get("force", false) and (m.child if m else bool(d.get("child", false))):
		out.refused = true
		return out
	if who:
		who.did["help" if what in ["water", "rest", "calm"] else what] = now
		if what == "complain":  # it helps a little to have said it
			who.patience = minf(1.0, who.patience + 0.05)
	var at: Vector2 = d.get("at", m.at if m else (who.at if who else Vector2.ZERO))
	_deeds += 1
	out.deed = "%d-%d" % [_seed, _deeds]
	var deed := {"deed": out.deed, "what": what, "by": by, "to": to}
	if m and m != who:
		_feel(m, q, deed, 1.0, 1.0, "did", at)
	var worse := 1.5 if m and m.child and q.get("like", 0.0) < 0.0 else 1.0
	var given: Array = d.get("saw", [])
	for o in _all:
		if o == m or o == who:
			continue
		if (o.id not in given) if d.has("saw") else o.at.distance_squared_to(at) > q.reach * q.reach:
			continue
		out.saw.append(o.id)
		if o.want == "film":
			out.filmed.append(o.id)
		var dear := to != "" and to in o.cares
		_feel(o, q, deed, DEAR if dear else q.others * worse, DEAR if dear else SAW * worse, "saw", at)
		if what == "water" and by == "you":
			o.hope = 1.0
	return out


## It turns out whether something you promised was true. The one you promised it to learns it, and whoever stands there and knew of the promise.
func turns_out(deed: String, kept: bool) -> Dictionary:
	var to := ""
	var by := ""
	var knew := []
	for m in _all:
		for k in m.knows:
			if k.deed == deed and k.what == "promise":
				knew.append(m.id)
				to = k.to
				by = k.by
	if knew.is_empty():
		return {"deed": "", "saw": [], "filmed": [], "refused": true}
	var it: Mind = _by.get(to)
	var what := "kept" if kept else "broken"
	var saw := knew.filter(func(id: String) -> bool: return id != to and (it == null or _by[id].at.distance_to(it.at) <= DEEDS[what].reach))
	for id: String in knew:
		var m: Mind = _by[id]
		if id == to or id in saw:
			m.knows = m.knows.filter(func(k: Dictionary) -> bool: return k.deed != deed)
	return tell({"what": what, "by": by, "to": to, "saw": saw, "at": it.at if it else _by[knew[0]].at})


## What somebody thinks of you, or of anybody else: -1 to 1, and 0 for a stranger.
func opinion(id: String, of := "you") -> float:
	var m: Mind = _by.get(id)
	return m.likes.get(of, 0.0) if m else 0.0


## What somebody knows about you, the strongest first.
func memory(id: String, of := "you") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var m: Mind = _by.get(id)
	if m:
		for k in m.knows:
			if k.by == of:
				out.append(k.duplicate())
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.w) > absf(b.w))
	return out


## How somebody is doing, to look at.
func view(id: String) -> Dictionary:
	var m: Mind = _by.get(id)
	if m == null:
		return {}
	return {"id": id, "why": m.why, "thirst": m.thirst, "tired": m.tired, "fear": m.fear, "hurry": m.hurry, "patience": m.patience, "worry": m.worry, "stir": m.stir, "want": m.want, "place": m.place, "at": m.at}


## The whole place in two numbers from 0 to 1, for whoever directs the shift: tense, how close it is to going wrong, and busy, how much is waiting.
func mood() -> Dictionary:
	if _all.is_empty():
		return {"tense": 0.0, "busy": 0.0}
	var t := 0.0
	var line := 0
	for m in _all:
		t += maxf(smoothstep(0.35, 0.95, 1.0 - m.patience), 0.7 * m.stir)
		line += int(m.place >= 0)
	return {"tense": t / _all.size(), "busy": minf(1.0, line / 40.0)}


func _tick(around: Dictionary) -> void:
	now += TICK
	_turn = (_turn + 1) % ROUND
	_line.clear()
	for m in _all:
		if m.place >= 0 and (not m.child or not _line.has(m.place)):
			_line[m.place] = m
	for i in range(_turn, _all.size(), ROUND):
		_around(i)
	var heat: float = around.get("heat", 0.3)
	var wet: float = around.get("wet", 0.0)
	var dark: float = around.get("dark", 0.0)
	var here := around.has("you")
	var you: Vector2 = around.get("you", Vector2.ZERO)
	for i in range(_turn % 2, _all.size(), 2):
		var m := _all[i]
		_live(m, heat * (0.35 if m.shade else 1.0), 0.0 if m.shade else wet, dark)
		m.says = _choose(m, here and m.at.distance_squared_to(you) < REACH * REACH)
	_wants = []
	for m in _all:
		_wants.append(m.says)


## Who stands near them, who of those needs something, and a word with one of them.
func _around(i: int) -> void:
	var m := _all[i]
	var d := PackedVector2Array()
	for k in _all.size():
		var s := m.at.distance_squared_to(_all[k].at)
		if s < NEAR * NEAR and k != i:
			d.append(Vector2(s, k))
	d.sort()
	m.near = PackedInt32Array()
	m.needy = ""
	m.need = 0.0
	for k in mini(CLOSE, d.size()):
		m.near.append(int(d[k].y))
		_sees(m, _all[int(d[k].y)], 1.0)
	m.worry = 0.0
	for id in m.cares:
		var o: Mind = _by.get(id)
		if o == null:
			continue
		var far := smoothstep(APART * 0.6, APART * 1.6, m.at.distance_to(o.at))
		m.worry = maxf(m.worry, maxf(far, maxf(o.thirst, maxf(o.fear, o.tired * 0.8)) * 0.8))
		if far < 0.5:
			_sees(m, o, 1.4)
	if m.near and m.knows and _r.randf() < 0.5:
		_gossip(m, _all[m.near[_r.randi() % m.near.size()]])


func _sees(m: Mind, o: Mind, weight: float) -> void:
	var n := maxf(o.thirst, maxf(o.tired * 0.9, o.fear * 0.8)) * weight
	if n > m.need:
		m.need = n
		m.needy = o.id
		m.about = "thirst" if n == o.thirst * weight else ("rest" if n == o.tired * 0.9 * weight else "fear")


## They pass on the strongest thing that the other one does not know yet.
func _gossip(m: Mind, o: Mind) -> void:
	var best := {}
	for k in m.knows:
		if absf(k.w) * HEARD < 0.04 or k.by == o.id or best and absf(k.w) <= absf(best.w):
			continue
		var new := true
		for e in o.knows:
			if e.deed == k.deed:
				new = false
				break
		if new:
			best = k
	if best:
		_learn(o, {"deed": best.deed, "what": best.what, "by": best.by, "to": best.to, "w": best.w * HEARD, "how": "heard", "from": m.id, "hands": int(best.hands) + 1, "t": now})


func _learn(m: Mind, k: Dictionary) -> void:
	for e in m.knows:
		if e.deed == k.deed:
			return
	m.knows.append(k)
	if m.knows.size() > KEEPS:
		var least := 0
		var small := INF
		for i in m.knows.size():
			var e := m.knows[i]
			if absf(e.w) < small and not (e.what == "promise" and e.how == "did"):  # nobody forgets what they were promised
				small = absf(e.w)
				least = i
		var gone: String = m.knows[least].by
		m.knows.remove_at(least)
		_count(m, gone)
	_count(m, k.by)


func _count(m: Mind, by: String) -> void:
	var s := 0.0
	for k in m.knows:
		if k.by == by:
			s += k.w
	m.likes[by] = clampf(s, -1.0, 1.0)


## part: how much of the feeling is theirs. weight: how much it counts for what they think of whoever did it.
func _feel(m: Mind, q: Dictionary, deed: Dictionary, part: float, weight: float, how: String, at: Vector2) -> void:
	var fresh := 1.0
	for k in m.knows:  # the third kind word in a minute is only words
		if k.what == deed.what and k.by == deed.by and k.how == how:
			fresh *= lerpf(AGAIN, 1.0, clampf((now - k.t) / FADES, 0.0, 1.0))
	var worth := part * fresh
	m.patience = clampf(m.patience + q.get("patience", 0.0) * worth, 0.0, 1.0)
	m.fear = clampf(m.fear + q.get("fear", 0.0) * worth, 0.0, 1.0)
	if how == "did":  # nobody is less thirsty for seeing somebody drink
		m.thirst = clampf(m.thirst + q.get("thirst", 0.0), 0.0, 1.0)
		m.tired = clampf(m.tired + q.get("tired", 0.0), 0.0, 1.0)
		if q.get("patience", 0.0) > 0.0:
			m.still = 0.0
	elif q.get("patience", 0.0) > 0.0:
		m.still *= 1.0 - minf(1.0, worth)
	if q.get("stir", 0.0) > 0.0:
		m.stir = clampf(m.stir + q.stir * (1.0 if how == "did" else 0.9), 0.0, 1.0)
		m.look = at
	if q.has("like"):
		_learn(m, {"deed": deed.deed, "what": deed.what, "by": deed.by, "to": deed.to, "w": q.like * weight * fresh, "how": how, "from": "", "hands": 0, "t": now})


func _live(m: Mind, heat: float, wet: float, dark: float) -> void:
	m.thirst = minf(1.0, m.thirst + BEAT * (0.0005 + 0.0024 * heat))
	if m.sits:
		m.tired = maxf(0.0, m.tired - BEAT * 0.004)
	else:
		m.tired = minf(1.0, m.tired + BEAT * (0.0005 + 0.0006 * heat + 0.0006 * wet) * (1.5 if m.child else 1.0))
	m.hurry = minf(1.0, m.hurry + BEAT * 0.0015 * m.calls)
	m.stir *= 0.912  # half of it is gone after eight seconds
	m.hope = maxf(0.0, m.hope - BEAT / 60.0)
	var upset := 1.0 - m.patience
	var sum := 0.0
	var all := 0.0
	var scared := 0.0
	for k in m.near:
		var o := _all[k]
		var u := 1.0 - o.patience
		sum += u * (0.3 + u)  # the loudest one sets the tone
		all += 0.3 + u
		scared += o.fear
	m.fear = lerpf(m.fear, clampf(m.dread + 0.15 * dark + 0.4 * m.worry, 0.0, 1.0), BEAT / 50.0)
	if all > 0.0:
		m.patience += BEAT * 0.012 * (upset - sum / all)
		m.fear += BEAT * 0.006 * (scared / m.near.size() - m.fear)
	var bad := maxf(m.thirst - 0.3, 0.0) + 0.6 * maxf(m.tired - 0.4, 0.0) + 0.5 * maxf(m.worry - 0.5, 0.0)
	var d := -0.0035 * bad * (0.6 + 0.8 * m.temper)
	if m.place >= 0:
		m.still += BEAT
		d -= 0.0014 * smoothstep(20.0, 120.0, m.still) * (0.6 + 0.8 * m.temper) * (0.7 + m.hurry)
	d += 0.004 * maxf(0.0, 0.85 - m.patience) * (1.0 - minf(1.0, bad * 2.0)) * (1.0 - smoothstep(20.0, 120.0, m.still))
	m.patience = clampf(m.patience + BEAT * d, 0.0, 1.0)


func _done(m: Mind, want: String) -> float:
	return 0.6 * maxf(0.0, 1.0 - (now - m.did[want]) / COOL[want]) if m.did and m.did.has(want) else 0.0


## The strongest wish wins. What they want already counts for a little more, so nobody changes their mind twice a second.
func _choose(m: Mind, you: bool) -> Dictionary:
	var upset := 1.0 - m.patience
	var own := maxf(m.thirst, m.tired * 0.9)
	var used := 0.06 if now - m.since > 3.0 else 0.2
	var want := "wait"
	var top := 0.45 + (used if m.want == "wait" else 0.0)
	var v := 0.0
	var ahead: Mind
	if upset > 0.25:
		v = upset * (0.55 + 0.4 * m.temper) - 0.2 * m.fear - _done(m, "complain") + (used if m.want == "complain" else 0.0)
		if v > top:
			top = v
			want = "complain"
	if not m.child:
		v = maxf(1.5 * (upset - 0.4), 1.4 * (maxf(own, m.fear) - 0.5)) * (1.25 - m.stay)
		if v > 0.2:
			v += (used if m.want == "walk off" else 0.0) - _done(m, "walk off")
			if v > top:
				top = v
				want = "walk off"
		if upset > 0.4 and m.place > 0 and not m.duty:
			ahead = _line.get(m.place - 1)
			if ahead and not ahead.child and ahead.id not in m.cares and m.id not in ahead.cares:
				v = upset * (0.3 + 0.35 * m.bold + 0.45 * m.hurry) - 0.4 * m.fear - _done(m, "push in") + (used if m.want == "push in" else 0.0)
				if v > top:
					top = v
					want = "push in"
		if m.stir > 0.2 and m.phone and not m.duty:
			v = m.stir * (0.7 + 0.6 * m.bold) - 0.3 * m.fear - 0.2 * own - _done(m, "film") + (used if m.want == "film" else 0.0)
			if v > top:
				top = v
				want = "film"
	if m.need > 0.45 and m.needy:
		v = m.need * (0.4 + 0.6 * m.kind + (0.2 if m.duty else 0.0)) - 0.35 * own - 0.2 * m.fear - _done(m, "help") + (used if m.want == "help" else 0.0)
		if v > top:
			top = v
			want = "help"
	if you and not m.duty:
		v = maxf(maxf(m.thirst, m.tired * 0.85), maxf(m.worry, maxf(m.fear * 0.7, 0.6 * smoothstep(60.0, 180.0, m.still))))
		if v > 0.3:
			v = v * (0.75 + 0.35 * m.likes.get("you", 0.0)) + 0.15 * m.hope * m.thirst - _done(m, "ask you") + (used if m.want == "ask you" else 0.0)
			if v > top:
				top = v
				want = "ask you"
	if want != m.want:
		m.want = want
		m.since = now
	var out := {"id": m.id, "want": want, "to": "", "why": "", "about": "", "much": minf(top, 1.0)}
	if m.stir > 0.15:
		out.look = m.look
	if want == "wait":
		return out
	match want:
		"complain", "walk off":
			out.why = "fear" if want == "walk off" and m.fear > maxf(upset, own) else _reason(m)
		"push in":
			out.to = ahead.id
			out.why = "hurry" if m.hurry > upset * 0.8 else _reason(m)
		"film":
			out.why = "stir"
		"help":
			out.to = m.needy
			out.about = m.about
			out.why = "cares" if m.needy in m.cares else "kind"
		"ask you":
			out.to = "you"
			out.why = _reason(m)
			out.about = {"thirst": "water", "tired": "rest", "worry": "cares", "fear": "fear", "slow": "how long"}[_reason(m)]
	return out


## What is worst for them just now: thirst, tired, worry, fear or slow.
func _reason(m: Mind) -> String:
	var best := "slow"
	var most := maxf(0.25, 0.6 * smoothstep(30.0, 150.0, m.still))
	if m.thirst > most:
		most = m.thirst
		best = "thirst"
	if m.tired * 0.85 > most:
		most = m.tired * 0.85
		best = "tired"
	if m.worry > most:
		most = m.worry
		best = "worry"
	if m.fear * 0.7 > most:
		best = "fear"
	return best
