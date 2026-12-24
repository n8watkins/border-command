class_name Night
extends RefCounted
## The night game, rules only: a drone with night vision over the hills, warm shapes, and Biscuit, Bell and the medics on the ground.
## Nothing here draws or knows the rest of the game; night_scene.gd shows it. It takes a plain dictionary and gives one back:
##   in   seed, fog 0 to 1, wind 0 to 1, rest 0 to 1 (a tired Eddie reads the picture slower), fear 0 to 1 (how far word of a chase got around)
##   out  result(), see there
## What somebody is shows in what they do and carry. Where on the map they start is drawn before anybody knows what they are.
## Biscuit finds people, sits down and waits. There is no order that makes him do anything else.

const SIZE := Vector2(900, 560)  # meters, north is up
const LONG := 420.0  # seconds of play from nine in the evening to five in the morning
const TRUCK := Vector2(455, 300)
const LOW := 35.0  # how low and how high the drone goes
const HIGH := 120.0
const WIDE := 1.15  # half of what you see, sideways and up, for each meter of height
const TALL := 0.647
const SEEN := 0.2  # from here something is a shape, from FAR on you see how it moves, from NEAR on what it carries
const FAR := 0.25
const NEAR := 0.6
const FLY := 27.0
const CLIMB := 38.0
const FULL := 95.0  # seconds a battery lasts in calm air
const PACKS := 5
const SWAP := 5.0  # seconds to change a battery at the truck
const SPARE := 30.0  # and to unpack the other drone after losing one
const HOME := 16.0
const SCENT := 170.0  # seconds a trail is good for in calm air
const SHOUT := 45.0  # meters somebody on foot can search around them

const KINDS := ["family", "hiker", "smuggler", "camper", "worker", "deer", "cow"]
const NAMES := {"family": "A lost family", "hiker": "A hiker in trouble", "smuggler": "A smuggler", "camper": "A teenager with a tent",
	"worker": "Somebody at work", "deer": "Deer", "cow": "A cow"}
const SEND := ["help", "dog", "agent", "nobody"]
const WHO := {"help": "The medics", "dog": "Ortiz and Biscuit", "agent": "Bell", "nobody": "Nobody"}
const PACE := {"help": 8.0, "dog": 7.0, "agent": 7.0}

## What you can notice: the words, how close you must be, and everything it could be. "many" needs more than one shape.
const CLUES := {
	"wander": ["First one way, then back again", "move", ["family", "hiker", "deer", "cow"]],
	"straight": ["Straight ahead, and not slowly", "move", ["family", "smuggler", "worker"]],
	"still": ["Has not moved since you found it", "move", ["hiker", "smuggler", "camper", "worker", "cow"]],
	"apart": ["Evenly spaced, like beads on a string", "far", ["smuggler", "worker", "deer"], "many"],
	"close": ["Close together, almost one shape", "far", ["family", "smuggler", "deer"], "many"],
	"low": ["Low to the ground", "far", ["hiker", "camper", "deer", "cow"]],
	"upright": ["Upright, on two legs", "far", ["family", "hiker", "smuggler", "worker"]],
	"jug": ["A water jug, held upside down. Nothing comes out", "near", ["family", "hiker"]],
	"carried": ["Somebody small is being carried", "near", ["family"]],
	"pack": ["A pack that is much too heavy", "near", ["hiker", "smuggler", "worker"]],
	"bundles": ["Square bundles, all wrapped the same", "near", ["smuggler"]],
	"radio": ["Talks into a radio and keeps it short", "near", ["smuggler", "worker"]],
	"phone": ["A phone, with a hand over the light", "near", ["family", "smuggler", "camper"]],
	"leg": ["Holds one leg and does not stand on it", "near", ["hiker"]],
	"tent": ["A small tent, warmer than the night", "near", ["camper"]],
	"stick": ["Something on a stick, over something hot", "near", ["camper", "worker"]],
	"wrench": ["A pipe, a wrench and a lot of arm waving", "near", ["worker"]],
	"grazing": ["Head down, head up, head down again", "near", ["deer", "cow"]],
	"ears": ["Two ears that turn like dishes", "near", ["deer"]],
	"tail": ["A tail, at war with a fly", "near", ["cow"]],
	"wave": ["Hears you, and waves with both arms", "react", ["family", "hiker"]],
	"lamp": ["Hears you, and blinks a light at you", "react", ["family", "hiker", "worker"]],
	"flat": ["Hears you, and goes flat under the brush", "react", ["family", "smuggler", "camper"]],
	"dark": ["Hears you, and every light goes out", "react", ["smuggler", "camper"]],
	"finger": ["Looks up and shows you one finger", "react", ["camper", "worker"]],
	"leap": ["Gone in three long jumps", "react", ["deer"]],
	"chew": ["Looks up. Goes on chewing", "react", ["deer", "cow"]],
}

