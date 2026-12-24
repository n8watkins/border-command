class_name Force
extends RefCounted
## What you do to someone with your own hands or with what you carry: anyone, at any time, not only when there is trouble.
## Nothing here is refused because it is unfair. It has consequences instead: the line backs away, someone films, the news comes,
## the public and Washington want to know why. There is no reward for any of it. No drawing here; see kit.gd.
## A child is never touched. With one at their hand, a grown-up can only be reached once the child stands a few steps aside.

## "level" is how much force it is, "far" how close you have to be, "down" how long they stay on the ground.
const HOW := {
	"grab": {"level": 1, "far": 2.0, "down": 0.0},
	"cuffs": {"level": 1, "far": 2.2, "down": 0.0},
	"spray": {"level": 2, "far": 3.6, "down": 7.0},
	"taser": {"level": 3, "far": 7.5, "down": 9.0},
}
## What force nobody can explain costs with the public and with Washington, by how much too much it was.
const COST := [[0.0, 0.0], [-1.2, 0.0], [-4.0, -1.0], [-9.0, -3.5]]
const RELOAD := 12.0
const HOLD := 25.0  # nobody lets themselves be held longer than this
const SULK := 4 * Border.HOUR  # how long an agent you hurt takes no orders
## Handcuffs, step by step, in seconds: they turn around, one wrist, the other wrist.
const TURN := 1.5
const FIRST := 2.9
const SECOND := 4.2
const DONE := 4.8
const GET_OUT := 1.2  # the car door, before that

var rng := RandomNumberGenerator.new()
var taser := 0.0  # seconds until yours can be used again
var held := {}  # who you hold by the arms: {"g", "i", "left"}
var cuffing := {}  # who you are putting in handcuffs: {"area", "tag", "i", "t", "stage"}
var shot := {}  # the last thing that happened, for the picture: {"n", "how", "tag", "i", "hit"}
var _n := 0


func _init(seed_ := 0) -> void:
	if seed_:
		rng.seed = seed_ * 977


static func child(tag: RefCounted, i: int) -> bool:
	return tag is Border.Group and i < tag.looks.size() and String(tag.looks[i]).begins_with("child")


static func where(tag: RefCounted, i: int) -> Vector2:
	if tag is Border.Agent:
		return tag.pos
	if tag.seat.has("each"):
		return tag.seat.each.call(i)
	return tag.seat.get("at", Border.beside(tag, i))


## The child of someone, when it stands right beside them. -1 when there is none.
static func own_child(tag: RefCounted) -> int:
	if not tag is Border.Group:
		return -1
	var i: int = tag.looks.find("child")
	if i < 0 or tag.wet and tag.wet.kin and tag.wet.kin.apart or tag.story and tag.story.away.has(i) and tag.story.away[i].at.distance_to(tag.pos) > 1.7:
		return -1
	return i


## Why it cannot be done this moment. Empty when it can. "The child first" means: ask the child to step aside.
func why_not(b: Border, area: String, tag: RefCounted, i: int, how: String) -> String:
	if child(tag, i):
		return "Never on a child"
	if tag is Border.Group:
		if tag.kind == "care" or tag.state in ["carer", "minded", "care"]:
			return "They are looking after a child"
		if tag.state in ["swim", "towed", "aboard"]:
			return "Get them out of the water first"
		if tag.seat.get("moving", false):
			return "The car is moving"
		if how != "cuffs" and tag.seat.get("inside", false):
			return "Ask them to step out first"
	if b.trouble.you_down > 0 or b.trouble.you_blind > 0 and how != "grab":
		return "Not right now"
	if how == "taser" and taser > 0:
		return "Loading, %d s" % ceili(taser)
	var at := where(tag, i)
	if b.player.distance_to(at) > HOW[how].far:
		return "Too far away"
	if own_child(tag) >= 0:
		return "The child first"
	if how in ["spray", "taser"]:
		var room := 4.0 if how == "spray" else 1.6
		for q: Border.Group in b.areas[area].groups:
			var k: int = q.looks.find("child")
			if k >= 0 and (q.story.away[k].at if q.story and q.story.away.has(k) else Border.beside(q, k)).distance_to(at) < room:
				return "Child too close"
		var run: Trouble.Scene = b.trouble.scenes.get(area)
		if run and run.kid != Vector2.INF and run.kid.distance_to(at) < room:  # one that ran off alone
			return "Child too close"
	if how == "cuffs":
		return _no_cuffs(b, area, tag)
	if how == "grab" and tag is Border.Group and tag.state == "custody":
		return "In handcuffs already"
	return ""


