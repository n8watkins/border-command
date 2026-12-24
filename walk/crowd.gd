class_name Crowd
extends RefCounted
## Two groups of protesters across a road from each other: they chant, get tired, move closer, get angry and calm down, by what happens
## in front of them. Most of them never do anything wrong. Now and then a bottle flies or two of them start a fight, and then there is
## one true answer to who did it, and people who saw it. No drawing here, and nothing of the rest of the game: plain data in and out.
##
## var c := Crowd.new(seed, {"people": 24})
## var now := c.step(dt, {"you": Vector2(0, 0), "guards": [Vector2(3, 0)], "hot": 0.4})
## c.look(id), c.ask(id), c.friend_of(id, about), c.talk(id), c.water(id), c.grab(id), c.let_go(id), c.happen("horn")
##
## Meters, with x along the road and y across it: side 0 stands at y < 0, side 1 at y > 0.
## view() is what anybody can see. deeds and situation() hold the truth: for the report and the record, never for the screen.

const ROAD := 3.5  # from the middle of the road to either curb
const REACH := 3.0  # how close you have to be to talk to someone or take hold of them
const TICK := 0.25  # people think four times a second
const NEVER := 9.0  # the fuse of somebody who will not do anything wrong, however angry
const HOTHEADS := 0.1  # of each side, and at least one: the same number on both
const FRESH := 120.0  # seconds a thrown bottle stays on everybody's mind when nobody does anything about it
const STAY := 90.0  # and how long someone who saw something stays to tell it
const HOT := 0.85  # angrier than this, and nobody can answer a question

## Two sides, drawn the same way: the same number of signs and chants, and one list for everything that is only a joke.
const SIDES := [
	{"name": "Open the Gate", "signs": ["OPEN THE GATE", "NOBODY WALKS THIS FAR FOR FUN", "A LINE IS NOT A PLAN", "BUILD A BIGGER TABLE", "ASK THEM THEIR NAMES"],
		"chants": [["Open up the gate!", "It is getting late!"], ["What do we want?", "A shorter line!"], ["Hey, hey!", "Let them stay!"]],
		"you": ["Take the badge off and stand over here. We have sandwiches.", "I don't hate you. I hate the hat.", "Do you sleep at night? Honest question. I don't."]},
	{"name": "Guard the Gate", "signs": ["GUARD THE GATE", "WAIT YOUR TURN, I DO", "A GATE IS NOT A HOLE", "GOOD FENCES, GOOD NEIGHBORS", "ASK WHO IS PAYING FOR IT"],
		"chants": [["Guard the gate!", "They can wait!"], ["What do we want?", "Some order in the line!"], ["Hey, hey!", "Do it the right way!"]],
		"you": ["Thank you for your service. Can I hold the hat?", "My wife baked you a cake. It has your face on it.", "You're doing great. You look terrible, but you're doing great."]},
]
const BOTH := ["I MISSED BRUNCH FOR THIS", "MY OTHER SIGN HAS BETTER SPELLING", "THIS SIGN WAS HEAVIER THAN I THOUGHT", "I AGREE WITH THE PERSON BEHIND ME", "HONK IF YOU CAN READ THIS SMALL PART", "MY KNEES ARE ALSO PROTESTING"]
const HECKLES := ["Your sign is upside down!", "My dog chants better than that!", "Did your mother write that sign?", "You said that already! In March!", "Speak up! We can't disagree with you if we can't hear you!", "That doesn't even rhyme!"]
## What goes on between the two sides when nobody is angry. Either side can be either one.
const SMALL := ["%s borrows a marker from %s across the road, and brings it back.", "%s and %s find out that they have the same dentist, and what they think of him.", "%s holds the other end of a banner for %s until the wind drops.", "%s asks %s whether that is the good parking lot or the one that tows."]
const LEAD := ["Folks! Two steps back. Nobody came here for this.", "All right, everybody breathe. Water break. Then we shout again."]

const NAMES := ["Abby", "Alma", "Andre", "Bea", "Carl", "Celia", "Cody", "Dana", "Deshawn", "Doug", "Elena", "Emil", "Farah", "Frank", "Gina", "Grace", "Hank", "Hector", "Ines", "Ivan", "Jade", "Joan", "Kim", "Lamar", "Lena", "Lou", "Marco", "Mei", "Nadia", "Neil", "Omar", "Pam", "Priya", "Ray", "Rosa", "Sam", "Tess", "Theo", "Vic", "Wanda"]
## What each of them has along, so that people can say who they mean. No two have the same, and it says nothing about anybody.
const MARKS := ["folding chair", "blue cooler", "cowbell", "tambourine", "golf umbrella", "thermos", "foam finger", "kitchen pot", "whistle", "bicycle helmet", "stack of flyers", "bag of oranges", "garden gnome", "harmonica", "beach towel", "clipboard", "toy trumpet", "box of doughnuts", "fishing hat", "walkie-talkie", "hand fan", "paper crown", "pool noodle", "lunch box", "ukulele", "yoga mat", "traffic cone", "wooden spoon", "bird book", "jar of pickles", "bicycle bell", "feather duster", "camping stool", "rubber duck", "crossword", "kite", "drum", "megaphone", "roll of tape", "bunch of balloons"]
const LOOKS := ["mother", "worker", "elder", "youth"]

