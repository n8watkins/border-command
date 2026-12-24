extends SceneTree
## What goes on in everybody: a line that sours by itself, a kind word, what is seen and told on, and that nothing about looks matters.
## sh tools-src/border_test.sh part minds minds_test.gd

const WHY := ["family", "work", "home", "visit", "sell", "safety"]
const HOT := {"heat": 1.0, "you": Vector2.ZERO}
const COOL := {"heat": 0.1, "you": Vector2.ZERO}

var bad := 0


func _init() -> void:
	_sours()
	_settles()
	_rubs_off()
	_seen()
	_told()
	_word()
	_cares()
	_same()
	_children()
	_all_wants()
	_by_itself()
	_steady()
	_again()
	_gone()
	_wild()
	_cost()
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1


## Thirty people in one line, a good meter apart.
func line(s: int, n := 30) -> Minds:
	var m := Minds.new(s)
	for i in n:
		m.add({"id": "p%d" % i, "why": WHY[i % 6], "at": Vector2(i * 1.1, 0.0), "place": i})
	return m


func run(m: Minds, seconds: float, around: Dictionary) -> Array[Dictionary]:
	var w: Array[Dictionary] = []
	for i in int(seconds * 2.0):
		w = m.step(0.5, around)
	return w


func count(w: Array[Dictionary], wants: Array) -> int:
	return w.filter(func(d: Dictionary) -> bool: return d.want in wants).size()


func patience(m: Minds, from: int, to: int) -> float:
	var s := 0.0
	for i in range(from, to):
		s += m.view("p%d" % i).patience
	return s / (to - from)


func _sours() -> void:
	var worst := 99
	var early := 0
	var hot := 0.0
	var cool := 0.0
	var calm := 0
	for s in range(1, 13):
		var m := line(s)
		early = maxi(early, count(run(m, 60, HOT), ["complain", "push in", "walk off"]))
		worst = mini(worst, count(run(m, 260, HOT), ["complain", "push in", "walk off"]))
		hot += m.mood().tense / 12.0
		m = line(s)
		run(m, 320, COOL)
		cool += m.mood().tense / 12.0
		m = Minds.new(s)  # the same people, but the line moves
		var ids := []
		for i in 100:
			var id := "q%d" % i
			ids.append(id)
			m.add({"id": id, "why": WHY[i % 6], "at": Vector2(ids.size() * 1.1, 0.0), "place": ids.size() - 1})
			if ids.size() > 30:
				m.leave(ids.pop_front())
				for k in 30:
					m.put(ids[k], {"at": Vector2(k * 1.1, 0.0), "place": k})
				calm = maxi(calm, count(run(m, 12, HOT), ["complain", "push in"]))
	check(early == 0 and worst >= 12, "a slow line in the heat gets restless by itself: nobody after a minute, at least %d of 30 after five" % worst)
	check(hot > cool + 0.2, "sooner than in the cool: %.2f against %.2f tense" % [hot, cool])
	check(calm <= 1, "and a line that moves stays quiet in the same heat")


func _settles() -> void:
	var fine := true
	var left := 0
	var words := 0.0
	var water := 0.0
	for s in range(1, 9):
		var a := line(s)
		var b := line(s)
		var c := line(s)
		for m: Minds in [a, b, c]:
			run(m, 270, HOT)
		var before := a.mood().tense as float
		for i in 30:
			for m: Minds in [a, b]:
				m.tell({"what": "calm", "to": "p%d" % i})
			a.tell({"what": "water", "to": "p%d" % i})
		var w := run(a, 60, HOT)
		run(b, 60, HOT)
		run(c, 60, HOT)
		left = maxi(left, count(w, ["complain", "push in"]))
		fine = fine and a.mood().tense < 0.5 * before and c.mood().tense > before
		run(a, 60, HOT)
		run(b, 60, HOT)
		words += patience(b, 0, 30) / 8.0
		water += patience(a, 0, 30) / 8.0
	check(fine and left <= 2, "a calm word and water settle it, for a minute at least; without them it gets worse")
	check(water > words + 0.1, "words alone wear off when people are thirsty: %.2f against %.2f patience after two minutes" % [words, water])
	var m := line(3, 1)
	run(m, 300, HOT)
	var gain := []
	for i in 3:
		var was: float = m.view("p0").patience
		m.tell({"what": "calm", "to": "p0"})
		gain.append(m.view("p0").patience - was)
	check(gain[0] > gain[1] * 2.0 and gain[1] > gain[2] * 2.0, "the third calm word in a row is only a word")


