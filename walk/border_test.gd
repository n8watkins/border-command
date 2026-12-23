extends SceneTree
## Runs the border without drawing it. godot --headless --path walk -s res://border_test.gd

var bad := 0
var done := false  # a script error stops a part halfway, which must not pass


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1


func run(b: Border, sec: float) -> void:
	for i in int(sec * 10):
		b.tick(0.1)


func total(b: Border, k: String, what: String) -> int:
	return b.areas[k].count[what]


func _init() -> void:
	var part := OS.get_cmdline_user_args()
	if part and part[0].is_valid_int():
		_alone(int(part[0]))
	elif part and part[0] == "stakes":
		_stakes()
	elif part and part[0] == "sea":
		_sea()
	elif part and part[0] == "child":
		_child()
	elif part and part[0] == "ends":
		_ends()
	else:
		_rules()
	if not done:
		check(false, "the tests ran to the end")
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


## Left alone, every area works by itself.
func _alone(s: int) -> void:
	for once in 1:
		var b := Border.new(s)
		run(b, 600)
		for k in Border.AREAS:
			var a: Border.Area = b.areas[k]
			var c: Dictionary = a.count
			print("     seed %d %s %s waiting %d tent %d story '%s'" % [s, k, c, a.waiting(), a.in_tent(), a.story])
			check(c["in"] + c.process + c.back >= 20, "seed %d: %s handled people with nobody watching" % [s, k])
			check(a.waiting() <= 14, "seed %d: %s does not drown" % [s, k])
			check(c.helped > 0, "seed %d: %s brings people water" % [s, k])
		print("     public %.0f washington %.0f" % [b.public, b.washington])
		# ten minutes is less than a day, so they should still be far from zero (a whole career is in _ends)
		check(b.public > 40 and b.washington > 40, "seed %d: ordinary rules do not ruin you" % s)
	done = true

	done = true

## Washington, the money, the towns and the reports.
func _stakes() -> void:
	var b := Border.new(11)
	var s := b.stakes
	check(s.order.text != "" and s.money == 50 + 85 + 60, "the first morning brings an order and pay ($%dk)" % s.money)
	var had := s.money
	run(b, 72)
	check(absf(had - s.money - s.daily_cost() * 0.1) < 1.0, "money is spent through the day")
	s.money = 0.01
	run(b, 1)
	check(s.broke() and s.support_now("tx") == 0 and s.tent_room() == 4 and s.pay_now() == 0, "with no money nothing extra happens")
	check("No money" in s.warning(b), "and the screen says so")
	# orders
	b = Border.new(12)
	s = b.stakes
	s.order = Stakes.ORDERS.turnback.duplicate()
	s.order.id = "turnback"
	s.today = {"back": 25.0}
	var w := b.washington
	had = s.money
	var out := s.day_end(b)
	check(out.kept and b.washington == w + 8 and s.money == had + 35, "an order kept is rewarded")
	s.today = {"back": 3.0}
	w = b.washington
	check(not s.day_end(b).kept and b.washington == w - 8, "an order not kept costs trust")
	# the towns
	var open := Border.new(13)
	var funded := Border.new(13)
	for q in [open, funded]:
		for k in Border.KINDS:
			q.set_rule(k, "in")
	for k in Border.AREAS:
		open.stakes.set_support(open, k, 0)
		funded.stakes.set_support(funded, k, 2)
	run(open, 500)
	run(funded, 500)
	check(open.stakes.pressure("tx") > funded.stakes.pressure("tx") + 15, "letting more in than the money pays for strains the towns (%.0f against %.0f)" % [open.stakes.pressure("tx"), funded.stakes.pressure("tx")])
	var quiet := Border.new(14)
	quiet.stakes.towns.tx = {"hospitals": 80.0, "costs": 80.0, "media": 50.0}
	for k in Border.KINDS:
		quiet.set_rule(k, "back")  # nobody new comes into the towns
	var p := quiet.stakes.pressure("tx")
	run(quiet, 200)
	check(quiet.stakes.pressure("tx") < p - 10, "quiet days take the strain off")
	var calm := Border.new(15)
	var hard := Border.new(15)
	hard.stakes.towns.tx = {"hospitals": 100.0, "costs": 100.0, "media": 100.0}
	run(calm, 200)
	run(hard, 200)
	check(hard.public < calm.public - 3, "overwhelmed towns drag public trust down (%.0f against %.0f)" % [hard.public, calm.public])
	check("overwhelmed" in hard.stakes.warning(hard) and hard.state("tx") == "trouble", "and it is shown")
	# reports that need an answer
	var r := Border.new(16)
	s = r.stakes
	s.ask(r, "hospital", "tx")
	s.towns.tx.hospitals = 70.0
	had = s.money
	s.choose(r, 0)
	check(s.card.is_empty() and s.towns.tx.hospitals < 60 and s.money == had - 25, "paying the hospital helps it")
	s.ask(r, "rent", "ca")
	s.money = 10.0
	check(not s.can_choose(0) and s.can_choose(1), "you cannot pay what you do not have")
	s.choose(r, 0)
	check(not s.card.is_empty(), "so that choice does nothing")
	s.card.left = 0.05
	s.money = 100.0
	s._quiet_until = INF
	run(r, 1)
	check(s.card.is_empty() and s._later.size() == 1, "a report left too long has consequences")
	run(r, 0.4 * Border.DAY)
	check(s.reports.any(func(q: Dictionary) -> bool: return "sleeping in cars" in q.text), "and they arrive later")
	var told := Border.new(17)
	told.stakes.forged_in = 0
	run(told, Border.DAY - 20)
	var police: Array = told.stakes.reports.filter(func(q: Dictionary) -> bool: return q.from == "Police" and "week" in q.text)
	check(police and police.all(func(q: Dictionary) -> bool: return not "forged" in q.text), "most police reports have nothing to do with the border")
	# the news promise does not leave the gate empty
	var n := Border.new(18)
	n.areas.tx.press_wait = 0
	n._call_press(n.areas.tx, "collapse")
	n.answer("tx", "change")
	check(n.areas.tx.agents.filter(func(g: Border.Agent) -> bool: return g.order == "help").size() == 2, "two agents help")
	run(n, Border.PROMISE + 1)
	check(n.areas.tx.agents.all(func(g: Border.Agent) -> bool: return g.order == "auto"), "and after a while use their own judgment again")

	done = true

