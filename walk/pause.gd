class_name PauseMenu
extends ColorRect
## The menu under Esc: back to work, how to play, settings, credits. The start screen in the browser has the same three pages
## (tools-src/menu); the keys come from data/howto.json for both, and the credits from data/credits.json.

var game: Node3D
var hud: Hud
var title_font: Font
var pages := {}
var on := "menu"
var _picks := {}  # setting -> [[value, button], ...]
var _bars := {}  # setting -> [slider, label]
var _full: TextEdit  # every license in full


func build(g: Node3D, h: Hud) -> void:
	game = g
	hud = h
	title_font = load("res://fonts/BigShouldersDisplay.ttf")
	color = Color(0.07, 0.055, 0.047, 0.86)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	pages.menu = _first()
	pages.how = _how()
	pages.settings = _settings()
	pages.credits = _credits()
	pages.licenses = _licenses()
	for k: String in pages:
		var c := CenterContainer.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(pages[k])
		add_child(c)
	turn("menu")


func turn(k: String) -> void:
	on = k
	for q: String in pages:
		pages[q].get_parent().visible = q == k
	color.a = 0.86 if k == "menu" else 0.95
	if k == "settings":
		_show()
	if k == "licenses" and _full.text == "":  # long, so only when somebody wants it
		_full.text = Credits.texts()


## Esc on one of the pages goes back to the menu instead of the game.
func back() -> bool:
	if on == "menu":
		return false
	turn("credits" if on == "licenses" else "menu")
	return true


func head(text: String, size_ := 54, col := Hud.PAPER) -> Label:
	var l := hud.label(size_, col)
	l.add_theme_font_override("font", title_font)
	l.text = text.to_upper()
	return l


func line(text: String, f: Callable, tall := 36) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(420, tall + 16)
	b.add_theme_font_override("font", title_font)
	b.add_theme_font_size_override("font_size", tall)
	b.add_theme_color_override("font_color", Hud.PAPER)
	for c in ["font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Hud.AMBER)
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.pressed.connect(f)
	return b


func _back() -> Control:
	var r := HBoxContainer.new()
	var b := line("Back", back)
	b.custom_minimum_size.x = 120
	r.add_child(b)
	return r


func _first() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(head("Paused", 84))
	v.add_child(line("Back to work", func() -> void: hud.menu(false)))
	v.add_child(line("How to play", func() -> void: turn("how")))
	v.add_child(line("Settings", func() -> void: turn("settings")))
	v.add_child(line("Credits", func() -> void: turn("credits")))
	v.add_child(line("Start a new shift", func() -> void:
		hud.menu(false)
		game.restart()))
	if not OS.has_feature("web"):  # there you close the tab
		v.add_child(line("Quit", func() -> void: get_tree().quit()))
	return v


# ---------------------------------------------------------------- how to play
func _text(text: String, wide: float, col := Hud.PAPER) -> Label:
	var l := hud.label(16, col)
	l.text = text
	l.custom_minimum_size.x = wide
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _caps(list: Array) -> Control:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 4)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for k: String in list:
		if k in ["click", "scroll", "drag", "look"]:
			var m := Control.new()
			m.custom_minimum_size = Vector2(30, 36)
			m.draw.connect(_mouse.bind(m, k))
			r.add_child(m)
		else:
			var cap: Control = hud.key_cap(k)
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # no taller beside a mouse
			r.add_child(cap)
	return r


## A mouse, with the part that matters in amber.
func _mouse(m: Control, what: String) -> void:
	var tall := 19.0 if what in ["drag", "look"] else 28.0
	var body := StyleBoxFlat.new()
	body.bg_color = Color(Hud.INK, 0.6)
	body.border_color = Hud.PAPER
	body.set_border_width_all(2)
	body.set_corner_radius_all(9)
	m.draw_style_box(body, Rect2(5, 3, 20, tall))
	if what in ["click", "drag"]:
		var half := StyleBoxFlat.new()
		half.bg_color = Hud.AMBER
		if what == "click":
			half.corner_radius_top_left = 7
		else:
			half.corner_radius_top_right = 7
		m.draw_style_box(half, Rect2(7 if what == "click" else 16, 5, 7, 9))
	elif what == "scroll":
		m.draw_line(Vector2(15, 7), Vector2(15, 14), Hud.AMBER, 3)
	if tall < 20:
		m.draw_line(Vector2(3, 30), Vector2(27, 30), Hud.AMBER, 2)
		for s: float in [1.0, -1.0]:
			m.draw_polyline([Vector2(15 + s * 8, 26), Vector2(15 + s * 12, 30), Vector2(15 + s * 8, 34)], Hud.AMBER, 2)


