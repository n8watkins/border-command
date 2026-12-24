extends "res://border_test.gd"
## Dealing with people yourself: each of them, laying hands on them, detaining them. The rules only; the hands are in kit.gd.
## godot --headless --path walk -s res://people_test.gd      Part of tools-src/border_test.sh.


func _init() -> void:
	_company()
	_children()
	_force()
	_own()
	_detain()
	_seat()
	done = true
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


## A border with nothing else going on, and you in Texas.
func calm(s: int) -> Border:
	var b := Border.new(s)
	b.trouble.on = false
	b.player_area = "tx"
	return b


## Someone who waits in line, and you a step away from them.
func waiting(b: Border, ok: Callable) -> Border.Group:
	for i in 7000:
		for g: Border.Group in b.areas.tx.line():
			if g.car and ok.call(g):  # as if they had walked up; the cars have their own part of this in cars_test.gd
				b.areas.tx.cars.erase(g.car)
				g.car = null
				g.seated = false
				g.seat = {}
				g.lane = -1
				g.pos = Vector2(8, 2)
			elif g.state == "line" and g.path.is_empty() and ok.call(g):
				b.player = g.pos + Vector2(-1.4, 0.2)
				return g
		b.tick(0.1)
	check(false, "someone like that comes")
	return null


func one(look: String) -> Callable:
	return func(g: Border.Group) -> bool: return g.looks == [look]


func hits(b: Border, tag: RefCounted, i: int, how: String) -> bool:
	for n in 12:
		b.force.taser = 0.0
		if b.force.use(b, "tx", tag, i, how):
			return false
		if b.force.shot.hit:
			return true
	return false


func _company() -> void:
	check([4.0, 8.0, 11.9, 12.0, 17.9, 18.0, 23.0, 2.0].map(Chat.hello) == ["you_morning", "you_morning", "you_morning", "you_afternoon", "you_afternoon", "you_evening", "you_evening", "you_evening"], "you greet people the way the hour asks for")
	var n := 0
	var with := 0
	for s in range(1, 9):
		var b := calm(s)
		run(b, 200)
		for k: String in Border.AREAS:
			for g: Border.Group in b.areas[k].groups:
				if g.kind == "family" and g.wet == null:
					n += 1
					with += int(g.looks.size() == 3)
					var st := b.stories.of(b, g)
					check(st == b.stories.of(b, g) and st.souls.size() == g.looks.size(), "everyone in a family is somebody") if n < 3 else null
	check(with > n * 0.12 and with < n * 0.5, "%d of %d families have their father with them" % [with, n])


func _children() -> void:
	var b := calm(3)
	var g := waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 2 and q.wet == null)
	for how: String in Force.HOW:
		check(b.force.why_not(b, "tx", g, 1, how) == "Never on a child" and b.force.use(b, "tx", g, 1, how) == "Never on a child", "never on a child: %s" % how)
		check(b.force.why_not(b, "tx", g, 0, how) in ["The child first", "Too far away"], "nor on the mother while the child is at her hand: %s" % how)
	g.talking = true
	b.stories.aside(b, g, 1, Border.beside(g, 1))
	run(b, 5)
	check(b.stories.apart(g, 1), "the child steps aside")
	b.player = g.pos + Vector2(-1.4, 0)
	check(b.force.why_not(b, "tx", g, 0, "cuffs") == "", "then she can be detained")
	var kid: Vector2 = g.story.away[1].at
	b.force.use(b, "tx", g, 0, "cuffs")
	run(b, Force.DONE + 0.3)
	var h := b.trouble.jail.find(g)
	check(h != null and h.kid != null and h.kid.pos.distance_to(kid) < 0.3 and h.carer != null, "the child stays where it stands, and a care worker comes")
	check(h.led and h.stage == "wait", "nobody leaves before the care worker is there")
	for o: Border.Group in b.areas.tx.groups:
		if o != g and o.looks[0] == "child":
			check(b.force.why_not(b, "tx", o, 0, "grab") == "Never on a child", "nor on a child alone")
	b.player = g.pos + Vector2(6, 0)  # with someone else, but a child close by
	var other := waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 1 and q.looks[0] != "elder")
	var fam := waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 2 and q.wet == null)
	fam.pos = other.pos + Vector2(0.4, 0.4)
	b.player = other.pos + Vector2(-1.4, 0)
	check(b.force.why_not(b, "tx", other, 0, "taser") == "Child too close" and b.force.why_not(b, "tx", other, 0, "spray") == "Child too close", "no taser and no spray with a child right there")
	fam.pos = other.pos + Vector2(20, 0)
	b.areas.tx.groups.assign([other])
	check(b.force.why_not(b, "tx", other, 0, "spray") == "", "with nobody else around, spray can be used")
	var run_ := Trouble.Scene.new()
	run_.area = "tx"
	run_.kind = "child"
	run_.kid = other.pos + Vector2(0.4, 0.4)
	b.trouble.scenes["tx"] = run_
	check(b.force.why_not(b, "tx", other, 0, "taser") == "Child too close" and b.force.why_not(b, "tx", other, 0, "spray") == "Child too close", "nor with a child right there who ran off alone")


