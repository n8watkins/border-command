class_name Trouble
extends RefCounted
## Scenes at the line: people who cut in, argue, film, fight, run, or only look as if they do.
## You judge whether it is a problem and what to do about it; where you are not, the agents do. No drawing here; see scenes.gd.
## Nobody has a gun. Force is never possible on a child: every use of it goes through why_not(), and again through _land().

## What you can do about someone. "level" is how much force it is, "far" how close you have to be, "time" how long it takes.
const HOW := {
	"talk": {"name": "Talk them down", "level": 0, "far": 4.5, "time": 3.2},
	"grab": {"name": "Grab and hold", "level": 1, "far": 2.0, "time": 1.0},
	"spray": {"name": "Pepper spray", "level": 2, "far": 3.6, "time": 0.8},
	"taser": {"name": "Taser", "level": 3, "far": 7.5, "time": 0.5},
}
const FORCE := ["grab", "spray", "taser"]
const SHOUT := 14.0  # how far a runner hears you
const RELOAD := 12.0  # seconds before a taser can be used again
## Your rule for when agents may use force.
const RULES := ["calm", "fair", "hard"]
const RULE_NAMES := {"calm": "Words only", "fair": "Words first", "hard": "Force first"}
const LEAVE := 0.3  # what agents do on their own weighs this much against what you do yourself

## "men": how many people it takes, and whether they have to be men. "last": how long it goes on when nobody comes.
## Each kind can be nothing ("fine") or a real problem ("bad"): "see" is what you notice when you look, "say" what they answer,
## "was" how you hear about it afterwards. "it" is how the camera report puts it.
const KINDS := {
	"jump": {"title": "Someone went to the front of the line", "tag": "Cutting in line", "cast": 1, "men": false, "it": "someone who cut in line",
		"fine": {"last": 26.0, "see": "The people behind wave them on. Nobody minds.", "say": "I only went for water. That is my place, ask anyone.", "was": "They only went back to their own place."},
		"bad": {"last": 42.0, "see": "Walked past everyone. The people behind are getting angry.", "say": "I have waited all day. I am not going back there.", "was": "They had cut in front of everyone."}},
	"argue": {"title": "Two men argue over a place in line", "tag": "Argument", "cast": 2, "men": true, "it": "a man in an argument",
		"fine": {"last": 28.0, "see": "Loud, but the hands stay down and one of them is smiling.", "say": "He is my cousin. We always talk like this!", "was": "They were cousins. That is how they talk."},
		"bad": {"last": 50.0, "see": "Chest to chest. One of them has closed his fists.", "say": "He took my place. He moves, or I move him.", "was": "They were about to hit each other."}},
	"film": {"title": "Someone films your agents", "tag": "Filming", "cast": 1, "men": false, "it": "someone who was filming",
		"fine": {"last": 46.0, "see": "The phone points at your agents, from a few steps away. That is allowed.", "say": "I am allowed to film. People should see this place.", "was": "Filming is allowed. Nothing else was going on."},
		"bad": {"last": 40.0, "see": "The phone points down, at the papers other people are holding.", "say": "It is nothing. Just pictures.", "was": "The phone was full of pictures of other people's passports."}},
	"fight": {"title": "Two men are grappling", "tag": "Scuffle", "cast": 2, "men": true, "it": "a man in a scuffle",
		"fine": {"last": 24.0, "see": "They push each other around, but both of them are laughing.", "say": "My brother! Two years I did not see him!", "was": "They were brothers who had not met in two years."},
		"bad": {"last": 36.0, "see": "Both of them mean it. One is losing his footing.", "say": "He had his hand in my bag!", "was": "One had reached into the other's bag."}},
	"run": {"title": "Someone runs for the gate", "tag": "Running for the gate", "cast": 1, "men": false, "it": "someone who ran for the gate",
		"fine": {"last": 40.0, "see": "Eyes on the ground, chasing sheets of paper in the wind.", "say": "My papers! The wind took my papers!", "was": "They were only chasing papers in the wind."},
		"bad": {"last": 60.0, "see": "Looks back at your agents and runs faster.", "say": "Please. I cannot go back.", "was": "They were trying to get past the check."}},
	"refuse": {"title": "Someone sat down and will not move", "tag": "Will not move", "cast": 1, "men": false, "it": "someone sitting on the ground",
		"fine": {"last": 52.0, "see": "Gray in the face, and an empty water bottle.", "say": "I cannot get up. My legs...", "was": "They were too weak to stand and needed water."},
		"bad": {"last": 64.0, "see": "Wide awake, and right where everyone has to walk.", "say": "I stay here until somebody lets me in.", "was": "They were blocking the way in on purpose."}},
	"alarm": {"title": "Someone shouts: he has a knife!", "tag": "\"He has a knife!\"", "cast": 2, "men": false, "it": "a man someone had pointed at",
		"fine": {"last": 30.0, "see": "The thing in his hand is a water bottle.", "say": "This? This is my water bottle.", "was": "It was a water bottle."},
		"bad": {"last": 44.0, "see": "A folding knife, closed, held low against his leg.", "say": "It is for fruit. Only for fruit.", "was": "It was a knife, and it is in a locker now."}},
	"child": {"title": "A child runs to the gate", "tag": "Child running", "cast": 1, "men": false, "it": "a child",
		"fine": {"last": 40.0, "see": "A small child, and a mother hurrying after.", "say": "I am sorry! There was a dog, and the little one just ran.", "was": "The child is back with the mother."}},
	"shove": {"title": "Someone gets rough with an agent", "tag": "Rough with an agent", "cast": 1, "men": true, "it": "a man who had pushed an agent",
		"fine": {"last": 20.0, "see": "He tripped, and is holding on to your agent.", "say": "Sorry, sorry! I lost my step.", "was": "He had only tripped."},
		"bad": {"last": 44.0, "see": "He pushes your agent away with both hands.", "say": "Do not touch me! Do not touch me!", "was": "He had knocked an agent down."}},
}
## What people tell only you, when you go there and ask: the story behind it, and what knowing it does for the area.
const MORE := {
	"jump": {"fine": ["The water stand is empty on that side. People leave the line all day to find some.", "water"], "bad": ["A man back there sells places in line. I paid him for the front.", "calm"]},
	"argue": {"fine": ["We argue about who stays behind if only one of us gets in.", "word"], "bad": ["Somebody gave us both the same number and told us to settle it.", "calm"]},
	"film": {"fine": ["My sister wants to come next month. I want her to see that it is safe here.", "word"], "bad": ["A man on the road pays for pictures of passports. He is there every day.", "calm"]},
	"fight": {"fine": ["Our mother is in this line. She has had no water since morning.", "water"], "bad": ["There are more like him in the line. They go through people's bags.", "calm"]},
	"run": {"fine": ["This is my daughter's hospital record. Without it nobody will treat her.", "word"], "bad": ["They told us on the bus that the gate shuts tonight for good.", "calm"]},
	"refuse": {"fine": ["There is no shade back there. More of them are close to falling over.", "water"], "bad": ["My wife went in yesterday, and nobody will tell me where she is.", "word"]},
	"alarm": {"fine": ["He shouts because he is afraid. He was robbed on the road last night.", "word"], "bad": ["The road here is not safe at night. Others carry something, too.", "calm"]},
	"child": {"fine": ["She saw the uniform and thought it was her father coming.", "word"], "bad": ["She saw the uniform and thought it was her father coming.", "word"]},
	"shove": {"fine": ["I have not eaten in two days. I only got dizzy.", "water"], "bad": ["The last man in a uniform took all my money.", "word"]},
}
const HELPS := {"water": "Because you asked, water goes down the whole line.", "calm": "Because you asked, you could warn the line. It stays quieter for a while.", "word": "Because you asked, the story gets around, and the town hears it."}
const WAIT := 20.0  # seconds your agents leave it to you once you are there, unless someone is getting hurt
const APART := 3 * Border.HOUR  # the same kind of trouble never comes twice within this, in any area
const STRONG := {"worker": 0.8, "youth": 0.55, "mother": 0.3, "elder": 0.1}
const OUT := [Vector2(1.5, -0.3), Vector2(1.5, -2.4)]  # from the line, around the end of the rail
const TAKE := 3.0  # seconds agents hold someone before they decide


