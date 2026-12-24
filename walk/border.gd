class_name Border
extends RefCounted
## The living border: three areas that all run all the time, watched or not. No drawing here.
## Places are Vector2(u, v): u is meters past the fence line (minus is our side), v is meters along it from the gate.

const AREAS := ["ca", "tx", "fl"]
const NAMES := {"ca": "California", "tx": "Texas", "fl": "Florida"}
const TOWNS := {"ca": "San Diego coast", "tx": "El Paso", "fl": "Miami harbor"}
const KINDS := ["family", "asylum", "worker", "visitor"]
const KIND_NAMES := {"family": "Families", "asylum": "Asylum claims", "worker": "Workers", "visitor": "Visitors"}
const VERDICTS := ["in", "process", "back"]
const VERDICT_NAMES := {"in": "Let in", "process": "Send to processing", "back": "Turn back"}
## what an agent can be told to do
const ORDERS := ["auto", "gate", "fence", "help", "spot", "follow"]
const ORDER_NAMES := {"auto": "Use your judgment", "gate": "Work the gate", "fence": "Watch the fence", "help": "Help people", "spot": "Go there", "follow": "Follow me"}

const LANES := [Vector2(-2.6, -1.7), Vector2(-2.6, 1.7), Vector2(-2.6, 4.05)]  # where a group stands to be checked; the third has to be bought
const DESKS := [Vector2(-4.0, -1.0), Vector2(-4.0, 1.0), Vector2(-4.0, 3.35)]  # where the agent checking them stands
const TENT := Vector2(-15.5, 13.0)
const WATER := Vector2(-3.6, 6.4)
const PRESS := Vector2(-6.4, -7.0)
## seconds an order promised to the news holds: three hours of the day
const PROMISE := 3 * HOUR
## how hard the things that happen at the border pull on trust: a career is days long, not minutes
const FEEL := 0.2
const COME := {"ca": Vector2(52, -4), "tx": Vector2(52, 4), "fl": Vector2(37, 0)}  # where people first appear; in Miami that is the ferry deck
const STEP := 0.1
const WALK := 1.3
const RUN := 2.5
## how far an agent notices someone going around the gate: out along the fence, and while busy with something else
const SIGHT := 14.0
const BUSY_SIGHT := 8.0
const HOUR := 30.0 # seconds at normal speed
const DAY := 24 * HOUR
const DAWN := 7.0  # when a day's shift starts, and the last one ends

const CREW := {
	"ca": [["Santos", false], ["Avery", true], ["Lindqvist", false], ["Moreno", true]],
	"tx": [["Ortiz", false], ["Bell", true], ["Cole", false], ["Reyna", true]],
	"fl": [["Baptiste", false], ["Hollis", true], ["Duarte", false], ["Finch", true]],
}
const MIX := {
	"ca": {"family": 3.0, "asylum": 1.5, "worker": 2.0, "visitor": 3.5},
	"tx": {"family": 2.5, "asylum": 2.5, "worker": 3.5, "visitor": 1.5},
	"fl": {"family": 2.5, "asylum": 3.5, "worker": 1.0, "visitor": 3.0},
}
## what the news can ask about -> what "change it" does
const FIXES := {
	"turned": "Send families and asylum claims to processing",
	"crowded": "Let families in without processing",
	"slipped": "Put two more agents here on the fence",
	"collapse": "Have two agents here help people first",
	"closed": "Open the gate",
	"forged": "Check papers carefully",
	"sea": "Keep two agents at the water",
	"split": "Check papers carefully",
	"force": "Agents use less force from now on",
	"unsafe": "Agents step in sooner from now on",
	"jail": "Let go everyone held without good reason",
}


class Agent:
	var id := 0
	var name := ""
	var woman := false
	var pos := Vector2.ZERO
	var heading := Vector2(1, 0)
	var speed := 0.0
	var order := "auto"
	var spot := Vector2.ZERO
	var task := "patrol"  # gate, patrol, chase, help, spot, follow, you
	var lane := -1
	var target: Group
	var beat := 1.0  # which way along the fence
	var busy := ""  # what the body is doing while standing: check, help, look, or what trouble.gd says
	var floored := 0.0  # seconds until they are back on their feet
	var hired := false  # you pay them on top of the regular crew
	var talking := false  # to you, so they stand still and look at you
	var sulk := 0.0  # you hurt them: until this time they take no orders


class Group:
	var id := 0
	var kind := ""
	var looks: Array = []
	var papers := "none"  # good, forged, none
	var honest := true
	var state := "coming"  # coming, line, check, tent, leaving, runner, caught, down, asking, trouble, custody, care
	var place := 0  # lower stands further ahead in line
	var pos := Vector2.ZERO
	var heading := Vector2(-1, 0)
	var speed := 0.0
	var path: Array[Vector2] = []
	var lane := -1
	var t := 0.0
	var thirst := 0.0
	var helped := false
	var asked := false
	var talking := false  # you are speaking with them, so nobody moves them on
	var verdict := ""
	var tale := 0
	var skin := 0  # which of the bodies for this part
	var bodies: Array = []  # the same for each of them, once someone has been taken out of the group
	var wave := false  # came with many others, see waves.gd
	var by := "foot"  # how they arrive
	var wet: Sea.Wet  # set when they came by sea
	var spotted := false  # a camera tower has seen them go around, and every agent knows
	var file: Papers.File  # what they show and tell; see Papers.of()
	var car: Cars.Car  # theirs, when they came by car; see cars.gd
	var seated := false  # and they are in it, so it moves them
	var boxed := 0.0  # seconds without getting anywhere on foot among the cars
	var boxed_at := Vector2.INF
	var squeeze := false  # on a way that was looked for between the cars, see Cars.way_round
	var waited := 0.0  # seconds in line
	var story: Stories.Story  # who each of them is, once you talked to them; see stories.gd
	var shouted := 0  # how often you told them to stop
	var acts := {}  # what one of them does with their body for a while: which one -> {"act", "left"}; see force.gd
	var stun := 0.0  # seconds until they are back on their feet
	var hurt := false  # and it is one for the hospital
	var flinched := 0.0  # seconds they keep away from what they saw
	var flinch := Vector2.ZERO
	var rest: Group  # the family they were taken out of
	## Someone who sits in a vehicle. Empty for people on foot. Whoever moves the vehicle fills it in and keeps it up to date:
	## "at" where they sit, "moving", "door" the spot on the ground beside their door, "leave" what to call so they get out.
	## It is emptied when they stand on the ground. talk, aim and handcuffs ask only this, never what kind of vehicle it is.
	var seat := {}
	var form := Vector2.ZERO  # which way they were standing when you began to talk, so nobody is swung around

	## Is one of them a few steps aside with you?
	func story_away() -> bool:
		return story != null and not story.away.is_empty()


