class_name Capital
extends PanelContainer
## Washington, opened from the map or the top bar: the President's news, today's order, the money and each state's towns.

const WIDTH := 920

var game: Node3D
var president: Label
var order_text: Label
var order_terms: Label
var money: Label
var pay_buttons: Array[Button] = []
var care_buttons: Array[Button] = []
var town_buttons := {}
var town_text := {}


func build(g: Node3D) -> void:
	game = g
	var desk: Desk = game.desk
	mouse_filter = Control.MOUSE_FILTER_STOP
	var look := StyleBoxFlat.new()
	look.bg_color = Color(Desk.INK, 0.96)
	look.set_corner_radius_all(3)
	look.content_margin_left = 22
	look.content_margin_right = 22
	look.content_margin_top = 16
	look.content_margin_bottom = 18
	add_theme_stylebox_override("panel", look)
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	v.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := desk._title("Washington DC", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(desk._button("Close", func() -> void: visible = false))

	v.add_child(desk._title("The President's news"))
	president = _text(v, 16)
	v.add_child(desk._title("Today's order"))
	order_text = _text(v, 19)
	order_terms = _text(v, 14, Color(Desk.PAPER, 0.75))

	v.add_child(desk._title("Your money"))
	money = _text(v, 15)
	var g1 := _grid(v, 4)
	_label(g1, "Agents' pay")
	for i in 3:
		var b := desk._button("%s $%dk" % [Stakes.PAY_NAMES[i], Stakes.PAY_COST[i]], func() -> void: game.sim.stakes.set_pay(game.sim, i))
		b.tooltip_text = ["Slow checks, slow help", "As it is", "Quick checks, quick help"][i]
		pay_buttons.append(b)
		g1.add_child(b)
	_label(g1, "Shelter and medical")
	for i in 3:
		var b := desk._button("%s $%dk" % [Stakes.CARE_NAMES[i], Stakes.CARE_COST[i]], func() -> void: game.sim.stakes.set_care(game.sim, i))
		care_buttons.append(b)
		g1.add_child(b)
	_text(v, 13, Color(Desk.PAPER, 0.65)).text = "Pay sets how fast papers are checked and water arrives. Shelter sets the tent's room, how fast the line gets thirsty and how many leave it needing a hospital."

	v.add_child(desk._title("Each state: money for hospitals and towns"))
	var g2 := _grid(v, 5)
	for k: String in Border.AREAS:
		_label(g2, Border.NAMES[k])
		town_buttons[k] = []
		for i in 3:
			var b := desk._button("%s $%dk" % [Stakes.TOWN_NAMES[i], Stakes.TOWN_COST[i]], func() -> void: game.sim.stakes.set_support(game.sim, k, i))
			town_buttons[k].append(b)
			g2.add_child(b)
		var l: Label = desk.hud.label(14)
		l.custom_minimum_size = Vector2(500, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		g2.add_child(l)
		town_text[k] = l
	_text(v, 13, Color(Desk.PAPER, 0.65)).text = "Everyone who comes in adds to rents and to the hospitals. Money and quiet days take it off again. Overwhelmed towns for %d evenings in a row ends your career." % Stakes.STRAIN_DAYS


func _text(v: Container, size: int, tone := Desk.PAPER) -> Label:
	var l: Label = game.desk.hud.label(size, tone)
	l.custom_minimum_size = Vector2(WIDTH, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	return l


func _grid(v: Container, n: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = n
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	return g


func _label(g: Container, s: String) -> void:
	var l: Label = game.desk.hud.label(15)
	l.text = s + " "
	g.add_child(l)


func refresh() -> void:
	var sim: Border = game.sim
	var s := sim.stakes
	president.text = s.president
	order_text.text = s.order.text
	order_terms.text = "%s. Keep it: Washington +%d%s. Break it: Washington -%d%s. There is a way back for half." % [s.progress().capitalize() if s.order.id == "shelter" else s.progress(), s.order.trust, " and $%dk" % s.order.money if s.order.money else "", s.price(), ", more because you missed the last one" if s.row else ""]
	if s.snag:
		order_terms.text = "%s: %s. %s" % ["Broken" if s.snag.has("gone") else "In trouble", s.snag.what, "It is too late to make up for it: Washington -%d." % s.price() if s.snag.has("gone") else "The way back: %s (%s). That still brings Washington +%d%s." % [s.order.back, s.way_back(), s.order.trust / 2, " and $%dk" % (s.order.money / 2) if s.order.money else ""]]
	order_terms.add_theme_color_override("font_color", Desk.RED if s.snag else Color(Desk.PAPER, 0.75))
	money.text = "In hand: $%dk.   You spend $%dk a day.   Washington pays each morning, more when it trusts you: at today's trust, $%dk." % [ceili(s.money), s.daily_cost(), s.income(sim)]
	for i in 3:
		game.desk._style(pay_buttons[i], s.pay == i)
		game.desk._style(care_buttons[i], s.care == i)
	for k: String in Border.AREAS:
		for i in 3:
			game.desk._style(town_buttons[k][i], s.support[k] == i)
		var t: Dictionary = s.towns[k]
		var l: Label = town_text[k]
		l.text = "  %s %d:  hospitals %d, rent %d, news %d" % [s.mood_of(k).capitalize(), s.pressure(k), t.hospitals, t.costs, t.media]
		l.add_theme_color_override("font_color", town_tone(s.mood_of(k)))


static func town_tone(mood: String) -> Color:
	return {"coping": Desk.TEAL, "strained": Desk.AMBER, "overwhelmed": Desk.RED}[mood]