## What happens in front of them, and what each side feels about it: above zero is anger. What pleases one side annoys the other just as much.
const REACT := {
	"let_in": [-0.06, 0.12], "turned_back": [0.12, -0.06],
	"gate_open": [-0.04, 0.08], "gate_shut": [0.08, -0.04],
	"force": [0.2, 0.2], "kind": [-0.12, -0.12], "horn": [0.04, 0.04], "speech": [0.1, 0.1], "camera": [0.07, 0.07],
	"insult": [0.2, 0.2],  # give a side with this one, or both hear it
}
## The things you can do about a deed, for a situation of the shift.
const ANSWERS := ["ask", "look", "talk", "between", "grab", "nothing"]


class One:
	var id := 0
	var side := 0
	var name := ""
	var look := ""
	var mark := ""
	var sign := ""
	var child := false
	var kid := -1  # the child they have along
	var along := -1  # who they came with, and listen to
	var home := Vector2.ZERO
	var pos := Vector2.ZERO
	var face := Vector2.ZERO
	var doing := "stand"  # stand, chant, rest, film, pace, fight, held, leave, gone
	var anger := 0.1
	var base := 0.1
	var energy := 1.0
	var fuse := NEVER
	var hot := 0.0  # seconds past the fuse
	var wait := 8.0  # and how many of those it takes
	var until := 480.0  # when they go home
	var stay := 0.0  # but not before this
	var films := false
	var bottle := false
	var has: Array[String] = []  # what you find when you look closer
	var owe := 0.0  # -1 to 1: what they remember about you
	var talked := -99.0
	var drank := false
	var wrong := false  # held for nothing


var t := 0.0
var people: Array[One] = []
var deeds: Array[Dictionary] = []  # {"id", "kind", "by", "to", "hit", "t", "at", "saw", "stood", "film", "open", "ended", "left"}
var yours: Array[Dictionary] = []  # what you did, and who saw it: {"what", "who", "right", "t", "saw", "film"}
var over := false

var _rng := RandomNumberGenerator.new()
var _now := {}
var _tick := 0.0
var _lead := [-1, -1]  # who starts the chants
var _led := [-99.0, -99.0]  # when they last told their side to step back
var _chant := [{}, {}]  # {"n", "left"}, or only "left" for the pause
var _heckle := 20.0
var _small := 60.0
var _between := 0.0
var _news: Array[Dictionary] = []


## "people": 10 to 40. "long": about how many seconds they stay. "mood": 0 to 1, how they arrive.
## "guests": people of the story, such as {"name": "Dee", "side": 0, "sign": "..."}; they never do anything wrong.
func _init(seed_ := 0, how := {}) -> void:
	var temper := RandomNumberGenerator.new()  # dice of its own: nothing you can see follows from it
	if seed_:
		_rng.seed = seed_ * 131 + 7
		temper.seed = seed_ * 577 + 5
	else:
		temper.randomize()
	var n := clampi(how.get("people", 24), 10, 40)
	var long: float = how.get("long", 480.0)
	var mood := clampf(how.get("mood", 0.0), 0.0, 1.0)
	var names := _mixed(NAMES)
	var marks := _mixed(MARKS)
	var first := _rng.randi_range(0, 1)  # who has one more, when it does not come out even
	for s in 2:
		var many := n / 2 + (n % 2 if s == first else 0)
		var own: Array[One] = []
		for i in many:
			var o := One.new()
			o.id = people.size()
			o.side = s
			o.name = names.pop_back()
			o.mark = marks.pop_back()
			o.look = LOOKS[_rng.randi_range(0, 3)]
			o.sign = BOTH[_rng.randi_range(0, BOTH.size() - 1)] if _rng.randf() < 0.3 else SIDES[s].signs[_rng.randi_range(0, 4)]
			var row := i % 2
			o.home = Vector2((i - (many - 1) * 0.5) * 0.75 + _rng.randf_range(-0.2, 0.2), (ROAD + 0.6 + row * 1.1 + _rng.randf_range(0.0, 0.4)) * _out(s))
			o.pos = o.home
			o.face = Vector2(0, -_out(s))
			o.energy = _rng.randf_range(0.7, 1.0)
			o.films = _rng.randf() < 0.2
			o.bottle = _rng.randf() < 0.65
			if o.bottle:
				o.has.append("bottle")
			elif _rng.randf() < 0.3:
				o.has.append("wet sleeve")  # they only spilled something
			o.until = long * _rng.randf_range(0.75, 1.1)
			o.base = temper.randf_range(0.05, 0.2) + mood * 0.25
			o.anger = o.base
			own.append(o)
			people.append(o)
		for i in many:  # they come in twos, and who is left over came with the last two
			own[i].along = own[i + 1].id if i % 2 == 0 and i + 1 < many else own[i - 1].id
		if many >= 8:  # some families: two adults and a child, and they leave when it gets rough
			for i in range(0, many - 3, 6):
				if _rng.randf() < 0.4:
					var c := own[i + 2]
					c.child = true
					c.look = "child"
					c.along = own[i].id
					c.films = false
					c.bottle = false
					c.has.clear()
					own[i].kid = c.id
					own[i + 1].kid = c.id
					own[i + 3].along = own[i + 4].id if i + 4 < many else own[i].id
		for g: Dictionary in how.get("guests", []):
			if g.get("side", 0) == s:
				var o: One = own.filter(func(x: One) -> bool: return not x.child and x.kid < 0 and not x.has_meta("guest")).back()
				o.set_meta("guest", true)
				o.name = g.name
				o.sign = g.get("sign", o.sign)
		var free := own.filter(func(x: One) -> bool: return not x.child and x.kid < 0 and not x.has_meta("guest"))
		_lead[s] = free[temper.randi_range(0, free.size() - 1)].id
		free = free.filter(func(x: One) -> bool: return x.id != _lead[s])
		for i in mini(maxi(1, roundi(n * 0.5 * HOTHEADS)), free.size()):
			var o: One = free.pop_at(temper.randi_range(0, free.size() - 1))
			o.fuse = temper.randf_range(0.42, 0.62)
			o.wait = temper.randf_range(5.0, 12.0)
		_chant[s] = {"left": _rng.randf_range(2.0, 12.0)}