## How many there are, whether they need somebody, and what can be defended.
const ROWS := {
	"family": {"n": [2, 4], "need": true, "fair": ["help", "agent"], "why": "Somebody may be waiting for them just over the hill"},
	"hiker": {"n": [1, 1], "need": true, "fair": ["help", "agent"], "why": "He says that he is fine"},
	"smuggler": {"n": [1, 3], "need": false, "fair": ["agent", "dog"], "why": "You cannot tell, and somebody else may need the others more"},
	"camper": {"n": [1, 1], "need": false, "fair": ["nobody", "agent"], "why": "A tent is not a crime"},
	"worker": {"n": [1, 2], "need": false, "fair": ["nobody", "agent"], "why": "Everybody has a job to do, some of them at night"},
	"deer": {"n": [2, 4], "need": false, "fair": ["nobody", "agent"], "why": "It is a deer"},
	"cow": {"n": [1, 1], "need": false, "fair": ["nobody", "agent"], "why": "It is a cow"},
}

## What happens when they get there: how it ends, how it is remembered, what you hear, and what comes back later.
const OUT := {
	"family": {
		"help": ["safe", "kind", "Blankets, water and a ride. The smallest one slept the whole way.", "They asked for your name, to tell it at home."],
		"agent": ["safe", "fine", "Bell walked down with them. She carried two of the bags and denies it.", ""],
		"dog": ["safe", "fear", "They ran from him. Biscuit caught up, sat down and waited until everybody was calm.", "They only needed water. The children tell everybody about the dog."],
		"dog_hurry": ["safe", "kind", "Biscuit found them just in time, sat down and waited. There was a small hand on his head when I came.", "One of the children has drawn Biscuit. He is bigger than the truck."],
		"nobody": ["dawn", "late", "The day shift found them, cold and very thirsty. They had seen the drone.", "They ask why it flew away again."],
		"late": ["late", "late", "We have them. They cannot walk any more. The ambulance is on the road.", "It was close, and everybody at the station knows how close."],
		"missed": ["missed", "missed", "Found after sunrise. All of them are in the hospital.", "Nobody found them in time. You will meet them again."],
	},
	"hiker": {
		"help": ["safe", "kind", "He says he is fine. He said it four times, on the stretcher.", "A card comes to the station. It says that he was fine."],
		"agent": ["safe", "fine", "Bell gave him her water and her shoulder. He gave her the history of his knee.", ""],
		"dog": ["safe", "fear", "He tried to climb a bush with one good leg. Biscuit sat down and waited for him to finish.", "He only needed water, and he gives interviews about the dog."],
		"dog_hurry": ["safe", "kind", "Biscuit found him, lay down next to him and kept him warm until I got there.", "He wants to know what Biscuit likes to eat."],
		"nobody": ["dawn", "late", "The day shift found him. He had stopped saying that he was fine.", "His sister called at ten. Somebody wrote down when."],
		"late": ["late", "late", "We have him. He does not know what day it is. The ambulance is on the road.", "It was close, and everybody at the station knows how close."],
		"missed": ["missed", "missed", "Found after sunrise. He is in the hospital.", "Nobody found him in time. You will meet him again."],
	},
	"smuggler": {
		"help": ["got_by", "angry", "We asked who was hurt, and now it is me. There was a cactus. The first aid bag is gone as well.", "The medics want to know who sent them there."],
		"agent": ["stopped", "fine", "Bell asked them to sit down, and they sat down. People do that with Bell.", ""],
		"dog": ["stopped", "fine", "Under a bush, bundles and all. Biscuit sat down in front of it and waited. I had to run.", ""],
		"nobody": ["got_by", "none", "Whoever that was is over the hill by now.", "Somebody finds wrapping and tape by the road, and asks who was on that night."],
	},
	"camper": {
		"help": ["fine", "waste", "Nobody is hurt. They had to eat a marshmallow to be sure.", "The medics send you a bill for one marshmallow."],
		"agent": ["fine", "fine", "Bell told him to call his mother. He would rather have been arrested.", ""],
		"dog": ["fine", "fear", "He is up a tree. Biscuit sat down under it and waited. It is a small tree.", "He only wanted to sleep outside. His mother has the number of the station."],
		"nobody": ["fine", "none", "A tent, a boy and a bag of marshmallows. All still there in the morning, except the marshmallows.", ""],
	},
	"worker": {
		"help": ["fine", "waste", "Nobody is hurt. There is a pipe that is not feeling well.", ""],
		"agent": ["fine", "fine", "The water company. There is a permit, a thermos and an opinion of the pipe.", ""],
		"dog": ["fine", "fear", "The wrench went one way and the hands went up. Biscuit sat down and waited. The pipe did not.", "The water company writes a letter. It has your drone in it."],
		"nobody": ["fine", "none", "Somebody fixed the water pipe. Nobody noticed, which is the idea.", ""],
	},
	"deer": {
		"help": ["fine", "waste", "It is a deer. It feels great.", "The medics have hung a drawing of a deer in your locker."],
		"agent": ["fine", "waste", "Bell has written \"deer\" in the book, with the time, twice underlined.", ""],
		"dog": ["fine", "waste", "Biscuit looked at the deer. Then he looked at me. I have never been so ashamed.", ""],
		"nobody": ["fine", "none", "Deer. They had a nice night.", ""],
	},
	"cow": {
		"help": ["fine", "waste", "It is a cow. They took its pulse anyway.", "The medics moo when you come in."],
		"agent": ["fine", "fine", "Bell walked it home and closed the gate. The sensor is quiet, for the first time since March.", ""],
		"dog": ["fine", "waste", "Biscuit and the cow have met before. They ignored each other.", ""],
		"nobody": ["fine", "none", "A cow. It set off the sensor eleven times and regrets nothing.", ""],
	},
}
const PHONE := {
	"family": "Somebody called. The line broke up, there were children, and then nothing.",
	"hiker": "A woman on the phone. Her brother went up to see the sunset. That was a while ago.",
	"camper": "A mother on the phone. Her son sleeps at a friend's house. The friend is asleep, alone.",
	"worker": "The water company says the pressure is down. Somebody may be up there. Or not.",
}


