class_name Meet
extends Node3D
## Dealing with people face to face: who you are pointing at, the light around them, and what is written under it.
## Everything asks at() who that is, so the person who lights up is always the one E acts on.

const FAR := 3.4  # how close you have to be to talk
const SHOUT := 14.0  # and for someone who runs to hear you
## What someone is called before you know more: by the part they play in folk.gd.
const CALL := {"mother": "Woman", "child": "Child", "youth": "Young man", "elder": "Older man", "worker": "Man", "reporter": "Reporter", "camera": "Camera operator"}
const TALK := ["line", "check", "coming", "down", "caught", "tent", "leaving", "ashore"]
const DOES := {"coming": "on the way", "line": "waiting", "check": "at the desk", "tent": "waiting in the tent", "leaving": "on the way out", "runner": "running",
	"caught": "going back to the gate", "down": "collapsed", "asking": "from the news", "custody": "in handcuffs", "ashore": "from the boat", "swim": "in the water",
	"towed": "on your line", "minded": "waiting for the care worker"}

var game: Node3D
var lit: Person  # who has the light around them
var rim := ShaderMaterial.new()
var glow := ShaderMaterial.new()
var _much := 0.0
var _name: Label
var _back: Panel  # behind the words, or they get lost on a white shirt
var now := {"p": null, "do": "", "kind": ""}  # at(), once a frame, for whatever is drawn


func build(g: Node3D) -> void:
	game = g
	rim.shader = load("res://shaders/rim.gdshader")
	glow.shader = load("res://shaders/glow.gdshader")
	glow.next_pass = rim
	_name = game.hud.label(18, Hud.AMBER)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.hud.ground.add_child(_name)
	_back = Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(Hud.INK, 0.42)
	s.set_corner_radius_all(4)
	_back.add_theme_stylebox_override("panel", s)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.ground.add_child(_back)
	game.hud.ground.move_child(_back, 0)


# ---------------------------------------------------------------- pointing
## Who you are pointing at, and what E does: {"p": Person or null, "do": words, "kind": what sort of thing it is}.
func at() -> Dictionary:
	var out := {"p": null, "do": "", "kind": ""}
	if game.mode != "ground" or game.scenes.menu or game.scenes.cells.menu:
		return out
	if game.drive.on:
		return {"p": null, "do": game.drive.can_use(), "kind": "drive"}
	var p: Person = game.folk.aimed(game.kit.far() if not game.talk_with else FAR)
	if game.talk_with:  # someone else of the same group can join in
		if game.talk_with.kind != "press" and p and p.tag == game.talk_with and p.part != game.talk_who:
			return {"p": p, "do": "Talk to " + Chat.pronoun(p.look), "kind": "switch"}
		out.p = game.folk.person(game.talk_with, game.talk_who)
		return out
	var s: Array = game.scenes.aimed()
	if s and (not p or p.tag is Border.Group and p.tag in s[0].who or p.position.distance_to(game.pos) > minf(FAR, s[2].position.distance_to(game.pos))):  # not a bystander behind it
		return {"p": s[2], "do": "Decide about them" if s[0].stage == "held" else "Step in", "kind": "scene"}
	if not p or _state(p) == "custody":
		var cells: String = game.scenes.cells.prompt()
		if cells:
			return {"p": null, "do": cells, "kind": "cells"}
	var sea: Array = game.shore.at_hand(p)
	if sea[1]:
		return {"p": sea[0], "do": sea[1], "kind": "shore"}
	if not p:  # someone running is worth a shout from farther away
		p = game.folk.aimed(SHOUT)
		return {"p": p, "do": "Shout: stop", "kind": "shout"} if p and _state(p) == "runner" else {"p": null, "do": game.drive.can_use(), "kind": "drive"}
	out.p = p
	if game.sim.force.held.get("g") == p.tag:
		return {"p": p, "do": "Let go of " + Chat.pronoun(p.look), "kind": "held"}
	if p.position.distance_to(game.cam.position) > FAR + 1.0 and _state(p) != "runner" or game.sim.force.cuffing:
		return out  # close enough for the taser, too far to talk
	if p.mouth.playing or game.voices.speaking(p) or (p.tag.floored > 0 if p.tag is Border.Agent else p.tag.stun > 0):
		return out
	if p.tag is Border.Agent:
		out.do = "Talk to " + p.tag.name
		out.kind = "agent"
		return out
	var g: Border.Group = p.tag
	if g.state == "runner":
		out.do = "Stop them"
		out.kind = "runner"
	elif g.kind == "press":
		out.do = "Answer the news" if g.state == "asking" and g.path.is_empty() else ""
		out.kind = "press"
	elif g.state in TALK or g.state == "custody" and p.part == 0 and g.pos.x > Jail.FRONT + 0.4:
		out.do = "Talk to " + Chat.pronoun(p.look)
		out.kind = "talk"
	return out