## How a career ends, and whole careers played in simple ways. balance.gd runs more of them.
func _ends() -> void:
	var b := Border.new(21)
	b.public = 0.0
	run(b, 1)
	check(b.stakes.over.title == "The public gave up on you", "no public trust ends it")
	var c := b.clock
	run(b, 5)
	check(b.clock == c, "and the border stops")
	var w := Border.new(22)
	w.washington = 0.0
	run(w, 1)
	check(w.stakes.over.title == "Washington removed you", "no trust from Washington ends it")
	var t := Border.new(23)
	for i in 3:
		t.stakes.towns.fl = {"hospitals": 100.0, "costs": 100.0, "media": 100.0}
		t.clock = Border.DAY * t.day - 0.5
		run(t, 1)
		check(t.stakes.over.is_empty() == (i < 2), "towns overwhelmed, evening %d" % (i + 1))
	check("Florida" in t.stakes.over.why, "the end says which towns")
	var term := Border.new(24)
	term.day = Stakes.TERM
	term.clock = Border.DAY * Stakes.TERM - 0.5
	run(term, 1)
	check(term.stakes.over.good, "lasting the term finishes it")
	var again := Border.new(24)
	check(again.stakes.over.is_empty() and again.day == 1 and again.public == 60 and again.stakes.history.is_empty(), "starting again is a clean slate")
	var play: Script = load("res://balance.gd")
	for style in ["let_all_in", "turn_all_back", "nothing", "balanced"]:
		var q := Border.new(1)
		play.play(q, style)
		var good: bool = q.stakes.over.good
		check(good == (style == "balanced"), "%s: %s after %d days" % [style, q.stakes.over.title, q.day])

	done = true

## Every child who came by sea is either still here to be seen, or safe with a parent or a care worker.
func children(b: Border) -> bool:
	for k in b.sea.kins:
		if k.end in ["family", "care"]:
			continue
		if k.end == "looking" and b.stakes._later.any(func(q: Dictionary) -> bool: return q.get("kin") == k):
			continue
		if not Border.AREAS.any(func(a: String) -> bool: return b.areas[a].groups.any(func(g: Border.Group) -> bool: return g.wet and g.wet.kin == k and "child" in g.looks)):
			return false
	return true


