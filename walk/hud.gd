class_name Hud
extends CanvasLayer
## Camera stamp, radio card, field notes, marker, prompt, closing card and the pause menu.

const AMBER := Color(1.0, 0.76, 0.28)
const PAPER := Color(0.95, 0.94, 0.90)

var game: Node3D
var font: Font
var menu_open := false
var stamp: Label
var rec: Control
var radio: Control
var radio_text: Label
var wave: Control
var note_box: Control
var note_text: Label
var prompt: Control
var prompt_text: Label
var marker: Control
var goal: Label
var hint: Label
var card: Control
var pause: Control
var queue: Array[Dictionary] = []
var talk_left := 0.0
var note_left := 0.0
var finish_in := -1.0
var t := 0.0
var level := 0.0
var wheel: Control


func _label(size: int, col := PAPER) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel(alpha := 0.62) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.03, 0.035, 0.035, alpha)
	s.set_corner_radius_all(3)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 11
	s.content_margin_bottom = 11
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func build() -> void:
	layer = 2
	font = load("res://fonts/B612Mono.ttf")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	stamp = _label(19)
	stamp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	stamp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stamp.offset_right = -44
	stamp.offset_top = 34
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(stamp)
	rec = Control.new()
	rec.position = Vector2(44, 34)
	rec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rec)
	rec.draw.connect(func() -> void:
		if fmod(t, 1.2) < 0.75:
			rec.draw_circle(Vector2(8, 14), 7, Color(0.93, 0.13, 0.10)))
	var rl := _label(19)
	rl.text = "REC"
	rl.position = Vector2(26, 0)
	rec.add_child(rl)
	goal = _label(17, AMBER)
	goal.position = Vector2(0, 32)
	rec.add_child(goal)
	hint = _label(17)
	hint.text = "Hold Q to give orders"
	hint.position = Vector2(0, 58)
	rec.add_child(hint)

	# radio card
	radio = _panel()
	radio.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	radio.grow_vertical = Control.GROW_DIRECTION_BEGIN
	radio.offset_left = 44
	radio.offset_bottom = -40
	root.add_child(radio)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	radio.add_child(row)
	var face := TextureRect.new()
	face.texture = load("res://tex/vega.jpg")
	face.custom_minimum_size = Vector2(84, 84)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	row.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	var who := _label(16, AMBER)
	who.text = "MARA VEGA"
	top.add_child(who)
	wave = Control.new()
	wave.custom_minimum_size = Vector2(150, 20)
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(wave)
	wave.draw.connect(func() -> void:
		for i in 30:
			var h := 1.5 + 8.0 * level * absf(sin(i * 1.7 + t * 19.0) * sin(i * 0.6 - t * 7.0))
			wave.draw_line(Vector2(i * 5, 11 - h), Vector2(i * 5, 11 + h), PAPER, 2))
	radio_text = _label(19)
	radio_text.custom_minimum_size = Vector2(500, 0)
	radio_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(radio_text)

	# field note, shown while crouched over something
	note_box = _panel(0.70)
	note_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	note_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	note_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	note_box.offset_bottom = -40
	root.add_child(note_box)
	note_text = _label(20)
	note_text.custom_minimum_size = Vector2(620, 0)
	note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_box.add_child(note_text)

	marker = Control.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(marker)
	var dist := _label(16)
	dist.name = "d"
	dist.size = Vector2(120, 22)
	dist.position = Vector2(-60, 16)
	dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.add_child(dist)
	marker.draw.connect(func() -> void:
		var q := PackedVector2Array([Vector2(0, -11), Vector2(11, 0), Vector2(0, 11), Vector2(-11, 0), Vector2(0, -11)])
		marker.draw_polyline(q, Color(0, 0, 0, 0.55), 6, true)
		marker.draw_polyline(q, AMBER, 2.5, true))

	prompt = HBoxContainer.new()
	prompt.add_theme_constant_override("separation", 11)
	root.add_child(prompt)
	var key := PanelContainer.new()
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0.03, 0.035, 0.035, 0.75)
	ks.border_color = PAPER
	ks.set_border_width_all(2)
	ks.set_corner_radius_all(4)
	ks.content_margin_left = 10
	ks.content_margin_right = 10
	ks.content_margin_top = 3
	ks.content_margin_bottom = 3
	key.add_theme_stylebox_override("panel", ks)
	var kl := _label(19)
	kl.text = "E"
	key.add_child(kl)
	prompt.add_child(key)
	prompt_text = _label(20)
	prompt.add_child(prompt_text)

	wheel = Control.new()
	wheel.set_anchors_preset(Control.PRESET_FULL_RECT)
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel.visible = false
	root.add_child(wheel)
	wheel.draw.connect(_draw_wheel)

	card = _card()
	root.add_child(card)
	pause = _menu()
	root.add_child(pause)
	reset()


