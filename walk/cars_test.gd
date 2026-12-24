extends "res://border_test.gd"
## People who come by car: the queue, the booths, every verdict, and nobody ever inside a car they do not sit in.
## godot --headless --path walk -s res://cars_test.gd -- drive      or days, or nothing for the queue and the booths. Part of tools-src/border_test.sh.


func _init() -> void:
	var part := OS.get_cmdline_user_args()
	match part[0] if part else "":
		"drive":
			_driving()
		"days":
			_days()
		_:
			_coming()
			_verdicts()
			_full_yard()
			_staff_and_water()
			_doors()
			_in_person()
			_people_first()
			_on_foot()
			_waves()
	if not done:
		check(false, "the tests ran to the end")
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


## Texas without anyone, at this hour of the shift, with its agents out of the way.
func empty(seed_ := 4, clock := 3.0 * Border.HOUR) -> Border:
	var b := Border.new(seed_)
	b.trouble.on = false
	b.waves.today.clear()
	b.waves.tomorrow.clear()
	b.clock = clock
	b.weather.fixed.tx = {}
	b.weather.step(clock)
	var a: Border.Area = b.areas.tx
	a.groups.clear()
	a.cars.clear()
	a.next = 1e9
	for g in a.agents:
		g.order = "spot"
		g.spot = Vector2(-9, 20 + g.id)
		g.pos = g.spot
	return b


## One more car, with somebody honest in it, at the end of a lane.
func drive_up(b: Border, kind := "sedan", lane := 1, who := "visitor") -> Border.Group:
	var a: Border.Area = b.areas.tx
	var g := Border.Group.new()
	b._id += 1
	g.id = b._id
	g.kind = who
	g.looks = {"family": ["mother", "child"], "asylum": ["elder"], "worker": ["worker"], "visitor": ["youth"]}[who]
	g.papers = "none" if who in ["family", "asylum"] else "good"
	g.state = "coming"
	var c := Cars.Car.new()
	b.cars._id += 1
	c.id = b.cars._id
	c.kind = kind
	c.speed = Cars.FAST
	c.lane = lane
	c.group = g
	var last := 40.0
	for o in a.cars:
		if o.lane == lane and o.phase == "lane":
			last = maxf(last, o.tail().x + 8.0 + c.size().len)
	c.axle = Vector2(last, Cars.AT.tx.lanes[lane - 1])
	g.car = c
	g.seated = true
	a.groups.append(g)
	a.cars.append(c)
	b.cars._sit(c)
	return g


## What is wrong right now: cars that touch, and people inside a car who do not sit in it.
func faults(b: Border) -> String:
	var a: Border.Area = b.areas.tx
	for i in a.cars.size():
		var c: Cars.Car = a.cars[i]
		for j in range(i + 1, a.cars.size()):
			var o: Cars.Car = a.cars[j]
			if Cars.touch(c.mid(), c.dir, c.size(), o.mid(), o.dir, o.size()):
				return "%s %s and %s %s touch at %s" % [c.kind, c.phase, o.kind, o.phase, c.mid()]
		if c.speed > 0.0:
			for p in b.cars._people(b, a):
				var d: Vector2 = p - c.mid()
				if absf(d.dot(c.dir)) < c.size().len / 2 - 0.1 and absf(d.dot(c.dir.orthogonal())) < c.size().wide / 2 - 0.1:
					return "%s (%s, at %s going %.1f) drives over somebody at %s: %s" % [c.kind, c.phase, c.mid(), c.speed, p, (a.agents + a.groups).filter(func(o: RefCounted) -> bool: return o.pos == p).map(func(o: RefCounted) -> String: return (o.task + " lane %d" % o.lane) if o is Border.Agent else o.kind + " " + o.state)]
	return ""


func watch(b: Border, sec: float) -> String:
	for i in int(sec / Border.STEP):
		b.tick(Border.STEP)
		var bad_ := faults(b)
		if bad_:
			return bad_
	return ""