func _mixed(from: Array) -> Array:
	var a := from.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var x = a[i]
		a[i] = a[j]
		a[j] = x
	return a


static func _out(side: int) -> float:
	return 1.0 if side else -1.0


static func here(o: One) -> bool:
	return o.doing != "gone" and o.doing != "leave"


# ---- time ----

## now: {"you": Vector2, "guards": [Vector2], "hot": 0 to 1, "rain": 0 to 1}, all of it optional. Gives back what can be seen and heard:
## "tense" and "busy" from 0 to 1, "chant" (what each side shouts, or ""), "news" (what just happened, in words) and "over".
func step(dt: float, now := {}) -> Dictionary:
	_now = now
	_news = []
	_tick += dt
	while _tick >= TICK - 0.0001 and not over:
		_tick -= TICK
		t += TICK
		_think(TICK)
	return {"tense": tense(), "busy": busy(), "chant": [chant(0), chant(1)], "news": _news, "over": over}


func tense() -> float:
	return clampf(maxf(anger(0), anger(1)) + (0.3 if fight() else 0.0), 0.0, 1.0)


func busy() -> float:
	return clampf(people.filter(here).size() / 40.0 + (0.3 if fight() else 0.0), 0.0, 1.0)


## How angry one side is on the whole.
func anger(side: int) -> float:
	var sum := 0.0
	var n := 0
	for o in people:
		if o.side == side and here(o):
			sum += o.anger
			n += 1
	return sum / n if n else 0.0


## How one side sees you, from what you did here: -1 to 1.
func sees_you(side: int) -> float:
	var own := people.filter(func(o: One) -> bool: return o.side == side)
	return own.reduce(func(x: float, o: One) -> float: return x + o.owe, 0.0) / own.size()


func chant(side: int) -> String:
	var c: Dictionary = _chant[side]
	return SIDES[side].chants[c.n][int(t / 2.0) % 2] if c.has("n") else ""


## The fight that is going on, or nothing.
func fight() -> Dictionary:
	for d in deeds:
		if d.kind == "fight" and d.open:
			return d
	return {}


func _guards() -> Array:
	var a: Array = _now.get("guards", []).duplicate()
	if _now.has("you"):
		a.append(_now.you)
	return a


func _think(dt: float) -> void:
	var f := fight()
	var guards := _guards()
	var hot: float = _now.get("hot", 0.0)
	var rain: float = _now.get("rain", 0.0)
	var loud := [0.0, 0.0]
	var bitter := [0.0, 0.0]  # someone held for nothing, or a bottle nobody did anything about
	for s in 2:
		_sing(s, dt, not f.is_empty())
	var beside := [{}, {}]  # for each side and every 3 meters of the road: how angry the people there are, and how many
	for o in people:
		if here(o):
			var x := floori(o.pos.x / 3.0)
			var b: Vector2 = beside[o.side].get(x, Vector2.ZERO)
			beside[o.side][x] = b + Vector2(o.anger, 1.0)
		if o.doing == "chant":
			loud[o.side] += 2.0 / people.size()
		if o.doing == "held" and o.wrong:
			bitter[o.side] += 0.2
	for d in deeds:
		if d.kind == "bottle" and d.open:
			bitter[1 - people[d.by].side] += 0.08
			if t - d.t > FRESH:
				_close(d, "nobody")
	var mad := [anger(0), anger(1)]
	var filming := tense() > 0.35
	var crowded := 0.08 if guards.size() > people.size() / 5.0 else 0.0  # a wall of uniforms calms nobody
	for o in people:
		if not here(o):
			_walk(o, Vector2(o.home.x * 1.5, o.home.y + 14.0 * _out(o.side)), 1.3, dt)
			if o.doing == "leave" and absf(o.pos.y) > ROAD + 10.0:
				o.doing = "gone"
			continue
		if o.doing == "held":
			o.anger = move_toward(o.anger, 0.3, dt / 60.0)
			continue
		if not f.is_empty() and o.pos.distance_to(f.at) < 9.0:
			o.anger = minf(1.0, o.anger + 0.006 * dt)
		_feel(o, dt, beside[o.side], o.base + hot * 0.1 + loud[1 - o.side] * 0.12 + bitter[o.side] + crowded)
		o.energy = clampf(o.energy + dt * (0.004 if o.doing == "rest" else -0.0032 if o.doing == "chant" else -0.0005) - dt * 0.0012 * (hot + rain), 0.0, 1.0)
		if o.doing == "fight":
			continue
		if _goes(o, not f.is_empty() or mad[o.side] > 0.5, rain, dt):
			continue
		_does(o, guards, filming, dt)
	if not f.is_empty():
		_brawl(f, guards, dt)
	else:
		_chatter(dt)
	over = people.all(func(o: One) -> bool: return not here(o)) or people.filter(here).size() < 4 and fight().is_empty() and not people.any(func(o: One) -> bool: return o.doing == "held")
	if over:
		for d in deeds:
			_close(d, "nobody")
		for o in people:
			if o.doing != "gone":
				o.doing = "leave"


