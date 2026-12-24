extends SceneTree
## What money buys, without drawing it. godot --headless --path walk -s res://works_test.gd
## The other rules are in border_test.gd.

const DAY_ := 3.0 * Border.HOUR  # ten in the morning
const NIGHT := 15.0 * Border.HOUR  # ten in the evening

var bad := 0


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1


func run(b: Border, sec: float) -> void:
	for i in int(sec * 10):
		b.tick(0.1)


## Texas at this time, in clear air, with money and with the agents kept far from everything.
func fresh(at := DAY_, seed_ := 5) -> Border:
	var b := Border.new(seed_)
	b.clock = at
	b.weather.fixed.tx = {}
	b.weather.step(at)
	b.stakes.money = 900.0
	b.works.fund = 900.0
	for g in b.areas.tx.agents:
		g.order = "spot"
		g.spot = Vector2(-22, -8)
		g.pos = g.spot
	return b


## Builds something on the spot, ready at once, up to this level.
func built(b: Border, item: String, spot: int, level := 1) -> Works.Thing:
	b.works.buy(b, "tx", item, spot)
	var q: Works.Thing = b.works.things.tx[-1]
	q.left = 0.0
	q.level = level
	return q


## Containers and the bluff hide people, and the bluff in the rules is the one in the world.
func _sight() -> bool:
	var fl := Border.new(3)
	fl.works.fund = 900.0
	fl.clock = DAY_
	fl.works.buy(fl, "fl", "tower", 2)
	fl.works.buy(fl, "fl", "tower", 3)
	var land: Works.Thing = fl.works.things.fl[0]
	var quay: Works.Thing = fl.works.things.fl[1]
	for q: Works.Thing in [land, quay]:
		q.left = 0.0
		q.level = 2
	var on_quay := Vector2(20, 60)
	var on_land := Vector2(-6, 60)
	check(land.at.distance_to(on_quay) < 38.0 and not fl.works.covers("fl", land, on_quay, false), "a camera on the land side does not see through the containers")
	check(fl.works.covers("fl", quay, on_quay, false), "the one on the quay sees that place")
	check(quay.at.distance_to(on_land) < 38.0 and not fl.works.covers("fl", quay, on_land, false), "but not the land side")
	check(fl.works.covers("fl", quay, Vector2(20, 33), false) and fl.works.covers("fl", land, Vector2(10, 33), false), "nothing hides the way around the gate from them")
	var ca := Border.new(3)
	ca.works.fund = 900.0
	ca.works.buy(ca, "ca", "tower", 2)
	var bluff: Works.Thing = ca.works.things.ca[0]
	bluff.left = 0.0
	bluff.level = 2
	var beach := Vector2(-44, 46)
	check(bluff.at.distance_to(beach) < 38.0 and Sight.height("ca", beach) < -7.0 and not ca.works.covers("ca", bluff, beach, false), "a camera on the bluff does not see the beach under its edge")
	check(ca.works.covers("ca", bluff, Vector2(5, 33), false) and ca.works.covers("ca", bluff, Vector2(-40, 10), false), "it does see the top of the bluff")
	check(Sight.reach("ca", Works.spot_at("ca", 3), Vector2(-40, 125), 38.0) == 38.0, "a camera on the beach sees along the sand")
	check(Sight.reach("ca", Works.spot_at("ca", 3), Vector2(20, 118), 38.0) < 38.0, "but not up over the edge")
	check(Sight.sees("tx", Vector2.ZERO, Vector2(20, 60), 70.0), "in El Paso nothing is in the way")
	# the table of heights against the real ground
	var w := World.new()
	w.build("ca")
	var off := 0.0
	var n := 0
	for u in range(-110, 40, 10):
		for v in range(-88, 160, 8):
			off += absf(w.at(u, v).y - Sight.height("ca", Vector2(u, v)))
			n += 1
	check(off / n < 0.5, "the heights in sight.gd are those of the ground (%.2f m off on average)" % (off / n))
	for k: String in ["ca", "fl"]:
		var o := w
		if k == "fl":
			o = World.new()
			o.build("fl")
		for i in Works.SPOTS[k].size():
			var p := o.at(Works.spot_at(k, i).x, Works.spot_at(k, i).y)
			check(o.slope(Vector2(p.x, p.z)).length() < 0.3 and p.y > o.water + 1.0, "%s %s is dry and flat enough to build on" % [Border.NAMES[k], Works.LETTERS[i]])
		o.free()
	return true


