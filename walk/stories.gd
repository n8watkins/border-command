class_name Stories
extends RefCounted
## Everyone in a group is a person of their own: a name, an age, and what they know and would tell you.
## The adult who answers for a family has the papers (papers.gd); this is about the people. No drawing here; see chat.gd.
## Whoever came by sea with a child has their story from sea.gd, and it is told here in the same way.

## What is only said by people in a car, or to them. In one place, so that say_list.gd has it recorded.
const BY_CAR := {
	"dry": "Thirsty. It is hot in the car.",
	"trip": ["I drove through the night.", "By car, two days. I slept at a gas station.", "I drove. It is my cousin's car."],
	"walk": "We have been driving since yesterday. My sister is waiting for us.",
	"out": "Would you step out of the car, please?",
	"all_out": "Everybody out of the car, please. The child first, over there. Nobody will hurt you.",
}
## What you can ask, by who you ask. "you" is who they are.
const ASK := {
	"family": ["you", "name", "birthday", "with", "okay"],
	"child": ["you", "birthday", "with", "going", "okay"],
	"alone": ["you", "trip", "why", "okay"],
}
const WORDS := {
	"family": {"you": "Who are you to the child?", "name": "What is the child's name?", "birthday": "When is the birthday?", "with": "Who did you travel with?", "okay": "Are you holding up?"},
	"child": {"you": "Hi. What's your name?", "birthday": "When is your birthday?", "with": "Who did you come with?", "going": "Where are you going?", "okay": "Are you all right?"},
	"alone": {"you": "What is your name?", "trip": "How did you get here?", "why": "Why today?", "okay": "Are you holding up?"},
}
const SHORT := {"you": "Is", "name": "The name", "birthday": "Birthday", "with": "Came with", "going": "Going", "okay": "Feels", "trip": "The way here", "why": "Why today"}
const ASIDE := 2.6  # how many steps away a child is out of earshot, in meters
const SEED := 7919


class Soul:
	var look := ""
	var role := ""  # mother, father, child, or nothing for someone alone
	var name := ""  # the first name, as they would say it
	var age := 0
	var girl := false
	var says := {}  # question -> what they answer
	var told: Array[String] = []  # what you have asked them
	var last := {}  # question -> the last thing they said to it, when that is not says
	var nerve := 0.3  # 0 calm, 1 cannot think. It says nothing about whether something is true; see truth.gd
	var kindness := 0  # how often you gave them a moment


class Story:
	var souls: Array[Soul] = []
	var all: Array[Soul] = []  # also those who are not with the others right now
	var away := {}  # index -> {"to", "at"}: a child who has stepped aside, or is on the way back
	var sit := ""  # what is odd about it, in truth.gd
	var lie := false
	var cleared := {}  # how you got to the bottom of it
	var judged := false


var seed_ := 0
var walking: Array[Border.Group] = []  # with a child on its way aside or back


func _init(s := 0) -> void:
	seed_ = s if s else randi()


func _rng(g: Border.Group, more := 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_, g.id, SEED + more])
	return r


const FATHERS := 0.3  # how many families


## Some families have their father with them. Called for everyone who arrives, before anyone sees them. In a wave it was planned.
func company(g: Border.Group, plan := {}) -> void:
	if g.kind == "family" and (plan.father if plan.has("father") else _rng(g, 1).randf() < FATHERS):
		g.looks.append("worker")


## Which bodies look like one family: by who answers for them, then who else, the body that goes with each of theirs.
const KIN := {"mother": {"child": [0, 2, 0], "worker": [2, 1, 0]}, "worker": {"child": [0, 2, 0]}, "elder": {"child": [2, 0, 0]}, "youth": {"child": [1, 1, 2]}}


## One family in ten does not look alike. It comes from their number alone, so it is as common among real parents as among others.
static func mixed(g: Border.Group) -> bool:
	return rand_from_seed(g.id * 7919 + 11)[0] % 10 == 0


## Which body someone has, as folk.gd picks it.
static func body(g: Border.Group, i: int, n: int) -> int:
	if i < g.bodies.size():
		return g.bodies[i] % n
	if i and KIN.get(g.looks[0], {}).has(g.looks[i]):
		return (KIN[g.looks[0]][g.looks[i]][g.skin % 3] + (1 + g.skin / 3 % 2 if mixed(g) else 0)) % n
	return (g.skin + (g.skin / 3 if i else 0)) % n


