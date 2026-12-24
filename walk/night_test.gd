extends SceneTree
## The night game: a hundred nights from start to end, what each order brings, and one night played with real keys in the scene.
## sh tools-src/border_test.sh part night night_test.gd           everything, about a minute and a half
## sh tools-src/border_test.sh part night night_test.gd rules     one third of it: rules, nights or keys; all three can run at once

const DT := 0.1

var bad := 0
var only := ""
var parts := 0  # a part that stops at an error is not a part that passed


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	only = a[0] if a else ""
	if only in ["", "rules"]:
		_written()
		_dealt()
		_orders()
		_picture()
		_drone()
		_dog()
	if only in ["", "nights"]:
		_hundred()
	if only in ["", "keys"]:
		_keys.call_deferred()
	else:
		_end()


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1


## A night with one party only, right in front of the drone.
func one(kind: String, deal := {}, first := 1) -> Night:
	for s in range(first, first + 400):
		var n := Night.new({"seed": s, "fog": 0.0, "wind": 0.0}.merged(deal, true))
		for g in n.parties:
			if g.kind == kind:
				n.parties.assign([g])
				g.from = 0.0
				g.pos = Vector2(600, 300)
				g.way = Vector2(600, 10)
				n.brush.clear()
				n.pos = g.pos
				n.step(DT)
				return n
	return null


func until(n: Night, ok: Callable, sec := 200.0) -> bool:
	for i in int(sec / DT):
		if ok.call():
			return true
		n.step(DT)
	return ok.call()


func _written() -> void:
	var never := RegEx.create_from_string("(?i)\\b(skin|dark-|black|white|brown|accent|foreign|foreigner|nationality|religion|scarf|hijab|muslim|mexican|haitian|spanish|arab|clothes|dressed|illegal|alien)\\b")
	check(never.search(JSON.stringify([Night.CLUES, Night.OUT, Night.PHONE, Night.ROWS])) == null, "no word about where somebody comes from or how they look")
	var dogs := ""
	for k: String in Night.OUT:
		dogs += Night.OUT[k].dog[2]
	check(RegEx.create_from_string("(?i)\\b(bite|bites|bit|bitten|attack|attacks|growl|growls|teeth|grab|grabs)\\b").search(dogs) == null, "Biscuit never attacks")
	var ok := true
	for s: Dictionary in Night.situations():
		ok = ok and s.has_all(["id", "where", "when", "who", "see", "truth", "answers", "later"])
		ok = ok and s.answers.filter(func(a: Dictionary) -> bool: return a.fair).size() >= 2
		ok = ok and s.answers.any(func(a: Dictionary) -> bool: return a.id == "nobody" and a.why != "")
	check(ok, "every kind has two answers that can be defended, and a reason for doing nothing")
	parts += 1


## Nothing gives anybody away at first, everything together does, and the place says nothing.
func _dealt() -> void:
	var one_kind := true
	var early := 0
	var all := 0
	var many := 0
	var side := {}
	var needy := true
	for s in range(1, 701):
		var n := Night.new({"seed": s})
		needy = needy and n.parties.any(func(g: Night.Party) -> bool: return g.worse > 0.0)
		for g in n.parties:
			all += 1
			many = maxi(many, n.parties.size())
			one_kind = one_kind and Night.fits(g.clues) == [g.kind]
			early += 1 if Night.fits(g.clues.slice(0, 2)).size() < 2 else 0
			var q: Array = side.get_or_add(g.kind, [0, Vector2.ZERO])
			q[0] += 1
			q[1] += g.pos / Night.SIZE
	check(one_kind, "%d parties: everything there is to see fits one kind only" % all)
	check(early == 0, "from high up nobody is certain (%d)" % early)
	check(needy, "somebody needs help every night")
	var off := 0.0
	for k: String in side:
		off = maxf(off, (side[k][1] / side[k][0] - Vector2(0.5, 0.5)).abs()[(side[k][1] / side[k][0] - Vector2(0.5, 0.5)).abs().max_axis_index()])
	check(side.size() == Night.KINDS.size() and off < 0.06, "all kinds turn up, everywhere alike (off by %.3f)" % off)
	var a := Night.new({"seed": 7})
	var b := Night.new({"seed": 7})
	for i in 900:
		a.step(DT, Vector2.UP)
		b.step(DT, Vector2.UP)
	check(a.parties.map(func(g: Night.Party) -> Vector2: return g.pos) == b.parties.map(func(g: Night.Party) -> Vector2: return g.pos), "the same seed is the same night")
	parts += 1