class Party:
	var id := 0
	var kind := ""
	var n := 1
	var small := 0  # children among them
	var pos := Vector2.ZERO
	var from := 0.0  # when they turn up
	var moves := ""  # wander, straight, still
	var way := Vector2.ZERO
	var rests := 0.0
	var need := 0.0  # at 1 it is too late to be in time
	var worse := 0.0
	var clues: Array[String] = []  # everything there is to see, and how much of it you have
	var shown: Array[String] = []
	var far := 0.0
	var near := 0.0
	var heard := 0.0
	var reacted := false
	var hides := 0.0
	var runs := 0.0
	var fled := 0
	var trail: Array[Vector3] = []  # x, y and when
	var number := 0  # what you call them, once you have seen them
	var seen := Vector2.ZERO
	var seen_at := -1.0
	var guess := ""
	var sent := ""
	var state := "later"  # later, out, met, done
	var end: Array = []  # a row of OUT, once it is over
	var by := ""
	var at := 0.0

	func people() -> bool:
		return kind not in ["deer", "cow"]


class Unit:
	var key := ""
	var pos := TRUCK
	var state := "ready"  # ready, going, searching, with
	var party: Party
	var aim := TRUCK
	var spot := false  # sent to a place, not to a shape
	var step := -1  # where on a trail the dog is
	var t := 0.0


var said: Array[Dictionary] = []  # when, who, say: everything on the radio
var calls: Array[Dictionary] = []  # when, pos, say, id: something that may be somebody
var deeds: Array[Dictionary] = []  # what, to, seen_by: for the record
var parties: Array[Party] = []
var units := {}
var brush: Array[Vector3] = []  # x, y, radius
var paths: Array[PackedVector2Array] = []
var banks: Array[Vector3] = []  # fog: x, y, radius
var t := 0.0
var over := false
var pos := TRUCK  # the drone
var vel := Vector2.ZERO
var alt := 80.0
var charge := 1.0
var packs := PACKS - 1  # full ones left in the truck
var down := 0.0  # seconds until it flies again
var lost := 0
var fog := 0.0
var wind := 0.0
var rest := 1.0
var fear := 0.0
var blow := Vector2.RIGHT  # where the wind goes
var seed_ := 0
var _dice := RandomNumberGenerator.new()
var _seen := 0
var _warned := false
var _calm := 0.0


func _init(deal := {}) -> void:
	seed_ = int(deal.get("seed", 0))
	if seed_ == 0:
		seed_ = randi() | 1
	_dice.seed = hash([seed_, "night"])
	fog = clampf(deal.get("fog", _dice.randf_range(0.1, 0.8)), 0.0, 1.0)
	wind = clampf(deal.get("wind", _dice.randf_range(0.05, 0.8)), 0.0, 1.0)
	rest = clampf(deal.get("rest", 1.0), 0.0, 1.0)
	fear = clampf(deal.get("fear", 0.0), 0.0, 1.0)
	blow = Vector2.from_angle(_dice.randf() * TAU)
	for k: String in PACE:
		var u := Unit.new()
		u.key = k
		u.pos = TRUCK + Vector2(-9 if k == "dog" else 9 if k == "agent" else 0, 14 if k == "help" else 8)
		units[k] = u
	_land()
	_people()