func until(b: Border, sec: float, ok: Callable) -> bool:
	for i in int(sec / Border.STEP):
		if ok.call():
			return true
		b.tick(Border.STEP)
	return ok.call()


func _coming() -> void:
	# who comes how
	var by_car := 0
	var n := 0
	var out := 0
	for s in range(1, 9):
		var b := Border.new(s)
		for k: String in ["ca", "fl"]:
			check(b.areas[k].cars.is_empty(), "nobody drives up in %s yet" % Border.NAMES[k]) if s == 1 else null
		var known := {}
		for i in 1200:
			b.tick(0.5)
			for g in b.areas.tx.groups:
				if g.id in known or g.kind == "press":
					continue
				known[g.id] = true
				if g.state == "runner" and not g.car:
					out += 1
				elif g.state in ["coming", "line", "check"]:
					n += 1
					by_car += int(g.car != null)
	var share := by_car / float(n)
	check(share > 0.7 and share < 0.9, "about 8 in 10 groups at the gate come by car (%d of %d)" % [by_car, n])
	check(n > by_car and out > 0, "the others walk, and people still go around through the desert (%d)" % out)
	# the queue: in order, apart, at the line
	var b := empty()
	var gs := []
	for kind: String in ["pickup", "compact", "van", "old", "suv", "sedan"]:
		gs.append(drive_up(b, kind))
	check(watch(b, 60) == "", "six cars drive up without touching")
	var cars := gs.map(func(g: Border.Group) -> Cars.Car: return g.car)
	var ok := true
	var least := INF
	var most := 0.0
	for i in range(1, 6):
		var room: float = cars[i].nose().x - cars[i - 1].tail().x
		ok = ok and room > 0.0
		least = minf(least, room)
		most = maxf(most, room)
	check(ok and least > 1.2 and most < 3.6, "they stand one behind the other in the order they came, %.1f to %.1f m apart" % [least, most])
	check(cars.all(func(c: Cars.Car) -> bool: return c.speed == 0.0 and c.still()) and gs.all(func(g: Border.Group) -> bool: return g.state == "line" and g.seated), "all of them stand still and wait in their seats %s" % [gs.map(func(g: Border.Group) -> String: return "%s %.1f" % [g.state, g.car.speed])])
	check(absf(cars[0].seat().x - Cars.WINDOW) < 0.3, "the first driver's window is at the booth")
	check(cars[0].nose().x > -5.1, "and its nose stays short of the barrier (%.2f)" % cars[0].nose().x)
	check(Cars.words(b.areas.tx) == "6 cars waiting", "the line in words: %s" % Cars.words(b.areas.tx))
	check(b.cars.sun(gs[1]) < 0.75, "waiting in a car makes thirsty more slowly than in the sun")
	var had: float = b.cars.sun(gs[1])
	cars[1].waited = 400.0
	check(b.cars.sun(gs[1]) > had, "but a long wait tells")
	# the lane clears, the others move up
	b.decide("tx", gs[0], "in")
	check(watch(b, 40) == "", "nobody touches while the queue moves up")
	check(absf(cars[1].seat().x - Cars.WINDOW) < 0.3 and cars[2].nose().x > cars[1].tail().x, "the next car is at the booth, and the rest moved up")
	# every kind stops short of the barrier
	for kind: String in Cars.SIZE:
		b = empty()
		var g := drive_up(b, kind)
		until(b, 40, func() -> bool: return g.state == "line")
		check(g.state == "line" and g.car.nose().x > -5.1 and g.car.size().high < 4.8, "a %s fits: %.2f m to the barrier" % [kind, g.car.nose().x + 5.33])