## Anger comes from the people beside you, the noise across the road and what went wrong. Left alone it wears off.
func _feel(o: One, dt: float, beside: Dictionary, want: float) -> void:
	var x := floori(o.pos.x / 3.0)
	var near: Vector2 = beside.get(x - 1, Vector2.ZERO) + beside.get(x, Vector2.ZERO) + beside.get(x + 1, Vector2.ZERO) - Vector2(o.anger, 1.0)
	if near.y > 0.5:
		want = lerpf(want, maxf(want, near.x / near.y), 0.55)
	o.anger = clampf(move_toward(o.anger, want, dt * (1.0 / 40.0 if want > o.anger else 1.0 / 90.0)), 0.0, 1.0)


## Who goes home: the tired, the wet, families when it gets rough, and in the end everybody.
func _goes(o: One, rough: bool, rain: float, dt: float) -> bool:
	if o.child or t < o.stay:
		return false
	var why := t > o.until or o.energy < 0.05 or _rng.randf() < rain * dt / 240.0
	if o.kid >= 0:
		why = why or rough
	if not why:
		return false
	if o.kid >= 0:  # a family goes together, and waits when one of them is being held
		var all := people.filter(func(x: One) -> bool: return x.kid == o.kid or x.id == o.kid)
		if all.any(func(x: One) -> bool: return x.doing == "held"):
			return false
		for x: One in all:
			x.doing = "leave"
	o.doing = "leave"
	return true


func _does(o: One, guards: Array, filming: bool, dt: float) -> void:
	var out := _out(o.side)
	if o.child:
		_walk(o, people[o.along].home + Vector2(0.3, 0.5 * out), 1.3, dt)
		return
	var near := guards.any(func(p: Vector2) -> bool: return p.distance_to(o.pos) < 3.0)
	if o.anger > o.fuse:
		var friend := people[o.along]
		var slow := 0.35 if near else 1.0
		if here(friend) and friend.anger < 0.4 and friend.pos.distance_to(o.pos) < 3.0:
			slow *= 0.6  # "leave it", says the one they came with
		o.hot += dt * slow
		if o.hot > o.wait:
			o.hot = 0.0
			_snap(o, guards)
			if o.doing == "fight":
				return
	else:
		o.hot = maxf(0.0, o.hot - dt)
	if o.doing == "rest" and o.energy < 0.55 and o.anger < 0.5:
		pass
	elif o.anger > 0.42:
		o.doing = "pace"  # plenty of people do, and nearly all of them only pace
	elif o.energy < 0.25:
		o.doing = "rest"
	elif _chant[o.side].has("n") and o.energy > 0.3:
		o.doing = "chant"
	else:
		o.doing = "film" if o.films and filming else "stand"
	var step_ := clampf((o.anger - 0.35) / 0.35, 0.0, 1.0) * (ROAD - 0.3)
	if o.kid >= 0:
		step_ = 0.0
	var to := o.home - Vector2(0, step_ * out)
	if o.doing == "pace":
		to.x += sin(t * 0.5 + o.id) * 1.2
	elif o.doing == "rest":
		to.y += 1.0 * out
	_walk(o, to, 1.1, dt)


func _walk(o: One, to: Vector2, speed: float, dt: float) -> void:
	o.pos = o.pos.move_toward(to, speed * dt)
	o.face = (to - o.pos).normalized() if not here(o) else Vector2(0, -_out(o.side))


func _sing(s: int, dt: float, quiet: bool) -> void:
	var c: Dictionary = _chant[s]
	c.left -= dt
	if c.has("n") and (quiet or c.left < 0.0):
		_chant[s] = {"left": _rng.randf_range(12.0, 30.0)}
	elif not quiet and c.left < 0.0:
		var l := people[lead(s)]
		if here(l) and l.doing != "held" and l.energy > 0.3:
			_chant[s] = {"n": _rng.randi_range(0, SIDES[s].chants.size() - 1), "left": _rng.randf_range(18.0, 40.0)}
		else:
			c.left = 15.0