func _land() -> void:
	for i in 34:
		brush.append(Vector3(_dice.randf() * SIZE.x, _dice.randf() * SIZE.y, _dice.randf_range(16, 46)))
	for i in 5:  # paths from one side to the other
		var a := Vector2(0, _dice.randf() * SIZE.y) if i < 3 else Vector2(_dice.randf() * SIZE.x, 0)
		var b := Vector2(SIZE.x, _dice.randf() * SIZE.y) if i < 3 else Vector2(_dice.randf() * SIZE.x, SIZE.y)
		var line := PackedVector2Array()
		var off := 0.0
		for k in 25:
			off = off * 0.8 + _dice.randf_range(-13, 13)
			line.append(a.lerp(b, k / 24.0) + (b - a).orthogonal().normalized() * off)
		paths.append(line)
	for i in 6:
		banks.append(Vector3(_dice.randf() * SIZE.x, _dice.randf() * SIZE.y, _dice.randf_range(110, 210)))


func _people() -> void:
	# the first three always need three different answers, the rest is chance
	var kinds: Array[String] = [["family", "hiker"][_dice.randi() % 2], ["cow", "deer", "camper"][_dice.randi() % 3], "smuggler"]
	for i in _dice.randi_range(4, 6):
		kinds.append(KINDS[_weighted([3, 3, 2.5, 1.5, 2, 1.5, 1])])
	var first := kinds.slice(0, 3)
	for i in range(2, 0, -1):
		var k := _dice.randi_range(0, i)
		var was: String = first[i]
		first[i] = first[k]
		first[k] = was
	kinds.assign(first + kinds.slice(3))
	var spots: Array[Vector2] = []
	for i in kinds.size():  # drawn for everybody alike
		var p := Vector2.ZERO
		for tries in 30:
			p = Vector2(_dice.randf_range(50, SIZE.x - 50), _dice.randf_range(45, SIZE.y - 45))
			if p.distance_to(TRUCK) > 110 and spots.all(func(q: Vector2) -> bool: return q.distance_to(p) > 90):
				break
		spots.append(p)
	for i in kinds.size():
		var g := Party.new()
		g.id = i + 1
		g.kind = kinds[i]
		g.pos = spots[i]
		g.way = g.pos
		g.from = 3.0 if i == 0 else (LONG - 150.0) * i / kinds.size() + _dice.randf_range(-10, 12)
		var row: Dictionary = ROWS[g.kind]
		g.n = _dice.randi_range(row.n[0], row.n[1])
		if g.kind == "family":
			g.small = clampi(g.n - _dice.randi_range(1, 2), 1, 2)
		if row.need:
			g.need = _dice.randf_range(0.1, 0.35)
			g.worse = (1.0 - g.need) / _dice.randf_range(150, 290) * (1.0 + 0.25 * wind)
		_notice(g)
		if g.moves == "straight":
			g.way = _edge(g.pos)
		parties.append(g)


func _weighted(w: Array) -> int:
	var x: float = _dice.randf() * w.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	for i in w.size():
		x -= w[i]
		if x < 0:
			return i
	return w.size() - 1


## Somewhere at the rim that is a good walk away. Any side: which way somebody goes says nothing.
func _edge(p: Vector2) -> Vector2:
	var to := p
	for i in 40:
		to = [Vector2(_dice.randf() * SIZE.x, 4), Vector2(_dice.randf() * SIZE.x, SIZE.y - 4), Vector2(4, _dice.randf() * SIZE.y), Vector2(SIZE.x - 4, _dice.randf() * SIZE.y)][_dice.randi() % 4]
		if to.distance_to(p) > 260 and to.distance_to(p) < 620:
			break
	return to


## Deals out what there is to see. All of it together fits one kind only, and the first look never does.
func _notice(g: Party) -> void:
	for tries in 60:
		g.clues.clear()
		for how: Array in [["move", 1], ["far", 1], ["near", 2], ["react", 1]]:
			var can := CLUES.keys().filter(func(k: String) -> bool:
				var c: Array = CLUES[k]
				return c[1] == how[0] and g.kind in c[2] and (c.size() < 4 or g.n > 1))
			if how[0] == "react" and g.kind in ["family", "hiker"]:
				# whoever heard about the dog hides from the drone as well
				can = ["flat"] if g.kind == "family" and _dice.randf() < fear else ["wave", "lamp"]
			for i in how[1]:
				var k: String = can[_dice.randi() % can.size()]
				can.erase(k)
				g.clues.append(k)
		if fits(g.clues) == [g.kind] and fits(g.clues.slice(0, 2)).size() > 1:
			break
		if tries == 59:
			g.clues[2] = CLUES.keys().filter(func(k: String) -> bool: return CLUES[k][2] == [g.kind] and CLUES[k][1] == "near")[0]
	g.moves = g.clues[0]


## Everything it could be, going by these clues.
static func fits(clues: Array) -> Array:
	return KINDS.filter(func(k: String) -> bool: return clues.all(func(c: String) -> bool: return k in CLUES[c][2]))