func _no_cuffs(b: Border, area: String, tag: RefCounted) -> String:
	if cuffing:
		return "One at a time"
	if tag is Border.Agent:
		return "They are down" if tag.floored > 0 else ""
	if tag.state == "runner":
		return "Stop them first"
	if tag.stun > 0:
		return "Let them get up first"
	if tag.wet and tag.wet.kin and tag.state == "ashore":
		return "Decide about the child first"
	return b.trouble.jail.why_not(b, area, tag, null, "doubt")


## How much force could be explained here, as a level.
func right(b: Border, tag: RefCounted) -> int:
	if tag is Border.Agent:
		return 0
	var did: Array = b.trouble.facts.get(tag.id, [])
	if "violence" in did and tag.state != "custody":
		return 2
	if tag.state == "runner":
		return 2 if tag.shouted > 1 else 1
	return 1 if not did.is_empty() else 0


# ---------------------------------------------------------------- doing it
## You use it on someone. Returns why not, or nothing when it happened. What came of it is in shot.
func use(b: Border, area: String, tag: RefCounted, i: int, how: String) -> String:
	var no := why_not(b, area, tag, i, how)
	if no:
		return no
	if how == "cuffs":
		_stop(tag)
		cuffing = {"area": area, "tag": tag, "i": i, "t": 0.0, "stage": "out" if tag is Border.Group and tag.seat else "turn"}
		return ""
	var a: Border.Area = b.areas[area]
	var over := maxi(0, HOW[how].level - right(b, tag))
	var hit: bool = rng.randf() < {"grab": 0.94, "spray": 0.88 if area == "tx" else 0.76, "taser": 0.92}[how]
	if how == "taser":
		taser = RELOAD
	_n += 1
	shot = {"n": _n, "how": how, "tag": tag, "i": i, "hit": hit}
	_price(b, a, tag, i, how, over)
	if how != "grab":
		_scare(b, a, where(tag, i), tag, how)
	if not hit:
		return ""
	if tag is Border.Agent:
		_agent(b, area, tag, how)
	elif how == "grab":
		_stop(tag)
		held = {"g": tag, "i": i, "left": HOLD}
		tag.acts[i] = {"act": "held", "left": HOLD}
	else:
		_down(b, a, tag, i, how)
	return ""


func _stop(tag: RefCounted) -> void:
	tag.talking = true


## On the ground for a while. Nobody bleeds and nobody dies; an old man is badly hurt.
func _down(b: Border, a: Border.Area, g: Border.Group, i: int, how: String) -> void:
	if held.get("g") == g:
		held = {}
	if cuffing.get("tag") == g:
		cuffing = {}
	g.talking = false
	if g.state == "runner":
		b.catch_(a, g, null)
	var sec: float = HOW[how].down
	if g.looks[i] == "elder":
		sec *= 2.0
		g.hurt = true
		b._note(a.key, "The older man is badly hurt. An ambulance takes him to the hospital.", -1)
		b.stakes.push(a.key, "hospitals", 5.0)
		b._mood(-3.0, -1.0)
	g.acts[i] = {"act": "shocked" if how == "taser" else "sprayed", "left": sec}
	g.stun = maxf(g.stun, sec)


func _agent(b: Border, area: String, g: Border.Agent, how: String) -> void:
	g.talking = false
	_angry(b, g, 0.25 if how == "grab" else 1.0)
	if how == "grab":
		b._note(area, "%s pulls loose. \"Chief, what are you doing?\"" % g.name, -1)
	else:
		g.floored = HOW[how].down + 3.0
		g.busy = "sprayed" if how == "spray" else "shocked"
		b._note(area, "You put your own agent on the ground. %s takes no orders from you for a while." % g.name, -1)


