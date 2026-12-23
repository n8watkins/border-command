extends SceneTree
## Plays whole careers without drawing them, in a few simple ways, to see that each ends as it should.
## godot --headless --path walk -s res://balance.gd -- <style> <first seed> <last seed> [hard] [days]
## Styles: let_all_in, turn_all_back, orders, balanced, nothing. "days" prints every evening, "hard" plays hard mode (see mode.gd).
## judge, rough and wave are balanced, and deal with trouble in Texas in person: with care, with the taser, or not at all.
## builder and spender are balanced and buy things: builder a sensible mix, cameras only its towers, spender everyone there is to hire and then whatever the fund pays for.
## careless is nothing with a builder's purchases, to see that money does not save someone who does not look after the border.
## papers and hunch are balanced too, and look through papers at the Texas gate in person: asking about what is odd, or detaining for it at once.
## change does nothing at all except promise the news a change every time it asks.
## press is the same with a little sense: it stands by its rule when the tent is full, which is the one change that ruins the towns.

const STYLES := ["let_all_in", "turn_all_back", "orders", "balanced", "nothing", "judge", "rough", "wave", "papers", "hunch", "change", "press", "builder", "cameras", "spender", "careless"]
## What builder buys, in this order, as the fund allows: [item, side, level]. Each step is for all three areas.
const PLAN := [["tower", "long", 1], ["agent", "", 1], ["tower", "long", 2], ["mast", "short", 1], ["tower", "long", 3]]
const SIDES := {"tx": {"long": 3, "short": 1}, "ca": {"long": 1, "short": 0}, "fl": {"long": 2, "short": 0}}  # spots on the two ways around the gate


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var trace := "days" in a
	var mode: String = "hard" if "hard" in a else Mode.FIRST
	for s in range(int(a[1]), int(a[2]) + 1):
		var b := Border.new(s, mode)
		play(b, a[0], trace)
		var h: Array = b.stakes.history
		var kept := h.filter(func(q: Dictionary) -> bool: return q.kept).size()
		var t := []
		var slipped := 0
		for k in Border.AREAS:
			t.append(roundi(b.stakes.pressure(k)))
			slipped += b.areas[k].count.slipped
		print("RESULT %s seed=%d days=%d good=%s public=%d washington=%d towns=%s slipped=%d orders=%d/%d money=%d fund=%d end='%s'" % [a[0], s, b.day, b.stakes.over.get("good", "?"), b.public, b.washington, t, slipped, kept, h.size(), b.stakes.money, b.works.fund, b.stakes.over.get("title", "not over")])
	quit()


## Runs one career to its end.
static func play(b: Border, style: String, trace := false) -> void:
	var seen := 0
	var step := 0
	while b.stakes.over.is_empty() and step < 100000:
		step += 1
		if step % 20 == 1:  # a player looks about every two seconds
			act(b, style)
		b.tick(0.1)
		if trace and b.stakes.history.size() > seen:
			seen = b.stakes.history.size()
			var h: Dictionary = b.stakes.history[-1]
			var t := {}
			for k in Border.AREAS:
				var w: Dictionary = b.stakes.towns[k]
				t[k] = "%d(h%d c%d m%d)" % [b.stakes.pressure(k), w.hospitals, w.costs, w.media]
			print("     day %d public %d washington %d money %d %s %s %s" % [h.day, h.public, h.washington, b.stakes.money, b.stakes.order.id, "kept" if h.kept else "missed", t])
			print("          ", h.count)


static func act(b: Border, style: String) -> void:
	var s := b.stakes
	if style == "nothing":
		return
	if style in ["judge", "rough", "wave"]:
		_trouble(b, style)
		style = "balanced"
	if style in ["builder", "careless"]:
		_build(b)
		if style == "careless":
			return
		style = "balanced"
	if style == "cameras":
		_build(b, PLAN.filter(func(q: Array) -> bool: return q[0] == "tower"))
		style = "balanced"
	if style == "spender":
		_spend(b)
		style = "balanced"
	if style in ["papers", "hunch"]:
		_papers(b, style == "papers")
		style = "balanced"
	for k: String in Border.AREAS:
		var a: Border.Area = b.areas[k]
		if not b.press_ready(a):
			continue
		match style:
			"let_all_in", "turn_all_back":
				b.answer(k, "stand")
			"orders":
				b.answer(k, "change" if a.story in ["slipped", "forged"] else "stand")
			"balanced":
				b.answer(k, "change" if _bears(b, a) else "stand")
			"press":
				b.answer(k, "stand" if a.story == "crowded" else "change")
			"change":
				b.answer(k, "change")
	match style:
		"let_all_in":
			for k in Border.KINDS:
				b.set_rule(k, "in")
		"turn_all_back":
			for k in Border.KINDS:
				b.set_rule(k, "back")
		"orders":
			_orders(b)
		"balanced":
			_balanced(b)


## Reads the price before promising: slow checks and agents tied to a post do not go together, and more families are too much for the towns.
static func _bears(b: Border, a: Border.Area) -> bool:
	var tied := b.newsroom.vows.filter(func(v: Newsroom.Vow) -> bool: return not v.who.is_empty()).size()
	return a.story != "crowded" and not (a.story == "forged" and tied > 1) and not (a.story == "slipped" and tied > 1 and b.careful)