# ---------------------------------------------------------------- what you see
func height() -> float:
	return clampf((alt - LOW) / (HIGH - LOW), 0.0, 1.0)


## How thick the fog is at a place, 0 to 1.
func fog_at(p: Vector2) -> float:
	var f := 0.0
	for b in banks:
		f = maxf(f, 1.0 - smoothstep(b.z * 0.35, b.z, p.distance_to(Vector2(b.x, b.y))))
	return fog * (0.15 + 0.85 * f)


func in_brush(p: Vector2) -> bool:
	return brush.any(func(b: Vector3) -> bool: return p.distance_squared_to(Vector2(b.x, b.y)) < b.z * b.z * 0.8)


func flying() -> bool:
	return down <= 0.0


## How well the drone sees a party, 0 to 1. Lower is better, brush and fog are worse, and off the picture is nothing.
func sight(g: Party) -> float:
	var d := (g.pos - pos).abs()
	if not flying() or g.state not in ["out", "met"] or d.x > alt * WIDE or d.y > alt * TALL:
		return 0.0
	var s := lerpf(1.0, 0.45, height()) * (1.0 - fog_at(g.pos) * lerpf(0.4, 0.9, height()))
	if in_brush(g.pos):
		s *= 0.72
	return s * (0.45 if g.hides > 0 else 1.0)


## The shape in the middle of the picture, or null.
func focus() -> Party:
	var best: Party = null
	var near := maxf(16.0, alt * 0.32)
	for g in parties:
		var d := g.pos.distance_to(pos)
		if g.state == "out" and d < near and sight(g) >= SEEN:
			best = g
			near = d
	return best


func by_number(n: int) -> Party:
	for g in parties:
		if g.number == n and n > 0:
			return g
	return null


# ---------------------------------------------------------------- what you do
func judge(g: Party, kind: String) -> void:
	if kind in KINDS and g.state == "out":
		g.guess = kind


## Why this one cannot go there now, or "" when they can.
func why_not(who: String, g: Party) -> String:
	if over:
		return "It is morning"
	if who not in SEND:
		return "No such order"
	if g and (g.number == 0 or g.state != "out"):
		return "Nothing to decide there"
	if who == "nobody":
		return ""
	return "With somebody" if units[who].state == "with" else ""


## Sends somebody to a shape: to where you saw it last, and after it while you keep it in the picture.
func send(who: String, g: Party) -> bool:
	if g == null or why_not(who, g):
		return false
	for u: Unit in units.values():  # whoever was on the way there is free again
		if u.party == g and u.state != "with" and u.key != who:
			_free(u)
	g.sent = who
	if who != "nobody":
		_go(who, g, g.seen)
	return true


## Sends somebody to look around a place where you see nothing.
func search(who: String, p: Vector2) -> bool:
	if who == "nobody" or why_not(who, null):
		return false
	_go(who, null, p.clamp(Vector2.ZERO, SIZE))
	return true


func _go(who: String, g: Party, p: Vector2) -> void:
	var u: Unit = units[who]
	if u.party and u.party != g and u.party.sent == who:
		u.party.sent = ""
	u.party = g
	u.aim = p
	u.spot = g == null
	u.step = -1
	u.t = 0.0
	u.state = "going"
	radio("Ortiz" if who == "dog" else "Bell" if who == "agent" else "Medics",
		{"dog": "Copy. Biscuit is already there, in his head.", "agent": "Copy. For the record, it is %s." % clock(), "help": "On our way."}[who])


func _free(u: Unit) -> void:
	if u.party and u.party.sent == u.key and u.party.state == "out":
		u.party.sent = ""
	u.party = null
	u.state = "ready"
	u.step = -1


func radio(who: String, say: String) -> void:
	said.append({"when": t, "who": who, "say": say})


## The time on the clock in the truck.
func clock(at := -1.0) -> String:
	var m := int((t if at < 0 else at) / LONG * 480.0) + 21 * 60
	return "%02d:%02d" % [m / 60 % 24, m % 60]


# ---------------------------------------------------------------- time
## One step. Move is where the sticks point, climb is up or down, both -1 to 1.
func step(dt: float, move := Vector2.ZERO, climb := 0.0) -> void:
	if over:
		return
	t += dt
	for i in banks.size():
		var b := banks[i]
		b.x = fposmod(b.x + blow.x * (1.5 + 6.0 * wind) * dt + 210, SIZE.x + 420) - 210
		b.y = fposmod(b.y + blow.y * (1.5 + 6.0 * wind) * dt + 210, SIZE.y + 420) - 210
		banks[i] = b
	_fly(dt, move, climb)
	for g in parties:
		if g.state == "later" and t >= g.from:
			g.state = "out"
			_call(g)
		if g.state == "out":
			_live(g, dt)
			_watch(g, dt)
	for u: Unit in units.values():
		_walk(u, dt)
	var quiet := parties.all(func(g: Party) -> bool: return g.state == "done" or g.state == "out" and g.sent == "nobody")
	_calm = _calm + dt if quiet and units.values().all(func(u: Unit) -> bool: return u.state == "ready") else 0.0
	if t >= LONG or _calm > 8.0:  # a moment to change your mind
		_morning()


