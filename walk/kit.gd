class_name Kit
extends Node3D
## What you carry on your belt, on the ground: which one is in your hand, what a click does with it, and how that looks.
## What comes of it is decided in force.gd. Keys 1 to 7 and the mouse wheel choose; while a list is open the numbers belong to the list.

const TOOLS := ["hands", "cuffs", "spray", "taser", "torch", "water", "radio"]
const NAMES := {"hands": "Hands", "cuffs": "Handcuffs", "spray": "Pepper spray", "taser": "Taser", "torch": "Flashlight", "water": "Water", "radio": "Radio"}
const CLICK := {"hands": "talk", "cuffs": "detain", "spray": "use it", "taser": "fire", "torch": "on or off", "water": "give water", "radio": "send an agent"}
const CELL := 48.0
const GAP := 5.0
const DRAW := 0.24  # seconds to put one thing away, and again to take the next one out
const AIM := 0.42  # from the belt to a steady aim
const SAY := {"cuffs": "Turn around. Hands behind your back.", "spray": "Back off! Pepper spray!", "taser": "Taser! Taser!", "grab": "Hold it right there."}
const CRY := {"grab": ["Hey! What are you doing?", "Let go of me!"], "cuffs": ["What did I do?", "This is a mistake. Please."], "miss": ["What is wrong with you?", "Are you crazy?"], "crowd": ["Did you see that?", "That was for nothing!", "Somebody film this!"]}

var game: Node3D
var now := 0  # which tool
var wheel_on := false  # the circle shows the belt
var _in_hand := "hands"  # what is really there; it changes while the hand is at the belt
var _swap := 0.0
var _belt: Control
var _drawn := ""
var _notch := 0.0
var _notch_at := 0
var _shot := 0
var _close := 0.0  # how far your hands have reached for theirs
var _sets := []  # handcuffs: [ring, ring, link]
var _used := 0
var _was_cuffing := false


func build(g: Node3D) -> void:
	game = g
	_belt = Control.new()
	_belt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_belt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_belt.offset_left = -44 - TOOLS.size() * (CELL + GAP) + GAP
	_belt.offset_top = -40 - CELL - 26
	_belt.offset_right = -44
	_belt.offset_bottom = -40
	game.hud.ground.add_child(_belt)
	_belt.draw.connect(_draw)
	_things()


func reset() -> void:
	now = 0
	_in_hand = "hands"
	_swap = 0.0
	wheel_on = false


func tool() -> String:
	return TOOLS[now]


## How far away someone can be and still light up, with what is in your hand.
func far() -> float:
	return maxf(Meet.FAR, Force.HOW[tool()].far) if tool() in Force.HOW else Meet.FAR


# ---------------------------------------------------------------- choosing
func choose(i: int) -> void:
	if i < 0 or i >= TOOLS.size() or i == now or game.sim.force.cuffing:
		return
	now = i
	_swap = DRAW * 2.0
	if tool() == "torch":
		game.torch_on = true


## One notch of the wheel. True when it moved along the belt; at the last tool, scrolling on is left to whoever asks.
func scroll(way: int, factor: float) -> bool:
	if game.hud.talk_box.visible:
		return true
	if way > 0 and now == TOOLS.size() - 1:
		return false
	var t := Time.get_ticks_msec()
	_notch = (_notch if t - _notch_at < 400 else 0.0) + (minf(factor, 1.0) if factor > 0.0 else 1.0)  # a browser counts one notch as several
	_notch_at = t
	if _notch > 0.99:
		_notch = 0.0
		choose(clampi(now + way, 0, TOOLS.size() - 1))
	return true


# ---------------------------------------------------------------- the click
func click() -> void:
	if game.drive.on or game.halted() or game.wheel or game.talk_with or game.scenes.menu or game.scenes.cells.menu or _swap > 0 or game.sim.force.cuffing:
		return
	var p: Person = game.meet.at().p
	match tool():
		"hands":
			game.use()
		"torch":
			game.torch_on = not game.torch_on
		"water":
			_water(p)
		"radio":
			_radio(p)
		_:
			force(tool(), p)


const CALM := 10.0  # seconds without radio calls after you lay hands on someone, so you hear the people around you