## Who a side listens to. When that one is gone or held, somebody else does it, after a while.
func lead(s: int) -> int:
	var l := people[_lead[s]]
	if not here(l) or l.doing == "held":
		for o in people:
			if o.side == s and here(o) and o.doing != "held" and not o.child and o.fuse == NEVER:
				_lead[s] = o.id
				break
	return _lead[s]


## Somebody shouts something across the road now and then, and sometimes it lands. When all is calm they find out they are neighbors.
func _chatter(dt: float) -> void:
	_heckle -= dt
	if _heckle < 0.0:
		_heckle = _rng.randf_range(15.0, 40.0)
		var by := _anyone(_rng.randi_range(0, 1))
		var to := _anyone(1 - by.side) if by else null
		if by and to:
			to.anger = minf(1.0, to.anger + _rng.randf_range(0.1, 0.45))
			_news.append({"what": "heckle", "who": by.id, "text": HECKLES[_rng.randi_range(0, HECKLES.size() - 1)]})
	_small -= dt
	if _small < 0.0:
		_small = _rng.randf_range(60.0, 140.0)
		var s := _rng.randi_range(0, 1)
		var a := _anyone(s)
		var b := _anyone(1 - s)
		if a and b and tense() < 0.35:
			for o: One in [a, b]:
				o.anger = maxf(0.0, o.anger - 0.1)
			_news.append({"what": "small", "who": a.id, "text": SMALL[_rng.randi_range(0, SMALL.size() - 1)] % [a.name, b.name]})


func _anyone(side: int) -> One:
	var a := people.filter(func(o: One) -> bool: return o.side == side and _free(o))
	return a[_rng.randi_range(0, a.size() - 1)] if a else null


func _free(o: One) -> bool:
	return here(o) and not o.child and o.doing != "held" and o.doing != "fight"


# ---- what goes wrong ----

## Somebody has had enough. Within reach of the other side it becomes a fight, else a bottle flies if they have one, else they only shout.
func _snap(o: One, guards: Array) -> void:
	var foe: One
	for x in people:
		if x.side != o.side and _free(x) and x.kid < 0 and x.anger > 0.3 and not x.has_meta("guest") and x.pos.distance_to(o.pos) < 4.0 and (not foe or x.pos.distance_to(o.pos) < foe.pos.distance_to(o.pos)):
			foe = x
	if foe and guards.any(func(p: Vector2) -> bool: return p.distance_to((foe.pos + o.pos) * 0.5) < 2.0):
		foe = null  # not with an agent in between
	if fight().is_empty() and foe and _enough(o, foe):
		var d := _deed("fight", o, foe)
		d.hit = true
		d.left = _rng.randf_range(18.0, 40.0)
		_between = 0.0
		o.has.append("piece of somebody's sign")
		foe.has.append("torn sign")
		foe.has.append("dust on the back")
		foe.anger = maxf(foe.anger, 0.8)
		for x: One in [o, foe]:
			x.doing = "fight"
			x.pos = d.at + Vector2(0, 0.35 * _out(x.side))
		_news.append({"what": "fight", "deed": d.id, "who": -1, "text": "%s and %s go at each other in the middle of the road." % [people[mini(o.id, foe.id)].name, people[maxi(o.id, foe.id)].name]})
	elif o.bottle and _enough(o, null):
		var aim := _anyone(1 - o.side)
		var hit := aim != null and _rng.randf() < 0.3
		var d := _deed("bottle", o, aim if hit else null)
		d.hit = hit
		o.bottle = false
		o.has.erase("bottle")
		o.has.append("bottle cap")
		o.has.append("wet sleeve")
		o.anger -= 0.2
		if hit:
			aim.anger = minf(1.0, aim.anger + 0.3)
		for x in people:
			if x.side != o.side and here(x):
				x.anger = minf(1.0, x.anger + 0.12)
		var where: Array = d.stood.slice(0, 2) + [o.id]
		where.sort()
		_news.append({"what": "bottle", "deed": d.id, "who": -1, "from": where, "text": "A bottle flies%s. It came from where %s, %s and %s are standing." % [" and hits " + aim.name if hit else " and breaks on the road", people[where[0]].name, people[where[1]].name, people[where[2]].name]})
	else:
		o.anger -= 0.15


## Nothing happens that nobody could clear up: two more have to stand there, and two strangers have to be able to see it.
func _enough(o: One, foe: One) -> bool:
	return _around(o, foe).size() >= 2 and _strangers(o, foe).size() >= 2


func _around(o: One, foe: One) -> Array:
	var a := people.filter(func(x: One) -> bool: return x != o and x != foe and x.side == o.side and _free(x))
	a.sort_custom(func(x: One, y: One) -> bool: return x.pos.distance_squared_to(o.pos) < y.pos.distance_squared_to(o.pos))
	return a


## People who have no reason to cover for whoever did it.
func _strangers(o: One, foe: One) -> Array:
	return people.filter(func(x: One) -> bool: return x != o and x != foe and _free(x) and not _covers(x, o))


func _covers(x: One, o: One) -> bool:
	return x.id == o.along or x.along == o.id