## Someone standing here who is on the way around the gate.
func runner(b: Border, at: Vector2) -> Border.Group:
	while b.areas.tx.line().is_empty():
		run(b, 5)
	var g: Border.Group = b.areas.tx.line()[0]
	b.cars.abandon(g)  # whoever goes around the gate is on foot
	g.state = "runner"
	g.pos = at
	g.path = [at + Vector2(-3, 0)] as Array[Vector2]
	return g


## Is someone at this place noticed within a second?
func seen(what: Array, at: Vector2, hour: float) -> bool:
	var b := fresh(hour)
	for q: Array in what:
		built(b, q[0], q[1], q[2])
	var g := runner(b, at)
	b.clock = hour
	run(b, 0.5)
	return g.spotted


func _init() -> void:
	check(_buying(), "buying ran to its end")
	check(_towers(), "towers ran to its end")
	check(_sight(), "sight ran to its end")
	check(_lane(), "lane ran to its end")
	check(_people(), "people ran to its end")
	check(_days(), "days ran to its end")
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


func _buying() -> bool:
	var b := fresh()
	var w := b.works
	w.fund = 59.0
	check(not w.buy(b, "tx", "tower", 3) and w.fund == 59.0 and w.things.tx.is_empty(), "nothing is built without the money, however much daily money there is")
	check("$1k short" in w.why_not(b, "tx", "tower", 3), "and it says how much is missing (%s)" % w.why_not(b, "tx", "tower", 3))
	w.fund = 200.0
	b.stakes.money = 0.0
	check(w.buy(b, "tx", "tower", 3) and w.fund == 140.0 and b.stakes.money == 0.0, "a tower costs $60k, from the building fund alone")
	b.stakes.money = 900.0
	var q := w.on_spot("tx", 3)
	check(q.working() and q.level == 0 and w.has("tx", "tower") == 0, "first there is a building site")
	check(not w.buy(b, "tx", "mast", 3) and w.fund == 140.0, "a spot holds one thing")
	check(w.on_spot("ca", 3) == null, "California has its own spots")
	check(not w.better(b, "tx", q), "it cannot be upgraded while it is being built")
	run(b, 4.0 * Border.HOUR + 1.0)
	check(q.level == 1 and not q.working(), "four hours later it stands")
	# upgrades
	w.fund = 39.0
	check(not w.better(b, "tx", q) and w.fund == 39.0, "nor is an upgrade built without the money")
	w.fund = 200.0
	check(w.better(b, "tx", q) and w.fund == 160.0 and q.level == 1, "an upgrade is paid for, and the old camera works meanwhile")
	run(b, 2.0 * Border.HOUR + 1.0)
	check(q.level == 2, "then the next level is there")
	q.level = 3
	w.fund = 500.0
	check(not w.better(b, "tx", q) and w.fund == 500.0, "level 3 is the last")
	# taking down
	w.fund = 0.0
	w.remove(b, "tx", q)
	check(w.fund == 50.0 and w.on_spot("tx", 3) == null, "taking it down puts half of the price back into the fund and frees the spot")
	w.remove(b, "tx", q)
	check(w.fund == 50.0, "but only once")
	check(w.buy(b, "tx", "mast", 3), "and something else can stand there")
	# the one place prices come from
	w.rate = 1.5
	w.fund = 100.0
	check(w.price("tower") == 90 and w.buy(b, "tx", "tower", 1) and w.fund == 10.0, "prices can change with the times")
	# extra money for the fund
	var had := b.stakes.money
	w.fund_add(b, 30, "careful work with papers")
	check(w.fund == 40.0 and b.stakes.money == had and "careful work with papers" in b.log[0].text, "extra money goes into the fund, and the log says why (%s)" % b.log[0].text)
	w.fund_add(b, -10, "nothing")
	check(w.fund == 40.0, "and is never taken out that way")
	# San Diego's beach, and the way up from it, see the people who land there and run
	w.rate = 1.0
	w.fund = 500.0
	for spot in [3, 4]:
		check(w.buy(b, "ca", "tower", spot), "San Diego can build at spot %s" % Works.LETTERS[spot])
		var eye := w.on_spot("ca", spot)
		eye.level = 2
		var g := Border.Group.new()
		g.wet = Sea.Wet.new()
		g.pos = Sea.entry("ca", Vector2(-60, 140))
		b.sea._run(b.areas.ca, g)
		var at := g.pos
		var seen := false
		for p: Vector2 in g.path:
			while at.distance_to(p) > 0.5:
				at = at.move_toward(p, 0.5)
				seen = seen or w.covers("ca", eye, at, false)
		check(seen, "and a camera there sees someone who landed and runs")
		w.things.ca.erase(eye)
	w.fund = 500.0
	for k: String in Border.AREAS:
		var n: int = Works.SPOTS[k].size()
		check(n >= 4 and n <= 6, "%s has %d spots" % [Border.NAMES[k], n])
	# what unlocks what
	check(w.missing("fl", {"tower": 2}) != "" and w.missing("fl", {}) == "", "something can need something else first (%s)" % w.missing("fl", {"tower": 2}))
	var t := Works.Thing.new()
	t.item = "tower"
	t.level = 2
	w.things.fl.append(t)
	check(w.missing("fl", {"tower": 2}) == "", "and not once that is there")
	return true