func _force() -> void:
	var b := calm(4)
	var g := waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 1 and q.looks[0] != "elder")
	b._step(0.1)
	b.player = g.pos + Vector2(-1.4, 0)
	var was := [b.public, b.washington, b.stakes.towns.tx.media]
	check(hits(b, g, 0, "taser"), "you can use the taser on someone who only waits")
	check(g.stun > 5.0 and g.acts[0].act == "shocked", "and they are down for a while")
	check(b.public < was[0] - 7.0 and b.washington < was[1] - 2.0 and b.stakes.towns.tx.media > was[2], "trust falls hard: public %.0f to %.0f, Washington %.0f to %.0f" % [was[0], b.public, was[1], b.washington])
	check(b.trouble.tape[-1].over == 3 and b.trouble.day.tx.force > 0 and b.trouble.day.tx.much > 0, "it is on the record: " + b.trouble.tape[-1].text)
	check(b.areas.tx.press != null and b.areas.tx.story == "force", "the news comes to ask")
	check(b.stakes._later.any(func(q: Dictionary) -> bool: return "why you used a taser" in q.get("text", "")), "and Washington will want to know")
	check(b.force.why_not(b, "tx", g, 0, "taser").begins_with("Loading"), "the taser loads for %d seconds" % Force.RELOAD)
	run(b, 14)
	check(g.stun <= 0, "they get up again")
	# the line backs off, and comes back
	b = calm(6)
	for i in 1200:
		if b.areas.tx.line().filter(func(q: Border.Group) -> bool: return q.state == "line").size() >= 5:
			break
		b.areas.tx.open = false
		b.tick(0.1)
	g = waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 1)
	var near: Array = b.areas.tx.line().filter(func(q: Border.Group) -> bool: return q != g and q.state == "line" and q.pos.distance_to(g.pos) < 10.0)
	var at := near.map(func(q: Border.Group) -> Vector2: return q.pos)
	b.force._scare(b, b.areas.tx, g.pos, g, "taser")
	run(b, 4)
	var moved := 0
	for i in near.size():
		moved += int(near[i].pos.distance_to(at[i]) > 0.4)
	check(near.size() > 1 and moved >= near.size() - 1, "the people around back away (%d of %d)" % [moved, near.size()])
	run(b, 40)
	check(near.any(func(q: Border.Group) -> bool: return q.state == "line" and q.flinched <= 0), "and most of them come back to their place")
	# an old man
	b = calm(5)
	g = waiting(b, one("elder"))
	b.player = g.pos + Vector2(-1.4, 0)
	check(hits(b, g, 0, "taser") and g.hurt, "an older man is badly hurt")
	run(b, 30)
	check(g.verdict == "hospital", "and goes to the hospital")
	# someone who runs and does not listen is another matter
	b = calm(7)
	g = waiting(b, one("youth"))
	g.state = "runner"
	g.path = [Vector2(-60, 30)] as Array[Vector2]
	g.shouted = 2
	check(b.force.right(b, g) == 2, "a runner who does not listen may be sprayed")
	b.player = g.pos + Vector2(-1.4, 0)
	var p := b.public
	check(hits(b, g, 0, "taser") and g.state == "caught" and p - b.public < 3.0, "the taser stops them, and costs less (%.1f)" % (p - b.public))


func _own() -> void:
	var b := calm(8)
	var a: Border.Agent = b.areas.tx.agents[1]
	b.player = a.pos + Vector2(-1.4, 0)
	check(hits(b, a, 0, "taser") and a.floored > 0, "your own agents too")
	b.order("tx", a, "gate")
	check(a.order == "off", "they take no orders after that")
	b.order("tx", null, "help")
	check(a.order == "off" and b.areas.tx.agents[0].order == "help", "not even with everyone")
	run(b, Force.SULK + 1.0)
	check(a.order != "off", "until they have cooled down")
	b = calm(9)
	a = b.areas.tx.agents[2]
	b.player = a.pos + Vector2(-0.8, 0)
	check(b.force.use(b, "tx", a, 0, "cuffs") == "", "and handcuffs")
	for i in 60:
		b.player = a.pos + Vector2(-0.8, 0)
		b.tick(0.1)
	check(a.busy == "cuffed" and a.floored > 0, "which come off again soon")
	run(b, 20)
	check(a.floored <= 0 and a.order == "off", "with an agent who will not forget it")
	# the news
	b = calm(10)
	b.areas.tx.press_wait = 0.0
	b._call_press(b.areas.tx, "turned")
	run(b, 60)
	var g: Border.Group = b.areas.tx.press
	b.player = g.pos + Vector2(1.4, 0)
	p_media = b.stakes.towns.tx.media
	check(hits(b, g, 0, "spray") and b.areas.tx.story == "force", "a reporter, and now that is the story")
	run(b, 9)
	b.player = Border.beside(g, 0) + Vector2(1.2, 0)
	b.force.use(b, "tx", g, 0, "cuffs")
	run(b, Force.DONE + 0.3)
	check(b.trouble.jail.of_area("tx").size() == 1 and g.looks == ["camera"] and b.stakes.towns.tx.media > p_media + 15.0, "detain them, and the others leave with the pictures")


