class_name Shop
extends PanelContainer
## The Build panel over an area: your money, what you can buy with it, and what stands on the spot you clicked.
## The rules and prices are in works.gd, and the circles on the ground in yard.gd.

const WIDTH := 440
const DIM := Color(0.95, 0.94, 0.90, 0.72)
const ROWS := 4
const SMALL := 3
## where you look when it opens, and from how high, to have the spots beside the panel
const OVERVIEW := {"tx": [Vector2(-7.0, 9.0), 84.0], "ca": [Vector2(-7.0, 9.0), 84.0], "fl": [Vector2(6.0, 17.0), 92.0]}

var game: Node3D
var desk: Desk
var spot := -1  # the spot you clicked
var want := ""  # the thing you are looking for a spot for
var title: Label
var hint: Label
var sums: GridContainer
var sum_values: Array[Label] = []
var rows: Array[Dictionary] = []  # {"box", "name", "price", "does", "note", "button", "do"}
var crew_title: Label
var small: Array[Dictionary] = []  # {"box", "text", "button", "do"}
var back: Button
var _came := []  # where you were looking when it opened, and from how high


func build(d: Desk) -> void:
	desk = d
	game = d.game
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var look := StyleBoxFlat.new()
	look.bg_color = Color(Desk.INK, 0.93)
	look.set_corner_radius_all(3)
	look.content_margin_left = 16
	look.content_margin_right = 16
	look.content_margin_top = 10
	look.content_margin_bottom = 12
	add_theme_stylebox_override("panel", look)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	v.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	title = desk._title("", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	back = desk._button("Back", func() -> void:
		spot = -1
		want = ""
		refresh())
	head.add_child(back)
	head.add_child(desk._button("B  Close", shut))
	sums = GridContainer.new()
	sums.columns = 2
	sums.add_theme_constant_override("h_separation", 12)
	sums.add_theme_constant_override("v_separation", 1)
	v.add_child(sums)
	for s: String in ["Building fund", "Added every morning", "Daily money, for pay and towns", "", "Left of it every day"]:
		var l := desk.hud.label(14, DIM)
		l.text = s
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sums.add_child(l)
		var n := desk.hud.label(14)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sums.add_child(n)
		sum_values.append(n)
	hint = _text(v, 14, Desk.AMBER, WIDTH)
	for i in ROWS:
		rows.append(_row(v, i))
	crew_title = desk._title("People you hired", 14)
	v.add_child(crew_title)
	for i in SMALL:
		var h := HBoxContainer.new()
		v.add_child(h)
		var l := desk.hud.label(14)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var q := {"box": h, "text": l, "do": Callable()}
		q.button = desk._button("Let go", func() -> void: _press(small[i]), 14)
		q.button.custom_minimum_size.y = 26
		h.add_child(q.button)
		small.append(q)


func _text(to: Container, size: int, tone: Color, wide: int) -> Label:
	var l := desk.hud.label(size, tone)
	l.custom_minimum_size = Vector2(wide, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(l)
	return l


func _row(v: Container, i: int) -> Dictionary:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 1)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(c)
	var top := HBoxContainer.new()
	c.add_child(top)
	var q := {"box": h, "do": Callable()}
	q.name = desk._title("", 16)
	q.name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(q.name)
	q.price = desk.hud.label(16)
	top.add_child(q.price)
	q.does = _text(c, 13, Desk.PAPER, WIDTH - 132)
	q.note = _text(c, 13, DIM, WIDTH - 132)
	q.button = desk._button("", func() -> void: _press(rows[i]), 14)
	q.button.custom_minimum_size = Vector2(120, 34)
	q.button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var off := StyleBoxFlat.new()  # still a button when it cannot be pressed
	off.bg_color = Color(1, 1, 1, 0.05)
	off.set_corner_radius_all(3)
	q.button.add_theme_stylebox_override("disabled", off)
	q.button.add_theme_color_override("font_disabled_color", Color(Desk.PAPER, 0.45))
	h.add_child(q.button)
	return q


func _press(q: Dictionary) -> void:
	if q.do.is_valid():
		q.do.call()
		refresh()


func works() -> Works:
	return game.sim.works


# ---------------------------------------------------------------- opening and clicking
func toggle() -> void:
	if visible:
		shut()
	elif game.mode == "area" and not game.zooming:
		visible = true
		spot = -1
		want = ""
		desk.rules_box.visible = false
		desk.capital.visible = false
		desk.placing = false
		game.scenes.cells.open = false
		game.scenes.box.visible = false
		# far enough up to see every spot, to the left of this panel
		_came = [game.focus, game.height_to]
		var over: Array = OVERVIEW[game.here]
		game.height_to = maxf(game.height_to, over[1])
		game.focus = over[0] + Vector2(cos(game.turn_), sin(game.turn_)) * 30.0
		refresh()


func shut() -> void:
	if visible and _came and game.mode == "area" and not game.zooming:  # back to what you were looking at
		game.focus = _came[0]
		game.height_to = _came[1]
	_came = []
	visible = false
	spot = -1
	want = ""


## One step back: from a spot to the list, from the list to the area.
func step_back() -> void:
	if spot >= 0 or want:
		spot = -1
		want = ""
		refresh()
	else:
		shut()


## What the circle on a free spot stands for.
func item() -> String:
	return want if want else "tower"


## A click on the area while the panel is open.
func click(p: Vector2) -> void:
	var i: int = game.yard.spot_at(p)
	if i < 0 and spot < 0:
		return
	spot = i
	refresh()


func tick() -> void:
	if not visible:
		return
	# one panel at a time on this side
	if game.mode != "area" or game.zooming or desk.rules_box.visible or desk.capital.visible or game.scenes.cells.open:
		shut()
		return
	game.scenes.box.visible = false


# ---------------------------------------------------------------- what it says
static func cash(n: int, sign_ := false) -> String:
	return "%s$%dk" % ["-" if n < 0 else ("+" if sign_ else ""), absi(n)]


## What a purchase does to tomorrow, or why it cannot be made: [text, color].
func _after(no: String, cost: int, more := 0) -> Array:
	if no:
		return [no, Desk.RED]
	var b: Border = game.sim
	if more:
		var over := b.stakes.income(b) - b.stakes.daily_cost()
		return ["%s every day from your daily money: %s a day left, not %s" % [cash(more), cash(over - more, true), cash(over, true)], Desk.RED]
	var next := works().fund_a_day() + floori(works().fund)
	return ["Fund tomorrow: %s instead of %s" % [cash(next - cost), cash(next)], DIM]


func refresh() -> void:
	if not visible or not game.here:
		return
	var b: Border = game.sim
	var s := b.stakes
	var k: String = game.here
	var w := works()
	var built := w.on_spot(k, spot)
	title.text = "Build in %s" % Border.NAMES[k] if spot < 0 else ("Spot %s, free" % Works.LETTERS[spot] if not built else "Spot %s" % Works.LETTERS[spot])
	back.visible = spot >= 0 or want != ""
	var over := s.income(b) - s.daily_cost()
	var hired: int = w.upkeep()
	var say := [cash(floori(w.fund)), cash(w.fund_a_day(), true), cash(ceili(s.money)), "%s  %s" % [cash(s.income(b), true), cash(-s.daily_cost())], cash(over, true)]
	for i in say.size():
		sum_values[i].text = say[i]
	(sums.get_child(6) as Label).text = "In and out every day" if not hired else "In and out, %s for hires" % cash(hired)
	sum_values[0].add_theme_color_override("font_color", Desk.AMBER)
	sum_values[4].add_theme_color_override("font_color", Desk.RED if over < 0 else Desk.TEAL)
	var list := []  # [name, price, does, [note, color], button, allowed, what it does]
	hint.text = ""
	if built:
		list = _built(k, built)
	elif spot >= 0:
		for it: String in ([want] if want else ["tower", "mast"]):
			var no := w.why_not(b, k, it, spot)
			list.append(_offer(it, no, "Build here", func() -> void: _buy(k, it)))
		var air := w.weather_line(b, k, 1) if item() == "tower" else ""
		hint.text = Works.SPOTS[k][spot].say + (" %s." % air if air else "")
	else:
		if want:
			hint.text = "Click a marked spot on the ground for the %s." % Works.ITEMS[want].name.to_lower()
		for it: String in Works.ITEMS:
			var no := w.why_not(b, k, it)
			var act := func() -> void: w.buy(b, k, it)
			var text := "Hire" if Works.ITEMS[it].at == "crew" else "Build"
			if Works.ITEMS[it].at == "spot":
				text = "Pick a spot"
				act = func() -> void: want = "" if want == it else it
			list.append(_offer(it, no, text, act))
	for i in ROWS:
		var q := rows[i]
		q.box.visible = i < list.size()
		if i >= list.size():
			continue
		var l: Array = list[i]
		q.name.text = l[0]
		q.price.text = l[1]
		q.does.text = l[2]
		q.note.text = l[3][0]
		q.note.visible = l[3][0] != ""
		q.note.add_theme_color_override("font_color", l[3][1])
		q.button.text = l[4]
		q.button.visible = l[4] != ""
		q.button.disabled = not l[5]
		q.do = l[6]
		desk._style(q.button, l[5] and (spot >= 0 and l[4] != "Take down" or l[7]))
	hint.visible = hint.text != ""
	_people(k)
	reset_size()


func _offer(it: String, no: String, text: String, act: Callable) -> Array:
	var w := works()
	var more := w.a_day(it)
	return [Works.ITEMS[it].name, "%s%s" % [cash(w.price(it)), " + %s a day" % cash(more) if more else ""], Works.level_of(it, 1).does, _after(no, w.price(it), more), text, no == "", act, want == it]


func _buy(k: String, it: String) -> void:
	if works().buy(game.sim, k, it, spot):
		want = ""


## What stands on this spot, what it can become, and taking it down.
func _built(k: String, q: Works.Thing) -> Array:
	var w := works()
	var b: Border = game.sim
	var name_: String = Works.ITEMS[q.item].name
	var out := []
	var no_do := Callable()
	if q.level:
		var l := Works.level_of(q.item, q.level)
		out.append([name_, "Level %d of %d" % [q.level, Works.most_levels(q.item)] if Works.most_levels(q.item) > 1 else "", "%s. %s" % [l.name, l.does], [w.weather_line(b, k, q.level) if q.item == "tower" else "", Desk.AMBER], "", false, no_do, false])
	if q.working():
		var l := Works.level_of(q.item, q.level + 1)
		out.append([l.name if q.level else name_, "", l.does, ["The crew is at work: ready in %s." % Yard.hours(q.left), Desk.AMBER], "", false, no_do, false])
	elif q.level < Works.most_levels(q.item):
		var l := Works.level_of(q.item, q.level + 1)
		var cost := w.price(q.item, q.level + 1)
		var no := w.why_not_better(b, k, q)
		out.append(["Next: " + l.name.to_lower(), cash(cost), l.does, _after(no, cost), "Upgrade", no == "", func() -> void: w.better(b, k, q), false])
	out.append(["Take it down", cash(w.worth(q), true), "Half of what you paid goes back into the fund.", ["", DIM], "Take down", true, func() -> void: w.remove(b, k, q), false])
	return out


func _people(k: String) -> void:
	var w := works()
	var b: Border = game.sim
	var list := []
	for g: Border.Agent in w.hired(b, k):
		var no := w.why_stay(b, g)
		list.append(["%-10s %s" % [g.name, Desk.TASKS.get(g.task, "") if not no else no.to_lower()], no == "", func() -> void: w.let_go(b, k, g)])
	for who: Dictionary in w.coming[k]:
		list.append(["%-10s here in %s" % [who.name, Yard.hours(who.left)], false, Callable()])
	var open := spot < 0 and want == ""  # there is no room for them below while you look for a spot
	crew_title.visible = open and not list.is_empty()
	for i in SMALL:
		var q := small[i]
		q.box.visible = open and i < list.size()
		if not q.box.visible:
			continue
		q.text.text = list[i][0]
		q.do = list[i][2]
		q.button.visible = list[i][2].is_valid()
		q.button.disabled = not list[i][1]
		q.button.modulate.a = 1.0 if list[i][1] else 0.4


# ---------------------------------------------------------------- for pictures and tests
## what is build:<setup>[:<shop state>]. Setups are joined with +, each an item, a spot letter (X for none) and a level:
## towerD3, mastB1, laneX1, agentX1, and siteD1 for a tower that is half built.
## Shop states: shop, spotA to spotF, want (looking for a tower spot), poor (hardly any money).
## spotted, with the panel closed: two people are going around the gate.
func stage(what: String) -> void:
	var b: Border = game.sim
	var k: String = game.here
	var q := what.split(":")
	var had := works().fund
	works().things[k].clear()  # each picture sets the area up afresh
	shut()
	for one in q[1].split("+"):
		if one == "none" or one == "":
			continue
		var level := int(one.right(1))
		var letter := one.substr(one.length() - 2, 1)
		var it := one.left(one.length() - 2)
		works().fund = 999.0
		works().buy(b, k, "tower" if it == "site" else it, Works.LETTERS.find(letter) if letter != "X" else -1)
		if it == "agent":
			works().coming[k][-1].left = 0.0
		else:
			var t: Works.Thing = works().things[k][-1]
			t.level = maxi(0, level - 1) if it == "site" else level
			t.left = t.whole * 0.4 if it == "site" else 0.0
	works().fund = had
	b.tick(0.1)
	if q.size() > 2 and q[2] == "spotted":
		for i in 2:  # one in the picture and one far along the fence
			var g: Border.Group = b.areas[k].line()[i]
			g.state = "runner"
			g.pos = [Vector2(18, 30), Vector2(6, 62)][i]
			g.path = [Vector2(0, g.pos.y), Vector2(-24, g.pos.y + 6)] as Array[Vector2]
	elif q.size() > 2:
		toggle()
		if q[2].begins_with("spot"):
			spot = Works.LETTERS.find(q[2].right(1))
		elif q[2] == "want":
			want = "tower"
		elif q[2] == "poor":
			works().fund = 12.0
		refresh()


## Through the panel with its own buttons, the way a player would.
func selftest(check: Callable, run: Callable) -> void:
	await game.enter("tx")
	run.call(40)
	var b: Border = game.sim
	works().fund = 400.0
	var daily := b.stakes.money
	game._key(KEY_B, true)
	run.call(5)
	check.call(visible and rows[0].name.text == "Camera tower" and "$60k" in rows[0].price.text, "B opens the build panel with prices")
	rows[0].button.pressed.emit()
	check.call(want == "tower" and hint.visible, "a tower asks for a spot")
	var at: Vector2 = game.yard._screen(Works.spot_at("tx", 3), 0.3)
	click(at)
	check.call(spot == 3, "clicking the ground picks spot D (%d)" % spot)
	rows[0].button.pressed.emit()
	check.call(works().on_spot("tx", 3) != null and works().fund == 340.0 and daily - b.stakes.money < 3.0, "building takes its price from the fund, not from the daily money")
	run.call(5)
	check.call(game.yard.stood.size() == 1 and works().on_spot("tx", 3).working(), "a building site stands there")
	run.call(2700)
	check.call(works().has("tx", "tower") == 1 and "head" in game.yard.stood.values()[0], "and then the tower")
	click(game.yard._screen(Works.spot_at("tx", 3), 0.3))
	refresh()
	check.call(rows[1].button.text == "Upgrade" and not rows[1].button.disabled, "it can be upgraded")
	rows[1].button.pressed.emit()
	check.call(works().on_spot("tx", 3).working(), "the upgrade starts")
	game._key(KEY_ESCAPE, true)
	check.call(visible and spot < 0, "Esc goes back to the list")
	rows[3].button.pressed.emit()
	run.call(1500)
	var who := works().hired(b, "tx")
	check.call(who.size() == 1 and game.folk.body_of(who[0]) != null, "someone you hire turns up with a body")
	check.call(desk.crew_rows.get_child_count() == 6 and who[0].name in desk.crew_rows.get_child(5).text, "and is in the list of agents")
	game._key(KEY_ESCAPE, true)
	check.call(not visible, "Esc again closes it")
	desk.picked = who[0]
	game._key(KEY_E, true)
	run.call(30)
	check.call(game.mode == "ground" and b.driven == who[0], "you can step into their boots")
	game.rise()
	run.call(30)
	game._key(KEY_B, true)
	run.call(5)
	for i in 60:  # they may be busy with someone, and nobody is let go in the middle of that
		if works().why_stay(b, who[0]) == "":
			break
		run.call(20)
	check.call(works().why_stay(b, who[0]) == "" and not small[0].button.disabled, "they can be let go")
	works().let_go(b, "tx", who[0])
	run.call(5)
	check.call(works().hired(b, "tx").is_empty() and desk.crew_rows.get_child_count() == 5, "and are off the list")
	shut()
	game.begin(Mode.FIRST)
	run.call(30)
	await game.enter("tx")
	run.call(40)
	check.call(works().things.tx.is_empty() and game.yard.stood.is_empty(), "a new shift starts with nothing built")
	game.go_map()
	run.call(30)