func _how() -> Control:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/howto.json"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.add_child(head("How to play"))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 44)
	v.add_child(cols)
	for c: Dictionary in all.columns:
		var q := VBoxContainer.new()
		q.add_theme_constant_override("separation", 8)
		cols.add_child(q)
		q.add_child(head(c.title, 28, Hud.AMBER))
		var about := _text(c.about, 440, Color(Hud.PAPER, 0.75))
		about.custom_minimum_size.y = 44  # two lines, so the keys start level
		q.add_child(about)
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 14)
		g.add_theme_constant_override("v_separation", 9)
		q.add_child(g)
		for k: Array in c.keys:
			g.add_child(_caps(k[0]))
			g.add_child(_text(k[1], 280))
	v.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	v.add_child(row)
	for k: Array in all.always:
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 10)
		one.add_child(_caps(k[0]))
		var l := _text(k[1], 0)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		one.add_child(l)
		row.add_child(one)
	v.add_child(_back())
	return v


# ---------------------------------------------------------------- settings
func _settings() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.add_child(head("Settings"))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 14)
	v.add_child(g)
	_bar(g, "volume", "Sound volume", 0, 1, 0.05)
	_pick(g, "music", "Music", [[true, "On"], [false, "Off"]])
	_bar(g, "mouse", "Mouse speed", 0.2, 3, 0.1)
	_pick(g, "invert", "Mouse up looks", [[false, "Up"], [true, "Down"]])
	_pick(g, "picture", "Picture", [["auto", "Auto"], ["low", "Low"], ["normal", "Normal"], ["high", "High"]])
	_bar(g, "sway", "Camera sway", 0, 1.3, 0.05)
	_bar(g, "effects", "Camera effects", 0, 1.2, 0.05)
	v.add_child(_back())
	return v


func _name(g: GridContainer, text: String) -> void:
	var l := hud.label(18)
	l.text = text
	l.custom_minimum_size = Vector2(210, 40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.add_child(l)


func _bar(g: GridContainer, k: String, text: String, lo: float, hi: float, step: float) -> void:
	_name(g, text)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 18)
	g.add_child(r)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(330, 40)
	r.add_child(s)
	var l := hud.label(18)
	l.custom_minimum_size.x = 60
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	_bars[k] = [s, l]
	s.value_changed.connect(func(x: float) -> void:
		game.options.change(k, x)
		_show())


func _pick(g: GridContainer, k: String, text: String, list: Array) -> void:
	_name(g, text)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 0)
	g.add_child(r)
	_picks[k] = []
	for q: Array in list:
		var b := hud.button(q[1], func() -> void:
			game.options.change(k, q[0])
			_show())
		b.custom_minimum_size = Vector2(96, 42)
		r.add_child(b)
		_picks[k].append([q[0], b])


func _show() -> void:
	for k: String in _bars:
		_bars[k][0].set_value_no_signal(game.options.now[k])
		_bars[k][1].text = "%d%%" % roundi(game.options.now[k] * 100)
	for k: String in _picks:
		for q: Array in _picks[k]:
			var yes: bool = game.options.now[k] == q[0]
			var b: Button = q[1]
			for s in ["normal", "hover", "pressed"]:
				var f := StyleBoxFlat.new()
				f.bg_color = Hud.PAPER if yes else Color(1, 1, 1, 0.12 if s == "hover" else 0.0)
				f.border_color = Color(Hud.PAPER, 1.0 if yes else 0.5)
				f.set_border_width_all(1)
				b.add_theme_stylebox_override(s, f)
			for c in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(c, Hud.INK if yes else Hud.PAPER)


