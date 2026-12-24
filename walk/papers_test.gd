extends "res://border_test.gd"
## Papers and stories: every lie can be found, every mistake can be cleared up, and nothing depends on who somebody is.
## godot --headless --path walk -s res://papers_test.gd      Part of tools-src/border_test.sh.


func _init() -> void:
	_clues()
	_worth()
	_agents()
	if not done:
		check(false, "the tests ran to the end")
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


## Someone who could come to the gate, as border.gd makes them. i picks who.
func anyone(i: int) -> Border.Group:
	var g := Border.Group.new()
	g.kind = Border.KINDS[i % 4]
	g.looks = {"family": ["mother", "child"], "asylum": [["elder"], ["youth"]][i / 4 % 2], "worker": ["worker"], "visitor": [["youth"], ["elder"], ["mother"]][i / 4 % 3]}[g.kind]
	g.tale = i / 8 % 2
	var lies: bool = fmod(i * 0.618034, 1.0) < {"worker": 0.32, "visitor": 0.12}.get(g.kind, 0.15)
	g.honest = not lies
	g.papers = "none" if g.kind in ["family", "asylum"] else ("forged" if lies else "good")
	return g


## Someone with exactly the papers you want, waiting in line in Texas with you in front of them.
func person(b: Border, kind: String, truth: String, odd := "") -> Border.Group:
	var g := Border.Group.new()
	b._id += 1
	g.id = b._id
	g.kind = kind
	g.looks = {"family": ["mother", "child"], "asylum": ["elder"], "worker": ["worker"], "visitor": ["youth"]}[kind]
	g.honest = truth != "false"
	g.papers = "none" if kind in ["family", "asylum"] else ("good" if g.honest else "forged")
	g.state = "line"
	g.pos = Vector2(3, 0)
	b.areas.tx.groups.append(g)
	b.player_area = "tx"
	b.player = Vector2(1.6, 0.4)
	for i in 5000:
		var f := Papers.make(g, Papers.today(b), i)
		if f.truth == truth and (odd == "" or f.clues.size() == 1 and f.clues[0].id == odd):
			g.file = f
			return g
	check(false, "there is a %s %s with %s" % [truth, kind, odd])
	return g


func _clues() -> void:
	var now := Papers.START
	var n := {"good": 0, "mistake": 0, "false": 0}
	var kinds := {}
	var hidden := 0
	var stray := 0
	var unproven := 0
	var unclear := 0
	var ages := 0
	var by_country := {}
	for i in 6000:
		var g := anyone(i)
		var f := Papers.make(g, now, hash(i))
		n[f.truth] += 1
		var q := Papers.oddities(f, now)
		if not f.country in by_country:
			by_country[f.country] = [0, 0]
		by_country[f.country][0] += int(f.truth == "false")
		by_country[f.country][1] += 1
		ages += int(Papers.age(f.card.born, now) < 16 or Papers.age(f.card.born, now) > 95)
		for x: Array in q:  # nothing looks odd without a reason behind it
			stray += int(f.clue_at(x[0]) == null)
		for c in f.clues:
			if not c.id in kinds:
				kinds[c.id] = {"mistake": 0, "false": 0}
			kinds[c.id][f.truth] += 1
			hidden += int(not q.any(func(x: Array) -> bool: return x[0] in c.fields))
			unproven += int(c.proof.is_empty() != c.false_ or c.excuse == "" or c.why == "")
		if f.truth == "good":
			continue
		var p := Papers.new(1)
		for x: Array in q:
			p.mark(f, x[0])
			p.explain(f, x[0])
		var honest := f.truth == "mistake"
		unclear += int(f.unexplained().is_empty() != honest or f.evidence().is_empty() != honest)
	check(n.good > 3000, "most people have papers with nothing wrong (%s)" % n)
	check(hidden == 0, "every lie and every mistake shows on the papers or in the answers")
	check(stray == 0, "and nothing else looks wrong")
	check(unproven == 0, "every mistake has a paper that proves it, and no lie has")
	check(unclear == 0, "asking clears up every mistake and leaves every lie")
	check(ages == 0, "nobody's card makes them a child")
	var share: float = n["false"] / float(n["false"] + n.mistake)
	check(share > 0.4 and share < 0.6, "acting on a hunch is wrong about as often as right (%d%% are lies)" % roundi(share * 100))
	check(kinds.size() == Papers.ODD.size(), "every kind of oddity comes up")
	for k: String in kinds:
		var s: float = kinds[k]["false"] / float(kinds[k]["false"] + kinds[k].mistake)
		check(s > 0.3 and s < 0.75, "%s: a lie %d%% of the time, else an honest mistake" % [k, roundi(s * 100)])
	var rates: Array = by_country.values().map(func(x: Array) -> float: return x[0] / float(x[1]))
	check(rates.max() - rates.min() < 0.05, "the country says nothing (%d%% to %d%% false)" % [roundi(rates.min() * 100), roundi(rates.max() * 100)])
	# another body for the same person changes nothing about the papers but a first name that goes with their family
	var same := true
	var plain := func(f: Papers.File) -> String:
		var s := str([f.truth, f.card, f.second, f.say, f.clues.map(func(c: Papers.Clue) -> Array: return [c.id, c.fields, c.why, c.excuse])])
		for first: String in Papers.WOMEN + Papers.MEN:  # and a relative never has the same one
			s = s.replace(first, "SOMEONE")
		return s
	for i in 400:
		var g := anyone(i)
		var one := Papers.make(g, now, i)
		g.skin = 1 + i % 5
		var two := Papers.make(g, now, i)
		same = same and plain.call(one) == plain.call(two)
	check(same, "looks change nothing about the papers, first names aside")
	# a lie and a mistake look the same until you ask
	var b := Border.new(41)
	for id: String in Papers.ODD:
		var kind := "family" if id == "child" else "worker"
		var honest: Papers.Clue = person(b, kind, "mistake", id).file.clues[0]
		var lie: Papers.Clue = person(b, kind, "false", id).file.clues[0]
		check(honest.fields.size() == lie.fields.size() and honest.excuse != lie.excuse, "%s: \"%s\" or \"%s\"" % [id, honest.excuse, lie.excuse])