## Someone who is always there in Texas when there is trouble.
static func _trouble(b: Border, style: String) -> void:
	var t := b.trouble
	var s := t.here("tx")
	b.player_area = "tx" if s else ""
	if not s:
		return
	b.player = s.middle() + Vector2(-1.0, 1.0)
	b.player_face = Vector2(1, -1).normalized()
	if s.stage == "held":
		t.decide(b, s, "back" if s.worst >= 2 and not s.fine else "line")
	elif style == "wave" or s.kind == "child" or (style == "judge" and s.fine and s.kind != "refuse"):
		t.leave(b, s)
	elif style == "rough":
		t.act(b, s, "taser")
	elif s.heat >= 3 or s.tried.has("talk") and s.temper > 0.6:
		t.act(b, s, "spray" if s.tried.has("grab") and s.heat >= 2 else "grab")
	else:
		t.act(b, s, "talk")


## Someone at the Texas gate who looks through one person's papers after the other.
static func _papers(b: Border, ask: bool) -> void:
	var a: Border.Area = b.areas.tx
	b.player_area = "tx"
	for g in a.groups:
		if not g.talking:
			continue
		if g.state != "line":
			g.talking = false
			continue
		b.player = g.pos + Vector2(-1.2, 0.6)
		if b.clock - float(g.get_meta("since")) < (25.0 if ask else 10.0):
			return
		var c := b.checks
		var f := c.show(b, g)
		for q: String in f.words:
			c.question(f, q)
		for q: Array in Papers.oddities(f, Papers.today(b)):
			c.mark(f, q[0])
			if ask:
				c.explain(f, q[0])
		if f.unexplained().is_empty() or c.detain(b, "tx", g):
			b.decide("tx", g, b.rules[g.kind] if f.unexplained().is_empty() else "process")
		return
	for g in a.line():
		if g.state == "line" and g.pos.x < 6.0:
			g.talking = true
			g.set_meta("since", b.clock)
			return


## Whatever Washington says, as hard as it can be done.
static func _orders(b: Border) -> void:
	var s := b.stakes
	var id: String = s.order.id
	b.set_rule("family", "back" if id == "turnback" else "process")
	b.set_rule("asylum", "back")
	b.set_rule("worker", "in" if id != "turnback" else "process")
	b.set_rule("visitor", "process" if id == "turnback" else "in")
	b.set_careful(true)
	s.set_care(b, 0 if id == "shelter" else 1)
	for k in Border.AREAS:
		b.set_open(k, not (id == "shut" and k == s.order.area and b.hour() >= 12.0 and b.hour() < 15.0))
	_fence(b, id == "fence")
	if s.card:
		var pick := {"hospital": 2, "rent": 1, "ranch": 1, "forged_case": 0}
		b.stakes.choose(b, pick[s.card.id])


## The usual rules, money where the towns need it, and orders followed when they cost nobody much.
static func _balanced(b: Border) -> void:
	var s := b.stakes
	var id: String = s.order.id
	b.set_rule("worker", "in")
	b.set_rule("family", "process")
	b.set_rule("asylum", "process")
	# careful checks only while the lines are short
	b.set_careful(b.newsroom.breaks("", "forged") or id == "forged" and Border.AREAS.all(func(k: String) -> bool: return b.areas[k].waiting() < 5))
	_fence(b, id == "fence")
	for k in Border.AREAS:
		var p: float = maxf(s.towns[k].costs, s.towns[k].hospitals)
		s.set_support(b, k, 2 if p > 55 else (0 if p < 20 else 1))
	s.set_care(b, 0 if id == "shelter" else 1)
	for k in Border.AREAS:  # one gate for three hours
		b.set_open(k, not (id == "shut" and k == s.order.area and b.hour() >= 12.0 and b.hour() < 15.0) or b.newsroom.breaks(k, "closed"))
	s.set_pay(b, 1)
	# cut the calmest state first when the money will not last the day
	var left: float = 1.0 - fmod(b.clock, Border.DAY) / Border.DAY
	var calm := Border.AREAS.duplicate()
	calm.sort_custom(func(x: String, y: String) -> bool: return s.pressure(x) < s.pressure(y))
	for k in calm:
		if s.money < s.daily_cost() * left and s.support[k] > 0 and s.pressure(k) < 55:
			s.set_support(b, k, s.support[k] - 1)
	if s.card:
		for i in s.card.choices.size():
			if s.can_choose(i):
				b.stakes.choose(b, i)
				break


## Buys the next thing on the plan once the building fund has the money.
static func _build(b: Border, plan := PLAN) -> void:
	var w := b.works
	for q: Array in plan:
		for k: String in ["tx", "ca", "fl"]:
			var spot: int = SIDES[k][q[1]] if q[1] else -1
			var there := w.on_spot(k, spot)
			if q[0] == "agent" and w.count(k, "agent") or there and there.level + int(there.working()) >= q[2]:
				continue
			if q[0] == "agent" and b.stakes.daily_cost() + w.a_day("agent") > b.stakes.income(b):
				continue  # nobody is hired who cannot be paid
			if w.fund < w.price(q[0], q[2]):
				return  # saves up for it
			if q[2] > 1:
				w.better(b, k, there)
			else:
				w.buy(b, k, q[0], spot)
			return


## Buys anything there is money for this minute.
static func _spend(b: Border) -> void:
	var w := b.works
	for k: String in Border.AREAS:
		for item: String in ["agent", "tower", "lane", "mast"]:
			for spot in (range(Works.SPOTS[k].size()) if Works.ITEMS[item].at == "spot" else [-1]):
				w.buy(b, k, item, spot)
		for q: Works.Thing in w.things[k]:
			w.better(b, k, q)


## Puts two agents of every area on the fence while asked to.
static func _fence(b: Border, on: bool) -> void:
	for k in Border.AREAS:
		var g: Border.Agent = b.areas[k].agents[2]
		if b.newsroom.post(g):  # promised to the news today
			continue
		if on and g.order == "auto":
			b.order(k, g, "fence")
		elif not on and g.order == "fence":
			b.order(k, g, "auto")