var p_media := 0.0


func _detain() -> void:
	var b := calm(11)
	var g := waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 1 and q.honest)
	check(b.force.use(b, "tx", g, 0, "cuffs") == "", "you tell someone to turn around")
	run(b, 2)
	b.player = g.pos + Vector2(-9, 0)
	run(b, 0.3)
	check(b.force.cuffing.is_empty() and g.state in ["line", "check"] and not g.talking, "walk off before they are on, and nothing has happened")
	b.player = g.pos + Vector2(-0.8, 0)
	b.force.use(b, "tx", g, 0, "cuffs")
	run(b, Force.DONE + 0.2)
	var h := b.trouble.jail.find(g)
	check(g.state == "custody" and h.led and h.by == null and h.yours, "with the handcuffs on they are yours to take there")
	run(b, 8)
	var at := g.pos
	check(h.by == null, "no agent takes them out of your hands")
	for i in 900:
		if g.pos.distance_to(b.player) > 1.0:
			b.player += (g.pos - b.player).normalized() * 0.14
		b.tick(0.1)
		if h.stage == "in":
			break
	check(h.stage == "in" and at.distance_to(g.pos) > 8.0, "and they walk ahead of you into a cell")
	var was := b.public
	run(b, Jail.REVIEW + 1.0)
	check(h.told and not h.good and b.public < was - 2.0, "holding someone for nothing costs what it always did (%.1f)" % (was - b.public))
	# leave them standing, and someone comes
	b = calm(12)
	g = waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 1)
	b.player = g.pos + Vector2(-0.8, 0)
	b.force.use(b, "tx", g, 0, "cuffs")
	run(b, Force.DONE + 0.2)
	b.player = Vector2(-60, -60)
	h = b.trouble.jail.find(g)
	for i in 1500:
		b.tick(0.1)
		if h.stage == "in":
			break
	check(h.stage == "in" and not h.led, "leave them standing, and an agent takes them there")
	# one of two parents
	b = calm(13)
	g = waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 3 and q.wet == null)
	var name_: String = b.stories.of(b, g).souls[0].name
	g.talking = true
	b.stories.aside(b, g, 1, Border.beside(g, 1))
	run(b, 5)
	b.player = Border.beside(g, 2) + Vector2(-0.8, 0)
	check(b.force.use(b, "tx", g, 2, "cuffs") == "", "the father alone")
	run(b, Force.DONE + 0.2)
	check(g.looks == ["mother", "child"] and g.state == "tent" and b.stories.of(b, g).souls[0].name == name_, "the mother keeps the child and waits in the tent")
	var held := b.trouble.jail.of_area("tx").filter(func(q: Jail.Held) -> bool: return q.yours)
	check(held.size() == 1 and held[0].g.looks == ["worker"] and held[0].kid == null, "and only he is in handcuffs")
	b.trouble.jail.let_go(b, held[0])
	run(b, 60)
	check(held[0].g.state == "tent" and held[0].g.pos.distance_to(g.pos) < 2.5, "let him go, and he joins them there (%s, %s from %s)" % [held[0].g.state, held[0].g.pos, g.pos])


## Someone who sits in a vehicle, told through the small hook in border.gd.
func _seat() -> void:
	var b := calm(14)
	var g := waiting(b, func(q: Border.Group) -> bool: return q.looks.size() == 1 and q.looks[0] != "elder")
	var left := [false]
	g.talking = true
	g.seat = {"at": g.pos, "moving": true, "door": g.pos + Vector2(0, 1.2), "leave": func() -> void: left[0] = true}
	b.player = g.pos + Vector2(0, 1.9)
	check(b.force.why_not(b, "tx", g, 0, "taser") == "The car is moving" and b.force.why_not(b, "tx", g, 0, "cuffs") == "The car is moving", "not while the car moves")
	g.seat.moving = false
	check(b.force.why_not(b, "tx", g, 0, "taser") == "", "at the window of a car that stands, all of it works")
	check(b.force.use(b, "tx", g, 0, "cuffs") == "" and b.force.cuffing.stage == "out", "handcuffs: first they are told to step out")
	run(b, 0.6)
	check(left[0] and g.seat.open > 0.3, "the door opens")
	run(b, 3)
	check(g.seat.is_empty() and b.force.cuffing.stage == "turn", "they get out, and then they turn around")
	run(b, Force.DONE)
	check(g.state == "custody", "and the handcuffs go on beside the car")