static func _state(p: Person) -> String:
	return p.tag.state if p.tag is Border.Group else ""


# ---------------------------------------------------------------- the words under it
## "Mother, 34" once you know it, "Woman, waiting" before.
func called(p: Person) -> String:
	if p.tag is Border.Agent:
		return "Agent " + p.tag.name
	var g: Border.Group = p.tag
	var look: String = g.looks[p.part] if p.part < g.looks.size() else p.who
	var who: String = "Care worker" if g.kind == "care" and look == "mother" or g.state == "carer" else CALL.get(look, "Someone")
	var known: String = game.sim.stories.known(g, p.part)
	if known:
		return known
	if p.part == 0 and g.file and g.file.shown:
		return "%s, %d" % ["Mother" if g.kind == "family" else g.file.card.name, g.file.say.age]
	if g.acts.has(p.part) and g.acts[p.part].act in ["shocked", "sprayed"] and g.stun > 0:
		return who + ", on the ground"
	return who + (", " + DOES[g.state] if g.state in DOES else "")


# ---------------------------------------------------------------- the light around them
func _light(p: Person) -> void:
	if p == lit:
		return
	if lit and is_instance_valid(lit):
		lit.light(null)
	lit = p
	_much = 0.0
	if lit:
		lit.light(glow)


func tick(dt: float) -> void:
	if game.mode != "ground":  # nothing to do for anyone from above
		if lit:
			_light(null)
		now = {"p": null, "do": "", "kind": ""}
		return
	now = at()
	var p: Person = now.p if game.fly >= 1.0 and not game.wheel and not game.sheet.visible and not game.sim.force.cuffing else null
	_light(p)
	if lit and _much < 1.0:
		_much = move_toward(_much, 1.0, dt * 7.0)
		for m: ShaderMaterial in [rim, glow]:
			m.set_shader_parameter("much", _much)
			m.set_shader_parameter("light", lerpf(1.25, 0.95 if m == rim else 0.35, game.world.dark))
	_name.visible = p != null and (not game.talk_with or now.kind == "switch") and not game.hud.menu_open
	if _name.visible:
		var text := called(p)
		if text != _name.text:
			_name.text = text
			_name.reset_size()
		var size: Vector2 = _name.get_viewport_rect().size
		_name.position = Vector2(size.x / 2 - _name.size.x / 2, size.y * 0.62 - 32)
		var r := Rect2(_name.position, _name.size)
		if game.hud.prompt.visible:
			r = r.merge(Rect2(game.hud.prompt.position, game.hud.prompt.size))
		r = r.grow_individual(14, 5, 14, 7)
		_back.position = r.position
		_back.size = r.size
	_back.visible = _name.visible


## Behind the loading screen: draw it once by day and once by night.
func rehearse(p: Person) -> void:
	_light(p)
	_much = 1.0
	rim.set_shader_parameter("much", 1.0)
	glow.set_shader_parameter("much", 1.0)