class Area:
	var key := ""
	var rng := RandomNumberGenerator.new()
	var agents: Array[Agent] = []
	var groups: Array[Group] = []
	var cars: Array[Cars.Car] = []
	var open := true
	var closed_for := 0.0
	var next := 4.0
	var press: Group
	var story := ""
	var press_wait := 40.0
	var promise := 0.0  # seconds left of an order you promised the news
	var promised := ""
	var skins := {}  # part -> how many came so far
	var count := {"in": 0, "process": 0, "back": 0, "slipped": 0, "helped": 0, "caught": 0, "down": 0, "boats": 0, "rescued": 0, "guard": 0, "care": 0}

	func line() -> Array[Group]:
		return groups.filter(func(g: Group) -> bool: return g.state == "line" or g.state == "coming" and g.pos.x < 26.0)

	func waiting() -> int:
		return line().size()

	func in_tent() -> int:
		return groups.filter(func(g: Group) -> bool: return g.state == "tent").size()


var level: Dictionary  # how hard the game is: a row of Mode.LEVELS
var areas := {}
var rules := {"family": "process", "asylum": "process", "worker": "in", "visitor": "in"}
var careful := false
var public := 60.0
var washington := 60.0
var clock := 0.0
var log: Array[Dictionary] = []  # newest first: {t, area, text, tone}
var player_area := ""  # set while you are on the ground
var player := Vector2.ZERO
var player_face := Vector2(1, 0)
var driven: Agent  # the agent you are being, if any
var day := 1
var report := {}  # what the day came to, once it is over and until you have read it
var _morning := {}
var _led := {}  # what your decisions led to today
var _left := 0.0
var _id := 0
var stakes: Stakes
var waves: Waves
var sea: Sea
var trouble: Trouble
var works: Works
var weather: Weather
var cars: Cars
var patrol: Patrol  # the agency's own car, for agents and for you
var _said := {}  # area -> the weather last told
var checks: Papers
var newsroom := Newsroom.new()
var stories: Stories
var force: Force
var _own := RandomNumberGenerator.new()  # for what you do in person, so that nobody else's luck changes

signal happened(area: String, what: String, who: RefCounted)


func _init(seed_ := 0, mode := Mode.FIRST) -> void:
	level = Mode.of(mode)
	weather = Weather.new(seed_)
	works = Works.new(level)
	cars = Cars.new(seed_)
	patrol = Patrol.new()
	stories = Stories.new(seed_)
	force = Force.new(seed_)
	if seed_:
		_own.seed = seed_ * 31
	for k in AREAS:
		var a := Area.new()
		a.key = k
		if seed_:
			a.rng.seed = seed_ * 10 + AREAS.find(k)
		areas[k] = a
		for i in 4:
			var g := Agent.new()
			g.id = i
			g.name = CREW[k][i][0]
			g.woman = CREW[k][i][1]
			g.pos = [Cars.desk(k, 0), Cars.desk(k, 1), Vector2(-2.0, 16), WATER + Vector2(-1.2, 0)][i]
			a.agents.append(g)
		# the day has already started when you arrive
		for i in 3:
			_arrive(a)
			if not a.groups[-1].car:
				a.groups[-1].pos = Vector2(5.0 + i * 5.0, 0.0)
		cars.settle_in(a)
	_note("", weather.forecast(1), 0)
	_note("", "Your shift starts. All three areas are open.", 0)
	_mark()
	sea = Sea.new(seed_)
	stakes = Stakes.new(seed_)
	waves = Waves.new(seed_, level)
	trouble = Trouble.new(seed_)
	stakes.works = works
	checks = Papers.new(seed_)
	stakes.day_start(self)


## The time of day, 0 to 24.
func hour() -> float:
	return fmod(DAWN + clock / HOUR, 24.0)


func dark() -> bool:
	return hour() > 19.0 or hour() < 5.8


## How fast people get thirsty: noon is hard, nights are easy.
func heat() -> float:
	return 0.55 if dark() else 1.0 + 0.7 * smoothstep(9.5, 12.0, hour()) * (1.0 - smoothstep(15.5, 18.0, hour()))


func _mark() -> void:
	_led = {}
	_morning = {"public": public, "washington": washington, "count": {}}
	for k in AREAS:
		_morning.count[k] = areas[k].count.duplicate()