## The people of a group. Made when you first talk to them, and always the same.
func of(b: Border, g: Border.Group) -> Story:
	if g.story and g.story.souls.size() == g.looks.size():
		return g.story
	var was: Array[Soul] = g.story.all.duplicate() if g.story else ([] as Array[Soul])
	var away: Dictionary = g.story.away if g.story else {}
	var fresh := was.is_empty()
	g.story = Story.new()
	g.story.all = was
	g.story.away = away
	var r := _rng(g)
	var kin: Sea.Kin = g.wet.kin if g.wet else null
	var file := b.checks.of(b, g)
	for i in g.looks.size():
		var look: String = g.looks[i]
		var old := was.filter(func(q: Soul) -> bool: return q.look == look)
		if old:
			g.story.souls.append(old[0])
			continue
		var s := Soul.new()
		s.look = look
		var woman := look == "mother"
		if look == "child":
			s.role = "child"
			s.girl = body(g, i, 3) == 2
			s.name = kin.child if kin else Papers._one(r, Sea.GIRLS if s.girl else Sea.BOYS)
			s.age = r.randi_range(7, 9)
		else:
			if g.looks.has("child"):
				s.role = "mother" if woman else ("father" if not kin else "")
			s.name = file.card.name.get_slice(" ", 0) if file and i == 0 else Papers._one(r, Papers.called(look, body(g, i, 3)))
			s.age = file.say.age if file and i == 0 else r.randi_range(29, 46)
		g.story.souls.append(s)
		g.story.all.append(s)
	_tell(b, g, r, file, kin)
	if fresh:
		Truth.give(g.story, g, _rng(g, 2))
	return g.story


static func _find(st: Story, role: String) -> Soul:
	for s in st.souls:
		if s.role == role:
			return s
	return null


## What each of them would say. Children say simple true things, and now and then something a parent left out.
func _tell(b: Border, g: Border.Group, r: RandomNumberGenerator, file: Papers.File, kin: Sea.Kin) -> void:
	var st := g.story
	var kid := _find(st, "child")
	var dad := _find(st, "father")
	var dry: String = (BY_CAR.dry if g.car else "Thirsty. We have been standing a long time.") if g.thirst > 0.45 else ["Tired. We have been up since four.", "A little tired. It is all right.", "Better, now that we are here."][r.randi() % 3]
	var month: String = Sea.MONTHS[r.randi() % Sea.MONTHS.size()]
	var day: int = Sea.DAYS[r.randi() % Sea.DAYS.size()]
	var rode: bool = kid and not dad and r.randf() < 0.45 and not g.car  # an uncle drove them, and went home again
	for s in st.souls:
		if not s.says.is_empty():
			continue
		s.says.okay = dry
		if s.role == "child":
			s.says.you = "%s." % s.name
			s.says.birthday = "%s %d. I'm %d." % [month, day, s.age]
			s.says["with"] = "With Mama and Papa." if dad else ("With Mama. My uncle drove us. He went home again." if rode else "With Mama.")
			s.says.going = "To Aunt %s. She has a dog." % file.say.child.get_slice(" ", 1) if file and "child" in file.say else "To my aunt."
			s.says.okay = "My feet hurt." if r.randf() < 0.5 else "I'm okay. Can I have some water?"
			if kin:
				s.says.you = kin.says.name[1]
				s.says.birthday = kin.says.birthday[1]
				s.says.going = kin.says.going[1]
				s.says["with"] = "On the boat."
		elif kid:
			var her: String = "daughter" if kid.girl else "son"
			s.says.you = "I'm %s. %s is my %s." % [s.name, kid.name, her]
			s.says.name = "%s." % kid.name
			s.says.birthday = "%s %d. %s is %d." % [month, day, "She" if kid.girl else "He", kid.age]
			s.says["with"] = ("My husband. We came together." if s.role == "mother" else "My wife. We came together.") if dad else ("Just the two of us. Someone drove us part of the way." if rode else "Just the two of us.")
			if kin:
				s.says.you = "The child is with me."
				s.says.name = kin.says.name[0]
				s.says.birthday = kin.says.birthday[0]
				s.says["with"] = "We came on the boat."
		else:
			s.says.you = "%s. I am %d." % [s.name, s.age]
			s.says.trip = BY_CAR.trip[r.randi() % 3] if g.car else ["On foot, the last part. A bus before that.", "By bus, then walking.", "I got a ride to the last town. From there I walked."][r.randi() % 3]
			s.says.why = {"asylum": "I could not wait any longer.", "worker": "They need people now, not next month.", "visitor": "It was the first day I could get away."}.get(g.kind, "It had to be today.")