class Scene:
	var id := 0
	var kind := ""
	var area := ""
	var fine := false  # nothing wrong, whatever it looks like
	var stage := "gather"  # gather, on, held, done
	var t := 0.0  # seconds in this stage
	var heat := 0  # 0 calm, 1 words, 2 hands, 3 someone is getting hurt
	var worst := 0
	var temper := 0.5
	var who: Array[Border.Group] = []
	var act: Array[String] = []  # what each of them is doing, for the drawing
	var spot := Vector2(5.0, -4.7)
	var turn := 0.0
	var seen := false  # you or an agent had a good look
	var asked := false
	var eyes := 0.0
	var tried := {}
	var doing := {}  # what is being done right now: {"how", "i", "by", "left", "order"}
	var hold := -1
	var by: Border.Agent  # who holds them; null is you
	var yours := 0.0  # seconds the agents still leave it to you
	var claimed := false  # you came, and they have made room for you once
	var heard := false  # you asked in person, and know the story behind it
	var failed := false  # a real problem nobody stopped
	var told := false  # how it ended has been said
	var mine := false  # you did something here
	var sent: Border.Agent  # the agent you sent, and what for
	var sent_how := ""
	var victim: Border.Agent
	var kid := Vector2.INF  # where the child is, when it ran off alone
	var kid_way := Vector2(-1, 0)
	var kid_speed := 0.0
	var shot := {}  # the last use of force: {"n", "how", "i", "by", "hit"}
	var said := {}  # the last thing one of them said: {"n", "i", "text"}
	var taser := 0.0

	func info() -> Dictionary:
		return Trouble.KINDS[kind]["fine" if fine else "bad"]

	## The story behind it, and what knowing it does.
	func more() -> Array:
		return Trouble.MORE[kind]["fine" if fine else "bad"]

	func title() -> String:
		return Trouble.KINDS[kind].title

	func middle() -> Vector2:
		if kid != Vector2.INF:
			return kid
		if hold >= 0:
			return who[hold].pos
		var m := Vector2.ZERO
		for g in who:
			m += g.pos / who.size()
		return m


var rule := "fair"
var scenes := {}  # area -> Scene
var tape: Array[Dictionary] = []  # every use of force, and every time nobody stepped in: what the cameras have
var day := {}  # area -> what today's scenes came to
var you_down := 0.0  # seconds until you are back on your feet
var you_blind := 0.0
var news := {}  # how the last scene of an area ended: area -> {"n", "text", "tone"}
var jail := Jail.new()
var facts := {}  # id of a Group -> what they really did, as reasons from Jail.WHY
var on := true  # the tests of other rules can do without
var _rng := {}
var _next := {}
var _deck := {}
var _last := {}  # kind -> when it was last going on, in any area
var _now := 0.0
var _n := 0


func _init(seed_ := 0) -> void:
	for k: String in Border.AREAS:
		var r := RandomNumberGenerator.new()  # its own, so scenes do not change who comes to the border
		if seed_:
			r.seed = seed_ * 31 + Border.AREAS.find(k) * 7 + 3
		else:
			r.randomize()
		_rng[k] = r
		_next[k] = r.randf_range(40, 90)
		_deck[k] = []
	_wipe()


func _wipe() -> void:
	for k: String in Border.AREAS:
		day[k] = {"scenes": 0, "words": 0, "force": 0, "much": 0, "little": 0, "jailed": 0, "wrong": 0, "heard": 0}


# ---------------------------------------------------------------- asking about it
static func child(g: Border.Group) -> bool:
	return g.looks.any(func(l: String) -> bool: return l.begins_with("child"))


## The scene someone is part of, if any.
func of(g: Border.Group) -> Scene:
	for k: String in scenes:
		if g in scenes[k].who:
			return scenes[k]
	return null


## The scene of an area, once there is something to see.
func here(k: String) -> Scene:
	var s: Scene = scenes.get(k)
	return s if s and s.stage in ["on", "held"] else null


## Why this cannot be done to this person right now. Empty when it can. by is null for yourself.
func why_not(b: Border, s: Scene, how: String, i: int, by: Border.Agent = null) -> String:
	var g := s.who[i]
	if how in FORCE and child(g):
		return "Never on a child"
	if s.stage != "on":
		return "It is over"
	if by == null and (b.player_area != s.area or you_down > 0 or you_blind > 0):
		return "Not right now"
	if by and by.floored > 0:
		return "%s is down" % by.name
	if s.doing and (by or s.doing.by == null):  # you may always step in front of an agent
		return "Wait"
	if how in ["spray", "taser"]:
		for q in b.areas[s.area].groups:
			if child(q) and q.pos.distance_to(g.pos) < (4.0 if how == "spray" else 1.6):
				return "Child too close"
	if how == "taser" and s.taser > 0:
		return "Loading, %d s" % ceili(s.taser)
	var d := (b.player if by == null else by.pos).distance_to(s.kid if s.kid != Vector2.INF else g.pos)
	if d > reach(s, how, i):
		return "Too far away"
	return ""