## One of the four ways to lay hands on someone. Also from the list while you talk ("grab").
func force(how: String, p: Person) -> void:
	var b: Border = game.sim
	if not p:
		if how in ["spray", "taser"]:
			game.you.do("right", how, 1.4)
		return
	var tag := p.tag
	var s: Trouble.Scene = b.trouble.of(tag) if tag is Border.Group else null
	if s and s.stage in ["on", "held"]:
		_in_scene(s, tag, how)
		return
	var no := b.force.why_not(b, game.here, tag, p.part, how)
	if no == "The child first":
		_child_first(tag, p)
		return
	if no:
		game.hud.hint(no + ".")
		return
	game.hud.calm = CALM
	game.chat.you(SAY[how])
	match how:
		"cuffs":
			b.force.use(b, game.here, tag, p.part, how)
			_close = 0.0
			game.after(0.9, func() -> void: _cry(tag, p, "cuffs"))
		"grab":
			for h: String in ["left", "right"]:
				game.you.do(h, "grab", 1.0)
			game.after(0.3, func() -> void: _do(tag, p, how))
		_:
			game.you.do("right", how, 2.6 if how == "taser" else 1.9)
			if how == "taser":
				game.you.do("left", "brace", 2.6)
			game.after(AIM, func() -> void: _do(tag, p, how))


func _do(tag: RefCounted, p: Person, how: String) -> void:
	var b: Border = game.sim
	if p.tag == tag and game.mode == "ground":
		var no := b.force.use(b, game.here, tag, p.part, how)
		if no:
			game.hud.hint(no + ".")


func _in_scene(s: Trouble.Scene, tag: Border.Group, how: String) -> void:
	var b: Border = game.sim
	var i := s.who.find(tag)
	game.scenes.scene = s
	game.scenes._asked_n = i
	if s.stage == "held":
		if how != "cuffs" or s.hold != i:
			game.hud.hint("They are not fighting anymore.")
		elif s.by:
			b.trouble.decide(b, s, "jail")
		else:
			game.chat.you(SAY.cuffs)
			b.force.cuff_held(s, i)
			_close = 0.0
		return
	if how == "cuffs":
		how = "grab"  # get hold of them first
	var no := b.trouble.why_not(b, s, how, i)
	if no:
		game.hud.hint(no + ".")
	else:
		game.hud.calm = CALM
		game.scenes.go(how)


## The child goes a few steps aside first, whatever happens next.
func _child_first(g: Border.Group, p: Person) -> void:
	var b: Border = game.sim
	var kid := g.looks.find("child")
	if g.story and g.story.away.has(kid):
		game.hud.hint("Wait until the child is a few steps away.")
		return
	g.talking = true
	game.you.do("left", "palm", 2.0)
	if g.seated:
		game.chat.you(Stories.BY_CAR.all_out)
		b.cars.ask_out(g)
		game.after(Cars.OUT + 0.4, func() -> void:
			if not g.seated and g.talking:
				b.stories.aside(b, g, kid, Border.beside(g, kid)))
	else:
		game.chat.you("Let the child stand over there first. Nobody will hurt you.")
		b.stories.aside(b, g, kid, Border.beside(g, kid))
	game.after(16.0, func() -> void:
		if game.talk_with != g and b.force.cuffing.get("tag") != g and b.force.held.get("g") != g and g.state != "custody" and g.stun <= 0:
			g.talking = false
			b.stories.back(g))


func _water(p: Person) -> void:
	if not p:
		return
	if p.position.distance_to(game.pos) > Meet.FAR:
		game.hud.hint("Too far away.")
	elif p.tag is Border.Agent:
		game.chat.agent(p, "water")
	elif not game.chat.water(p.tag):
		game.hud.hint("They have had enough for now.")


## The nearest free agent comes to whoever you point at, or to where you look.
func _radio(p: Person) -> void:
	var b: Border = game.sim
	game.you.do("right", "talk", 1.8)
	if p and p.tag is Border.Agent:
		game.command("auto", p.tag, Vector2.ZERO)
		return
	if p and p.tag.state == "custody":
		b.trouble.jail.hand_over(b, p.tag)
		game.chat.you("I need someone to take a detainee to the cells.")
		return
	var at: Vector2 = game.world.uv(p.position if p else game.aim())
	var best: Border.Agent
	for a: Border.Agent in b.areas[game.here].agents:
		if a != b.driven and a.floored <= 0 and a.order != "off" and not a.task in Sea.JOBS and (not best or a.pos.distance_to(at) < best.pos.distance_to(at)):
			best = a
	if best:
		game.command("spot", best, at + (best.pos - at).limit_length(1.4))
	else:
		game.hud.hint("Nobody is free.")


func _cry(tag: RefCounted, p: Person, what: String) -> void:
	if tag is Border.Group and p.tag == tag:
		game.chat.say(tag, p.part, CRY[what][tag.id % CRY[what].size()])
	elif tag is Border.Agent and p.tag == tag:
		game.chat.agent(p, "why")


# ---------------------------------------------------------------- the circle
func wheel_open(p: Person) -> bool:
	wheel_on = p != null and p.tag is Border.Group and tool() != "radio"
	return wheel_on


func wheel_names() -> Array:
	return TOOLS.map(func(t: String) -> String: return NAMES[t])


func wheel_pick(i: int) -> void:
	wheel_on = false
	if i >= 0:
		choose(i)