static func who(s: Soul) -> String:
	return "child" if s.role == "child" else ("family" if s.role else "alone")


func questions(b: Border, g: Border.Group, i: int) -> Array:
	return ASK[who(of(b, g).souls[i])]


func words(b: Border, g: Border.Group, i: int, q: String) -> String:
	return WORDS[who(of(b, g).souls[i])][q]


## Ask one person one thing.
func ask(b: Border, g: Border.Group, i: int, q: String) -> String:
	var s: Soul = of(b, g).souls[i]
	if q in s.told:  # the same again
		s.nerve = minf(1.0, s.nerve + 0.05)
		s.last[q] = Truth.again(g.story, g, i, q)
		return s.last[q]
	s.told.append(q)
	return s.says[q]


## What only this one can tell you, without the others: a child a few steps aside, or one parent about what the other said.
func alone(b: Border, g: Border.Group, i: int) -> String:
	var s: Soul = of(b, g).souls[i]
	s.last["then"] = Truth.then(g.story, g, i)
	return s.last["then"]


func can_alone(g: Border.Group, i: int) -> bool:
	return g.story != null and (apart(g, i) if g.looks[i] == "child" else g.looks.size() > 2)


## A kind word and a moment to breathe. It helps three times; after that they would just like to get on.
func moment(b: Border, g: Border.Group, i: int) -> void:
	var s: Soul = of(b, g).souls[i]
	if s.kindness < 3:
		s.kindness += 1
		s.nerve = maxf(0.0, s.nerve + Truth.KIND)


func drank(b: Border, g: Border.Group) -> void:
	for s in of(b, g).souls:
		s.nerve = maxf(0.0, s.nerve + Truth.WATER)


## Press an adult for an answer. It gets worse for everyone who hears it, and nothing comes of it.
func press(b: Border, g: Border.Group, i: int) -> String:
	var st := of(b, g)
	for s in st.souls:
		s.nerve = minf(1.0, s.nerve + Truth.PRESS * (1.0 if s == st.souls[i] else 0.5))
	if st.sit and Truth.index(g, Truth.ALL[st.sit].who) == i and Truth.ALL[st.sit].q in st.souls[i].told:
		return Truth.ALL[st.sit].hot
	return "I have told you everything. What more do you want?"


## What someone is called on the screen: "Mother, 34" once you know it.
func known(g: Border.Group, i: int) -> String:
	if not g.story or i >= g.story.souls.size():
		return ""
	var s: Soul = g.story.souls[i]
	var papers: bool = i == 0 and g.file != null and g.file.shown
	if s.role == "child":
		if not "you" in s.told:
			return ""
		return "%s, %d" % [s.name, s.age] if "birthday" in s.told else s.name
	if not papers and not "you" in s.told:
		return ""
	if s.role:
		return "%s, %d" % [s.role.capitalize(), s.age] if papers else "%s, %s" % [s.role.capitalize(), s.name]
	return "%s, %d" % [s.name, s.age]


# ---------------------------------------------------------------- a few steps aside
## The child comes a few steps away with you, where nobody can hear it, or be hurt.
func aside(b: Border, g: Border.Group, i: int, home: Vector2) -> void:
	var from := b.player - g.pos
	var side := from.orthogonal().normalized() if from.length() > 0.1 else Vector2(0, 1)
	if side.dot(home - g.pos) < 0.0:
		side = -side
	var to := g.pos + side * ASIDE + from.normalized() * 0.5
	if b.player_area:
		to = Cars.reach(b.areas[b.player_area], to)
	if g.pos.x > 0.5:
		to.x = maxf(to.x, 1.0)
	of(b, g).away[i] = {"to": to, "at": home, "back": false}
	g.story.souls[i].nerve = maxf(0.0, g.story.souls[i].nerve - 0.2)
	if not g in walking:
		walking.append(g)


func back(g: Border.Group) -> void:
	if g.story:
		for i: int in g.story.away:
			g.story.away[i].back = true
		if g.story.away and not g in walking:
			walking.append(g)