func reach(s: Scene, how: String, i: int) -> float:
	return SHOUT if how == "talk" and (s.act[i] == "run" or s.kind == "child") else float(HOW[how].far)


## How likely it is to work, 0 to 1.
func chance(b: Border, s: Scene, how: String, i: int, by: Border.Agent = null) -> float:
	if s.fine:
		return 1.0
	var g := s.who[i]
	var running := s.act[i] == "run"
	match how:
		"talk":
			var c := 0.86 - 0.24 * s.heat - 0.3 * s.temper + (0.14 if s.asked else 0.0) + (0.08 if s.seen else 0.0) + (0.12 if s.heard and by == null else 0.0)
			return clampf(c * (0.6 if running else 1.0), 0.05, 0.95)
		"grab":
			var help: bool = b.areas[s.area].agents.any(func(o: Border.Agent) -> bool: return o != by and o != b.driven and o.floored <= 0 and o.pos.distance_to(g.pos) < 3.5)
			return clampf(0.95 - 0.4 * STRONG.get(g.looks[0], 0.5) - 0.1 * maxi(0, s.heat - 1) + (0.2 if help else 0.0), 0.1, 0.95)
		"spray":  # the wind off the water carries it away
			return (0.88 if s.area == "tx" else 0.76) * (0.75 if running else 1.0)
	return 0.92 * (0.8 if running else 1.0)


## The most force that is right at this moment, as a level.
func right(s: Scene, i: int) -> int:
	if child(s.who[i]):
		return 0
	if s.fine:
		return 1 if s.heat >= 2 else 0
	match s.heat:
		0, 1:
			return 1 if s.tried.has("talk") or s.act[i] == "run" else 0
		2:
			return 2 if s.tried.has("talk") or s.tried.has("grab") else 1
	return 3


# ---------------------------------------------------------------- what you and the agents do
## Start doing something to person i. Returns why it was refused, or nothing. by is null for yourself.
func act(b: Border, s: Scene, how: String, i := 0, by: Border.Agent = null, order := false) -> String:
	var no := why_not(b, s, how, i, by)
	if no:
		return no
	s.doing = {"how": how, "i": i, "by": by, "left": HOW[how].time, "order": order}
	if by == null or order:
		s.mine = true
	if by == null:
		s.yours = maxf(s.yours, 12.0)
	return ""


## Ask what is going on. They say their side of it, which is not always the truth.
func ask(b: Border, s: Scene, by: Border.Agent = null) -> void:
	if s.stage != "on":
		return
	s.asked = true
	if by == null:
		s.yours = maxf(s.yours, 14.0)
		s.heard = true
	_says(s, 0, s.info().say + (" " + s.more()[0] if by == null else ""))


## You have come to deal with it yourself. Your agents hold back for a while, unless someone is getting hurt.
func claim(s: Scene) -> void:
	s.claimed = true
	s.yours = maxf(s.yours, WAIT)
	s.sent = null
	if s.doing and s.doing.by and s.heat < 3:
		s.doing = {}


## You say it is fine and walk on.
func leave(b: Border, s: Scene) -> void:
	if s.stage != "on":
		return
	s.mine = true
	if s.fine:
		_end(b, s, "right")
	elif s.kind in ["argue", "fight"] and s.heat < 3:  # it is not fine, and soon everyone can see that
		s.yours = 0.0
		s.t = maxf(s.t, 17.0)
		s.tried["left"] = true
	else:
		_end(b, s, "missed")


## Someone from above goes there: an agent you picked, or the nearest one.
func send(b: Border, s: Scene, who: Border.Agent, how: String) -> Border.Agent:
	if how in FORCE and s.who.any(func(g: Border.Group) -> bool: return child(g)):
		return null
	var a: Border.Area = b.areas[s.area]
	if not who or who == b.driven:
		var far := func(g: Border.Agent) -> float: return g.pos.distance_to(s.middle()) + (1000.0 if g.task in Sea.JOBS else 0.0)  # not from the water, if anyone else can
		for g in a.agents:
			if g != b.driven and g.floored <= 0 and g.order != "off" and (not who or who == b.driven or far.call(g) < far.call(who)):
				who = g
	if not who or who == b.driven or who.order == "off":
		return null
	s.sent = who
	s.sent_how = how
	s.mine = true
	b._assign(a)
	return who


## Handcuffs on, and off to the area's jail. The one way to detain someone, for any part of the game.
## b: the border. area: "ca", "tx" or "fl". g: who. by: the agent who does it, or null for yourself.
## why: one of Jail.WHY ("false_papers", "violence", "refused_order"). order: you said so from above, so nobody has to stand there yet.
## Returns why it was refused, or nothing when they are in handcuffs. A free agent then walks them to a cell.
## Someone with a child can be arrested, the child never: a care worker stays with it.
func arrest(b: Border, area: String, g: Border.Group, by: Border.Agent, why: String, order := false) -> String:
	var no := jail.why_not(b, area, g, by, why, order)
	if no:
		return no
	var s := of(g)
	if s:
		_blame(s)
	jail.take(b, area, g, by, why, proof(g, why), by == null or order)
	if by == null or order:
		Truth.judge(b, area, g, "detain")
	if s:
		s.act.remove_at(s.who.find(g))
		s.who.erase(g)
		s.hold = -1
		_close(b, s)
	return ""


## Is there really something against them? Nothing on screen may say so before the jail has looked into it.
func proof(g: Border.Group, why: String) -> bool:
	var did: Array = facts.get(g.id, [])
	match why:
		"false_papers":
			return g.papers == "forged" or not g.honest
		"refused_order":  # whoever was violent did not listen either
			return not did.is_empty()
		"doubt":  # anything at all
			return not did.is_empty() or g.papers == "forged" or g.papers != "none" and not g.honest or g.story != null and g.story.lie
	return why in did


## Remember what someone did. Other parts of the game may add to it.
func blame(g: Border.Group, why: String) -> void:
	if not why in facts.get_or_add(g.id, []):
		facts[g.id].append(why)


func _blame(s: Scene) -> void:
	if s.fine:
		return
	for g in s.who:
		blame(g, reason(s))


## What someone in this scene would be detained for.
func reason(s: Scene) -> String:
	return "violence" if s.worst >= 2 or s.kind == "alarm" else "refused_order"