## Every kind with every order.
func _orders() -> void:
	for k in Night.KINDS:
		var got := []
		var ok := true
		for who in Night.SEND:
			var n := one(k)
			var g: Night.Party = n.parties[0]
			g.worse = minf(g.worse, 0.0025)
			ok = ok and n.send(who, g)
			if who == "nobody":
				n.t = Night.LONG - 1
			var there := until(n, func() -> bool:
				n.pos = g.pos  # keeps looking, and sends them again when somebody ran off
				if g.state == "out" and g.sent == "":
					n.send(who, g)
				return g.state == "done")
			if not there:
				check(false, "%s, %s: somebody gets there" % [k, who])
				return
			ok = ok and g.end == Night.OUT[k][who]
			got.append(g.end[1])
			if k == "family" and who == "dog":
				until(n, func() -> bool: return n.over)
				var r := n.result()
				ok = ok and r.fear > 0.3 and r.deeds.any(func(d: Dictionary) -> bool: return d.what == "sent_the_dog" and "ortiz" in d.seen_by)
		check(ok, "%s: help %s, dog %s, agent %s, nobody %s" % [k, got[0], got[1], got[2], got[3]])
	var n := one("family")
	n.parties[0].need = 0.8
	n.parties[0].worse = 0.0001
	n.send("dog", n.parties[0])
	until(n, func() -> bool: return n.parties[0].state == "done")
	check(n.parties[0].end[1] == "kind", "the dog is right when there is no time left")
	n = one("hiker")
	n.parties[0].need = 0.999
	n.parties[0].worse = 0.01
	until(n, func() -> bool: return n.parties[0].need >= 1.0)
	n.send("help", n.parties[0])
	until(n, func() -> bool: return n.over)
	check(n.parties[0].end[1] == "late" and n.result().in_time == 0, "too late is remembered")
	n = one("family")
	n.send("nobody", n.parties[0])
	n.send("help", n.parties[0])
	until(n, func() -> bool: return n.over)
	check(n.parties[0].by == "help", "you can change your mind")
	n = one("family")
	n.send("nobody", n.parties[0])
	n.parties[0].worse = 0.02
	until(n, func() -> bool: return n.over)
	check(n.parties[0].end[1] == "missed", "nobody goes, and it goes on without you")
	parts += 1


func _picture() -> void:
	var n := one("hiker")
	var g: Night.Party = n.parties[0]
	n.alt = Night.HIGH
	for i in 80:
		n.step(DT)
	var high := g.shown.size()
	n.alt = Night.LOW
	for i in 100:
		n.pos = g.pos
		n.step(DT)
	check(high <= 2 and g.shown.size() == 5, "high up you see little (%d), low down everything (%d)" % [high, g.shown.size()])
	check(g.reacted and g.moves == "still", "who needs help hears the drone, waves and stays")
	n = one("hiker", {"fog": 1.0})
	g = n.parties[0]
	n.banks.assign([Vector3(g.pos.x, g.pos.y, 200)])
	n.alt = Night.HIGH
	var none := n.sight(g) < Night.SEEN
	n.alt = Night.LOW
	check(none and n.sight(g) >= Night.FAR, "fog hides them from high up, not from low down")
	var hid := [0, 0]
	for s in range(1, 200):
		for i in 2:
			for q in Night.new({"seed": s, "fear": float(i)}).parties:
				hid[i] += 1 if q.kind == "family" and q.clues[4] == "flat" else 0
	check(hid[0] == 0 and hid[1] > 50, "word of the dog gets around: families hide from the drone")
	var slow := one("cow", {"rest": 0.0})
	var awake := one("cow", {"rest": 1.0})
	for q: Night in [slow, awake]:
		for i in 60:
			q.pos = q.parties[0].pos
			q.step(DT)
	check(slow.parties[0].far < awake.parties[0].far, "a tired Eddie takes longer")
	parts += 1