func _rubs_off() -> void:
	var near := 0.0
	var far := 0.0
	for s in range(1, 9):
		var a := line(s)
		var b := Minds.new(s)
		for i in 30:
			b.add({"id": "p%d" % i, "why": WHY[i % 6], "at": Vector2(i * 1.1, 0.0), "place": i} if i not in [4, 5] else {"id": "p%d" % i, "why": WHY[i % 6], "at": Vector2(i * 1.1, 0.0), "place": i, "patience": 0.0, "thirst": 1.0})
		for m: Minds in [a, b]:
			run(m, 60, COOL)
		near += (patience(a, 2, 4) - patience(b, 2, 4)) / 8.0
		far += absf(patience(a, 25, 30) - patience(b, 25, 30)) / 8.0
	check(near > 0.05 and far < 0.01, "two angry people take %.2f patience from those beside them and %.3f from the far end" % [near, far])


func _seen() -> void:
	var m := line(4)
	run(m, 10, COOL)
	var a := m.tell({"what": "shove", "to": "p10"})
	var heads := 0
	var phones := 0
	for i in 4:
		var w := m.step(0.5, COOL)
		heads = maxi(heads, w.filter(func(d: Dictionary) -> bool: return d.has("look") and d.look.is_equal_approx(Vector2(11.0, 0.0))).size())
		phones = maxi(phones, count(w, ["film"]))
	var far: bool = "p29" not in a.saw and m.opinion("p29") == 0.0 and m.opinion("p10") < m.opinion("p11") and m.opinion("p11") < 0.0
	var b := m.tell({"what": "shout", "to": "p10"})
	check(a.saw.size() > 10 and heads > 10 and phones > 0, "a shove turns %d heads and brings up %d phones" % [heads, phones])
	check(a.filmed.is_empty() and b.filmed.size() > 0, "and the video starts a moment later: the shove is not on it")
	check(far, "who was too far away saw nothing, and it is worst for the one it happened to")
	check(m.tell({"what": "calm", "to": "p1", "saw": ["p28"]}).saw == ["p28"], "you can say yourself who saw it, and then nobody else did")


func _told() -> void:
	var heard := 0
	var alone := 0
	var weaker := true
	var hands := 0
	for s in range(1, 11):
		var m := line(s)
		m.add({"id": "far", "at": Vector2(200, 0)})
		m.tell({"what": "water", "to": "p0", "saw": []})
		run(m, 240, COOL)
		for i in range(1, 30):
			for k in m.memory("p%d" % i):
				heard += 1
				hands = maxi(hands, k.hands)
				weaker = weaker and k.how == "heard" and k.w < 0.35 * 0.61 and is_equal_approx(k.w, 0.35 * pow(Minds.HEARD, k.hands))
		alone += m.memory("far").size()
	check(heard >= 20 and hands >= 2 and weaker, "what one saw reaches %.1f others in four minutes, less strong each time it is told" % (heard / 10.0))
	check(alone == 0, "and nobody who stands alone")


func _word() -> void:
	var res := []
	for kept: bool in [true, false]:
		var m := line(6)
		var d: String = m.tell({"what": "promise", "to": "p5"}).deed
		run(m, 60, COOL)
		var was := m.opinion("p5")
		var out := m.turns_out(d, kept)
		res.append(m.opinion("p5") - was)
		check(out.saw.size() > 0 and "p5" not in out.saw and "p25" not in out.saw, "whoever heard the promise sees that you %s it" % ("kept" if kept else "broke"))
		check(m.turns_out(d, kept).refused, "a promise turns out once")
	check(res[0] > 0.2 and res[1] < -0.4, "keeping your word counts for you, breaking it counts more against you")


