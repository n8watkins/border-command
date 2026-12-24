class_name Flags
extends VBoxContainer
## What waits for you, as small flags at the right edge: the news, reports that want an answer, an order that broke.
## Nothing opens by itself. A click opens a flag, N opens the first one.
## It also knows the one most urgent thing for the line at the top of the picture on the ground.

const WIDTH := 264

var game: Node3D
var desk: Desk
var opened := {}  # what you have open: {"what": "news" or "report", "area"}
var list: Array[Dictionary] = []  # what waits: {"what", "area", "text", "tone"}
var _read := {}  # the broken order you have already looked at


func build(d: Desk) -> void:
	desk = d
	game = d.game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 0)
	add_theme_constant_override("separation", 6)


## Called a few times a second.
func tick(up: bool) -> void:
	_collect()
	if opened and not list.any(func(q: Dictionary) -> bool: return q.what == opened.what and q.area == opened.area):
		opened = {}
	var show: Array[Dictionary] = []
	for q in list:
		if not (opened and q.what == opened.what and q.area == opened.area):
			show.append(q)
	visible = up and not show.is_empty()
	var rows := show.map(func(q: Dictionary) -> Array: return [q.text, q.tone])
	if rows != get_meta("rows", []):
		set_meta("rows", rows)
		for c in get_children():
			remove_child(c)
			c.queue_free()
		for i in show.size():
			add_child(_flag(show[i], i == 0))
	reset_size()


func _flag(q: Dictionary, first: bool) -> Button:
	var b: Button = desk._button(("N  " if first else "") + q.text, func() -> void: open(q))
	b.custom_minimum_size = Vector2(WIDTH, 34)
	for s in ["normal", "hover", "pressed"]:
		var f := StyleBoxFlat.new()
		f.bg_color = Color(Desk.INK, 0.96 if s == "hover" else 0.86)
		f.border_color = q.tone
		f.border_width_left = 5
		f.set_corner_radius_all(3)
		f.content_margin_left = 14
		f.content_margin_right = 11
		b.add_theme_stylebox_override(s, f)
	return b


## Where you are comes first.
func _collect() -> void:
	var sim: Border = game.sim
	list.clear()
	for k: String in Border.AREAS:
		var a: Border.Area = sim.areas[k]
		if sim.press_ready(a):
			list.append({"what": "news", "area": k, "text": "News, %s  %s left" % [Border.NAMES[k], _hours(Newsroom.STAY - a.press.t)], "tone": Desk.AMBER})
	var c: Dictionary = sim.stakes.card
	if c:
		list.append({"what": "report", "area": c.area, "text": "Report, %s  %s left" % [Border.NAMES[c.area], _hours(c.left)], "tone": Desk.AMBER})
	var here := list.filter(func(q: Dictionary) -> bool: return q.area == game.here)
	var rest := list.filter(func(q: Dictionary) -> bool: return q.area != game.here)
	list.assign(here + rest)
	var s := sim.stakes
	if s.snag and not s.snag.has("gone") and not is_same(s.snag, _read):
		list.push_front({"what": "order", "area": "", "text": "Order in trouble: way back", "tone": Desk.RED})


static func _hours(sec: float) -> String:
	return "%dh" % maxi(1, ceili(sec / Border.HOUR))


func open(q: Dictionary) -> void:
	if q.what == "order":
		_read = game.sim.stakes.snag
		desk.open_capital(true)
		return
	desk.capital.visible = false
	desk.rules_box.visible = false
	desk.shop.shut()
	opened = {"what": q.what, "area": q.area}


func close() -> void:
	opened = {}


## N: the first flag, or away with what is open.
func key() -> void:
	_collect()
	if opened:
		close()
	elif list:
		open(list[0])


func is_open(what: String) -> bool:
	return opened.get("what", "") == what


