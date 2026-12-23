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
	elif part and part[0] == "trouble":
		_trouble()
	elif part and part[0] == "weather":
		_weather()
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
	check(s.order.text != "" and s.money == 50 + b.level.budget + 60, "the first morning brings an order and pay ($%dk)" % s.money)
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
	check(out.kept and b.washington == w + 12 and s.money == had, "an order kept is rewarded, and turning people back never in money")
	s.today = {"back": 3.0}
	w = b.washington
	check(not s.day_end(b).kept and b.washington == w - 12, "an order not kept costs trust")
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
	var police := []
	for i in 10:  # about one report a day, so ten first days
		var told := Border.new(11 + i)
		run(told, Border.DAY - 20)
		police.append_array(told.stakes.reports.filter(func(q: Dictionary) -> bool: return q.from == "Police" and "week" in q.text))
	var forged := police.filter(func(q: Dictionary) -> bool: return "forged" in q.text).size()
	check(police.size() >= 5 and forged * 2 < police.size(), "most police reports have nothing to do with the border (%d of %d do)" % [forged, police.size()])
	# the news promise does not leave the gate empty
	var n := Border.new(18)
	n.areas.tx.press_wait = 0
	n._call_press(n.areas.tx, "collapse")
	n.answer("tx", "change")
	check(n.areas.tx.agents.filter(func(g: Border.Agent) -> bool: return g.order == "help").size() == 1, "one agent helps")
	run(n, Border.DAY)
	check(n.areas.tx.agents.all(func(g: Border.Agent) -> bool: return g.order == "auto"), "and the next morning use their own judgment again")

	done = true

## A scene in Texas with the people in place and nobody else near, and you a step away.
func scene(kind: String, fine: bool, seed_ := 31) -> Border:
	var b := Border.new(seed_)
	b.trouble.on = false
	for i in 4000:
		if b.trouble.start(b, "tx", kind, fine):
			break
		b.tick(0.1)
	b.trouble.on = true
	var s: Trouble.Scene = b.trouble.scenes.tx
	for i in s.who.size():
		if s.stage == "gather":
			s.who[i].pos = b.trouble._mark(s, i)
			s.who[i].path.clear()
	if s.victim:
		s.victim.pos = s.spot + Vector2(-0.4, 0)
	b.tick(0.11)
	near(b)
	s.yours = 60.0
	return b


func near(b: Border) -> void:
	var s: Trouble.Scene = b.trouble.scenes.tx
	b.player_area = "tx"
	b.player = s.middle() + Vector2(-0.9, 0.9)
	b.player_face = Vector2(1, -1).normalized()


## Do something to person 0, with the dice falling your way, and wait until it has happened.
func use_(b: Border, how: String, lucky := true) -> String:
	var s: Trouble.Scene = b.trouble.scenes.tx
	near(b)
	var no := b.trouble.act(b, s, how)
	if no:
		return no
	var r: RandomNumberGenerator = b.trouble._rng.tx
	for i in 4000:
		var was := r.state
		if (r.randf() < 0.05) if lucky else (r.randf() > 0.96):
			r.state = was
			break
	while s.doing:
		b.tick(0.1)
	return ""