func _fly(dt: float, move: Vector2, climb: float) -> void:
	if down > 0.0:
		down -= dt
		if down <= 0.0 and charge > 0.0:
			radio("Eddie", "Drone is up again.")
		return
	alt = clampf(alt + clampf(climb, -1, 1) * CLIMB * dt, LOW, HIGH)
	vel = vel.lerp(move.limit_length() * FLY, 1.0 - exp(-4.0 * dt))
	var gust := maxf(0.0, sin(t * 0.7) * sin(t * 0.23 + 1.0))
	pos = (pos + (vel + blow * wind * 7.0 * gust) * dt).clamp(Vector2.ZERO, SIZE)
	charge -= dt / FULL * (0.85 + 0.15 * vel.length() / FLY + 0.4 * wind)
	if charge < 0.25 and not _warned:
		_warned = true
		radio("Drone", "Battery low. Return to the truck.")
	if charge <= 0.0:
		charge = 0.0
		lost += 1
		_deed("lost_drone", "", ["vega"])
		if packs > 0:
			packs -= 1
			charge = 1.0
			radio("Eddie", "It landed by itself. In a cactus. I am unpacking the other one.")
			down = SPARE
		else:
			radio("Eddie", "That was the last battery. From here on I am a man with a radio.")
			down = INF
		_warned = false
		pos = TRUCK
		vel = Vector2.ZERO


## At the truck: puts a full battery in. False when there is none, or no need.
func swap() -> bool:
	if not flying() or packs <= 0 or pos.distance_to(TRUCK) > HOME or charge > 0.9:
		return false
	packs -= 1
	charge = 1.0
	down = SWAP
	_warned = false
	vel = Vector2.ZERO
	return true


func _call(g: Party) -> void:
	var x := _dice.randf()
	var p := g.pos + Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(5, 38)
	if x < 0.25 and g.kind in PHONE:
		calls.append({"when": t, "pos": p, "say": PHONE[g.kind], "id": g.id})
		radio("Station", PHONE[g.kind])
	elif x < 0.88 or g.id == 1:
		var say := "Sensor %d went off." % (_dice.randi() % 9 + 1)
		calls.append({"when": t, "pos": p, "say": say, "id": g.id})
		radio("Station", say + (" It does that." if _dice.randf() < 0.3 else ""))


## They walk, tire and get colder, whether you look or not.
func _live(g: Party, dt: float) -> void:
	if g.worse > 0.0:
		var before := g.need
		g.need += g.worse * dt
		if before < 1.0 and g.need >= 1.0 and g.number > 0:
			radio("Eddie", "Number %d has stopped moving." % g.number)
	g.hides = maxf(0.0, g.hides - dt)
	g.runs = maxf(0.0, g.runs - dt)
	if g.trail.is_empty() or t - g.trail[-1].z > 2.0:
		g.trail.append(Vector3(g.pos.x, g.pos.y, t))
	if g.kind == "cow" and g.sent == "":
		if int(t / 47.0) != int((t - dt) / 47.0):  # the sensor again
			var again := calls.filter(func(c: Dictionary) -> bool: return c.id == g.id)
			if again.size() > 0 and again.size() < 11:
				calls.append({"when": t, "pos": again[0].pos, "say": again[0].say, "id": g.id})
				radio("Station", again[0].say.replace(" went off.", ". Again."))
	# animals keep clear of people, and whoever does not want to be found lies down
	for u: Unit in units.values():
		var d: float = u.pos.distance_to(g.pos)
		if u.state != "ready" and d < 34 and g.kind == "deer" and g.runs <= 0.0 and g.fled < 2:  # after that they are tired
			g.fled += 1
			g.way = (g.pos + (g.pos - u.pos).normalized() * 90).clamp(Vector2(15, 15), SIZE - Vector2(15, 15))
			g.runs = 9.0
			g.rests = 0.0
		elif u.state != "ready" and d < 55 and g.kind == "smuggler" and g.hides <= 0.0 and fmod(t, 9.0) < 5.0:
			g.hides = 6.0
	if g.need >= 1.0 or g.hides > 0.0:
		return
	var pace := 0.0
	if g.moves == "straight":
		pace = 2.3
	elif g.moves == "wander":
		pace = {"hiker": 0.8, "cow": 0.6}.get(g.kind, 1.4)
	if g.runs > 0.0:
		pace = 9.0
	if pace == 0.0:
		if g.kind == "smuggler":  # they only wait for somebody
			g.rests += dt
			if g.rests > 70.0:
				g.moves = "straight"
				g.way = _edge(g.pos)
		return
	if g.rests > 0.0:
		g.rests -= dt
	elif g.pos.distance_to(g.way) > 2.0:
		g.pos = g.pos.move_toward(g.way, pace * dt)
	elif g.moves == "wander" or g.kind == "family":
		g.moves = "wander"
		g.way = (g.pos + Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(25, 80)).clamp(Vector2(15, 15), SIZE - Vector2(15, 15))
		g.rests = _dice.randf_range(1, 6)
	elif g.kind == "smuggler":
		_close(g, "nobody", "")
		return
	else:
		g.moves = "still"