func _cares() -> void:
	var m := Minds.new(2)
	m.add({"id": "ana", "why": "family", "cares": ["leo"], "at": Vector2(2, 0)})
	m.add({"id": "leo", "why": "family", "cares": ["ana"], "child": true, "at": Vector2(3, 0)})
	m.add({"id": "bo", "at": Vector2(4, 0)})
	run(m, 20, COOL)
	var calm := m.view("ana")
	m.put("leo", {"at": Vector2(60, 0)})
	var w := run(m, 40, COOL)
	var gone := m.view("ana")
	check(gone.worry > 0.9 and gone.fear > calm.fear + 0.1 and w[0].want == "ask you" and w[0].about == "cares", "somebody whose child is gone is afraid and asks you about it")
	m.put("leo", {"at": Vector2(3, 0)})
	run(m, 60, COOL)
	check(m.view("ana").worry < 0.4 and m.view("ana").fear < gone.fear, "and calms down when the child is back")
	m.tell({"what": "water", "to": "leo"})
	check(m.opinion("ana") > m.opinion("bo") and m.opinion("bo") > 0.0, "water for the child counts more for the parent than for others who saw it")


## Everything somebody might write about looks or origin goes in, and nothing at all changes.
func _same() -> void:
	var out := []
	for t in 3:
		var m := Minds.new(9)
		for i in 30:
			var d := {"id": "p%d" % i, "why": WHY[i % 6], "at": Vector2(i * 1.1, 0.0), "place": i}
			if t:
				d.merge({"from": ["Tijuana", "Ohio"][(i + t) % 2], "looks": ["mother", "worker"][(i + t) % 2], "skin": i * t, "name": "N%d" % (i * t), "language": "es", "woman": t == 1, "papers": "none"})
			m.add(d)
		var all := []
		for k in 30:
			all.append_array(run(m, 10, HOT).duplicate(true))
			m.tell({"what": ["calm", "shout", "water"][k % 3], "to": "p%d" % k})
			all.append(m.view("p%d" % k))
			all.append(m.opinion("p%d" % ((k + 1) % 30)))
		out.append(str(all))
	check(out[0] == out[1] and out[0] == out[2], "where somebody comes from and how they look changes nothing at all")


func _children() -> void:
	var m := Minds.new(5)
	for i in 30:
		m.add({"id": "p%d" % i, "why": "work", "child": i % 2 == 1, "at": Vector2(i * 1.1, 0.0), "place": i, "hurry": 1.0, "bold": 1.0, "temper": 1.0})
	var never := true
	for i in 1200:
		for w in m.step(0.5, HOT):
			if int(w.id.substr(1)) % 2 == 1 and w.want in ["push in", "film", "walk off"] or w.want == "push in" and int(w.to.substr(1)) % 2 == 1:
				never = false
	check(never, "children never push, film or walk off by themselves, and nobody pushes past one")
	var was := str([m.view("p1"), m.view("p2"), m.opinion("p1"), m.opinion("p2")])
	var force := true
	for k: String in Minds.DEEDS:
		if Minds.DEEDS[k].get("force", false):
			force = force and m.tell({"what": k, "to": "p1"}).refused and m.tell({"what": k, "by": "p2", "to": "p1"}).refused and m.tell({"what": k, "to": "someone", "child": true}).refused
	check(force and was == str([m.view("p1"), m.view("p2"), m.opinion("p1"), m.opinion("p2")]), "no force ever lands on a child, from anybody")
	var a := line(5)
	var b := Minds.new(5)
	for i in 30:
		b.add({"id": "p%d" % i, "why": WHY[i % 6], "child": i == 8, "at": Vector2(i * 1.1, 0.0), "place": i})
	a.tell({"what": "aim", "to": "p8"})
	b.tell({"what": "aim", "to": "p8"})
	check(b.opinion("p9") < a.opinion("p9") - 0.1, "pointing a taser at a child is seen as worse than at an adult")


