class_name Folk
extends Node3D
## Puts bodies on the people of one area. The border decides where everyone is; this only shows it.

var game: Node3D
var people := {}  # key -> Person
var spare := {}  # look -> bodies nobody is using
const BODIES := {"mother": ["mother", "mother2", "mother3"], "child": ["child", "child2", "child3"], "youth": ["youth", "youth2", "youth3"],
	"elder": ["elder", "elder2", "elder3"], "worker": ["worker", "worker2", "worker3"]}  # the same part, different people


func build(g: Node3D) -> void:
	game = g


func _take(key: String, look: String) -> Person:
	var p: Person
	if spare.get(look, []):
		p = spare[look].pop_back()
	else:
		p = Person.new()
		add_child(p)
		p.setup(look, look.begins_with("mother") or look in ["bell", "reporter"])
	p.visible = true
	p.fresh = true
	people[key] = p
	return p


## One body of everyone who can turn up, standing by. Loading one in the middle of the game would stop it for most of a second.
func stock() -> void:
	var all := ["bell", "ortiz", "cole", "reporter", "camera"]
	for part: String in BODIES:
		all.append_array(BODIES[part])
	for look: String in all:
		_take("stock " + look, look)


func clear() -> void:
	for k in people.keys():
		_give(k)


## Everyone keeps the same body for as long as they are around.
func body(g: Border.Group, i: int) -> String:
	var set_: Array = BODIES.get(g.looks[i], [g.looks[i]])
	return set_[Stories.body(g, i, set_.size())]


func _give(key: String) -> void:
	var p: Person = people[key]
	game.voices.cut(p)
	p.visible = false
	p.tag = null
	if not p.who in spare:
		spare[p.who] = []
	spare[p.who].append(p)
	people.erase(key)


func sync(dt: float) -> void:
	var w: World = game.world
	var a: Border.Area = game.sim.areas[game.here]
	var seen := {}
	var you: Vector3 = game.cam.position if game.mode == "ground" else Vector3.INF
	for g: Border.Agent in a.agents + game.sim.works.going[a.key]:
		if g == game.sim.driven:
			continue  # that is you
		var key := "a%d" % g.id
		seen[key] = true
		var p: Person = people[key] if key in people else _take(key, "bell" if g.woman else ["ortiz", "cole"][g.id / 2 % 2])
		p.tag = g
		p.part = 0
		var ride: Patrol.Ride = game.sim.patrol.of(a.key)
		if ride and ride.by == g:
			if game.traffic.near(ride.car):
				_seat(p, ride.car, 0, "drive", p.fresh, dt)
			else:
				_give(key)
			continue
		var stand := ""
		if g.busy == "check":
			stand = "check" if fmod(game.sim.clock + g.id * 3.0, 9.0) < 5.0 else "listen"
		elif g.busy == "help":
			stand = "crouch" if g.target and g.target.state == "down" else "talk"
		var act: String = game.scenes.agent_act(g)
		var turned: Array = game.kit.act_of(g, 0)
		if turned[0]:
			act = turned[0]
		if act:
			game.scenes.bend(p, act, p.fresh)
			stand = game.scenes.clip(act)
		p.look_spot = Vector3.INF
		if g.target and "g%d_0" % g.target.id in people:
			p.look_spot = people["g%d_0" % g.target.id].eyes()
		_show(p, game.shore.at(g.pos), g.heading if turned[1] == Vector2.INF else g.pos - turned[1], g.speed, stand, dt, you)
		game.shore.pose_agent(p, g, dt)
	for g in a.groups:
		if g.car and g.seated:
			_in_car(g, dt, you, seen)
			continue
		var fwd := g.heading.normalized() if g.heading.length() > 0.01 else Vector2(-1, 0)
		for i in g.looks.size():
			var key := "g%d_%d" % [g.id, i]
			seen[key] = true
			if key in people and people[key].look != g.looks[i]:  # someone else of the group has taken this place
				_give(key)
			var p: Person = people[key] if key in people else _take(key, body(g, i))
			p.look = g.looks[i]
			p.tag = g
			p.part = i
			var at := Border.beside(g, i)
			var stand := ""
			var face := fwd
			if g.talking and you != Vector3.INF:  # each of them turns to you, where they stand
				face = (game.sim.player - at).normalized()
			var speed := g.speed
			if g.story and g.story.away.has(i):  # a child a few steps aside
				var step: Dictionary = g.story.away[i]
				at = step.at
				face = step.get("way", fwd)
				speed = step.get("speed", 0.0)
			if g.state == "trouble":
				var q: Array = game.scenes.pose(g, i, at, fwd)
				at = q[0]
				face = q[1]
				speed = q[2]
				stand = q[3]
				if i == 0:
					game.scenes.bend(p, game.scenes.act_of(game.sim.trouble.of(g), g), p.fresh)
			match g.state:
				"custody":
					stand = "nervous" if g.pos.x < Jail.FRONT and g.id % 2 == 0 else ""
				"down":
					stand = "crouch"
				"check":
					stand = "listen"
				"line":
					stand = "nervous" if (g.id + i) % 3 == 0 or g.thirst > 0.6 else ""
				"asking":
					stand = "report" if i == 0 and p.mouth.playing else ""
			if g.acts or g.state == "custody" or game.sim.force.cuffing:
				var act: Array = game.kit.act_of(g, i)
				if act[0]:
					game.scenes.bend(p, act[0], p.fresh)
					stand = game.scenes.clip(act[0])
					speed = g.speed if act[0] == "cuffed" else 0.0
				if act[1] != Vector2.INF:
					face = at - act[1]
			if g.seat:
				at = g.seat.get("at", at)
			p.look_spot = Vector3.INF
			if i == 1 and g.kind == "press":
				p.look_spot = you
			if g.wet and not g.state in ["trouble", "custody"]:  # came by sea: see shore.gd
				var spot: Vector3 = game.shore.where(g, i, at, fwd, dt)
				_show(p, spot, fwd, game.shore.speed, game.shore.stand(g, i, stand), dt, you)
				game.shore.pose(p, g, i, spot, dt)
			else:
				_show(p, w.at(at.x, at.y), face, speed, stand, dt, you)
	for c: Cars.Car in a.cars if "cars" in a else []:
		if c.officer and c.phase != "lane" and game.traffic.near(c):  # an agent drives it away
			var key := "c%d" % c.id
			seen[key] = true
			var new_ := not key in people
			var p: Person = _take(key, "cole") if new_ else people[key]
			_seat(p, c, 0, "drive", new_, dt)
	for k in people.keys():
		if not k in seen:
			_give(k)