func _towers() -> bool:
	var far := Vector2(20, 33)
	check(not seen([], far, DAY_), "without a tower nobody notices someone far out")
	check(seen([["tower", 3, 1]], far, DAY_), "a tower nearby does")
	check(not seen([["tower", 0, 1]], far, DAY_), "a tower at the other end does not: where it stands matters")
	check(not seen([["tower", 3, 1]], Vector2(30, 33), DAY_), "nor does it see past its range")
	check(seen([["tower", 3, 2]], Vector2(30, 33), DAY_), "the long lens does")
	check(not seen([["tower", 3, 2]], far, NIGHT), "but it misses them at night")
	check(seen([["tower", 3, 3]], far, NIGHT), "night vision does not")
	var near := Vector2(10, 33)
	check(not seen([["tower", 2, 1]], near, NIGHT) and seen([["tower", 2, 1], ["mast", 3, 1]], near, NIGHT), "in the light of a mast a plain camera sees them at night")
	# fog and dust
	for air: String in ["", "dust", "fog"]:
		var b := fresh()
		b.weather.fixed.tx = {air: 1.0} if air else {}
		b.weather.step(b.clock)
		var q := built(b, "tower", 3)
		var g := runner(b, far)
		b.clock = DAY_
		run(b, 0.5)
		check(g.spotted == (air == ""), "a camera %s someone 25 m away in %s" % ["misses" if air else "sees", air if air else "clear air"])
		g.spotted = false
		g.pos = Vector2(9, 33)
		run(b, 0.5)
		check(g.spotted, "and sees them from 14 m")
		var said := b.works.weather_line(b, "tx", 1)
		check(said == ("%s: sees 17 m now" % air.capitalize() if air else ""), "the panel says so (%s)" % (said if said else "nothing"))
		check(is_equal_approx(b.works.reach(q, false, b.works.clear_for(b, "tx", "tower")), 26.0 * b.weather.sight("tx")) and b.works.clear_for(b, "tx", "mast") == 1.0, "its circle is as big as what it sees, and a lamp keeps its own")
	# agents in the light of a mast
	for lit: bool in [false, true]:
		var b := fresh(NIGHT)
		if lit:
			built(b, "mast", 3)
		var g := runner(b, near)
		b.clock = NIGHT
		b.areas.tx.agents[0].pos = Vector2(-4, 9)
		check(b._seen(b.areas.tx, g) == lit, "at night an agent %s someone %s" % ["sees" if lit else "misses", "in the light" if lit else "in the dark"])
	# earlier: how far out someone is when the first agent knows
	var out := []
	for with: bool in [false, true]:
		var b := fresh()
		if with:
			built(b, "tower", 3)
		var g := runner(b, Vector2(28, 33))
		g.path = [Vector2(0, 33), Vector2(-24, 39)] as Array[Vector2]
		for q in b.areas.tx.agents:
			q.order = "gate"
			q.pos = Vector2(-5, 0)
		var at := -99.0
		for i in 400:
			b.tick(0.1)
			if g.state == "runner" and b._seen(b.areas.tx, g):
				at = g.pos.x
				break
		out.append(at)
	check(out[1] > 10.0 and out[1] > out[0] + 10.0, "a tower warns while they are still %.0f m from the fence, without it %s" % [out[1], "nobody knows" if out[0] < -90 else "at %.0f m" % out[0]])
	# and what comes of it over a whole day
	var slips := [0, 0]
	for s in [1, 2, 3]:
		for i in 2:
			var b := Border.new(s)
			if i:
				for k: String in Border.AREAS:
					b.works.fund = 900.0
					b.works.buy(b, k, "tower", {"tx": 3, "ca": 1, "fl": 2}[k])
					b.works.things[k][0].left = 0.0
					b.works.things[k][0].level = 3
			run(b, Border.DAY)
			for k: String in Border.AREAS:
				slips[i] += b.areas[k].count.slipped
	check(slips[1] < slips[0], "fewer people get past in a day (%d against %d)" % [slips[1], slips[0]])
	return true


