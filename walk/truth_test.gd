extends "res://people_test.gd"
## Stories that do not fit together: honest and nervous, or not true. The two must start alike, no look may lie more often than another,
## and nerves must say nothing about it.
## godot --headless --path walk -s res://truth_test.gd      Part of tools-src/border_test.sh.


func _init() -> void:
	_written()
	_balance()
	_sets()
	_asking()
	_turns_out()
	done = true
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


func made(id: int, kind: String, looks: Array, skin := 0) -> Border.Group:
	var g := Border.Group.new()
	g.id = id
	g.kind = kind
	g.looks = looks.duplicate()
	g.skin = skin
	g.state = "line"
	g.pos = Vector2(1.0, 0.0)
	return g


const WHO := [["family", ["mother", "child"]], ["family", ["mother", "child", "worker"]], ["asylum", ["elder"]], ["asylum", ["youth"]], ["worker", ["worker"]], ["visitor", ["youth"]], ["visitor", ["elder"]], ["visitor", ["mother"]]]


func _written() -> void:
	check(Truth.ALL.size() >= 14, "%d situations, each honest and not true" % Truth.ALL.size())
	var never := RegEx.create_from_string("(?i)\\b(skin|dark|black|white|brown|accent|foreign|nationality|religion|scarf|hijab|headscarf|muslim|mexican|haitian|spanish|arab|clothes|dressed)\\b")
	var words := 0
	for k: String in Truth.ALL:
		var q: Dictionary = Truth.ALL[k]
		if q.again.size() != 2 or q.was.size() != 2 or q.again[0] == q.again[1] or not (q.has("also") or q.has("see")) or q.has("then") and q.then.size() != 3:
			check(false, k + " has both sides, and something that does not fit")
		words += 1 if never.search(JSON.stringify(q)) else 0
	check(words == 0, "no story says anything about skin, country, language, clothes or accent")
	var seen := {}
	for w: Array in WHO:
		for k: String in Truth.fit(made(1, w[0], w[1])):
			seen[k] = true
			var q: Dictionary = Truth.ALL[k]
			if Truth.index(made(1, w[0], w[1]), q.who) < 0 or q.has("then") and Truth.index(made(1, w[0], w[1]), q.then[0]) < 0:
				check(false, "%s has everyone it needs" % k)
	check(seen.size() == Truth.ALL.size(), "somebody can have each of them")


## The share of lies, and how nervous people are, by anything you can see.
func _balance() -> void:
	var b := Border.new(5)
	var n := {}
	var nerve := [[], []]
	var id := 0
	for w: Array in WHO:
		for skin in 6:
			for k in 700:
				id += 1
				var g := made(id, w[0], w[1], skin)
				var st := b.stories.of(b, g)
				for by: String in ["look " + w[1][0], "kind " + w[0], "body %d" % skin, "body %d of a %s" % [skin, w[1][0]]]:
					var t: Array = n.get_or_add(by, [0, 0, 0])
					t[0] += 1
					t[1] += 1 if st.sit else 0
					t[2] += 1 if st.lie else 0
				if st.sit:
					nerve[int(st.lie)].append(st.souls[0].nerve)
	var low := 1.0
	var high := 0.0
	for by: String in n:
		var share: float = float(n[by][2]) / n[by][0]
		low = minf(low, share)
		high = maxf(high, share)
	check(high - low < 0.06, "no look, body or reason to come lies more often than another: %.1f to %.1f percent" % [low * 100, high * 100])
	var mean := func(a: Array) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / a.size()
	check(absf(mean.call(nerve[0]) - mean.call(nerve[1])) < 0.02, "honest people are as nervous as liars (%.2f and %.2f)" % [mean.call(nerve[0]), mean.call(nerve[1])])
	check(nerve[0].size() > nerve[1].size() * 1.5, "and most odd stories are honest (%d and %d)" % [nerve[0].size(), nerve[1].size()])


## Families look like families, and one that does not is no hint: it is as common among real parents as among others.
func _sets() -> void:
	var b := Border.new(8)
	var n := {"true on land": [0, 0], "not true on land": [0, 0], "real parents at sea": [0, 0], "others at sea": [0, 0]}
	var names := 0
	for id in range(1, 24001):
		var g := made(id, "family", ["mother", "child", "worker"] if id % 3 == 0 else ["mother", "child"], id % 9)
		var by := "not true on land" if b.stories.of(b, g).lie else "true on land"
		for i in g.story.souls.size():
			var s: Stories.Soul = g.story.souls[i]
			names += int(s.look != "child" and s.name != "Elias" and (s.name in Papers.SCARF) != (Stories.body(g, i, 3) == 1))
		if id % 2:
			g = made(id, "family", [["mother", "elder", "youth", "worker"][id / 2 % 4], "child"], id % 9)
			g.wet = Sea.Wet.new()
			var r := RandomNumberGenerator.new()
			r.seed = id
			n["real parents at sea" if b.sea._kin(r, g).real else "others at sea"][1] += int(_odd_set(g))
			n["real parents at sea" if b.sea._kin(_same(id), g).real else "others at sea"][0] += 1
			g = made(id, "family", ["mother", "child"], id % 9)
		n[by][0] += 1
		n[by][1] += int(_odd_set(g))
	var share := n.values().map(func(t: Array) -> float: return float(t[1]) / t[0])
	check(share.max() < 0.14 and share.min() > 0.06, "about one family in ten does not look alike %s" % str(share.map(func(x: float) -> String: return "%.1f%%" % (x * 100))))
	check(share.max() - share.min() < 0.025, "and it is as common in true stories as in the others, on land and at sea")
	check(names == 0, "a mother and a father have names that go together")