func _verdicts() -> void:
	for night: bool in [false, true]:
		for by_car: bool in [true, false]:
			for v: String in ["in", "process", "back"]:
				var b := empty(4, (15.0 if night else 3.0) * Border.HOUR)
				var a: Border.Area = b.areas.tx
				var g := drive_up(b, "suv" if v == "in" else "pickup")
				if not by_car:
					a.cars.clear()
					g.car = null
					g.seated = false
					g.pos = Vector2(4, 0)
					g.state = "line"
				until(b, 40, func() -> bool: return g.state in ["line", "check"])
				var count: int = a.count[v]
				b.decide("tx", g, v)
				var what := "%s %s, %s" % ["by car" if by_car else "on foot", "at night" if night else "by day", Border.VERDICT_NAMES[v].to_lower()]
				check(a.count[v] == count + 1 and g.verdict == v, "%s: counted once" % what)
				var got_out := false
				var bad_ := ""
				var up := 0.0
				for i in 4000:
					b.tick(0.1)
					a.next = 1e9
					bad_ = bad_ if bad_ else faults(b)
					got_out = got_out or by_car and not g.seated
					up = maxf(up, b.cars.arms.tx[0])
					if not g in a.groups:
						break
				check(bad_ == "" and not g in a.groups and a.cars.is_empty(), "%s: they get to where they were told to go (%s)" % [what, bad_ if bad_ else "gone"])
				if by_car:
					check(up > 0.9 and b.cars.arms.tx[0] == 0.0, "%s: the barrier opens and shuts again" % what)
					check(got_out == (v == "process"), "%s: they get out only in secondary inspection" % what)
	# detained: into handcuffs, and an agent drives the car away
	var b := empty()
	var a: Border.Area = b.areas.tx
	var g := drive_up(b, "old", 1, "worker")
	until(b, 40, func() -> bool: return g.state == "line")
	g.honest = false
	g.papers = "forged"
	var c := g.car
	for i in 3000:  # somebody whose papers are false
		g.file = Papers.make(g, Papers.today(b), i)
		if g.file.truth == "false":
			break
	b.player_area = "tx"
	b.player = Cars.desk("tx", 1)
	var said := b.checks.detain(b, "tx", g)
	check(said == "", "somebody in a car can be detained (%s)" % said)
	check(g.car == null and not g.seated and c.officer, "whoever is detained leaves the car behind")
	b.player_area = ""
	check(until(b, 200, func() -> bool: return not c in a.cars), "and an agent drives it away")
	# four in a row to secondary, with everything clear of each other
	b = empty(9)
	for i in 10:
		drive_up(b, Cars.SIZE.keys()[i % 6], 1 + i % 2)
	var bad_ := ""
	for i in 6000:
		b.tick(0.1)
		b.areas.tx.next = 1e9
		bad_ = bad_ if bad_ else faults(b)
		for q in b.areas.tx.groups.duplicate():
			if q.car and q.car.phase == "lane" and q.car.plan == "" and q.state == "line" and absf(q.car.seat().x - Cars.WINDOW) < 0.3:
				b.decide("tx", q, "process")
	check(bad_ == "" and b.areas.tx.cars.is_empty(), "ten cars sent to secondary at once all find a bay and leave (%d left) %s" % [b.areas.tx.cars.size(), bad_])


## Secondary full for a long time, with every kind of car next to every other: people walk between them while the next ones turn in.
## Once a car waited for people who could not get past it either, and nobody came through Texas anymore.
func _full_yard() -> void:
	var bad_ := ""
	var most := 0.0
	var left := 0
	for s in range(1, 9):
		var b := empty(s)
		var a: Border.Area = b.areas.tx
		var r := RandomNumberGenerator.new()
		r.seed = s
		for i in 40:
			drive_up(b, Cars.SIZE.keys()[r.randi() % 6], 1 + i % 2)
		for i in 9000:
			b.tick(0.1)
			a.next = 1e9
			if i % 3 == 0 and not bad_:
				bad_ = faults(b)
			for c in a.cars:
				most = maxf(most, c.stuck)
			for q in a.groups:
				q.thirst = 0.0
				if q.car and q.car.phase == "lane" and q.car.plan == "" and q.state == "line" and absf(q.car.seat().x - Cars.WINDOW) < 0.3:
					b.decide("tx", q, "process")
			if a.cars.is_empty():
				break
		left += a.cars.size()
	check(bad_ == "" and most < 30.0 and left == 0, "eight times 40 cars through a full secondary: nobody is boxed in (%.0f s the longest wait, %d left) %s" % [most, left, bad_])


