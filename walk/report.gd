class_name Report
extends CanvasLayer
## The end of a day: what happened in each area, and what your decisions led to. The border waits while you read.
## The same sheet closes a career, with every day of it.

const COLS := [["in", "Let in"], ["process", "Processed"], ["back", "Turned back"], ["caught", "Stopped"], ["slipped", "Got past"], ["helped", "Helped"], ["rescued", "Rescued"], ["down", "Collapsed"]]

var game: Node3D
var box: PanelContainer
var page: ScrollContainer
var rows: VBoxContainer
var foot: VBoxContainer


func build(g: Node3D) -> void:
	game = g
	layer = 4
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.01, 0.02, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(mid)
	box = game.desk._box(0.96)
	mid.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	box.add_child(col)
	page = ScrollContainer.new()
	page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(page)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	rows.custom_minimum_size = Vector2(980, 0)
	rows.minimum_size_changed.connect(_fit)
	page.add_child(rows)
	foot = VBoxContainer.new()  # the button is always on the screen, however much there is to tell
	col.add_child(foot)


## As tall as the text, and on a very full day as tall as the screen, with the rest to scroll to.
func _fit() -> void:
	var need := rows.get_combined_minimum_size()
	var room := game.get_viewport().get_visible_rect().size.y - 104.0
	page.custom_minimum_size = Vector2(need.x + (14.0 if need.y > room else 0.0), minf(need.y, room))
	box.reset_size()