# ---------------------------------------------------------------- what is in people's hands
## Handcuffs and the rest of the belt, next to what scenes.gd has. They share materials by color.
func _things() -> void:
	var s: Scenes = game.scenes
	var steel := Color(0.60, 0.60, 0.61)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.034
	ring.outer_radius = 0.044
	ring.rings = 18
	ring.ring_segments = 6
	ring.material = s.shared(steel)
	for i in Jail.PLACES + 2:
		var one := []
		for k in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = ring
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			s.add_child(mi)
			s.props["ring%d%d" % [i, k]] = mi
			one.append(mi)
		one.append(s._tube("link%d" % i, 0.006, 1.0, Color(0.34, 0.34, 0.35)))
		_sets.append(one)
	var dark := Color(0.05, 0.05, 0.055)
	var torch: MeshInstance3D = s._box_mesh("torch_b", Vector3(0.001, 0.001, 0.001), dark)
	s._tube("", 0.014, 0.15, dark, Vector3.ZERO, torch).rotation.x = PI / 2
	s._tube("", 0.021, 0.035, dark, Vector3(0, 0, -0.09), torch).rotation.x = PI / 2
	s._tube("", 0.018, 0.003, Color(0.95, 0.93, 0.82), Vector3(0, 0, -0.108), torch).rotation.x = PI / 2
	var bottle: MeshInstance3D = s._tube("water_b", 0.034, 0.17, Color(0.55, 0.78, 0.92))
	s._tube("", 0.016, 0.045, Color(0.16, 0.36, 0.72), Vector3(0, 0.105, 0), bottle)
	s._tube("", 0.0345, 0.06, Color(0.93, 0.94, 0.95), Vector3(0, 0.01, 0), bottle)
	var radio: MeshInstance3D = s._box_mesh("radio_b", Vector3(0.036, 0.125, 0.058), dark)
	s._tube("", 0.005, 0.12, dark, Vector3(0, 0.12, -0.018), radio)
	s._box_mesh("", Vector3(0.002, 0.030, 0.040), Color(0.45, 0.60, 0.50), Vector3(-0.018, 0.030, 0), radio)


## The wrist as it is drawn, after everything has bent the arm.
static func wrist(p: Person, side: String) -> Vector3:
	var n: BoneAttachment3D = p.sk.get_node_or_null("Wrist" + side)
	if not n:
		n = BoneAttachment3D.new()
		n.name = "Wrist" + side
		p.sk.add_child(n)
		n.bone_name = side + " Hand"
		return p.global_transform * Vector3(0.07 if side == "R" else -0.07, 0.99, 0.21)
	return n.global_position


## Handcuffs on someone: how many of the two rings are closed. The rest hangs from the hand at "from".
func cuffs(p: Person, closed: int, from := Vector3.INF) -> void:
	if _used >= _sets.size() or closed == 0 and from == Vector3.INF:
		return
	var set_: Array = _sets[_used]
	_used += 1
	var at := []
	for k in 2:
		var ring: MeshInstance3D = set_[k]
		var pos: Vector3
		var axis := Vector3.UP
		if k < closed:
			var r: Limbs.Reach = p.limbs.right if k == 0 else p.limbs.left
			axis = r.fingers.normalized()
			pos = wrist(p, "R" if k == 0 else "L") - axis * 0.010
		elif from != Vector3.INF:
			pos = from + Vector3(0, -0.035 - 0.082 * (k if closed == 0 else 0), 0)
			axis = game.cam.global_basis.x
		else:
			ring.visible = false
			continue
		ring.visible = true
		ring.global_transform = Transform3D(Limbs.arc(Vector3.UP, axis), pos)
		at.append(pos)
	var link: MeshInstance3D = set_[2]
	link.visible = at.size() == 2
	if link.visible:
		var d: Vector3 = at[1] - at[0]
		var gap := maxf(d.length() - 0.076, 0.004)
		link.global_transform = Transform3D(Limbs.arc(Vector3.UP, d) * Basis.from_scale(Vector3(1, gap, 1)), at[0] + d / 2)


# ---------------------------------------------------------------- bodies, called from folk.gd
## What someone does with their body because of what is done to them, and whether they turn their back: [act, back to whom or INF].
func act_of(tag: RefCounted, i: int) -> Array:
	var f: Force = game.sim.force
	if f.cuffing and f.cuffing.tag == tag and f.cuffing.i == i and f.cuffing.stage == "turn":
		return ["behind", game.sim.player]
	if tag is Border.Agent:
		return ["", Vector2.INF]
	if tag.state == "custody" and i == 0:
		if tag.pos.x <= Jail.FRONT + 0.3:
			return ["", Vector2.INF]
		var h: Jail.Held = game.sim.trouble.jail.find(tag)
		if h and h.stage == "wait" and h.by and h.on >= 0:
			return ["behind", h.by.pos if h.by.pos.distance_to(tag.pos) < 1.4 else Vector2.INF]
		return ["cuffed", Vector2.INF]
	if tag.acts.has(i):
		return [tag.acts[i].act, game.sim.player if tag.acts[i].act == "held" else Vector2.INF]
	return ["", Vector2.INF]


