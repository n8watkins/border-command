extends "res://border_test.gd"
## What keeps the game fair and worth playing: promises to the news, orders that break and can be made up for, pay for careful
## reading, trouble that waits for you, and nothing that repeats itself. godot --headless --path walk -s res://loop_test.gd -- <part>


func _init() -> void:
	var part := OS.get_cmdline_user_args()
	match part[0] if part else "":
		"news":
			_news()
		"orders":
			_orders()
		"papers":
			_reading()
		"repeats":
			_repeats()
		_:
			_yours()
	if not done:
		check(false, "the tests ran to the end")
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


func untroubled(s: int) -> Border:
	var b := Border.new(s)
	b.trouble.on = false
	return b


## The news stands there and asks.
func ask(b: Border, k: String, story: String) -> void:
	b.newsroom._quiet = 0.0
	b.areas[k].press_wait = 0
	b._call_press(b.areas[k], story)
	b.areas[k].press.path.clear()


# ---------------------------------------------------------------- promises
func _news() -> void:
	var b := untroubled(21)
	var n := b.newsroom
	var a: Border.Area = b.areas.tx
	ask(b, "tx", "collapse")
	var words := n.terms(b, a)
	check("until 07:00" in words and "Price: 3 agents left" in words and "Public +3" in words and "Breaking it costs the public 9" in words, "the choice says what it costs before you press: " + words.replace("\n", " / "))
	var p := b.public
	b.answer("tx", "change")
	check(is_equal_approx(b.public, p + 3.0) and n.vows.size() == 1, "a promise is worth something at once")
	var tied: Array = n.vows[0].who
	check(tied.size() == 1 and tied.all(func(g: Border.Agent) -> bool: return g.order == "help"), "one agent is tied down")
	b.order("tx", null, "fence")
	check(tied.all(func(g: Border.Agent) -> bool: return g.order == "help") and a.agents.filter(func(g: Border.Agent) -> bool: return g.order == "fence").size() == 3, "an order to everyone leaves them where you promised")
	b.order("tx", null, "auto")
	run(b, Border.PROMISE + 30)
	check(tied.all(func(g: Border.Agent) -> bool: return g.order == "help"), "and they stay there longer than an afternoon")
	b.drive("tx", tied[0])
	b.tick(0.1)
	b.undrive()
	b.tick(0.1)
	check(n.vows.size() == 1 and tied[0].order == "help", "being that agent for a while breaks nothing")
	# the same promise again
	ask(b, "ca", "collapse")
	check(n.worth("collapse")[0] == 1.5 and "half" in n.terms(b, b.areas.ca), "the same question again that day gives half")
	b.answer("ca", "stand")
	# breaking it
	p = b.public
	b.order("tx", tied[0], "auto")
	b.tick(0.1)
	check(n.vows.is_empty() and b.public < p - 8.9, "breaking a promise costs three times what it gave (%.1f)" % (b.public - p))
	check(b.stakes.reports[-1].from == "News" and "broke it" in b.stakes.reports[-1].text, "and they say so: " + b.stakes.reports[-1].text)
	check(tied[0].order == "auto", "the agent is free again")
	# until seven
	b = untroubled(22)
	n = b.newsroom
	ask(b, "tx", "closed")
	b.answer("tx", "change")
	b.clock = Border.DAY - 1.0
	run(b, 0.5)
	check(n.breaks("tx", "closed"), "a promise holds to the end of the day")
	run(b, 1)
	b.set_open("tx", false)
	p = b.public
	b.tick(0.1)
	check(n.vows.is_empty() and b.public > p - 1, "and not longer")
	# one that needs money
	b = untroubled(23)
	n = b.newsroom
	ask(b, "fl", "turned")
	check(n.offer(b, b.areas.fl).money == Newsroom.MONEY, "with nothing left to change it costs money")
	b.stakes.money = 5.0
	p = b.public
	b.answer("fl", "change")
	check(b.areas.fl.press != null and b.public == p, "which you cannot promise without having it")
	b.stakes.money = 100.0
	b.answer("fl", "change")
	check(b.areas.fl.press == null and b.stakes.money == 100.0 - Newsroom.MONEY, "and pay when you do")
	for story: String in Newsroom.FRESH:
		b = untroubled(24)
		if story == "turned":
			b.set_rule("asylum", "back")
		if story == "closed":
			b.set_open("ca", false)
		ask(b, "ca", story)
		words = b.newsroom.terms(b, b.areas.ca)
		check("Price: " in words and not "Price: \n" in words, "%s: %s" % [story, words.replace("\n", " / ")])
		b.answer("ca", "change")
		b.tick(0.1)
		check(b.newsroom.vows.size() == 1, "%s: it does not break by itself" % story)
	done = true