func _day_over() -> void:
	var came := waves.day_end(self)
	var read := checks.day_end(self)
	var books := stakes.day_end(self)
	var led: Array = _led.values()
	# the worst first, then what happened most
	led.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.tone < y.tone if x.tone != y.tone else x.n > y.n)
	report = {"day": day, "public": [_morning.public, public], "washington": [_morning.washington, washington], "count": {}, "led": led.filter(func(q: Dictionary) -> bool: return not q.report).slice(0, 3), "books": books, "trouble": trouble.day_end(self), "papers": read, "waves": came}
	for k in AREAS:
		report.count[k] = {}
		for c in areas[k].count:
			report.count[k][c] = areas[k].count[c] - _morning.count[k][c]
			var total: Dictionary = stakes.history[-1].count
			total[c] = total.get(c, 0) + report.count[k][c]
	if stakes.over:
		return
	day += 1
	_mark()
	newsroom.day_start(self)
	_note("", "Day %d starts. %s" % [day, weather.forecast(day)], 0)
	stakes.day_start(self)
	works.day_start()


func tick(dt: float) -> void:
	_left += dt
	while _left >= STEP and not stakes.over:
		_left -= STEP
		_step(STEP)


# ---------------------------------------------------------------- what you can do
func order(area: String, who: Agent, what: String, at := Vector2.ZERO) -> void:
	for g: Agent in areas[area].agents:
		if who and g != who or g == driven:
			continue
		if not who and newsroom.post(g):  # promised to the news; only an order to them by name breaks that
			continue
		if g.sulk > clock:
			if who:
				_note(area, "%s does not answer you." % g.name, -1)
				return
			continue
		g.order = what
		g.spot = at + (Vector2.ZERO if who else Vector2((g.id % 2) * 1.6, (g.id / 2) * 1.6))
		_drop(g)
	_assign(areas[area])
	_note(area, "%s: %s." % [who.name if who else "Everyone", ORDER_NAMES[what].to_lower()], 0)


## You become one of the agents. The others share out the work without them.
func drive(area: String, who: Agent) -> void:
	undrive()
	driven = who
	_drop(who)
	who.order = "you"
	who.task = "you"
	player_area = area
	player = who.pos
	_assign(areas[area])


func undrive() -> void:
	if not driven:
		return
	_drop(driven)
	driven.order = newsroom.post(driven) if newsroom.post(driven) else "auto"
	driven = null


## Whoever goes around the fence is brought to the gate. by is null when you did it yourself.
func catch_(a: Area, r: Group, by: Agent) -> void:
	r.state = "caught"
	a.count.caught += 1
	_send(r, [Vector2(3, 4)] if r.pos.x > 0 else [Vector2(-3.4, 9), Vector2(-3, 0), Vector2(3, 0)])
	_note(a.key, "%s stopped someone %s and is bringing them to the gate." % [by.name if by else "You", "off a boat" if r.wet else "at the fence"], 1)
	happened.emit(a.key, "caught", by)


## You shout at someone who runs. Most listen sooner or later; nobody has to. True when they stop.
func shout_stop(area: String, r: Group) -> bool:
	var c: float = 0.5 + 0.2 * r.shouted
	r.shouted += 1
	if r.state != "runner" or _own.randf() > c:
		return false
	catch_(areas[area], r, null)
	return true


func set_open(area: String, on: bool) -> void:
	var a: Area = areas[area]
	if a.open == on:
		return
	a.open = on
	a.closed_for = 0.0
	_note(area, "Gate opened." if on else "Gate closed. Nobody gets checked until you open it.", 0 if on else -1)
	happened.emit(area, "opened" if on else "closed", null)


func set_rule(kind: String, verdict: String) -> void:
	if rules[kind] == verdict:
		return
	rules[kind] = verdict
	_note("", "New rule everywhere: %s - %s." % [KIND_NAMES[kind].to_lower(), VERDICT_NAMES[verdict].to_lower()], 0)


func set_careful(on: bool) -> void:
	if careful == on:
		return
	careful = on
	_note("", "Paper checks are now %s." % ("careful and slow" if on else "quick"), 0)


## You decide about someone yourself.
func decide(area: String, g: Group, verdict: String) -> void:
	if g.state in ["line", "check", "coming", "ashore"]:
		g.talking = false
		_settle(areas[area], g, verdict, true)
		checks.judge(self, area, g, verdict)
		Truth.judge(self, area, g, verdict)


func answer(area: String, choice: String) -> void:
	var a: Area = areas[area]
	if not a.press or a.story == "" or choice == "change" and not newsroom.can_promise(self, a):
		return
	stakes.answered(a.key, choice)
	match choice:
		"stand":
			var w: Array = Newsroom.STAND[Newsroom.firm(a.story)]
			_mood(w[0], w[1])
			_note(area, "You told the news you stand by it.", 0)
		"change":
			_note(area, "You promised the news until seven: %s." % newsroom.promise(self, a), 1)
		_:
			_mood(Newsroom.NONE[0], Newsroom.NONE[1])
			_note(area, "No comment. The report ran without your side.", -1)
	_send(a.press, [Vector2(-9.5, 14), Vector2(-9.5, 70)] if Cars.has(area) else [Vector2(-9.5, -20), Vector2(-9.5, -60)])
	a.press.state = "leaving"
	a.press = null
	a.story = ""
	a.press_wait = 100.0


## What you promise the sheriff takes two agents for a while, so the gate keeps going. Then they use their own judgment again.
## What you promise the news holds longer, see newsroom.gd.
func _promise(a: Area, what: String) -> void:
	for who: Agent in [a.agents[2], a.agents[3]]:
		if not newsroom.post(who):
			order(a.key, who, what)
	a.promised = what
	a.promise = PROMISE