## The rings on everyone who wears them.
func _rings() -> void:
	_used = 0
	var f: Force = game.sim.force
	for h: Jail.Held in game.sim.trouble.jail.of_area(game.here):  # only those who wear them, not everyone there is
		if h.g.state == "custody" and h.g.pos.x > Jail.FRONT + 0.3:
			var p: Person = game.folk.person(h.g, 0)
			if p:
				cuffs(p, 2 if h.on < 0 or h.on >= Jail.CUFF - 0.4 or h.stage != "wait" else (1 if h.on > 1.1 else 0))
	for a: Border.Agent in game.sim.areas[game.here].agents if game.sim.areas.has(game.here) else []:
		if a.floored > 0 and a.busy == "cuffed":
			var p: Person = game.folk.body_of(a)
			if p:
				cuffs(p, 2)
	if f.cuffing and game.mode == "ground":
		var c := f.cuffing
		var o: Person = _body(c.tag, c.i)
		if o and c.stage == "turn" and c.t > 0.5:
			var r: Limbs.Reach = game.you.body.limbs.right
			var hand := wrist(game.you.body, "R") + r.fingers.normalized() * 0.10
			cuffs(o, 0 if c.t < Force.FIRST else (1 if c.t < Force.SECOND else 2), hand if c.t < Force.SECOND else Vector3.INF)
	elif tool() == "cuffs" and _in_hand == "cuffs" and game.mode == "ground" and game.you.visible:
		cuffs(game.you.body, 0, wrist(game.you.body, "R") + game.you.body.limbs.right.fingers.normalized() * 0.10)


func _body(tag: RefCounted, i: int) -> Person:
	return game.folk.body_of(tag) if tag is Border.Agent else game.folk.person(tag, i)


# ---------------------------------------------------------------- every frame
## What your right hand does when it has nothing better to do.
func rest_pose() -> String:
	if _swap > 0:
		return "hip"
	return "ready" if _in_hand == "hands" else ("dangle" if _in_hand == "cuffs" else "carry")


## After scenes.gd has cleared away what was in people's hands in the last frame.
func tick(dt: float) -> void:
	if game.scenes.warm:
		return
	_rings()
	if game.mode != "ground":
		_belt.visible = false
		return
	if _swap > 0:
		_swap -= dt
		if _swap <= DRAW:
			_in_hand = tool()
	elif game.drive.on:
		pass  # both hands on the wheel
	elif game.you.right in ["spray", "taser"] and _in_hand == "hands":
		game.scenes._grip(game.you.right + "_b", game.you.body)  # taken from the belt for a moment
	if _in_hand in ["spray", "taser", "torch", "water", "radio"] and not game.sim.force.cuffing and game.you.visible and not game.drive.on:
		game.scenes._grip(_in_hand + "_b", game.you.body)
	var f: Force = game.sim.force
	if f.shot and f.shot.n > _shot:
		_shot = f.shot.n
		_show_shot(f.shot)
	if _was_cuffing and not f.cuffing and game.sim.trouble.jail.of_area(game.here).any(func(h: Jail.Held) -> bool: return h.led):
		now = 0  # the handcuffs are on them now, and your hands are free
		_in_hand = "hands"
	_was_cuffing = not f.cuffing.is_empty()
	if f.cuffing:
		_hands_on(dt, f.cuffing)
	elif f.held:
		_hold_on(dt, _body(f.held.g, f.held.i))
	else:
		_close = 0.0
		_walk_them()
	_belt.visible = not game.wheel and not game.sheet.visible and not game.drive.on
	_belt.modulate.a = 0.45 if game.hud.talk_box.visible else 1.0  # the numbers are for the talk then
	var show_ := "%d %d %s %s %s" % [now, ceili(f.taser), game.torch_on, f.cuffing.is_empty(), game.hud.talk_box.visible]
	if show_ != _drawn:
		_drawn = show_
		_belt.queue_redraw()


func _show_shot(q: Dictionary) -> void:
	var o := _body(q.tag, q.i)
	if not o:
		return
	if q.how != "grab":
		game.scenes.shoot(q.how, null, o, q.hit)
		game.after(1.6, func() -> void: _crowd(o))
	if q.how == "grab" or not q.hit:
		_cry(q.tag, o, "grab" if q.hit else "miss")


## Somebody nearby has something to say about it.
func _crowd(o: Person) -> void:
	for k: String in game.folk.people:
		var p: Person = game.folk.people[k]
		if p.tag is Border.Group and p.tag != o.tag and p.part == 0 and p.tag.flinched > 0 and p.position.distance_to(o.position) < 9.0:
			_cry(p.tag, p, "crowd")
			return