func _lane() -> bool:
	var wait := []
	for with: bool in [false, true]:
		var sum := 0.0
		for s in [1, 2, 3]:
			var b := Border.new(s)
			b.stakes.money = 900.0
			b.works.fund = 900.0
			b.set_careful(true)
			if with:
				built(b, "lane", -1)
			for g in b.areas.tx.agents:
				g.order = "gate"
			for i in 6000:
				b.tick(0.1)
				if i > 1500:
					sum += b.areas.tx.waiting()
		wait.append(sum / 13500.0)
	check(wait[1] < wait[0] * 0.9, "a third lane shortens the line (%.1f waiting against %.1f)" % [wait[1], wait[0]])
	var b := fresh()
	check(b.works.lanes("tx") == 2, "there are two lanes to begin with")
	built(b, "lane", -1)
	check(b.works.lanes("tx") == 3 and b.works.lanes("ca") == 2, "and a third where you built it")
	check(not b.works.buy(b, "tx", "lane"), "only one more fits")
	for i in 2:
		b.areas.tx.agents[i].order = "gate"
	run(b, 60)
	check(b.areas.tx.groups.all(func(g: Border.Group) -> bool: return g.lane != 2 or g.state != "check"), "nobody is checked at a desk without an agent")
	return true


func _people() -> bool:
	var b := Border.new(6)
	var w := b.works
	var s := b.stakes
	s.money = 300.0
	w.fund = 100.0
	var cost := s.daily_cost()
	check(w.buy(b, "tx", "agent") and w.fund == 80.0 and s.money == 300.0, "hiring costs $20k from the fund")
	check(b.areas.tx.agents.size() == 4 and s.daily_cost() == cost, "they are on the way, and not paid yet")
	run(b, Border.HOUR + 1.0)
	var g: Border.Agent = w.hired(b, "tx")[0]
	check(b.areas.tx.agents.size() == 5 and g.name != "", "an hour later %s is there" % g.name)
	var pay := w.a_day("agent")
	check(pay > 0 and s.daily_cost() == cost + pay and w.upkeep() == pay, "and costs $%dk a day" % pay)
	var had := s.money
	run(b, 72)
	check(absf(had - s.money - (cost + pay) * 0.1) < 1.0 and w.fund == 80.0, "which comes out of the daily money, not the fund")
	b.order("tx", g, "fence")
	run(b, 30)
	check(g.task in ["patrol", "chase"], "they take orders (%s)" % g.task)
	b.player_area = "tx"
	b.player = Vector2(-15, 12)
	b.drive("tx", g)
	run(b, 2)
	check(g.pos == b.player and not w.let_go(b, "tx", g), "you can be them, and then you cannot let them go")
	b.undrive()
	b.player_area = ""
	check(not w.let_go(b, "tx", b.areas.tx.agents[0]), "the regular crew stays")
	run(b, 20)
	while w.why_stay(b, g):
		run(b, 5)
	check(w.let_go(b, "tx", g) and s.daily_cost() == cost and b.areas.tx.agents.size() == 4, "letting them go ends the pay")
	run(b, 120)
	check(w.going.tx.is_empty(), "and they walk away")
	w.fund = 900.0
	s.money = 100.0
	for i in 3:
		w.buy(b, "tx", "agent")
	check(not w.buy(b, "tx", "agent"), "an area has room for three more")
	run(b, Border.HOUR + 1.0)
	var ids: Array = b.areas.tx.agents.map(func(q: Border.Agent) -> int: return q.id)
	check(ids.size() == 7 and ids.all(func(i: int) -> bool: return ids.count(i) == 1), "everyone is someone else")
	s.money = 0.0
	run(b, Works.UNPAID + 15.0 * Border.HOUR / 30.0)
	check(w.hired(b, "tx").size() < 3, "without pay they leave")
	# never paid for people
	b = fresh()
	var r := runner(b, Vector2(3, 33))
	had = b.stakes.money + b.works.fund
	b.catch_(b.areas.tx, r, b.areas.tx.agents[0])
	check(r.state == "caught" and b.stakes.money + b.works.fund == had, "stopping someone pays nothing")
	r.state = "line"
	b.decide("tx", r, "back")
	check(b.stakes.money + b.works.fund == had, "and neither does turning them back")
	# getting past the fence costs trust
	r = runner(b, Vector2(-20, 33))
	r.path = [] as Array[Vector2]
	var trust := [b.public, b.washington]
	b.tick(0.1)
	check(trust[0] - b.public >= 0.25 and trust[1] - b.washington >= 0.5, "someone who gets past costs %.2f with the public and %.2f with Washington" % [trust[0] - b.public, trust[1] - b.washington])
	return true