## What happens to the person who was stopped: line, process, back or jail.
func decide(b: Border, s: Scene, what: String, by_you := true) -> void:
	if s.stage != "held":
		return
	var g := s.who[s.hold]
	var a: Border.Area = b.areas[s.area]
	if what == "jail":
		arrest(b, s.area, g, s.by, reason(s), by_you)
		return
	var rough := s.worst >= 2 or s.kind == "alarm"
	if by_you:
		if what == "back" and (s.fine or not rough):
			_feel(b, s, -0.8, 0.2)
		elif what == "line" and rough and not s.fine:
			_feel(b, s, 0.1, -0.6)
		elif what == "back":
			_feel(b, s, 0.0, 0.5)
	s.who.erase(g)
	s.act.remove_at(s.hold)
	s.hold = -1
	match what:
		"line":
			_release(g, a)
		"process":
			b._settle(a, g, "process", by_you)
			if not g.car and g.pos.x > 0 and g.pos.y < -1.2:
				g.path.push_front(OUT[1])
		"back":
			g.state = "leaving"
			g.verdict = "back"
			a.count.back += 1
			b.stakes.count("back")
			if g.car:
				b.cars.settle(b, g, "back")
			else:
				b._send(g, ([Vector2(-1.5, 0)] if g.pos.x < 0 else []) + [Vector2(2.6, -2.6), Vector2(20, -5), Vector2(30, -1), Border.COME[a.key]])
	_close(b, s)


# ---------------------------------------------------------------- time going on
func step(b: Border, dt: float) -> void:
	you_down = maxf(0.0, you_down - dt)
	you_blind = maxf(0.0, you_blind - dt)
	_now = b.clock
	jail.step(b, dt)
	if not on:
		return
	for k: String in Border.AREAS:
		var s: Scene = scenes.get(k)
		if s:
			_scene(b, b.areas[k], s, dt)
			continue
		_next[k] -= dt
		if _next[k] <= 0 and not _pick(b, k):
			_next[k] = 4.0


## Takes the next kind there are people for. Every kind comes up once before any comes again.
func _pick(b: Border, k: String) -> bool:
	if _deck[k].is_empty():
		var d := KINDS.keys()
		for i in range(d.size() - 1, 0, -1):
			var j: int = _rng[k].randi() % (i + 1)
			var x: String = d[i]
			d[i] = d[j]
			d[j] = x
		_deck[k] = d
	for kind: String in _deck[k]:
		if scenes.values().any(func(o: Scene) -> bool: return o.kind == kind) or b.clock - _last.get(kind, -INF) < APART:
			continue
		if start(b, k, kind, _rng[k].randf() < 0.45):
			_deck[k].erase(kind)
			return true
	return false


## Who could play a part in this. Only people in line or almost there, and nobody you are talking to.
func _cast(a: Border.Area, kind: String) -> Array[Border.Group]:
	var out: Array[Border.Group] = []
	var l := a.line()
	l.sort_custom(func(x: Border.Group, y: Border.Group) -> bool: return x.place < y.place)
	for g in l:
		if g.talking or g.pos.x < 1.5 or child(g) != (kind == "child"):
			continue
		if child(g) and g.wet:  # their child came out of the water today, and it may not be their child
			continue
		var man: bool = g.looks[0] != "mother"
		if not man and (KINDS[kind].men or kind == "alarm" and out.is_empty()):
			continue
		if kind == "jump" and (g == l[0] or g.car):  # nobody jumps a queue of cars
			continue
		out.append(g)
	if kind == "jump" and out:
		out = [out[-1]] as Array[Border.Group]
	return out.slice(0, KINDS[kind].cast) if out.size() >= KINDS[kind].cast else ([] as Array[Border.Group])


## Starts a scene, if the right people are there.
func start(b: Border, k: String, kind: String, fine: bool) -> bool:
	var a: Border.Area = b.areas[k]
	var cast := _cast(a, kind)
	if scenes.has(k) or cast.is_empty():
		return false
	var s := Scene.new()
	_n += 1
	s.id = _n
	s.kind = kind
	s.area = k
	s.fine = fine or kind == "child"
	s.temper = _rng[k].randf()
	s.spot = Vector2(_rng[k].randf_range(4.0, 6.0), -4.7)
	if kind == "shove":
		s.victim = _free(b, a, s.spot)
		if not s.victim:
			return false
	s.who = cast
	for i in cast.size():
		s.act.append("walk")
		cast[i].state = "trouble"
		cast[i].lane = -1
		cast[i].t = 0
		var by_car := cast[i].car != null
		b.cars.step_out(cast[i])  # straight there between the cars, or around the rail
		b._send(cast[i], ([] if by_car else OUT) + [_mark(s, i)])
	scenes[k] = s
	match kind:
		"jump":
			b._send(cast[0], [Vector2(cast[0].pos.x, 0.95), _mark(s, 0)])
		"run":
			s.act[0] = "run"
			var way := [Vector2(1.0, 0.2), Vector2(-3.0, 0.1), Vector2(-7.6, 1.2)]
			if not s.fine:
				way += [Vector2(-9.5, 6), Vector2(-9.5, 60)]
			b._send(cast[0], way if a.open else [Vector2(1.3, 0.4)])
			_begin(b, s)
		"child":
			s.kid = cast[0].pos + Vector2(-0.3, 0.6)
			s.act[0] = "after"
			b._send(cast[0], [Vector2(1.0, 0.2), Vector2(-3.0, 0.1), Vector2(-6.6, 1.6)] if a.open else [Vector2(1.6, 0.4)])
			_begin(b, s)
	return true


## The agent who gets into it: whoever is least needed elsewhere.
func _free(b: Border, a: Border.Area, at: Vector2) -> Border.Agent:
	var best: Border.Agent
	var top := INF
	for g in a.agents:
		if g == b.driven or g.order != "auto" or g.floored > 0 or g.task in Sea.JOBS:
			continue
		var far: float = g.pos.distance_to(at) + {"gate": 14.0, "help": 10.0, "chase": 30.0}.get(g.task, 0.0)
		if far < top:
			top = far
			best = g
	return best


## Where person i stands in the scene.
func _mark(s: Scene, i: int) -> Vector2:
	match s.kind:
		"jump":
			return Vector2(2.1, 1.0)
		"refuse":
			return Vector2(1.9, -2.0)
		"film":
			return Vector2(3.4, -3.9)
		"alarm":
			return s.spot + (Vector2(0, -0.3) if i == 0 else Vector2(2.7, 0.5))
	return s.spot + Vector2(0.45 if i == 0 else -0.45, 0)