func _same(id: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = id
	return r


func _odd_set(g: Border.Group) -> bool:
	return range(1, g.looks.size()).any(func(i: int) -> bool: return Stories.body(g, i, 3) != Stories.KIN[g.looks[0]][g.looks[i]][g.skin % 3])


## A group with that story.
func with(b: Border, k: String, lie: bool) -> Border.Group:
	for w: Array in WHO:
		if k in Truth.fit(made(1, w[0], w[1])):
			for id in range(1, 60000):
				var r := b.stories._rng(made(id, w[0], w[1]), 2)
				if r.randf() < Truth.ODD and (r.randf() < Truth.LIES) == lie:
					var g := made(id, w[0], w[1])
					if b.stories.of(b, g).sit == k:
						return g
	return null


func _asking() -> void:
	var b := Border.new(9)
	b.player = Vector2(-0.5, 0)
	var alike := true
	var apart_ := true
	var hot := true
	var found := 0
	for k: String in Truth.ALL:
		var q: Dictionary = Truth.ALL[k]
		var first := []
		var second := []
		var pressed := []
		for lie: bool in [false, true]:
			var g := with(b, k, lie)
			if not g:
				check(false, k + " turns up")
				return
			var st := g.story
			var i := Truth.index(g, q.who)
			first.append(b.stories.ask(b, g, i, q.q))
			st.souls[i].nerve = 1.0
			pressed.append(b.stories.ask(b, g, i, q.q))
			for n in 3:
				b.stories.moment(b, g, i)
			second.append(b.stories.ask(b, g, i, q.q))
			if q.has("then"):
				var j := Truth.index(g, q.then[0])
				st.souls[j].nerve = 0.2
				if b.stories.alone(b, g, j) != q.then[1 + int(lie)]:
					check(false, k + ": the other one tells you more")
			found += 1
		alike = alike and first[0] == first[1]
		hot = hot and pressed[0] == pressed[1]
		apart_ = apart_ and second[0] != second[1]
	check(alike and found == Truth.ALL.size() * 2, "both versions start with the same words")
	check(hot, "someone too nervous to think says the same, honest or not")
	check(apart_, "a kind word and asking again tells them apart")
	var g := with(b, "money", false)
	var was: float = g.story.souls[0].nerve
	b.stories.ask(b, g, 0, "why")
	var said := b.stories.press(b, g, 0)
	check(g.story.souls[0].nerve > was + 0.1 and said == Truth.ALL.money.hot, "pressing makes it worse and proves nothing")
	was = g.story.souls[0].nerve
	b.stories.drank(b, g)
	check(g.story.souls[0].nerve < was, "water helps")


func _turns_out() -> void:
	for q: Array in [["birthday", true, "in", -1], ["birthday", true, "process", 1], ["birthday", false, "in", 1], ["birthday", false, "process", -1], ["birthday", false, "back", -1], ["address", true, "in", -1], ["address", false, "back", -1], ["address", true, "process", 1]]:
		var b := calm(21)
		var g := with(b, q[0], q[1])
		var n: int = b.stakes._later.size()
		Truth.judge(b, "tx", g, q[2])
		if b.stakes._later.size() != n:
			check(false, "nothing comes out about people you never asked")
		b.stories.ask(b, g, 0, "you")
		Truth.judge(b, "tx", g, q[2])
		var l: Array = b.stakes._later
		check(l.size() == n + 1 and signi(l[-1].tone) == q[3] and Truth.ALL[q[0]].was[int(q[1])] in l[-1].text, "%s, %s, %s: %s" % [q[0], "not true" if q[1] else "honest", q[2], l[-1].text if l else "nothing"])
		Truth.judge(b, "tx", g, q[2])
		if l.size() != n + 1:
			check(false, "it comes out once")
	var b := calm(22)
	var bad_ := with(b, "notdad", true)
	check(b.trouble.proof(bad_, "doubt") and not b.trouble.proof(with(b, "notdad", false), "doubt"), "holding someone for a story holds up only when it was not true")
