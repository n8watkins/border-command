class_name Strip
extends Control
## What is coming today, along the top: one card for each group of arrivals. Also where the next one comes on the map,
## what the lit ways on the ground mean, and the line that greets you on the first morning. The plan itself is in waves.gd.

const Y := 103.0  # under the top bar, above Desk.TOP
const TALL := 40.0
const LEFT := 118.0
const SIDE := 24.0
const DONE := Color(0.62, 0.63, 0.60)

var game: Node3D
var font: Font
var bar: Control
var brief: PanelContainer
var brief_text: Label
var brief_go: Button
var read := false  # you have seen the first morning's line
var _slow := 0.0
var _shine := {}  # wave id -> until when its card shines, because it went well


func build(g: Node3D) -> void:
	game = g
	font = game.hud.font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar = Control.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = SIDE
	bar.offset_right = -SIDE
	bar.offset_top = Y
	bar.offset_bottom = Y + TALL
	add_child(bar)
	bar.draw.connect(_draw_bar)
	bar.gui_input.connect(_clicked)
	_brief()


func reset() -> void:
	read = false
	_shine.clear()


## A group has been looked after: its card shines for a moment when that went well.
func over(w: Waves.Wave) -> void:
	if w.result.well:
		_shine[w.id] = game.clock + 8.0


# ---------------------------------------------------------------- the first morning
func _brief() -> void:
	brief = game.desk._box(0.92)
	add_child(brief)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	brief.add_child(row)
	brief_text = game.hud.label(15)
	brief_text.custom_minimum_size = Vector2(560, 0)
	brief_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(brief_text)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	row.add_child(col)
	brief_go = game.desk._button("", func() -> void: game.enter(game.sim.waves.today[0].area))
	game.desk._style(brief_go, true)
	col.add_child(brief_go)
	col.add_child(game.desk._button("Got it", func() -> void: read = true))


## What you are doing, how you can lose, and what to do first.
func brief_words(w: Waves.Wave) -> String:
	var k: Dictionary = game.sim.waves.known(w)
	return "Keep three gates running for %d days. You lose if the public or Washington stops trusting you, or if a state's towns cannot cope. First: a small group reaches %s at %s%s. Tell two agents there to watch the fence, and press B to build a camera tower for the nights to come." % [
		Stakes.TERM, Waves.PLACE[k.area], "" if k.called else "about ", Waves.clock_text(k.hour)]


func _brief_tick() -> void:
	var sim: Border = game.sim
	var desk: Desk = game.desk
	var w: Waves.Wave = sim.waves.today[0] if sim.day == 1 and sim.waves.today else null
	# from above it goes when the chief calls: from then on you need to see the ground
	brief.visible = w != null and (w.stage == "planned" or w.stage == "called" and game.mode == "map") and not read and game.mode != "ground" and not game.zooming \
		and not desk.capital.visible and not desk.ask.visible and not desk.choice.visible and not (game.mode == "map" and desk.rules_box.visible)
	if not brief.visible:
		return
	brief_text.text = brief_words(w)
	brief_go.text = "Go to %s" % Waves.PLACE[w.area]
	brief_go.visible = game.mode == "map" or game.here != w.area
	brief.reset_size()
	# clear of the radio on the map, and of the order list and the areas' buttons from above
	brief.position = Vector2(670, Desk.TOP) if game.mode == "map" else Vector2(desk.side.position.x + desk.side.size.x + 14, Desk.TOP + 64)


# ---------------------------------------------------------------- every frame
func tick(dt: float) -> void:
	visible = game.mode != "ground" and not game.zooming
	if not visible:
		return
	_brief_tick()
	_slow -= dt
	bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _at(bar.get_local_mouse_position()) else Control.CURSOR_ARROW
	queue_redraw()
	if _slow <= 0:
		_slow = 0.1
		bar.queue_redraw()