## Every lane has a line of its own, so each needs somebody; and people in cars get water, though they hardly get parched.
func _staff_and_water() -> void:
	var b := empty()
	var a: Border.Area = b.areas.tx
	for g in a.agents:
		g.order = "auto"
	var lanes := b.works.lanes("tx")
	for lane in range(1, lanes + 1):
		drive_up(b, "sedan", lane)
	var on := func() -> Array:
		return a.agents.filter(func(g: Border.Agent) -> bool: return g.task == "gate").map(func(g: Border.Agent) -> int: return g.lane)
	until(b, 60.0, func() -> bool: return b.cars.fronts(a) >= mini(lanes, 2))
	b._assign(a)
	var had: Array = on.call()
	had.sort()
	check(had.size() >= mini(lanes, 2) and had.size() == b.cars.fronts(a), "a lane with a car at the front has an agent, with only %d cars waiting: %s" % [a.waiting(), had])
	b = empty()
	a = b.areas.tx
	var g := drive_up(b)
	until(b, 40.0, func() -> bool: return g.car.speed == 0.0 and g.state == "line")
	for o in a.agents:
		o.order = "help"
	g.thirst = Cars.DRY - 0.05
	b._assign(a)
	var early := a.agents.any(func(o: Border.Agent) -> bool: return o.task == "help")
	g.thirst = Cars.DRY + 0.05
	var trust := b.public
	var given := a.count.helped as int
	check(not early and until(b, 40.0, func() -> bool: return a.count.helped > given) and g.thirst < 0.1 and b.public > trust, "somebody thirsty in a car gets water, as soon as you could give it to them")


## What lane `talk` builds on.
func _doors() -> void:
	var b := empty()
	var g := drive_up(b)
	check(not Cars.still(g) or g.car.speed == 0.0, "a car on its way does not count as standing")
	b.tick(1.0)
	b.cars.hold_door(g, 2.0)
	check(g.car.speed > 0.0 and not Cars.still(g) and g.car.open == 0.0, "nobody opens the door of a moving car")
	until(b, 40, func() -> bool: return g.state == "line")
	check(Cars.still(g), "at the booth it stands still")
	check(Cars.beside(g).distance_to(g.car.seat()) < 1.6 and Cars.beside(g).y < g.car.seat().y, "you stand at the driver's window")
	b.cars.step_out(g)
	check(not g.seated and g.car.open > 0.0 and g.pos.distance_to(g.car.door()) < 0.01, "they get out through the open door")
	b.decide("tx", g, "in")
	g.path.clear()
	g.pos += Vector2(0.5, -1.5)
	var at := g.car.axle
	g.talking = true
	run(b, 5)
	check(g.car.axle == at and g.car.open == 0.0, "the car waits for them, and the door has shut")
	g.talking = false
	check(until(b, 30, func() -> bool: return b.cars.get_in(b, g)) and g.seated, "they walk back and sit down")
	check(until(b, 60, func() -> bool: return not g in b.areas.tx.groups), "and drive on")