## A border where nothing but the sea happens, so one boat can be followed.
func quiet(s: int, rule := "process") -> Border:
	var b := Border.new(s)
	b.set_rule("family", rule)
	for k in Border.AREAS:
		b.areas[k].groups.clear()
		b.areas[k].next = INF
	for k in b.sea.coasts:
		b.sea.coasts[k].next = INF
	return b


func family(b: Border, k: String) -> Border.Group:
	for g in b.areas[k].groups:
		if g.wet and g.wet.kin and g.looks.size() == 2:
			return g
	return null


## A boat whose adult and child are what the test needs.
func boat_with(b: Border, k: String, kind: String, real: bool, odd: bool) -> Border.Group:
	for i in 400:
		b.sea.launch(b, b.areas[k], kind, 1)
		var g := family(b, k)
		if g.wet.kin.real == real and g.wet.kin.odd == odd:
			return g
		b.areas[k].groups.clear()
		b.sea.coasts[k].boats.clear()
		b.sea.kins.clear()
	return null


## Boats, swimmers, and what agents do about them by themselves.
func _sea() -> void:
	check(not "tx" in Sea.COAST and not "tx" in Border.new(1).sea.coasts, "El Paso has no sea")
	for k: String in Sea.COAST:
		var saved := 0
		var guard := 0
		var slow := 0
		for s in range(1, 7):
			var b := quiet(s)
			var a: Border.Area = b.areas[k]
			b.sea.launch(b, a, "adrift")
			var n := a.groups.size()
			var in_water := a.groups.all(func(g: Border.Group) -> bool: return g.state == "swim" and Sea.off(k, g.pos) > 25)
			if s == 1:
				check(n >= 2 and in_water, "%s: a boat adrift, with %d groups swimming" % [k, n])
			var t := 0
			while a.groups.any(func(g: Border.Group) -> bool: return g.state in ["swim", "towed"]) and t < 600:
				run(b, 1)
				t += 1
			slow = maxi(slow, t)
			saved += a.count.rescued
			guard += a.count.guard
			run(b, 500)
			if s == 1:
				check(a.groups.is_empty() and b.sea.coasts[k].boats.is_empty() and a.agents.all(func(g: Border.Agent) -> bool: return g.task in ["gate", "patrol", "wait"]), "%s: agents deal with the boat alone and go back to work" % k)
		print("     %s: agents alone brought in %d, the Coast Guard fetched %d groups, longest %d s" % [k, saved, guard, slow])
		check(saved >= 6 and saved > guard * 2, "%s: agents alone reach most of them" % k)
		# the same boats with every agent told to stay at the gate
		var left := 0
		for s in range(1, 7):
			var b := quiet(s)
			b.order(k, null, "gate")
			b.sea.launch(b, b.areas[k], "adrift")
			run(b, 420)
			left += b.areas[k].count.guard
			check(not b.areas[k].groups.any(func(g: Border.Group) -> bool: return g.state in ["swim", "towed"]), "%s: nobody is left in the water, seed %d" % [k, s])
		check(left > guard, "%s: with nobody at the water the Coast Guard has to fetch more (%d against %d)" % [k, left, guard])
		# agents who wait at the water are faster
		var took := [0, 0]
		for s in range(1, 5):
			for i in 2:
				var q := quiet(s)
				if i == 0:
					q.order(k, q.areas[k].agents[2], "spot", Sea.entry(k, Vector2(-30, 140) if k == "ca" else Vector2(42, 38)) + Sea.up(k) * 5)
				run(q, 90)
				if i == 0 and s == 1:
					check(Sea.by_water(k, q.areas[k].agents[2].pos), "%s: an agent can be posted at the water" % k)
				var trust := q.public
				q.sea.launch(q, q.areas[k], "adrift")
				for t in 300:
					run(q, 1)
					took[i] += 1
					if q.areas[k].count.rescued:
						break
				if i == 0 and s == 1:
					check(q.public > trust, "%s: bringing people in earns trust" % k)
		check(took[0] < took[1] - (40 if k == "ca" else 0), "%s: and reaches people sooner (%d s against %d s)" % [k, took[0] / 4, took[1] / 4])
		# a boat that lands people
		var l := quiet(4)
		var o := l.sea.launch(l, l.areas[k], "landing", 1)
		run(l, 20)
		check(o.pos.distance_to(o.goal) < 90 and l.areas[k].groups.all(func(g: Border.Group) -> bool: return g.state == "aboard" and g.pos == o.pos), "%s: a boat brings people in" % k)
		run(l, 60)
		check(not l.areas[k].groups.any(func(g: Border.Group) -> bool: return g.state == "aboard"), "%s: they get off at the shore" % k)
		run(l, 700)
		var c: Dictionary = l.areas[k].count
		check(l.sea.coasts[k].boats.is_empty() and l.areas[k].groups.is_empty(), "%s: the boat leaves and everyone is dealt with (%s)" % [k, c])
	# you can do it yourself
	var y := quiet(5)
	var g := boat_with(y, "ca", "adrift", true, false)
	y.order("ca", null, "gate")
	y.player_area = "ca"
	y.player = g.wet.goal - Sea.up("ca") * 9
	y.sea.throw_line(y, "ca", g)
	check(g.state == "swim", "a line only reaches so far")
	var t := 0
	while g.pos.distance_to(y.player) > Sea.THROW and t < 200:
		run(y, 1)
		t += 1
	y.sea.throw_line(y, "ca", g)
	check(g.state == "towed", "you can throw a line to someone close enough")
	y.player = Vector2(-9, 0)
	run(y, 1)
	check(g.state == "swim", "and they lose it when you walk off")
	y.player = g.wet.goal - Sea.up("ca") * 9
	y.sea.throw_line(y, "ca", g)
	run(y, 40)
	check(g.state == "ashore" and y.areas.ca.count.rescued == 2, "you bring them to shore")
	# the bluff is only passed on the road, whoever walks it
	var w := quiet(6)
	var on: Border.Agent = w.areas.ca.agents[2]
	w.order("ca", on, "spot", Vector2(-45, 122))
	var road := true
	for i in 1200:
		w.tick(0.1)
		var inside := Sea.off("ca", on.pos) < -46 and on.pos.y > 26
		if inside and absf(on.pos.x - Sea._road(on.pos.y).x) > 5 and on.pos.x < -14:
			road = false
	check(road and on.pos.distance_to(Vector2(-45, 122)) < 1, "agents take the road down to the beach")
	w.order("ca", on, "gate")
	run(w, 170)
	check(on.pos.distance_to(Vector2(-4, 0)) < 5, "and back up")
	done = true


