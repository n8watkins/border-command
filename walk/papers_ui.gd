class_name PapersUi
extends CanvasLayer
## Someone's papers, held up in front of you: the papers on the left, the person beside them, what they say and what you decide on the right.
## The border goes on while you read. Rules and texts are in papers.gd.

const SIZE := Vector2(1600, 900)  # laid out for this, and centered on anything larger
const FACE := Vector2(1040, 235)  # where the person's face is on the screen while you compare
const INK := Color(0.13, 0.15, 0.20)
const FADED := Color(0.13, 0.15, 0.20, 0.62)
const PAPER := Color(0.93, 0.91, 0.85)
const RED := Color(0.80, 0.10, 0.08)
const GREEN := Color(0.10, 0.50, 0.25)
const TINT := {"Vandara": Color(0.66, 0.78, 0.76), "Ostrel": Color(0.82, 0.76, 0.62), "Caldova": Color(0.74, 0.74, 0.84), "Merrin": Color(0.80, 0.70, 0.70)}
const LABEL := {"name": "Name", "born": "Born", "number": "Number", "until": "Good until", "office": "Issued by", "stamp": "Stamp", "photo": "Photo", "where": "Going to", "stay": "Stay"}

var game: Node3D
var on := false
var g: Border.Group
var f: Papers.File
var page: Control
var type: Font  # typed words, as on a form
var sure := false  # you are about to detain them
var said := ""
var refused := ""
var hover := Vector2(-1, -1)
var at := ""  # the field the keys point at
var hits: Array[Dictionary] = []  # what can be clicked, last drawn on top: {"kind", "id", "xf", "rect"}
var photos := {}  # body -> Texture2D, null while it is being taken
var t := 0.0
var _xf := Transform2D()
var _heard := ""  # the last caption, spoken before or while you read


func build(g_: Node3D) -> void:
	game = g_
	layer = 3
	visible = false
	type = game.hud.font
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	page.draw.connect(_draw)


# ---------------------------------------------------------------- opening and closing
## As soon as you talk to someone, so the photo is ready when you ask, whoever is on it.
func prepare(who: Border.Group) -> void:
	g = who
	f = game.sim.checks.of(game.sim, g)
	if f:
		photo(body())


## What you know so far, for the talk.
func seen(who: Border.Group) -> String:
	if not who.file or who.file.marks.is_empty():
		return "You have seen the papers."
	var n := who.file.unexplained().size()
	return "You have seen the papers. %s" % ("Everything you marked was explained." if n == 0 else "%d %s without an explanation." % [n, "thing" if n == 1 else "things"])


func open(who: Border.Group) -> void:
	g = who
	f = game.sim.checks.show(game.sim, g)
	if not f:
		return
	on = true
	visible = true
	sure = false
	refused = ""
	at = ""
	t = 0.0
	_heard = game.hud.note_text.text
	_says(f.words.age.replace("Here.", "Here, %s." % ("officer" if game.sim.driven else "Chief")))
	photo(body())
	game.hud.visible = false
	game.scenes.layer_.visible = false  # the signs over trouble would show through
	game.you.visible = false
	game.set_mouse()


## Put the papers away. The talk goes on where it was.
func close() -> void:
	if not on:
		return
	on = false
	visible = false
	said = ""
	game.hud.visible = true
	game.scenes.layer_.visible = true
	game.you.visible = game.mode == "ground"
	var p: Person = game.folk.body_of(g)
	if p and game.mode == "ground":
		_aim(p, page.size / 2 + Vector2(0, -60), 74.0)
	game.set_mouse()


func _says(text: String, child := false, wait := 0.0) -> void:
	said = text
	var p: Person = game.folk.people.get("g%d_%d" % [g.id, 1 if child else 0])
	if p:
		game.voices.say(p, Voices.of(g, p.part), text, wait)


## You have asked them something about the papers, so they do not start on their story any more.
func answering() -> bool:
	return on and (f.heard.size() > 1 or not f.asked.is_empty())


## Whose picture is on the card: their own body, or someone else's.
func body(right := false) -> String:
	var own: String = game.folk.body(g, 0)
	var all: Array = Folk.BODIES.get(g.looks[0], [own])
	if right or f.card.photo == 0 or all.size() < 2:
		return own
	return all[(all.find(own) + 1 + f.card.photo % (all.size() - 1)) % all.size()]