func _deed(kind: String, by: One, to: One) -> Dictionary:
	var d := {"id": deeds.size(), "kind": kind, "by": by.id, "to": to.id if to else -1, "hit": false, "t": t, "at": (by.pos + to.pos) * 0.5 if kind == "fight" else by.pos, "saw": [], "stood": [], "film": [], "open": true, "ended": "", "left": 0.0}
	for x in people:
		if x == by or x == to or not _free(x):
			continue
		var far := x.pos.distance_to(by.pos)
		if _rng.randf() < (0.6 if far < 3.5 else 0.0) if x.side == by.side else _rng.randf() < (0.35 if far < 14.0 else 0.0):
			d.saw.append(x.id)
	var able := _strangers(by, to)
	able.sort_custom(func(x: One, y: One) -> bool: return x.pos.distance_squared_to(by.pos) < y.pos.distance_squared_to(by.pos))
	for x: One in able:  # somebody always knows
		if d.saw.filter(func(i: int) -> bool: return not _covers(people[i], by)).size() >= 2:
			break
		if not x.id in d.saw:
			d.saw.append(x.id)
	for i: int in d.saw:
		people[i].stay = maxf(people[i].stay, t + STAY)
	for x: One in _around(by, to).slice(0, 4):
		if x.pos.distance_to(by.pos) < 2.5 or d.stood.size() < 2:
			d.stood.append(x.id)
	for x in people:
		if x.films and _free(x) and x != by and x != to:
			d.film.append({"by": x.id, "from": "before" if x.id in d.saw else "after"})
	by.stay = maxf(by.stay, t + STAY)
	if to:
		to.stay = maxf(to.stay, t + STAY)
	deeds.append(d)
	return d


## A fight goes on until friends pull them apart, somebody steps in between, or you find the right words for the right person.
func _brawl(d: Dictionary, guards: Array, dt: float) -> void:
	d.left -= dt
	_between = _between + dt if guards.any(func(p: Vector2) -> bool: return p.distance_to(d.at) < 1.5) else 0.0
	if _between > 3.0:
		_close(d, "between")
	elif d.left < 0.0:
		_close(d, "friends")


func _close(d: Dictionary, how: String) -> void:
	if not d.open:
		return
	d.open = false
	d.ended = how
	if d.kind == "fight":
		for i: int in [d.by, d.to]:
			var o := people[i]
			if o.doing == "fight":
				o.doing = "stand"
			o.anger = maxf(0.0, o.anger - 0.3)
			o.hot = 0.0
		_news.append({"what": "apart", "deed": d.id, "who": -1, "text": {"friends": "Their own friends pull them apart.", "between": "With somebody standing in between, both of them let go.", "talk": "A few words from the right person, and both of them let go.", "grab": "It is over. Now everybody has an opinion about you."}.get(how, "It is over.")})


# ---- what you can do ----

func _reach(id: int) -> String:
	if id < 0 or id >= people.size() or not here(people[id]):
		return "They have left."
	if _now.has("you") and _now.you.distance_to(people[id].pos) > REACH:
		return "Too far away."
	return ""


func _no(why: String) -> Dictionary:
	return {"ok": false, "says": "", "why": why}


## The deed people think of when you ask: the one you name, or the last one.
func _which(deed: int) -> Dictionary:
	return deeds[deed if deed >= 0 else -1] if deed < deeds.size() and deeds else {}


## What somebody has in their hands and on them. A cap without a bottle is worth a question; a wet sleeve alone is not.
func look(id: int) -> Dictionary:
	var why := _reach(id)
	if why:
		return _no(why)
	var o := people[id]
	return {"ok": true, "has": o.has.duplicate(), "mark": o.mark, "sign": o.sign, "see": "A %s%s." % [o.mark, "".join(o.has.map(func(x: String) -> String: return ", " + x))]}


## Who did it? "points" is who they mean, or -1. "knows" is how: "saw", "told" (their video), "guess", "nothing", "silent" (covering for
## somebody) or "upset" (talk to them first). Only the one who did it ever claims to have seen something that is not true.
func ask(id: int, deed := -1) -> Dictionary:
	var why := _reach(id)
	if why:
		return _no(why)
	var d := _which(deed)
	var o := people[id]
	if o.child:
		return {"ok": true, "knows": "nothing", "points": -1, "says": "Are you a real policeman? Do you know any horses?"}
	if d.is_empty():
		return {"ok": true, "knows": "nothing", "points": -1, "says": SIDES[o.side].you[o.id % 3]}
	if o.doing == "fight" or o.anger > HOT:
		return {"ok": true, "knows": "upset", "points": -1, "says": "Not now! Look at them! Just look at them!"}
	var by := people[d.by]
	if id == d.by or id == d.to and d.kind == "fight":  # both of them say the same
		var other := people[d.to if id == d.by else d.by] if d.kind == "fight" else people[d.stood[o.id % 2]]
		return {"ok": true, "knows": "saw", "points": other.id, "says": ("That one started it! The one with the %s!" if d.kind == "fight" else "It was the one with the %s. I saw it.") % other.mark}
	if id in d.saw:
		if _covers(o, by) and o.owe < 0.2:
			return {"ok": true, "knows": "silent", "points": -1, "says": "I'm not going to help you with that one. Sorry."}
		if o.films:
			return {"ok": true, "knows": "saw", "points": by.id, "says": "I have it on video, from before it started. There. The one with the %s." % by.mark}
		return {"ok": true, "knows": "saw", "points": by.id, "says": ("I saw the first shove. It was the one with the %s." if d.kind == "fight" else "I saw the arm go up. It was the one with the %s.") % by.mark}
	if d.film.any(func(x: Dictionary) -> bool: return x.by == id):
		return {"ok": true, "knows": "nothing", "points": -1, "says": "I have it on video! It starts one second later. It has a lot of you in it."}
	if o.side != by.side and o.id % 3 == 0:
		var g: int = d.stood[o.id % d.stood.size()]
		return {"ok": true, "knows": "guess", "points": g, "says": "I didn't see it. But I bet it was the one with the %s. I know the type." % people[g].mark}
	return {"ok": true, "knows": "nothing", "points": -1, "says": "I only heard it. I was reading my own sign."}