# ---------------------------------------------------------------- the world going on
func _step(dt: float) -> void:
	clock += dt
	if fmod(clock, 0.5) < dt:
		weather.step(clock)
	if clock >= day * DAY:
		_day_over()
		if stakes.over:
			return
	# feelings cool down when nothing happens
	_mood((55.0 - public) * dt * 0.0002, (55.0 - washington) * dt * 0.0002)
	waves.step(self, dt)
	for k in AREAS:
		var a: Area = areas[k]
		var now := weather.line(k)
		if ":" in now and now != _said.get(k, ""):  # only what changes something
			_note(k, now + ".", 0)
		_said[k] = now
		a.next -= dt * Waves.QUIET
		if a.next <= 0:
			_arrive(a)
			# Miami's people come off a ferry a few at a time, the others walk up one by one
			var full := maxf(0.0, a.waiting() - 9) * 3.0
			if k == "fl" and a.rng.randf() < 0.6:
				a.next = 2.5
			else:
				a.next = a.rng.randf_range(7, 13) * (1.9 if k == "fl" else 1.0) * (1.8 if dark() else 1.0) / _draw() + full
		if not a.open:
			a.closed_for += dt
			washington = minf(100, washington + dt * 0.004)
			if a.closed_for > 60:
				_call_press(a, "closed", a.closed_for - dt <= 60)
		if a.waiting() > 8:
			_feel(-dt * 0.03, -dt * 0.03)
		a.press_wait -= dt
		if a.promise > 0:
			a.promise -= dt
			if a.promise <= 0 and a.agents.any(func(o: Agent) -> bool: return o.order == a.promised):
				for o in a.agents:
					if o.order == a.promised and not newsroom.post(o):
						order(a.key, o, "auto")
		sea.step(self, a, dt)
		_line_up(a)
		cars.step(self, a, dt)
		patrol.step(self, a, dt)
		for g in a.groups.duplicate():
			_group(a, g, dt)
		if fmod(clock, 1.0) < dt:
			_assign(a)
		for g in a.agents:
			_agent(a, g, dt)
	if stories.walking:
		stories.step(dt, beside)
	stakes.step(self, dt)
	works.step(self, dt)
	trouble.step(self, dt)
	force.step(self, dt)
	newsroom.step(self)


## Word gets around: the more you let in, the more people set out; the more you turn back, the fewer.
func _draw() -> float:
	var n := 1.0
	for k in rules:
		n += {"in": 0.12, "process": 0.0, "back": -0.1}[rules[k]]
	return n - 0.24  # as it is under the rules you start with


## Someone comes. In a wave the plan already says who they are and whether they mean to go around: see Waves.Wave.who.
func _arrive(a: Area, plan := {}) -> Group:
	var w := []
	for k in KINDS:
		# word gets around: people come where they hear they will be let in
		w.append(MIX[a.key][k] * {"in": 1.25, "process": 1.0, "back": 0.75}[rules[k]])
	var g := Group.new()
	_id += 1
	g.id = _id
	g.place = _id
	g.wave = not plan.is_empty()
	g.by = plan.get("by", "foot")
	g.kind = plan.kind if plan else KINDS[a.rng.rand_weighted(PackedFloat32Array(w))]
	g.looks = {"family": ["mother", "child"], "asylum": [["elder"], ["youth"]][a.rng.randi() % 2], "worker": ["worker"], "visitor": [["youth"], ["elder"], ["mother"]][a.rng.randi() % 3]}[g.kind]
	stories.company(g, plan)
	g.tale = a.rng.randi() % 2
	g.skin = a.skins.get(g.looks[0], 0)
	a.skins[g.looks[0]] = g.skin + 1
	match g.kind:
		"worker":
			g.papers = "good" if a.rng.randf() < 0.68 else "forged"
		"visitor":
			g.papers = "good" if a.rng.randf() < 0.88 else "forged"
	g.honest = g.papers != "forged" and a.rng.randf() < 0.85 if g.papers == "none" else g.papers == "good"
	g.thirst = a.rng.randf_range(0.0, 0.62)
	g.pos = COME[a.key] + (Vector2.ZERO if a.key == "fl" else Vector2(0, a.rng.randf_range(-5, 5)))
	var shut := 0.0
	for k in rules:
		shut += 0.05 if rules[k] == "back" else 0.0
	var usual := 0.0 if plan else 0.05 + (0.05 if dark() else 0.0)  # a wave has its own share; a shut gate or a long line adds to it
	if plan.get("around", false) or a.rng.randf() < usual + shut + (0.0 if a.open else 0.22) + (0.08 if a.waiting() > 7 else 0.0):
		g.state = "runner"
		var v: float = plan.v if plan else a.rng.randf_range(24, 42) * (1.0 if a.rng.randf() < 0.7 else -0.5)
		_send(g, [Vector2(31, 0), Vector2(20, v), Vector2(0, v), Vector2(-24, v + 6)])
	else:
		_send(g, [Vector2(31, 0), Vector2(22, 0)])
	a.groups.append(g)
	cars.arrive(self, a, g)
	return g


## Where someone stands in line. It bends back and forth in front of the gate, so even a long one stays in sight.
static func line_spot(n: int) -> Vector2:
	if n < 8:
		return Vector2(3.0 + n * 2.1, 0.0)
	return Vector2(19.0 - n % 8 * 2.1 if n / 8 % 2 else 4.3 + n % 8 * 2.1, 3.2 * (n / 8))


## Where each person of a group stands: the first in the middle, the child at their hand, a father on the other side.
const BESIDE := [Vector2.ZERO, Vector2(0.75, -0.15), Vector2(-0.78, -0.1)]


static func beside(g: Group, i: int) -> Vector2:
	var fwd := g.form if g.form != Vector2.ZERO else (g.heading.normalized() if g.heading.length() > 0.01 else Vector2(-1, 0))
	var off: Vector2 = Vector2(1.0, 0.4) if g.kind == "press" and i == 1 else BESIDE[i]
	return g.pos + Vector2(fwd.y, -fwd.x) * off.x + fwd * off.y


