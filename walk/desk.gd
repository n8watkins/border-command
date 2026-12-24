class_name Desk
extends CanvasLayer
## The commander's desk: the national map, the bars, the rules, and the controls over the area you are looking at.

const AMBER := Hud.AMBER
const PAPER := Hud.PAPER
const INK := Hud.INK
const TEAL := Color(0.30, 0.82, 0.80)
const RED := Color(1.0, 0.36, 0.28)
const TONE := {"calm": TEAL, "busy": AMBER, "trouble": RED}
const PIN := {"ca": Vector2(250, 497), "tx": Vector2(478, 541), "fl": Vector2(1099, 670)}  # on the 1400 x 737 map
const CARD := {"ca": Vector2(-150, 34), "tx": Vector2(26, 26), "fl": Vector2(-316, -70)}  # card corner, from the pin
const DC := Vector2(1146, 370)
const TOP := 151  # where things start under the top bar and the strip of arrivals
const TASKS := {"gate": "at the gate", "patrol": "on the fence", "chase": "chasing someone", "help": "helping", "spot": "holding a spot", "follow": "with you", "wait": "at the water stand", "trouble": "stepping in", "jail": "taking someone in",
	"rescue": "pulling someone in", "tend": "warming someone up", "mind": "with a child", "shore": "meeting a boat", "": "thinking"}
const ASKS := {"turned": "People asking for protection were turned around. Is that your policy?", "crowded": "The tent is over capacity. How long will families be held?",
	"slipped": "Someone got past the fence. Who is watching it?", "collapse": "A person collapsed in line. Did anyone offer them water?",
	"closed": "The gate is shut while people wait. When does it open?", "forged": "Forged papers got through. How did your people miss them?",
	"sea": "People had to be pulled out of the sea by the Coast Guard. Where were your agents?", "split": "A child was taken from a real parent for hours. How did that happen?",
	"force": Scenes.PRESS.ask_force, "unsafe": Scenes.PRESS.ask_unsafe, "jail": Scenes.PRESS.ask_jail}

var game: Node3D
var hud: Hud
var map: Control
var map_pic: TextureRect
var pins: Control
var cards := {}
var over: Control  # name tags over the area
var strip: Strip  # what is coming today
var side: PanelContainer
var side_title: Label
var side_sky: Label  # the weather, when there is any
var crew_rows: VBoxContainer
var order_rows: VBoxContainer
var gate_button: Button
var jail_button: Button
var build_button: Button
var shop: Shop
var rules_box: PanelContainer
var rule_buttons := {}
var care_buttons: Array[Button] = []
var force_buttons := {}  # how much force agents may use
var others := {}
var bars := {}
var clock: Label
var speed_buttons: Array[Button] = []
var news: Label
var news_box: PanelContainer
var capital: Capital
var dc_card: PanelContainer
var dc_text: Label
var order_line: Label
var warn_line: Label
var money_button: Button
var choice: PanelContainer
var choice_from: Label
var choice_text: Label
var choice_rows: VBoxContainer
var _card_shown := {}
var town_chip: Button
var ask: PanelContainer
var ask_text: Label
var ask_stand: Button
var ask_change: Button
var ask_area := ""
var flags: Flags
var vow_text: Label  # what you promised the news today
var loading: ColorRect
var help: Label
var picked: Border.Agent
var placing := false
var _slow := 0.0


## Only what changes is passed on: a theme color set again, even the same one, lays out and draws the whole panel anew,
## and all of them together took longer than the rest of a frame.
static func tint(c: Control, what: String, to: Color) -> void:
	if not c.has_theme_color_override(what) or c.get_theme_color(what) != to:
		c.add_theme_color_override(what, to)


func _style(b: Button, on: bool, tone := AMBER) -> void:
	var look := [on, tone]
	if b.get_meta("look", []) == look:
		return
	b.set_meta("look", look)
	for s in ["normal", "hover", "pressed"]:
		var f := StyleBoxFlat.new()
		f.bg_color = Color(tone, 0.95 if on else 0.0) if on else Color(1, 1, 1, 0.14 if s == "hover" else 0.07)
		f.set_corner_radius_all(3)
		f.content_margin_left = 11
		f.content_margin_right = 11
		b.add_theme_stylebox_override(s, f)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, INK if on else PAPER)


func _button(text: String, f: Callable, size := 15) -> Button:
	var b := hud.button(text, f)
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 34)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style(b, false)
	return b


func _box(alpha := 0.84) -> PanelContainer:
	var p := hud.panel(alpha)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