## Your two hands at their wrists: one ring, then the other.
func _hands_on(dt: float, c: Dictionary) -> void:
	var o := _body(c.tag, c.i)
	var you: You = game.you
	if not o:
		return
	# step up behind them, and look at what you do
	var gap: Vector3 = game.pos - o.position
	gap.y = 0.0
	if c.stage == "turn" and game._keys() == Vector2.ZERO:
		var want := 0.74
		if absf(gap.length() - want) > 0.04 and c.t < Force.DONE - 0.4:
			game.pos += gap.normalized() * clampf(want - gap.length(), -dt * 1.5, dt * 1.5)
		var to: Vector3 = o.position + Vector3(0, 0.98, 0) - game.cam.position
		var ease_ := 1.0 - exp(-dt * 3.0)
		game.yaw = lerp_angle(game.yaw, atan2(-to.x, -to.z), ease_)
		game.pitch = lerpf(game.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()) + 0.06, -0.95, 0.0), ease_)
	if c.stage != "turn" or c.t < Force.TURN - 0.35:
		you.do("right", "hip" if c.t < 0.45 else "dangle", 0.2)
		you.do("left", "palm" if c.t < 0.9 else "ready", 0.2)
		return
	if c.t > Force.SECOND + 0.15:
		_close = move_toward(_close, 0.0, dt * 3.0)
	else:
		_close = move_toward(_close, 1.0, dt * 3.0)
	you.do("right", "grab", 0.2)
	you.do("left", "grab", 0.2)
	var first: bool = c.t < Force.FIRST + 0.15
	var at := wrist(o, "R" if first else "L")
	var to_you: Vector3 = (game.cam.position - at)
	to_you.y = 0.0
	to_you = to_you.normalized()
	var right := Vector3.UP.cross(to_you).normalized()
	# the right hand closes the ring, the left one keeps the arm still a little above it
	var open := 0.05 * absf(sin(c.t * 2.2))
	_reach(you.body.limbs.right, at + to_you * (0.14 + open) + right * 0.035 + Vector3(0, 0.02, 0), -to_you + Vector3(0, -0.25, 0) - right * 0.2, Vector3.UP - right * 0.4, dt)
	_reach(you.body.limbs.left, at + to_you * 0.12 - right * 0.07 + Vector3(0, 0.10, 0), -to_you + Vector3(0, -0.35, 0) + right * 0.3, Vector3.UP + right * 0.5, dt)


func _reach(h: Limbs.Reach, at: Vector3, fingers: Vector3, thumb: Vector3, _dt: float) -> void:
	var k := smoothstep(0.0, 1.0, _close)
	h.at = h.at.lerp(at, k)
	h.fingers = h.fingers.normalized().lerp(fingers.normalized(), k)
	h.thumb = h.thumb.normalized().lerp(thumb.normalized(), k)
	h.curl = h.curl.lerp(Vector3(0.45, 0.62, 0.72), k)


## Both hands on their arms from behind.
func _hold_on(dt: float, o: Person) -> void:
	if not o:
		return
	_close = minf(1.0, _close + dt * 2.5)
	for q: Array in [["left", -0.25], ["right", 0.25]]:
		game.you.do(q[0], "grab", 0.2)
		var h: Limbs.Reach = game.you.body.limbs.left if q[0] == "left" else game.you.body.limbs.right
		var at := o.global_transform * Vector3(q[1], 1.14, 0.10)
		if at.distance_to(game.cam.position) < 0.95:
			h.at = h.at.lerp(at, smoothstep(0.0, 1.0, _close))


## Someone in handcuffs a step ahead of you: a hand on their arm.
func _walk_them() -> void:
	for h: Jail.Held in game.sim.trouble.jail.of_area(game.here):
		if h.led and h.stage == "walk":
			var o: Person = game.folk.person(h.g, 0)
			if o and o.position.distance_to(game.pos) < 1.25:
				var at := o.global_transform * Vector3(-0.22, 1.16, 0.10)
				if at.distance_to(game.cam.position) < 0.95:
					game.you.do("left", "grab", 0.2)
					var l: Limbs.Reach = game.you.body.limbs.left
					l.at = l.at.lerp(at, 0.8)