## Takes the picture for a card, once for each body.
func photo(who: String) -> Texture2D:
	if who in photos or DisplayServer.get_name() == "headless":
		return photos.get(who)
	photos[who] = null
	_shoot(who)
	return null


func _shoot(who: String) -> void:
	var box := SubViewport.new()
	box.size = Vector2i(260, 330)
	box.own_world_3d = true
	box.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(box)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.72, 0.76, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.55
	box.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.5, PI + 0.35, 0)
	sun.light_energy = 0.9
	box.add_child(sun)
	var p := Person.new()
	box.add_child(p)
	p.setup(who, who.begins_with("mother"))
	var cam := Camera3D.new()
	cam.fov = 24
	box.add_child(cam)
	cam.current = true
	for i in 4:
		await get_tree().process_frame
		cam.position = p.eyes() + Vector3(0, -0.05, -1.15)
		cam.rotation = Vector3(0, PI, 0)
	await RenderingServer.frame_post_draw
	var img := box.get_texture().get_image()
	if img and not img.is_empty():
		photos[who] = ImageTexture.create_from_image(img)
	box.queue_free()


## Behind the loading screen of a browser: take one picture, so the first real one does not stop the game.
func rehearse() -> void:
	photo("worker")


# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	if not on:
		return
	t += dt
	if game.talk_with != g or not g.state in ["line", "check", "coming"]:
		close()
		return
	# a browser may only now hand over the mouse that was asked for before the papers came out
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		game.set_mouse()
	# their story, when they are still telling it as you open the papers
	var line: String = game.hud.note_text.text
	if line != _heard:
		_heard = line
		if ": " in line and not answering():
			said = line.get_slice(": ", 1)
	var p: Person = game.folk.body_of(g)
	if p:
		# closer in, so the face is about as large as the photo
		var far: float = p.eyes().distance_to(game.cam.position)
		var near := clampf(rad_to_deg(2.0 * atan(page.size.y / 2.0 / (560.0 * far))), 24.0, 74.0)
		var fov := lerpf(74.0, near, smoothstep(0.0, 0.3, t))
		_aim(p, (page.size - SIZE) / 2 + FACE, fov)
		game.cam.fov = fov
	page.queue_redraw()


## Turn so that their face is at this place on the screen.
func _aim(p: Person, spot: Vector2, fov: float) -> void:
	var d: Vector3 = p.eyes() - game.cam.position
	var lens := page.size.y / 2.0 / tan(deg_to_rad(fov) / 2.0)
	game.yaw = atan2(-d.x, -d.z) + atan((spot.x - page.size.x / 2.0) / lens)
	game.pitch = atan2(d.y, Vector2(d.x, d.z).length()) - atan((page.size.y / 2.0 - spot.y) / lens)


# ---------------------------------------------------------------- keys and mouse
func _input(e: InputEvent) -> void:
	if not on or game.auto:
		return
	if e is InputEventMouse:
		hover = e.position
		at = ""
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var h := hit(hover)
			if h:
				use(h.kind, h.id)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and key(e.physical_keycode, e.shift_pressed):
		get_viewport().set_input_as_handled()


## True when the key did something here.
func key(k: int, back := false) -> bool:
	if sure:
		if k in [KEY_9, KEY_ENTER]:
			use("do", "cuff")
		elif k in [KEY_ESCAPE, KEY_TAB, KEY_E]:
			use("do", "wait")
		return k in [KEY_ESCAPE, KEY_TAB, KEY_E, KEY_SPACE] or k >= KEY_0 and k <= KEY_9 or k == KEY_ENTER
	if k >= KEY_1 and k <= KEY_3:
		use("do", ["in", "process", "back"][k - KEY_1])
	elif k >= KEY_4 and k <= KEY_8:
		var q: String = Papers.ASK[k - KEY_4]
		if q in f.words:
			use("ask", q)
	elif k == KEY_9:
		use("do", "detain")
	elif k == KEY_E:
		use("do", "explain")
	elif k == KEY_ESCAPE:
		use("do", "away")
	elif k == KEY_TAB:
		var list := fields()
		at = list[posmod(list.find(at) + (-1 if back else 1), list.size())] if at else list[-1 if back else 0]
	elif k == KEY_SPACE:
		if at:
			use("field", at)
	else:
		return false
	return true