## You deal with each person in a car: at the window, out of it, in handcuffs, on the ground.
func _in_person() -> void:
	var b := empty()
	b.player_area = "tx"
	b.player = Vector2(-9, 0)
	var g := drive_up(b)
	b.tick(0.5)
	check(g.seat.moving and b.force.why_not(b, "tx", g, 0, "cuffs") == "The car is moving", "nobody is taken out of a moving car")
	until(b, 40, func() -> bool: return g.state == "line")
	b.player = Cars.beside(g)
	b.tick(0.1)
	check(not g.seat.moving and g.seat.door.distance_to(g.car.door()) < 0.01 and Force.where(g, 0).distance_to(g.car.seat()) < 0.01, "at the booth it is known where they sit and where their door is")
	check(b.force.why_not(b, "tx", g, 0, "taser") == "Ask them to step out first" and b.force.why_not(b, "tx", g, 0, "grab") != "", "no taser through a car window")
	b.cars.ask_out(g)
	g.talking = true
	run(b, 0.5)
	check(g.seated and g.car.open > 0.0, "ask them out and the door opens")
	run(b, 1.0)
	check(not g.seated and g.seat.is_empty() and absf(g.pos.distance_to(g.car.door()) - 0.8) < 0.1, "then they stand beside it, clear of you at the door")
	g.talking = false
	check(until(b, 10, func() -> bool: return g.seated) and not g.seat.is_empty(), "leave it at that and they get back in")
	# handcuffs, straight from the seat
	b.player = Cars.beside(g) + Vector2(0, -0.8)
	var c := g.car
	check(b.force.use(b, "tx", g, 0, "cuffs") == "" and b.force.cuffing.stage == "out", "handcuffs for the driver: out of the car first")
	run(b, 1.5)
	check(b.force.cuffing.get("stage") == "turn" and not g.seated, "beside it they turn around")
	run(b, Force.DONE)
	check(g.state == "custody" and g.car == null and c.officer, "and an agent looks after the car")
	# the taser, on someone who has stepped out
	b = empty()
	b.player_area = "tx"
	g = drive_up(b)
	var next := drive_up(b)
	until(b, 60, func() -> bool: return g.state == "line" and next.state == "line")
	b.player = Cars.beside(g) + Vector2(0, -1.5)
	b.cars.ask_out(g)
	g.talking = true
	run(b, 1.5)
	b.force._down(b, b.areas.tx, g, 0, "taser")
	run(b, 3)
	check(g.stun > 0.0 and not g.seated and g.car.speed == 0.0, "someone on the ground, and the car waits")
	check(until(b, 60, func() -> bool: return g.seated), "they get up and back in")
	b.decide("tx", g, "in")
	check(until(b, 60, func() -> bool: return not g in b.areas.tx.groups and next.car.speed == 0.0 and next.car.nose().x < 1.0), "and the queue moves on")
	# a family: the child first, and one of two parents
	b = empty()
	b.player_area = "tx"
	g = drive_up(b, "van", 1, "family")
	g.looks.append("worker")
	until(b, 40, func() -> bool: return g.state == "line")
	b.player = Cars.beside(g) + Vector2(0, -0.4)
	b.tick(0.1)
	check(range(3).all(func(i: int) -> bool: return Force.where(g, i).distance_to(g.car.seat([0, 2, 1][i])) < 0.01), "each of a family has a seat of their own")
	check(b.force.why_not(b, "tx", g, 0, "cuffs") == "The child first", "a parent only once the child stands aside")
	g.talking = true
	b.cars.ask_out(g)
	run(b, 1.5)
	check(range(3).all(func(i: int) -> bool: return not Cars.solids(b.areas.tx, 0.0).any(func(q: Array) -> bool: return Cars._inside(q, Border.beside(g, i)))), "all three stand beside the car, nobody in it")
	b.stories.aside(b, g, 1, Border.beside(g, 1))
	run(b, 5)
	c = g.car
	b.player = Border.beside(g, 2) + Vector2(0, -0.9)
	check(b.force.use(b, "tx", g, 2, "cuffs") == "", "the father alone (%s)" % b.force.why_not(b, "tx", g, 2, "cuffs"))
	run(b, Force.DONE + 0.2)
	var held := b.trouble.jail.of_area("tx")
	check(held.size() == 1 and held[0].g.looks == ["worker"] and g.looks == ["mother", "child"], "only he is in handcuffs")
	b.areas.tx.agents[0].order = "gate"
	check(until(b, 40, func() -> bool: return g.car == c and g.seated and c.phase != "lane"), "and she drives on to secondary with the child (%s %s %s)" % [g.state, g.seated, c.phase])
	until(b, 40, func() -> bool: return c.phase == "bay" and held[0].stage == "in")
	b.trouble.jail.let_go(b, b.trouble.jail.of_area("tx")[0])
	check(until(b, 90, func() -> bool: return g.looks == ["mother", "child", "worker"]) and b.stories.of(b, g).souls.size() == 3, "let him go, and he is with them again")
	check(until(b, 200, func() -> bool: return not g in b.areas.tx.groups) and c.gone, "and they drive on together")