# ---------------------------------------------------------------- Washington's orders
func with_order(id: String) -> Border:
	var b := untroubled(31)
	b.stakes.order = Stakes.ORDERS[id].duplicate()
	b.stakes.order.id = id
	b.stakes.order.area = "tx"
	b.stakes.today = {}
	b.stakes.snag = {}
	b.tick(0.1)
	return b


func _orders() -> void:
	var heard := []
	for id in ["forged", "fence"]:
		var b := with_order(id)
		var s := b.stakes
		var what: String = s.id_count()
		b.happened.connect(func(_a: String, w: String, _g: RefCounted) -> void: heard.append(w))
		s.today[what] = 4.0 if id == "forged" else 7.0
		b.tick(0.1)
		check(s.snag.is_empty() and s.result() == "kept", "%s: at the limit it still holds" % id)
		s.today[what] += 1
		heard.clear()
		b.tick(0.1)
		check(not s.snag.is_empty() and "broken" in heard and s.reports[-1].from == "Washington" and "For half" in s.reports[-1].text, "%s: said at once: %s" % [id, s.reports[-1].text])
		s.today[what] += 3
		b.tick(0.1)
		check(s.result() == "half", "%s: three more and you still get half" % id)
		s.today[what] += 1
		b.tick(0.1)
		check(s.result() == "broken" and s.snag.has("gone"), "%s: a fourth and it is gone" % id)
	# a gate that was open too long
	var b := with_order("shut")
	var s := b.stakes
	b.clock = Border.HOUR * 5
	run(b, 15)
	check(s.snag.is_empty(), "shut: a little late is fine")
	run(b, 8)
	check(not s.snag.is_empty(), "shut: too late to make three hours, and it says so")
	b.set_open("tx", false)
	run(b, Border.HOUR * 3)
	check(s.result() == "half", "shut: three hours later in the day bring half")
	b = with_order("shut")
	b.clock = Border.HOUR * 5
	b.set_open("tx", false)
	run(b, Border.HOUR * 3 + 5)
	check(b.stakes.result() == "kept" and b.stakes.snag.is_empty(), "shut: from noon to three is keeping it")
	# money for shelter
	b = with_order("shelter")
	b.stakes.set_care(b, 1)
	b.clock = Border.HOUR * 2
	run(b, 12)
	check(not b.stakes.snag.is_empty(), "shelter: it breaks once the money goes out after nine")
	b.stakes.set_care(b, 0)
	run(b, 60)
	check(b.stakes.result() == "half", "shelter: stopping it brings half")
	b.stakes.set_care(b, 1)
	run(b, 35)
	check(b.stakes.result() == "broken", "shelter: starting again brings nothing")
	# numbers to reach
	for id in ["turnback", "workers"]:
		b = with_order(id)
		b.clock = Border.HOUR * 11.9
		b.stakes.today = {}
		run(b, 1)
		check(b.stakes.snag.is_empty(), "%s: no warning in the afternoon" % id)
		b.stakes.today = {}
		run(b, 5)
		check(not b.stakes.snag.is_empty(), "%s: at seven in the evening you hear that it will fail" % id)
		b.stakes.today[b.stakes.id_count()] = 21.0
		check(b.stakes.result() == "half", "%s: most of it brings half" % id)
		b.stakes.today[b.stakes.id_count()] = 28.0
		check(b.stakes.result() == "kept", "%s: all of it brings all of it" % id)
	# what it is worth
	b = with_order("workers")
	s = b.stakes
	s.today = {"workers": 28.0}
	var w := b.washington
	var m := s.money
	s.day_end(b)
	check(b.washington == w + 10 and s.money == m + 30, "kept: Washington +10 and $30k")
	s.today = {"workers": 22.0}
	s.snag = {"what": "", "from": 0.0}
	b.washington = 50.0
	m = s.money
	var r := s.day_end(b)
	check(r.result == "half" and b.washington == 55.0 and s.money == m + 15, "made up for: half of both")
	for cost in [10, 13, 16]:
		s.today = {}
		s.snag = {}
		b.washington = 50.0
		s.day_end(b)
		check(b.washington == 50.0 - cost, "not kept: Washington -%d" % cost)
	_never_paid()
	done = true


