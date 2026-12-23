class_name Sea
extends RefCounted
## Arrivals by sea, off San Diego and Miami. Rules only, no drawing; border.gd calls in and hands itself over, as it does with stakes.gd.
## Some boats land people, some are found adrift with people already swimming. Agents wade in or throw a line.
## Two promises are kept here, whatever the player does: nobody dies in this game, and a child always ends up safe,
## with a parent or with a care worker (see _due, settled and split).

## edge: the waterline as (u, v), land on the right going down the list. window: where people come ashore, along v.
## stand: how far into the water an agent goes. cold: seconds until someone in the water is worn out.
const COAST := {
	"ca": {"edge": [Vector2(-210.7, -91.6), Vector2(-194.2, -66.7), Vector2(-176.1, -42.9), Vector2(-156.9, -19.3), Vector2(-137.3, 4.1), Vector2(-118.5, 26.1), Vector2(-102.3, 47.6), Vector2(-87.4, 68.5), Vector2(-73.0, 89.8), Vector2(-58.1, 111.5), Vector2(-41.5, 133.3), Vector2(-22.9, 155.1), Vector2(-3.2, 176.5)],
		"window": [118.0, 162.0], "stand": 8.5, "cold": 165.0, "place": "the beach", "wades": true},
	"fl": {"edge": [Vector2(42, -60), Vector2(42, 160)], "window": [35.0, 41.0], "stand": -0.7, "cold": 190.0, "place": "the landing", "wades": false},
}
## Miami's floating dock and the ramp up to the quay, as u and v from and to
const DOCK := Rect2(38.8, 32.5, 3.2, 11.0)
const RAMP := Rect2(35.2, 36.6, 3.6, 2.8)
## San Diego's patrol road, the only way between the gate and the beach on foot: from its top to the sand
const ROAD_TOP := Vector2(-10.6, 22)
const ROAD_FOOT := Vector2(-8.6, 124)
const GULLY := [Vector2(-125, -2), Vector2(-112, -44), Vector2(-92, -52)]  # the second way up, far along the beach

const THROW := 21.0  # how far a line reaches
const HAUL := 1.15
const WADE_AT := 14.0  # closer in than this you can stand on San Diego's sand
const JOBS := ["rescue", "tend", "mind", "shore"]  # what agents do at the water
const CREW := 2  # agents that go to the water by themselves, one while the line is long; the others keep the gate going
const ALONE := 80.0  # seconds people wait on the beach before they set out by themselves
const ASK_TIME := 12.0
const WARM := 0.2
const QUESTIONS := ["name", "birthday", "going", "papers"]
const QUESTION_NAMES := {"name": "What is the child's name?", "birthday": "When is the birthday?", "going": "Where are you going?", "papers": "Show me your papers"}
const BOYS := ["Leo", "Oscar", "Theo", "Max", "Gabriel", "Adam"]  # none of them a grown-up's name in papers.gd
const GIRLS := ["Lily", "Nina", "Clara", "Maya", "Sara", "Julia"]
const DAYS := [3, 8, 12, 17, 21, 26]  # few enough that every date can be spoken
const MONTHS := ["January", "March", "April", "June", "August", "October", "November"]


class Boat:
	var id := 0
	var kind := ""  # landing: brings people and leaves. adrift: engine dead, nobody at the wheel. guard: the Coast Guard
	var state := "in"  # in, ashore, out, adrift, towed
	var pos := Vector2.ZERO
	var heading := Vector2(1, 0)
	var speed := 0.0
	var goal := Vector2.ZERO
	var seen := false  # someone on our side has noticed it
	var t := 0.0
	var tow: Boat


## What the border remembers about a group that came by sea.
class Wet:
	var area := ""
	var cold := 0.0  # 1 is worn out
	var strong := 1.0
	var boat: Boat  # the one they came in
	var on: Boat  # the one they are in now
	var seat := 0
	var by: RefCounted  # the agent holding the line
	var by_you := false
	var goal := Vector2.ZERO  # where they reach the shore
	var t := 0.0
	var tended := 0.0
	var kin: Kin


## An adult and a child, and what they say. `odd` means the story does not quite add up; real families can be odd too.
class Kin:
	var real := true
	var odd := false
	var child := ""
	var girl := false
	var says := {}  # question -> [what the adult says, what the child says, 2 fits / 1 could be / 0 does not fit]
	var asked: Array[String] = []  # what you asked the adult
	var heard: Array[String] = []  # and the child, a few steps aside
	var want_apart := false
	var apart := false  # the child stands aside with an agent
	var spot := Vector2.ZERO  # where the child stands then
	var t := 0.0
	var vouched := false  # you said they belong together
	var done := false  # looked into, nothing more to ask
	var end := ""  # family, care, or looking while the police search


class Coast:
	var rng := RandomNumberGenerator.new()
	var next := 0.0
	var boats: Array[Boat] = []
	var guard: Boat
	var carer: Border.Group
	var n := 0


var coasts := {}
var kins: Array[Kin] = []  # everyone who came with a child, to be sure none is ever lost


func _init(seed_ := 0) -> void:
	for k in COAST:
		var c := Coast.new()
		if seed_:
			c.rng.seed = seed_ * 7919 + COAST.keys().find(k)
		else:
			c.rng.randomize()
		c.next = c.rng.randf_range(50, 110)
		coasts[k] = c


