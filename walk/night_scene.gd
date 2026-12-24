class_name NightScene
extends Node2D
## The night game on the screen: the picture from the drone, the shapes, the radio, the map and the keys. The rules are in night.gd.
## Starts without the rest of the game:  godot --path walk res://night.tscn
## Inside it: set "deal" before adding it to the tree, and listen to "finished", which brings Night.result().
## The shapes are drawn in _figure() and nowhere else, so they can be replaced there.

signal finished(result: Dictionary)

const PAPER := Color(0.95, 0.94, 0.90)
const AMBER := Color(1.0, 0.76, 0.28)
const DIM := Color(0.62, 0.70, 0.62)
const INK := Color(0.02, 0.04, 0.03, 0.82)
const MAN := 2.0  # how much larger than life they are, to be readable from up there
const VOICES := 9.0  # seconds a line stays
const KEYS := [
	["W A S D", "Fly"],
	["R  F  or wheel", "Up and down. Low shows more, and they hear you"],
	["E  or click", "Decide about the shape in the middle, or have a place searched"],
	["1 to 7", "What it is"],
	["1 to 4", "Who goes. You can change your mind"],
	["B", "Fly back to the truck for a battery"],
	["Tab", "Fly to the next one you have not decided about"],
	["Esc", "Stop the clock"],
]
const FELT := {"kind": "They will remember it", "fine": "", "fear": "They were afraid of the dog", "late": "Late", "missed": "Not in time",
	"angry": "The medics are angry", "waste": "A trip for nothing", "none": ""}

var deal := {}
var night: Night
var state := "brief"  # brief, fly, what, who, pause, over
var target: Night.Party  # the shape the card is about; null means a place
var spot := Vector2.ZERO
var speed := 1.0  # for tests
var font: Font
var big: Font
var _land: Node2D
var _life: Node2D
var _film: ColorRect
var _hud: Control
var _t := 0.0
var _home := false  # flying back by itself
var _next: Night.Party  # flying to this one by itself
var _heard := 0  # lines on the radio so far
var _rows: Array = []  # what can be clicked: rect, key
var _out := {}
var _page := 0
var _slopes: ImageTexture
var _wind: AudioStreamPlayer
var _click: AudioStreamPlayer


func _ready() -> void:
	font = load("res://fonts/B612Mono.ttf")
	big = load("res://fonts/BigShouldersDisplay.ttf")
	_land = Node2D.new()
	_land.draw.connect(_draw_land)
	add_child(_land)
	_life = Node2D.new()
	_life.draw.connect(_draw_life)
	add_child(_life)
	var a := CanvasLayer.new()
	a.layer = 1
	add_child(a)
	_film = ColorRect.new()
	_film.set_anchors_preset(Control.PRESET_FULL_RECT)
	_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/night.gdshader")
	_film.material = m
	a.add_child(_film)
	var b := CanvasLayer.new()
	b.layer = 2
	add_child(b)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	b.add_child(_hud)
	_sound("res://audio/beds/crickets.wav", -14.0, true)
	_wind = _sound("res://audio/wind.wav", -60.0, true)
	_click = _sound("res://audio/radio_on.wav", -12.0, false)
	begin()