## No order pays money for people turned back or detained, whether it is kept or made up for.
func _never_paid() -> void:
	for id: String in Stakes.ORDERS:
		var got := []
		for many in [false, true]:  # the same evening, without and with forty turned back and forty detained
			var b := with_order(id)
			var s := b.stakes
			s.today = {}
			if many:
				for i in 40:
					s.count("back")
					s.count("detain")
			var m := s.money + b.works.fund
			var r := s.day_end(b)
			got.append([s.money + b.works.fund - m, r.bonus if r.result != "broken" else 0])
		check(got[0] == got[1], "%s: forty turned back and forty detained bring no money (%s)" % [id, str(got)])
	for n in [25, 19]:
		var b := with_order("turnback")
		var s := b.stakes
		s.today = {"back": float(n)}
		s.snag = {} if n == 25 else {"what": "", "from": 0.0}
		var m := s.money + b.works.fund
		var r := s.day_end(b)
		check(r.result == ("kept" if n == 25 else "half") and s.money + b.works.fund == m and r.bonus == 0, "turnback %s: Washington is pleased, and pays nothing" % r.result)
	# and nothing at the moment it happens
	for v in ["back", "detain"]:
		var b := untroubled(43)
		run(b, 1)
		var g := Border.Group.new()
		g.kind = "worker"
		g.papers = "forged"
		var m := b.stakes.money + b.works.fund
		b.stakes.settled("tx", g, v)
		check(b.stakes.money + b.works.fund == m, "%s: no money at the moment it happens" % v)


# ---------------------------------------------------------------- reading papers
func judged(truth: String, verdict: String, asked: bool) -> Border:
	var b := untroubled(41)
	run(b, 1)
	var g := Border.Group.new()
	for s in 4000:  # someone with what we are looking for
		b.checks.seed_ = s
		g = Border.Group.new()
		g.id = 9000 + s
		g.kind = "worker"
		g.looks = ["worker"]
		g.papers = "forged" if truth == "false" else "good"
		var f := b.checks.of(b, g)
		if f and f.truth == truth:
			break
	b.checks.show(b, g)
	var f := g.file
	check(f and f.truth == truth, "found someone: " + truth)
	if asked:
		for q: String in f.words:
			b.checks.question(f, q)
		for q: Array in Papers.oddities(f, Papers.today(b)):
			b.checks.mark(f, q[0])
			b.checks.explain(f, q[0])
	var heard := []
	b.happened.connect(func(_a: String, w: String, _g: RefCounted) -> void: heard.append(w))
	b.checks.judge(b, "tx", g, verdict)
	check(heard.count("judged") == 1, "the screen is told once, so the player hears it")
	return b


func _reading() -> void:
	var good := judged("good", "in", false)
	check("Good eye" in good.checks.told.text and good.checks.day.right == 1, "letting an honest person in is right, and you hear it at once: " + good.checks.told.text.replace("\n", " / "))
	for v in ["back", "process"]:
		var b := judged("good", v, false)
		check(b.checks.day.wrong == 1 and "in order" in b.checks.told.text, "an honest person sent %s is wrong: %s" % [v, b.checks.told.text.get_slice("\n", 0)])
	var lie := judged("false", "in", false)
	var slip := judged("mistake", "in", false)
	check(lie.checks.told.text == slip.checks.told.text and lie.checks.day.open == 1, "what you did not ask about reads the same for a lie and a mistake: " + lie.checks.told.text.replace("\n", " / "))
	run(lie, 100)
	check(lie.checks.day.open == 0 and lie.checks.tally().begins_with("0 right, 1 wrong"), "until you hear what it was")
	var three := ["process", "back"].map(func(v: String) -> Array: return [judged("false", v, true).checks.day.right, judged("false", v, true).stakes.money])
	check(three[0] == three[1] and three[0][0] == 1, "spotting a false paper counts the same whatever happens to them, and pays nothing by itself")
	check(judged("false", "back", false).checks.day.right == 0, "turning someone back without seeing why is not spotting anything")
	# the bonus
	for q in [[8, 0, 30], [7, 0, 0], [9, 1, 30], [8, 1, 0], [20, 5, 0]]:
		var b := untroubled(42)
		b.checks.day.right = q[0]
		b.checks.day.wrong = q[1]
		var m := b.stakes.money
		var f := b.works.fund
		var d := b.checks.day_end(b)
		check(b.works.fund == f + q[2] and b.stakes.money == m and d.bonus == q[2], "%d right and %d wrong put $%dk in the building fund: %s" % [q[0], q[1], q[2], Papers.accuracy(d)])
	done = true