## Everyone in line has a place in it, and moves up when it gets shorter.
func _line_up(a: Area) -> void:
	var l := a.line().filter(func(g: Group) -> bool: return not g.car)  # the lanes for cars are in cars.gd
	l.sort_custom(func(x: Group, y: Group) -> bool: return x.place < y.place)
	var lanes := []
	for i in (1 if Cars.has(a.key) else works.lanes(a.key)):
		lanes.append(true)
	for g in a.groups:
		if g.lane >= 0 and not g.car and g.state in ["check", "caught"]:
			lanes[g.lane] = false
	var n := 0
	var first := true  # whoever you are talking to does not hold up the people behind them
	for g in l:
		if g.state == "line" and a.open and not g.talking and g.flinched <= 0 and first and g.speed < 0.05:
			var free := -1
			for i in lanes.size():
				if lanes[i] and _staff(a, i):
					free = i
			if free >= 0:
				lanes[free] = false
				g.state = "check"
				g.lane = free
				g.t = 0
				_send(g, ([Vector2(3.0, LANES[free].y)] if n else []) + [Vector2(0.4, LANES[free].y), LANES[free]])
				continue
		var spot := line_spot(n)
		if g.state == "coming" and g.pos.distance_to(spot) < 1.0:
			g.state = "line"
		if g.flinched > 0:  # not back there yet
			if g.path.is_empty() and g.flinch != Vector2.ZERO:
				g.path = [g.pos + g.flinch] as Array[Vector2]
				g.flinch = Vector2.ZERO
		elif g.pos.distance_to(spot) > 0.3 and not g.talking and g.pos.x < 25.0 and g.stun <= 0:
			g.path = [spot] as Array[Vector2]
		if not g.talking:
			first = false
		n += 1


func _staff(a: Area, lane: int) -> Agent:
	for g in a.agents:
		if g.task == "gate" and g.lane == lane and g.pos.distance_to(Cars.desk(a.key, lane)) < 0.6:
			return g
	return null


func _group(a: Area, g: Group, dt: float) -> void:
	if g.acts:
		for i: int in g.acts.keys():
			g.acts[i].left -= dt
			if g.acts[i].left <= 0:
				g.acts.erase(i)
	g.flinched = maxf(0.0, g.flinched - dt)
	if g.stun > 0:
		force.rise(self, a, g, dt)
		return
	if g.state == "trouble":
		trouble.move(self, g, dt)
		return
	if g.state in ["custody", "care"]:
		trouble.jail.move(self, g, dt)
		return
	if g.wet and sea.group(self, a, g, dt):
		return
	if not g.seated:
		_walk(g, dt, RUN if g.state == "runner" else WALK, a)
	if g.car and g.state in ["leaving", "tent"]:  # their car takes them from here
		if g.car.phase == "lane" and not g.seated and g.path.is_empty():
			cars.step_in(g)
		return
	match g.state:
		"line", "coming":
			if g.state == "line":
				g.waited += dt
			g.thirst += dt * (cars.sun(g) if g.seated else 1.0) * (0.0035 if a.open else 0.006) * heat() * weather.thirst(a.key) * Stakes.THIRST[stakes.care_now()]
			if g.thirst > 1.0 and g.state == "line":
				g.state = "down"
				g.t = 0
				g.helped = false
				g.path.clear()
				a.count.down += 1
				stakes.collapsed(a.key)
				_feel(-4, -1)
				_note(a.key, "Someone collapsed in line.", -1)
				happened.emit(a.key, "collapse", g)
				_call_press(a, "collapse")
		"down":
			if g.helped:
				g.t += dt
				if g.t > 9:
					g.t = 0
					g.helped = false  # whoever helped them may have been called away: then someone else has to come
					if g.thirst < 0.5:
						g.state = "line"
						if g.car and not g.seated:  # back to the wheel
							g.state = "caught"
							_send(g, [g.car.door()])
		"check":
			var s := _staff(a, g.lane)
			if g.path.is_empty() and s and not g.talking:
				g.t += dt
				if g.t > (Stakes.CHECK_TIME[stakes.pay_now()] + (8.0 if careful else 0.0)) * weather.slow(a.key) * (Cars.READY if g.car else 1.0):
					var v: String = rules[g.kind]
					if v == "in":
						v = checks.agent_check(self, a, g)
					if v == "detain" and checks.detain(self, a.key, g, s) == "":
						return
					_settle(a, g, "process" if v == "detain" else v, false)
		"tent":
			if g.path.is_empty() and not g.talking:
				g.t += dt
				if g.t > (sea.tent_time(g) if g.wet else 70.0) and not (g.wet and sea.checked(self, a, g)):
					g.state = "leaving"
					if g.honest:
						stakes.released(a.key, Stakes.SEA_SHARE if g.wet else 1.0)
					_send(g, [Vector2(-9.5, 20), Vector2(-9.5, 70)] if g.honest else [Vector2(-3, 0), Vector2(3, -3), Vector2(30, -1), COME[a.key]])
		"leaving":
			if g.path.is_empty() and not g.talking:
				a.groups.erase(g)
		"runner":
			if g.path.is_empty():
				a.groups.erase(g)
				a.count.slipped += 1
				stakes.slipped(a.key)
				_feel(-0.5, -4)
				_mood(-level.slip.x, -level.slip.y)
				_note(a.key, "%s got past the fence." % ("A family" if g.kind == "family" else "Someone"), -1)
				happened.emit(a.key, "slipped", g)
				_call_press(a, "slipped")
		"caught":
			if g.path.is_empty():
				g.state = "line"
				if g.car:
					cars.step_in(g)