## Trouble at the line: what it is, what you may do about it, and what the agents do when you are not there.
func _trouble() -> void:
	# force on a child is impossible, whichever way it is tried
	var c := scene("child", true)
	var t := c.trouble
	var s: Trouble.Scene = t.scenes.tx
	var bell: Border.Agent = c.areas.tx.agents[1]
	bell.pos = s.middle()
	check(Trouble.child(s.who[0]), "the child scene has a child in it")
	for how: String in Trouble.FORCE:
		near(c)
		c.player = s.kid
		check(t.act(c, s, how) == "Never on a child" and t.act(c, s, how, 0, bell) == "Never on a child" and s.doing.is_empty(), "%s on a child is refused, for you and for an agent" % how)
		check(t.send(c, s, bell, how) == null and s.sent == null, "%s on a child cannot be ordered from above" % how)
		t._land(c, c.areas.tx, s, how, 0, null, false)
		s.doing = {"how": how, "i": 0, "by": null, "left": 0.0, "order": false}
		c.tick(0.1)
		check(s.shot.is_empty() and t.tape.is_empty() and not s.tried.has(how) and s.stage == "on", "%s on a child does nothing even when forced through" % how)
		s.sent = bell
		s.sent_how = how
		check(t._plan(c, s, bell) == "talk", "an agent told to use %s on a child talks instead" % how)
		s.sent = null
	t.rule = "hard"
	check(t._plan(c, s, bell) == "talk", "nor under the hardest rule")
	run(c, 40)
	check(t.tape.is_empty() and not t.scenes.has("tx"), "and it ends by itself with nobody touched")
	# a family in any other scene is safe as well, and so is a child standing by
	var f := scene("fight", false)
	s = f.trouble.scenes.tx
	var kid := Border.Group.new()
	kid.looks = ["mother", "child"]
	kid.state = "tent"
	kid.pos = s.who[0].pos + Vector2(1.2, 0)
	f.areas.tx.groups.append(kid)
	near(f)
	check(f.trouble.act(f, s, "spray") == "Child too close" and f.trouble.act(f, s, "taser") == "Child too close", "no spray and no taser with a child close by")
	s.who[0].looks = ["mother", "child"]
	check(Trouble.FORCE.all(func(how: String) -> bool: return f.trouble.act(f, s, how) == "Never on a child"), "no force on a family in any scene")

	# every kind, harmless and real, comes to an end with nobody but the agents there, and everyone is back in the border
	for kind: String in Trouble.KINDS:
		for fine in ([true] if kind == "child" else [true, false]):
			var b := scene(kind, fine)
			b.player_area = ""
			s = b.trouble.scenes.tx
			s.yours = 0.0
			var who := s.who.duplicate()
			var i := 0
			while b.trouble.scenes.get("tx") == s and i < 900:
				b.tick(0.1)
				i += 1
			var home: bool = who.all(func(g: Border.Group) -> bool: return g.state != "trouble")
			check(s.stage == "done" and home and i < 900, "%s, %s: over after %d s without you (%s)" % [kind, "nothing" if fine else "real", i / 10, ", ".join(s.tried.keys()) if s.tried else "nobody touched"])
			if fine:
				check(not s.shot, "%s: under the usual rule nobody is grabbed for nothing" % kind)

	# too much and too little
	var calm := scene("film", true)
	var w := calm.public
	use_(calm, "talk")
	check(calm.public > w and calm.trouble.day.tx.words == 1, "words are enough for someone who films (%+.1f)" % (calm.public - w))
	var hard := scene("film", true)
	hard.areas.tx.press_wait = 0
	w = hard.public
	var had: float = hard.stakes.towns.tx.media
	check(use_(hard, "taser") == "", "a taser can be used on someone who films")
	check(hard.public < w - 5 and hard.stakes.towns.tx.media > had + 10, "and it costs you dearly (%+.1f)" % (hard.public - w))
	check(hard.areas.tx.story == "force" and hard.stakes.reports.any(func(q: Dictionary) -> bool: return q.from == "Bodycam"), "the news asks about it, and it is in the reports")
	hard.answer("tx", "change")
	check(hard.trouble.rule == "calm", "promising a change makes agents use less force")
	hard.clock = Border.DAY - 0.05
	run(hard, 1)
	check(hard.report.trouble.much == 1 and "taser" in hard.report.trouble.clip and "taser" in Trouble.summary(hard.report.trouble), "the day's report shows the clip")
	check(hard.trouble.day.tx.much == 0, "and the next day starts clean")
	var fair := scene("fight", false)
	w = fair.washington
	use_(fair, "grab")
	s = fair.trouble.scenes.tx
	check(s.stage == "held" and fair.trouble.tape[-1].over == 0 and fair.washington > w, "holding a man who fights is not too much")
	fair.trouble.decide(fair, s, "back")
	run(fair, 90)
	check(s.stage == "done" and fair.areas.tx.count.back >= 1, "and you can turn him back")
	var idle := scene("fight", false)
	w = idle.public
	for g: Border.Agent in idle.areas.tx.agents:
		idle.order("tx", g, "gate")
	idle.trouble.leave(idle, idle.trouble.scenes.tx)
	while idle.trouble.scenes.has("tx"):
		idle.tick(0.1)
	check(idle.public < w - 1.2 and idle.trouble.day.tx.little == 1, "calling a real fight fine costs you (%+.1f)" % (idle.public - w))
	var right := scene("fight", true)
	w = right.public
	right.trouble.leave(right, right.trouble.scenes.tx)
	check(right.public > w and not right.trouble.scenes.has("tx"), "seeing that it was only two brothers pays")

	# it can go wrong
	var bad := scene("fight", false)
	use_(bad, "grab", false)
	check(bad.trouble.you_down > 0 and bad.trouble.scenes.tx.stage == "on", "a grab can fail and put you on the ground")
	check(bad.trouble.act(bad, bad.trouble.scenes.tx, "talk") == "Not right now", "where you can do nothing for a moment")
	var push := scene("shove", false)
	var hit: Border.Agent = push.trouble.scenes.tx.victim
	run(push, 3)
	check(hit.floored > 0, "an agent can be knocked down")
	run(push, 5)
	check(hit.floored <= 0, "and gets up again")
	var far := scene("fight", false)
	near(far)
	far.player += Vector2(-4, 4)
	s = far.trouble.scenes.tx
	check(["talk", "grab", "spray"].all(func(how: String) -> bool: return far.trouble.why_not(far, s, how, 0) == "Too far away") and far.trouble.why_not(far, s, "taser", 0) == "", "only the taser reaches %.0f m" % far.player.distance_to(s.who[0].pos))
	use_(far, "taser", false)
	near(far)
	check(far.trouble.act(far, s, "taser").begins_with("Loading"), "and has to be loaded again after a miss")

	_jail()

	# from above, and the rule for agents
	var up := scene("argue", false)
	up.player_area = ""
	s = up.trouble.scenes.tx
	s.yours = 0.0
	var cole: Border.Agent = up.areas.tx.agents[2]
	up.order("tx", cole, "spot", Vector2(-12, -9))
	check(up.trouble.send(up, s, cole, "grab") == cole, "you can send an agent you picked")
	run(up, 1.5)
	check(cole.task == "trouble", "and they drop what they were doing")
	run(up, 30)
	check(up.trouble.tape and up.trouble.tape[0].you and "grabbed" in up.trouble.tape[0].text, "they do it your way, and it counts as yours")
	var force := {}
	for rule: String in Trouble.RULES:
		var sum := {"force": 0, "much": 0, "scenes": 0}
		var fine := true
		for turn in 3:  # one day has too few scenes to tell
			var b := Border.new(33 + turn)
			b.trouble.rule = rule
			for i in 6:
				run(b, 100)
				b.trouble.rule = rule
			for k: String in Border.AREAS:
				for q: String in sum:
					sum[q] += b.trouble.day[k][q]
			fine = fine and b.trouble.tape.filter(func(q: Dictionary) -> bool: return rule == "calm" and not "grabbed" in q.text and q.over >= 0).is_empty()
		force[rule] = sum
		check(fine, "%s: %d scenes, force %d times, too much %d times" % [rule, sum.scenes, sum.force, sum.much])
	var career := Border.new(1)  # and a whole career, dealing with it yourself in Texas
	(load("res://balance.gd") as Script).play(career, "judge")
	check(career.stakes.over.good, "careful judgment: %s, the public %d, Washington %d" % [career.stakes.over.title, career.public, career.washington])
	check(force.hard.much > force.fair.much and force.calm.force <= force.fair.force, "agents follow your rule for force")
	done = true