func forget() -> void:
	_light(null)


# ---------------------------------------------------------------- for tests
## Stand this far in front of someone and look them in the face.
func stand_by(p: Person, far := 1.7) -> void:
	var fwd: Vector2 = p.tag.heading.normalized() if p.tag.heading.length() > 0.1 else Vector2(-1, 0)
	var spots: Array = [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5].map(func(side: float) -> Vector2: return game.world.uv(p.position) + fwd.rotated(side) * far)  # from where nobody stands in between
	if p.tag is Border.Group and p.tag.seated and far < 2.5:  # at the window, not on the hood: from there you reach everyone in the car
		spots.push_front(Cars.beside(p.tag))
	for q: Vector2 in spots:
		game.pos = game.world.at(q.x, q.y)
		game.vel = Vector2.ZERO
		game.sim.player = q
		game._camera(0.0)
		look_to(p)
		if game.folk.aimed(far + 1.0) == p:
			return


func look_to(p: Person) -> void:
	game.shore._look_to(p.position + Vector3(0, 0.95 if p.who.begins_with("child") else 1.4, 0))


## Someone of this kind who stands in line, waited for if need be.
func in_line(ok: Callable, run: Callable) -> Border.Group:
	for i in 400:
		for g: Border.Group in game.sim.areas[game.here].line():
			if g.state == "line" and g.path.is_empty() and (not g.seated or g.car.still() and g.car.waited > 1.0) and ok.call(g) and game.folk.people.has("g%d_0" % g.id):
				return g
		if i % 30 == 29 and game.sim.areas[game.here].line().size() < 5:  # hardly anyone comes at night
			game.sim._arrive(game.sim.areas[game.here])
		run.call(20)
	var b: Border = game.sim
	print("  [nobody came: %s, hour %.1f, paused %s, report %s, in line %s]" % [game.here, b.hour(), game.halted(), game.report.visible, b.areas[game.here].line().map(func(g: Border.Group) -> Array: return [g.id, g.looks, g.state, g.path.size(), g.wet != null, game.folk.people.has("g%d_0" % g.id)])])
	return null


func selftest(check: Callable, run: Callable) -> void:
	game.sim.trouble.on = false
	if game.mode != "ground":
		game.land(Vector2(-8, 4))
	run.call(30)
	var fam := in_line(func(g: Border.Group) -> bool: return g.kind == "family", run)
	fam.talking = true
	for i: int in [0, 1, 0]:
		var p: Person = game.folk.people["g%d_%d" % [fam.id, i]]
		stand_by(p, 1.5)
		game.folk.sync(0.0)
		look_to(p)
		tick(0.2)
		check.call(lit == p and at().p == p, "you point at the %s, and that is who lights up" % ("child" if i else "mother"))
		var skin: Material = p.sk.find_children("*", "MeshInstance3D", true, false)[0].get_surface_override_material(0)
		check.call(skin.next_pass == glow and Person.material(p.who, "body").next_pass == null, "only that one, not everyone with the same body")
	check.call(_name.visible and _name.text.begins_with("Woman, "), "and a line says who it is (%s)" % _name.text)
	game.shore._look_to(game.cam.position + Vector3(0, 5, 1))
	tick(0.1)
	check.call(lit == null and not _name.visible, "look away and the light is gone")
	fam.talking = false
	var a: Person = game.folk.body_of(game.sim.areas[game.here].agents[0])
	stand_by(a, 1.6)
	tick(0.1)
	check.call(lit == a and "Agent" in _name.text, "the same for an agent (%s)" % _name.text)
	game.sim.trouble.on = true