func use(kind: String, id: String) -> void:
	var c: Papers = game.sim.checks
	refused = ""
	match kind:
		"field":
			c.mark(f, id)
		"ask":
			_says(c.question(f, id), id == "child", game.voices.you("Who is waiting for you?" if id == "child" else Papers.QUESTIONS[id]) + 0.2)
		"do":
			match id:
				"in", "process", "back":
					close()
					game.choose(1 + Border.VERDICTS.find(id))
				"explain":
					var next := unasked()
					if next:
						_says(c.explain(f, next), false, game.voices.you("Can you explain this?") + 0.2)
				"away":
					close()
					game._choices()
				"detain":
					sure = true
				"wait":
					sure = false
				"cuff":
					_detain()


func _detain() -> void:
	refused = game.sim.checks.detain(game.sim, game.here, g)
	if refused:
		sure = false
		return
	close()
	game.talk_with = null
	game.hud.choices("", [])
	game.you.do("right", "halt", 2.0)
	game.hud.note("Detained. An agent takes them to the jail.")


## The first thing you marked and did not ask about yet.
func unasked() -> String:
	for m in f.marks:
		if not m in f.asked:
			return m
	return ""


## Everything that can be marked, in reading order.
func fields() -> Array[String]:
	var out: Array[String] = []
	for x in ["photo", "name", "born", "number", "until", "office", "stamp"]:
		out.append("card." + x)
	for x in ["name", "what", "who", "where", "stay", "number", "until", "office", "stamp"]:
		out.append("second." + x)
	for x in ["age"] + Papers.ASK:
		if x in f.heard:
			out.append("say." + x)
	return out


func hit(p: Vector2) -> Dictionary:
	for i in range(hits.size() - 1, -1, -1):
		if hits[i].rect.has_point(hits[i].xf.affine_inverse() * p):
			return hits[i]
	return {}


# ---------------------------------------------------------------- words for things
func value(field: String) -> String:
	var where := field.get_slice(".", 0)
	var x := field.get_slice(".", 1)
	var d: Dictionary = f.say if where == "say" else (f.card if where == "card" else f.second)
	return Papers.date(d[x]) if x in ["born", "until"] else str(d[x])


func called(field: String) -> String:
	var where := field.get_slice(".", 0)
	var x := field.get_slice(".", 1)
	if where == "say":
		return "Answer: " + Papers.SAID[x].to_lower()
	var paper: String = "Card" if where == "card" else Papers.KINDS[f.kind].short.capitalize()
	return "%s: %s" % [paper, LABEL.get(x, Papers.KINDS[f.kind].get(x, x)).to_lower()]


# ---------------------------------------------------------------- drawing
func _to(xf: Transform2D) -> void:
	_xf = xf
	page.draw_set_transform_matrix(xf)


