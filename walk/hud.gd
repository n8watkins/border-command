class_name Hud
extends CanvasLayer
## What you see at eye level: camera stamp, captions, the talk choices, the order wheel. Also the radio card and the pause menu.

const AMBER := Color(1.0, 0.76, 0.28)
const PAPER := Color(0.95, 0.94, 0.90)
const INK := Color(0.03, 0.035, 0.035)
const FACES := {"vega": "MARA VEGA, CALIFORNIA", "dalton": "DALTON, TEXAS", "reyes": "REYES, FLORIDA", "hayes": "HAYES, WASHINGTON"}

var game: Node3D
var font: Font
var menu_open := false
var ground: Control  # everything that only belongs to the eye-level view
var stamp: Label
var rec: Control
var place: Label
var urgent: Control
var urgent_text: Label
var _urgent_t := 0.0
var radio: Control
var radio_face: TextureRect
var radio_who: Label
var radio_text: Label
var wave: Control
var note_box: Control
var note_text: Label
var prompt: Control
var prompt_text: Label
var talk_box: PanelContainer
var talk_rows: VBoxContainer
var talk_fact: Label
var pause: Control
var queue: Array[Dictionary] = []
var talk_left := 0.0
var note_left := 0.0
var waiting_note := ""
var waiting_tone := PAPER
var hinting := false
var t := 0.0
var level := 0.0
var wheel: Control


func label(size: int, col := PAPER) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func panel(alpha := 0.62) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(INK, alpha)
	s.set_corner_radius_all(3)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 11
	s.content_margin_bottom = 11
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func key_cap(text: String) -> PanelContainer:
	var key := PanelContainer.new()
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(INK, 0.75)
	ks.border_color = PAPER
	ks.set_border_width_all(2)
	ks.set_corner_radius_all(4)
	ks.content_margin_left = 10
	ks.content_margin_right = 10
	ks.content_margin_top = 2
	ks.content_margin_bottom = 2
	key.add_theme_stylebox_override("panel", ks)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(18)
	l.text = text
	key.add_child(l)
	return key


func button(text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 42)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(f)
	return b


func build() -> void:
	layer = 3
	font = load("res://fonts/B612Mono.ttf")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	ground = Control.new()
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ground)

	stamp = label(19)
	stamp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	stamp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stamp.offset_right = -44
	stamp.offset_top = 34
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ground.add_child(stamp)
	rec = Control.new()
	rec.position = Vector2(44, 34)
	rec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(rec)
	rec.draw.connect(func() -> void:
		if fmod(t, 1.2) < 0.75:
			rec.draw_circle(Vector2(8, 14), 7, Color(0.93, 0.13, 0.10)))
	var rl := label(19)
	rl.text = "REC"
	rl.position = Vector2(26, 0)
	rec.add_child(rl)
	place = label(17, AMBER)
	place.position = Vector2(0, 32)
	rec.add_child(place)

	# the one most urgent thing, and where it is
	urgent = panel(0.70)
	urgent.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	urgent.grow_horizontal = Control.GROW_DIRECTION_BOTH
	urgent.offset_top = 30
	ground.add_child(urgent)
	urgent_text = label(18)
	urgent.add_child(urgent_text)

	# radio card
	radio = panel(0.78)
	radio.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	radio.grow_vertical = Control.GROW_DIRECTION_BEGIN
	radio.offset_left = 44
	radio.offset_bottom = -40
	root.add_child(radio)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	radio.add_child(row)
	radio_face = TextureRect.new()
	radio_face.custom_minimum_size = Vector2(84, 84)
	radio_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	radio_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(radio_face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	row.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	radio_who = label(16, AMBER)
	top.add_child(radio_who)
	wave = Control.new()
	wave.custom_minimum_size = Vector2(150, 20)
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(wave)
	wave.draw.connect(func() -> void:
		for i in 30:
			var h := 1.5 + 8.0 * level * absf(sin(i * 1.7 + t * 19.0) * sin(i * 0.6 - t * 7.0))
			wave.draw_line(Vector2(i * 5, 11 - h), Vector2(i * 5, 11 + h), PAPER, 2))
	radio_text = label(19)
	radio_text.custom_minimum_size = Vector2(500, 0)
	radio_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(radio_text)

	# captions
	note_box = panel(0.70)
	note_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	note_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	note_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	note_box.offset_bottom = -40
	root.add_child(note_box)
	note_text = label(20)
	note_text.custom_minimum_size = Vector2(620, 0)
	note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_box.add_child(note_text)

	prompt = HBoxContainer.new()
	prompt.add_theme_constant_override("separation", 11)
	ground.add_child(prompt)
	prompt.add_child(key_cap("E"))
	prompt_text = label(20)
	prompt.add_child(prompt_text)

	# what you can say, on the right
	talk_box = panel(0.74)
	talk_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	talk_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	talk_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	talk_box.offset_right = -44
	ground.add_child(talk_box)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 9)
	talk_box.add_child(tv)
	talk_fact = label(16, AMBER)
	talk_fact.custom_minimum_size = Vector2(390, 0)
	talk_fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(talk_fact)
	talk_rows = VBoxContainer.new()
	talk_rows.add_theme_constant_override("separation", 7)
	tv.add_child(talk_rows)

	wheel = Control.new()
	wheel.set_anchors_preset(Control.PRESET_FULL_RECT)
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel.visible = false
	ground.add_child(wheel)
	wheel.draw.connect(_draw_wheel)

	pause = _menu()
	root.add_child(pause)
	reset()