func _watch(g: Party, dt: float) -> void:
	var s := sight(g)
	# they hear a low drone, less so in the wind
	var d := g.pos.distance_to(pos)
	if flying() and alt < 78.0 and d < 80.0:
		g.heard += dt * (78.0 - alt) / 43.0 * (1.0 - d / 80.0) * (1.0 - 0.55 * wind)
	if g.heard > 2.2 and not g.reacted:
		g.reacted = true
		var how: String = g.clues[4]
		if how == "flat" or how == "dark" and g.kind == "smuggler":
			g.hides = 22.0
		elif how in ["wave", "lamp"]:
			g.moves = "still"  # glad to be found, they stay where they are
		elif g.kind == "deer":
			g.way = (g.pos + (g.pos - pos).normalized().rotated(_dice.randf_range(-0.5, 0.5)) * 110).clamp(Vector2(15, 15), SIZE - Vector2(15, 15))
			g.moves = "wander"
			g.runs = 11.0
			g.rests = 0.0
		if s >= SEEN:
			_show(g, how)
	if s < SEEN:
		return
	g.seen = g.pos
	g.seen_at = t
	if g.number == 0:
		_seen += 1
		g.number = _seen
	if g != focus():
		return
	var quick := lerpf(0.6, 1.0, rest)
	g.far += dt * quick if s >= FAR else 0.0
	g.near += dt * quick if s >= NEAR else 0.0
	if g.far > 1.5:
		_show(g, g.clues[1])
	if g.far > 4.0:
		_show(g, g.clues[0])
	if g.near > 2.0:
		_show(g, g.clues[2])
	if g.near > 5.0:
		_show(g, g.clues[3])
	if g.reacted and g.near > 1.0:  # you missed the moment, but not what came of it
		_show(g, g.clues[4])


func _show(g: Party, k: String) -> void:
	if k not in g.shown:
		g.shown.append(k)


# ---------------------------------------------------------------- on the ground
func _walk(u: Unit, dt: float) -> void:
	var g := u.party
	if u.state == "ready":
		return
	if u.state == "with":
		u.t -= dt
		if u.t <= 0.0:
			_close(g, u.key, u.key)
			u.party = null
			u.state = "ready"
		return
	if g and g.state != "out":
		radio(_voice(u), "Nobody here any more.")
		_free(u)
		return
	if g and u.pos.distance_to(g.pos) < 9.0:
		g.state = "met"
		g.sent = u.key
		g.at = t
		g.hides = 0.0
		u.state = "with"
		u.t = 16.0 if ROWS[g.kind].need else 9.0
		return
	if u.key == "dog" and u.step >= 0 and g:  # nose down, along the way they went
		while u.step < g.trail.size() - 1 and u.pos.distance_to(Vector2(g.trail[u.step].x, g.trail[u.step].y)) < 3.0:
			u.step += 1
		var at := g.trail[u.step]
		if t - at.z > scent():
			radio("Ortiz", "The wind took the trail. Biscuit is offended.")
			_free(u)
			return
		var last := u.step == g.trail.size() - 1
		u.pos = u.pos.move_toward(g.pos if last else Vector2(at.x, at.y), PACE.dog * dt)
		return
	if g and g.seen_at >= t - 0.3:  # you have them in the picture and talk him in
		u.aim = g.seen
		u.state = "going"
	if u.state == "going":
		u.pos = u.pos.move_toward(u.aim, PACE[u.key] * dt)
		if u.pos.distance_to(u.aim) > 1.0:
			return
		u.state = "searching"
		u.t = 12.0
	if u.key == "dog" and _nose(u):
		return
	if u.t < 9.0:
		for q in parties:
			if q.state == "out" and (g == q or u.spot) and q.pos.distance_to(u.pos) < (SHOUT if q.hides <= 0.0 else 15.0):
				u.party = q
				u.pos = u.pos.move_toward(q.pos, PACE[u.key] * dt)
				if u.spot:
					_take(u, q)
				return
	u.t -= dt
	if u.t <= 0.0:
		radio(_voice(u), {"dog": "Nothing. Biscuit found a sandwich, from about 2019.", "agent": "Nobody here. I looked twice.", "help": "Nobody here. Which hill did you mean?"}[u.key])
		_free(u)