## Handcuffs, the way to the cell, and what comes after.
func _jail() -> void:
	var b := scene("fight", false)
	var t := b.trouble
	var s: Trouble.Scene = t.scenes.tx
	var g := s.who[0]
	near(b)
	check(t.arrest(b, "tx", g, null, "violence") == "Not under control yet", "nobody is handcuffed in the middle of a fight")
	use_(b, "grab")
	g = s.who[s.hold]
	var other := s.who[1 - s.hold]
	check(t.arrest(b, "tx", g, null, "looks") == "No such reason", "it takes a reason")
	check(t.arrest(b, "tx", g, null, "violence") == "" and g.state == "custody" and not t.scenes.has("tx"), "after a takedown you can put someone in handcuffs")
	check(other.state != "trouble" or t.of(other) != null, "and the other one is free to go")
	var h := t.jail.find(g)
	var sec := 0
	while h.stage != "in" and sec < 120:
		run(b, 1)
		sec += 1
	check(h.stage == "in" and g.pos.distance_to(Jail.cell_spot(h.cell)) < 0.3 and h.by != b.driven, "an agent walks them to a cell (%d s)" % sec)
	var money := b.stakes.money
	var cost := b.stakes.daily_cost() / 24.0
	run(b, Border.HOUR)
	check(absf(money - b.stakes.money - cost - Jail.COST) < 0.2, "a cell costs $%dk an hour" % Jail.COST)
	run(b, 5)
	check(h.told and b.trouble.day.tx.wrong == 0, "there was a good reason")
	run(b, Jail.HOLD)
	check(t.jail.find(g) == null and g.state == "leaving", "and after %d hours they are handed over" % (Jail.HOLD / Border.HOUR))
	run(b, 90)
	check(not g in b.areas.tx.groups, "and gone")

	# without a reason
	b = Border.new(41)
	t = b.trouble
	t.on = false
	b.areas.tx.press_wait = 9999.0  # no other story first
	b.waves.today.clear()  # nor thanks for a group that went well
	var good: Border.Group = await_line(b, func(q: Border.Group) -> bool: return q.papers == "good" and q.looks.size() == 1)
	b.player_area = "tx"
	b.player = good.pos + Vector2(-9, 0)
	check(t.arrest(b, "tx", good, null, "false_papers") == "Too far away", "you have to be there")
	b.player = good.pos + Vector2(-1, 0)
	check(t.arrest(b, "tx", good, null, "false_papers") == "", "someone in line can be detained too")
	h = t.jail.find(good)
	while h.stage != "in":
		b.tick(0.1)
	var w := b.public
	run(b, Jail.REVIEW - 0.5)
	b.newsroom = Newsroom.new()  # the news can come, and to nobody else first
	for k: String in Border.AREAS:
		b.areas[k].press_wait = 0.0 if k == "tx" else 9999.0
	run(b, 1)
	check(b.public < w - 2.5 and t.day.tx.wrong == 1 and b.areas.tx.story == "jail", "holding someone for nothing costs you (%+.1f), and the news asks" % (b.public - w))
	check("without good reason: 1" in Trouble.summary({"scenes": 0, "words": 0, "force": 0, "much": 0, "little": 0, "jailed": 1, "wrong": 1, "clip": ""}), "it is in the day's report")
	b.answer("tx", "change")
	check(t.jail.find(good) == null and good.state == "caught", "promising a change lets them go")
	run(b, 40)
	check(good.state in ["line", "check", "leaving", "tent"] or not good in b.areas.tx.groups, "back to their place in line")
	var bad: Border.Group = await_line(b, func(q: Border.Group) -> bool: return q.papers == "forged")
	b.player = bad.pos + Vector2(-1, 0)
	check(t.arrest(b, "tx", bad, null, "false_papers") == "" and t.jail.find(bad).good, "forged papers are a good reason")
	var back: float = b.stakes.today.get("back", 0.0)
	h = t.jail.find(bad)
	while h.stage != "in":
		b.tick(0.1)
	t.jail._out(b, h)
	check(b.stakes.today.get("back", 0.0) == back + 1, "and they are turned back afterwards")

	# children
	b = Border.new(42)
	t = b.trouble
	t.on = false
	var fam: Border.Group = await_line(b, func(q: Border.Group) -> bool: return Trouble.child(q))
	b.player_area = "tx"
	b.player = fam.pos + Vector2(-1, 0)
	check(t.arrest(b, "tx", fam, null, "refused_order") == "", "a parent can be detained")
	h = t.jail.find(fam)
	check(not Trouble.child(fam) and h.kid and h.kid.state == "care", "the child is not: it stays with a care worker")
	for why: String in Jail.WHY:
		check(t.arrest(b, "tx", h.kid, null, why) == "Never a child" and t.arrest(b, "tx", h.kid, b.areas.tx.agents[1], why, true) == "Never a child", "a child is never detained for %s" % why)
	var alone := false
	while h.stage != "in":
		b.tick(0.1)
		alone = alone or h.stage == "walk" and h.t < 0.2 and h.carer.pos.distance_to(h.kid.pos) > 2.0
	run(b, 30)
	check(not alone and h.kid.pos.distance_to(h.carer.pos) < 1.2 and h.kid.pos.x > Jail.FRONT + 1.0, "someone is with the child before the parent goes, and it never sees a cell")
	t.jail.let_go(b, h)
	run(b, 40)
	check(fam.looks == ["mother", "child"] and fam.state in ["tent", "leaving"] and b.areas.tx.groups.all(func(q: Border.Group) -> bool: return q.kind != "care"), "and the two are back together after")

	# no more places than there are
	b = Border.new(43)
	t = b.trouble
	t.on = false
	for i in Jail.PLACES:
		var q: Border.Group = await_line(b, func(o: Border.Group) -> bool: return not Trouble.child(o))
		check(t.arrest(b, "tx", q, null, "refused_order", true) == "", "place %d of %d" % [i + 1, Jail.PLACES])
	var last: Border.Group = await_line(b, func(o: Border.Group) -> bool: return not Trouble.child(o))
	check(t.arrest(b, "tx", last, null, "refused_order", true) == "The jail is full", "and then it is full")
	run(b, 100)
	check(t.jail.of_area("tx").all(func(o: Jail.Held) -> bool: return o.stage == "in"), "all of them were brought in")

	# with nobody there
	b = scene("fight", false)
	b.player_area = ""
	b.trouble.scenes.tx.yours = 0.0
	run(b, 80)
	check(b.trouble.day.tx.jailed == 1 and b.trouble.jail.of_area("tx").size() == 1 and b.trouble.jail.of_area("tx")[0].good, "agents do the same by themselves")