# ---------------------------------------------------------------- on the ground
## The one thing that matters most right now, and where it is: [words, color].
func urgent() -> Array:
	var sim: Border = game.sim
	var a: Border.Area = sim.areas[game.here]
	var s := sim.trouble.here(game.here)
	var up := ".  Tab goes up"
	if s and s.heat >= 2 and s.stage == "on":
		return [s.title().trim_suffix("!") + where(s.middle()), Desk.RED]
	var down := _nearest(a.groups.filter(func(g: Border.Group) -> bool: return g.state == "down" and not g.helped))
	if down:
		return ["Someone collapsed" + where(down.pos), Desk.RED]
	var swimmer := _nearest(a.groups.filter(func(g: Border.Group) -> bool: return g.state == "swim" and g.wet.boat.seen))
	if swimmer:
		return ["Someone is in the water" + where(swimmer.pos), Desk.RED]
	if s:
		return [s.title().trim_suffix("!") + where(s.middle()), Desk.TEAL if s.stage == "held" else Desk.AMBER]
	var runner := _nearest(a.groups.filter(func(g: Border.Group) -> bool: return g.state == "runner" and g.pos.x < 24))
	if runner:
		return ["Someone is going around the fence" + where(runner.pos), Desk.RED]
	if sim.press_ready(a):
		return ["The news waits for an answer" + where(a.press.pos), Desk.AMBER]
	for k: String in Border.AREAS:
		var o := sim.trouble.here(k)
		if k != game.here and o and o.heat >= 2 and o.stage == "on":
			return ["Trouble in %s" % Border.NAMES[k] + up, Desk.AMBER]
	if sim.stakes.card:
		return ["A report from %s needs an answer" % Border.NAMES[sim.stakes.card.area] + up, Desk.AMBER]
	if sim.stakes.snag and not sim.stakes.snag.has("gone"):
		return ["Order in trouble, %s" % sim.stakes.way_back() + up, Desk.RED]  # short: the stamp is beside it
	if a.waiting() > 9 and a.line():
		return ["The line is too long, %s" % Cars.words(a).get_slice(" and ", 0).trim_suffix(" waiting") + where(a.line()[-1].pos), Desk.AMBER]
	for k: String in Border.AREAS:
		if k != game.here and sim.press_ready(sim.areas[k]):
			return ["The news waits in %s" % Border.NAMES[k] + up, Desk.PAPER]
	return ["Order: %s, %s" % [sim.stakes.order.short.to_lower(), sim.stakes.progress()], Desk.PAPER]


## What E says when there is nobody to use it on.
func hint() -> String:
	var a: Border.Area = game.sim.areas[game.here]
	var me: Vector2 = game.sim.player
	var runner := _nearest(a.groups.filter(func(g: Border.Group) -> bool: return g.state == "runner"))
	if runner and runner.pos.distance_to(me) < 12.0 and not game.sim.driven:
		return "Only an agent can stop someone who runs. Hold Q to give an order."
	var p := _nearest(a.agents + a.groups.filter(func(g: Border.Group) -> bool: return g.state in ["line", "check", "coming"]))
	if not p:
		return "Nobody to talk to here."
	var who: String = p.name if p is Border.Agent else "someone in line"
	if p.pos.distance_to(me) < 3.4:
		return "Look at %s to talk. They are%s." % [who, where(p.pos).trim_prefix(",")]
	return "Nobody in front of you.\nThe closest is %s%s." % [who, where(p.pos)]


func _nearest(l: Array) -> RefCounted:
	var best: RefCounted
	for g in l:
		if g != game.sim.driven and (not best or g.pos.distance_to(game.sim.player) < best.pos.distance_to(game.sim.player)):
			best = g
	return best


## How far and which way, from where you stand and look.
func where(at: Vector2) -> String:
	var off: Vector2 = at - game.sim.player
	var a: float = game.sim.player_face.angle_to(off)
	if off.length() < 2.5:
		return ", right " + ("behind you" if absf(a) > 1.9 else ("next to you" if absf(a) > 0.6 else "in front of you"))
	var way := "ahead"
	if absf(a) > 2.4:
		way = "behind you"
	elif absf(a) > 0.6:
		way = "to your left" if a > 0 else "to your right"
	return ", %d m %s" % [roundi(off.length()), way]