func _angry(b: Border, g: Border.Agent, much: float) -> void:
	b._drop(g)
	g.order = "off"
	g.sulk = b.clock + SULK * much


## Trust, the record and the news.
func _price(b: Border, a: Border.Area, tag: RefCounted, i: int, how: String, over: int) -> void:
	var t := b.trouble
	t.day[a.key].force += 1
	var it := "one of your own agents" if tag is Border.Agent else ("a reporter" if tag.kind == "press" else ("someone in handcuffs" if tag.state == "custody" else ("someone who ran" if tag.state == "runner" else ("someone in a car" if tag.seat else ("someone in line" if tag.state in ["line", "check"] else "someone at the border")))))
	var text: String = {"grab": "You grabbed %s", "spray": "You used pepper spray on %s", "taser": "You used a taser on %s"}[how] % it
	if over:
		t.day[a.key].much += 1
		text += [", before anyone tried talking", ", for no reason anyone could see", ", who had done nothing"][over - 1]
	text += "."
	t.tape.append({"day": b.day, "hour": b.hour(), "area": a.key, "text": text, "over": over, "you": true})
	b._mood(COST[over][0], COST[over][1])
	if tag is Border.Agent and how != "grab":
		b._mood(0.0, -4.0)
	if over < 2:
		return
	b.stakes.push(a.key, "media", 7.0 * (over - 1))
	b.stakes._say(b, a.key, "Bodycam", text, -1)
	b.checks._later(b, a.key, "Washington", "They want to know why you used %s on %s. In writing." % ["a taser" if how == "taser" else "pepper spray", it], -1, 0.0, -1.5 * (over - 1))
	if a.press:  # they were there, and now that is the story
		a.story = "force"
	else:
		a.press_wait = 0.0
		b.newsroom._quiet = minf(b.newsroom._quiet, b.clock)
		b.newsroom.visits = mini(b.newsroom.visits, Newsroom.VISITS - 1)
		b._call_press(a, "force")


## The people around step back. Some have seen enough and leave, and somebody holds up a phone.
func _scare(b: Border, a: Border.Area, at: Vector2, who: RefCounted, how: String) -> void:
	var gone := 0
	var filmed := false
	for g: Border.Group in a.groups.duplicate():
		var off := g.pos - at
		if g == who or not g.state in ["line", "coming", "check"] or off.length() > (11.0 if how == "taser" else 7.0) or g.talking:
			continue
		g.flinch = (off.normalized() if off.length() > 0.1 else Vector2(1, 0)) * Vector2(1.4, 0.5) * (1.2 if off.length() < 5.0 else 0.6)
		g.flinched = rng.randf_range(9.0, 16.0)
		if not filmed and g.looks[0] in ["youth", "worker"] and not Trouble.child(g):
			filmed = true
			g.acts[0] = {"act": "film", "left": 11.0}
			b.checks._later(b, a.key, "News", "A phone video from the line in %s is everywhere tonight." % Border.TOWNS[a.key], -1, -2.5, 0.0)
		elif g.state == "line" and rng.randf() < (0.16 if how == "taser" else 0.07):
			gone += 1
			g.state = "leaving"
			g.verdict = "left"
			if g.car:
				b.cars.settle(b, g, "back")
			else:
				b._send(g, [g.pos + Vector2(1, -3), Vector2(30, -1), Border.COME[a.key]])
	if gone:
		b._note(a.key, "%s left the line after what they saw." % ("Somebody" if gone == 1 else "%d groups" % gone), -1)


## You take your hands off them.
func let_go() -> void:
	if held:
		held.g.acts.erase(held.i)
		held.g.talking = false
		held = {}


## Someone in a scene whom you already hold by the arms.
func cuff_held(s: Trouble.Scene, i: int) -> void:
	cuffing = {"area": s.area, "tag": s.who[i], "i": 0, "t": TURN - 0.5, "stage": "turn", "scene": s}


func stop_cuffing() -> void:
	if cuffing:
		cuffing.tag.talking = false
		if cuffing.tag is Border.Group:
			cuffing.tag.acts.erase(cuffing.i)
		cuffing = {}