## What the weather does over the days, and the little it changes.
func _weather() -> void:
	var b := Border.new(51)
	var w := b.weather
	var most := {}
	var jump := 0.0
	var was := {}
	for i in 7 * 24 * 60:  # a whole career, minute by minute
		w.step(i * Border.HOUR / 60.0)
		for k: String in Border.AREAS:
			var q := w.now(k)
			for kind: String in q:
				most[k + kind] = maxf(most.get(k + kind, 0.0), q[kind])
				jump = maxf(jump, absf(q[kind] - was.get(k + kind, q[kind])))
				was[k + kind] = q[kind]
	check(jump < 0.05, "weather eases in and out, also from one day to the next (%.3f at most in a minute)" % jump)
	var own := {"tx": ["heat", "dust"], "ca": ["fog", "rain"], "fl": ["storm", "wind"]}
	for k: String in own:
		check(Weather.KINDS.all(func(kind: String) -> bool: return (most[k + kind] > 0.6) == (kind in own[k])), "%s has its own weather and no other: %s" % [k, ", ".join(own[k])])
	check(most.txwet == 0.0 and most.cawet > 0.4 and most.flwet > 0.7, "rain leaves the ground wet, dust does not")
	var clear := 0
	for s in 60:
		var o := Weather.new(s + 1)
		for i in 7 * 24:
			o.step(i * Border.HOUR)
			clear += Border.AREAS.filter(func(k: String) -> bool: return o.kind(k) == "").size()
	var share := clear / (60.0 * 7 * 24 * 3)
	check(share > 0.6 and share < 0.95, "most of the time it is clear (%d%%)" % roundi(share * 100))
	var x := Weather.new(5)
	var y := Weather.new(5)
	x.step(9.0 * Border.DAY)
	y.step(1.4 * Border.DAY)
	x.step(1.4 * Border.DAY)
	check(x.now("fl") == y.now("fl") and x.forecast(3) == y.forecast(3), "the same seed brings the same weather, whatever was asked before")
	check(Weather.new(6).forecast(2) != Weather.new(7).forecast(2) or Weather.new(6).forecast(3) != Weather.new(7).forecast(3), "another seed brings another")
	# it has its own dice: nobody else comes because of it
	var still := Border.new(52)
	var wild := Border.new(52)
	for k: String in Border.AREAS:
		still.weather.fixed[k] = {}
		wild.weather.fixed[k] = {"dust": 1.0, "wind": 1.0, "wet": 1.0}  # nothing that slows the line
	still.set_open("tx", false)
	wild.set_open("tx", false)
	run(still, 40)
	run(wild, 40)
	check(still.areas.tx.rng.state == wild.areas.tx.rng.state and still.areas.tx.groups.map(func(g: Border.Group) -> Array: return [g.kind, g.papers, g.tale]) == wild.areas.tx.groups.map(func(g: Border.Group) -> Array: return [g.kind, g.papers, g.tale]), "the same people come in any weather")
	# what it changes
	var cool := Border.new(53)
	var hot := Border.new(53)
	for q: Border in [cool, hot]:
		q.set_open("tx", false)
		for g: Border.Agent in q.areas.tx.agents:
			q.order("tx", g, "spot", Vector2(-20, 20))
	cool.weather.fixed.tx = {}
	hot.weather.fixed.tx = {"heat": 1.0}
	run(cool, 45)
	run(hot, 45)
	var dry := func(q: Border) -> float: return q.areas.tx.line().reduce(func(n: float, g: Border.Group) -> float: return n + g.thirst, 0.0)
	check(dry.call(hot) > dry.call(cool) + 0.1, "heat makes people thirsty faster (%.2f against %.2f)" % [dry.call(hot), dry.call(cool)])
	var r := Border.Group.new()
	r.state = "runner"
	var guard: Border.Agent = cool.areas.tx.agents[0]
	for g: Border.Agent in cool.areas.tx.agents:
		g.pos = Vector2(-40, -200)
	guard.pos = Vector2(-2, 0)
	guard.task = "patrol"
	r.pos = Vector2(-2, 12)
	var seen := cool._seen(cool.areas.tx, r)
	cool.weather.fixed.tx = {"dust": 1.0}
	cool.weather.step(cool.clock)
	check(seen and not cool._seen(cool.areas.tx, r), "dust hides someone at the fence who was in plain sight")
	var took := []
	for sky: Dictionary in [{}, {"storm": 1.0}]:
		var q := Border.new(54)
		q.trouble.on = false
		q.weather.fixed.fl = sky
		var one: Border.Group
		for i in 3000:
			q.tick(0.1)
			for g: Border.Group in q.areas.fl.groups:
				if not one and g.state == "check":
					one = g
			if one and one.state != "check":
				break
			if one and one.path.is_empty():
				one.set_meta("s", one.get_meta("s", 0.0) + 0.1)
		took.append(one.get_meta("s"))
	check(took[1] > took[0] + 2.0 and took[1] < took[0] * 1.5, "a storm makes the line slower, not still (%.0f s for papers against %.0f)" % [took[1], took[0]])
	# an agent outside the fence finds the way back through the gate to a spot far along it
	var back := Border.new(56)
	var out: Border.Agent = back.areas.tx.agents[1]
	out.pos = Vector2(6, -1)
	back.order("tx", out, "spot", Vector2(-9, -20))
	run(back, 40)
	check(out.pos.distance_to(Vector2(-9, -20)) < 0.6, "nobody hangs on the gatepost on the way back in")
	# and it is told
	var t := Border.new(55)
	check(t.log.any(func(l: Dictionary) -> bool: return l.text.begins_with("Forecast: California sea fog until")), "the first morning has a forecast")
	run(t, Border.DAY + 5)
	check(t.log.any(func(l: Dictionary) -> bool: return l.text.begins_with("Day 2 starts. Forecast:")), "and so has the next")
	var told := []
	t = Border.new(55)
	for i in int(Border.DAY / 5) - 1:
		run(t, 5)
		for l: Dictionary in t.log:
			if l.area and l.text.trim_suffix(".") in Weather.LINES.values() and not [l.area, l.t] in told:
				told.append([l.area, l.t])
	check(told.size() >= 4 and told.size() <= 6, "each change is told once (%d in a day)" % told.size())
	done = true


## The first one in Texas's line who fits.
func await_line(b: Border, fits: Callable) -> Border.Group:
	for i in 6000:
		for g: Border.Group in b.areas.tx.groups:
			if g.state == "line" and fits.call(g):
				return g
		b.tick(0.1)
	return null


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
	run(h, 5)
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