## People in their car, each in a seat and each their own, so any of them can be looked at and talked to.
func _in_car(g: Border.Group, dt: float, you: Vector3, seen: Dictionary) -> void:
	if not game.traffic.near(g.car):
		return
	for i in g.looks.size():
		var key := "g%d_%d" % [g.id, i]
		seen[key] = true
		if key in people and people[key].look != g.looks[i]:
			_give(key)
		var new_ := not key in people
		var p: Person = _take(key, body(g, i)) if new_ else people[key]
		p.look = g.looks[i]
		p.part = i
		p.tag = g
		p.look_spot = Vector3.INF
		var seat := Traffic.place(g, i)
		if you != Vector3.INF and (p.mouth.playing or g.talking or p.position.distance_to(you) < 3.4):
			p.look_spot = you
		elif i == 0 and g.state == "check" and g.lane > 0:  # the agent at the window
			var at := Cars.desk(game.here, g.lane)
			p.look_spot = game.world.at(at.x, at.y) + Vector3(0, 1.6, 0)
		_seat(p, g.car, seat, game.traffic.act(g, i), new_, dt)


func _seat(p: Person, c: Cars.Car, seat: int, act: String, new_: bool, dt: float) -> void:
	game.traffic.sit(p, c, seat)
	game.scenes.bend(p, act, new_)
	p.track(dt, p.position, p.heading, 0.0, "")


func _show(p: Person, at: Vector3, dir: Vector2, v: float, stand: String, dt: float, you: Vector3) -> void:
	if you != Vector3.INF and (p.mouth.playing or p.position.distance_to(you) < 3.4) and not game.kit.act_of(p.tag, p.part)[0] in ["shocked", "behind", "cuffed"]:
		p.look_spot = you
		if game.talk_with and game.talk_with == p.tag and p.tag.story and p.part < p.tag.story.souls.size():
			var nerve: float = p.tag.story.souls[p.part].nerve
			if nerve > 0.45:  # they look away now and then, and shift about. Honest people do it just as often
				if sin(game.clock * 1.3 + p.tag.id) + sin(game.clock * 0.7 + p.part) > 1.9 - nerve * 1.6:
					p.look_spot = you + p.global_basis.x * (2.2 if p.tag.id % 2 else -2.2) - Vector3(0, 0.9, 0)
				if not stand:
					stand = "nervous"
	p.track(dt, at, atan2(-dir.x, dir.y), v, stand)


## The person in the middle of the picture: the first one you look straight at, or else the one closest to it.
func aimed(far: float) -> Person:
	var best: Person
	var hit := false
	var top := INF
	var aside := INF
	var fwd: Vector3 = -game.cam.global_basis.z
	var flat := Vector2(fwd.x, fwd.z).normalized()
	for k in people:
		var p: Person = people[k]
		if p.position.distance_squared_to(game.cam.global_position) > (far + 2.0) * (far + 2.0):
			continue
		var kid := p.who.begins_with("child")
		var d: Vector3 = p.position + Vector3(0, 0.9 if kid else 1.35, 0) - game.cam.global_position
		var long := d.length()
		if long > far:
			continue
		var f := d.normalized().dot(fwd)
		if f < (0.90 if long < 2.4 else 0.975):
			continue
		var side := absf(flat.cross(Vector2(d.x, d.z)))
		var high: float = game.cam.global_position.y + fwd.y * long - p.position.y  # where you look at them
		var on := side < (0.17 if kid else 0.23) and high > 0.0 and high < (1.35 if kid else 1.85)
		var off := long if on else 1.0 - f
		if on and hit and p.tag is Border.Group and p.tag.seated and best.tag == p.tag:  # side by side in a car: whoever you look at, not the nearer one
			if side < aside:
				best = p
				aside = side
				top = minf(top, off)
			continue
		if on and not hit or on == hit and off < top:
			aside = side
			best = p
			top = off
			hit = on
	return best


func person(g: Border.Group, i: int) -> Person:
	return people.get("g%d_%d" % [g.id, i])


func body_of(tag: RefCounted) -> Person:
	for k in people:
		if people[k].tag == tag and people[k].part == 0:
			return people[k]
	return null