func _all_wants() -> void:
	var seen := {}
	var reasons := true
	for s in range(1, 7):
		var m := line(s)
		m.add({"id": "ortiz", "why": "duty", "at": Vector2(5, 2)})
		m.add({"id": "dog", "why": "passing", "at": Vector2(12, 6)})
		for i in 700:
			if i % 200 == 100:
				m.tell({"what": "shout", "to": "p%d" % (i / 100)})
			for w in m.step(0.5, HOT if s % 2 else COOL):
				seen[w.want] = seen.get(w.want, 0) + 1
				reasons = reasons and (w.want == "wait" or w.why != "") and (w.want not in ["push in", "help", "ask you"] or w.to != "" and w.to != w.id)
	check(seen.size() == Minds.WANTS.size() and reasons, "all of it happens, and each has a reason: %s" % str(seen.keys()))
	var o := Minds.new(1)
	o.add({"id": "ortiz", "why": "duty"})
	var early := run(o, 300, COOL)[0].want as String
	run(o, 900, HOT)
	if o.view("ortiz").want == "complain":
		o.tell({"what": "complain", "by": "ortiz"})
	check(early == "wait" and run(o, 5, HOT)[0].want == "walk off", "a partner gets tired, says so, and wants a break, late in a long shift")
	var m := line(2)
	run(m, 300, HOT)
	var here := count(m._wants, ["ask you"])
	check(here > 0 and count(run(m, 5, {"heat": 1.0}), ["ask you"]) == 0, "nobody asks you when you are not there")


## People do what they want to do and nobody else does anything: one thing leads to the next.
func _by_itself() -> void:
	var pushed := 0
	var filmed := 0
	var helped := 0
	var disliked := 0
	for s in range(1, 7):
		var m := line(s)
		var order := range(30).map(func(i: int) -> String: return "p%d" % i)
		for i in 1000:
			for w in m.step(0.5, {"heat": 1.0}).duplicate():
				if w.want in ["wait", "walk off"] or m.view(w.id).is_empty() or m._by[w.id].did.has(w.want) and m.now - m._by[w.id].did[w.want] < 30.0:
					continue
				if w.want == "push in":
					var a := order.find(w.id)
					var b := order.find(w.to)
					if b != a - 1:
						continue
					order[a] = w.to
					order[b] = w.id
					m.put(w.id, {"place": b, "at": Vector2(b * 1.1, 0)})
					m.put(w.to, {"place": a, "at": Vector2(a * 1.1, 0)})
					pushed += 1
					m.tell({"what": "push in", "by": w.id, "to": w.to})
					disliked += int(m.opinion(w.to, w.id) < 0.0)
				elif w.want == "help":
					helped += 1
					m.tell({"what": {"thirst": "water", "rest": "rest", "fear": "calm"}[w.about], "by": w.id, "to": w.to})
				else:
					filmed += int(w.want == "film")
					m.tell({"what": w.want, "by": w.id})
	check(pushed > 0 and filmed > 0 and helped > 0 and disliked > pushed * 0.8, "with nobody there, in eight minutes: %d push in, %d film, %d help each other" % [pushed / 6, filmed / 6, helped / 6])


func _steady() -> void:
	var out := []
	for dt: float in [0.5, 1.0 / 64.0, 0.125, 7.5]:
		var m := line(8)
		for i in 4:
			for k in int(75.0 / dt):
				m.step(dt, HOT)
			m.tell({"what": "calm", "to": "p%d" % i})
		out.append(str([m.now, m.view("p3"), m.mood(), m._wants]))
	check(out[0] == out[1] and out[0] == out[2] and out[0] == out[3], "the same at any frame rate")
	var m := line(8)
	var flips := 0
	var was := {}
	for i in 1200:
		for w in m.step(0.5, HOT):
			flips += int(was.get(w.id, "wait") != w.want)
			was[w.id] = w.want
	check(flips < 30 * 12, "nobody dithers: %.1f changes of mind each in ten minutes" % (flips / 30.0))