func _days() -> bool:
	check(Border.new(8).works.fund == 60.0, "the building fund starts with $60k")
	var b := Border.new(8)
	b.stakes.money = 900.0
	b.works.fund = 900.0
	built(b, "tower", 3, 2)
	built(b, "lane", -1)
	b.works.buy(b, "tx", "agent")
	b.works.buy(b, "tx", "tower", 1)
	b.clock = Border.DAY - 3.0 * Border.HOUR
	var said := b.works.tomorrow(b)
	var fund := b.works.fund
	run(b, 3.0 * Border.HOUR + 1.0)
	var bonus: int = b.report.books.bonus if b.report.books.result != "broken" else 0
	check(b.day == 2 and b.works.has("tx", "tower") == 2 and b.works.lanes("tx") == 3 and b.works.hired(b, "tx").size() == 1, "what you bought is still there the next day")
	check(b.works.things.tx[2].working() and b.works.things.tx[2].done() > 0.5, "and the work goes on overnight")
	check(b.works.fund == fund + 60.0, "the fund gets $60k every morning and keeps what was left")
	check(absf(b.stakes.money - bonus - said) < 14.0, "tomorrow() says what daily money there is in the morning ($%dk, and it is $%dk without the bonus)" % [said, b.stakes.money - bonus])
	check(b.report.books.built == 60 + 40 + 0 + 50 + 20 + 60 - 40, "the evening report says what went into building ($%dk)" % b.report.books.built)
	var again := Border.new(8)
	check(Border.AREAS.all(func(k: String) -> bool: return again.works.things[k].is_empty() and again.areas[k].agents.size() == 4 and again.works.lanes(k) == 2) and again.works.upkeep() == 0, "a new career starts with nothing built")
	return true