# ---------------------------------------------------------------- places
static func up(k: String) -> Vector2:
	return Vector2(0.815, -0.58) if k == "ca" else Vector2(-1, 0)


## Meters from the water's edge: plus is out in the water, minus is on land.
static func off(k: String, p: Vector2) -> float:
	var e: Array = COAST[k].edge
	var best := INF
	for i in e.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, e[i], e[i + 1])
		var d := p.distance_to(q)
		if d < absf(best):
			best = d * (1.0 if (p - q).dot(up(k)) < 0 else -1.0)
	return best


## The place on the water's edge someone at p would head for.
static func entry(k: String, p: Vector2) -> Vector2:
	var w: Array = COAST[k].window
	var e: Array = COAST[k].edge
	var best := Vector2.INF
	for i in 12:
		var v := lerpf(w[0], w[1], i / 11.0)
		for j in e.size() - 1:
			if v >= e[j].y and v <= e[j + 1].y:
				var q: Vector2 = e[j].lerp(e[j + 1], inverse_lerp(e[j].y, e[j + 1].y, v))
				if best == Vector2.INF or q.distance_to(p) < best.distance_to(p):
					best = q
	return best


## Close enough to the water that an agent sent there works from there.
static func by_water(k: String, p: Vector2) -> bool:
	return k in COAST and (off(k, p) > -34.0 and p.y > 90.0 if k == "ca" else p.x > 26.0 and p.y > 28.0 and p.y < 50.0)


static func _road(v: float) -> Vector2:
	return ROAD_TOP.lerp(ROAD_FOOT, clampf(inverse_lerp(ROAD_TOP.y, ROAD_FOOT.y, v), 0, 1))