## One line for when you are on the ground and the strip is out of sight.
func line() -> String:
	var w: Waves.Wave = game.sim.waves.next()
	if not w:
		return ""
	var k: Dictionary = game.sim.waves.known(w)
	if w.stage == "coming":
		return "Arriving now in %s: %d people" % [Border.NAMES[w.area], k.people]
	return "Next: %s at %s%s%s" % [Border.NAMES[w.area], "" if k.called else "about ", Waves.clock_text(k.hour), ", %d people" % k.people if k.seen else ""]


# ---------------------------------------------------------------- the strip
func _card(i: int) -> Rect2:
	var n := maxi(3, game.sim.waves.today.size())  # so one card alone does not fill the whole width
	var wide := maxf(60.0, (bar.size.x - LEFT + 6.0) / n)
	return Rect2(LEFT + i * wide, 0, wide - 6.0, TALL)


func _at(p: Vector2) -> Waves.Wave:
	for i in game.sim.waves.today.size():
		if _card(i).has_point(p):
			return game.sim.waves.today[i]
	return null


func _clicked(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var w := _at(e.position)
		if w and not (game.mode == "area" and game.here == w.area):
			game.enter(w.area)


## The two rows of a card: [when and where, who], and how far along it is, 0 to 1.
func words(w: Waves.Wave) -> Array:
	var k: Dictionary = game.sim.waves.known(w)
	var name_: String = Border.NAMES[w.area]
	var when := ("" if k.called else "about ") + Waves.clock_text(k.hour)
	match w.stage:
		"done":
			var r := w.result
			if r.well:
				return ["%s  %s" % [when, name_], "Went well  Public up", 1.0]
			return ["%s  %s" % [when, name_], "%d of %d in time" % [r.in_time, r.people] if r.people else "Over", 1.0]
		"coming", "here":
			var p: Dictionary = game.sim.waves.progress(w)
			return ["Now  %s" % name_, "%d of %d answered" % [p.answered, p.people], float(p.answered) / maxf(1.0, p.people)]
	if not k.seen:
		return ["%s  %s" % [when, name_], "Size unknown", 0.0]
	var kinds: String = Waves.SHORT[k.kind[0]]
	if k.kind.size() > 1 and game.sim.waves.today.size() < 5:  # six cards leave room for one word
		kinds += ", " + Waves.SHORT[k.kind[1]]
	return ["%s  %s" % [when, name_], "%d  %s" % [k.people, kinds], 0.0]


func _draw_bar() -> void:
	var sim: Border = game.sim
	bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(Desk.INK, 0.90))
	bar.draw_string(font, Vector2(16, 17), "Arrivals", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Desk.AMBER)
	bar.draw_string(font, Vector2(16, 33), "today", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Desk.AMBER)
	var ahead := sim.waves.next()
	for i in sim.waves.today.size():
		var w: Waves.Wave = sim.waves.today[i]
		var r := _card(i).grow_individual(0, -3, 0, -3)
		var q := words(w)
		var live: bool = w.stage in ["coming", "here"]
		var over_ := w.stage == "done"
		var tone := Desk.TEAL if live or over_ and w.result.well else (DONE if over_ else Desk.AMBER)
		bar.draw_rect(r, Color(1, 1, 1, 0.06))
		if live:
			bar.draw_rect(Rect2(r.position, Vector2(r.size.x * q[2], r.size.y)), Color(Desk.TEAL, 0.22))
		if _shine.get(w.id, 0.0) > game.clock:
			bar.draw_rect(r, Color(Desk.TEAL, 0.25 + 0.2 * sin(game.clock * 5.0)))
		bar.draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Color(tone, 1.0 if not over_ or w.result.well else 0.5))
		if w == ahead and not over_:
			var beat := 0.75 + 0.25 * sin(game.clock * 4.0) if w.stage == "called" else 0.7
			bar.draw_rect(r, Color(tone, beat), false, 1.5)
		var x := r.position.x + 13
		var room := r.size.x - 20
		var here_: bool = game.mode == "area" and game.here == w.area
		bar.draw_string(font, Vector2(x, r.position.y + 14), q[0], HORIZONTAL_ALIGNMENT_LEFT, room, 13, DONE if over_ else (Desk.AMBER if here_ or w == ahead else Desk.PAPER))
		if w.stage in ["planned", "called"] and sim.waves.known(w).seen:  # a figure for each size: small, big, very big
			for n in {"small": 1, "big": 2, "very big": 3}[Waves.size_name(w)]:
				_figure(Vector2(x + 4 + n * 9, r.position.y + 25), Desk.PAPER)
			x += 34
			room -= 34
		bar.draw_string(font, Vector2(x, r.position.y + 30), q[1], HORIZONTAL_ALIGNMENT_LEFT, room, 13, tone if over_ else Desk.PAPER)