## Cars stop for people, whoever they are.
func _people_first() -> void:
	var b := empty()
	var g := drive_up(b)
	b.player_area = "tx"
	b.player = Vector2(20, Cars.AT.tx.lanes[0])
	run(b, 30)
	check(g.car.nose().x > 20.3 and g.car.speed == 0.0, "a car stops for you on the way to the booth (%.1f m)" % (g.car.nose().x - 20.0))
	b.player = Vector2(20, 5)
	until(b, 40, func() -> bool: return g.state == "line")
	b.player = Vector2(-9.0, Cars.AT.tx.lanes[0])
	b.decide("tx", g, "in")
	run(b, 20)
	check(g.car.nose().x > -8.7, "and behind the barrier")
	b.player_area = ""
	check(until(b, 60, func() -> bool: return not g in b.areas.tx.groups), "it goes on once you step aside")
	for from: Vector2 in [Vector2(20, Cars.AT.tx.lanes[0]), Vector2(9, Cars.AT.tx.lanes[1] - 0.8), Vector2(-9, Cars.AT.tx.lanes[0]), Vector2(-11, -45), Vector2(30, Cars.AT.tx.out)]:
		b = empty()
		b.cars.fill(b, b.areas.tx, 10)
		b.cars.chiefs.tx = Cars.reach(b.areas.tx, from)
		var hit := 0
		var off := -1.0
		for i in 600:
			b.tick(0.1)
			var p: Vector2 = b.cars.chiefs.tx
			for c in b.areas.tx.cars:
				var d: Vector2 = p - c.mid()
				if absf(d.dot(c.dir)) < c.size().len / 2 - 0.05 and absf(d.dot(c.dir.orthogonal())) < c.size().wide / 2 - 0.05:
					hit += 1
			if off < 0.0 and not Cars.driveway("tx", p):
				off = i * 0.1
		check(hit == 0 and off >= 0.0 and off < 25.0, "you go up and leave your chief at %s: they are off the road after %.0f s, and no car touches them (%d)" % [from, off, hit])
	done = true