func _sound(path: String, db: float, loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	if loop:
		p.finished.connect(p.play)
	add_child(p)
	if loop:
		p.play()
	return p


## A new night, from the briefing on.
func begin() -> void:
	night = Night.new(deal)
	state = "brief"
	target = null
	_home = false
	_next = null
	_heard = 0
	_page = 0
	_wind.volume_db = lerpf(-34.0, -10.0, night.wind)
	_land.queue_redraw()


# ---------------------------------------------------------------- keys
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_tap(e.position)
		elif state in ["fly", "what", "who"] and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			night.alt = clampf(night.alt + (-7.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 7.0), Night.LOW, Night.HIGH)
	elif e is InputEventKey and e.pressed and not e.echo:
		if press(e.physical_keycode if e.physical_keycode else e.keycode):
			get_viewport().set_input_as_handled()


## One key. True when it meant something.
func press(k: int) -> bool:
	if k in [KEY_KP_ENTER, KEY_SPACE]:
		k = KEY_ENTER
	elif k >= KEY_KP_1 and k <= KEY_KP_9:
		k = KEY_1 + k - KEY_KP_1
	match state:
		"brief":
			if k == KEY_ENTER:
				state = "fly"
				return true
		"pause":
			if k in [KEY_ESCAPE, KEY_ENTER]:
				state = "fly"
				return true
		"over":
			if k == KEY_ENTER:
				if (_page + 1) * 6 < _out.people.size():
					_page += 1
				elif finished.get_connections().is_empty():  # by itself: the next night, and word gets around
					deal = {"fear": _out.fear}
					begin()
				else:
					finished.emit(_out)
				return true
		"fly":
			match k:
				KEY_ESCAPE:
					state = "pause"
				KEY_E, KEY_ENTER:
					_ask(night.focus(), night.pos)
				KEY_B:
					_home = night.flying()
					_next = null
				KEY_TAB:
					_fly_next()
				_:
					return false
			return true
		"what", "who":
			if k in [KEY_ESCAPE, KEY_E]:
				if state == "who" and target and k == KEY_ESCAPE:
					state = "what"
				else:
					_shut()
				return true
			var i := k - KEY_1
			if state == "what" and i >= 0 and i < Night.KINDS.size():
				night.judge(target, Night.KINDS[i])
				state = "who"
				return true
			if state == "who" and i >= 0 and i < (4 if target else 3):
				var who: String = Night.SEND[i]
				if night.send(who, target) if target else night.search(who, spot):
					_shut()
				return true
	return false


func _ask(g: Night.Party, p: Vector2) -> void:
	target = g
	spot = p
	_home = false
	_next = null
	state = "what" if g else "who"


func _shut() -> void:
	target = null
	state = "fly"


func _fly_next() -> void:
	var open := night.parties.filter(func(g: Night.Party) -> bool: return g.number > 0 and g.state == "out" and g.sent == "")
	if open.is_empty():
		return
	open.sort_custom(func(a: Night.Party, b: Night.Party) -> bool: return a.number < b.number)
	var i := open.find(_next)
	_next = open[(i + 1) % open.size()]
	_home = false


func _tap(p: Vector2) -> void:
	for r: Array in _rows:
		if r[0].has_point(p):
			press(r[1])
			return
	if state in ["fly", "what", "who"]:
		var at := (p - _hud.size / 2) / _zoom() + night.pos
		var best: Night.Party = null
		var near := 60.0 / _zoom()
		for g in night.parties:
			if g.state == "out" and night.sight(g) >= Night.SEEN and g.pos.distance_to(at) < near:
				best = g
				near = g.pos.distance_to(at)
		if best or state == "fly":
			_ask(best, at)


# ---------------------------------------------------------------- every frame
func _zoom() -> float:
	return get_viewport_rect().size.y / (night.alt * Night.TALL * 2.0)


func _process(real: float) -> void:
	_t += real
	if state in ["fly", "what", "who"]:
		var left := minf(real, 0.1) * speed
		while left > 0.0:
			var dt := minf(left, 0.1)
			left -= dt
			_steer(dt)
		if night.over:
			state = "over"
			_page = 0
			target = null
			_out = night.result()
	if night.said.size() > _heard:
		_heard = night.said.size()
		_click.play()
	var z := _zoom()
	var mid := get_viewport_rect().size / 2
	var shift := Transform2D(0.0, Vector2(z, z), 0.0, mid - night.pos * z)
	_land.transform = shift
	_life.transform = shift
	_life.queue_redraw()
	_hud.queue_redraw()
	var m: ShaderMaterial = _film.material
	m.set_shader_parameter("banks", PackedVector3Array(night.banks))
	m.set_shader_parameter("fog", night.fog)
	m.set_shader_parameter("at", night.pos)
	m.set_shader_parameter("span", get_viewport_rect().size / z)
	m.set_shader_parameter("high", night.height())
	m.set_shader_parameter("t", fmod(_t, 600.0))
	m.set_shader_parameter("noise", 0.0 if night.flying() else 1.0)


func _down(a: Key, b := KEY_NONE) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or b != KEY_NONE and Input.is_physical_key_pressed(b) else 0.0


func _steer(dt: float) -> void:
	var move := Vector2(_down(KEY_D, KEY_RIGHT) - _down(KEY_A, KEY_LEFT), _down(KEY_S, KEY_DOWN) - _down(KEY_W, KEY_UP))
	var climb := _down(KEY_R, KEY_PAGEUP) - _down(KEY_F, KEY_PAGEDOWN)
	if move != Vector2.ZERO:
		_home = false
		_next = null
	elif state != "fly" and target and night.sight(target) > 0.0:  # stays with whoever you are deciding about
		move = _to(target.pos)
	elif _home:
		move = _to(Night.TRUCK)
	elif _next:
		move = _to(_next.seen)
		if night.pos.distance_to(_next.seen) < 5.0:
			_next = null
	if target and target.state != "out":
		_shut()
	night.step(dt, move, climb)
	if night.pos.distance_to(Night.TRUCK) < Night.HOME and (_home or night.charge < 0.25):
		if night.swap() or _home and night.pos.distance_to(Night.TRUCK) < 4.0:
			_home = false


func _to(p: Vector2) -> Vector2:
	return ((p - night.pos) / 12.0).limit_length()


# ---------------------------------------------------------------- the ground
func _draw_land() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = night.seed_
	var hills := FastNoiseLite.new()
	hills.seed = night.seed_ % 100000
	hills.frequency = 0.011
	hills.fractal_octaves = 4
	# slopes, lit from one side by the moon
	var w := 300
	var h := 190
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	var was := PackedFloat32Array()
	was.resize(w)
	for y in h:
		var left := 0.0
		for x in w:
			var v := hills.get_noise_2d(x * 3.6, y * 3.6)
			var lit := 0.17 + ((v - left) + (v - was[x])) * 0.75 + v * 0.05 if x and y else 0.17
			img.set_pixel(x, y, Color(lit, lit, lit).clamp(Color(0.05, 0.05, 0.05), Color(0.34, 0.34, 0.34)))
			left = v
			was[x] = v
	var size_ := Vector2(1080, 684)
	_land.draw_rect(Rect2(-600, -600, 2200, 1800), Color(0.1, 0.1, 0.1))
	_slopes = ImageTexture.create_from_image(img)
	_land.draw_texture_rect(_slopes, Rect2((Night.SIZE - size_) / 2, size_), false)
	for i in night.paths.size():
		_land.draw_polyline(night.paths[i], Color(0.27, 0.27, 0.27), 4.5 if i == 0 else 1.8, true)
	for i in 700:  # single bushes and stones everywhere
		var p := Vector2(r.randf() * Night.SIZE.x, r.randf() * Night.SIZE.y)
		if i % 4 == 0:
			var s := r.randf_range(0.7, 2.2)
			_land.draw_circle(p + Vector2(0.4, 0.5) * s, s, Color(0.05, 0.05, 0.05))
			_land.draw_circle(p, s, Color(0.30, 0.30, 0.30))
		else:
			_bush(p, r.randf_range(0.8, 2.2), r)
	for b in night.brush:
		for i in int(b.z * b.z * 0.045):
			_bush(Vector2(b.x, b.y) + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * b.z, r.randf_range(1.4, 3.6), r)
	# the truck, and Eddie in it
	var c := Night.TRUCK
	_land.draw_rect(Rect2(c - Vector2(3.2, 6.4), Vector2(6.4, 12.8)), Color(0.06, 0.06, 0.06))
	_land.draw_rect(Rect2(c - Vector2(2.6, 5.8), Vector2(5.2, 11.6)), Color(0.36, 0.36, 0.36))
	_land.draw_rect(Rect2(c - Vector2(2.2, 5.6), Vector2(4.4, 3.4)), Color(0.72, 0.72, 0.72))
	_land.draw_rect(Rect2(c + Vector2(-2.1, 0.4), Vector2(4.2, 4.8)), Color(0.16, 0.16, 0.16))


func _bush(p: Vector2, s: float, r: RandomNumberGenerator) -> void:
	_land.draw_circle(p + Vector2(0.5, 0.6) * s, s, Color(0.05, 0.05, 0.05))
	_land.draw_circle(p, s, Color(0.12, 0.12, 0.12))
	for i in 3:
		_land.draw_circle(p + Vector2.from_angle(r.randf() * TAU) * s * 0.5, s * 0.45, Color(0.18, 0.18, 0.18))


# ---------------------------------------------------------------- the shapes
func _draw_life() -> void:
	for g in night.parties:
		var s := night.sight(g)
		if s <= 0.0:
			continue
		var tone := clampf(0.14 + s * 1.05, 0.0, 1.0) * smoothstep(0.08, Night.FAR, s)
		_party(g, Color(tone, tone, tone, smoothstep(0.08, 0.3, s)))
	for u: Night.Unit in night.units.values():
		_unit(u)


func _party(g: Night.Party, c: Color) -> void:
	var goes := g.pos.distance_to(g.way) > 2.0 and g.rests <= 0.0 and g.hides <= 0.0 and g.moves != "still" and g.state == "out" and g.need < 1.0
	var to := signf(g.way.x - g.pos.x) if g.way.x != g.pos.x else 1.0
	if "tent" in g.clues or g.kind == "camper":
		var warm := Color(c, c.a * (0.35 if g.reacted and "dark" in g.clues else 0.7))
		_life.draw_colored_polygon([g.pos + Vector2(3, 2), g.pos + Vector2(7, -5), g.pos + Vector2(11, 2)], warm)
		_life.draw_line(g.pos + Vector2(7, -5), g.pos + Vector2(7, 2), Color(c * 0.5, c.a), 0.4)
	var spread := 6.5 if "apart" in g.clues else 2.4
	for i in g.n:
		var p := g.pos
		if i > 0:
			p += Vector2(-to * spread * i, (1.2 if i % 2 else -1.2) if spread < 5 else 0.0)
		_figure(g, i, p, c, goes, to)
	if "stick" in g.clues and not (g.reacted and "dark" in g.clues):
		_life.draw_circle(g.pos + Vector2(-3.4, 1.2), 0.7 + 0.12 * sin(_t * 9.0), Color(1, 1, 1, c.a))
	if g.reacted and "lamp" in g.clues and g.state == "out" and fmod(_t, 1.6) < 0.9 and fmod(_t, 0.3) < 0.16:
		_life.draw_circle(g.pos + Vector2(1.6, -2.6), 1.5, Color(1, 1, 1, c.a))


## One warm shape. Simple on purpose: replace this function with pictures or models when there are some.
func _figure(g: Night.Party, i: int, p: Vector2, c: Color, goes: bool, to: float) -> void:
	var beat := sin(_t * (13.0 if g.runs > 0 else 7.0) + i * 2.1) if goes else 0.0
	if not g.people():
		_beast(p, c, beat, to, 1.0 if g.kind == "deer" else 1.55, g.kind, i)
		return
	var child := g.kind == "family" and i >= g.n - g.small
	var s := MAN * (0.66 if child else 1.0)
	if g.hides > 0.0:  # flat on the ground
		_life.draw_line(p + Vector2(-0.8, 0) * s, p + Vector2(0.5, 0) * s, c, 0.42 * s)
		_life.draw_circle(p + Vector2(0.9, -0.05) * s, 0.22 * s, c)
		return
	if g.need >= 1.0 or i == 0 and ("leg" in g.clues or "low" in g.clues):  # sits, one leg out
		_life.draw_line(p + Vector2(0, 0.2) * s, p + Vector2(-0.12, -0.55) * s, c, 0.42 * s)
		_life.draw_circle(p + Vector2(-0.12, -0.95) * s, 0.23 * s, c)
		_life.draw_line(p + Vector2(0, 0.25) * s, p + Vector2(0.85, 0.32) * s, c, 0.2 * s)
		_life.draw_line(p + Vector2(0, 0.25) * s, p + Vector2(0.4, -0.12) * s, c, 0.18 * s)
		_arms(g, i, p + Vector2(-0.12, -0.5) * s, s, c, 0.0, to)
		return
	if child and i == g.n - 1 and "carried" in g.clues:  # on the shoulders of the first one
		p = g.pos + Vector2(-0.2 * to, -2.0) * MAN * 0.8
	_life.draw_line(p + Vector2(0, -0.55) * s, p + Vector2(0.28 * beat, 0.35) * s, c, 0.2 * s)
	_life.draw_line(p + Vector2(0, -0.55) * s, p + Vector2(-0.28 * beat, 0.35) * s, c, 0.2 * s)
	_life.draw_line(p + Vector2(0, -0.6) * s, p + Vector2(0, -1.15) * s, c, 0.42 * s)
	_life.draw_circle(p + Vector2(0, -1.6) * s, 0.23 * s, c)
	_arms(g, i, p + Vector2(0, -1.12) * s, s, c, beat, to)
	var load_ := Color(c * 0.55, c.a)
	if "bundles" in g.clues:
		_life.draw_rect(Rect2(p + Vector2(-0.35 - 0.45 * to, -1.35) * s, Vector2(0.7, 0.75) * s), load_)
	elif "pack" in g.clues and not child:
		_life.draw_circle(p + Vector2(-0.4 * to, -0.95) * s, 0.36 * s, load_)


func _arms(g: Night.Party, i: int, at: Vector2, s: float, c: Color, beat: float, to: float) -> void:
	var l := Vector2(-0.45, 0.45)
	var r := Vector2(0.45, 0.45)
	if g.reacted and "wave" in g.clues and g.state == "out":
		var k := sin(_t * 8.0 + i) * 0.25
		l = Vector2(-0.45 - k, -0.75)
		r = Vector2(0.45 + k, -0.75)
	elif g.reacted and "finger" in g.clues and i == 0:
		r = Vector2(0.25, -0.95)
	elif i == 0 and ("radio" in g.clues or "phone" in g.clues):
		r = Vector2(0.38 * to, -0.32)
		_life.draw_circle(at + r * s, 0.13 * s, Color(1, 1, 1, c.a))
	elif i == 0 and "jug" in g.clues:
		r = Vector2(0.55 * to, -0.25)
		_life.draw_rect(Rect2(at + (r - Vector2(0.12, 0.15)) * s, Vector2(0.3, 0.4) * s), Color(c * 0.35, c.a))
	elif i == 0 and "wrench" in g.clues:
		r = Vector2(0.6, -0.5 + 0.5 * sin(_t * 5.0))
		_life.draw_line(at + r * s, at + (r + Vector2(0.3, -0.35)) * s, Color(c * 0.5, c.a), 0.14 * s)
		_life.draw_line(at + Vector2(-1.6, 1.5) * s, at + Vector2(2.6, 1.5) * s, Color(c * 0.4, c.a), 0.2 * s)
	else:
		l.x -= beat * 0.2
		r.x -= beat * 0.2
	_life.draw_line(at, at + l * s, c, 0.15 * s)
	_life.draw_line(at, at + r * s, c, 0.15 * s)


func _beast(p: Vector2, c: Color, beat: float, to: float, s: float, kind: String, i: int) -> void:
	var up := 0.0 if kind != "dog" else 0.1
	var graze := fmod(_t * 0.35 + i * 0.37, 1.0) < 0.55 and beat == 0.0 and kind != "dog"
	s *= MAN * 0.8
	var fat := {"cow": 0.75, "deer": 0.42, "dog": 0.3}[kind] as float
	for k in 4:
		var x := -0.6 + 0.4 * k
		_life.draw_line(p + Vector2(x, -0.6) * s, p + Vector2(x + 0.22 * beat * (1 if k % 2 else -1), 0.2) * s, c, 0.13 * s)
	_life.draw_line(p + Vector2(-0.6, -0.8 - up) * s, p + Vector2(0.6, -0.8) * s, c, fat * s)
	var head := Vector2(1.15 * to, -0.05 if graze else (-1.55 if kind == "deer" else -1.15))
	_life.draw_line(p + Vector2(0.6 * to, -0.85) * s, p + head * s, c, 0.24 * s)
	_life.draw_circle(p + head * s, (0.3 if kind == "cow" else 0.2) * s, c)
	if kind == "deer":
		for k in [-1.0, 1.0]:
			_life.draw_line(p + head * s, p + (head + Vector2(0.24 * k, -0.34)) * s, c, 0.1 * s)
	if kind != "deer":
		var wag := sin(_t * (11.0 if kind == "dog" else 2.0)) * 0.25
		_life.draw_line(p + Vector2(-0.7 * to, -0.9) * s, p + Vector2((-1.05 + wag * 0.4) * to, -0.6 if kind == "cow" else -1.3 + wag) * s, c, 0.09 * s)


## Your own people carry a light that blinks, which only night vision sees.
func _unit(u: Night.Unit) -> void:
	var c := Color(0.85, 0.85, 0.85)
	var goes := u.state in ["going", "searching"]
	var beat := sin(_t * 9.0) if goes else 0.0
	var to := signf(u.aim.x - u.pos.x) if u.aim.x != u.pos.x else 1.0
	var p := u.pos
	if u.key == "help":
		_life.draw_rect(Rect2(p - Vector2(5, 3), Vector2(10, 6)), Color(0.5, 0.5, 0.5))
		_life.draw_rect(Rect2(p + Vector2(2.4 * to - 1.6, -2.4), Vector2(3.2, 4.8)), c)
		_life.draw_rect(Rect2(p + Vector2(-2.6, -0.5), Vector2(3.4, 1)), Color.WHITE)
		_life.draw_rect(Rect2(p + Vector2(-1.4, -1.7), Vector2(1, 3.4)), Color.WHITE)
	else:
		var man := p + (Vector2(-5.0 * to, 0.5) if u.key == "dog" else Vector2.ZERO)
		_life.draw_line(man + Vector2(0, -1.1), man + Vector2(0.55 * beat, 0.7), c, 0.4)
		_life.draw_line(man + Vector2(0, -1.1), man + Vector2(-0.55 * beat, 0.7), c, 0.4)
		_life.draw_line(man + Vector2(0, -1.2), man + Vector2(0, -2.3), c, 0.9)
		_life.draw_circle(man + Vector2(0, -3.2), 0.48, c)
		if u.key == "dog":
			if u.state in ["with", "ready"]:  # sits and waits
				_life.draw_line(p + Vector2(-0.6 * to, 0.1), p + Vector2(0.2 * to, -1.4), c, 0.75)
				_life.draw_line(p + Vector2(0.3 * to, -1.2), p + Vector2(0.45 * to, 0.3), c, 0.25)
				_life.draw_circle(p + Vector2(0.45 * to, -1.95), 0.42, c)
				_life.draw_line(p + Vector2(-0.8 * to, 0.2), p + Vector2((-1.5 + 0.2 * sin(_t * 12.0)) * to, -0.2), c, 0.2)
			else:
				_beast(p, c, beat, to, 0.8, "dog", 0)
	if fmod(_t + (0.3 if u.key == "dog" else 0.0), 1.0) < 0.22:
		_life.draw_circle(p + Vector2(0, -5.4), 0.8, Color.WHITE)


# ---------------------------------------------------------------- writing on the glass
func _say(p: Vector2, s: String, size_ := 18, c := PAPER, f: Font = null, side := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0) -> void:
	_hud.draw_string(f if f else font, p, s, side, wide, size_, c)


## Text over several lines from the top left corner. Gives back how tall it is.
func _block(p: Vector2, s: String, wide: float, size_ := 18, c := PAPER, look := false) -> float:
	if not look:
		_hud.draw_multiline_string(font, p + Vector2(0, font.get_ascent(size_)), s, HORIZONTAL_ALIGNMENT_LEFT, wide, size_, -1, c)
	return font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, wide, size_).y