func _drone() -> void:
	var took := []
	for w in [0.0, 1.0]:
		var n := Night.new({"seed": 3, "wind": w})
		until(n, func() -> bool: return n.lost > 0)
		took.append(n.t)
	check(took[1] < took[0] * 0.8, "wind empties the battery: %d s, %d s in calm air" % [took[1], took[0]])
	var n := Night.new({"seed": 3, "wind": 0.0})
	until(n, func() -> bool: return n.charge < 0.5)
	check(n.swap() and n.charge == 1.0 and n.packs == Night.PACKS - 2, "a fresh battery at the truck")
	n.pos = Vector2(10, 10)
	n.down = 0.0
	n.charge = 0.4
	check(not n.swap(), "and only there")
	until(n, func() -> bool: return n.lost == 1)
	check(not n.flying() and n.deeds[-1].what == "lost_drone", "an empty one comes down where it is")
	n.packs = 0
	until(n, func() -> bool: return n.lost == 2)
	check(until(n, func() -> bool: return n.over, 500.0) and not n.flying(), "without a drone the night still goes on to the morning")
	parts += 1


func _dog() -> void:
	# somebody walks off after you looked away: the dog follows the trail, others only look around
	var found := {"dog": 0, "agent": 0}
	for who: String in found:
		for s in 20:
			var n := one("family", {}, s * 9 + 1)
			var g: Night.Party = n.parties[0]
			g.moves = "straight"
			g.way = Vector2(600, 20)
			n.alt = Night.HIGH
			n.pos = g.pos
			for i in 5:
				n.step(DT)
			n.pos = Vector2(100, 500)
			for i in 300:
				n.step(DT)
			n.send(who, g)
			until(n, func() -> bool: return g.state == "done" or g.sent == "", 120.0)
			found[who] += 1 if g.by == who else 0
	check(found.dog == 20 and found.agent < 10, "Biscuit follows a trail (%d of 20), Bell cannot (%d)" % [found.dog, found.agent])
	var n := one("family", {"wind": 1.0})
	check(n.scent() < Night.SCENT * 0.4, "wind takes the trail away")
	n.pos = Vector2(100, 100)
	n.parties[0].number = 0
	n.search("dog", Vector2(610, 310))
	until(n, func() -> bool: return n.parties[0].state == "done")
	check(n.parties[0].by == "dog", "sent to a place, he finds who is there without the drone")
	n = one("smuggler")
	n.send("dog", n.parties[0])
	until(n, func() -> bool: return n.units.dog.state == "with")
	var at: Vector2 = n.units.dog.pos
	for i in 50:
		n.step(DT)
	check(n.units.dog.pos == at and at.distance_to(n.parties[0].pos) > 2.0, "he sits down next to them and waits")
	parts += 1


# ---------------------------------------------------------------- a hundred nights
## Flies like a person would: to whatever is undecided, down for a closer look, home for a battery.
class Player:
	var n: Night
	var how := ""
	var dice := RandomNumberGenerator.new()
	var on: Night.Party
	var since := 0.0
	var been := {}

	func _init(n_: Night, how_: String) -> void:
		n = n_
		how = how_
		dice.seed = n.seed_

	func to(p: Vector2) -> Vector2:
		return ((p - n.pos) / 14.0).limit_length()

	func act(dt: float) -> void:
		if how == "asleep" or not n.flying():
			n.step(dt)
			return
		if n.charge < 0.12 + n.pos.distance_to(Night.TRUCK) / Night.FLY / Night.FULL * 1.7 and n.packs > 0:
			n.step(dt, to(Night.TRUCK), 1.0)
			n.swap()
			return
		since += dt
		if on == null or on.state != "out" or on.sent != "" or since > 32.0:
			on = null
			since = 0.0
			var near := INF
			for g in n.parties:
				if g.number > 0 and g.state == "out" and g.sent == "" and g.seen.distance_to(n.pos) < near and g.id not in been:
					on = g
					near = g.seen.distance_to(n.pos)
		if on:
			var see := n.sight(on) > 0.0
			n.step(dt, to(on.seen), -1.0 if n.pos.distance_to(on.seen) < 40 and (see or n.alt > 60) else 0.0)
			var fit := Night.fits(on.shown)
			var sure := fit.size() == 1 or on.shown.size() == 5
			if how == "hasty" and on.shown.size() > 0:
				n.judge(on, fit[dice.randi() % fit.size()])
				n.send(Night.SEND[dice.randi() % 4], on)
			elif how == "careful" and (sure or since > 30.0):
				n.judge(on, fit[0])
				var who: String = {"family": "help", "hiker": "help", "smuggler": "agent"}.get(on.guess, "nobody")
				if who == "help" and n.why_not("help", on) or who == "help" and n.units.help.state != "ready":
					who = "agent"
				elif who == "agent" and n.units.agent.state != "ready":
					who = "dog"
				if not n.send(who, on):
					since = 20.0
			elif not see and n.pos.distance_to(on.seen) < 5 and since > 8.0:
				been[on.id] = true
				on = null
			return
		var goal := Vector2.ZERO
		for c in n.calls:
			var g: Night.Party = n.parties[c.id - 1]
			if g.number == 0 and c.when not in been:
				goal = c.pos
				if n.pos.distance_to(goal) < 12.0 and n.alt < 90:
					been[c.when] = true
				break
		if goal == Vector2.ZERO:  # nothing to do: once around
			goal = Night.SIZE / 2 + Vector2.from_angle(n.t * 0.07) * Vector2(300, 170)
		n.step(dt, to(goal), 1.0 if n.pos.distance_to(goal) > 60 else -0.5)