func _text(p: Vector2, s: String, size: int, tone: Color, font: Font = null, width := -1.0, side := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	page.draw_string(font if font else type, p, s, side, width, size, tone)


func _hit(kind: String, id: String, r: Rect2) -> bool:
	hits.append({"kind": kind, "id": id, "xf": _xf, "rect": r})
	return not sure and r.has_point(_xf.affine_inverse() * hover)


func _draw() -> void:
	if not on:
		return
	hits.clear()
	var o := (page.size - SIZE) / 2
	# everything but the person in front of you goes darker
	_to(Transform2D())
	page.draw_rect(Rect2(0, 0, o.x + 905, page.size.y), Color(0.01, 0.015, 0.02, 0.66))
	page.draw_rect(Rect2(o.x + 1180, 0, page.size.x - o.x - 1180, page.size.y), Color(0.01, 0.015, 0.02, 0.94))
	var up := pow(1.0 - clampf(t / 0.22, 0.0, 1.0), 3.0) * 700.0  # they are handed to you from below
	var put := func(p: Vector2, turn: float) -> void: _to(Transform2D(turn, o + p + Vector2(0, up)))
	put.call(Vector2(40, 44), -0.012)
	_card()
	put.call(Vector2(548, 34), 0.010)
	_second()
	for i in f.proofs.size():
		put.call(Vector2(44 + i * 14, 392 + i * 16), 0.006 - i * 0.02)
		_proof(f.proofs[i])
	if f.proofs.is_empty() and not sure:
		put.call(Vector2(44, 430), 0.0)
		_text(Vector2(0, 20), "Point at anything that looks wrong and click it.", 16, Hud.PAPER)
		_text(Vector2(0, 46), "Then ask about it. Honest people can explain.", 16, Color(Hud.PAPER, 0.75))
		_text(Vector2(0, 74), "Keys: Tab moves, Space marks.", 14, Color(Hud.PAPER, 0.6))
	_to(Transform2D(0.0, o))
	_guide()
	_speech()
	_answers()
	if sure:
		_sure()


## One line of a form: a small label, a typed value, and the place to mark.
func _row(field: String, p: Vector2, w: float, size := 18) -> void:
	var x := field.get_slice(".", 1)
	_text(p + Vector2(0, 11), LABEL.get(x, Papers.KINDS[f.kind].get(x, x)).to_upper(), 11, FADED)
	_text(p + Vector2(0, 31), value(field), size, INK, null, w)
	_mark(field, Rect2(p + Vector2(-8, -3), Vector2(w + 12, 42)))


## Shows what the mouse or the keys are on, and the ring you drew around it.
func _mark(field: String, r: Rect2) -> void:
	if _hit("field", field, r) or at == field:
		page.draw_rect(r, Color(0.85, 0.50, 0.05, 0.20))
		page.draw_rect(r, Color(0.85, 0.50, 0.05, 0.9), false, 2.0)
	if not field in f.marks:
		return
	var fine := f.mark_state(field) == "proof"
	var tone := GREEN if fine else RED
	var c := r.get_center()
	var pts := PackedVector2Array()
	for i in 40:  # a pen ring that does not quite close where it began
		var a := -2.4 + TAU * 1.04 * i / 39.0
		pts.append(c + Vector2(cos(a) * (r.size.x / 2 + 3 + i * 0.07), sin(a) * (r.size.y / 2 + 1 + i * 0.09)))
	page.draw_polyline(pts, tone, 3.0, true)
	if fine:
		var k := r.position + Vector2(r.size.x - 4, 4)
		page.draw_polyline(PackedVector2Array([k + Vector2(-9, 0), k + Vector2(-3, 7), k + Vector2(9, -9)]), tone, 4.0, true)


func _sheet(size: Vector2, tone: Color, round_ := 3) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = tone
	s.set_corner_radius_all(round_)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 14
	s.shadow_offset = Vector2(3, 7)
	page.draw_style_box(s, Rect2(Vector2.ZERO, size))


func _card() -> void:
	var tint: Color = TINT[f.country]
	var size := Vector2(484, 316)
	_sheet(size, tint.lerp(Color.WHITE, 0.45), 14)
	for i in 9:  # fine waves in the background, as on anything hard to copy
		var pts := PackedVector2Array()
		for x in 49:
			pts.append(Vector2(6 + x * 9.8, 76 + i * 27 + sin(x * 0.32 + i * 0.7) * 11))
		page.draw_polyline(pts, Color(tint.darkened(0.25), 0.28), 1.2, true)
	var band := StyleBoxFlat.new()
	band.bg_color = tint.darkened(0.62)
	band.corner_radius_top_left = 14
	band.corner_radius_top_right = 14
	page.draw_style_box(band, Rect2(0, 0, size.x, 42))
	_text(Vector2(18, 28), f.country.to_upper(), 19, Color.WHITE)
	_text(Vector2(0, 27), "IDENTITY CARD", 14, Color(1, 1, 1, 0.85), null, size.x - 18, HORIZONTAL_ALIGNMENT_RIGHT)
	_picture(Rect2(18, 56, 148, 188), body())
	_mark("card.photo", Rect2(18, 56, 148, 188))
	_row("card.name", Vector2(186, 54), 280)
	_row("card.born", Vector2(186, 102), 170)
	_row("card.number", Vector2(186, 150), 170)
	_row("card.until", Vector2(186, 198), 170)
	_row("card.office", Vector2(24, 262), 240)
	_stamp(Vector2(415, 246), 46, f.card.stamp, f.card.office, -0.22)
	_mark("card.stamp", Rect2(365, 196, 100, 100))


func _second() -> void:
	var k: Dictionary = Papers.KINDS[f.kind]
	var size := Vector2(338, 590)
	_sheet(size, PAPER)
	page.draw_rect(Rect2(14, 14, size.x - 28, size.y - 28), Color(INK, 0.35), false, 1.5)
	_text(Vector2(0, 46), k.title.to_upper(), 21, INK, null, size.x, HORIZONTAL_ALIGNMENT_CENTER)
	page.draw_line(Vector2(30, 60), Vector2(size.x - 30, 60), Color(INK, 0.5), 1.5)
	var y := 74.0
	for x in ["name", "what", "who", "where", "stay", "number", "until", "office"]:
		_row("second." + x, Vector2(32, y), 170 if x in ["until", "number"] else 280)
		y += 49
	_stamp(Vector2(262, 512), 50, f.second.stamp, f.second.office, 0.16)
	_mark("second.stamp", Rect2(208, 458, 108, 108))
	# whoever wrote it signed it
	var pts := PackedVector2Array()
	for i in 34:
		pts.append(Vector2(38 + i * 3.6, 530 + sin(i * 1.1 + g.id) * 9 * cos(i * 0.37 + g.id)))
	page.draw_polyline(pts, Color(0.10, 0.16, 0.42, 0.85), 2.0, true)
	page.draw_line(Vector2(32, 548), Vector2(180, 548), Color(INK, 0.4), 1.0)


func _proof(p: Dictionary) -> void:
	var size := Vector2(480, 232)
	_sheet(size, Color(0.97, 0.96, 0.92))
	_text(Vector2(22, 34), p.title.to_upper(), 18, GREEN.darkened(0.3))
	page.draw_line(Vector2(22, 44), Vector2(size.x - 22, 44), Color(INK, 0.4), 1.5)
	var y := 54.0
	for r: Array in p.rows:
		_text(Vector2(22, y + 11), r[0].to_upper(), 11, FADED)
		_text(Vector2(22, y + 33), r[1], 18, INK, null, 300)
		y += 54
	if p.has("photo"):
		_picture(Rect2(204, 118, 82, 104), body(true))
	if p.stamp:
		_stamp(Vector2(398, 148), 46, p.stamp, "", 0.2)


func _picture(r: Rect2, who: String) -> void:
	var tex := photo(who)
	if tex:
		page.draw_texture_rect(tex, r, false)
	else:  # not developed yet
		page.draw_rect(r, Color(0.72, 0.76, 0.78))
		page.draw_circle(r.get_center() - Vector2(0, r.size.y * 0.1), r.size.x * 0.2, Color(0.5, 0.54, 0.57), true, -1, true)
	page.draw_rect(r, Color(INK, 0.6), false, 1.5)


func _stamp(c: Vector2, r: float, shape: String, office: String, turn: float) -> void:
	var ink := Color(0.32, 0.14, 0.46, 0.82)
	var n: int = {"round": 48, "hexagon": 6, "square": 4, "diamond": 4, "triangle": 3}[shape]
	var from: float = turn + {"square": PI / 4, "triangle": -PI / 2, "diamond": 0.0}.get(shape, 0.0)
	var mid := c + (Vector2(0, r * 0.15) if shape == "triangle" else Vector2.ZERO)
	for q: Array in [[1.0, 3.5], [0.82, 1.6]]:
		var pts := PackedVector2Array()
		for i in n + 1:
			pts.append(mid + Vector2.from_angle(from + TAU * i / n) * r * q[0])
		page.draw_polyline(pts, ink, q[1] * r / 46.0, true)
	var star := PackedVector2Array()
	for i in 10:
		star.append(mid + Vector2.from_angle(turn - PI / 2 + TAU * i / 10) * r * (0.34 if i % 2 == 0 else 0.15))
	page.draw_colored_polygon(star, ink)


## What good papers look like, to compare with.
func _guide() -> void:
	var r := Rect2(40, 672, 846, 196)
	page.draw_rect(r, Color(Hud.INK, 0.86))
	page.draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Hud.AMBER)
	_text(Vector2(64, 702), "HOW IT SHOULD BE", 15, Hud.AMBER)
	_text(Vector2(64, 702), "Today is " + Papers.date(Papers.today(game.sim)), 18, Hud.PAPER, null, 800, HORIZONTAL_ALIGNMENT_RIGHT)
	var x := 64.0
	for kind: String in ["card", f.kind]:
		var k: Dictionary = Papers.KINDS[kind]
		_text(Vector2(x, 740), k.title, 18, Hud.PAPER)
		_text(Vector2(x, 772), "Number like " + ("AB-123456" if kind == "card" else k.form[0] + "-26-1234"), 16, Color(Hud.PAPER, 0.85))
		_text(Vector2(x, 800), "Issued by " + k.office, 16, Color(Hud.PAPER, 0.85))
		_text(Vector2(x, 840), "Its stamp:", 16, Color(Hud.PAPER, 0.85))
		var c := Vector2(x + 134, 835)
		page.draw_circle(c, 26, PAPER, true, -1, true)
		_stamp(c, 20, k.stamp, "", 0.0)
		x += 420


