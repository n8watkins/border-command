extends SceneTree
## Plays whole weeks without drawing them and prints one line of JSON for each, with where every point of trust came from.
## run.py starts this in a throwaway copy of the rules, so nothing here can change the game:
## godot --headless --path <copy of walk> -s <this file> -- <style> <normal|hard> <first seed> <last seed>
## The simple styles are those of walk/balance.gd; the ones below add to them. README.md says what each does.

const TICK := 0.1

var Base: GDScript = load("res://balance.gd")
var dice := RandomNumberGenerator.new()


## The border as it is, writing down who moves trust, and by how much.
class Watched:
	extends Border
	var ledger := {}  # source -> [public asked, public that counted, washington asked, washington that counted]

	func _mood(p: float, w: float) -> void:
		var was := Vector2(public, washington)
		super(p, w)
		var from := ""
		if absf(p) + absf(w) > 0.02:
			from = _source()
		elif is_equal_approx(p, w) and p < 0 and is_equal_approx(p, -STEP * 0.03 * FEEL):
			from = "long line"
		elif w == 0.0 and p < 0 and Border.AREAS.any(func(k: String) -> bool: return is_equal_approx(p, -(stakes.pressure(k) - 50.0) * 0.55 * STEP / DAY)):
			from = "strained towns"
		elif is_equal_approx(p, (55.0 - was.x) * STEP * 0.0002) and is_equal_approx(w, (55.0 - was.y) * STEP * 0.0002):
			from = "drift to 55"
		else:
			from = _source()
		if not from in ledger:
			ledger[from] = [0.0, 0.0, 0.0, 0.0]
		var q: Array = ledger[from]
		q[0] += p
		q[1] += public - was.x
		q[2] += w
		q[3] += washington - was.y

	## The first function in the rules that is not only passing it on, with its line.
	func _source() -> String:
		for t in Engine.capture_script_backtraces():
			for i in t.get_frame_count():
				var f := t.get_frame_function(i)
				if f in ["_source", "_mood", "_feel"]:
					continue
				return "%s:%s:%d" % [t.get_frame_file(i).get_file().get_basename(), f, t.get_frame_line(i)]
		return "?"


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for s in range(int(a[2]), int(a[3]) + 1):
		week(a[0], a[1], s)
	quit()


func week(style: String, mode: String, s: int) -> void:
	var b := Watched.new(s, mode)
	dice.seed = s * 7919 + 1
	var low := Vector2(b.public, b.washington)
	var crowd := 0  # seconds, over all areas, with more than eight waiting
	var broke := 0
	var spent := {"built": 0.0, "bonus": 0.0}
	var money := []
	var seen := 0
	var step := 0
	var every := 600 if style.begins_with("casual") else 20  # steps between two looks: a minute, or two seconds
	while b.stakes.over.is_empty() and step < 100000:
		step += 1
		if step % every == 1:
			act(b, style)
		var built: float = b.stakes.today.get("built", 0.0)
		b.tick(TICK)
		if built > 0 and b.stakes.today.get("built", 0.0) == 0.0:
			spent.built += built
		low = Vector2(minf(low.x, b.public), minf(low.y, b.washington))
		if step % 10 == 0:
			for k in Border.AREAS:
				crowd += int(b.areas[k].waiting() > 8)
			broke += int(b.stakes.broke())
		if b.stakes.history.size() > seen:
			seen = b.stakes.history.size()
			money.append(roundi(b.stakes.money))
			spent.bonus += b.report.papers.get("bonus", 0) if b.report.has("papers") else 0
	var h: Array = b.stakes.history
	var count := {}
	for k in Border.AREAS:
		for c in b.areas[k].count:
			count[c] = count.get(c, 0) + b.areas[k].count[c]
	var ledger := {}
	for q in b.ledger:
		ledger[q] = b.ledger[q].map(func(x: float) -> float: return snappedf(x, 0.01))
	print("WEEK " + JSON.stringify({
		"style": style, "mode": mode, "seed": s, "days": b.day, "good": b.stakes.over.get("good", false), "end": b.stakes.over.get("title", "not over"),
		"public": snappedf(b.public, 0.1), "washington": snappedf(b.washington, 0.1), "low_public": snappedf(low.x, 0.1), "low_washington": snappedf(low.y, 0.1),
		"towns": Border.AREAS.map(func(k: String) -> int: return roundi(b.stakes.pressure(k))),
		"orders": h.map(func(q: Dictionary) -> String: return q.result), "days_public": h.map(func(q: Dictionary) -> int: return q.public), "days_washington": h.map(func(q: Dictionary) -> int: return q.washington),
		"days_towns": h.map(func(q: Dictionary) -> int: return q.towns.values().max()), "days_money": money, "money": roundi(b.stakes.money), "fund": roundi(b.works.fund), "built": roundi(spent.built), "bonus": spent.bonus,
		"broke": broke, "crowd": crowd, "count": count, "ledger": ledger}))