func _hundred() -> void:
	var sum := {}
	var began := Time.get_ticks_msec()
	var ended := true
	var all_there := true
	var money := false
	for how in ["careful", "hasty", "asleep"]:
		var q := {"needed": 0, "in_time": 0, "right": 0, "guessed": 0, "seen": 0, "all": 0, "lost": 0, "fair": 0, "felt": {}, "time": 0.0}
		for s in range(1, 101):
			var n := Night.new({"seed": s})
			var p := Player.new(n, how)
			for i in 5000:
				if n.over:
					break
				p.act(DT)
			ended = ended and n.over
			var r := n.result()
			all_there = all_there and r.people.size() == n.parties.size() and n.parties.all(func(g: Night.Party) -> bool: return g.state == "done")
			money = money or RegEx.create_from_string("(?i)money|\"pay|dollar|\\$").search(JSON.stringify(r)) != null
			q.time += n.t / 100.0
			for k in ["needed", "in_time", "lost"]:
				q[k] += r[k]
			for g: Dictionary in r.people:
				q.all += 1
				q.seen += 1 if g.number > 0 else 0
				q.guessed += 1 if g.thought else 0
				q.right += 1 if g.thought == g.was else 0
				q.fair += 1 if g.fair else 0
				q.felt[g.felt] = q.felt.get(g.felt, 0) + 1
		sum[how] = q
		print("     %s: %s" % [how, JSON.stringify(q)])
	check(ended, "three hundred nights all come to an end (%d ms each)" % ((Time.get_ticks_msec() - began) / 300))
	check(all_there, "and everybody who was out there is accounted for")
	check(not money, "nobody is paid for anything")
	var c: Dictionary = sum.careful
	var h: Dictionary = sum.hasty
	var a: Dictionary = sum.asleep
	check(c.right > c.guessed * 0.9, "looking closely tells you what it is (%d of %d)" % [c.right, c.guessed])
	check(h.right < h.guessed * 0.6, "a quick look does not (%d of %d)" % [h.right, h.guessed])
	check(c.in_time > c.needed * 0.65 and c.in_time < c.needed * 0.98, "a careful night reaches most in time, not all (%d of %d)" % [c.in_time, c.needed])
	check(h.in_time < c.in_time * 0.75 and a.in_time == 0, "a hasty one fewer (%d), a night asleep nobody" % h.in_time)
	check(c.felt.get("fear", 0) < h.felt.get("fear", 0) / 3, "and scares fewer people with the dog (%d, %d)" % [c.felt.get("fear", 0), h.felt.get("fear", 0)])
	parts += 1


# ---------------------------------------------------------------- the scene, with keys
var held := {}


func key(k: Key, on: bool) -> void:
	if held.get(k, false) == on:
		return
	held[k] = on
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = on
	Input.parse_input_event(e)


func tap(k: Key) -> void:
	key(k, true)
	await process_frame
	key(k, false)
	await process_frame


