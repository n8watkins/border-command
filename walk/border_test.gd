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