## What you decide counts, and you hear about it later.
func _worth() -> void:
	var worth := {}
	for q: Array in [["false", "detain", "ask"], ["false", "detain", ""], ["good", "detain", ""], ["mistake", "detain", "ask"], ["false", "in", ""], ["false", "process", "ask"], ["mistake", "in", "ask"], ["mistake", "back", ""]]:
		var b := Border.new(42)
		b.trouble.on = false
		run(b, 5)
		var g := person(b, "worker", q[0], "" if q[0] == "good" else "number")
		var f := b.checks.show(b, g)
		if q[2]:
			b.checks.mark(f, f.clues[0].fields[0])
			b.checks.explain(f, f.clues[0].fields[0])
		var was := b.stakes.reports.size()
		if q[1] == "detain":
			var no := b.checks.detain(b, "tx", g)
			check(no == "", "%s: you can detain them %s" % [q[0], no])
		else:
			b.decide("tx", g, q[1])
		check(b.stakes.reports.size() == was, "%s, %s: nobody tells you at once" % [q[0], q[1]])
		var trust := b.public
		run(b, 5 * Border.HOUR)
		var said: Array = b.stakes.reports.filter(func(x: Dictionary) -> bool: return x.from in ["Records office", "Police"] and "at El Paso" in x.text)
		check(said.size() == 1, "%s, %s: \"%s\"" % [q[0], q[1], said[0].text if said else "nothing"])
		worth[" ".join(q).strip_edges()] = [b.checks.day.right - b.checks.day.wrong, b.public - trust]
	check(worth["false detain ask"][0] == 1 and worth["false process ask"][0] == 1, "stopping a lie you can prove is right")
	check(worth["false detain"][0] == -1 and worth["false detain"][1] < worth["false detain ask"][1] - 1, "without evidence it costs trust, even when they lied")
	check(worth["good detain"][0] == -1 and worth["mistake detain ask"][0] == -1 and worth["good detain"][1] < worth["false detain"][1] - 0.5, "and more when they did nothing")
	check(worth["false in"][0] == -1 and worth["mistake back"][0] == -1 and worth["mistake in ask"][0] == 1, "letting a lie in is wrong, clearing up a mistake is right")
	# even late in the day it reaches the report
	var b := Border.new(43)
	b.trouble.on = false
	b.clock = Border.DAY - 20
	var g := person(b, "worker", "false", "stamp")
	b.checks.show(b, g)
	b.decide("tx", g, "in")
	run(b, 25)
	check(b.report.papers.looked == 1 and b.report.papers.wrong == 1 and b.report.books.reports.any(func(x: Dictionary) -> bool: return "false papers" in x.text), "it is in the day's report (%s)" % Papers.summary(b.report.papers))
	check(b.checks.day.looked == 0, "and the next day starts clean")


## Agents check by the same rules when you are away, and make mistakes. The line never waits for you.
func _agents() -> void:
	var sum := {false: {"stopped": 0, "missed": 0, "delayed": 0}, true: {"stopped": 0, "missed": 0, "delayed": 0}}
	for careful: bool in sum:
		for s in 3:
			var b := Border.new(44 + s)
			b.trouble.on = false
			b.set_careful(careful)
			run(b, 500)
			for k: String in sum[careful]:
				sum[careful][k] += b.checks.day[k]
	var rate := func(d: Dictionary) -> float: return d.stopped / maxf(1.0, d.stopped + d.missed)
	check(sum[false].stopped > 0 and sum[false].missed > 0, "agents stop some false papers alone and miss some (%s)" % sum[false])
	check(rate.call(sum[true]) > rate.call(sum[false]) + 0.25, "careful checks find more (%d%% against %d%%)" % [roundi(rate.call(sum[true]) * 100), roundi(rate.call(sum[false]) * 100)])
	check(sum[false].delayed + sum[true].delayed > 0, "and they hold up someone honest now and then (%d, %d)" % [sum[false].delayed, sum[true].delayed])
	var b := Border.new(45)
	b.trouble.on = false
	b.set_open("tx", false)
	run(b, 60)
	b.set_open("tx", true)
	var front: Border.Group = b.areas.tx.line().filter(func(x: Border.Group) -> bool: return x.state == "line")[0]
	front.talking = true
	b.checks.show(b, front)
	var c: Dictionary = b.areas.tx.count.duplicate()
	run(b, 60)
	var past: int = b.areas.tx.count["in"] + b.areas.tx.count.process + b.areas.tx.count.back - c["in"] - c.process - c.back
	check(past >= 3 and front.state == "line", "the line goes on while you read someone's papers (%d people in a minute)" % past)
	var career := Border.new(1)
	(load("res://balance.gd") as Script).play(career, "papers")
	check(career.stakes.over.good, "a career reading papers: %s, the public %d, Washington %d" % [career.stakes.over.title, career.public, career.washington])
	done = true