# ---------------------------------------------------------------- nothing twice
func _repeats() -> void:
	var b := Border.new(51)
	b.set_rule("family", "back")
	b.set_rule("asylum", "back")
	var visits := {}  # day -> how many
	var asked := {}  # day, area, story -> how many
	var begun := []  # [kind, area, clock]
	var open := {}
	var close := 0
	b.happened.connect(func(k: String, what: String, _g: RefCounted) -> void:
		if what == "press":
			visits[b.day] = visits.get(b.day, 0) + 1
			var key := "%d %s %s" % [b.day, k, b.areas[k].story]
			asked[key] = asked.get(key, 0) + 1)
	while b.day <= 4 and b.stakes.over.is_empty():
		b.public = 70.0  # nobody is thrown out here
		b.washington = 70.0
		for k in Border.AREAS:
			b.stakes.strain[k] = 0
			if b.press_ready(b.areas[k]):
				b.answer(k, "stand")
		b.tick(0.1)
		for k in Border.AREAS:
			var s := b.trouble.here(k)
			if s and open.get(k) != s:
				for q: Array in begun:
					if q[0] == s.kind and b.clock - q[2] < Trouble.APART - 0.2:
						close += 1
				begun.append([s.kind, k, b.clock])
			elif not s and open.get(k):
				begun.append([open[k].kind, k, b.clock])
			open[k] = s
	check(visits.values().max() <= Newsroom.VISITS, "never more than four news visits a day in all (%s)" % str(visits))
	check(begun.size() > 40 and close == 0, "the same trouble never comes twice within three hours, anywhere (%d in %d days)" % [begun.size() / 2, b.day - 1])
	print("     questions: ", asked)
	# the same question, only when something new happened
	b = untroubled(52)
	ask(b, "tx", "slipped")
	b.answer("tx", "stand")
	var again := 0
	for i in 4:
		b.newsroom._quiet = 0.0
		b.areas.tx.press_wait = 0
		b._call_press(b.areas.tx, "slipped")
		again = i + 1
		if b.areas.tx.press:
			break
	check(again == Newsroom.FRESH.slipped and b.newsroom.more["txslipped"] == again, "the same question comes back only after %d more got past" % again)
	b = untroubled(53)
	b.set_open("ca", false)
	b.areas.tx.press_wait = 999.0  # nothing from elsewhere first
	b.areas.fl.press_wait = 999.0
	run(b, 65)
	check(b.areas.ca.story == "closed", "a shut gate brings the news")
	b.answer("ca", "stand")
	run(b, 300)
	check(not b.areas.ca.press or b.areas.ca.story != "closed", "and not again while it is the same shut gate")
	done = true


# ---------------------------------------------------------------- trouble waits for you
func _yours() -> void:
	var b := scene("argue", false)
	var t := b.trouble
	var s: Trouble.Scene = t.scenes.tx
	var a: Border.Area = b.areas.tx
	s.yours = 0.0
	s.claimed = false
	s.doing = {"how": "grab", "i": 0, "by": a.agents[0], "left": 1.0, "order": false}
	b.tick(0.1)
	check(s.claimed and s.yours > 19 and s.doing.is_empty(), "when you arrive, an agent lets go of what they were about to do")
	var free := 0.0
	while t.here("tx") == s and s.doing.is_empty() and s.heat < 3 and free < 40:
		b.tick(0.1)
		free += 0.1
	check(free > 18 or s.heat == 3 and free > 12, "they hold back for about 20 seconds, or until someone gets hurt (%.0f s, heat %d)" % [free, s.heat])
	b = scene("film", true)
	t = b.trouble
	s = t.scenes.tx
	s.claimed = false
	s.yours = 0.0
	free = 0.0
	while t.here("tx") == s and s.doing.is_empty() and free < 60:
		b.tick(0.1)
		free += 0.1
	check(free > 19.5, "something harmless does not end under your eyes either (%.0f s)" % free)
	# an agent being there takes nothing from you
	b = scene("argue", false)
	t = b.trouble
	s = t.scenes.tx
	near(b)
	s.doing = {"how": "talk", "i": 0, "by": b.areas.tx.agents[0], "left": 2.0, "order": false}
	check(t.why_not(b, s, "talk", 0) != "Wait" and t.act(b, s, "talk") == "" and s.doing.by == null, "you may step in front of an agent")
	check(t.why_not(b, s, "talk", 0) == "Wait" and t.why_not(b, s, "talk", 0, b.areas.tx.agents[0]) == "Wait", "but nobody does two things at once")
	# what you only learn in person
	b = scene("jump", true)
	t = b.trouble
	s = t.scenes.tx
	t.ask(b, s, b.areas.tx.agents[0])
	check(s.asked and not s.heard and not s.more()[0] in s.said.text, "an agent who asks hears less")
	var odds := t.chance(b, s, "talk", 0)
	t.ask(b, s)
	check(s.heard and s.more()[0] in s.said.text and t.chance(b, s, "talk", 0) >= odds, "you hear the story behind it: " + s.said.text)
	for g: Border.Group in b.areas.tx.line():
		g.thirst = 0.5
	t.leave(b, s)
	check(b.areas.tx.line().all(func(g: Border.Group) -> bool: return g.thirst < 0.3) and "Because you asked" in t.news.tx.text and t.day.tx.heard == 1, "and it does something for the area: " + t.news.tx.text)
	check("asked in person: 1" in Trouble.summary(t.day_end(b)), "which is in the day's report")
	for kind: String in Trouble.KINDS:
		check(Trouble.MORE[kind].fine[1] in Trouble.HELPS and Trouble.MORE[kind].bad[1] in Trouble.HELPS, "%s has a story behind it" % kind)
	done = true