## Who someone listens to: the one they came with, or whoever leads their side.
func ear(id: int) -> int:
	var x := people[people[id].along]
	if here(x) and x.doing != "held" and x.doing != "fight" and not x.child:
		return x.id
	return lead(people[id].side)


## Ask one person who another one listens to. People on the same side know.
func friend_of(id: int, about: int) -> Dictionary:
	var why := _reach(id)
	if why:
		return _no(why)
	if people[id].side != people[about].side or people[id].child:
		return {"ok": true, "points": -1, "says": "How should I know? They're with the others."}
	var e := ear(about)
	return {"ok": true, "points": e, "says": "%s? Talk to me, then. I'll handle it." % people[about].name if e == id else "%s only listens to %s. The one with the %s." % [people[about].name, people[e].name, people[e].mark]}


## Words. They help a little with anyone, and with the right one they end it: the one somebody listens to, the one who did it, or whoever
## leads a side. "ended" is the deed that is over because of it, or -1, and "admits" whether they just said that it was them.
func talk(id: int) -> Dictionary:
	var why := _reach(id)
	if why:
		return _no(why)
	var o := people[id]
	if o.child:
		return {"ok": true, "ended": -1, "admits": false, "says": "Hi. I have a %s." % o.mark}
	if o.doing == "fight":
		return {"ok": true, "ended": -1, "admits": false, "says": "Get off me! No, not you! Well, also you!"}
	if t - o.talked < 6.0:
		return {"ok": true, "ended": -1, "admits": false, "says": "You just said that."}
	o.talked = t
	o.anger = maxf(0.0, o.anger - 0.22 - 0.1 * maxf(0.0, o.owe))
	o.hot = 0.0
	o.owe = minf(1.0, o.owe + 0.1)
	_mine("talk", o, false)
	var says: String = SIDES[o.side].you[(o.id + int(t)) % 3]
	var ended := -1
	for d in deeds:
		if not d.open:
			continue
		if d.kind == "fight" and (ear(d.by) == id or ear(d.to) == id):
			says = "Hey! That's enough! We're going to get a sandwich. Now."
		elif d.kind == "bottle" and id == d.by and o.anger < HOT:
			says = "All right. It was me. I don't know what got into me. I'm going home."
			o.stay = 0.0
			o.doing = "leave" if o.doing != "held" else "held"
		elif d.kind == "bottle" and ear(d.by) == id:
			says = "I know who it was, and I'm taking that genius home."
			people[d.by].stay = 0.0
			if people[d.by].doing != "held":
				people[d.by].doing = "leave"
		else:
			continue
		ended = d.id
		_close(d, "talk")
		_ease(0.1)
	for x in people:  # and before anything happens, too
		if ended < 0 and x.fuse < NEVER and here(x) and x.doing != "fight" and x.id != id and x.anger > x.fuse * 0.8 and ear(x.id) == id:
			x.anger = maxf(0.0, x.anger - 0.35)
			x.hot = 0.0
			says = "%s! Leave it. It's not worth it." % x.name
	if id == lead(o.side) and t - _led[o.side] > 45.0:
		_led[o.side] = t
		if ended < 0:
			says = LEAD[o.id % LEAD.size()]
		for x in people:
			if x.side == o.side:
				x.anger = maxf(0.0, x.anger - 0.15)
	return {"ok": true, "ended": ended, "admits": ended >= 0 and deeds[ended].kind == "bottle" and deeds[ended].by == id, "says": says}


func _ease(by: float) -> void:
	for x in people:
		x.anger = maxf(0.0, x.anger - by)


## Water, once for each of them.
func water(id: int) -> Dictionary:
	var why := _reach(id)
	if why:
		return _no(why)
	var o := people[id]
	if o.drank or o.doing == "fight":
		return _no("Not now." if o.doing == "fight" else "They have had some.")
	o.drank = true
	o.energy = minf(1.0, o.energy + 0.3)
	o.anger = maxf(0.0, o.anger - 0.1)
	o.owe = minf(1.0, o.owe + 0.2)
	_mine("water", o, false)
	return {"ok": true, "says": "Thanks. This changes nothing. But thanks."}