func _begin(b: Border, s: Scene) -> void:
	s.stage = "on"
	s.t = 0
	day[s.area].scenes += 1
	match s.kind:
		"jump", "film":
			s.act[0] = "stand" if s.kind == "jump" else "film"
		"argue":
			s.act = ["argue", "argue"] as Array[String]
			s.heat = 1
		"fight":
			s.act = ["grapple", "grapple"] as Array[String]
			s.heat = 2
		"run":
			s.heat = 1
		"refuse":
			s.act[0] = "sit"
		"alarm":
			s.act = ["thing", "point"] as Array[String]
			s.heat = 1
			_says(s, 1, "He has a knife! That one! He has a knife!")
		"shove":
			s.act[0] = "grapple"
			s.heat = 1 if s.fine else 2
	s.worst = s.heat
	if s.heat >= 2 or s.kind == "alarm":
		b._note(s.area, KINDS[s.kind].title.trim_suffix("!") + ".", 0)
	b.happened.emit(s.area, "trouble", s.who[0])


func _scene(b: Border, a: Border.Area, s: Scene, dt: float) -> void:
	s.t += dt
	s.yours = maxf(0.0, s.yours - dt)
	s.taser = maxf(0.0, s.taser - dt)
	var near := b.player_area == s.area and b.player.distance_to(s.middle()) < 14.0
	if s.stage == "gather":
		var there: bool = s.who.all(func(g: Border.Group) -> bool: return g.path.is_empty())
		if s.kind == "shove":
			there = there and s.victim.pos.distance_to(s.spot + Vector2(-0.4, 0)) < 0.5
		if there:
			_begin(b, s)
		elif s.t > 40:  # someone could not get there
			for g in s.who:
				_release(g, a)
			_close(b, s)
		return
	# you walked up to it, and are not in the middle of talking to someone else
	if near and not s.claimed and not a.groups.any(func(g: Border.Group) -> bool: return g.talking):
		claim(s)
	# a good look: from close by, with your eyes on it
	if near and not s.seen and b.player.distance_to(s.middle()) < 9.0 and b.player_face.dot((s.middle() - b.player).normalized()) > 0.8:
		s.eyes += dt
		s.seen = s.eyes > 2.5
	if s.stage == "held":
		# whoever you stopped waits for you, unless you walk off
		if s.t > TAKE and (s.yours <= 0 if s.by else (not near or s.t > 25.0)):
			var rough := s.worst >= 2 and not s.fine
			var no := jail.why_not(b, s.area, s.who[s.hold], s.by, reason(s)) if rough and s.by else "Nobody there"
			decide(b, s, ("back" if no else "jail") if rough else "line", false)
		return
	if s.doing:
		s.doing.left -= dt
		if s.doing.left <= 0:
			var d := s.doing
			s.doing = {}
			_land(b, a, s, d.how, d.i, d.by, d.order)
		return
	_grow(b, a, s, dt, near and s.yours > 0)


## What becomes of it as long as nobody does anything. While it is yours it does not end by itself under your eyes.
func _grow(b: Border, a: Border.Area, s: Scene, dt: float, yours: bool) -> void:
	var was := s.heat
	if s.kind == "child":
		_child(b, a, s, dt, yours)
		if s.stage != "on":
			return
	elif s.kind == "run" and s.act[0] == "run" and s.who[0].path.is_empty():
		if s.fine:
			s.act[0] = "crouch"
			s.t = 28.0
			s.heat = 0
		elif not a.open:
			s.act[0] = "stand"
			s.t = 46.0
		else:
			var g := s.who[0]
			a.count.slipped += 1
			b.stakes.slipped(s.area)
			s.who.clear()
			b.cars.abandon(g)
			a.groups.erase(g)
			return _end(b, s, "missed")
	if not s.fine:
		match s.kind:
			"jump", "refuse":
				s.heat = maxi(s.heat, 1 if s.t > 18 else 0)
			"argue":
				if s.t > 20 and s.heat < 2:
					s.heat = 2
					s.act = ["grapple", "grapple"] as Array[String]
				if s.t > 34 and s.heat < 3:
					_drop(s)
			"fight":
				if s.t > 18 and s.heat < 3:
					_drop(s)
			"shove":
				if s.t > 2.5 and s.act[0] == "grapple":
					s.act[0] = "angry"
					s.heat = 3
					if s.victim == b.driven:
						you_down = 2.2
					else:
						s.victim.floored = 4.5
				elif s.t > 9 and s.heat == 3 and s.victim.floored <= 0:
					s.heat = 2
	s.worst = maxi(s.worst, s.heat)
	if s.heat > was and s.heat == 3:
		b._note(s.area, "Someone was knocked down.", -1)
	if s.t > s.info().last and not yours:
		if s.fine and s.kind == "refuse":  # what looked like stubbornness was not
			var g := s.who[0]
			s.who.clear()
			g.state = "down"
			g.t = 0
			g.thirst = 1.0
			a.count.down += 1
			b.stakes.collapsed(s.area)
			b._feel(-4, -1)
			b.happened.emit(s.area, "collapse", g)
			return _end(b, s, "missed")
		_end(b, s, "quiet" if s.fine else "missed")


## One of the two goes down.
func _drop(s: Scene) -> void:
	s.heat = 3
	s.act = ["angry", "floored"] as Array[String]


## The child runs ahead and stops; the mother comes after. Nothing you do can turn this into more than it is.
func _child(b: Border, a: Border.Area, s: Scene, dt: float, yours: bool) -> void:
	var goal := Vector2(-6.2, 2.4) if a.open else Vector2(1.2, 1.0)
	var way := goal - s.kid
	if s.kid.x > 1.0 and a.open:
		way = Vector2(0.9, 0.6) - s.kid
	s.kid_speed = 2.0 if goal.distance_to(s.kid) > 0.3 else 0.0
	if s.kid_speed > 0:
		s.kid_way = way.normalized()
		s.kid = Cars.walk(a, s.kid, s.kid_way * minf(s.kid_speed * dt, way.length()), s.kid + way)  # around the cars
	else:
		s.kid_way = (s.who[0].pos - s.kid).normalized()
		if s.who[0].path.is_empty() and s.t > 14 and not yours:
			_end(b, s, "quiet")