func scent() -> float:
	return SCENT * (1.0 - 0.7 * wind)


func _voice(u: Unit) -> String:
	return {"dog": "Ortiz", "agent": "Bell", "help": "Medics"}[u.key]


## Somebody sent to a place has found one who was nobody's yet.
func _take(u: Unit, g: Party) -> void:
	u.spot = false
	if g.number == 0:
		_seen += 1
		g.number = _seen
	g.seen = g.pos
	g.seen_at = t
	g.sent = u.key


## Biscuit picks up the freshest trail around him.
func _nose(u: Unit) -> bool:
	var best := scent()
	var found: Party = null
	for g in parties:
		if g.state != "out" or not (u.spot or g == u.party):
			continue
		for i in range(g.trail.size() - 1, -1, -1):
			var p := g.trail[i]
			if t - p.z > best:
				break
			if u.pos.distance_to(Vector2(p.x, p.y)) < SHOUT:
				best = t - p.z
				found = g
				u.step = i
				break
	if found == null:
		return false
	u.party = found
	if u.spot:
		_take(u, found)
	radio("Ortiz", "He has something. Nose down, tail up.")
	return true


func _close(g: Party, how: String, by: String) -> void:
	if ROWS[g.kind].need:
		if g.need >= 1.0:
			how = "late" if by else "missed"
		elif how == "dog" and g.need > 0.62:
			how = "dog_hurry"
	g.end = OUT[g.kind][how]
	g.by = by
	g.state = "done"
	g.at = t
	if by:
		radio(_voice(units[by]), g.end[2])
	var there: Array = [{"dog": "ortiz", "agent": "bell", "help": "medics"}[by]] if by else []
	if g.people() and (by or g.end[1] in ["late", "missed"]):
		there.append("them")
	var what: String = {"kind": "helped", "fear": "sent_the_dog", "late": "found_late", "missed": "not_found", "angry": "sent_the_wrong_help"}.get(g.end[1], "")
	if what:
		_deed(what, g.kind, there)


func _deed(what: String, to: String, seen_by: Array) -> void:
	deeds.append({"what": what, "to": to, "seen_by": seen_by})


func _morning() -> void:
	over = true
	for g in parties:
		if g.state == "met":
			for u: Unit in units.values():
				if u.party == g:
					_close(g, u.key, u.key)
		elif g.state != "done":
			g.need += g.worse * maxf(0.0, LONG - maxf(t, g.from))
			_close(g, "nobody", "")
	for u: Unit in units.values():
		u.party = null
		u.state = "ready"


## The night as plain data, when it is over:
##   people  everybody who was out there: number (0: you never saw them), was, thought, sent, end, felt, say, later, time, fair
##   deeds   what, to, seen_by: only what somebody was there for, or found out
##   later   what comes back, one sentence each
##   needed, in_time, lost (drones), fear (0 to 1, for the next night)
## There is no money in it, for anybody.
func result() -> Dictionary:
	var out := {"seed": seed_, "people": [], "deeds": deeds.duplicate(true), "later": [], "needed": 0, "in_time": 0, "lost": lost, "fear": fear * 0.5}
	for g in parties:
		if g.end.is_empty():
			continue
		out.people.append({"number": g.number, "was": g.kind, "thought": g.guess, "sent": g.by if g.by else "nobody", "end": g.end[0],
			"felt": g.end[1], "say": g.end[2], "later": g.end[3], "time": clock(g.at), "fair": (g.by if g.by else "nobody") in ROWS[g.kind].fair or g.by == "dog" and g.end[1] == "kind"})
		if g.end[3]:
			out.later.append(g.end[3])
		if ROWS[g.kind].need:
			out.needed += 1
			out.in_time += 1 if g.end[0] == "safe" else 0
		if g.end[1] == "fear":
			out.fear = minf(1.0, out.fear + 0.35)
	return out


## The seven kinds in the shape that the shift uses for its situations.
static func situations() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for k: String in KINDS:
		var see: Array = CLUES.values().filter(func(c: Array) -> bool: return k in c[2]).map(func(c: Array) -> String: return c[0])
		var answers := []
		var later := {}
		for s: String in SEND:
			answers.append({"id": s, "say": WHO[s], "fair": s in ROWS[k].fair, "then": OUT[k][s][2], "why": ROWS[k].why if s == "nobody" else ""})
			if OUT[k][s][3]:
				later[s] = OUT[k][s][3]
		list.append({"id": "night_" + k, "where": "hills", "when": "night", "who": [k], "see": see, "truth": NAMES[k], "answers": answers, "later": later})
	return list