## The agency's own car: what stops it, and the agents who take it.
func _driving() -> void:
	var b := empty()
	var a: Border.Area = b.areas.tx
	var r := b.patrol.of("tx")
	var c := r.car
	for g in a.agents:
		g.spot = Vector2(-40, 60 + g.id)
		g.pos = g.spot
	b.player_area = "tx"
	check(b.patrol.of("ca") == null and not b.patrol.can_enter("tx", Vector2(0, 0)) and b.patrol.can_enter("tx", c.door()), "you get in at the door, not from anywhere")
	b.patrol.enter("tx")
	var go := func(want: Vector2, brake: bool, sec: float) -> void:
		for i in int(sec * 60):
			b.patrol.move(b, a, r, want, brake, 1.0 / 60.0)
			b.player = c.seat()
	go.call(Vector2(0, 1), false, 6.0)
	check(c.speed > 15.0 and c.speed <= Patrol.TOP and c.mid().y > 50.0, "it reaches %.0f km/h" % (c.speed * 3.6))
	var at := c.mid()
	go.call(Vector2.ZERO, true, 3.0)
	check(c.speed == 0.0 and c.mid().distance_to(at) < 17.0, "and stops within %.0f m" % c.mid().distance_to(at))
	go.call(Vector2(0, -1), false, 2.0)
	check(c.speed < -3.0, "it backs up")
	go.call(Vector2.ZERO, true, 2.0)
	var had := c.dir
	go.call(Vector2(-1, 0.4), false, 1.5)
	check(had.angle_to(c.dir) > 0.2 and c.right().dot(had) > 0.0, "A turns left")
	# the fence, from any side
	c.dir = Vector2(1, 0)
	c.axle = Vector2(-20, 30)
	c.turn = 0.0
	go.call(Vector2(0, 1), false, 5.0)
	check(c.speed == 0.0 and c.nose().x < 0.0, "the fence stops it (%.1f m before it)" % -c.nose().x)
	# through the car gate it goes
	c.dir = Vector2(1, 0)
	c.axle = Vector2(-20, -34.3)
	go.call(Vector2(0, 0.6), false, 6.0)
	check(c.mid().x > 5.0, "the lane back is a way through")
	# another car
	var g := drive_up(b)
	until(b, 40, func() -> bool: return g.state == "line")
	c.dir = Vector2(-1, 0)
	c.axle = Vector2(30, g.car.mid().y)
	go.call(Vector2(0, 1), false, 6.0)
	check(c.nose().x >= g.car.tail().x and c.nose().x < g.car.tail().x + 1.0 and faults(b) == "", "a car in the queue stops it")
	# people, at every speed and from every angle
	var least := INF
	for i in 24:
		var who: Border.Agent = a.agents[0]
		c.dir = Vector2(0, 1)
		c.axle = Vector2(-30, 0)
		c.speed = float(i % 6) * 3.3
		c.turn = 0.0
		who.pos = Vector2(-30.0 + (i % 5 - 2) * 0.5, 14.0 + i % 7)
		for k in 420:
			b.patrol.move(b, a, r, Vector2(sin(k * 0.05 + i) * 0.5, 1), false, 1.0 / 60.0)
			var d: Vector2 = who.pos - c.mid()
			least = minf(least, Patrol._over(d, c.dir, c.right(), c.size().len / 2, c.size().wide / 2))
	check(least > 0.05, "it never touches anybody, whoever steers (%.2f m at the closest)" % least)
	var kept: Border.Group = drive_up(b, "sedan", 2, "family")
	kept.car = null
	kept.seated = false
	a.cars.erase(a.cars[-1])
	kept.state = "down"
	kept.pos = Vector2(-30, 30)
	c.dir = Vector2(0, 1)
	c.axle = Vector2(-30, 0)
	c.speed = 16.0
	c.turn = 0.0
	go.call(Vector2(0, 1), false, 6.0)
	check(c.speed == 0.0 and c.nose().y < 30.0 and kept.pos == Vector2(-30, 30), "it stops for somebody lying on the ground (%.1f m)" % (30.0 - c.nose().y))
	var out := b.patrol.leave("tx", a)
	check(r.idle() and absf(out.x - c.mid().x) < 2.0, "you get out beside it")
	b.player_area = ""
	# an agent takes it when someone is far out
	var took := [0.0, 0.0]
	for with: bool in [false, true]:
		b = empty(6)
		a = b.areas.tx
		if not with:
			b.patrol.rides.clear()
		var run_ := drive_up(b, "sedan", 1, "worker")
		run_.car = null
		run_.seated = false
		a.cars.clear()
		run_.state = "runner"
		run_.spotted = true
		run_.pos = Vector2(26, 44)
		run_.path = [Vector2(0, 44), Vector2(-24, 50)] as Array[Vector2]
		for q in a.agents:
			q.order = "gate" if q.id else "fence"
			q.pos = Vector2(-7, 2 + q.id)
		var rode := false
		var t := 0.0
		while run_.state == "runner" and t < 60.0:
			b.tick(0.1)
			t += 0.1
			rode = rode or b.patrol.rides and b.patrol.of("tx").by != null
		took[int(with)] = t
		if with:
			check(rode and run_.state != "runner", "an agent drives out to somebody far away")
			var ride := b.patrol.of("tx")
			check(until(b, 90, func() -> bool: return ride.idle() and absf(ride.car.mid().y - ride.home.y) < 1.5 and ride.car.speed == 0.0), "and somebody brings the car back")
	done = true
	check(took[1] <= took[0] + 0.5, "and is there no later than on foot (%.0f s against %.0f)" % [took[1], took[0]])