## It happens. The rule about children is checked here once more, for whatever way led here.
func _land(b: Border, a: Border.Area, s: Scene, how: String, i: int, by: Border.Agent, order: bool) -> void:
	var g := s.who[i]
	if how in FORCE and child(g):
		return
	var level: int = HOW[how].level
	var from := b.player if by == null else by.pos
	var far := from.distance_to(g.pos) > reach(s, how, i) + 0.8
	var over := maxi(0, level - right(s, i))
	var works: bool = not far and _rng[s.area].randf() < chance(b, s, how, i, by)
	s.tried[how] = true
	if how == "taser":
		s.taser = RELOAD
	if level:
		_n += 1
		s.shot = {"n": _n, "how": how, "i": i, "by": by, "hit": works}
		_force(b, a, s, how, i, over, by == null or order)
	elif s.fine:
		_says(s, 0, s.info().say)
	if works:
		if s.fine and not level:
			if s.kind == "refuse":
				g.thirst = 0
				a.count.helped += 1
			return _end(b, s, "right")
		s.stage = "held"
		s.t = 0
		s.hold = i
		s.by = by
		s.act[i] = {"talk": "hands", "grab": "held", "spray": "sprayed", "taser": "shocked"}[how]
		g.path.clear()
		if by == null:
			s.yours = 20.0
		for j in s.who.size():  # the other one has seen enough
			if j != i and s.act[j] != "floored":
				s.act[j] = "hands"
		if s.kind == "run" and not s.fine:
			a.count.caught += 1
		if how == "taser" and g.looks[0] == "elder" and _rng[s.area].randf() < 0.5:
			b._note(s.area, "The older man had to be seen by a doctor.", -1)
			b.stakes.push(s.area, "hospitals", 3.0)
			_feel(b, s, -1.5, -0.5)
		elif order:
			s.yours = 10.0
		if not level:
			_says(s, i, "All right. All right.")
			_feel(b, s, 0.8, 0.4)
		return
	match how:
		"talk":
			if not s.fine:
				_says(s, i, ["Leave me alone!", "No! You listen to me!", "I am done talking."][_n % 3])
				_n += 1
				s.temper = minf(1.0, s.temper + 0.1)
		"grab":
			if not far:  # shaken off
				s.act[i] = "angry" if s.act[i] != "run" else "run"
				s.heat = maxi(s.heat, 2)
				if by:
					by.floored = 3.5
				else:
					you_down = 2.2
		"spray":
			if not far and _rng[s.area].randf() < 0.5:  # the wind turned it around
				if by:
					by.floored = 3.0
					by.busy = "sprayed"
				else:
					you_blind = 3.5
	s.worst = maxi(s.worst, s.heat)


## A use of force goes on record, and what the record shows counts.
func _force(b: Border, a: Border.Area, s: Scene, how: String, i: int, over: int, yours: bool) -> void:
	day[s.area].force += 1
	var what: String = {"grab": "%s grabbed", "spray": "%s used pepper spray on", "taser": "%s used a taser on"}[how] % ("You" if yours else "An agent")
	var text := "%s %s." % [what, KINDS[s.kind].it]
	if over:
		day[s.area].much += 1
		text = "%s %s%s." % [what, KINDS[s.kind].it, ", before anyone tried talking" if over == 1 and not s.fine else (", who had done nothing wrong" if s.fine else ", far more than it took")]
	_record(b, s, text, over, yours)
	if over:
		_feel(b, s, [0.0, -1.2, -3.5, -7.0][over], [0.0, 0.0, -0.8, -2.5][over], yours)
		b.stakes.push(s.area, "media", [0.0, 2.0, 7.0, 14.0][over] * (1.0 if yours else 0.5))
		if over >= 2:
			if yours:
				b.stakes._say(b, s.area, "Bodycam", text, -1)
			b._call_press(a, "force")
	else:
		_feel(b, s, 0.2, 0.7, yours)
	# spray does not stop at one person, but nobody uses it with a child near (see why_not)
	if how == "spray":
		for q in a.groups:
			if q != s.who[i] and not q in s.who and not child(q) and q.kind != "press" and q.pos.distance_to(s.who[i].pos) < 1.8:
				b._note(s.area, "Pepper spray drifted onto someone in line.", -1)
				_feel(b, s, -0.8, 0.0, yours)
				break


func _record(b: Border, s: Scene, text: String, over: int, yours: bool) -> void:
	tape.append({"day": b.day, "hour": b.hour(), "area": s.area, "text": text, "over": over, "you": yours})


## right: you saw that it was nothing, or words were enough. quiet: it ended by itself. missed: a real problem nobody stopped.
func _end(b: Border, s: Scene, how: String) -> void:
	var a: Border.Area = b.areas[s.area]
	var i := s.info()
	match how:
		"right":
			day[s.area].words += 1
			_feel(b, s, 0.7, 0.2)
			_tell(s, i.was, 1)
		"quiet":
			_tell(s, i.was, 0)
		"missed":
			s.failed = true
			day[s.area].little += 1
			var rough := s.worst >= 2
			var saw := s.mine or b.player_area == s.area and b.player.distance_to(s.spot) < 20.0
			_feel(b, s, -2.0 if rough or s.fine else -0.6, 0.0 if s.fine else (-1.6 if rough else -0.8), saw)
			if s.fine:
				_tell(s, "They were not stubborn. They were too weak to stand.", -1)
			else:
				_tell(s, "Nobody stepped in. " + i.was, -1)
			_record(b, s, "Nobody stepped in. " + i.was, -1, saw)
			if rough:
				b.stakes.push(s.area, "media", 3.0)
				b._call_press(a, "unsafe")
			if s.kind == "jump":  # it worked, so they are next
				for g in a.line():
					s.who[0].place = mini(s.who[0].place, g.place - 1)
	for g in s.who:
		_release(g, a)
	_close(b, s)


func _close(b: Border, s: Scene) -> void:
	if s.hold >= 0 or s.stage == "held":
		for g in s.who:
			_release(g, null)
	if s.stage == "held" and not s.tried.has("grab") and not s.tried.has("spray") and not s.tried.has("taser"):
		day[s.area].words += 1
	s.stage = "done"
	scenes.erase(s.area)
	_last[s.kind] = _now
	_next[s.area] = _rng[s.area].randf_range(75, 150)
	if s.heard and not s.failed:
		_pays(b, s)


## You asked in person, and it ended well: what you learned is good for the whole area.
func _pays(b: Border, s: Scene) -> void:
	var what: String = s.more()[1]
	day[s.area].heard += 1
	match what:
		"water":
			for g: Border.Group in b.areas[s.area].line():
				g.thirst = maxf(0.0, g.thirst - 0.3)
		"calm":
			_next[s.area] += 120.0
		"word":
			b.stakes.push(s.area, "media", -4.0)
	var said: Dictionary = news[s.area] if s.told else {}
	_tell(s, (said.get("text", "") + " " + HELPS[what]).strip_edges(), 1)


