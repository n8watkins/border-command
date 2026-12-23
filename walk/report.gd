class_name Report
extends CanvasLayer
## The end of a day: what happened in each area, and what your decisions led to. The border waits while you read.

const COLS := [["in", "Let in"], ["process", "Processed"], ["back", "Turned back"], ["caught", "Stopped"], ["slipped", "Got past"], ["helped", "Helped"], ["down", "Collapsed"]]

var game: Node3D
var box: PanelContainer
var rows: VBoxContainer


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
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	rows.custom_minimum_size = Vector2(860, 0)
	box.add_child(rows)


func open(r: Dictionary) -> void:
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	rows.add_child(game.desk._title("Day %d is over" % r.day, 28))
	rows.add_child(_line(_verdict(r), 17))
	for q in [["public", "The public"], ["washington", "Washington"]]:
		var d: int = roundi(r[q[0]][1]) - roundi(r[q[0]][0])
		rows.add_child(_line("%s: %d, %s" % [q[1], roundi(r[q[0]][1]), "the same as this morning" if d == 0 else "%s %d since this morning" % ["up" if d > 0 else "down", absi(d)]], 16,
			Desk.TEAL if d > 0 else (Desk.RED if d < -4 else Desk.PAPER)))
	var g := GridContainer.new()
	g.columns = COLS.size() + 1
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 8)
	rows.add_child(g)
	g.add_child(_line("", 14))
	for c in COLS:
		g.add_child(_line(c[1], 14, Color(Desk.PAPER, 0.7)))
	for k: String in Border.AREAS:
		g.add_child(_line(Border.NAMES[k], 16, Desk.AMBER))
		for c in COLS:
			var n: int = r.count[k][c[0]]
			var l := _line(str(n), 18, Desk.RED if n and c[0] in ["slipped", "down"] else Desk.PAPER)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			g.add_child(l)
	if r.led:
		rows.add_child(game.desk._title("What it led to", 17))
		for q: Dictionary in r.led:
			var l := _line("%s%s%s" % [Border.NAMES[q.area] + ": " if q.area else "", q.text, "  (%d times)" % q.n if q.n > 1 else ""], 15, Desk.PAPER if q.tone > 0 else Color(1.0, 0.72, 0.64))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rows.add_child(l)
	var b: Button = game.desk._button("Start day %d" % (r.day + 1), close, 18)
	game.desk._style(b, true)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(0, 46)
	rows.add_child(b)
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
	if down > 2:
		return "Too many people collapsed while they waited."
	if p < -4 and w < -4:
		return "Nobody is happy with you tonight."
	if past > 8:
		return "The fence leaked all day, and Washington noticed."
	if p < -4:
		return "Washington got what it wanted. The public did not."
	if w < -4:
		return "People felt treated fairly. Washington wants more control."
	if p > 4 and w > 4:
		return "A good day. People were treated well and the line was held."
	return "An ordinary day at the border."