## The adult and the child: fair clues, real families among them, and a child who is safe whatever you do.
func _child() -> void:
	var odd := {true: 0, false: 0}
	var fair := true
	var by_body := {}
	var b := quiet(1)
	for i in 600:
		b.sea.launch(b, b.areas[["ca", "fl"][i % 2]], "adrift", 1)
	for q in Border.AREAS:
		for g: Border.Group in b.areas[q].groups:
			var k: Sea.Kin = g.wet.kin
			if not k:
				continue
			var wrong: int = Sea.QUESTIONS.filter(func(s: String) -> bool: return k.says[s][2] == 0).size()
			fair = fair and (wrong == 0 if k.real else wrong >= 2) and k.says.size() == 4
			if k.odd:
				odd[k.real] += 1
			var face := "%s%d" % [g.looks[0], Sea.child_skin(g)]
			if not face in by_body:
				by_body[face] = [0, 0]
			by_body[face][0 if k.real else 1] += 1
	check(fair, "a false parent has two answers or more that do not fit, a real one none")
	check(odd[true] > 100 and odd[false] > 100, "of the stories that sound odd, %d are real families and %d are not" % [odd[true], odd[false]])
	var spread := by_body.values().map(func(q: Array) -> float: return float(q[1]) / (q[0] + q[1]))
	check(by_body.size() == 12 and spread.min() > 0.12 and spread.max() < 0.65, "how people look says nothing about it (%.2f to %.2f false in %d pairs)" % [spread.min(), spread.max(), by_body.size()])
	# your decision
	for real: bool in [true, false]:
		for what: String in ["together", "split", "check"]:
			var d := quiet(7, "in")
			var g := boat_with(d, "ca", "landing", real, true)
			d.player_area = "ca"
			var t := 0
			while not (g.state == "ashore" and g.path.is_empty()) and t < 200:
				run(d, 1)
				t += 1
			g.talking = true
			for q in Sea.QUESTIONS:
				d.sea.ask(g, q)
			d.sea.aside(d, g)
			check(not g.wet.kin.apart, "the child is not left standing alone") if what == "split" else null
			t = 0
			while not g.wet.kin.apart and t < 150:
				run(d, 1)
				t += 1
			var spot: Vector2 = g.wet.kin.spot
			var k: Sea.Kin = g.wet.kin
			if what == "split":
				check(k.apart and d.areas.ca.agents.any(func(o: Border.Agent) -> bool: return o.pos.distance_to(spot) < 1.5), "an agent stands beside the child")
			var p := d.public
			d.sea.judge(d, "ca", g, what)
			var q := d.public
			run(d, 420)
			check(k.end == ("family" if real else "care"), "%s and you say %s: the child ends up with %s" % ["a real parent" if real else "not the parent", what, k.end])
			if real and what == "split":
				check(d.public < p - 1.0 and d.stakes.reports.any(func(q: Dictionary) -> bool: return "together again" in q.text), "splitting a real family costs public trust, and they are brought back together")
			elif not real and what == "together":
				check(d.public < p - 0.5 and d.areas.ca.count.care == 1, "letting a false parent go costs trust, and the child is found")
			elif not real and what == "split":
				check(q > p, "finding out earns trust")
	# whole days of boats, played as badly as it can be done
	var ways := {
		"nobody at the water": func(x: Border, _i: int) -> void:
			for k in Border.AREAS:
				if x.areas[k].agents[0].order != "gate":
					x.order(k, null, "gate"),
		"gates shut and all turned back": func(x: Border, _i: int) -> void:
			for k in Border.KINDS:
				x.set_rule(k, "back")
			for k in Border.AREAS:
				x.set_open(k, false),
		"everyone let in unseen": func(x: Border, _i: int) -> void:
			for k in Border.KINDS:
				x.set_rule(k, "in"),
		"decisions at random": func(x: Border, i: int) -> void:
			for k: String in Sea.COAST:
				for g: Border.Group in x.areas[k].groups.duplicate():
					if g.wet and g.state == "ashore" and g.wet.kin and i % 3 == 0:
						x.sea.judge(x, k, g, ["together", "split", "check"][(i / 3) % 3])
					elif g.wet and g.state in ["ashore", "line", "check"] and i % 5 == 0:
						x.decide(k, g, Border.VERDICTS[(i / 5) % 3])
			x.order(["ca", "fl"][i % 2], null, Border.ORDERS[i % 5], Vector2(-20, -30)),
	}
	for name_: String in ways:
		var x := Border.new(31)
		x.stakes.over = {}
		var kept := true
		for i in 480:
			x.public = 60
			x.washington = 60
			for k: String in Sea.COAST:
				x.sea.coasts[k].next = minf(x.sea.coasts[k].next, 60)
				if i < 400 and i % 40 == 0 and x.sea.coasts[k].boats.is_empty():
					x.sea.launch(x, x.areas[k], "", 1)
				x.stakes.strain[k] = 0
			ways[name_].call(x, i)
			run(x, 3)
			kept = kept and children(x)
		var ends := x.sea.kins.map(func(k: Sea.Kin) -> String: return k.end)
		check(kept and x.sea.kins.size() >= 7, "%s: no child is ever lost (%d with family, %d with a care worker, %d still here)" % [name_, ends.count("family"), ends.count("care"), ends.count("") + ends.count("looking")])
		check(x.sea.kins.all(func(k: Sea.Kin) -> bool: return k.end != "family" or k.real), "%s: and none stays with a false parent" % name_)
		check(x.sea.kins.all(func(k: Sea.Kin) -> bool: return k.end != "" or x.areas.ca.groups.size() + x.areas.fl.groups.size() > 0), "%s: nobody vanished" % name_)
	done = true