## Back to their place in line, around the rail or through the gate.
func _release(g: Border.Group, _a: Border.Area) -> void:
	if g.state != "trouble":
		return
	g.state = "caught"
	g.path.clear()
	if g.car:
		g.path.append(g.car.door())
		return
	for p: Vector2 in ([Vector2(-3.0, 0.1), Vector2(1.5, -0.1)] if g.pos.x < 0 else ([OUT[1], OUT[0]] if g.pos.y < -1.2 else [Vector2(1.8, 0.3)])):
		g.path.append(p)


func _feel(b: Border, s: Scene, p: float, w: float, yours = null) -> void:
	var k := 1.0 if (s.mine if yours == null else yours) else LEAVE
	b._mood(p * k, w * k)


func _tell(s: Scene, text: String, tone: int) -> void:
	_n += 1
	s.told = true
	news[s.area] = {"n": _n, "text": text, "tone": tone}


func _says(s: Scene, i: int, text: String) -> void:
	_n += 1
	s.said = {"n": _n, "i": i, "text": text}


# ---------------------------------------------------------------- the bodies in it, moved from border.gd
func move(b: Border, g: Border.Group, dt: float) -> void:
	var s := of(g)
	if not s:
		g.state = "caught"  # cannot happen, but nobody may stay behind
		return
	var i := s.who.find(g)
	if s.act[i] in ["walk", "run", "after"]:
		b._walk(g, dt, Border.RUN if s.act[i] == "run" else (1.7 if s.act[i] == "after" else Border.WALK), b.areas[s.area])
		if g.path.is_empty():
			g.speed = 0
		return
	g.speed = 0
	match s.act[i]:
		"grapple":
			if s.kind == "shove":
				g.pos = s.victim.pos + Vector2(0.72, 0)
				g.heading = Vector2(-1, 0)
				return
			# the two of them push each other back and forth, slowly turning
			s.turn += dt * 0.16
			var push := sin(s.t * 1.9) * 0.22 + sin(s.t * 0.8) * 0.25
			var way := Vector2.from_angle(s.turn)
			g.pos = g.pos.lerp(s.spot + way * (push + (0.36 if i == 0 else -0.36)), 1.0 - exp(-dt * 5.0))
			g.heading = -way if i == 0 else way
		"argue", "floored", "angry", "hands":
			if s.who.size() > 1:
				var gap := g.pos - s.who[1 - i].pos
				g.heading = -gap.normalized()
				if s.act[i] == "hands" and s.hold != i and gap.length() < 1.7:  # the other one steps back
					g.pos += gap.normalized() * dt * 0.9
			elif s.victim and s.act[i] == "angry":
				g.heading = (s.victim.pos - g.pos).normalized()
		"point":
			g.heading = (s.who[0].pos - g.pos).normalized()
		"thing":
			g.heading = Vector2(-1, 0.3)
		"held":  # with their back to whoever holds them, at arm's length
			var from := s.by.pos if s.by else b.player
			var off := g.pos - from
			g.heading = off.normalized()
			if s.by == null and off.length() > 0.8 and off.length() < 2.6 and absf(g.pos.x) > 0.6:
				g.pos -= off.normalized() * minf(dt * 1.6, off.length() - 0.8)
		"film":
			g.heading = Vector2(-1, 0.45).normalized()
		_:
			g.heading = Vector2(-1, 0) if s.stage == "on" else g.heading


## Is this agent in the middle of something here that they cannot walk away from? Then not even someone in the water takes them along.
func tied(g: Border.Agent) -> bool:
	for k: String in scenes:
		var s: Scene = scenes[k]
		if g == s.victim or g == s.sent or (s.stage == "held" and g == s.by) or s.doing.get("by") == g:
			return true
	return jail.held.any(func(h: Jail.Held) -> bool: return h.by == g and h.stage == "walk")


## Who goes there: whoever you sent, else those who are free to choose. Two when hands are flying. Called from _assign.
func staff(b: Border, a: Border.Area, taken: Array, give: Callable) -> void:
	_staff(b, a, taken, give)
	jail.staff(b, a, taken, give)


func _staff(b: Border, a: Border.Area, taken: Array, give: Callable) -> void:
	var s: Scene = scenes.get(a.key)
	if not s:
		return
	if s.victim and s.victim != b.driven:
		give.call(s.victim, "trouble", s.who[0], -1)
	if s.stage == "gather":
		return
	if s.sent and s.sent != b.driven and not s.sent in taken:
		give.call(s.sent, "trouble", s.who[0], -1)
	var want := 2 if s.heat >= 2 else 1
	if s.kind == "child":
		want = 0  # a mother is on her way; whoever stands at the gate has seen it
	var on_it := a.agents.filter(func(g: Border.Agent) -> bool: return g.task == "trouble" and not g in taken and g != b.driven and g.order == "auto")
	for g: Border.Agent in on_it:
		if taken.filter(func(o: Border.Agent) -> bool: return o.task == "trouble").size() < want:
			give.call(g, "trouble", s.who[0], -1)
	while taken.filter(func(o: Border.Agent) -> bool: return o.task == "trouble").size() < want:
		var best: Border.Agent
		var top := INF
		for g in a.agents:
			if g in taken or g == b.driven or g.order != "auto" or g.floored > 0:
				continue
			var far := g.pos.distance_to(s.middle()) + (9.0 if g.task == "gate" else 0.0)
			if far < top:
				top = far
				best = g
		if not best:
			return
		give.call(best, "trouble", s.who[0], -1)


## What an agent on the scene does this moment: {"to", "face", "fast", "busy"}. Called from _agent.
func work(b: Border, a: Border.Area, g: Border.Agent, dt: float) -> Dictionary:
	var out := jail.work(b, g) if g.task == "jail" else _work(b, a, g, dt)
	# through the gate first, then around the end of the rail
	if g.pos.x < 0.9 and out.to.x > 0.9 and absf(out.to.y) > 1.5 and not Cars.among(a.key, out.to):
		out.to = Vector2(1.4, clampf(out.to.y, -1.6, 1.6)) if absf(g.pos.y) < 2.4 else Vector2(-1.2, clampf(g.pos.y, -1.8, 1.8))
	return out