## Somebody who left their car behind is somebody on foot in everything.
func _on_foot() -> void:
	var b := empty()
	var g := drive_up(b)
	until(b, 60, func() -> bool: return g.state == "check")
	b.cars.abandon(g)
	check(g.car == null and not g.seated and g.lane == -1, "without the car there is no lane either")
	# an agent gets to whoever is detained, wherever in the queue their car stands
	for n in 6:
		b = empty(40 + n)
		b.cars.fill(b, b.areas.tx, 8)
		for q in b.areas.tx.agents:
			q.order = "auto"
		b.player_area = "tx"
		var who: Border.Group = b.areas.tx.cars[n].group
		b.player = Cars.beside(who)
		check(b.trouble.arrest(b, "tx", who, null, "refused_order") == "", "at place %d you can detain them" % n)
		var h := b.trouble.jail.find(who)
		check(until(b, 100, func() -> bool: return h.stage == "in"), "from place %d an agent takes them to a cell" % n)


## The groups planned for a day say how each of them comes, and that is how they come.
func _waves() -> void:
	var by := {"car": 0, "foot": 0}
	var wrong := 0
	for s in range(1, 25):
		for w: Waves.Wave in Border.new(s).waves.today + Border.new(s).waves.tomorrow:
			for q in w.who:
				if q.around or w.area != "tx":
					wrong += int(q.by != "foot")
				else:
					by[q.by] += 1
	var share: float = by.car / float(by.car + by.foot)
	check(wrong == 0, "whoever goes around the gate, and everyone elsewhere, is on foot")
	check(share > 0.68 and share < 0.92, "%d%% of the others come by car" % roundi(share * 100))
	var b := empty()
	var g := b._arrive(b.areas.tx, {"kind": "asylum", "around": false, "v": 30.0, "by": "car"})
	var h := b._arrive(b.areas.tx, {"kind": "worker", "around": false, "v": 30.0, "by": "foot"})
	check((g.car != null or g.state == "runner") and h.car == null, "and they come the way it was planned")


## Whole days with everything that can happen, by day and by night.
func _days() -> void:
	var said := ""
	var most := 0
	var decided := 0
	var stuck := 0
	for s in range(1, 7):
		var b := Border.new(s)
		var a: Border.Area = b.areas.tx
		for i in int(Border.DAY / 0.1):
			b.stakes.over = {}
			b.tick(0.1)
			if i % 3 == 0 and not said:
				said = faults(b)
				if said:
					said += " (seed %d, second %d)" % [s, b.clock]
			most = maxi(most, a.cars.size())
			for c in a.cars:
				stuck = maxi(stuck, int(c.stuck))
		decided += a.count["in"] + a.count.process + a.count.back
	check(said == "", "in six whole days no car touches another or drives over somebody. %s" % said)
	check(most > 4 and decided > 120, "the gate keeps moving: %d decided, at most %d cars" % [decided, most])
	check(stuck < 60, "and no car is stuck for good (%d s at most)" % stuck)
	done = true