## Another day, another Minds, and the same family.
func _again() -> void:
	var m := line(11)
	m.tell({"what": "aim", "to": "p3"})
	m.tell({"what": "water", "to": "p4"})
	run(m, 30, COOL)
	var bag: Array = JSON.parse_string(JSON.stringify([m.pack("p3"), m.pack("p4")]))
	var n := Minds.new(12)
	n.tell({"what": "calm", "to": ""})
	n.add({"id": "new"})
	check(n.add(bag[0]) and n.add(bag[1]), "they come back")
	check(is_equal_approx(n.opinion("p3"), m.opinion("p3")) and is_equal_approx(n.opinion("p4"), m.opinion("p4")) and n.opinion("p3") < -0.3 and n.opinion("new") == 0.0, "and know what you did, through a saved file and into another shift")
	run(n, 60, COOL)
	check(n.memory("new").size() > 0 and n.opinion("new") < 0.0, "and tell others there")


func _gone() -> void:
	var m := Minds.new(1)
	check(m.step(1.0, HOT).is_empty() and m.mood().tense == 0.0 and m.view("x").is_empty() and m.pack("x").is_empty() and m.opinion("x") == 0.0, "a place with nobody in it")
	check(not m.add({}) and not m.add({"id": "you"}) and m.add({"id": 7}) and not m.add({"id": "7"}), "everybody has an id of their own, and you are not one of them")
	m = line(3)
	run(m, 300, HOT)
	var ok := true
	for i in 30:
		m.leave("p%d" % ((i * 7) % 30))
		m.leave("p%d" % ((i * 7) % 30))
		for w in m._wants + m.step(0.5, HOT):
			ok = ok and not m.view(w.id).is_empty() and (w.to in ["", "you"] or not m.view(w.to).is_empty())
	check(ok and m.step(0.5, HOT).is_empty(), "people can leave at any time, and nobody wants anything from someone who is gone")


func _wild() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var ok := true
	var names := Minds.DEEDS.keys()
	for s in 4:
		var m := line(s, 40)
		var deeds := []
		for i in 1000:
			var a := "p%d" % r.randi_range(0, 45)
			var d := m.tell({"what": names[r.randi() % names.size()], "by": ["you", "p%d" % r.randi_range(0, 45)][r.randi() % 2], "to": a})
			deeds.append(d.deed)
			if i % 9 == 0:
				m.turns_out(deeds[r.randi() % deeds.size()], r.randf() < 0.5)
			if i % 50 == 0:
				m.leave(a)
				m.add({"id": a, "child": r.randf() < 0.3, "at": Vector2(r.randf_range(0, 40), 0), "place": r.randi_range(-1, 40), "cares": ["p1"]})
			m.step(0.5, {"heat": r.randf(), "wet": r.randf(), "dark": r.randf(), "you": Vector2(r.randf_range(0, 40), 0)})
			for k in range(i % 5, 40, 5):
				var v := m.view("p%d" % k)
				for f: String in ["thirst", "tired", "fear", "hurry", "patience", "worry", "stir"]:
					if v and not (v[f] >= 0.0 and v[f] <= 1.0):
						ok = false
				ok = ok and absf(m.opinion("p%d" % k)) <= 1.0 and m.memory("p%d" % k).size() <= Minds.KEEPS
	check(ok, "whatever happens, every feeling stays between 0 and 1")


func _cost() -> void:
	for apart: float in [1.1, 0.1]:
		var m := Minds.new(3)
		for i in 80:
			m.add({"id": "p%d" % i, "why": WHY[i % 6], "at": Vector2(i * apart, i % 2), "place": i, "cares": ["p%d" % (i ^ 1)]})
		var took := []
		for t in 600:
			if t % 5 == 0:
				m.tell({"what": ["shove", "calm", "shout"][t % 3], "to": "p%d" % (t % 80)})
			var a := Time.get_ticks_usec()
			m.step(0.5, HOT)
			took.append(Time.get_ticks_usec() - a)
		took.sort()
		check(took[300] < 1000, "80 people %s: %.2f ms a step in the middle, %.2f for the slowest of twenty" % ["in a line" if apart > 1.0 else "in one crowd", took[300] / 1000.0, took[570] / 1000.0])