func _work(b: Border, a: Border.Area, g: Border.Agent, dt: float) -> Dictionary:
	var s: Scene = scenes.get(a.key)
	if not s or s.who.is_empty():
		g.task = ""
		return {"to": g.pos, "face": g.heading, "fast": false, "busy": ""}
	if g == s.victim and (s.stage == "gather" or s.act[0] == "grapple"):
		return {"to": s.spot + Vector2(-0.4, 0), "face": Vector2(1, 0), "fast": g.pos.distance_to(s.spot) > 6.0, "busy": "shoved" if s.stage == "on" else ""}
	if s.stage == "held":
		var h := s.who[s.hold]
		var side := (g.pos - h.pos).normalized()
		if g == s.by and s.t < 1.6 and s.act[s.hold] in ["sprayed", "shocked"]:  # a moment before anyone steps closer
			return {"to": g.pos, "face": -side, "fast": false, "busy": "spray" if s.act[s.hold] == "sprayed" else "taser"}
		return {"to": h.pos + side * (0.62 if g == s.by else 1.5), "face": -side, "fast": false, "busy": "hold" if g == s.by and s.act[s.hold] == "held" else "stand"}
	# who to go for: whoever still stands and fights
	var i := 0
	for j in s.who.size():
		if s.act[i] in ["floored", "hands", "point"]:
			i = j
	var q := s.who[i]
	var lead := a.agents.filter(func(o: Border.Agent) -> bool: return o.task == "trouble" and o.floored <= 0)
	var first: bool = g == s.sent or (lead and lead[0] == g and s.sent == null)
	var side := (g.pos - q.pos).normalized()
	if not first and lead.size() > 1:  # the second one comes in from the other side
		side = -(lead[0].pos - q.pos).normalized().rotated(0.7)
	var how := _plan(b, s, g)
	var gap: float = {"talk": 1.5, "grab": 0.7, "spray": 2.4, "taser": 3.6}.get(how, 1.8)
	var wait := s.yours > 0 and s.sent != g and s.heat < 3  # you are on it, and nobody is getting hurt
	if wait or not first:
		gap = 2.2
	var out := {"to": q.pos + side * gap, "face": -side, "fast": g.pos.distance_to(q.pos) > 4.5, "busy": "stand"}
	if s.doing and s.doing.by == g:
		out.to = g.pos if s.doing.how != "grab" else out.to
		out.busy = s.doing.how
		return out
	if wait or not first or s.doing:
		return out
	if s.act[i] == "run":
		out.fast = true
		out.to = q.pos + q.heading * 0.8
		if how == "talk":
			how = "grab"
	if g.pos.distance_to(q.pos) > gap + 0.7:
		return out
	# a look first, then their side of it
	s.eyes += dt
	if s.eyes > 1.6 and not s.seen:
		s.seen = true
	if not s.seen and s.heat < 3 and rule != "hard":
		return out
	if s.seen and s.fine and g != s.sent and (rule != "hard" or s.temper < 0.7):
		if s.kind == "refuse":  # water, and a hand up
			act(b, s, "talk", i, g)
		elif s.eyes > 4.0:
			_end(b, s, "quiet")
		return out
	if g == s.sent and s.sent_how == "look":
		if not s.asked:
			ask(b, s, g)
			s.yours = 14.0  # you hear what they say, and decide
			b._note(s.area, "%s: Chief, I had a look. %s" % [g.name, s.info().see], 0)
		s.sent = null
		return out
	act(b, s, how, i, g, g == s.sent)
	if g == s.sent:
		s.tried["sent"] = s.tried.get("sent", 0) + 1
		if s.tried.sent > 1:  # twice your way, then their own judgment
			s.sent = null
	return out


## What an agent tries next, by your rule for force and by how bad it is.
func _plan(b: Border, s: Scene, g: Border.Agent) -> String:
	if s.who.any(func(q: Border.Group) -> bool: return child(q)):
		return "talk"
	var how := "talk"
	if g == s.sent and s.sent_how in HOW:
		how = s.sent_how
	else:
		match rule:
			"calm":
				how = "grab" if s.heat >= 3 or s.tried.has("talk") and s.heat == 2 else "talk"
			"fair":
				if s.heat >= 3:
					how = "spray" if s.tried.has("grab") else "grab"
				elif s.heat == 2:
					how = "spray" if s.tried.has("grab") else "grab"
				elif s.tried.has("talk"):
					how = "grab"
			"hard":
				how = "taser" if s.heat >= 2 else ("grab" if not s.tried.has("grab") else "spray")
	if how in ["spray", "taser"]:
		var no := why_not(b, s, how, 0, g)
		if no in ["Child too close", "Never on a child"] or no.begins_with("Loading"):
			how = "grab"
	return how


# ---------------------------------------------------------------- the end of a day
## The day in one or two sentences, with the clip everyone will be talking about.
static func summary(d: Dictionary) -> String:
	var out := "Trouble in line: %d. Settled with words: %d. Force used: %d" % [d.scenes, d.words, d.force]
	out += (", too much of it %d %s." % [d.much, "time" if d.much == 1 else "times"]) if d.much else "."
	if d.little:
		out += " Nobody stepped in: %d." % d.little
	if d.get("heard", 0):
		out += " Settled after you asked in person: %d." % d.heard
	if d.get("jailed", 0):
		out += "\nTaken to jail: %d." % d.jailed
	if d.get("wrong", 0):
		out += ("" if d.jailed else "\n") + " Held without good reason: %d." % d.wrong
	if d.clip:
		out += "\nOn camera: " + d.clip
	return out


func set_rule(b: Border, r: String) -> void:
	if rule != r:
		rule = r
		b._note("", "New rule everywhere when there is trouble: %s." % RULE_NAMES[r].to_lower(), 0)


## What the day's scenes came to, for the report. Starts a new day.
func day_end(b: Border) -> Dictionary:
	var out := {"scenes": 0, "words": 0, "force": 0, "much": 0, "little": 0, "jailed": 0, "wrong": 0, "heard": 0, "clip": ""}
	for k: String in day:
		for c: String in day[k]:
			out[c] += day[k][c]
	var worst := {}
	var top := 0
	for q in tape:
		var weight := absi(q.over) + (10 if q.you else 0)  # what you did yourself comes first
		if q.day == b.day and q.over != 0 and weight > top:
			worst = q
			top = weight
	if worst:
		out.clip = "%s, %02d:%02d: %s" % [Border.NAMES[worst.area], int(worst.hour), int(worst.hour * 60) % 60, worst.text]
	_wipe()
	return out