## What they just said, below their face.
func _speech() -> void:
	if said == "":
		return
	var w := 252.0
	var h := type.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 17).y
	var r := Rect2(917, 640, w, h + 26)
	page.draw_rect(r, Color(Hud.INK, 0.88))
	page.draw_colored_polygon(PackedVector2Array([Vector2(1030, 641), Vector2(1056, 641), Vector2(1043, 624)]), Color(Hud.INK, 0.88))
	page.draw_multiline_string(type, r.position + Vector2(14, 28), said, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 17, -1, Hud.PAPER)


func _button(kind: String, id: String, cap: String, text: String, r: Rect2, live := true, tone := Hud.PAPER) -> void:
	if live and _hit(kind, id, r):
		page.draw_rect(r, Color(Hud.AMBER, 0.24))
		page.draw_rect(r, Hud.AMBER, false, 1.5)
	else:
		page.draw_rect(r, Color(1, 1, 1, 0.07 if live else 0.03))
	var w := maxf(28.0, type.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14)
	var k := Rect2(r.position + Vector2(8, (r.size.y - 26) / 2), Vector2(w, 26))
	page.draw_rect(k, Color(Hud.PAPER, 0.85 if live else 0.3), false, 1.5)
	_text(k.position + Vector2(0, 19), cap, 15, Color(Hud.PAPER, 1.0 if live else 0.35), null, w, HORIZONTAL_ALIGNMENT_CENTER)
	_text(r.position + Vector2(w + 20, r.size.y / 2 + 6), text, 16, tone if live else Color(tone, 0.35), null, r.size.x - w - 24)