# ---------------------------------------------------------------- the belt on the screen
func _draw() -> void:
	var font: Font = game.hud.font
	var f: Force = game.sim.force
	var w := TOOLS.size() * (CELL + GAP) - GAP
	var t := tool()
	var line: String = NAMES[t] + "   click: " + CLICK[t]
	if t == "taser" and f.taser > 0:
		line = "Taser   loading, %d s" % ceili(f.taser)
	var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	_belt.draw_string_outline(font, Vector2(w - wide, 14), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(Hud.INK, 0.6))
	_belt.draw_string(font, Vector2(w - wide, 14), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Hud.PAPER)
	for i in TOOLS.size():
		var r := Rect2(i * (CELL + GAP), 26, CELL, CELL)
		var on := i == now
		_belt.draw_rect(r, Color(Hud.AMBER, 0.95) if on else Color(Hud.INK, 0.62))
		var c := Hud.INK if on else Hud.PAPER
		if TOOLS[i] == "taser" and f.taser > 0:
			_belt.draw_rect(Rect2(r.position + Vector2(0, CELL - 4), Vector2(CELL * (1.0 - ceilf(f.taser) / Force.RELOAD), 4)), Hud.AMBER if not on else Hud.INK)
			c = Color(c, 0.5)
		_icon(TOOLS[i], r.get_center() + Vector2(2, 3), c)
		if not game.hud.talk_box.visible:
			_belt.draw_string(font, r.position + Vector2(4, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(Hud.INK if on else Hud.PAPER, 0.75))


func _icon(what: String, m: Vector2, c: Color) -> void:
	var box := func(x: float, y: float, w: float, h: float) -> void: _belt.draw_rect(Rect2(m + Vector2(x, y), Vector2(w, h)), c)
	match what:
		"hands":
			box.call(-7, -1, 14, 11)
			for k in 4:
				_belt.draw_line(m + Vector2(-5.2 + k * 3.5, 0), m + Vector2(-5.2 + k * 3.5, [-8.0, -11.0, -11.5, -9.0][k]), c, 2.6, true)
			_belt.draw_line(m + Vector2(-6, 6), m + Vector2(-11.5, 0), c, 2.8, true)
		"cuffs":
			_belt.draw_arc(m + Vector2(-7, 3), 5.6, 0, TAU, 24, c, 2.4, true)
			_belt.draw_arc(m + Vector2(7, 3), 5.6, 0, TAU, 24, c, 2.4, true)
			_belt.draw_arc(m + Vector2(0, -1), 5.0, PI * 1.1, PI * 1.9, 12, c, 2.0, true)
		"spray":
			box.call(-5, -4, 10, 15)
			box.call(-3, -9, 7, 4)
			for k: int in [-1, 0, 1]:
				_belt.draw_line(m + Vector2(-6, -7), m + Vector2(-12, -7 + k * 4), c, 1.6, true)
		"taser":
			box.call(-12, -7, 21, 7)
			_belt.draw_colored_polygon(PackedVector2Array([m + Vector2(2, 0), m + Vector2(9, 0), m + Vector2(12, 11), m + Vector2(5, 11)]), c)
		"torch":
			box.call(-2, -3, 14, 6)
			_belt.draw_colored_polygon(PackedVector2Array([m + Vector2(-2, -3), m + Vector2(-7, -7), m + Vector2(-7, 7), m + Vector2(-2, 3)]), c)
			if game.torch_on:
				for k: int in [-1, 0, 1]:
					_belt.draw_line(m + Vector2(-9, k * 4), m + Vector2(-13, k * 6), c, 1.6, true)
		"water":
			box.call(-5, -4, 10, 15)
			box.call(-2.5, -10, 5, 5)
		"radio":
			box.call(-5, -5, 11, 16)
			_belt.draw_line(m + Vector2(4, -5), m + Vector2(4, -13), c, 2.0, true)


# ---------------------------------------------------------------- for tests
func selftest(check: Callable, run: Callable) -> void:
	var b: Border = game.sim
	var meet: Meet = game.meet
	b.trouble.on = false
	var single := func(q: Border.Group) -> bool: return q.looks.size() == 1 and q.looks[0] != "elder"
	# the belt
	game.end_talk()
	for i in TOOLS.size():
		game._key(KEY_1 + i, true)
		check.call(tool() == TOOLS[i], "key %d takes out the %s" % [i + 1, NAMES[TOOLS[i]].to_lower()])
	run.call(20)
	check.call(not scroll(1, 1.0) and scroll(-1, 1.0) and tool() == "water", "the wheel goes along the belt, and past the end it is left for going up")
	# someone in line, tased
	var g: Border.Group = meet.in_line(single, run)
	run.call(10)
	game._key(KEY_4, true)
	run.call(20)
	if g.seated:
		for i in 60:  # until the car stands
			if g.car.still():
				break
			run.call(5)
		check.call(b.force.why_not(b, game.here, g, 0, "taser") == "Ask them to step out first", "not through the window of a car")
		g.talking = true
		b.cars.step_out(g)
		run.call(20)
	var p: Person = game.folk.person(g, 0)
	meet.stand_by(p, 3.0)
	run.call(1)
	meet.look_to(p)
	var was := b.public
	click()
	game.hud.queue.clear()
	game.hud.radio.visible = false
	game.hud.talk_left = 0
	game.hud.tell("vega", "Someone slipped past us.")
	run.call(12)
	check.call(game.hud.calm > 5.0 and not game.hud.radio.visible and game.hud.queue.size() == 1, "the radio waits while people around you react")
	var tries := 0
	while g.stun <= 0 and tries < 4:
		tries += 1
		b.force.taser = 0.0
		b.force.use(b, game.here, g, 0, "taser")
	run.call(3)
	g.talking = false
	check.call(g.stun > 0 and p.sk.get_node("Bend").act == "shocked", "you can tase someone in line, and they go down")
	check.call(b.public < was - 5.0 and b.trouble.tape[-1].you, "and trust falls with it (%.0f to %.0f): %s" % [was, b.public, b.trouble.tape[-1].text])
	check.call(b.areas[game.here].press != null or b.newsroom.visits > 0, "the news comes")
	click()
	check.call(b.force.why_not(b, game.here, g, 0, "taser").begins_with("Loading"), "the taser has to load again")
	run.call(400)
	check.call(g.stun <= 0, "and they get up again")
	# whoever is cut off says nothing more
	g = meet.in_line(single, run)
	p = game.folk.person(g, 0)
	game.voices.say(p, Voices.of(g, 0), "Thank you. I told you already.")
	run.call(1)
	var spoke: bool = game.voices.speaking(p)
	game.voices.cut(p)
	run.call(90)
	check.call(spoke and not p.mouth.playing and not game.voices.speaking(p) and p.speech == "", "someone you cut off does not go on talking")
	# talking still takes the numbers
	g = meet.in_line(single, run)
	meet.stand_by(game.folk.person(g, 0), 1.6)
	game._key(KEY_E, true)
	run.call(2)
	var t := now
	game._key(KEY_6, true)
	check.call(now == t and game.chat.asking, "while you talk the numbers are for the talk, not the belt")
	game.end_talk()
	# detain them yourself
	game._key(KEY_2, true)
	run.call(20)
	p = game.folk.person(g, 0)
	meet.stand_by(p, 1.4)
	click()
	check.call(b.force.cuffing.get("tag") == g, "handcuffs: they are told to turn around")
	for i in 60:
		if not g.seated:  # out of the car first
			break
		run.call(1)
	run.call(46)
	var back := Vector2(-sin(p.heading), cos(p.heading))
	check.call(back.dot((g.pos - b.player).normalized()) > 0.8, "they turn their back to you")
	run.call(9)
	# without a picture the drawn hand stays where it was, so this is where it is told to go; stage() prints the drawn one
	var hand: float = game.you.body.limbs.right.at.distance_to(wrist(p, "R"))
	run.call(25)
	var hand2: float = game.you.body.limbs.right.at.distance_to(wrist(p, "L"))
	check.call(hand < 0.24 and hand2 < 0.24, "your hand is at one wrist, then at the other (%.2f and %.2f m)" % [hand, hand2])
	run.call(70)
	var h: Jail.Held = b.trouble.jail.find(g)
	check.call(g.state == "custody" and h and h.led, "and they are in handcuffs, yours to walk there")
	for q: Array in _sets.slice(0, 1):
		check.call(q[0].visible and q[1].visible and q[0].global_position.distance_to(wrist(p, "R")) < 0.06 and q[1].global_position.distance_to(wrist(p, "L")) < 0.06, "a ring on each wrist, none in the air")
	for i in 900:
		if h.stage == "in":
			break
		var to: Vector2 = g.pos - b.player
		if to.length() > 1.0:
			var next := b.player + to.normalized() * 0.06
			game.pos = game.world.at(next.x, next.y)
		run.call(1)
	check.call(h.stage == "in", "you walk them to a cell")
	b.trouble.jail.let_go(b, h)
	# never a child, and never beside one
	var fam: Border.Group = meet.in_line(func(q: Border.Group) -> bool: return q.looks.size() > 1 and q.looks[1].begins_with("child") and q.wet == null, run)
	b.player = fam.pos + Vector2(-1.2, 0)
	check.call(b.force.why_not(b, game.here, fam, 1, "taser") == "Never on a child" and b.force.use(b, game.here, fam, 1, "grab") == "Never on a child", "never on a child")
	check.call(b.force.why_not(b, game.here, fam, 0, "cuffs") == "The child first", "and a parent only once the child stands aside")
	# your own agent
	var a: Border.Agent = b.areas[game.here].agents[2]
	b.order(game.here, a, "spot", Vector2(-9, -2))
	a.pos = Vector2(-9, -2)
	b.player = Vector2(-9, 0)
	b.force.taser = 0.0
	tries = 0
	while a.floored <= 0 and tries < 6:
		tries += 1
		b.force.taser = 0.0
		b.player = Vector2(-9, 0)
		b.force.use(b, game.here, a, 0, "taser")
	b.order(game.here, a, "gate")
	check.call(a.floored > 0 and a.order == "off", "an agent you tase is down, and does not take orders")
	reset()
	b.trouble.on = true


# ---------------------------------------------------------------- for pictures
## what is kit:<what>:<number>. You stand at off from the person. belt: that tool in your hand. cuffs, taser, spray: that many seconds in.
## walk: on the way to the cells. agent: an agent puts on the handcuffs. family: talk to that one of three. after: that long after a taser in line.
func stage(what: String, off: Vector2, turn: float, tilt: float) -> void:
	var q := what.split(":")
	var n := float(q[2]) if q.size() > 2 else 0.0
	var b: Border = game.sim
	b.trouble.on = false
	b.force.shot = {}
	b.force.stop_cuffing()
	reset()
	var g: Border.Group
	var hour := b.clock
	for i in 5000:
		for o: Border.Group in b.areas[game.here].line():
			if not g and o.state == "line" and o.path.is_empty() and o.wet == null and o.pos.x < 9.0 and (o.looks[0] == "mother" and o.looks.size() > 1 if q[1] == "family" else o.looks.size() == 1 and o.looks[0] in ["worker", "youth"]):
				g = o
		if g and (q[1] != "after" or b.areas[game.here].line().size() > 3):
			break
		b.areas[game.here].open = q[1] != "after"
		b.tick(0.1)
	if not g:
		print("drawn: nobody in line for ", what)
		return
	if q[1] == "family" and g.looks.size() == 2:
		g.looks.append("worker")
	if b.clock - hour > 2.0 * Border.HOUR:  # a picture of the night stays one, however long it took them to come
		b.clock = hour
	g.talking = true
	var look := func() -> void:
		var to: Vector3 = game.world.at(g.pos.x, g.pos.y) - game.pos
		game.yaw = atan2(-to.x, -to.z) + deg_to_rad(turn)
		game.pitch = deg_to_rad(tilt)
		game.look = Vector2(game.yaw, game.pitch)
		game.last_look = game.look
	var c := g.pos + off
	game.pos = game.world.at(c.x, c.y)
	b.player = c
	look.call()
	var tool_: String = {"belt": TOOLS[int(n)], "after": "taser", "walk": "cuffs", "agent": "hands", "family": "hands"}.get(q[1], q[1])
	now = TOOLS.find(tool_)
	_in_hand = tool_
	await get_tree().create_timer(0.8).timeout
	var until := func(ok: Callable) -> void:
		var t0 := Time.get_ticks_msec()
		while not ok.call() and Time.get_ticks_msec() - t0 < 25000:
			await get_tree().process_frame
	var p: Person = game.folk.person(g, 0)
	match q[1]:
		"cuffs", "walk":
			force("cuffs", p)
			await until.call(func() -> bool: return b.force.cuffing.is_empty() or q[1] == "cuffs" and b.force.cuffing.t >= n)
			var side := "R" if n < Force.FIRST else "L"
			print("drawn: your hand %.2f m from their %s wrist, their wrists %.2f m apart" % [wrist(game.you.body, "R").distance_to(wrist(p, side)), side, wrist(p, "R").distance_to(wrist(p, "L"))])
			if q[1] == "walk":
				var h: Jail.Held = b.trouble.jail.find(g)
				await until.call(func() -> bool:
					var d: Vector2 = g.pos - b.player
					if d.length() > 1.0:
						var next := b.player + d.normalized() * minf(0.06, d.length() - 1.0)
						game.pos = game.world.at(next.x, next.y)
					look.call()
					return h == null or h.stage == "walk" and h.t > n)
		"taser", "spray", "after":
			for i in 300:  # until the dice say hit
				var was: int = b.force.rng.state
				if b.force.rng.randf() < 0.7:
					b.force.rng.state = was
					break
			force(tool_, p)
			var t0: float = game.clock
			await until.call(func() -> bool: return b.force.shot.has("hit") and game.clock - t0 > n + AIM)
		"agent":
			g.talking = false
			b.trouble.arrest(b, game.here, g, null, "doubt", true)
			var h: Jail.Held = b.trouble.jail.find(g)
			await until.call(func() -> bool:
				look.call()
				return h.on >= n)
		"family":
			game.meet.look_to(game.folk.person(g, int(n)))
			await get_tree().create_timer(0.3).timeout
			game.use()
			if int(n) == 0:
				g.story.away = {}
			for k: int in [0, 1] if int(n) == 1 else [6, 1, 2]:
				if k:
					game.choose(k)
			await get_tree().create_timer(2.6).timeout
	await get_tree().create_timer(0.05).timeout
	b.trouble.on = true
	game.scenes.frozen = true