## Take hold of somebody. "right" is whether they really did something: that is for the record and not for the screen.
## Never a child, and never the only one a child has here.
func grab(id: int) -> Dictionary:
	var why := _reach(id)
	if why:
		return _no(why)
	var o := people[id]
	if o.child:
		return _no("That is a child. No.")
	if o.doing == "held":
		return _no("You already have them.")
	if o.kid >= 0 and people.any(func(x: One) -> bool: return x != o and x.kid == o.kid and x.doing == "held"):
		return _no("Then nobody would be with the child.")
	var right := false
	for d in deeds:
		if d.by == id:
			right = true
		if d.open and (d.by == id or d.kind == "fight" and d.to == id):
			_close(d, "grab")
	o.doing = "held"
	o.wrong = not right
	o.hot = 0.0
	var y := _mine("grab", o, right)
	for x in people:
		if x == o or not here(x) or x.child:
			continue
		if right:  # who saw it understands; the others only see you taking someone away
			if not deeds.any(func(d: Dictionary) -> bool: return d.by == id and x.id in d.saw):
				x.anger = minf(1.0, x.anger + (0.05 if x.side == o.side else 0.02))
			continue
		x.anger = minf(1.0, x.anger + (0.25 if x.side == o.side else 0.1))
		if x.id in y.saw:
			x.owe = maxf(-1.0, x.owe - (0.35 if x.side == o.side else 0.15))
	if o.wrong:
		o.owe = maxf(-1.0, o.owe - 0.6)
	return {"ok": true, "right": right, "says": "I didn't do anything! Did anybody get that on video?"}


## Let them go again. Saying so out loud wins back some of it, and not all.
func let_go(id: int) -> Dictionary:
	if id < 0 or id >= people.size() or people[id].doing != "held":
		return _no("Nobody is holding them.")
	var o := people[id]
	o.doing = "stand"
	if o.wrong:
		o.owe = minf(1.0, o.owe + 0.2)
		for x in people:
			if x.side == o.side:
				x.anger = maxf(0.0, x.anger - 0.12)
	_mine("let_go", o, o.wrong)
	o.wrong = false
	return {"ok": true, "says": "Is that an apology? Say it again, for the video."}


func _mine(what: String, o: One, right: bool) -> Dictionary:
	var y := {"what": what, "who": o.id, "right": right, "t": t, "saw": [], "film": []}
	for x in people:
		if x != o and _free(x) and x.pos.distance_to(o.pos) < 8.0:
			y.saw.append(x.id)
			if x.films:
				y.film.append(x.id)
	yours.append(y)
	return y


## Something happens in front of them: see REACT. With a side, only that side hears it.
func happen(what: String, side := -1) -> void:
	if not REACT.has(what):
		push_error("Crowd does not know '%s'" % what)
		return
	for o in people:
		if here(o) and (side < 0 or o.side == side):
			o.anger = clampf(o.anger + REACT[what][o.side] * _rng.randf_range(0.5, 1.5), 0.0, 1.0)


# ---- for the rest of the game ----

## What anybody can see of each of them. Nothing in here gives away who did something.
func view() -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	for o in people:
		if o.doing != "gone":
			a.append({"id": o.id, "side": o.side, "name": o.name, "look": o.look, "mark": o.mark, "sign": o.sign, "child": o.child, "with": o.along, "pos": o.pos, "face": o.face, "doing": o.doing})
	return a


## A deed in the shape the shift uses. "truth" is not for the screen.
func situation(deed: int) -> Dictionary:
	var d := deeds[deed]
	var fight_: bool = d.kind == "fight"
	var who: Array = [d.by, d.to] if fight_ else d.stood.slice(0, 2) + [d.by]
	who.sort()
	return {"id": "protest_%s_%d" % [d.kind, d.id], "where": "protest", "when": d.t, "who": who,
		"see": "Two people grapple in the middle of the road." if fight_ else "A bottle flew. Three people stand where it came from.",
		"truth": {"by": d.by, "to": d.to, "hit": d.hit, "saw": d.saw.duplicate(), "stood": d.stood.duplicate(), "film": d.film.duplicate(true)},
		"answers": ANSWERS.duplicate(), "later": _later(d)}


func _later(d: Dictionary) -> Array:
	var a := []
	if yours.any(func(y: Dictionary) -> bool: return y.what == "grab" and not y.right and y.t >= d.t):
		a.append("wrong_one")
	if d.film.any(func(x: Dictionary) -> bool: return x.from == "after"):
		a.append("video_starts_late")
	if d.ended == "talk":
		a.append("talked_down")
	return a


## How it went, for the end of the shift.
func summary() -> Dictionary:
	return {"people": people.size(), "seconds": t, "deeds": deeds.size(), "talked": deeds.filter(func(d: Dictionary) -> bool: return d.ended == "talk").size(),
		"wrong": yours.filter(func(y: Dictionary) -> bool: return y.what == "grab" and not y.right).size(), "sees_you": [sees_you(0), sees_you(1)]}