func _settle(a: Area, g: Group, v: String, by_you: bool) -> void:
	if g.wet:
		v = sea.settled(self, a, g, v)
	g.verdict = v
	g.lane = -1
	g.t = 0
	a.count[v] += 1
	stakes.settled(a.key, g, v)
	match v:
		"in":
			g.state = "leaving"
			if not g.car:
				_send(g, _through(g, [Vector2(-9.5, 4), Vector2(-9.5, 70)]))
			if g.papers == "forged" and by_you and g.file and g.file.shown:
				pass  # you had the papers in your hands; what you missed comes out later
			elif g.papers == "forged":
				_feel(0, -1.6)
				_note(a.key, "Papers that passed the check turned out to be forged.", -1)
				if a.rng.randf() < 0.4:
					_call_press(a, "forged")
			else:
				_feel(0.35, 0.15 if g.papers == "good" else -0.35)
		"process":
			g.state = "tent"
			_feel(-0.1, 0.2)
			var n := a.in_tent()
			if not g.car:
				_send(g, _through(g, [Vector2(-9.0, 7), TENT + Vector2(1.5 * (n % 3) - 1.5, 1.4 * (n / 3 % 2))]))
			if n > stakes.tent_room():
				_feel(-1.5, 0)
				_note(a.key, "The processing tent is over capacity.", -1)
				happened.emit(a.key, "crowded", g)
				_call_press(a, "crowded")
		"back":
			g.state = "leaving"
			if not g.car:
				_send(g, [Vector2(2.6, -2.6), Vector2(20, -5), Vector2(30, -1), COME[a.key]] if g.pos.x < 1 else [g.pos + Vector2(1, -3), Vector2(30, -1), COME[a.key]])
			if g.honest or g.kind == "family":
				_feel(-2.5, 0.8)
				if g.papers == "none":
					_call_press(a, "turned")
			else:
				_feel(0, 1.2)
	if g.car:
		cars.settle(self, g, v)
	happened.emit(a.key, v, g)
	if by_you:
		_note(a.key, "You decided: %s." % VERDICT_NAMES[v].to_lower(), 0)


## From the line you still have to walk through the gate first.
func _through(g: Group, rest: Array) -> Array:
	return ([Vector2(1.0, 0), Vector2(-3, 0)] if g.pos.x > 0 else []) + rest


# ---------------------------------------------------------------- agents
func _drop(g: Agent) -> void:
	g.task = ""
	g.lane = -1
	g.target = null
	g.busy = ""


## Shares out the work. Someone with an order only takes that kind of work; the rest go where they are needed.
func _assign(a: Area) -> void:
	for g in a.agents:
		if g.order in ["spot", "follow", "you", "off"]:
			g.task = g.order
	var can := func(kind: String) -> Array:
		return a.agents.filter(func(g: Agent) -> bool: return g.order == "auto" or g.order == kind)
	var taken := []
	var nearest := func(list: Array, to: Vector2) -> Agent:
		var best: Agent
		for g: Agent in list:
			if not g in taken and (not best or g.pos.distance_to(to) < best.pos.distance_to(to)):
				best = g
		return best
	var give := func(g: Agent, task: String, target: Group, lane: int) -> void:
		taken.append(g)
		if g.task != task or g.target != target or g.lane != lane:
			g.busy = ""
		g.task = task
		g.target = target
		g.lane = lane
	var pick := func(kind: String, task: String, target: Group, to := Vector2.INF) -> void:
		var list: Array = can.call(kind)
		for g: Agent in list:  # whoever is already on it stays on it
			if g.task == task and g.target == target and not g in taken:
				give.call(g, task, target, -1)
				return
		var g: Agent = nearest.call(list, target.pos if to == Vector2.INF else to)
		if g:
			give.call(g, task, target, -1)
	for g in a.groups:
		if g.state == "down" and not g.helped:
			pick.call("help", "help", g)
	sea.assign(self, a, taken, give)  # people in the water come first
	trouble.staff(self, a, taken, give)
	for g in a.groups:
		if g.state == "runner" and _seen(a, g):
			pick.call("fence", "chase", g, _cut_off(g))
	var want := 1 if a.waiting() < 3 else (2 if a.waiting() < 5 else 3)
	var n := -1
	var posts := cars.posts(self, a)
	if Cars.has(a.key):
		want = maxi(want, cars.fronts(a))
	for i: int in posts:
		n += 1
		var checking := a.groups.any(func(g: Group) -> bool: return g.state == "check" and g.lane == i)
		if n >= want and not checking and not a.agents.any(func(g: Agent) -> bool: return g.order == "gate" and not g in taken):
			continue
		var list: Array = can.call("gate")
		var now := list.filter(func(g: Agent) -> bool: return g.task == "gate" and g.lane == i and not g in taken)
		# whoever stands at another booth that is needed stays there: it is a long walk, and that lane would wait too
		var free := list.filter(func(g: Agent) -> bool: return not (Cars.has(a.key) and g.task == "gate" and g.lane != i and g.lane in posts))
		var g: Agent = now[0] if now else nearest.call(free, Cars.desk(a.key, i))
		if g:
			give.call(g, "gate", null, i)
	# whoever is already giving someone water finishes that first
	for g in a.agents:
		if g.task == "help" and not g in taken and g.target and g.target.state in ["line", "coming", "check", "down"] and g.target.thirst > 0.03 and g.order in ["auto", "help"]:
			taken.append(g)
	# in the shade of a car thirst hardly grows, so waiting for a parched driver is waiting for nothing: from when you could give them a bottle too
	var dry := a.line().filter(func(g: Group) -> bool: return g.thirst > (Cars.DRY if g.seated else 0.42))
	dry.sort_custom(func(x: Group, y: Group) -> bool: return x.thirst > y.thirst)
	for g: Group in dry.slice(0, 2):
		if a.agents.any(func(o: Agent) -> bool: return o in taken and o.target == g):
			continue
		pick.call("help", "help", g)
	for g in a.agents:
		if g in taken or g.order in ["spot", "follow", "you", "off"]:
			continue
		give.call(g, {"gate": "gate", "help": "wait"}.get(g.order, "patrol"), null, -1)