func _slider(v: VBoxContainer, name_: String, lo: float, hi: float, val: float, f: Callable) -> void:
	var l := label(17)
	l.text = name_
	v.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = val
	s.custom_minimum_size = Vector2(0, 26)
	s.value_changed.connect(f)
	v.add_child(s)


func _menu() -> Control:
	var full := ColorRect.new()
	full.color = Color(0, 0, 0, 0.55)
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	full.add_child(c)
	var p := panel(0.92)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	c.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(480, 0)
	v.add_theme_constant_override("separation", 13)
	p.add_child(v)
	var h := label(24, AMBER)
	h.text = "Paused"
	v.add_child(h)
	_slider(v, "Camera sway (all the way down is steady)", 0, 1.3, game.sway, func(x: float) -> void: game.sway = x)
	_slider(v, "Camera effects (grain, lens, blur)", 0, 1.2, game.effects, func(x: float) -> void: game.effects = x)
	_slider(v, "Mouse speed", 0.2, 3, game.mouse, func(x: float) -> void: game.mouse = x)
	_slider(v, "Sound", 0, 1, 1, func(x: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(x)))
	var q := OptionButton.new()
	q.add_theme_font_override("font", font)
	q.add_theme_font_size_override("font_size", 17)
	q.custom_minimum_size = Vector2(0, 42)
	for n in ["Picture: best", "Picture: balanced", "Picture: fast"]:
		q.add_item(n)
	q.item_selected.connect(quality)
	v.add_child(q)
	v.add_child(button("Back to work", func() -> void: menu(false)))
	v.add_child(button("Start a new shift", func() -> void:
		menu(false)
		game.restart()))
	v.add_child(button("Quit", func() -> void: get_tree().quit()))
	return full


## Without the picture and wide, so that it fits where little room is left.
func radio_small(on: bool) -> void:
	if radio_face.visible != on:
		return
	radio_face.visible = not on
	radio_text.custom_minimum_size.x = 860 if on else 500
	radio_text.add_theme_font_size_override("font_size", 15 if on else 19)
	radio.reset_size()


## How big the radio card is either way, worked out from the words: the card itself only wraps them a frame later.
func radio_size(small: bool) -> Vector2:
	var wide := 860.0 if small else 500.0
	var size_ := 15 if small else 19
	var many := roundf(font.get_multiline_string_size(radio_text.text, HORIZONTAL_ALIGNMENT_LEFT, wide, size_).y / font.get_height(size_))
	var words := many * (font.get_height(size_) + radio_text.get_theme_constant("line_spacing"))
	var tall := maxf(20.0, font.get_height(16)) + 5.0 + words
	return Vector2(wide + 32.0, tall + 22.0) if small else Vector2(wide + 132.0, maxf(84.0, tall) + 22.0)


func quality(i: int) -> void:
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if i == 0 else Viewport.SCALING_3D_MODE_FSR2
	vp.scaling_3d_scale = [1.0, 0.77, 0.59][i]
	vp.use_taa = i == 0
	RenderingServer.directional_shadow_atlas_set_size([8192, 4096, 2048][i], false)
	game.quality = i
	game.set_look()


func menu(open: bool) -> void:
	menu_open = open
	pause.visible = open
	game.hush(open)
	game.set_mouse()


func reset() -> void:
	queue.clear()
	talk_left = 0
	note_left = 0
	waiting_note = ""
	radio.visible = false
	note_box.visible = false
	prompt.visible = false
	talk_box.visible = false
	pause.visible = false
	menu_open = false
	wheel.visible = false