func _rules() -> void:
	# watching one area does not change the others: same seed, same result
	var x := Border.new(9)
	var y := Border.new(9)
	run(x, 200)
	y.player_area = "tx"
	y.player = Vector2(-7, 0)
	run(y, 200)
	check(x.areas.ca.count == y.areas.ca.count and x.areas.fl.count == y.areas.fl.count, "areas go on the same whether you look or not")
	# rules reach every area
	var r := Border.new(4)
	for k in Border.KINDS:
		r.set_rule(k, "back")
	run(r, 300)
	for k in Border.AREAS:
		check(total(r, k, "in") <= 1 and total(r, k, "back") > 5, "%s follows a new rule on its own" % k)
	check(r.public < 45, "turning everyone back costs public trust (%.0f)" % r.public)
	check(Border.AREAS.any(func(k: String) -> bool: return r.log.any(func(l: Dictionary) -> bool: return "news" in l.text)), "the news comes")
	# a closed gate checks nobody
	var c := Border.new(5)
	c.set_open("tx", false)
	run(c, 30)
	var n := total(c, "tx", "in") + total(c, "tx", "process")
	run(c, 120)
	check(total(c, "tx", "in") + total(c, "tx", "process") == n and total(c, "ca", "in") > 0, "closing Texas stops Texas only")
	check(c.areas.tx.waiting() > c.areas.ca.waiting(), "the line grows at a closed gate")
	c.set_open("tx", true)
	run(c, 60)
	check(total(c, "tx", "in") + total(c, "tx", "process") > n, "opening it gets the line moving")
	# orders hold until changed
	var o := Border.new(6)
	var bell: Border.Agent = o.areas.tx.agents[1]
	o.order("tx", bell, "spot", Vector2(-12, -9))
	run(o, 60)
	check(bell.pos.distance_to(Vector2(-12, -9)) < 0.6, "an agent stays where you send them")
	check(total(o, "tx", "in") > 0, "the others keep the gate going")
	o.order("tx", null, "help")
	run(o, 60)
	check(not o.areas.tx.agents.any(func(g: Border.Agent) -> bool: return g.task == "gate"), "everyone helps when told to")
	o.order("tx", null, "auto")
	run(o, 40)
	check(o.areas.tx.agents.any(func(g: Border.Agent) -> bool: return g.task == "gate"), "on their own judgment they go back to the gate")
	o.player_area = "tx"
	o.player = Vector2(-9, -15)
	o.order("tx", bell, "follow")
	run(o, 40)
	check(bell.pos.distance_to(o.player) < 3.5, "an agent follows you")
	o.player_area = ""
	run(o, 5)
	check(bell.order == "auto", "they go back to work when you leave")
	# being an agent
	o.drive("tx", bell)
	o.player = Vector2(-15, 12)
	run(o, 5)
	o.order("tx", null, "gate")
	run(o, 30)
	check(bell.task == "you" and bell.pos == o.player, "the agent you are follows you, not orders to everyone")
	o.undrive()
	run(o, 5)
	check(bell.order == "auto" and bell.task != "you", "and goes back to work after")
	# days
	var d := Border.new(3)
	d.clock = Border.DAY - 40
	run(d, 60)
	check(d.day == 2 and d.report.day == 1 and d.report.count.tx.has("slipped"), "a day ends with a report")
	check(d.hour() > 7 and d.hour() < 8, "and the next one starts at seven")
	d.clock = Border.DAY + 5 * Border.HOUR
	var noon := d.heat()
	d.clock = Border.DAY + 16 * Border.HOUR
	check(d.dark() and noon > 1.5 and d.heat() < 1.0, "noon is hot and nights are cool")
	# you decide by hand
	var h := Border.new(7)
	run(h, 25)
	var g: Border.Group = h.areas.ca.line()[0]
	h.decide("ca", g, "in")
	run(h, 90)
	check(not g in h.areas.ca.groups and g.verdict == "in", "someone you let in walks through and away")
	# the news waits for an answer, and changing the rule changes it
	var p := Border.new(8)
	p.set_rule("family", "back")
	p.areas.fl.press_wait = 0
	p._call_press(p.areas.fl, "turned")
	run(p, 50)
	check(p.press_ready(p.areas.fl), "the news crew reaches you")
	p.answer("fl", "change")
	check(p.rules.family == "process" and p.areas.fl.press == null, "promising a change makes the change")
	done = true