## A runner is only noticed when someone is out along the fence, or close by, or when a camera or a light gives them away.
func _seen(a: Area, r: Group) -> bool:
	if r.spotted:
		return true
	var clear := weather.sight(a.key)
	if dark() and works.lit(a.key, r.pos) and a.agents.any(func(g: Agent) -> bool: return g.pos.distance_to(r.pos) < Works.LIT * clear):
		return true
	return a.agents.any(func(g: Agent) -> bool: return g.target == r or g.pos.distance_to(r.pos) < (SIGHT if g.task in ["patrol", "you", "shore"] else BUSY_SIGHT) * (0.7 if dark() else 1.0) * clear)


## Where to stop a runner. With a camera on them you know where they are heading, and can be there first.
func _cut_off(r: Group) -> Vector2:
	if r.pos.x < -0.8:
		return r.pos
	if r.spotted and r.pos.y < 60:  # there is no fence on the beach
		for p in r.path:
			if p.x < 1.0:
				return Vector2(-1.4, p.y)
	return Vector2(-1.4, r.pos.y)


func _agent(a: Area, g: Agent, dt: float) -> void:
	if g == driven:
		g.speed = g.pos.distance_to(player) / dt
		g.pos = player
		g.heading = player_face
		return
	if g.floored > 0:
		g.floored -= dt
		g.speed = 0
		return
	if g.talking:
		g.speed = 0
		if player.distance_to(g.pos) > 0.3:
			g.heading = (player - g.pos).normalized()
		return
	var to := g.pos
	var fast := false
	var face := Vector2(1, 0)
	var busy := ""
	match g.task:
		"gate":
			to = Cars.desk(a.key, g.lane) if g.lane >= 0 else Vector2(-5.4, -2.6 + g.id * 1.7)
			for q in a.groups:
				if q.state == "check" and q.lane == g.lane and q.path.is_empty():
					busy = "check"
					face = q.pos - g.pos
			if busy == "" and Cars.has(a.key) and g.lane:
				face = Vector2(0.6, 1)  # toward the next car
		"patrol":
			var ends := (Vector2(-56, -37) if Cars.has(a.key) else Vector2(-20, -5)) if g.id % 2 == 0 and a.agents.filter(func(o: Agent) -> bool: return o.task == "patrol").size() > 1 else Vector2(9, 40)
			to = Vector2(-2.2, ends.y if g.beat > 0 else ends.x)
			if g.pos.distance_to(to) < 1.0:
				g.beat = -g.beat
		"chase":
			var r := g.target
			if not r or r.state != "runner":
				g.task = ""
			else:
				fast = true
				to = r.pos if r.pos.x < -0.8 or r.wet and g.pos.x > 0.8 else _cut_off(r)
				if g.pos.distance_to(r.pos) < 2.6:
					catch_(a, r, g)
					g.task = ""
		"help":
			var q := g.target
			if not q or not q in a.groups or q.state not in ["line", "coming", "down", "check"]:
				g.task = ""
			else:
				to = Cars.beside(q)
				fast = q.state == "down" or g.pos.distance_to(to) > 3
				face = q.pos - g.pos
				if g.pos.distance_to(to) < 0.8:
					busy = "help"
					q.thirst -= dt * Stakes.HELP_RATE[stakes.pay_now()]
					if q.state == "down":
						q.helped = true
					if q.thirst <= 0.02:
						q.thirst = 0
						q.helped = q.state == "down"  # they still need a moment to get up
						a.count.helped += 1
						_feel(0.8, 0)
						g.task = ""
		"rescue", "tend", "mind", "shore":
			var o := sea.act(self, a, g, dt)
			to = o[0]
			fast = o[1]
			face = o[2]
			busy = o[3]
		"wait", "off":
			to = WATER + Vector2(-1.1, (g.id - 1.5) * 1.1)
			if g.task == "off":  # as far from you as the shift allows
				to += Vector2(-1.6, 2.4)
				if clock >= g.sulk:
					g.order = "auto"
					g.task = ""
					_note(a.key, "%s is back at work." % g.name, 0)
		"spot":
			to = g.spot
		"follow":
			if player_area == a.key:
				to = player + Vector2(-0.6 - 0.5 * (g.id / 2), 1.7 if g.id % 2 else -1.7)
				fast = g.pos.distance_to(to) > 5
				if g.pos.distance_to(to) < 1.6:
					to = g.pos
			else:
				g.order = "auto"
				g.task = ""
		"trouble", "jail":
			var q := trouble.work(self, a, g, dt)
			to = q.to
			face = q.face
			fast = q.fast
			busy = q.busy
	to = patrol.agent(self, a, g, Cars.reach(a, to), dt)
	if to == Vector2.INF:  # at the wheel
		return
	var last := to
	to = Sea.toward(a.key, g.pos, to)
	var d := to - g.pos
	# the only way through the fence is the gate
	if signf(to.x) != signf(g.pos.x) and absf(g.pos.x) + absf(to.x) > 0.5:
		var way := Vector2(-2.4, 2.4)
		var least := INF
		for q: Vector2 in Cars.openings(a.key):
			var far := absf(g.pos.y - clampf(g.pos.y, q.x, q.y)) + absf(to.y - clampf(to.y, q.x, q.y))
			if far < least:
				least = far
				way = q
		if g.pos.y < way.x or g.pos.y > way.y:
			d = Vector2(-1.2 if g.pos.x < 0 else 1.6, clampf(g.pos.y, way.x + 0.4, way.y - 0.4)) - g.pos
		elif to.y < way.x or to.y > way.y:  # all the way through before turning, or they hang on the gatepost
			d = Vector2(1.2 if g.pos.x < 0 else -1.2, clampf(g.pos.y, way.x + 0.4, way.y - 0.4)) - g.pos
	if g.task != "patrol" and last.distance_to(g.pos) > 30:
		fast = true  # a long way to go
	var top := RUN + 0.35 if fast else WALK
	if a.key in Sea.COAST and g.pos.y > 80:
		top = Sea.pace(a.key, g.pos, top)
	if d.length() > 0.25:
		g.speed = move_toward(g.speed, minf(top, 0.4 + d.length() * 1.5), dt * 4)
		var from := g.pos
		g.pos = Cars.walk(a, from, d.normalized() * minf(g.speed * dt, d.length()), g.pos + d)
		g.heading = (g.pos - from).normalized() if g.pos != from else d.normalized()
		g.busy = ""
	else:
		g.speed = 0
		if face.length() > 0.1:
			g.heading = face.normalized()
		g.busy = busy