## Queue a radio line. Lines play one after the other; news that has waited too long is dropped.
func say(after: float, key: String) -> void:
	if queue.size() < 3 and not queue.any(func(q: Dictionary) -> bool: return q.key == key):
		queue.append({"in": after, "key": key})


## A radio call that was never recorded: only the words. It goes ahead of whatever else is waiting.
func tell(who: String, text: String) -> void:
	queue.push_front({"in": 0.3, "key": "", "who": who, "text": text})


## Show the words of a line someone nearby is saying.
func caption(key: String) -> void:
	var l: Dictionary = game.lines[key]
	var names := {"mother": "WOMAN", "elder": "OLDER MAN", "youth": "YOUNG MAN", "worker": "WORKER", "reporter": "REPORTER", "ortiz": "AGENT", "bell": "AGENT"}
	hinting = false
	note_text.add_theme_color_override("font_color", PAPER)
	note_text.text = l.text if l.who == "seven" else "%s: %s" % [names.get(l.who, ""), l.text]
	note_box.reset_size()
	note_left = l.stream.get_length() + 0.7


## The same for words that have no recording.
func words(text: String, sec: float) -> void:
	hinting = false
	note_text.text = text
	note_text.add_theme_color_override("font_color", PAPER)
	note_box.reset_size()
	note_left = sec


## A line of plain news along the bottom, with no voice to it. It waits while anyone is speaking.
func note(text: String, tone := PAPER) -> void:
	waiting_note = text
	waiting_tone = tone


## A short hint at once, unless something else is being said there.
func hint(text: String) -> void:
	if note_left > 0 and not hinting or waiting_note:
		return
	hinting = true
	note_text.text = text
	note_text.add_theme_color_override("font_color", PAPER)
	note_box.reset_size()
	note_left = 2.6