func _title(text: String, size := 15) -> Label:
	var l := hud.label(size, AMBER)
	l.text = text
	return l


func build() -> void:
	layer = 2
	map = Control.new()
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	map.clip_contents = true
	add_child(map)
	var sea := ColorRect.new()
	sea.color = Color(0.018, 0.075, 0.16)
	sea.set_anchors_preset(Control.PRESET_FULL_RECT)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(sea)
	map_pic = TextureRect.new()
	map_pic.texture = load("res://tex/map.jpg")
	map_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(map_pic)
	pins = Control.new()
	pins.set_anchors_preset(Control.PRESET_FULL_RECT)
	pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(pins)
	pins.draw.connect(_draw_pins)
	for k: String in Border.AREAS:
		cards[k] = _card(k)
	_dc_card()
	over = Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(over)
	over.draw.connect(_draw_tags)
	_top()
	_side()
	_rules()
	shop = Shop.new()
	add_child(shop)
	shop.build(self)
	shop.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	shop.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	shop.offset_right = -24
	shop.offset_top = TOP + 64
	_ask()
	_choice()
	# the latest reports
	news_box = _box(0.74)
	news_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	news_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	news_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	news_box.offset_left = 24
	news_box.offset_bottom = -24
	add_child(news_box)
	news = hud.label(14)
	news.custom_minimum_size = Vector2(390, 0)
	news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	news_box.add_child(news)
	help = hud.label(14, PAPER)
	var back := StyleBoxFlat.new()  # the ground behind it can be any color
	back.bg_color = Color(INK, 0.72)
	back.content_margin_left = 10
	back.content_margin_right = 10
	back.content_margin_top = 4
	back.content_margin_bottom = 4
	help.add_theme_stylebox_override("normal", back)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.offset_right = -28
	help.offset_bottom = -20
	add_child(help)
	strip = Strip.new()
	add_child(strip)
	strip.build(game)
	flags = Flags.new()
	add_child(flags)
	flags.build(self)
	capital = Capital.new()
	add_child(capital)
	capital.build(game)
	loading = ColorRect.new()
	loading.color = Color(0.012, 0.03, 0.06)
	loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(loading)
	var ll := hud.label(24, AMBER)
	ll.name = "l"
	ll.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ll.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.add_child(ll)


func load_text(s: String) -> void:
	(loading.get_node("l") as Label).text = s
	loading.visible = s != ""
	game.front.step(s)


## A small card per area on the map: how many wait, what is wrong, and the way in.
func _card(k: String) -> PanelContainer:
	var p := _box(0.86)
	p.custom_minimum_size = Vector2(286, 0)
	map.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var t := _title(Border.NAMES[k], 19)
	v.add_child(t)
	var s := hud.label(15)
	s.name = "s"
	v.add_child(s)
	var b := _button("Take command", func() -> void: game.enter(k))
	_style(b, true)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	return p