## Every person by themselves, and everyone you talk to stops.
func selftest_each(check: Callable, run: Callable) -> void:
	var b: Border = game.sim
	b.trouble.on = false
	var three := in_line(func(g: Border.Group) -> bool: return g.looks.size() == 3 and g.wet == null, run)
	check.call(three != null, "some families have their father with them")
	if not three:
		return
	three.thirst = 0.3
	for i: int in [0, 2, 1]:
		var p: Person = game.folk.person(three, i)
		if game.talk_with == null:
			stand_by(p, 1.7)
		look_to(p)
		check.call(at().p == p and at().do == "Talk to " + ["her", "the child", "him"][i], "you can turn to each of three (%s)" % at().do)
		game._key(KEY_E, true)
		check.call(game.talk_with == three and game.talk_who == i, "and talk to that one")
		if i != 1:
			game._key(KEY_6, true)
		game._key(KEY_1, true)
		game._key(KEY_4 if i != 1 else KEY_3, true)
		run.call(60)
		look_to(p)  # two in the front seats are nearly in one line from the window
		tick(0.2)
		var s: Stories.Soul = three.story.souls[i]
		check.call(s.told.size() == 2 and lit == p, "who answers for themselves (%s: %s)" % [three.looks[i], s.says["with"]])
		check.call(three.speed == 0.0 and three.talking, "and they stay with you")
	check.call("Father:" in game.hud.talk_fact.text and "Child:" in game.hud.talk_fact.text, "what each said stands side by side")
	check.call(called(game.folk.person(three, 1)) == three.story.souls[1].name, "and you know the child's name (%s)" % called(game.folk.person(three, 1)))
	check.call(not game.hud.talk_rows.get_children().any(func(n: Node) -> bool: return "papers" in (n.get_child(1) as Label).text), "papers stay with the adult")
	# a few steps aside
	game.chat.turn_to(0)
	if three.seated:
		game._key(KEY_8, true)
		run.call(90)
		check.call(not three.seated and three.talking, "a family in a car gets out when you ask")
	var kid: Person = game.folk.person(three, 1)
	var was := kid.position
	game._key(KEY_7, true)
	run.call(220)  # your question, the parent's answer, then the walk
	check.call(kid.position.distance_to(was) > 1.6 and b.stories.apart(three, 1), "with the parent's word the child comes a few steps aside (%.1f m)" % kid.position.distance_to(was))
	game.end_talk()
	check.call(game.talk_with == null and not three.talking, "you say goodbye")
	run.call(120)
	check.call(not three.story_away(), "and the child is back at their hand")
	# stop whoever is on their way
	var g := in_line(func(q: Border.Group) -> bool: return q.looks.size() == 1, run)
	b._settle(b.areas[game.here], g, "in", false)
	run.call(40)
	stand_by(game.folk.person(g, 0), 1.6)
	check.call(at().kind == "talk", "you can stop someone who is leaving (%s)" % at().do)
	game._key(KEY_E, true)
	var here := g.pos
	run.call(100)
	var still := g.pos
	run.call(10)
	check.call(g.pos.distance_to(here) < (3.0 if g.seated else 0.1) and g.pos == still and (g.seated or g.heading.dot((b.player - g.pos).normalized()) > 0.95), "they stand still and look at you")
	here = still
	game.end_talk()
	run.call(60)
	check.call(g.pos.distance_to(here) > 0.8, "and go on when you are done")
	# and someone who runs
	var r := in_line(func(q: Border.Group) -> bool: return q.looks.size() == 1 and q != g, run)
	if r.seated:  # nobody runs in their car
		b.cars.abandon(r)
	r.state = "runner"
	r.path = [Vector2(-7, -40)] as Array[Vector2]
	r.pos = Vector2(-6, -10)
	run.call(12)
	stand_by(game.folk.person(r, 0), 8.0)
	check.call(at().kind == "shout", "a runner you can only shout at (%s)" % at().do)
	var tries := 0
	while r.state == "runner" and tries < 9:
		tries += 1
		b.shout_stop(game.here, r)
	check.call(r.state == "caught", "and after %d times they stop" % tries)
	b.trouble.on = true