func _center(w: int) -> Array:
	var full := ColorRect.new()
	full.color = Color(0, 0, 0, 0.55)
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	full.add_child(c)
	var p := _panel(0.92)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	c.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(w, 0)
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	return [full, v]


func _button(text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(f)
	return b


func _card() -> Control:
	var a := _center(560)
	var v: VBoxContainer = a[1]
	var h := _label(26, AMBER)
	h.text = "Breach logged"
	v.add_child(h)
	var p := _label(18)
	p.text = "Two bars cut where the fence crosses the wash. Vega's repair crew is on its way."
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(p)
	v.add_child(_button("Keep looking around", func() -> void: _hide_card()))
	v.add_child(_button("Walk it again", func() -> void:
		_hide_card()
		game.restart()))
	return a[0]


func _hide_card() -> void:
	card.visible = false
	if not game.auto:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _slider(v: VBoxContainer, name_: String, lo: float, hi: float, val: float, f: Callable) -> void:
	var l := _label(17)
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
	var a := _center(480)
	var v: VBoxContainer = a[1]
	var h := _label(24, AMBER)
	h.text = "Paused"
	v.add_child(h)
	_slider(v, "Camera sway (all the way down is steady)", 0, 1.3, game.sway, func(x: float) -> void: game.sway = x)
	_slider(v, "Camera effects (grain, lens, blur)", 0, 1.2, game.effects, func(x: float) -> void: game.effects = x)
	_slider(v, "Mouse speed", 0.2, 3, game.mouse, func(x: float) -> void: game.mouse = x)
	_slider(v, "Sound", 0, 1, 1, func(x: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(x)))
	var q := OptionButton.new()
	q.add_theme_font_override("font", font)
	q.add_theme_font_size_override("font_size", 18)
	q.custom_minimum_size = Vector2(0, 44)
	for n in ["Picture: best", "Picture: balanced", "Picture: fast"]:
		q.add_item(n)
	q.item_selected.connect(quality)
	v.add_child(q)
	v.add_child(_button("Back to the walk", func() -> void: menu(false)))
	v.add_child(_button("Start over", func() -> void:
		menu(false)
		game.restart()))
	v.add_child(_button("Quit", func() -> void: get_tree().quit()))
	return a[0]


func quality(i: int) -> void:
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if i == 0 else Viewport.SCALING_3D_MODE_FSR2
	vp.scaling_3d_scale = [1.0, 0.77, 0.59][i]
	vp.use_taa = i == 0
	RenderingServer.directional_shadow_atlas_set_size([8192, 4096, 2048][i], false)
	game.world.env.volumetric_fog_enabled = i < 2
	game.world.env.ssao_enabled = i < 2


func menu(open: bool) -> void:
	menu_open = open
	pause.visible = open
	game.hush(open)
	if not game.auto:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open or card.visible else Input.MOUSE_MODE_CAPTURED


func reset() -> void:
	queue.clear()
	talk_left = 0
	note_left = 0
	finish_in = -1
	radio.visible = false
	note_box.visible = false
	prompt.visible = false
	marker.visible = false
	card.visible = false
	pause.visible = false
	menu_open = false
	wheel.visible = false


## Queue a radio line. Lines with the same start time play one after the other.
func say(after: float, key: String) -> void:
	queue.append({"in": after, "key": key})


## Show the words of a line someone nearby is saying.
func caption(key: String) -> void:
	var l: Dictionary = game.lines[key]
	note_text.text = l.text if l.who == "seven" else "%s: %s" % [String(l.who).to_upper(), l.text]
	note_box.reset_size()
	note_left = l.stream.get_length() + 0.7


func _draw_wheel() -> void:
	var c := wheel.size / 2
	var pick: int = game.wheel_choice()
	wheel.draw_circle(c, 210, Color(0.03, 0.035, 0.035, 0.62), true, -1, true)
	for i in 5:
		var a := TAU * i / 5.0 - PI / 2
		var on := i == pick
		if on:
			var pts := PackedVector2Array()
			for k in 25:
				pts.append(c + Vector2.from_angle(a - PI / 5 + TAU / 5 * k / 24.0) * 208)
			for k in 25:
				pts.append(c + Vector2.from_angle(a + PI / 5 - TAU / 5 * k / 24.0) * 74)
			wheel.draw_colored_polygon(pts, Color(AMBER, 0.92))
		wheel.draw_line(c + Vector2.from_angle(a + PI / 5) * 74, c + Vector2.from_angle(a + PI / 5) * 208, Color(PAPER, 0.25), 1.5, true)
		var words: PackedStringArray = String(Crew.NAMES[Crew.ORDERS[i]]).split(" ")
		var rows: Array = [" ".join(words.slice(0, words.size() - 1)), words[words.size() - 1]]
		for r in 2:
			var w := font.get_string_size(rows[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			wheel.draw_string(font, c + Vector2.from_angle(a) * 143 + Vector2(-w / 2, -3 + r * 22), rows[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.05, 0.05, 0.05) if on else PAPER)
	wheel.draw_circle(c, 72, Color(0.03, 0.035, 0.035, 0.8), true, -1, true)
	var who: String = game.wheel_who.who.capitalize() if game.wheel_who else "Both"
	var ww := font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	wheel.draw_string(font, c + Vector2(-ww / 2, 8), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, AMBER)


## Say a field note out loud; returns how long it takes.
func note(key: String) -> float:
	note_text.text = game.lines[key].text
	note_box.reset_size()
	# a new find cuts off whatever was still waiting to be said
	queue.clear()
	if talk_left > 0:
		talk_left = 0
		radio.visible = false
	note_left = game.speak(key) + 0.9
	return note_left


func finish(after: float) -> void:
	finish_in = after


func finished() -> bool:
	return card.visible


func tick(dt: float) -> void:
	t += dt
	var secs := 18 * 3600 + 42 * 60 + 7 + int(t)
	stamp.text = "BORDER COMMAND  UNIT 07\n2026-12-22  %02d:%02d:%02d" % [secs / 3600, secs / 60 % 60, secs % 60]
	rec.queue_redraw()
	for q in queue:
		q["in"] -= dt
	if not queue.is_empty() and queue[0]["in"] <= 0 and talk_left <= 0:
		var q: Dictionary = queue.pop_front()
		radio_text.text = game.lines[q.key].text
		radio.reset_size()
		talk_left = game.speak(q.key) + 0.45
		radio.visible = true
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
	note_box.visible = note_left > 0
	if finish_in > 0:
		finish_in -= dt
		if finish_in <= 0:
			card.visible = true
			if not game.auto:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	wheel.visible = game.wheel
	hint.visible = not game.wheel_known
	if game.wheel:
		wheel.queue_redraw()
	_marks()


func _marks() -> void:
	marker.visible = false
	prompt.visible = false
	goal.text = "Repair crew called" if game.done else game.spots[game.spot_i].goal
	if game.inspecting or game.wheel:
		return
	var size: Vector2 = marker.get_viewport_rect().size
	if not game.near_spot():
		var p: Person = game.crew.aimed(3.2)
		if p and not p.mouth.playing:
			prompt.visible = true
			prompt_text.text = "Talk to " + p.who.capitalize()
			prompt.reset_size()
			prompt.position = Vector2(size.x / 2 - prompt.size.x / 2, size.y * 0.62)
	if game.done:
		return
	var at: Vector3 = game.spots[game.spot_i].at
	var d := Vector2(at.x - game.pos.x, at.z - game.pos.z).length()
	var near: bool = game.near_spot()
	var p := at + Vector3(0, 0.12 if near else 1.1, 0)
	if game.cam.is_position_behind(p) or prompt.visible:
		return
	# the lens bends the picture, so bend the marker with it
	var c: Vector2 = game.cam.unproject_position(p) / size - Vector2(0.5, 0.5)
	var k: float = 0.34 * game.effects
	var q := c
	for i in 4:
		var r2 := (q * Vector2(1.25, 0.9)).length_squared()
		q = c * (1.0 + k * 0.60) / (1.0 + k * r2)
	var s := (q + Vector2(0.5, 0.5)) * size
	if near:
		prompt.visible = true
		prompt_text.text = game.spots[game.spot_i].prompt
		prompt.reset_size()
		prompt.position = Vector2(clampf(s.x + 14, 40, size.x - prompt.size.x - 40), clampf(s.y - 18, 90, size.y - 190))
	elif Rect2(Vector2.ZERO, size).grow(-24).has_point(s):
		marker.visible = true
		marker.position = s
		marker.modulate.a = 0.85
		(marker.get_node("d") as Label).text = "%d m" % roundi(d)
		marker.queue_redraw()