func _draw_hud() -> void:
	_rows.clear()
	var s := _hud.size
	match state:
		"brief":
			_brief(s)
			return
		"over":
			_report(s)
			return
	_top(s)
	_marks(s)
	_radio(s)
	_map(s)
	if state in ["what", "who"]:
		_card(s)
	elif state == "fly":
		_hint(s)
	else:
		_hud.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.03, 0.02, 0.86))
		_say(Vector2(s.x / 2 - 380, 190), "THE CLOCK IS STOPPED", 64, PAPER, big)
		_keys(Vector2(s.x / 2 - 380, 250))
		_say(Vector2(s.x / 2 - 380, 660), "Esc  back to the night", 20, AMBER)


func _top(s: Vector2) -> void:
	var low := night.charge < 0.25 and night.flying()
	var c := AMBER if low else PAPER
	_hud.draw_rect(Rect2(40, 34, 74, 26), c, false, 2.0)
	_hud.draw_rect(Rect2(114, 42, 5, 10), c)
	if not low or fmod(_t, 0.8) < 0.5:
		_hud.draw_rect(Rect2(44, 38, 66 * night.charge, 18), c)
	_say(Vector2(132, 54), "%d%%   %d full in the truck" % [ceili(night.charge * 100), night.packs], 18, c)
	_say(Vector2(40, 90), "%d m up" % roundi(night.alt), 18)
	_say(Vector2(156, 90), "they can hear you" if night.alt < 78 else "too high to be heard", 18, AMBER if night.alt < 78 else DIM)
	_say(Vector2(s.x - 340, 58), night.clock(), 34, PAPER, null, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	var words := ["Calm" if night.wind < 0.3 else "Windy" if night.wind < 0.65 else "Strong wind", "clear" if night.fog < 0.2 else "some fog" if night.fog < 0.55 else "fog"]
	_say(Vector2(s.x - 380, 90), "%s, %s" % words, 18, DIM, null, HORIZONTAL_ALIGNMENT_RIGHT, 304)
	var a := Vector2(s.x - 54, 84)
	_hud.draw_line(a - night.blow * 11, a + night.blow * 11, DIM, 2.0)
	_hud.draw_line(a + night.blow * 11, a + night.blow.rotated(2.5) * 9, DIM, 2.0)
	_hud.draw_line(a + night.blow * 11, a + night.blow.rotated(-2.5) * 9, DIM, 2.0)
	if not night.flying():
		var say := "The last battery is empty. Press E to send somebody to the middle of the map" if night.down == INF else "Changing the battery" if night.lost == 0 or night.down <= Night.SWAP else "Unpacking the other drone: %d s" % ceili(night.down)
		_say(Vector2(0, s.y / 2 - 60), say, 22, AMBER, null, HORIZONTAL_ALIGNMENT_CENTER, s.x)


## Numbers next to the shapes, and the frame around the one your next key is for.
func _marks(s: Vector2) -> void:
	var z := _zoom()
	var on := target if state in ["what", "who"] else night.focus()
	var mid := s / 2
	for g in night.parties:
		if g.number > 0 and g.state in ["out", "met"] and night.sight(g) >= Night.SEEN:
			var p := (g.pos - night.pos) * z + mid - Vector2(minf(40.0, 5.5 * z), 6.5 * z + 6)
			_say(p, str(g.number), 24, AMBER if g == on else PAPER)
			if g.guess:
				_say(p + Vector2(24, -2), Night.NAMES[g.guess], 16, DIM)
	var c := Color(PAPER, 0.7)
	var p := mid
	var r := Vector2(46, 46)
	if on and night.sight(on) > 0.0:
		c = AMBER
		p = (on.pos - night.pos) * z + mid - Vector2(0, z * 1.2)
		r = Vector2(5.5, 4.5) * z
		if on.n > 1:
			r.x += (6.5 if "apart" in on.clues else 2.4) * on.n * z * 0.5
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var k := p + Vector2(x, y) * r
			_hud.draw_line(k, k - Vector2(x * 14, 0), c, 2.0)
			_hud.draw_line(k, k - Vector2(0, y * 14), c, 2.0)
	_hud.draw_circle(mid, 2.0, Color(PAPER, 0.8))
	# the edge of the picture points to whoever is not in it
	for g in night.parties:
		if g.number > 0 and g.state == "out" and g.sent == "" and night.sight(g) <= 0.0:
			var d := (g.seen - night.pos) * z
			var q := mid + d * minf(1.0, minf((mid.x - 60) / maxf(absf(d.x), 1.0), (mid.y - 130) / maxf(absf(d.y), 1.0)))
			_hud.draw_circle(q, 15, Color(INK, 0.7))
			_say(q + Vector2(-15, 7), str(g.number), 19, AMBER, null, HORIZONTAL_ALIGNMENT_CENTER, 30)


func _radio(s: Vector2) -> void:
	var y := s.y - 40.0
	var shown := 0
	for i in range(night.said.size() - 1, -1, -1):
		var l: Dictionary = night.said[i]
		if shown >= 3 or night.t - l.when > VOICES * (1.0 if shown else 1.4):
			break
		var h := _block(Vector2.ZERO, l.say, 500, 18, PAPER, true) + 40
		y -= h
		_hud.draw_rect(Rect2(40, y, 540, h - 6), INK)
		_say(Vector2(56, y + 23), l.who.to_upper(), 15, AMBER)
		_block(Vector2(56, y + 28), l.say, 500)
		shown += 1


func _map(s: Vector2) -> void:
	var k := 0.3
	var size_ := Night.SIZE * k
	var o := s - size_ - Vector2(40, 40)
	_hud.draw_rect(Rect2(o, size_), INK)
	_hud.draw_rect(Rect2(o, size_), Color(PAPER, 0.3), false, 1.0)
	for b in night.brush:
		_hud.draw_circle(o + Vector2(b.x, b.y).clamp(Vector2(b.z, b.z), Night.SIZE - Vector2(b.z, b.z)) * k, b.z * k, Color(DIM, 0.10))
	for p in night.paths:
		var q := PackedVector2Array()
		for v in p:
			q.append(o + v.clamp(Vector2.ZERO, Night.SIZE) * k)
		_hud.draw_polyline(q, Color(DIM, 0.3), 1.0)
	_hud.draw_rect(Rect2(o + Night.TRUCK * k - Vector2(4, 4), Vector2(8, 8)), PAPER)
	for c in night.calls:
		var g: Night.Party = night.parties[c.id - 1]
		if g.number == 0 or g.kind == "cow" and g.sent == "" and night.t - c.when < 10:
			var beat := fmod(_t * 0.8, 1.0) if night.t - c.when < 25 else 0.5
			_hud.draw_arc(o + c.pos * k, 6 + 9 * beat, 0, TAU, 24, Color(AMBER, 1.0 - beat * 0.7), 2.0)
	for g in night.parties:
		if g.number > 0 and g.state in ["out", "met"]:
			var p := o + g.seen * k
			_hud.draw_circle(p, 9, AMBER if g.sent == "" else Color(DIM, 0.8))
			_say(p + Vector2(-9, 5), str(g.number), 14, Color.BLACK, null, HORIZONTAL_ALIGNMENT_CENTER, 18)
	for u: Night.Unit in night.units.values():
		if u.state != "ready":
			_hud.draw_line(o + u.pos * k, o + u.aim * k, Color(PAPER, 0.4), 1.0)
		var p := o + u.pos * k
		_hud.draw_circle(p, 4, Color(0.55, 0.85, 1.0))
		_say(p + Vector2(6, 4), {"dog": "O", "agent": "B", "help": "M"}[u.key], 12, Color(0.55, 0.85, 1.0))
	var half := Vector2(night.alt * Night.WIDE, night.alt * Night.TALL) * k
	if night.flying():
		_hud.draw_rect(Rect2(o + night.pos * k - half, half * 2).intersection(Rect2(o, size_)), PAPER, false, 1.0)
	if state == "what":  # the card needs the room
		return
	# who is where
	var y := o.y - 74
	for key: String in ["dog", "agent", "help"]:
		var u: Night.Unit = night.units[key]
		_say(Vector2(o.x, y), Night.WHO[key], 16, PAPER)
		_say(Vector2(o.x, y), _doing(u), 16, DIM if u.state == "ready" else AMBER, null, HORIZONTAL_ALIGNMENT_RIGHT, size_.x)
		y += 24


func _doing(u: Night.Unit) -> String:
	match u.state:
		"ready":
			return "free"
		"with":
			return "with %d" % u.party.number
		"searching":
			return "looking"
	return "to %d" % u.party.number if u.party else "sent"


## What you know about one shape, what you think it is, and who goes.
func _card(s: Vector2) -> void:
	var o := Vector2(s.x - 560, 124)
	var list := []
	if state == "what":
		for i in Night.KINDS.size():
			list.append([Night.NAMES[Night.KINDS[i]], "", target.guess == Night.KINDS[i]])
	else:
		for i in (4 if target else 3):
			var who: String = Night.SEND[i]
			var no := night.why_not(who, target)
			var note: String = no if no else "" if who == "nobody" else _far(who)
			list.append([Night.WHO[who], note, target != null and target.sent == who])
	var clues := target.shown if target else ([] as Array[String])
	var tall := 104.0 + maxi(1, clues.size()) * 26 + list.size() * 36 + 40
	_hud.draw_rect(Rect2(o, Vector2(520, tall)), INK)
	_hud.draw_rect(Rect2(o, Vector2(520, 3)), AMBER)
	var y := o.y + 38
	_say(Vector2(o.x + 20, y), ("Number %d" % target.number + (", %s" % Night.NAMES[target.guess].to_lower() if state == "who" else "")) if target else "This place", 22)
	y += 32
	if target and clues.is_empty() or not target:
		_say(Vector2(o.x + 20, y), "A warm shape. Stay with it, or go lower" if target else "Somebody can have a look around here", 16, DIM)
		y += 26
	for c in clues:
		_say(Vector2(o.x + 20, y), Night.CLUES[c][0], 16, PAPER)
		y += 26
	y += 14
	_say(Vector2(o.x + 20, y), "What is it?" if state == "what" else "Who goes?", 18, AMBER)
	y += 12
	for i in list.size():
		var r := Rect2(o.x + 12, y, 496, 34)
		_rows.append([r, KEY_1 + i])
		if list[i][2]:
			_hud.draw_rect(r, Color(AMBER, 0.18))
		if r.has_point(_hud.get_local_mouse_position()):
			_hud.draw_rect(r, Color(PAPER, 0.10))
		_say(r.position + Vector2(12, 24), str(i + 1), 18, AMBER)
		_say(r.position + Vector2(44, 24), list[i][0], 18)
		_say(r.position + Vector2(0, 24), list[i][1], 15, DIM, null, HORIZONTAL_ALIGNMENT_RIGHT, 484)
		y += 36
	_say(Vector2(o.x + 20, y + 24), "Esc  back" if state == "who" and target else "E  not yet", 15, DIM)


## How far away they are, and what they would have to leave.
func _far(who: String) -> String:
	var u: Night.Unit = night.units[who]
	var sec: float = u.pos.distance_to(target.seen if target else spot) / Night.PACE[who]
	return ("%d s away" % ceili(sec)) + ("" if u.state == "ready" else ", busy")


func _hint(s: Vector2) -> void:
	var g := night.focus()
	var say := "W A S D  fly      R F  up and down      E  search here"
	if _home:
		say = "Flying back to the truck"
	elif night.charge < 0.25 and night.flying() and night.packs > 0:
		say = "B  back to the truck for a battery"
	elif g and g.sent == "nobody":
		say = "E  change your mind about number %d" % g.number
	elif g and g.sent:
		say = "Number %d: %s on the way. Stay here and you lead them there" % [g.number, Night.WHO[g.sent].to_lower() if g.sent == "help" else Night.WHO[g.sent]]
	elif g and g.shown.size() < 2:
		say = "Hold it in the frame. F goes lower"
	elif g:
		say = "E  decide about number %d" % g.number
	var wide := font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40
	_hud.draw_rect(Rect2((s.x - wide) / 2, 28, wide, 38), INK)
	_say(Vector2(0, 53), say, 18, PAPER, null, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if g and g.shown.size() > 0:
		var y := s.y / 2 + 150
		for c in g.shown:
			_say(Vector2(1, y + 1), Night.CLUES[c][0], 18, Color.BLACK, null, HORIZONTAL_ALIGNMENT_CENTER, s.x)
			_say(Vector2(0, y), Night.CLUES[c][0], 18, PAPER, null, HORIZONTAL_ALIGNMENT_CENTER, s.x)
			y += 26


func _keys(p: Vector2) -> void:
	for k: Array in KEYS:
		_say(p + Vector2(0, 20), k[0], 18, AMBER)
		_say(p + Vector2(210, 20), k[1], 18)
		p.y += 38


func _brief(s: Vector2) -> void:
	_hud.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.03, 0.02, 0.84))
	var x := s.x / 2 - 380
	_say(Vector2(x, 170), "GREEN EYES", 96, PAPER, big)
	var y := 210.0
	y += _block(Vector2(x, y), "You sit in the truck and fly the drone. Ortiz and Biscuit, Bell and the medics are out there in the dark. They go where you send them, so look before you do.", 760, 20) + 16
	y += _block(Vector2(x, y), "Ortiz: \"Biscuit finds people, sits down and waits. That is all he does. It is still a dog in the dark, so think about who is on the other end.\"", 760, 20, DIM) + 30
	_keys(Vector2(x, y))
	var r := Rect2(x, y + KEYS.size() * 38 + 22, 260, 50)
	_rows.append([r, KEY_ENTER])
	_hud.draw_rect(r, AMBER)
	_say(r.position + Vector2(0, 33), "Enter  start", 20, Color.BLACK, null, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _report(s: Vector2) -> void:
	_hud.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.03, 0.02, 0.92))
	var x := s.x / 2 - 620
	_say(Vector2(x, 112), "%s, AND THE SUN IS NEARLY UP" % night.clock() if night.t >= Night.LONG else "%s, AND THE HILLS ARE QUIET" % night.clock(), 60, PAPER, big)
	var line := "Nobody out there needed you tonight."
	if _out.needed > 0:
		line = "%d out there needed somebody. You got to %s in time." % [_out.needed, "all of them" if _out.in_time == _out.needed else "none of them" if _out.in_time == 0 else str(_out.in_time)]
	_say(Vector2(x, 152), line, 20, AMBER)
	var y := 186.0
	for g: Dictionary in _out.people.slice(_page * 6, _page * 6 + 6):
		var bad: bool = g.felt in ["fear", "late", "missed", "angry"]
		_hud.draw_rect(Rect2(x, y, 1240, 92), INK)
		_hud.draw_rect(Rect2(x, y, 4, 92), AMBER if bad else DIM)
		_say(Vector2(x + 20, y + 28), str(g.number) if g.number > 0 else "-", 20, DIM)
		var open: bool = g.end == "got_by" and g.sent == "nobody"  # nobody went, so nobody can say who that was
		_say(Vector2(x + 56, y + 28), "Somebody" if open else Night.NAMES[g.was], 20)
		var you := "You never saw them" if g.number == 0 else "You did not say what it was" if g.thought == "" else "You were right" if g.thought == g.was and not open else "You said: %s" % Night.NAMES[g.thought].to_lower()
		_say(Vector2(x + 380, y + 28), you, 16, DIM)
		_say(Vector2(x + 760, y + 28), ("%s, %s" % [Night.WHO[g.sent], g.time]) if g.sent != "nobody" else "Nobody went", 16, DIM)
		_say(Vector2(x + 960, y + 28), FELT[g.felt], 16, AMBER if bad else PAPER, null, HORIZONTAL_ALIGNMENT_RIGHT, 260)
		_block(Vector2(x + 56, y + 40), g.say, 1160, 16)
		y += 100
	var more: bool = (_page + 1) * 6 < _out.people.size()
	if not more and _out.lost > 0:
		_say(Vector2(x, y + 24), "Vega wants to talk about the drone%s." % ("s" if _out.lost > 1 else ""), 17, DIM)
	var r := Rect2(x, s.y - 84, 300, 50)
	_rows.append([r, KEY_ENTER])
	_hud.draw_rect(r, AMBER)
	_say(r.position + Vector2(0, 33), "Enter  %s" % ("more" if more else "go home"), 20, Color.BLACK, null, HORIZONTAL_ALIGNMENT_CENTER, 300)