## The right side: their answers, what you marked, and what you can do.
func _answers() -> void:
	var x := 1204.0
	var w := 372.0
	_text(Vector2(x, 48), "WHAT THEY SAY", 15, Hud.AMBER)
	var y := 60.0
	for q: String in ["age"] + Papers.ASK:
		if not q in f.words:
			continue
		var r := Rect2(x, y, w, 40)
		if q in f.heard:
			page.draw_rect(r, Color(PAPER, 0.92))
			_text(r.position + Vector2(12, 26), Papers.SAID[q], 14, FADED)
			_text(r.position + Vector2(0, 26), value("say." + q), 17, INK, null, w - 14, HORIZONTAL_ALIGNMENT_RIGHT)
			_mark("say." + q, r.grow(-2))
		else:
			_button("ask", q, str(4 + Papers.ASK.find(q)), Papers.QUESTIONS[q], r)
		y += 45
	y = 356
	_text(Vector2(x, y), "LOOKS WRONG", 15, Hud.AMBER)
	y += 12
	if f.marks.is_empty():
		_text(Vector2(x, y + 22), "Nothing marked.", 16, Color(Hud.PAPER, 0.6))
	for m in f.marks.slice(maxi(0, f.marks.size() - 4)):
		var state := f.mark_state(m)
		_text(Vector2(x, y + 20), called(m), 16, Hud.PAPER, null, 236)
		_text(Vector2(x, y + 20), {"open": "not asked", "proof": "explained", "none": "no proof"}[state], 15, {"open": Color(Hud.PAPER, 0.6), "proof": Color(0.45, 0.85, 0.55), "none": Color(1.0, 0.5, 0.42)}[state], null, w, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 27
	_button("do", "explain", "E", "Ask about it", Rect2(x, 486, w, 40), unasked() != "")
	y = 566
	_text(Vector2(x, y), "YOUR DECISION", 15, Hud.AMBER)
	_text(Vector2(x, y), "rule: " + Border.VERDICT_NAMES[game.sim.rules[g.kind]].to_lower(), 14, Color(Hud.PAPER, 0.65), null, w, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 12
	for q: Array in [["in", "1", "Let them in"], ["process", "2", "Send to processing"], ["back", "3", "Turn them back"], ["detain", "9", "Detain them"]]:
		_button("do", q[0], q[1], q[2], Rect2(x, y, w, 44), true, Color(1.0, 0.62, 0.55) if q[0] == "detain" else Hud.PAPER)
		y += 49
	if refused:
		_text(Vector2(x, y + 18), refused + ".", 15, Color(1.0, 0.5, 0.42))
	_button("do", "away", "Esc", "Give the papers back", Rect2(x, 828, w, 40))


## Before the handcuffs: what you have against them.
func _sure() -> void:
	hits.clear()
	# below the card, so you can still compare it with the person
	page.draw_rect(Rect2(1180, -page.size.y, page.size.x, page.size.y * 3), Color(0, 0, 0, 0.6))
	var r := Rect2(40, 440, 846, 428)
	page.draw_rect(r, Color(Hud.INK, 1.0))
	page.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color(1.0, 0.36, 0.28))
	var x := r.position.x + 34
	_text(Vector2(x, 494), "Detain them?", 26, Hud.PAPER)
	var list := f.unexplained()
	if list:
		_text(Vector2(x, 536), "What you write down as the reason:", 16, Color(Hud.PAPER, 0.75))
	else:
		page.draw_multiline_string(type, Vector2(x, 540), "You have nothing against them that they did not explain.\nHolding someone without a reason costs trust.", HORIZONTAL_ALIGNMENT_LEFT, 778, 17, -1, Color(1.0, 0.62, 0.55))
	var y := 574.0
	for m in list.slice(0, 4):
		_text(Vector2(x, y), called(m), 17, Hud.PAPER, null, 240)
		_text(Vector2(x + 250, y), {"photo": "not the same face", "stamp": "wrong stamp"}.get(m.get_slice(".", 1), value(m)), 17, Hud.AMBER, null, 300)
		_text(Vector2(x, y), "no proof" if f.mark_state(m) == "none" else "not asked", 16, Color(1.0, 0.5, 0.42) if f.mark_state(m) == "none" else Color(Hud.PAPER, 0.6), null, 778, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 32
	if list.any(func(m: String) -> bool: return f.mark_state(m) == "open"):
		_text(Vector2(x, 726), "You have not asked about all of it. It may be an honest mistake.", 16, Color(1.0, 0.62, 0.55))
	sure = false  # so these two light up under the mouse
	_button("do", "cuff", "9", "Put the handcuffs on", Rect2(x, 752, 778, 44), true, Color(1.0, 0.62, 0.55))
	_button("do", "wait", "Esc", "Not yet", Rect2(x, 802, 778, 44))
	sure = true


# ---------------------------------------------------------------- automatic runs
## Gives the person you talk to papers of this kind: truth is good, mistake or false, odd one of Papers.ODD or empty.
func dress(kind: String, truth: String, odd: String) -> void:
	g.kind = kind
	g.honest = truth != "false"
	g.papers = "none" if kind in ["family", "asylum"] else ("good" if g.honest else "forged")
	for i in 8000:
		f = Papers.make(g, Papers.today(game.sim), i)
		if f.truth == truth and (odd == "" or f.clues.size() == 1 and f.clues[0].id == odd):
			break
	g.file = f


## --meet starts in front of someone in line in Texas with a wrong stamp, for tests that press real keys.
func meet() -> void:
	var fits := func(x: Border.Group) -> bool: return x.state == "line" and x.kind in Papers.MISTAKE and not Trouble.child(x)
	while not game.sim.areas.tx.line().any(fits):
		game.sim.tick(0.1)
	var who: Border.Group = game.sim.areas.tx.line().filter(fits)[0]
	who.talking = true
	await game._stand("tx", who.pos.x - 1.4, who.pos.y + 0.4, -90, -4)
	await game._frames(5)
	game.pos = game.world.at(who.pos.x - 1.4, who.pos.y + 0.4)
	game.talk_with = who
	prepare(who)
	dress(who.kind, "false", "stamp")
	game._choices()
	print("MEET ", f.clues[0].fields[0])


## A picture of the sheet: papers:<truth>:<oddity>:<step>[:<kind>]. Steps: open, ask, marked, detain.
func stage(what: String) -> void:
	var q := what.split(":")
	var kind: String = q[4] if q.size() > 4 else ("family" if q[2] == "child" else "worker")
	if game.talk_with == null:
		print("ERROR: nobody to talk to")
		return
	g = game.talk_with
	if Trouble.child(g) != (kind == "family") or g.looks[0] != {"worker": "worker", "family": "mother"}.get(kind, g.looks[0]):
		for x: Border.Group in game.sim.areas[game.here].groups:  # someone who looks the part, in the same place
			if x != g and x.kind == kind and x.state in ["line", "coming"]:
				g.talking = false
				var spot := g.pos
				g.pos = x.pos
				x.pos = spot
				x.path.clear()
				x.state = "line"
				x.talking = true
				g = x
				game.talk_with = x
				for i in x.looks.size():  # and no walking over
					var p: Person = game.folk.people.get("g%d_%d" % [x.id, i])
					if p:
						p.position = game.world.at(spot.x, spot.y)
						p.fresh = true
				break
	dress(kind if g.looks[0] == {"worker": "worker", "family": "mother"}.get(kind, g.looks[0]) and Trouble.child(g) == (kind == "family") else g.kind, q[1], q[2])
	for i in 10:
		await get_tree().process_frame
	open(g)
	if q[3] != "open":
		for x: String in Papers.ASK:
			if x in f.words:
				use("ask", x)
		for c in f.clues:
			use("field", c.fields[0])
	if q[3] in ["ask", "detain"]:
		use("do", "explain")
	if q[3] == "detain":
		use("do", "detain")


## With someone in front of you: open, ask, mark, explain, and back to the talk. By key and by mouse.
func selftest(check: Callable, run: Callable) -> void:
	dress(g.kind, "mistake", "number")
	game.choose(4)
	run.call(10)
	page.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	check.call(on and visible and g.asked and not game.hud.visible, "4 shows you their papers")
	check.call(not game.halted(), "and the border goes on meanwhile")
	var seen_ := hits.map(func(h: Dictionary) -> String: return h.id)
	check.call(fields().all(func(x: String) -> bool: return x in seen_) and "detain" in seen_, "everything on them can be clicked (%d things)" % hits.size())
	check.call(hits.all(func(h: Dictionary) -> bool: return Rect2(Vector2.ZERO, page.size).encloses(h.xf * h.rect)), "and nothing is off the screen")
	for k in [KEY_4, KEY_5, KEY_6, KEY_7]:
		key(k)
	check.call(f.heard.size() >= 5, "4 to 7 ask the questions")
	key(KEY_TAB)
	check.call(at == "card.photo", "Tab points at the first thing")
	key(KEY_SPACE)
	check.call(f.marks == ["card.photo"], "Space marks it")
	key(KEY_SPACE)
	var field: String = f.clues[0].fields[0]
	for h in hits:
		if h.id == field:
			var spot: Vector2 = h.xf * h.rect.get_center()
			check.call(hit(spot).id == field, "the mouse finds the same place")
			use(hit(spot).kind, hit(spot).id)
			break
	check.call(f.marks == [field], "a click marks it")
	key(KEY_E)
	check.call(f.proofs.size() == 1 and f.mark_state(field) == "proof" and said == f.clues[0].excuse, "E asks about it, and an honest mistake is explained")
	key(KEY_9)
	check.call(sure, "9 asks whether you are sure")
	key(KEY_ESCAPE)
	check.call(on and not sure, "Esc takes that back")
	key(KEY_ESCAPE)
	check.call(not on and game.talk_with == g and game.hud.visible and "explained" in game.hud.talk_fact.text, "and gives the papers back")
	game.choose(4)
	run.call(2)
	check.call(on and f.marks == [field], "looking again keeps your marks")
	key(KEY_ESCAPE)


## The next one lies, and is detained.
func selftest_detain(check: Callable, run: Callable) -> void:
	var a: Border.Area = game.sim.areas[game.here]
	var tries := 0
	var fits := func(x: Border.Group) -> bool: return x.state == "line" and x.kind in Papers.MISTAKE and not Trouble.child(x)
	while not a.line().any(fits) and tries < 60:
		run.call(40)
		tries += 1
	g = a.line().filter(fits)[0]
	g.talking = true
	var at := Cars.beside(g) if g.seated else g.pos + Vector2(-1.4, -0.6)
	game.pos = game.world.at(at.x, at.y)
	run.call(3)
	game.talk_with = g
	dress(g.kind, "false", "stamp")
	game.choose(4)
	run.call(5)
	use("field", f.clues[0].fields[0])
	key(KEY_E)
	check.call(on and f.proofs.is_empty() and f.mark_state(f.clues[0].fields[0]) == "none", "someone who lies has nothing to show for it")
	key(KEY_9)
	key(KEY_9)
	check.call(not on and g.state == "custody" and game.talk_with == null, "9 twice puts the handcuffs on (%s)" % (refused if refused else "done"))
	check.call(game.sim.trouble.jail.find(g) != null and game.sim.trouble.jail.find(g).good, "and there is a reason for it")
	run.call(20)
	game.sim.trouble.jail.held.clear()  # the jail has tests of its own
	a.groups.erase(g)
	run.call(5)