func open(r: Dictionary) -> void:
	_clear()
	var books: Dictionary = r.books
	rows.add_child(game.desk._title("Day %d of %d is over, %s mode" % [r.day, Stakes.TERM, game.sim.level.name.to_lower()], 28))
	rows.add_child(_line(_verdict(r), 17))
	var trust := HBoxContainer.new()
	trust.add_theme_constant_override("separation", 40)
	rows.add_child(trust)
	for q in [["public", "The public"], ["washington", "Washington"]]:
		var d: int = roundi(r[q[0]][1]) - roundi(r[q[0]][0])
		trust.add_child(_line("%s: %d, %s" % [q[1], roundi(r[q[0]][1]), "the same as this morning" if d == 0 else "%s %d since this morning" % ["up" if d > 0 else "down", absi(d)]], 16,
			Desk.TEAL if d > 0 else (Desk.RED if d < -4 else Desk.PAPER)))
	var how: String = books.result
	rows.add_child(_wrap("Order: %s %s" % [books.order, "Not kept. Washington -%d." % books.trust if how == "broken" else "%s. Washington +%d%s." % ["Kept" if how == "kept" else "Broken, and made up for", books.trust, " and $%dk" % books.bonus if books.bonus else ""]], 15,
		{"kept": Desk.TEAL, "half": Desk.AMBER, "broken": Color(1.0, 0.72, 0.64)}[how]))
	var head: Array = COLS.map(func(c: Array) -> String: return c[1]) + ["Towns"]
	var g := _table(head)
	for k: String in Border.AREAS:
		g.add_child(_line(Border.NAMES[k], 16, Desk.AMBER))
		for c in COLS:
			var n: int = r.count[k][c[0]]
			_cell(g, str(n), Desk.RED if n and c[0] in ["slipped", "down"] else Desk.PAPER)
		var p: int = books.towns[k]
		_cell(g, str(p), Desk.RED if p >= Stakes.OVERWHELMED else (Desk.AMBER if p >= Stakes.STRAINED else Desk.TEAL))
	var scenes: Dictionary = r.get("trouble", {})
	if scenes.get("scenes", 0) or scenes.get("jailed", 0) or scenes.get("wrong", 0):
		rows.add_child(_wrap(Trouble.summary(scenes), 15, Color(1.0, 0.72, 0.64) if scenes.much or scenes.little or scenes.wrong else Desk.PAPER))
	rows.add_child(_line("Money: $%dk was left this evening.  This morning's pay from Washington: $%dk." % [books.money, game.sim.stakes.income(game.sim)], 15))
	var w: Works = game.sim.works
	if game.sim.stakes.over.is_empty():
		rows.add_child(_line("Building fund: %s$%dk more this morning, so $%dk to build and hire with." % ["$%dk spent.  " % books.built if books.built > 0 else "", w.fund_a_day(), w.fund], 15))
	if r.has("papers"):
		rows.add_child(_wrap(Papers.summary(r.papers), 15))
		rows.add_child(_wrap(Papers.accuracy(r.papers), 15, Desk.TEAL if r.papers.get("bonus", 0) else Desk.PAPER))
	for k: String in Border.AREAS:
		if books.strain[k]:
			rows.add_child(_wrap("%s's towns were overwhelmed this evening: %d of %d in a row." % [Border.NAMES[k], books.strain[k], Stakes.STRAIN_DAYS], 16, Desk.RED))
	if r.has("waves"):
		if r.waves.today:
			rows.add_child(game.desk._title("Groups that came today", 17))
		_columns(Waves.summary(r.waves.today).split("\n"))
	var sea := {"boats": 0, "guard": 0, "care": 0}
	for k in r.count:
		for c in sea:
			sea[c] += r.count[k][c]
	if sea.boats or sea.guard or sea.care:
		rows.add_child(_wrap("At sea: %s.%s%s" % [_n(sea.boats, "boat"), " The Coast Guard had to fetch %s of people." % _n(sea.guard, "group") if sea.guard else "", " %s safe with a care worker." % _n(sea.care, "child", "children") if sea.care else ""], 15))
	# the worst of the day's reports, in the order they came
	var said: Array = books.reports.duplicate()
	while said.size() > 2:
		var at := 0
		for i in said.size():
			if said[i].tone > said[at].tone:
				at = i
		said.remove_at(at)
	if said:
		rows.add_child(game.desk._title("Reports", 17))
		for q: Dictionary in said:
			rows.add_child(_wrap("%s%s: %s" % [q.from, ", " + Border.NAMES[q.area] if q.area else "", q.text], 14, Desk.PAPER if q.tone >= 0 else Color(1.0, 0.72, 0.64)))
	var led: Array = r.led.slice(0, 2 if said.size() > 1 else 3)
	if led:
		rows.add_child(game.desk._title("What it led to", 17))
		for q: Dictionary in led:
			rows.add_child(_wrap("%s%s%s" % [Border.NAMES[q.area] + ": " if q.area else "", q.text, "  (%d times)" % q.n if q.n > 1 else ""], 14, Desk.PAPER if q.tone > 0 else Color(1.0, 0.72, 0.64)))
	var ahead: Array = r.get("waves", {}).get("tomorrow", [])
	rows.add_child(game.desk._title("Tomorrow: " + Waves.count_text(ahead.size()), 17))
	if ahead:
		_columns(ahead)
		if r.day < 4 and Border.AREAS.any(func(k: String) -> bool: return not game.sim.waves.watched.get(k, false)):
			rows.add_child(_line("Where a camera tower stands, you also learn how many come and which way.", 14, Desk.TEAL))
	rows.add_child(_wrap(game.sim.weather.forecast(r.day + 1), 14))
	_end_with("Start day %d" % (r.day + 1), close)