# ---------------------------------------------------------------- the styles
func act(b: Border, style: String) -> void:
	match style:
		"casual":  # the careful mix by someone who looks up once a minute
			Base.act(b, "builder")
		"approve":  # everybody in, and everything else done with care
			rest(b)
			for k in Border.KINDS:
				b.set_rule(k, "in")
		"refuse":  # nobody in, and everything else done with care
			stand(b, "turned")
			stand(b, "crowded")
			rest(b)
			for k in Border.KINDS:
				b.set_rule(k, "back")
		"stamp":  # the careful mix, standing at the Texas gate and calling every paper fine
			gate(b, "in")
			Base.act(b, "builder")
		"fine":  # the same, but families and asylum claims still go to processing
			gate(b, "")
			Base.act(b, "builder")
		"stamp_only":  # nothing else than that
			gate(b, "in")
		"splurge":  # buys everything, and sets every daily budget to the top
			Base._spend(b)
			rest(b)
			lavish(b)
		"lavish":  # every daily budget to the top, and builds nothing
			rest(b)
			lavish(b)
		"miser":  # the careful mix without a cent for pay, shelter or towns
			rest(b)
			b.stakes.set_pay(b, 0)
			b.stakes.set_care(b, 0)
			for k in Border.AREAS:
				b.stakes.set_support(b, k, 0)
		"crew":  # the careful mix, and the fund goes into people
			Base.act(b, "balanced")
			hire(b)
		"shut":  # every gate closed for good
			stand(b, "closed")
			var shut := Border.AREAS.map(func(k: String) -> float: return b.areas[k].closed_for)
			rest(b)
			for i in 3:
				b.set_open(Border.AREAS[i], false)
				b.areas[Border.AREAS[i]].closed_for = shut[i]
		"set_once":  # full town money on the first morning, and never looks again
			if b.clock < TICK:
				for k in Border.AREAS:
					b.stakes.set_support(b, k, 2)
		"random":  # clicks on anything
			if dice.randf() < 0.05:
				click(b)
		"no_news":  # builder without one thing each, to see what that thing is worth
			skip(b, "news")
		"no_orders":
			skip(b, "orders")
		"no_money":
			skip(b, "money")
		_:
			Base.act(b, style)


## Everything balanced does. Styles with rules of their own set them right after, before any time goes by.
func rest(b: Border) -> void:
	Base.act(b, "balanced")


## Stands by it when the news asks about this: nobody promises what they are about to break.
func stand(b: Border, story: String) -> void:
	for k in Border.AREAS:
		if b.areas[k].story == story and b.press_ready(b.areas[k]):
			b.answer(k, "stand")


func lavish(b: Border) -> void:
	b.stakes.set_pay(b, 2)
	b.stakes.set_care(b, 2)
	for k in Border.AREAS:
		b.stakes.set_support(b, k, 2)


func hire(b: Border) -> void:
	for k: String in Border.AREAS:
		b.works.buy(b, k, "agent")


## Someone at the Texas gate who takes one after the other, looks at the papers for ten seconds and says yes.
## say is empty for what the rules say about their kind, as if there were nothing wrong with the papers.
func gate(b: Border, say: String) -> void:
	var a: Border.Area = b.areas.tx
	b.player_area = "tx"
	for g in a.groups:
		if not g.talking:
			continue
		if g.state != "line":
			g.talking = false
			continue
		b.player = g.pos + Vector2(-1.2, 0.6)
		if b.clock - float(g.get_meta("since")) >= 10.0:
			b.checks.show(b, g)
			b.decide("tx", g, say if say else b.rules[g.kind])
		return
	for g in a.line():
		if g.state == "line" and g.pos.x < 6.0:
			g.talking = true
			g.set_meta("since", b.clock)
			return


func skip(b: Border, what: String) -> void:
	var s := b.stakes
	match what:
		"news":
			for k in Border.AREAS:  # the crews wait in vain
				b.areas[k].set_meta("story", b.areas[k].story)
				b.areas[k].story = ""
			Base.act(b, "builder")
			for k in Border.AREAS:
				b.areas[k].story = b.areas[k].get_meta("story")
		"orders":
			var id: String = s.order.id
			s.order.id = "none"
			Base.act(b, "builder")
			s.order.id = id
		"money":
			var had := s.support.duplicate()
			var card := s.card
			s.card = {}
			Base.act(b, "builder")
			s.card = card
			s.support = had


func click(b: Border) -> void:
	var k: String = Border.AREAS[dice.randi() % 3]
	var s := b.stakes
	match dice.randi() % 10:
		0, 1:
			b.set_rule(Border.KINDS[dice.randi() % 4], Border.VERDICTS[dice.randi() % 3])
		2:
			b.set_careful(dice.randf() < 0.5)
		3:
			b.set_open(k, dice.randf() < 0.8)
		4:
			s.set_pay(b, dice.randi() % 3)
		5:
			s.set_care(b, dice.randi() % 3)
		6:
			s.set_support(b, k, dice.randi() % 3)
		7:
			if s.card:
				s.choose(b, dice.randi() % s.card.choices.size())
		8:
			if b.press_ready(b.areas[k]):
				b.answer(k, ["stand", "change", "none"][dice.randi() % 3])
		9:
			b.works.buy(b, k, ["tower", "mast", "lane", "agent"][dice.randi() % 4], dice.randi() % 5)