## The places to pass on the way: San Diego's bluff is only passable on the road, Miami's dock only by its ramp.
static func way(k: String, from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if k == "ca":
		var low := off(k, from) > -44.0 and from.y > -60
		var low_to := off(k, to) > -44.0 and to.y > -60
		if low != low_to:
			# on or beside the road already, you join it where you are
			var here := from if low_to else to
			var beside := here.y > ROAD_TOP.y and here.x > -15.0
			var join := _road(here.y if beside else ROAD_TOP.y)
			out.assign([join, ROAD_FOOT] if low_to else [ROAD_FOOT, join])
			var on_road := low and from.y < ROAD_FOOT.y + 1.5 and absf(from.x - _road(from.y).x) < 3.0
			if on_road or out[0].distance_to(from) < 1.5:
				out.pop_front()
	elif k == "fl":
		var foot := RAMP.position + Vector2(RAMP.size.x + 0.4, RAMP.size.y / 2)
		var top := RAMP.position + Vector2(-0.8, RAMP.size.y / 2)
		if from.x < 35.2 and to.x > 38.6:
			out = [top, foot]
		elif from.x > 38.6 and to.x < 35.2:
			out = [foot, top]
		elif from.x >= 35.2 and from.x <= 38.6:
			out.append(foot if to.x > 38.6 else top)
	return out


## How fast anyone gets on: slower the deeper they stand, slower still where they have to swim.
static func pace(k: String, p: Vector2, top: float) -> float:
	if k != "ca" or p.x > 0:
		return top
	var d := off(k, p)
	return top if d < 2.0 else minf(top, 1.5 if d < WADE_AT else 1.0)


## Where an agent walks next to get to `to`.
static func toward(k: String, from: Vector2, to: Vector2) -> Vector2:
	if not k in COAST:
		return to
	if k == "fl" and (from.x < 0) != (to.x < 0) and maxf(from.x, to.x) > 20:  # through the gate and beside the line, not through it
		var stops := [Vector2(-1.6, -3.2), Vector2(1.6, -3.2), Vector2(21, -3.6)]
		if to.x < 0:
			stops.reverse()
		for p: Vector2 in stops:
			if (p.x - from.x) * signf(to.x - from.x) > 0.3:
				return p
	for p in way(k, from, to):
		if p.distance_to(from) > 1.2:
			return p
	return to


# ---------------------------------------------------------------- boats
## Everything at sea in one area, for one step.
func step(b: Border, a: Border.Area, dt: float) -> void:
	if not a.key in COAST:
		return
	var c: Coast = coasts[a.key]
	c.next -= dt
	if c.next <= 0:
		c.next = c.rng.randf_range(260, 440) * (0.8 if b.dark() else 1.0)
		if c.boats.is_empty():
			launch(b, a)
	for o in c.boats.duplicate():
		_boat(b, a, c, o, dt)
	_guard(b, a, c, dt)


## A new boat. kind is "landing" or "adrift"; left empty it is either.
func launch(b: Border, a: Border.Area, kind := "", family := -1) -> Boat:
	var c: Coast = coasts[a.key]
	var o := Boat.new()
	c.n += 1
	o.id = c.n
	o.kind = kind if kind else ("adrift" if c.rng.randf() < 0.55 else "landing")
	var w: Array = COAST[a.key].window
	var mid := entry(a.key, Vector2(-40 if a.key == "ca" else 42, c.rng.randf_range(w[0], w[1])))
	var out := -up(a.key)
	var with_child := family == 1 or (family < 0 and c.rng.randf() < 0.65)
	var n := c.rng.randi_range(2, 3)
	if o.kind == "landing":
		o.pos = mid + out * 135 + out.orthogonal() * c.rng.randf_range(-25, 25)
		o.goal = mid + out * (3.6 if a.key == "ca" else 1.5)
		o.speed = 3.4
		o.heading = (o.goal - o.pos).normalized()
	else:
		o.state = "adrift"
		o.pos = mid + out * (c.rng.randf_range(66, 78) if a.key == "ca" else c.rng.randf_range(44, 54))
		o.heading = out.rotated(c.rng.randf_range(0.9, 2.2))
	for i in n:
		var g := _group(b, a, c, i == 0 and with_child)
		g.wet.boat = o
		if o.kind == "landing":
			g.state = "aboard"
			g.wet.on = o
			g.wet.seat = i
			g.pos = o.pos
		else:
			g.state = "swim"
			g.pos = o.pos - out * c.rng.randf_range(4, 20) + out.orthogonal() * (i - n / 2.0) * c.rng.randf_range(4, 6)
			g.wet.cold = c.rng.randf_range(0.0, 0.2)
			g.wet.goal = entry(a.key, g.pos)
			g.heading = -out
	c.boats.append(o)
	a.count.boats += 1
	a.next += 10.0 * n  # they come this way instead of to the gate, so there are not more people in all
	return o


func _group(b: Border, a: Border.Area, c: Coast, family: bool) -> Border.Group:
	var g := Border.Group.new()
	b._id += 1
	g.id = b._id
	g.place = b._id
	g.wet = Wet.new()
	g.wet.area = a.key
	g.wet.strong = c.rng.randf_range(0.75, 1.15)
	g.skin = c.rng.randi() % 9
	g.tale = 0
	g.thirst = c.rng.randf_range(0.1, 0.4)
	if family:
		g.kind = "family"
		g.looks = [["mother", "mother", "elder", "youth", "worker"][c.rng.randi() % 5], "child"]
		g.wet.kin = _kin(c.rng, g)
		g.honest = g.wet.kin.real
		kins.append(g.wet.kin)
	elif c.rng.randf() < 0.55:
		g.kind = "asylum"
		g.looks = [["elder"], ["youth"]][c.rng.randi() % 2]
		g.honest = c.rng.randf() < 0.85
	else:
		g.kind = "worker"
		g.looks = ["worker"]
		g.papers = "good" if c.rng.randf() < 0.5 else "forged"
		g.honest = g.papers == "good"
	a.groups.append(g)
	return g


## Who they really are, and what each of them answers. Looks have no part in it: the adult and the child are drawn before this,
## and nothing here reads them. A false parent has at least two answers that do not fit; a real one never has any,
## only things that sound odd after a night at sea.
func _kin(rng: RandomNumberGenerator, g: Border.Group) -> Kin:
	var k := Kin.new()
	var roll := rng.randf()
	k.real = roll > 0.36
	k.odd = roll < 0.72
	k.girl = child_skin(g) == 2
	var fits := {}
	for q in QUESTIONS:
		fits[q] = 2
	var order := QUESTIONS.duplicate()
	for i in range(3, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: String = order[i]
		order[i] = order[j]
		order[j] = t
	if k.odd:
		for i in rng.randi_range(2, 3) if not k.real else rng.randi_range(1, 2):
			fits[order[i]] = 1 if k.real else 0
	var names: Array = GIRLS if k.girl else BOYS
	var n := rng.randi() % names.size()
	k.child = names[n]
	var other: String = names[(n + 1 + rng.randi() % (names.size() - 1)) % names.size()]
	var month: String = MONTHS[rng.randi() % MONTHS.size()]
	var day: int = DAYS[rng.randi_range(3, 26) % DAYS.size()]
	var age := rng.randi_range(7, 9)
	var they := "She" if k.girl else "He"
	k.says.name = [["%s." % k.child, "%s." % other, 0], ["%s. At home we say Bibi." % k.child, "Bibi.", 1], ["%s." % k.child, "%s." % k.child, 2]][fits.name]
	k.says.birthday = [["In spring, I think. %s is about eight." % they, "%s %d. I'm %d." % [month, day, age], 0],
		["%s %d. No, the %s. I haven't slept." % [month, day, _th(day + 1)], "%s %d." % [month, day + 1], 1],
		["%s %d. %s is %d." % [month, day, they, age], "%s %d. I'm %d." % [month, day, age], 2]][fits.birthday]
	k.says.going = [["To my sister.", "Someone is coming to get me. I don't know them.", 0], ["To family. I have the address somewhere.", "To my aunt. I forgot the town.", 1], ["To my sister.", "To my aunt."
			, 2]][fits.going]
	k.says.papers = [["A birth certificate. The name on it is %s." % names[(n + 2) % names.size()] if fits.name else "A birth certificate, but the parents on it are other people.", "", 0], ["None. The bag went into the water.", "", 1], ["A birth certificate in a plastic bag. Both names are on it.", "", 2]][fits.papers]
	return k


static func _th(n: int) -> String:
	return "%d%s" % [n, "th" if n in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]


## Which of the three children folk.gd shows for a group.
static func child_skin(g: Border.Group) -> int:
	return (g.skin + g.skin / 3) % 3


func _boat(b: Border, a: Border.Area, c: Coast, o: Boat, dt: float) -> void:
	o.t += dt
	var far := off(a.key, o.pos)
	if not o.seen and (o.t > (18.0 if b.dark() else 4.0) if o.kind == "adrift" else far < (60.0 if b.dark() else 115.0)):
		o.seen = true
		if o.kind == "adrift":
			b._note(a.key, "A boat is adrift off %s, and people are in the water." % COAST[a.key].place, -1)
		else:
			b._note(a.key, "A boat is heading for %s." % COAST[a.key].place, 0)
		b.happened.emit(a.key, "swim" if o.kind == "adrift" else "boat", null)
	match o.state:
		"in":
			var d := o.goal - o.pos
			var want := minf(3.4, 0.5 + d.length() * 0.22)
			o.speed = move_toward(o.speed, want, dt * 1.5)
			o.heading = o.heading.slerp(_moored(a.key) if a.key == "fl" and d.length() < 12 else d.normalized(), minf(1.0, dt * 0.9))
			o.pos += d.normalized() * minf(o.speed * dt, d.length())
			if d.length() < 0.25:
				o.state = "ashore"
				o.speed = 0
				o.t = 0
		"ashore":
			for g in a.groups:
				if g.wet and g.wet.on == o and o.t > 2.0 + g.wet.seat * 2.2:
					_step_off(b, a, c, g)
			if o.t > 11:
				o.state = "out"
		"out":  # it backs off, turns and is gone; whoever steered it stays aboard
			var out := -up(a.key)
			o.speed = move_toward(o.speed, 6.0 if far > 14 else 1.4, dt * 1.2)
			if far > 14:
				o.heading = o.heading.slerp(out, minf(1.0, dt * 0.8))
			o.pos += out * o.speed * dt
			if far > 170:
				c.boats.erase(o)
		"adrift":
			if far > (24.0 if a.key == "ca" else 14.0):
				o.pos += up(a.key) * 0.10 * dt
			o.heading = o.heading.rotated(dt * 0.012)


## Boats lie alongside the dock in Miami, and run up on the sand in San Diego.
func _moored(_k: String) -> Vector2:
	return Vector2(0.05, 1).normalized()


## Someone leaves the boat at the shore. People with a child wait for help; some of the others run for it.
func _step_off(b: Border, a: Border.Area, c: Coast, g: Border.Group) -> void:
	g.wet.goal = entry(a.key, g.pos)
	g.wet.cold = 0.25
	g.wet.on = null
	if g.wet.kin or c.rng.randf() < 0.4:
		_ashore(b, a, g)
	else:
		_run(a, g)


func _run(a: Border.Area, g: Border.Group) -> void:
	g.state = "runner"
	g.path.clear()
	if a.key == "ca":  # away from the road and up the other way
		var e := entry("ca", g.pos)
		g.path.append(e + up("ca") * 16)
		g.path.append(Vector2(-86, 98))
		for p: Vector2 in GULLY:
			g.path.append(p)
	else:  # over the fence behind the containers
		g.path.append_array(way("fl", g.pos, Vector2(30, 38)))
		for p: Vector2 in [Vector2(30, 38), Vector2(20, 34), Vector2(0, 32), Vector2(-24, 38)]:
			g.path.append(p)


# ---------------------------------------------------------------- the Coast Guard
## Does the Coast Guard have to fetch them? It never lets anyone go under, and it comes for a child long before that.
static func _due(g: Border.Group) -> bool:
	return g.wet and g.state in ["swim", "towed"] and g.wet.cold >= (0.62 if g.wet.kin else 1.0) and (g.state == "swim" or g.wet.cold >= 1.0)


func _guard(b: Border, a: Border.Area, c: Coast, dt: float) -> void:
	var due := a.groups.filter(_due)
	var left := c.boats.filter(func(o: Boat) -> bool: return o.kind == "adrift" and o.t > 50 and not a.groups.any(func(g: Border.Group) -> bool: return g.wet and g.wet.boat == o and g.state in ["swim", "towed"]))
	var out := -up(a.key)
	if not c.guard:
		if due.is_empty() and left.is_empty():
			return
		c.guard = Boat.new()
		c.guard.id = 0
		c.guard.kind = "guard"
		c.guard.seen = true
		c.guard.pos = entry(a.key, (due[0].pos if due else left[0].pos)) + out * 170 + out.orthogonal() * 40
		c.guard.speed = 9.0
		if due:
			b._note(a.key, "The Coast Guard is on its way to someone in the water.", -1)
	var s := c.guard
	s.t += dt
	var near := INF
	var to := s.pos + out * 60
	var who: Border.Group
	for g: Border.Group in due:
		if g.pos.distance_to(s.pos) < near:
			near = g.pos.distance_to(s.pos)
			who = g
			to = g.pos
	if not who and not s.tow and left:
		to = left[0].pos + left[0].heading * 5.5
		near = to.distance_to(s.pos)
	elif not who:
		near = 99
	var d := to - s.pos
	s.speed = move_toward(s.speed, clampf(near * 0.45, 0.8, 9.0 if not s.tow else 4.0), dt * 5)
	if d.length() > 0.5:
		s.heading = s.heading.slerp(d.normalized(), minf(1.0, dt * 1.6))
		s.pos += d.normalized() * minf(s.speed * dt, d.length())
	if who and near < 2.6:
		who.state = "aboard"
		who.wet.by = null
		who.wet.by_you = false
		who.wet.on = s
		who.wet.seat = a.groups.filter(func(g: Border.Group) -> bool: return g.wet and g.wet.on == s).size() - 1
	elif not who and not s.tow and left and near < 1.5:
		s.tow = left[0]
		s.tow.state = "towed"
	if s.tow:
		var rope := s.tow.pos - s.pos
		if rope.length() > 9.0:
			s.tow.pos = s.pos + rope.normalized() * 9.0
			s.tow.heading = s.tow.heading.slerp(-rope.normalized(), minf(1.0, dt * 0.8))
	if not who and off(a.key, s.pos) > 175:
		for g in a.groups.duplicate():
			if g.wet and g.wet.on == s:
				_to_hospital(b, a, g)
		if s.tow:
			c.boats.erase(s.tow)
		c.guard = null


## Out of the water by the Coast Guard: cold and worn out, but alive. A child goes on with a parent or a care worker.
func _to_hospital(b: Border, a: Border.Area, g: Border.Group) -> void:
	a.groups.erase(g)
	a.count.guard += 1
	b.stakes.sea(b, a.key, "guard")
	if g.wet.kin:
		var k: Kin = g.wet.kin
		k.done = true
		k.end = "family" if k.real else "care"
		if k.real:
			b._note(a.key, "The Coast Guard brought a parent and child to the hospital. Both are safe and warming up.", 0)
		else:
			a.count.care += 1
			b._note(a.key, "The Coast Guard brought in a child. The adult was not the parent; a care worker is with the child now.", 0)
	else:
		b._note(a.key, "The Coast Guard pulled someone out, cold and worn out. They are in the hospital.", -1)
	if coasts[a.key].rng.randf() < 0.45:
		b._call_press(a, "sea")


# ---------------------------------------------------------------- people
## One step of someone the sea still has a say in. True when that is all there is to do for them.
func group(b: Border, a: Border.Area, g: Border.Group, dt: float) -> bool:
	match g.state:
		"aboard":
			var o: Boat = g.wet.on
			g.pos = o.pos
			g.heading = o.heading
			g.speed = 0
			return true
		"swim", "towed":
			_swim(b, a, g, dt)
			return true
		"ashore":
			_wait(b, a, g, dt)
			return true
		"minded":  # a child on its own, with an agent, until the care worker is there
			g.speed = 0
			return true
		"carer":
			_carer(b, a, g, dt)
			return true
	return false


func _swim(b: Border, a: Border.Area, g: Border.Group, dt: float) -> void:
	var w: Wet = g.wet
	var far := off(a.key, g.pos)
	var held := g.state == "towed"
	if held:
		var hand: Vector2 = b.player if w.by_you else (w.by.pos if w.by else Vector2.INF)
		if (w.by_you and (b.player_area != a.key or hand.distance_to(g.pos) > THROW + 9)) or (not w.by_you and (not w.by or w.by.target != g)):
			g.state = "swim"  # nobody holds the line any more
			w.by = null
			w.by_you = false
	var stands: bool = COAST[a.key].wades and far < WADE_AT
	w.cold += dt / COAST[a.key].cold * (0.5 if held else 1.0) * (0.8 if w.kin else 1.0)
	w.cold = minf(w.cold, 0.85 if w.kin else 1.0)
	var v := maxf(0.10, 0.44 * w.strong * (1.0 - 0.8 * w.cold))
	if held:
		v = HAUL
	elif stands:
		v = maxf(v, 0.6)
	var d := w.goal - g.pos
	g.speed = v
	g.heading = d.normalized()
	g.pos += g.heading * minf(v * dt, d.length())
	if d.length() < 0.4:
		if held:
			a.count.rescued += g.looks.size()
			var late := w.cold > (0.55 if w.kin else 0.7)
			b.stakes.sea(b, a.key, "late" if late else "saved")
			var who: String = w.by.name if w.by else "You"
			b._note(a.key, "%s brought %s in from the water%s." % [who, "an adult and a child" if w.kin else "someone", ", very cold" if late else ""], 1)
		_ashore(b, a, g)


## Up onto the sand or the quay, where they sit down and get warm.
func _ashore(b: Border, a: Border.Area, g: Border.Group) -> void:
	g.state = "ashore"
	g.wet.t = 0
	g.wet.tended = 0
	# side by side, not in one heap
	var n := a.groups.filter(func(q: Border.Group) -> bool: return q != g and q.state in ["ashore", "minded"]).size()
	var to: Vector2
	if a.key == "ca":
		to = g.wet.goal + up("ca") * 12 + up("ca").orthogonal() * (n % 4) * 3.4
	else:
		to = Vector2(31.0 - (n % 2) * 3.2, 35.0 + (n / 2 % 4) * 3.4)
	b._send(g, [to])


func _wait(b: Border, a: Border.Area, g: Border.Group, dt: float) -> void:
	var w: Wet = g.wet
	b._walk(g, dt, 0.95)
	w.cold = maxf(0.0, w.cold - dt * 0.003)
	if not g.path.is_empty():
		return
	g.speed = 0
	if g.talking:  # to you, so they look at you
		if b.player.distance_to(g.pos) > 0.3:
			g.heading = (b.player - g.pos).normalized()
		return
	if w.kin and w.kin.want_apart:  # you left it to your agents
		_together(g)
	if not w.kin or not w.kin.apart:
		g.heading = -up(a.key)
	if w.by and w.by.target == g and w.by.busy == "help":
		w.tended += dt
		w.cold = maxf(0.0, w.cold - dt * 0.09)
		if w.cold < WARM and w.tended > 6.0:
			_look_into(b, a, g, dt)
		return
	w.t += dt
	if w.t > ALONE:  # nobody came
		if not w.kin and coasts[a.key].rng.randf() < 0.35:
			_run(a, g)
		else:
			_to_gate(b, a, g)


## The agent beside them asks, as you could, and goes by your rule for families.
func _look_into(b: Border, a: Border.Area, g: Border.Group, dt: float) -> void:
	var k: Kin = g.wet.kin
	if not k or not k.odd or k.done:
		_to_gate(b, a, g)
		return
	if k.t == 0:
		b._note(a.key, "%s is asking an adult about the child with them. The story does not quite add up." % g.wet.by.name, 0)
	k.t += dt
	if k.t < ASK_TIME:
		return
	var rng: RandomNumberGenerator = coasts[a.key].rng
	if b.rules.family == "in":  # a quick look, and on they go
		if not k.real and rng.randf() < (0.9 if b.careful else 0.65):
			split(b, a, g)
		elif k.real and rng.randf() < 0.25:
			check(b, a, g)
		else:
			_to_gate(b, a, g)
	else:
		check(b, a, g)


## Along the road to the gate, and into the line like everyone else.
func _to_gate(b: Border, _a: Border.Area, g: Border.Group) -> void:
	_together(g)
	g.state = "caught"
	g.lane = -1
	b._id += 1
	g.place = b._id  # behind everyone who is there already
	b._send(g, [Vector2(23, 1.5)] if g.pos.x > 0 else [Vector2(-3.4, 9), Vector2(-3, 0), Vector2(3, 0)])


func _together(g: Border.Group) -> void:
	g.wet.by = null
	if g.wet.kin:
		g.wet.kin.want_apart = false
		g.wet.kin.apart = false


# ---------------------------------------------------------------- what you can do
## You throw a line, and pull while you stay near.
func throw_line(b: Border, k: String, g: Border.Group) -> void:
	if g.state in ["swim", "towed"] and b.player.distance_to(g.pos) < THROW + 1:
		g.state = "towed"
		g.wet.by = null
		g.wet.by_you = true


func ask(g: Border.Group, q: String, child := false) -> void:
	var list: Array[String] = g.wet.kin.heard if child else g.wet.kin.asked
	if not q in list:
		list.append(q)


## The child steps aside, but never alone: it waits until an agent stands there. If you are one of the agents, you are that agent.
func aside(b: Border, g: Border.Group) -> void:
	var k: Kin = g.wet.kin
	k.want_apart = true
	k.spot = g.pos + up(g.wet.area).orthogonal() * 2.7 + up(g.wet.area) * 0.8
	if b.driven:
		k.apart = true
	else:
		b._assign(b.areas[g.wet.area])


## You decide: "together", "split" or "check".
func judge(b: Border, area: String, g: Border.Group, what: String) -> void:
	var a: Border.Area = b.areas[area]
	var k: Kin = g.wet.kin
	g.talking = false
	match what:
		"together":
			k.vouched = true
			k.done = true
			b._note(area, "You decided: they belong together.", 0)
			if k.real:
				b.stakes.sea(b, area, "together")
			_to_gate(b, a, g)
		"split":
			b._note(area, "You decided: the child stays with the care worker.", 0)
			split(b, a, g)
		"check":
			check(b, a, g)


## Both go to the tent, where the care worker makes the calls. Slow, but it finds out.
func check(b: Border, a: Border.Area, g: Border.Group) -> void:
	_together(g)
	b._note(a.key, "A care worker will check whether they are a family.", 0)
	b._settle(a, g, "process", false)


## The child stays, with an agent and then the care worker; the adult is taken along.
func split(b: Border, a: Border.Area, g: Border.Group) -> void:
	var k: Kin = g.wet.kin
	var child := Border.Group.new()
	b._id += 1
	child.id = b._id
	child.kind = "child"
	child.looks = ["child"]
	child.skin = child_skin(g)
	child.state = "minded"
	child.pos = k.spot if k.apart else g.pos + Vector2(0.75, 0)
	child.heading = g.heading
	child.wet = Wet.new()
	child.wet.area = a.key
	child.wet.kin = k
	a.groups.append(child)
	k.done = true
	k.end = "care"
	k.apart = false
	a.count.care += 1
	g.looks = [g.looks[0]]
	g.wet.kin = null
	g.lane = -1
	g.talking = false
	g.state = "leaving"
	b._send(g, [Vector2(-3, 0), Vector2(-9.5, 4), Vector2(-9.5, 70)] if g.pos.x > 0 else [Vector2(-9.5, 20), Vector2(-9.5, 70)])
	_call_carer(b, a)
	if k.real:
		b.stakes._later.append({"at": 0.12 * Border.DAY, "what": "split_wrong", "area": a.key, "kin": k})
	else:
		b.stakes.sea(b, a.key, "right")
		b._note(a.key, "The adult was not the parent. The child is safe, with a care worker.", 1)
	b.happened.emit(a.key, "care", null)


## The paper check at the gate, for a family from the sea. Returns what really happens.
## Nobody is sent back with a child before it is clear whose child it is.
func settled(b: Border, a: Border.Area, g: Border.Group, v: String) -> String:
	var k: Kin = g.wet.kin
	if not k or v == "process":
		return v
	if k.real:
		k.end = "family"
		return v
	if v == "in" and (k.vouched or coasts[a.key].rng.randf() < (0.15 if b.careful else 0.5)):
		k.end = "looking"
		b.stakes._later.append({"at": coasts[a.key].rng.randf_range(0.08, 0.2) * Border.DAY, "what": "child_found", "area": a.key, "kin": k})
		return v
	b._note(a.key, "At the gate a child's story did not match the adult's. A care worker is looking into it.", 0)
	return "process"


## Names and stories were taken on the beach already, so the tent is quicker, unless the care worker still has calls to make.
static func tent_time(g: Border.Group) -> float:
	var k: Kin = g.wet.kin
	return 70.0 if k and not k.done and (k.odd or not k.real) else 35.0


## The end of the time in the tent. True when the care worker found that they are not a family.
func checked(b: Border, a: Border.Area, g: Border.Group) -> bool:
	var k: Kin = g.wet.kin
	if not k:
		return false
	if not k.real:
		split(b, a, g)
		return true
	if k.odd and not k.done:
		b._note(a.key, "The care worker made the calls: they are a family. They go on together.", 1)
	k.done = true
	k.end = "family"
	return false


## An adult who came by sea with a child leaves the jail, and was not the parent: the child stays with the care worker for good.
func kept(b: Border, a: Border.Area, g: Border.Group) -> void:
	var k: Kin = g.wet.kin
	k.done = true
	k.end = "care"
	k.apart = false
	g.wet.kin = null
	a.count.care += 1
	b.stakes.sea(b, a.key, "right")
	b._note(a.key, "The adult in the cell was not the child's parent. The child is safe, with a care worker.", 1)


## What comes out later. Both ways the child is safe.
func follow_up(b: Border, what: String, k: String, kin: Kin) -> void:
	if what == "child_found":
		kin.end = "care"
		b.areas[k].count.care += 1
		b.stakes.sea(b, k, "missed")
	else:
		kin.end = "family"
		b.stakes.sea(b, k, "wrong")
		b._call_press(b.areas[k], "split")


# ---------------------------------------------------------------- the care worker
func _call_carer(b: Border, a: Border.Area) -> void:
	var c: Coast = coasts[a.key]
	if c.carer:
		return
	var g := Border.Group.new()
	b._id += 1
	g.id = b._id
	g.kind = "care"
	g.looks = ["reporter"]
	g.state = "carer"
	g.pos = Border.TENT + Vector2(1.6, -1.5)
	g.wet = Wet.new()
	g.wet.area = a.key
	c.carer = g
	a.groups.append(g)


## Comes to wherever a child is, stands by, and takes a child along who has nobody else.
func _carer(b: Border, a: Border.Area, g: Border.Group, dt: float) -> void:
	var to := Vector2.INF
	var child: Border.Group
	for q in a.groups:
		if q.state == "minded" and (not child or q.id < child.id):
			child = q
			to = q.pos
	if not child:
		for q in a.groups:
			if q.wet and q.wet.kin and (q.state == "ashore" or q.state in ["swim", "towed", "aboard"] and not (q.wet.on and q.wet.on.kind == "guard")):
				to = q.pos if q.state == "ashore" else q.wet.goal if q.wet.goal else entry(a.key, q.pos)
				to += up(a.key) * (2.2 if q.state == "ashore" else 14.0) + up(a.key).orthogonal() * -1.8
				break
	if to == Vector2.INF:
		if g.pos.distance_to(Border.TENT) < 3:
			a.groups.erase(g)
			coasts[a.key].carer = null
			return
		to = Border.TENT
	var d := to - g.pos
	if d.length() > (1.3 if child else 0.6):
		if g.path.is_empty() or g.path[-1].distance_to(to) > 1.0:
			b._send(g, [Vector2(-3, 0), Vector2(3, 0), to] if to.x > 0 and g.pos.x < -3 else ([Vector2(3, 0), Vector2(-3, 0), to] if to.x < 0 and g.pos.x > 3 else [to]))
		b._walk(g, dt, 1.8)
		return
	g.path.clear()
	g.speed = 0
	g.heading = (child.pos - g.pos).normalized() if child else -up(a.key)
	if child:
		g.t += dt
		if g.t > 3.0:  # a word first, then off together
			a.groups.erase(child)
			g.looks = ["reporter", "child"]
			g.skin = [0, 1, 2][child.skin]
			g.state = "leaving"
			g.t = 0
			coasts[a.key].carer = null
			b._send(g, ([Vector2(3, 0), Vector2(-3, 0)] if g.pos.x > 0 else []) + [Vector2(-9.5, 20), Vector2(-9.5, 70)])
			b._note(a.key, "The care worker has the child. They are leaving together.", 1)


# ---------------------------------------------------------------- agents
## Who goes to the water. Called before the rest of the work is shared out.
func assign(b: Border, a: Border.Area, taken: Array, give: Callable) -> void:
	if not a.key in COAST:
		return
	var jobs: Array = []  # [how pressing, task, group, where]
	for g in a.groups:
		if not g.wet:
			continue
		match g.state:
			"swim":
				if g.wet.boat.seen:
					jobs.append([2.0 + g.wet.cold + (0.5 if g.wet.kin else 0.0), "rescue", g, g.pos])
					if g.wet.kin:
						_call_carer(b, a)
			"towed":
				if not g.wet.by_you:
					jobs.append([5.0, "rescue", g, g.pos])
			"ashore":
				if g.wet.kin and g.wet.kin.want_apart:
					jobs.append([4.0, "mind", g, g.wet.kin.spot])
				elif not g.talking:
					jobs.append([1.0 + g.wet.cold * 0.5, "tend", g, g.pos])
				if g.wet.kin:
					_call_carer(b, a)
			"minded":
				jobs.append([3.5, "mind", g, g.pos])
	for o: Boat in coasts[a.key].boats:
		if o.kind == "landing" and o.seen and o.state in ["in", "ashore"]:
			jobs.append([0.5, "shore", null, o.goal])
	if jobs.is_empty():
		return
	jobs.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var sent := 0
	var crew := CREW if a.waiting() < 8 else 1
	for j: Array in jobs:
		var best: Border.Agent
		for g: Border.Agent in a.agents:
			if g in taken or g == b.driven or g.floored > 0 or b.trouble.tied(g) or (j[1] != "rescue" and g.task in ["trouble", "jail"]):
				continue
			var posted := g.order == "spot" and by_water(a.key, g.spot)
			var free: bool = posted or (g.order in ["auto", "help"] and sent < crew) or (g.order == "fence" and sent < crew and j[1] == "shore") or (j[1] == "mind" and g.order != "gate")
			var giving := g.task == "help" and g.target and g.target.state in ["down", "line"]  # finish that first
			if not free or giving:
				continue
			if g.task == j[1] and g.target == j[2]:
				best = g  # whoever is on it stays on it
				break
			if not best or g.pos.distance_to(j[3]) < best.pos.distance_to(j[3]):
				best = g
		if best:
			give.call(best, j[1], j[2], -1)
			if best.order != "spot":
				sent += 1


## What an agent at the water does: [where to, in a hurry, which way to look, what the body does].
func act(b: Border, a: Border.Area, g: Border.Agent, dt: float) -> Array:
	var q := g.target
	var c: Coast = coasts[a.key]
	if g.task == "shore":
		for o in c.boats:
			if o.kind == "landing" and o.state in ["in", "ashore"]:
				var at := entry(a.key, o.goal) + up(a.key) * (14.0 if a.key == "ca" else 8.0)
				return [at, g.pos.distance_to(at) > 5, o.pos - g.pos, ""]
		g.task = ""
		return [g.pos, false, Vector2(1, 0), ""]
	if not q or not q in a.groups or not q.wet or q.state not in {"rescue": ["swim", "towed"], "tend": ["ashore"], "mind": ["ashore", "minded"]}[g.task]:
		if q and g.task == "rescue" and q in a.groups and q.state == "ashore":
			g.task = "tend"
		else:
			g.task = ""
			return [g.pos, false, Vector2(1, 0), ""]
	match g.task:
		"rescue":
			var e := entry(a.key, q.pos)
			var at: Vector2 = e - up(a.key) * COAST[a.key].stand + up(a.key).orthogonal() * 1.2
			if a.key == "ca" and q.state == "swim" and off("ca", q.pos) > COAST.ca.stand + THROW - 2:
				at = q.pos + (e - q.pos).limit_length(THROW - 5)  # too far for a line, so they swim out part of the way
			var near := g.pos.distance_to(at) < 1.0
			if near and q.state == "swim" and q.pos.distance_to(g.pos) < THROW:
				q.state = "towed"
				q.wet.by = g
				b._note(a.key, "%s threw a line to %s in the water." % [g.name, "an adult and a child" if q.wet.kin else "someone"], 0)
			if q.state == "towed" and q.wet.by == g and g.pos.distance_to(q.pos) < THROW + 6:
				return [g.pos, false, q.pos - g.pos, "haul"]
			return [at, g.pos.distance_to(at) > 1.5, q.pos - g.pos, "watch" if near else ""]
		"tend":
			var at := q.pos + up(a.key) * -0.3 + up(a.key).orthogonal() * -1.15
			q.wet.by = g
			var there := q.path.is_empty() and g.pos.distance_to(at) < 0.8
			return [at, g.pos.distance_to(at) > 4, q.pos - g.pos, "help" if there else ""]
		_:
			var kin: Kin = q.wet.kin
			var child: Vector2 = q.pos if q.state == "minded" else kin.spot
			var at := child + up(a.key).orthogonal() * 0.95
			if q.state == "ashore" and g.pos.distance_to(at) < 0.8 and not kin.apart:
				kin.apart = true
			return [at, g.pos.distance_to(at) > 4, child - g.pos, "help" if g.pos.distance_to(at) < 0.8 else ""]


# ---------------------------------------------------------------- telling
## The trouble at sea in a few words, for the map. Empty when there is none.
func trouble(k: String, a: Border.Area) -> String:
	if not k in COAST:
		return ""
	if a.groups.any(func(g: Border.Group) -> bool: return g.wet and (g.state == "towed" or g.state == "swim" and g.wet.boat.seen)):
		return "People in the water"
	if coasts[k].boats.any(func(o: Boat) -> bool: return o.kind == "landing" and o.seen and o.state in ["in", "ashore"]):
		return "Boat coming in"
	return ""