## The choices while you talk to someone: [[key, text], ...]
func choices(fact: String, list: Array, left := false) -> void:
	talk_box.anchor_left = 0.0 if left else 1.0
	talk_box.anchor_right = talk_box.anchor_left
	talk_box.grow_horizontal = Control.GROW_DIRECTION_END if left else Control.GROW_DIRECTION_BEGIN
	talk_box.offset_left = 44.0 if left else -44.0
	talk_box.offset_right = talk_box.offset_left
	talk_box.visible = not list.is_empty()
	talk_fact.text = fact
	talk_fact.visible = fact != ""
	for c in talk_rows.get_children():
		talk_rows.remove_child(c)  # or the box stays as tall as both lists together
		c.queue_free()
	for q in list:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		r.add_child(key_cap(q[0]))
		var l := label(18)
		l.text = q[1]
		l.custom_minimum_size = Vector2(340, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.add_child(l)
		talk_rows.add_child(r)
	talk_box.reset_size.call_deferred()
	if not get_tree().process_frame.is_connected(talk_box.reset_size):
		get_tree().process_frame.connect(talk_box.reset_size, CONNECT_ONE_SHOT)  # once the words have wrapped


## Words in two rows, about as long as each other.
func _two(words: PackedStringArray) -> Array:
	var best := []
	var at := " ".join(words).split(": ")
	if at.size() == 2:
		return [at[0], at[1]]
	for i in range(1, words.size() + 1):
		var q := [" ".join(words.slice(0, i)), " ".join(words.slice(i))]
		if not best or maxi(q[0].length(), q[1].length()) < maxi(best[0].length(), best[1].length()):
			best = q
	return best


func _draw_wheel() -> void:
	var c := wheel.size / 2
	var pick: int = game.wheel_choice()
	var names: Array = game.wheel_names()
	var n := names.size()
	if n == 0:
		return
	var half := PI / n
	wheel.draw_circle(c, 220, Color(INK, 0.66), true, -1, true)
	for i in n:
		var a := TAU * i / n - PI / 2
		var on := i == pick
		if on:
			var pts := PackedVector2Array()
			for k in 25:
				pts.append(c + Vector2.from_angle(a - half + half * 2 * k / 24.0) * 218)
			for k in 25:
				pts.append(c + Vector2.from_angle(a + half - half * 2 * k / 24.0) * 78)
			wheel.draw_colored_polygon(pts, Color(AMBER, 0.92))
		wheel.draw_line(c + Vector2.from_angle(a + half) * 78, c + Vector2.from_angle(a + half) * 218, Color(PAPER, 0.25), 1.5, true)
		var words: PackedStringArray = String(names[i]).split(" ")
		var rows: Array = _two(words)
		for r in 2:
			var w := font.get_string_size(rows[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			wheel.draw_string(font, c + Vector2.from_angle(a) * 150 + Vector2(-w / 2, -3 + r * 21), rows[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK if on else Color(PAPER, 1.0 if game.wheel_can(i) else 0.4))
	wheel.draw_circle(c, 76, Color(INK, 0.8), true, -1, true)
	var who: String = "Step in" if game.scenes.wheel_on else ("Belt" if game.kit.wheel_on else "") if game.scenes.wheel_on or game.kit.wheel_on else (game.wheel_who.name if game.wheel_who else "Everyone")
	var ww := font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	wheel.draw_string(font, c + Vector2(-ww / 2, 7), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, AMBER)


func tick(dt: float) -> void:
	t += dt
	var h: float = game.sim.hour()
	stamp.text = "BORDER COMMAND  %s\n%s  %02d:%02d" % ["AGENT " + game.sim.driven.name.to_upper() if game.sim.driven else "CHIEF " + game.chief_name(game.here).to_upper() if game.here else "UNIT 01", Time.get_date_string_from_unix_time(1797897600 + int((Border.DAWN + game.sim.clock / Border.HOUR) / 24.0) * 86400), int(h), int(h * 60) % 60]
	rec.queue_redraw()
	ground.visible = game.mode == "ground"
	var sky: String = game.sim.weather.line(game.here) if game.here else ""
	place.text = "%s  %s%s\n%s" % [Border.NAMES[game.here], Border.TOWNS[game.here], "\n" + sky if sky else "", game.desk.strip.line()] if game.here else ""
	for q in queue:
		q["in"] -= dt
	if not queue.is_empty() and queue[0]["in"] <= 0 and talk_left <= 0 and note_left <= 0 and not game.voice.playing:
		var q: Dictionary = queue.pop_front()
		var l: Dictionary = game.lines[q.key] if q.key else q
		radio_text.text = l.text
		radio_who.text = FACES[l.who]
		radio_face.texture = load("res://tex/%s.jpg" % l.who)
		radio.reset_size()
		talk_left = (game.speak(q.key) if q.key else 2.5 + l.text.length() * 0.045) + 0.45
		wave.visible = q.key != ""  # nothing to hear
		radio.visible = true
		game.desk._slow = 0.0  # finds it a free place in this same frame
		game.glitch = 0.5
		game.play("radio_on", -13)
	if talk_left > 0:
		talk_left -= dt
		level = lerpf(level, 1.0 if talk_left > 0.5 else 0.0, dt * 12)
		wave.queue_redraw()
		if talk_left <= 0:
			radio.visible = false
			game.play("radio_off", -16)
	note_left -= dt
	if waiting_note and note_left <= 0 and not game.talk_with and game.mode == "ground":
		hinting = false
		note_text.text = waiting_note
		note_text.add_theme_color_override("font_color", waiting_tone)
		note_box.reset_size()
		note_left = clampf(waiting_note.length() * 0.05, 5.0, 9.0)
		waiting_note = ""
	note_box.visible = note_left > 0
	note_box.position.y = note_box.get_viewport_rect().size.y - (40 if game.mode == "ground" else 60) - note_box.size.y - (radio.size.y + 12 if radio.visible else 0.0)
	_urgent_t -= dt
	if game.mode == "ground" and _urgent_t <= 0:
		_urgent_t = 0.25
		var u: Array = game.desk.flags.urgent()
		urgent_text.text = u[0]
		urgent_text.add_theme_color_override("font_color", u[1])
		urgent.reset_size()
	urgent.visible = not game.wheel and not game.sheet.visible
	if talk_box.visible:
		talk_box.reset_size()  # lines that wrap know their height a frame late
	wheel.visible = game.wheel
	if game.wheel:
		wheel.queue_redraw()
	var say_: String = game.meet.now.do if game.mode == "ground" and not game.wheel and (not game.talk_with or game.meet.now.kind == "switch") else ""
	var loose: bool = game.mode == "ground" and not game.auto and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	if loose:  # a browser lets go of the mouse on Escape and when you switch windows
		say_ = "Click to look around"
	prompt.get_child(0).visible = not loose
	prompt.visible = say_ != ""
	if say_:
		prompt_text.text = say_
		prompt.reset_size()
		var size := prompt.get_viewport_rect().size
		prompt.position = Vector2(size.x / 2 - prompt.size.x / 2, size.y * 0.62)