func _top() -> void:
	var p := _box(0.80)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	p.offset_left = 24
	p.offset_right = -24
	p.offset_top = 18
	add_child(p)
	p.name = "top"
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	p.add_child(lines)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 22)
	lines.add_child(r)
	var under := HBoxContainer.new()
	under.add_theme_constant_override("separation", 26)
	lines.add_child(under)
	order_line = hud.label(14)
	order_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_line.clip_text = true
	under.add_child(order_line)
	warn_line = hud.label(14, RED)
	under.add_child(warn_line)
	r.add_child(_title("Border Command", 19))
	for q in [["public", "Public"], ["washington", "Washington"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		r.add_child(h)
		var l := hud.label(15)
		l.text = q[1]
		h.add_child(l)
		var b := Control.new()
		b.custom_minimum_size = Vector2(170, 22)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(b)
		bars[q[0]] = b
		b.draw.connect(func() -> void:
			var x: float = game.sim.get(q[0])
			b.draw_rect(Rect2(0, 6, 128, 10), Color(1, 1, 1, 0.14))
			b.draw_rect(Rect2(0, 6, 1.28 * x, 10), RED if x < 25 else (AMBER if x < 50 else TEAL))
			b.draw_string(hud.font, Vector2(138, 17), str(roundi(x)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(gap)
	money_button = _button("", func() -> void: open_capital(not capital.visible))
	r.add_child(money_button)
	r.add_child(_button("Rules", func() -> void:
		rules_box.visible = not rules_box.visible
		capital.visible = false))
	clock = hud.label(15)
	r.add_child(clock)
	for i in 3:
		var b := _button(["Pause", "1x", "3x"][i], func() -> void: game.pace = [0.0, 1.0, 3.0][i])
		r.add_child(b)
		speed_buttons.append(b)


func _side() -> void:
	side = _box()
	side.position = Vector2(24, TOP)
	side.custom_minimum_size = Vector2(318, 0)
	add_child(side)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	side.add_child(v)
	side_title = _title("", 19)
	v.add_child(side_title)
	side_sky = hud.label(14)
	side_sky.custom_minimum_size = Vector2(286, 0)
	side_sky.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(side_sky)
	crew_rows = VBoxContainer.new()
	crew_rows.add_theme_constant_override("separation", 3)
	v.add_child(crew_rows)
	_crew(5)
	v.add_child(_title("Orders"))
	order_rows = VBoxContainer.new()
	order_rows.add_theme_constant_override("separation", 3)
	v.add_child(order_rows)
	for i in 5:
		var o: String = Border.ORDERS[i]
		order_rows.add_child(_button("%d  %s" % [i + 1, Border.ORDER_NAMES[o]], func() -> void: give(o)))
	v.add_child(_title("Gate"))
	gate_button = _button("", func() -> void: game.sim.set_open(game.here, not game.sim.areas[game.here].open))
	v.add_child(gate_button)
	jail_button = _button("", func() -> void: game.scenes.cells.open = not game.scenes.cells.open)
	v.add_child(jail_button)
	build_button = _button("B  Build and hire", func() -> void: shop.toggle())
	v.add_child(build_button)
	# the two areas you are not looking at
	var o := HBoxContainer.new()
	o.name = "others"
	o.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	o.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	o.offset_right = -24
	o.offset_top = TOP
	o.add_theme_constant_override("separation", 8)
	add_child(o)
	var mine := _box(0.84)
	o.add_child(mine)
	town_chip = _button("", func() -> void: open_capital(true))
	mine.add_child(town_chip)
	for k: String in Border.AREAS:
		var back := _box(0.84)
		o.add_child(back)
		others[k] = _button("", func() -> void: game.enter(k))
		back.add_child(others[k])


## One button for everyone and one for each agent; there are more when you hire people, and then they are a little lower.
func _crew(n: int) -> void:
	while crew_rows.get_child_count() > n:
		var b := crew_rows.get_child(-1)
		crew_rows.remove_child(b)
		b.queue_free()
	for i in range(crew_rows.get_child_count(), n):
		crew_rows.add_child(_button("", func() -> void:
			picked = null if i == 0 else game.sim.areas[game.here].agents[i - 1]
			placing = false))
	for b: Button in crew_rows.get_children():
		b.custom_minimum_size.y = 34 if n <= 5 else 28
	side.reset_size()


func _rules() -> void:
	rules_box = _box(0.92)
	rules_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rules_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rules_box.offset_right = -24
	rules_box.offset_top = TOP + 64
	add_child(rules_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	rules_box.add_child(v)
	v.add_child(_title("Your rules, in every area", 17))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	for k: String in Border.KINDS:
		var l := hud.label(15)
		l.text = Border.KIND_NAMES[k] + " "
		g.add_child(l)
		rule_buttons[k] = {}
		for r: String in Border.VERDICTS:
			var b := _button({"in": "Let in", "process": "Process", "back": "Turn back"}[r], func() -> void: game.sim.set_rule(k, r))
			rule_buttons[k][r] = b
			g.add_child(b)
	var l := hud.label(15)
	l.text = "Paper checks "
	g.add_child(l)
	for i in 2:
		var b := _button(["Quick", "Careful"][i], func() -> void: game.sim.set_careful(i == 1))
		care_buttons.append(b)
		g.add_child(b)
	g.add_child(Control.new())
	var tl := hud.label(15)
	tl.text = "In trouble "
	g.add_child(tl)
	for r: String in Trouble.RULES:
		var b := _button(Trouble.RULE_NAMES[r], func() -> void: game.sim.trouble.set_rule(game.sim, r))
		force_buttons[r] = b
		g.add_child(b)
	vow_text = hud.label(14, AMBER)
	vow_text.custom_minimum_size = Vector2(440, 0)
	vow_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(vow_text)


func _ask() -> void:
	ask = _box(0.94)
	add_child(ask)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	ask.add_child(v)
	ask_text = hud.label(17)
	ask_text.custom_minimum_size = Vector2(540, 0)
	ask_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ask_text)
	ask_stand = _button("", func() -> void: _answer("stand"))
	v.add_child(ask_stand)
	ask_change = _button("", func() -> void: _answer("change"))
	ask_change.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for s in ["normal", "hover", "pressed"]:  # several lines need some air
		var f: StyleBoxFlat = ask_change.get_theme_stylebox(s)
		f.content_margin_top = 8
		f.content_margin_bottom = 8
	ask_change.add_theme_stylebox_override("disabled", ask_change.get_theme_stylebox("normal"))
	v.add_child(ask_change)
	v.add_child(_button(_plain("No comment", Newsroom.NONE), func() -> void: _answer("none")))
	v.add_child(_button("Go there and answer in person", func() -> void: game.meet_press(ask_area)))
	v.add_child(_button("Later", flags_close))


func flags_close() -> void:
	flags.close()


## An answer without a promise, and what it does.
static func _plain(text: String, w: Array) -> String:
	return "%s  (public %s, Washington %s)" % [text, Newsroom.signed(w[0]), Newsroom.signed(w[1])]


## The question, and whether they have asked it before today.
func question(k: String) -> String:
	var a: Border.Area = game.sim.areas[k]
	var n: int = game.sim.newsroom.more.get(k + a.story, 0)
	return "The news in %s asks: %s%s" % [Border.NAMES[k], ASKS[a.story], "\nIt has happened %d more %s since you last answered." % [n, "time" if n == 1 else "times"] if n else ""]


## Washington on the map: the star, today's order in short, and the way in.
func _dc_card() -> void:
	dc_card = _box(0.86)
	dc_card.custom_minimum_size = Vector2(286, 0)
	map.add_child(dc_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	dc_card.add_child(v)
	v.add_child(_title("Washington DC", 19))
	dc_text = hud.label(15)
	v.add_child(dc_text)
	var b := _button("Orders, money, towns", func() -> void: open_capital(true))
	_style(b, true)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)


func open_capital(on: bool) -> void:
	capital.visible = on
	if on:
		flags.close()
		rules_box.visible = false
		placing = false
		capital.refresh()


## A report that wants a decision.
func _choice() -> void:
	choice = _box(0.95)
	add_child(choice)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	choice.add_child(v)
	choice_from = _title("", 16)
	v.add_child(choice_from)
	choice_text = hud.label(17)
	choice_text.custom_minimum_size = Vector2(540, 0)
	choice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(choice_text)
	choice_rows = VBoxContainer.new()
	choice_rows.add_theme_constant_override("separation", 7)
	v.add_child(choice_rows)
	v.add_child(_button("Later", flags_close))


func _choice_tick() -> void:
	var s: Stakes = game.sim.stakes
	if s.card and not is_same(s.card, _card_shown):
		_card_shown = s.card
		for c in choice_rows.get_children():
			choice_rows.remove_child(c)
			c.queue_free()
		choice_from.text = "%s, %s" % [s.card.from, Border.NAMES[s.card.area]]
		choice_text.text = s.card.text
		for i in s.card.choices.size():
			var q: Dictionary = s.card.choices[i]
			choice_rows.add_child(_button(q.text + ("  -  $%dk" % q.cost if q.cost else ""), func() -> void: game.sim.stakes.choose(game.sim, i)))
	if not s.card:
		_card_shown = {}
	for i in choice_rows.get_child_count():
		var b: Button = choice_rows.get_child(i)
		b.disabled = not s.can_choose(i)
		b.modulate.a = 0.45 if b.disabled else 1.0


func _answer(c: String) -> void:
	game.shout("say_" + c)
	game.sim.answer(ask_area, c)


func give(o: String) -> void:
	if o == "spot":
		placing = true
	else:
		placing = false
		game.command(o, picked, Vector2.ZERO)


## Where the map picture sits: it fills the window, and grows around an area while you zoom in on it.
func lay_map(zoom: float, on: String) -> void:
	var win := map.get_viewport_rect().size
	var s := maxf(win.x / 1400.0, win.y / 737.0)
	var base := (win - Vector2(1400, 737) * s) / 2
	base.y = minf(0, win.y - 737 * s)
	map_pic.size = Vector2(1400, 737) * s
	map_pic.pivot_offset = Vector2.ZERO
	if on:
		var c: Vector2 = PIN[on] * s
		var k := pow(9.0, zoom)
		var from := base + c
		map_pic.scale = Vector2(k, k)
		map_pic.position = from.lerp(win / 2, smoothstep(0.0, 1.0, zoom)) - c * k
	else:
		map_pic.scale = Vector2.ONE
		map_pic.position = base
	map.modulate.a = 1.0 - smoothstep(0.75, 1.0, zoom)
	for k: String in cards:
		cards[k].visible = zoom < 0.05
		var at: Vector2 = base + PIN[k] * s + CARD[k]
		cards[k].position = at.clamp(Vector2(24, TOP), win - cards[k].size - Vector2(24, 24))
	dc_card.visible = zoom < 0.05
	dc_card.position = (base + DC * s + Vector2(-70, 26)).clamp(Vector2(24, TOP), win - dc_card.size - Vector2(24, 24))
	if capital.visible:
		for k: String in cards:
			cards[k].visible = false
		dc_card.visible = false
	pins.queue_redraw()


## Where an area is on the screen.
func pin(k: String) -> Vector2:
	return map_pic.position + PIN[k] * map_pic.size.x / 1400.0 * map_pic.scale.x


func on_dc(p: Vector2) -> bool:
	return (map_pic.position + DC * map_pic.size.x / 1400.0 * map_pic.scale.x).distance_to(p) < 34


## Which pin the mouse is on.
func pin_at(p: Vector2) -> String:
	for k: String in PIN:
		if pin(k).distance_to(p) < 60:
			return k
	return ""


func _draw_pins() -> void:
	for k: String in PIN:
		var c: Color = TONE[game.sim.state(k)]
		var p := pin(k)
		var beat := fmod(Time.get_ticks_msec() / 1000.0, 1.6) / 1.6
		pins.draw_circle(p, 9, Color(c, 0.95), true, -1, true)
		if k == game.chosen:  # what the keys point at
			pins.draw_arc(p, 22, 0, TAU, 48, AMBER, 3.5, true)
		pins.draw_arc(p, 14, 0, TAU, 40, INK, 3, true)
		if game.sim.state(k) != "calm":
			pins.draw_arc(p, 14 + beat * 26, 0, TAU, 48, Color(c, 1.0 - beat), 3, true)


func _status(k: String) -> String:
	var a: Border.Area = game.sim.areas[k]
	if game.sim.stakes.card and game.sim.stakes.card.area == k:
		return "A report needs you"
	if a.press:
		return "News crew here" if game.sim.press_ready(a) else "News crew coming"
	if a.groups.any(func(g: Border.Group) -> bool: return g.state == "down" and not g.helped):
		return "Someone collapsed"
	var sea: String = game.sim.sea.trouble(k, a)
	if sea:
		return sea
	if game.sim.trouble.here(k) and game.sim.trouble.here(k).heat:
		return Trouble.KINDS[game.sim.trouble.here(k).kind].tag.replace("\"", "")
	if not a.open:
		return "Gate closed"
	var towns: String = game.sim.stakes.mood_of(k)
	if a.waiting() > 9:
		return "Line is too long"
	if towns != "coping":
		return "Towns %s" % towns
	if a.in_tent() >= game.sim.stakes.tent_room():
		return "Tent is full"
	return "Running smoothly" if game.sim.state(k) == "calm" else "Getting busy"


func _draw_tags() -> void:
	if game.mode != "area" or game.zooming:
		return
	var a: Border.Area = game.sim.areas[game.here]
	var used := panels()  # a name never covers a button, a panel, a sign or another name
	if game.scenes.sign_at.has_area():
		used.append(game.scenes.sign_at)
	var spot: Vector2 = game.chief_spot()  # you
	var top: Vector3 = game.shore.at(spot) + Vector3(0, 2.1, 0)
	if not game.cam.is_position_behind(top):
		var p: Vector2 = game.cam.unproject_position(top)
		var s := "You: %s" % game.chief_name(game.here)
		var size := hud.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
		var r := _free(Rect2(p + Vector2(-size.x / 2 - 8, -27), Vector2(size.x + 16, 23)), used)
		if r.has_area():
			over.draw_rect(r, Color(PAPER, 0.95))
			over.draw_string(hud.font, r.position + Vector2(8, 16), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
		over.draw_arc(game.cam.unproject_position(top - Vector3(0, 2.1, 0)), 19, 0, TAU, 32, PAPER, 2.5, true)
	for g in a.agents:
		if shop.visible:
			break  # their names would cover the build spots
		var w: Vector3 = game.shore.at(g.pos) + Vector3(0, 2.05, 0)
		if game.cam.is_position_behind(w):
			continue
		var p: Vector2 = game.cam.unproject_position(w)
		var on := g == picked
		var size := hud.font.get_string_size(g.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		var r := _free(Rect2(p + Vector2(-size.x / 2 - 7, -25), Vector2(size.x + 14, 21)), used)
		if not r.has_area():
			continue
		over.draw_rect(r, Color(AMBER, 0.95) if on else Color(INK, 0.78))
		over.draw_string(hud.font, r.position + Vector2(7, 15), g.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK if on else TEAL)
		if on:
			var f: Vector2 = game.cam.unproject_position(w - Vector3(0, 2.05, 0))
			over.draw_arc(f, 17, 0, TAU, 32, AMBER, 2.5, true)
	for g in a.groups:
		var s := ""
		var c := AMBER
		if g.state == "down" and not g.helped:
			s = "Needs help"
			c = RED
		elif g.state == "runner" and (g.spotted or g.pos.x < 24 and game.sim._seen(a, g)):  # only what your people or cameras see
			s = "On camera" if g.spotted else "Going around"
			c = RED
		elif g.state == "asking":
			s = "News"
		elif g.state == "custody" and g.pos.x > Jail.FRONT:
			s = "Detained"
		elif g.state == "line" and g.thirst > 0.6:
			s = "Thirsty"
		if not s:
			continue
		_tag(game.world.at(g.pos.x, g.pos.y) + Vector3(0, 2.0, 0), s, c, used)
	for q: Array in game.shore.tags():
		_tag(q[0], q[1], RED if q[2] else AMBER, used)
	if placing:
		var m := over.get_local_mouse_position()
		over.draw_arc(m, 13, 0, TAU, 32, AMBER, 2.5, true)
		over.draw_string(hud.font, m + Vector2(20, 5), "Click where %s should go" % (picked.name if picked else "everyone"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER)


## A few words over a place, above whatever is written there already.
func _tag(w: Vector3, s: String, c: Color, used: Array[Rect2]) -> void:
	if game.cam.is_position_behind(w):
		return
	var size := hud.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var p: Vector2 = game.cam.unproject_position(w) - Vector2(size.x / 2, 8)
	var r := _free(Rect2(p + Vector2(-6, -15), size + Vector2(12, 4)), used)
	if not r.has_area():
		return
	over.draw_rect(r, Color(INK, 0.78))
	over.draw_string(hud.font, r.position + Vector2(6, 15), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)


## The nearest free place at or above r, which is then taken. Nothing when it would end up too far from whoever it belongs to.
func _free(r: Rect2, used: Array[Rect2]) -> Rect2:
	for i in 5:
		if not used.any(func(o: Rect2) -> bool: return o.intersects(r)):
			used.append(r)
			return r
		r.position.y -= 23
	return Rect2()


## The agent under the mouse in the overhead view.
func agent_at(p: Vector2) -> Border.Agent:
	var best: Border.Agent
	var d := 34.0
	for g: Border.Agent in game.sim.areas[game.here].agents:
		for up in [0.9, 2.3]:
			var q: Vector2 = game.cam.unproject_position(game.shore.at(g.pos) + Vector3(0, up, 0))
			if q.distance_to(p) < d:
				d = q.distance_to(p)
				best = g
	return best


func tick(dt: float) -> void:
	var up: bool = game.mode != "ground"
	visible = up or game.zooming
	map.visible = game.mode == "map" or game.map_zoom < 1.0
	var area: bool = game.mode == "area" and not game.zooming
	side.visible = area and not shop.visible  # build spots would be under it
	get_node("others").visible = area and not capital.visible
	over.visible = area
	get_node("top").visible = up
	news_box.visible = up and not hud.radio.visible and not capital.visible
	if not up:
		capital.visible = false
	help.visible = up
	strip.tick(dt)
	over.queue_redraw()
	pins.queue_redraw()
	for k in bars:
		bars[k].queue_redraw()
	shop.tick()
	_slow -= dt
	if not visible:
		hud.radio_small(false)
		hud.radio.modulate.a = 1.0
		hud.radio.position = Vector2(44, map.get_viewport_rect().size.y - 40 - hud.radio.size.y)
	if _slow > 0 or not visible:
		return
	_slow = 0.15
	var sim: Border = game.sim
	var h: float = sim.hour()
	clock.text = "Day %d of %d  %02d:%02d" % [sim.day, Stakes.TERM, int(h), int(h * 60) % 60]
	var st := sim.stakes
	money_button.text = "Washington  $%dk" % ceili(st.money)
	build_button.text = "B  Build and hire  $%dk" % game.sim.works.fund
	var bad := st.way_back()
	order_line.text = "Washington's order: %s  (%s)" % [st.order.text, st.progress()] if not bad else ("Today's order is broken: %s." % st.snag.what if st.snag.has("gone") else "Order in trouble: %s. For half the reward, %s  (%s)" % [st.snag.what, st.order.back, bad])
	tint(order_line, "font_color", RED if bad else PAPER)
	warn_line.text = st.warning(sim)
	dc_text.text = "%s: %s\n$%dk in hand" % [st.order.short, bad if bad else st.progress(), ceili(st.money)]
	town_chip.text = "%s: %s" % [Border.TOWNS[game.here] if game.here else "", st.mood_of(game.here) if game.here else ""]
	if game.here:
		for s in ["font_color", "font_hover_color"]:
			tint(town_chip, s, Capital.town_tone(st.mood_of(game.here)))
	if capital.visible:
		capital.refresh()
	shop.refresh()
	vow_text.visible = not sim.newsroom.vows.is_empty()
	vow_text.text = "Promised until 07:00. Breaking it costs double:\n" + sim.newsroom.summary()
	if rules_box.visible:
		rules_box.reset_size()
	_choice_tick()
	for i in 3:
		_style(speed_buttons[i], game.pace == [0.0, 1.0, 3.0][i])
	for k: String in Border.KINDS:
		for r: String in Border.VERDICTS:
			_style(rule_buttons[k][r], sim.rules[k] == r, {"in": TEAL, "process": AMBER, "back": RED}[r])
	for i in 2:
		_style(care_buttons[i], sim.careful == (i == 1))
	for r: String in force_buttons:
		_style(force_buttons[r], sim.trouble.rule == r, {"calm": TEAL, "fair": AMBER, "hard": RED}[r])
	for k: String in cards:
		var a: Border.Area = sim.areas[k]
		var l: Label = cards[k].find_child("s", true, false)
		l.text = "%s\n%d waiting, %d in processing\n%s" % [_status(k), a.waiting(), a.in_tent(), Weather.NAMES.get(sim.weather.kind(k), "Clear")]
		others[k].get_parent().visible = k != game.here
		others[k].text = "%s: %s" % [Border.NAMES[k], _status(k).to_lower()]
		var c: Color = TONE[sim.state(k)]
		for s in ["font_color", "font_hover_color"]:
			tint(others[k], s, c)
		tint(l, "font_color", PAPER)
	if area:
		_area(sim.areas[game.here])
	var lines: Array[String] = []
	for q in sim.log.slice(0, 4):
		lines.push_front(("%s: %s" % [Border.NAMES[q.area], q.text]) if q.area else q.text)
	# long reports take room, so the oldest give way before the feed reaches the order list
	while true:
		news.text = "\n".join(lines)
		news_box.reset_size()
		var room := map.get_viewport_rect().size.y - 34 - (side.position.y + side.size.y)
		if game.mode != "area" or lines.size() < 2 or _feed_height() <= room:
			break
		lines.pop_front()
	_lay()
	help.text = "A D choose    W go in" if game.mode == "map" else ("E  Be %s    " % picked.name if picked else "") + "Tab  Be %s    Scroll to zoom    WASD moves" % game.chief_name(game.here) + "    Middle-drag looks around    B build    M map"
	# the news wants an answer
	var clear: bool = up and not game.zooming and not capital.visible
	if game.zooming or shop.visible:  # the build panel and its spots stay clear; opening a flag puts the panel away
		flags.close()
	flags.tick(up and not game.zooming)
	ask_area = flags.opened.area if flags.is_open("news") else ""
	ask.visible = clear and ask_area != ""
	choice.visible = clear and flags.is_open("report")
	if ask_area:
		var a: Border.Area = sim.areas[ask_area]
		ask_text.text = question(ask_area)
		ask_stand.text = _plain("Stand by it", Newsroom.STAND[Newsroom.firm(a.story)])
		ask_change.text = sim.newsroom.terms(sim, a)
		ask_change.disabled = not sim.newsroom.can_promise(sim, a)
		ask_change.modulate.a = 0.45 if ask_change.disabled else 1.0


func _feed_height() -> float:
	var font: Font = hud.font
	return font.get_multiline_string_size(news.text, HORIZONTAL_ALIGNMENT_LEFT, news.custom_minimum_size.x, 14).y + news.get_line_count() * news.get_theme_constant("line_spacing") + 22


## On the map the reports and the news sit above, clear of the area cards; over an area they sit below, clear of the people.
func _lay() -> void:
	var win := map.get_viewport_rect().size
	ask.reset_size()
	choice.reset_size()
	capital.reset_size()
	side.reset_size()  # the weather line comes and goes
	# clear of the order list over an area
	var left := side.position.x + side.size.x + 14 if game.mode == "area" else 24.0
	# it takes the place of the three buttons for the other areas
	capital.position = Vector2(maxf(left, (win.x - capital.size.x) / 2), TOP)
	flags.position = Vector2(win.x - 24 - flags.size.x, win.y - 64 - flags.size.y)
	for b: Control in [ask, choice]:
		if game.mode == "map":
			b.position = Vector2(38 + news_box.size.x, TOP)
		else:  # beside the news feed, never on it
			b.position = Vector2(maxf((win.x - b.size.x) / 2, 24 + news_box.size.x + 12), win.y - 64 - b.size.y - (hud.note_box.size.y if hud.note_box.visible else 0.0))
	news_box.position = Vector2(24, TOP if game.mode == "map" else win.y - 24 - news_box.size.y)
	_place_radio(win)


## Every panel that is open now. Nothing else may be drawn over these.
func panels() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in [get_node("top"), side, get_node("others"), rules_box, ask, choice, news_box, help, capital, shop, flags, strip.bar, strip.brief, game.scenes.box if game.scenes else null, hud.radio, hud.note_box]:
		if c and c.is_visible_in_tree():
			out.append(c.get_global_rect())
	return out


## The radio takes the first free place, and leaves out the picture when only a narrow one is left.
## With no place at all you only hear it.
func _place_radio(win: Vector2) -> void:
	if not hud.radio.visible:
		return
	var busy: Array[Rect2] = []
	for r in panels():
		if r != hud.radio.get_global_rect():
			busy.append(r)
	if game.mode == "map":
		for k in cards:
			busy.append(cards[k].get_global_rect())
		busy.append(dc_card.get_global_rect())
	for small in [false, true]:
		var z: Vector2 = hud.radio_size(small)
		var low := win.y - 40 - z.y
		var spots := [Vector2(24, TOP), Vector2(24, low), Vector2((win.x - z.x) / 2, low), Vector2(win.x - 24 - z.x, TOP)]
		if game.mode == "area":
			var x := side.position.x + side.size.x + 14
			spots = [Vector2(24, low), Vector2(x, low), Vector2(x, win.y - 10 - z.y), Vector2(x, win.y - 60 - z.y), Vector2(x, TOP), Vector2(x, TOP + 64)]
		for p: Vector2 in spots:
			if not busy.any(func(r: Rect2) -> bool: return r.grow(4).intersects(Rect2(p, z))):
				hud.radio_small(small)
				hud.radio.size = z
				hud.radio.position = p
				hud.radio.modulate.a = 1.0
				return
	hud.radio.modulate.a = 0.0


func _area(a: Border.Area) -> void:
	side_title.text = "%s, %s" % [Border.NAMES[a.key], Border.TOWNS[a.key]]
	side_sky.text = game.sim.weather.line(a.key)
	side_sky.visible = side_sky.text != ""
	if picked and not picked in a.agents:
		picked = null
	if crew_rows.get_child_count() != a.agents.size() + 1:
		_crew(a.agents.size() + 1)
	for i in a.agents.size() + 1:
		var b: Button = crew_rows.get_child(i)
		if i == 0:
			b.text = "Everyone"
			_style(b, picked == null)
		else:
			var g := a.agents[i - 1]
			b.text = "%-10s%s" % [g.name, TASKS.get(g.task, "")]
			_style(b, picked == g)
	var now := picked.order if picked else a.agents[0].order
	for i in 5:
		var same: bool = picked != null or a.agents.all(func(g: Border.Agent) -> bool: return g.order == now)
		_style(order_rows.get_child(i), (placing and i == 4) or (not placing and same and Border.ORDERS[i] == now))
	gate_button.text = ("G  Close the gate" + (" (breaks a promise)" if game.sim.newsroom.breaks(a.key, "closed") else "")) if a.open else "G  Open the gate"
	_style(gate_button, not a.open, RED)
	jail_button.text = "J  Jail: %d of %d" % [game.sim.trouble.jail.of_area(game.here).size(), Jail.PLACES]
	_style(jail_button, game.scenes.cells.open)
	_style(build_button, shop.visible)