# ---------------------------------------------------------------- the news
## fresh is false when this is still the same thing going on, not something new.
func _call_press(a: Area, story: String, fresh := true) -> void:
	if not newsroom.comes(self, a.key, story, fresh) or a.press or a.press_wait > 0:
		return
	newsroom.sent(self, a.key, story)
	var g := Group.new()
	_id += 1
	g.id = _id
	g.kind = "press"
	g.looks = ["reporter", "camera"]
	g.state = "asking"
	# where cars leave on that side, the crew comes from the other one
	g.pos = Vector2(-9.5, 60) if Cars.has(a.key) else Vector2(-9.5, -46)
	_send(g, [Vector2(-9.5, 14 if Cars.has(a.key) else -14), PRESS])
	a.groups.append(g)
	a.press = g
	a.story = story
	_note(a.key, "A news crew is on its way to ask about this.", -1)
	happened.emit(a.key, "press", g)


func press_ready(a: Area) -> bool:
	return a.press != null and a.press.path.is_empty()


# ---------------------------------------------------------------- small things
func _send(g: Group, way: Array) -> void:
	g.path.clear()
	g.squeeze = false
	var from := g.pos
	for p: Vector2 in way:
		if g.wet:
			g.path.append_array(Sea.way(g.wet.area, from, p))
			from = p
		g.path.append(p)


func _walk(g: Group, dt: float, top: float, a: Area = null) -> void:
	if g.state == "asking" and g.path.is_empty():
		g.t += dt
		g.speed = 0
		if player_area:
			g.heading = (player - g.pos).normalized() if player.distance_to(g.pos) < 12 else Vector2(1, 0.6)
		if g.t > Newsroom.STAY:
			for k in AREAS:
				if areas[k].press == g:
					answer(k, "none")
		return
	if not g.talking:
		g.form = Vector2.ZERO
	elif g.form == Vector2.ZERO:
		g.form = g.heading.normalized() if g.heading.length() > 0.01 else Vector2(-1, 0)
	if g.path.is_empty() or g.talking:
		g.speed = 0
		if g.talking and player.distance_to(g.pos) > 0.3:  # whatever they were doing, now they look at you
			g.heading = (player - g.pos).normalized()
		elif g.flinched > 0 and g.state != "check":
			pass  # still looking back at it
		elif g.state in ["line", "check", "down"]:
			g.heading = Vector2(-1, 0)
		return
	var d := g.path[0] - g.pos
	g.speed = move_toward(g.speed, top, dt * 3)
	if d.length() <= g.speed * dt + 0.02:
		g.pos = g.path.pop_front()
	else:
		var from := g.pos
		var go := d.normalized() * g.speed * dt
		if a and g.squeeze:
			g.pos = Cars.squeeze(a, from, go)
		else:
			g.pos = Cars.walk(a, from, go, g.path[0]) if a else from + go
		d = g.pos - from
	if d.length() > 0.001:
		g.heading = d.normalized()


## Trust moved by what happens at the border.
func _feel(p: float, w: float) -> void:
	_mood(p * FEEL, w * FEEL)


func _mood(p: float, w: float) -> void:
	public = clampf(public + p, 0, 100)
	washington = clampf(washington + w, 0, 100)


func _note(area: String, text: String, tone: int) -> void:
	log.push_front({"t": clock, "area": area, "text": text, "tone": tone})
	if tone:
		var key := area + text
		if not key in _led:
			_led[key] = {"area": area, "text": text, "tone": tone, "n": 0, "report": _is_report(text)}
		_led[key].n += 1
	if log.size() > 60:
		log.pop_back()


func _is_report(text: String) -> bool:
	return ["Police:", "Care worker:", "Sheriff", "Hospital", "Mayor", "Bodycam", "Jail:", "Records office:", "President:", "Washington:", "News:"].any(func(p: String) -> bool: return text.begins_with(p))


## One word for how an area is doing, for the map: calm, busy, trouble.
func state(area: String) -> String:
	var a: Area = areas[area]
	if sea.trouble(area, a):
		return "trouble"
	if a.press or not a.open or stakes.pressure(area) >= Stakes.OVERWHELMED or a.groups.any(func(g: Group) -> bool: return g.state == "down" and not g.helped) or a.waiting() > 9 or (trouble.here(area) and trouble.here(area).heat >= 2):
		return "trouble"
	return "busy" if a.waiting() > 5 or a.in_tent() >= stakes.tent_room() or stakes.pressure(area) >= Stakes.STRAINED else "calm"