func _figure(p: Vector2, c: Color) -> void:
	bar.draw_circle(p + Vector2(0, -4), 2.3, c, true, -1, true)
	bar.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 6), p + Vector2(-2.4, 0), p + Vector2(0, -1.4), p + Vector2(2.4, 0), p + Vector2(3, 6)]), c)


# ---------------------------------------------------------------- on the map, and over the ground
func _draw() -> void:
	if not game or not game.sim:
		return
	if game.mode == "map":
		if not game.desk.capital.visible:
			_draw_next()
	elif game.mode == "area":
		_draw_ways()


## The area where the next group comes stands out on the map.
func _draw_next() -> void:
	var w: Waves.Wave = game.sim.waves.next()
	if not w:
		return
	var k: Dictionary = game.sim.waves.known(w)
	var p: Vector2 = game.desk.pin(w.area)
	draw_arc(p, 30.0 + 2.0 * sin(game.clock * 3.0), 0, TAU, 48, Color(Desk.AMBER, 0.9), 2.0, true)
	var s := "Arriving now: %d people" % k.people if w.stage == "coming" else "Next: %s%s%s" % ["" if k.called else "about ", Waves.clock_text(k.hour), ", %d people" % k.people if k.seen else ""]
	var wide := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20
	# clear of each area's card and of the names on the map
	var at: Vector2 = {"ca": Vector2(42, -13), "tx": Vector2(-wide / 2, -64), "fl": Vector2(-24, -66)}[w.area]
	at = (p + at).clamp(Vector2(SIDE, Desk.TOP), get_viewport_rect().size - Vector2(wide + SIDE, 60))
	draw_rect(Rect2(at, Vector2(wide, 27)), Color(Desk.AMBER, 0.95))
	draw_string(font, at + Vector2(10, 19), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Desk.INK)


## What the lit ways mean: how many come to the gate, and where some may go around it.
func _draw_ways() -> void:
	var w: Waves.Wave = game.sim.waves.announced(game.here)
	if not w:
		return
	var k: Dictionary = game.sim.waves.known(w)
	var gate := "To the gate: %d" % (k.people - k.around)
	if k.around:
		var way := Routes.around(w)
		# the first place along the way that is in sight, else it is said at the gate
		if not [0.4, 0.7, 0.1, 1.0].any(func(f: float) -> bool: return _label(way[1].lerp(way[2], f), "May go around: %d" % k.around, Desk.AMBER)):
			gate += "   Around it, %s: %d" % [Waves.side_text(w), k.around]
	_label(Vector2(24.0, -3.4), gate, Desk.TEAL)


func _label(uv: Vector2, s: String, c: Color) -> bool:
	var at: Vector3 = game.world.at(uv.x, uv.y) + Vector3(0, 0.4, 0)
	if game.cam.is_position_behind(at):
		return false
	var size_ := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var r := Rect2(game.cam.unproject_position(at) - Vector2(size_.x / 2 + 8, 11), Vector2(size_.x + 16, 22))
	var desk: Desk = game.desk
	for box: Control in [desk.side, desk.get_node("others"), game.scenes.box, brief, desk.news_box, game.hud.radio, desk.ask, desk.choice, desk.help, desk.capital, desk.rules_box]:
		if box.visible and r.intersects(box.get_global_rect()):
			return false  # not over the words of an open panel
	if not Rect2(Vector2(SIDE, Desk.TOP), size - Vector2(2 * SIDE, Desk.TOP + 46)).encloses(r):
		return false
	draw_rect(r, Color(Desk.INK, 0.78))
	draw_string(font, r.position + Vector2(8, 16), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
	return true