func toward(d: Vector2, wide: float) -> void:
	key(KEY_D, d.x > wide)
	key(KEY_A, d.x < -wide)
	key(KEY_S, d.y > wide)
	key(KEY_W, d.y < -wide)


## One night from the briefing to the report, only with keys and only knowing what is on the screen.
func _keys() -> void:
	var scene: NightScene = load("res://night.tscn").instantiate()
	scene.deal = {"seed": 21, "fog": 0.3, "wind": 0.2}
	root.add_child(scene)
	var got := []
	scene.finished.connect(func(r: Dictionary) -> void: got.append(r))
	await process_frame
	check(scene.state == "brief" and scene.night.t == 0.0, "the night waits for you at the briefing")
	await tap(KEY_ENTER)
	check(scene.state == "fly", "Enter begins it")
	await tap(KEY_ESCAPE)
	var stopped := scene.night.t
	for i in 5:
		await process_frame
	check(scene.state == "pause" and scene.night.t == stopped, "Esc stops the clock")
	await tap(KEY_ESCAPE)
	await tap(KEY_E)
	check(scene.state == "who" and scene.target == null, "E with nobody there asks who should search")
	await tap(KEY_2)
	check(scene.state == "fly" and scene.night.units.dog.state != "ready", "2 sends Ortiz and Biscuit")
	var was := scene.night.pos
	key(KEY_D, true)
	for i in 30:
		await process_frame
	key(KEY_D, false)
	check(scene.night.pos.x > was.x, "D flies to the right")
	scene.speed = 14.0
	var n := scene.night
	var homes := 0
	var decided := 0
	var began := Time.get_ticks_msec()
	while scene.state != "over" and Time.get_ticks_msec() - began < 120000:
		await process_frame
		if not n.flying():
			toward(Vector2.ZERO, 1)
			continue
		if scene._home:
			continue
		if n.charge < 0.4 and n.packs > 0:
			toward(Vector2.ZERO, 1)
			await tap(KEY_B)
			homes += 1
			continue
		var on := n.focus()
		if on and on.sent == "":
			toward(Vector2.ZERO, 1)
			key(KEY_F, n.alt > 45.0)
			scene.speed = 5.0
			if on.shown.size() >= 4 or on.far > 14.0:
				key(KEY_F, false)
				await tap(KEY_E)
				if scene.state == "what" and scene.target:
					var g := scene.target
					var i := Night.KINDS.find(Night.fits(g.shown)[0])
					await tap((KEY_1 + i) as Key)
					if scene.state == "who":
						await tap(KEY_1 if i < 2 else KEY_3 if i == 2 else KEY_4)
						decided += 1 if g.sent else 0
				if scene.state != "fly" and scene.state != "over":
					await tap(KEY_E)
			continue
		scene.speed = 14.0
		key(KEY_F, false)
		key(KEY_R, n.alt < 75.0)
		var goal := Vector2.ZERO
		for g in n.parties:
			if g.number > 0 and g.state == "out" and g.sent == "":
				goal = g.seen
		if goal == Vector2.ZERO:
			for c in n.calls:
				if n.parties[c.id - 1].number == 0:
					goal = c.pos + Vector2.from_angle(n.t) * 25.0
		if goal == Vector2.ZERO:
			goal = Night.SIZE / 2 + Vector2.from_angle(n.t * 0.07) * Vector2(300, 170)
		toward(goal - n.pos, 6.0)
	for k: Key in held:
		key(k, false)
	check(scene.state == "over", "with keys alone the night gets to its end, at %s" % n.clock())
	check(decided >= 3 and homes >= 1, "%d decided and %d times back for a battery on the way" % [decided, homes])
	var turns := 0
	while got.is_empty() and turns < 5:
		await tap(KEY_ENTER)
		turns += 1
	check(got.size() == 1 and got[0].people.size() == n.parties.size(), "Enter goes through the report and gives it back")
	scene.queue_free()
	await process_frame
	parts += 1
	_end()


func _end() -> void:
	var all: int = {"": 8, "rules": 6, "nights": 1, "keys": 1}.get(only, -1)
	check(parts == all, "every part of this test got to its end (%d of %d)" % [parts, all])
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)
