extends SceneTree
## Runs the border without drawing it. godot --headless --path walk -s res://border_test.gd

var bad := 0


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
	else:
		_rules()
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
		check(b.public > 25 and b.washington > 25, "seed %d: ordinary rules do not ruin you" % s)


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
	run(h, 25)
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