# ---------------------------------------------------------------- credits
func _credits() -> Control:
	var all := Credits.all()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.add_child(head("Credits"))
	v.add_child(_text(all.about, 1180, Color(Hud.PAPER, 0.75)))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 9)
	v.add_child(g)
	for q: Dictionary in all.rows:
		g.add_child(_text(q.what, 400, Hud.AMBER))
		g.add_child(_text("%s\n%s" % [q.by, q.link.trim_prefix("https://")], 590))
		g.add_child(_text(q.license, 120))
	v.add_child(_text("Recordings: " + ", ".join(all.recordings) + ".", 1180, Color(Hud.PAPER, 0.75)))
	var r := _back()
	var full := line("Licenses in full", func() -> void: turn("licenses"))
	r.add_child(full)
	v.add_child(r)
	return v


func _licenses() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.add_child(head("Licenses"))
	_full = TextEdit.new()
	_full.editable = false
	_full.context_menu_enabled = false
	_full.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_full.custom_minimum_size = Vector2(1180, 600)
	_full.add_theme_font_override("font", hud.font)
	_full.add_theme_font_size_override("font_size", 15)
	_full.add_theme_color_override("font_readonly_color", Hud.PAPER)
	for s in ["normal", "read_only", "focus"]:
		_full.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	v.add_child(_full)
	v.add_child(_back())
	return v


## For --trace: where the buttons are that a test clicks.
func trace() -> Dictionary:
	var at := {}
	if is_visible_in_tree():
		var v: Control = pages.menu
		for k: Array in [["how", v.get_child(2)], ["settings", v.get_child(3)], ["credits", v.get_child(4)], ["invert", _picks.invert[0][1]]]:
			var p: Vector2 = k[1].get_global_rect().get_center()
			at[k[0]] = [roundi(p.x), roundi(p.y)]
	return at


# ---------------------------------------------------------------- part of --selftest
func test(check: Callable) -> void:
	hud.menu(true)
	for k in ["how", "settings", "credits", "licenses"]:
		turn(k)
		await get_tree().process_frame
		await get_tree().process_frame
		var r: Rect2 = pages[k].get_global_rect()
		check.call(pages[k].is_visible_in_tree() and get_viewport_rect().encloses(r) and r.size.x < 1560 and r.size.y < 880, "%s fits the screen under Esc (%.0f by %.0f)" % [k, r.size.x, r.size.y])
	check.call(["Microsoft", "B612", "Big Shoulders", "Juan Linietsky", "FreeType"].all(func(s: String) -> bool: return s in _full.text), "every license is there in full (%d lines)" % _full.get_line_count())
	game._key(KEY_ESCAPE, true)
	check.call(hud.menu_open and on == "credits", "Esc goes back from the licenses to the credits")
	game._key(KEY_ESCAPE, true)
	check.call(hud.menu_open and on == "menu", "Esc goes back a page")
	var by := FileAccess.get_file_as_string("res://data/credits.json")
	for f in ["steps", "beds"]:  # not in an exported game
		for l in FileAccess.get_file_as_string("res://audio/%s/CREDITS.md" % f).split("\n"):
			if "freesound.org/people/" in l and not '"%s"' % l.get_slice("|", 2).strip_edges() in by:
				check.call(false, "%s is in the credits" % l.get_slice("|", 2).strip_edges())
	turn("settings")
	_bars.mouse[0].value = 2.0
	_bars.volume[0].value = 0.5
	_picks.invert[1][1].pressed.emit()
	_picks.picture[1][1].pressed.emit()
	check.call(game.mouse == 2.0 and game.upside == -1.0 and absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - 0.5) < 0.01 and game.quality == 2, "the settings do what they say")
	var loose := []  # the volume is the main bus, so nothing may play past it
	for kind in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		loose += game.find_children("*", kind, true, false).filter(func(p: Node) -> bool: return p.bus != &"Master")
	check.call(loose.is_empty(), "every sound follows the volume, your steps too")
	for k: String in Options.USUAL:
		game.options.change(k, Options.USUAL[k])
	_show()
	check.call(game.upside == 1.0 and game.quality < 2, "and go back")
	game._key(KEY_ESCAPE, true)
	game._key(KEY_ESCAPE, true)
	check.call(not hud.menu_open, "Esc twice goes on")