## The career is over: why, every day of it, and a fresh start.
func open_end() -> void:
	if visible and rows.has_meta("end"):
		return
	_clear()
	rows.set_meta("end", true)
	var over: Dictionary = game.sim.stakes.over
	var history: Array = game.sim.stakes.history
	rows.add_child(game.desk._title(over.title, 30))
	rows.add_child(_wrap(over.why, 17, Desk.PAPER if over.good else Color(1.0, 0.72, 0.64)))
	rows.add_child(_line("In the job %d %s, %s mode.  Trust when it ended: the public %d, Washington %d." % [game.sim.day, "day" if game.sim.day == 1 else "days", game.sim.level.name.to_lower(),roundi(game.sim.public), roundi(game.sim.washington)], 16))
	if history:
		var g := _table(["Public", "Washington", "Order", "California", "Texas", "Florida"], "Evening")
		for h: Dictionary in history:
			g.add_child(_line("Day %d" % h.day, 16, Desk.AMBER))
			_cell(g, str(h.public), Desk.PAPER)
			_cell(g, str(h.washington), Desk.PAPER)
			_cell(g, {"kept": "kept", "half": "made up for", "broken": "not kept"}[h.result], {"kept": Desk.TEAL, "half": Desk.AMBER, "broken": Desk.PAPER}[h.result], 15)
			for k: String in Border.AREAS:
				var p: int = h.towns[k]
				_cell(g, str(p), Desk.RED if p >= Stakes.OVERWHELMED else (Desk.AMBER if p >= Stakes.STRAINED else Desk.TEAL))
		rows.add_child(_line("The last three columns are how hard pressed each state's towns were: from %d strained, from %d overwhelmed." % [Stakes.STRAINED, Stakes.OVERWHELMED], 13, Color(Desk.PAPER, 0.65)))
	# the whole career in one line, the day under way included
	var sum := {}
	for k: String in Border.AREAS:
		for c: String in game.sim.areas[k].count:
			sum[c] = sum.get(c, 0) + game.sim.areas[k].count[c]
	rows.add_child(_wrap("All told: %d let in, %d sent to processing, %d turned back, %d got past the fence, %d given help, %d collapsed, %d brought in from the sea. %s went to a care worker." % [sum["in"], sum.process, sum.back, sum.slipped, sum.helped, sum.down, sum.rescued, _n(sum.care, "child", "children").capitalize()], 16))
	_end_with("Start again", game.restart)


func _n(n: int, one: String, many := "") -> String:
	return "%s %s" % ["no" if n == 0 else str(n), one if n == 1 else (many if many else one + "s")]


func _clear() -> void:
	rows.remove_meta("end")
	page.scroll_vertical = 0
	for all: Node in [rows, foot]:
		for c in all.get_children():
			all.remove_child(c)
			c.queue_free()


func _table(head: Array, first := "") -> GridContainer:
	var g := GridContainer.new()
	g.columns = head.size() + 1
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 6)
	rows.add_child(g)
	g.add_child(_line(first, 14, Color(Desk.PAPER, 0.7)))
	for c: String in head:
		_cell(g, c, Color(Desk.PAPER, 0.7), 14)
	return g


func _cell(g: GridContainer, s: String, tone: Color, size := 17) -> void:
	var l := _line(s, size, tone)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.add_child(l)


func _wrap(s: String, size: int, tone := Desk.PAPER) -> Label:
	var l := _line(s, size, tone)
	l.custom_minimum_size = Vector2(980, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A few lines below each other, or in two columns when there are many: the day's report has to fit on the screen.
func _columns(lines: Array) -> void:
	if lines.size() < 4:
		rows.add_child(_wrap("\n".join(lines), 15))
		return
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 2)
	rows.add_child(g)
	for s: String in lines:
		var l := _line(s, 15)
		l.custom_minimum_size = Vector2(480, 0)
		g.add_child(l)


func _end_with(text: String, f: Callable) -> void:
	var b: Button = game.desk._button(text, f, 18)
	game.desk._style(b, true)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(0, 46)
	foot.add_child(b)
	visible = true
	game.hush(true)
	game.set_mouse()


func close() -> void:
	visible = false
	game.sim.report = {}
	game.hush(false)
	game.set_mouse()


func _line(s: String, size: int, tone := Desk.PAPER) -> Label:
	var l: Label = game.hud.label(size, tone)
	l.text = s
	return l


## One sentence that says how the day went.
func _verdict(r: Dictionary) -> String:
	var past := 0
	var down := 0
	for k in r.count:
		past += r.count[k].slipped
		down += r.count[k].down
	var p: float = r.public[1] - r.public[0]
	var w: float = r.washington[1] - r.washington[0]
	if down > 6:
		return "Too many people collapsed while they waited."
	if p < -4 and w < -4:
		return "Nobody is happy with you tonight."
	if past > 14:
		return "The fence leaked all day, and Washington noticed."
	if p < -4:
		return "Washington got what it wanted. The public did not."
	if w < -4:
		return "People felt treated fairly. Washington wants more control."
	if p > 4 and w > 4:
		return "A good day. People were treated well and the line was held."
	return "An ordinary day at the border."