func apart(g: Border.Group, i: int) -> bool:
	return g.story != null and g.story.away.has(i) and not g.story.away[i].back and g.story.away[i].at.distance_to(g.story.away[i].to) < 0.2


## Moves only those who are on their way. home says where each stands otherwise.
func step(dt: float, home: Callable) -> void:
	for g: Border.Group in walking.duplicate():
		var busy := false
		for i: int in g.story.away.keys():
			var w: Dictionary = g.story.away[i]
			var to: Vector2 = home.call(g, i) if w.back else w.to
			var d: Vector2 = to - w.at
			w.speed = minf(2.2 if w.back else 1.3, 0.4 + d.length() * 1.5) if d.length() > (0.2 if w.back else 0.1) else 0.0
			w.at += d.normalized() * minf(w.speed * dt, d.length())
			if w.speed > 0:
				w.way = d.normalized()
				busy = true
			elif w.back or i >= g.looks.size():
				g.story.away.erase(i)
			else:
				w.way = (g.pos - w.at).normalized()
		if not busy:
			walking.erase(g)


## Back with the others.
func join(b: Border, a: Border.Area, one: Border.Group, g: Border.Group) -> void:
	of(b, g)
	of(b, one)
	g.bodies = range(g.looks.size()).map(func(k: int) -> int: return body(g, k, 3)) + [body(one, 0, 3)]
	g.looks = g.looks + one.looks
	g.story.souls.append(one.story.souls[0])
	one.rest = null
	a.groups.erase(one)


# ---------------------------------------------------------------- when one of them is taken away
## That one grown-up as a group of their own. An adult alone with a child keeps the child here, and jail.gd sends a care worker.
## The rest of a family goes to the tent and waits there; the rest of a news crew packs up.
func single(b: Border, a: Border.Area, g: Border.Group, i: int) -> Border.Group:
	var adults := range(g.looks.size()).filter(func(k: int) -> bool: return g.looks[k] != "child")
	if adults.size() < 2:
		return g
	of(b, g)
	var one := Border.Group.new()
	b._id += 1
	one.id = b._id
	one.kind = g.kind
	one.looks = [g.looks[i]]
	one.skin = body(g, i, 3)
	one.papers = g.papers
	one.honest = g.honest
	one.state = "asking" if g.kind == "press" else ("line" if g.state == "ashore" else g.state)
	one.pos = Force.where(g, i)
	one.heading = g.heading
	one.place = g.place
	one.thirst = g.thirst
	one.file = g.file
	one.rest = g
	one.story = Story.new()
	one.story.all = g.story.all.duplicate()
	one.story.souls = [g.story.souls[i]] as Array[Soul]
	one.story.lie = g.story.lie
	g.story.sit = ""  # what they had to say together is over
	g.story.lie = false
	var left := range(g.looks.size()).filter(func(k: int) -> bool: return k != i)
	left.sort_custom(func(x: int, y: int) -> bool: return g.looks[x] != "child" and g.looks[y] == "child")
	if i == 0 and not g.seated:
		g.pos = Border.beside(g, left[0])
	var kid := g.looks.find("child")
	var bodies: Array = left.map(func(k: int) -> int: return body(g, k, 3))
	var away: Dictionary = g.story.away
	var old: Array[Soul] = g.story.souls.duplicate()
	g.story.away = {}
	if kid in away:
		g.story.away[left.find(kid)] = away[kid]
	g.looks = left.map(func(k: int) -> String: return g.looks[k])
	g.story.souls = [] as Array[Soul]
	for k: int in left:
		g.story.souls.append(old[k])
	g.bodies = bodies
	g.acts = {}
	g.talking = false
	a.groups.append(one)
	if g.kind == "press":
		b._send(g, [Vector2(-9.5, -20), Vector2(-9.5, -60)])
		g.state = "leaving"
		if a.press == g:
			a.press = null
			a.story = ""
			a.press_wait = 40.0
	elif g.state != "tent":
		back(g)
		g.state = "tent"
		g.lane = -1
		g.t = -240.0  # as long as it takes
		if g.car and g.car.phase == "lane":  # they wait in secondary with their car
			b.cars.settle(b, g, "process")
		elif not g.car:
			b._send(g, b._through(g, [Vector2(-9.0, 7), Border.TENT + Vector2(1.5, 1.4)]))
	return one