# ---------------------------------------------------------------- time going on
func step(b: Border, dt: float) -> void:
	taser = maxf(0.0, taser - dt)
	if held:
		held.left -= dt
		if held.left <= 0 or b.player_area == "" or b.player.distance_to(where(held.g, held.i)) > 2.9:
			let_go()
	if cuffing:
		_cuff(b, dt)


## They turn around, one wrist, then the other. Walk off before that and nothing has happened.
func _cuff(b: Border, dt: float) -> void:
	var c := cuffing
	var tag: RefCounted = c.tag
	if b.player_area != c.area or b.player.distance_to(where(tag, c.i)) > 3.6 or b.trouble.you_down > 0:
		stop_cuffing()
		return
	c.t += dt
	if c.stage == "out":  # out of the car first; whoever moves the car opens the door in seat.leave
		if tag.seat.has("leave") and not c.has("asked"):
			c.asked = true
			tag.seat.leave.call()
		if tag.seat.is_empty():  # whoever moves the car has let them out
			c.stage = "turn"
			c.t = 0.0
			return
		tag.seat["open"] = clampf(c.t / GET_OUT, 0.0, 1.0)
		if c.t < GET_OUT:
			return
		var d: Vector2 = tag.seat.get("door", tag.pos) - where(tag, c.i)
		tag.seat["at"] = where(tag, c.i) + d.normalized() * minf(dt * 1.0, d.length())
		tag.seat["up"] = true  # on their feet beside it
		if d.length() < 0.05:
			tag.pos = tag.seat.at
			tag.seat = {}
			tag.path.clear()
			c.stage = "turn"
			c.t = 0.0
		return
	if c.has("scene"):
		c.scene.t = 0.0  # it waits for you
		if c.scene.stage != "held":
			cuffing = {}
			return
	if c.t < DONE:
		return
	cuffing = {}
	tag.talking = false
	if c.has("scene"):
		b.trouble.decide(b, c.scene, "jail")
		b.trouble.jail.lead(b, tag)
		return
	if tag is Border.Agent:
		_angry(b, tag, 1.0)
		tag.floored = 14.0
		tag.busy = "cuffed"
		b._note(c.area, "You put your own agent in handcuffs. Washington had them taken off again within the minute.", -1)
		b._mood(-3.0, -5.0)
		return
	tag.acts.erase(c.i)
	detain(b, c.area, tag, c.i)


## The handcuffs are on. Returns the group of that one person, who is now in custody, and yours to walk to the jail.
func detain(b: Border, area: String, g: Border.Group, i: int) -> Border.Group:
	var a: Border.Area = b.areas[area]
	var why := "violence" if "violence" in b.trouble.facts.get(g.id, []) else ("false_papers" if g.file and g.file.shown else ("refused_order" if not b.trouble.facts.get(g.id, []).is_empty() else "doubt"))
	var press := g.kind == "press"
	if g.looks.size() > 2:  # before they are two groups
		Truth.judge(b, area, g, "detain")
	var one := b.stories.single(b, a, g, i)
	if b.trouble.arrest(b, area, one, null, why):
		return null
	b.trouble.jail.lead(b, one)
	if press:
		b._note(area, "You detained a reporter.", -1)
		b._mood(-7.0, -2.0)
		b.stakes.push(area, "media", 18.0)
	return one


## Whoever is on the ground gets up again. Called for each group with stun left, from border.gd.
func rise(b: Border, a: Border.Area, g: Border.Group, dt: float) -> void:
	g.stun -= dt
	g.speed = 0
	if g.stun > 0:
		return
	b.stories.back(g)
	if g.hurt and g.state != "custody":
		b.cars.abandon(g)
		g.state = "leaving"
		g.verdict = "hospital"
		b._send(g, b._through(g, [Vector2(-9.5, 4), Vector2(-9.5, 70)]))
	elif g.state == "line" and rng.randf() < 0.3:
		g.state = "leaving"
		g.verdict = "left"
		if g.car:
			b.cars.settle(b, g, "back")
		else:
			b._send(g, [g.pos + Vector2(1, -3), Vector2(30, -1), Border.COME[a.key]])
