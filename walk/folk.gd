class_name Folk
extends Node3D
## Puts bodies on the people of one area. The border decides where everyone is; this only shows it.

var game: Node3D
var people := {}  # key -> Person
var spare := {}  # look -> bodies nobody is using
const BODIES := {"mother": ["mother", "mother2", "mother3"], "child": ["child", "child2", "child3"], "youth": ["youth", "youth2", "youth3"],
	"elder": ["elder", "elder2", "elder3"], "worker": ["worker", "worker2", "worker3"]}  # the same part, different people
const BESIDE := [Vector2.ZERO, Vector2(0.75, -0.15)]  # second person of a group: right of, ahead of the first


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
	return set_[(g.skin + (g.skin / 3 if i else 0)) % set_.size()]


func _give(key: String) -> void:
	var p: Person = people[key]
	p.mouth.stop()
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
		if act:
			game.scenes.bend(p, act, p.fresh)
			stand = game.scenes.clip(act)
		p.look_spot = Vector3.INF
		if g.target and "g%d_0" % g.target.id in people:
			p.look_spot = people["g%d_0" % g.target.id].eyes()
		_show(p, game.shore.at(g.pos), g.heading, g.speed, stand, dt, you)
		game.shore.pose_agent(p, g, dt)
	for g in a.groups:
		if g.car and g.seated:
			_in_car(g, dt, you, seen)
			continue
		var fwd := g.heading.normalized() if g.heading.length() > 0.01 else Vector2(-1, 0)
		for i in g.looks.size():
			var key := "g%d_%d" % [g.id, i]
			seen[key] = true
			var p: Person = people[key] if key in people else _take(key, body(g, i))
			p.tag = g
			var off: Vector2 = BESIDE[i]
			if g.kind == "press" and i == 1:
				off = Vector2(1.0, 0.4)
			var at := g.pos + Vector2(fwd.y, -fwd.x) * off.x + fwd * off.y
			var stand := ""
			var face := fwd
			var speed := g.speed
			if g.state == "trouble":
				var q: Array = game.scenes.pose(g, i, at, fwd)
				at = q[0]
				face = q[1]
				speed = q[2]
				stand = q[3]
				if i == 0:
					game.scenes.bend(p, game.scenes.act_of(game.sim.trouble.of(g), g), p.fresh)
			if g.state == "custody" and i == 0 and g.pos.x > Jail.FRONT + 0.3:
				game.scenes.bend(p, "cuffed", p.fresh)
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
		var new_ := not key in people
		var p: Person = _take(key, body(g, i)) if new_ else people[key]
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
	if you != Vector3.INF and (p.mouth.playing or p.position.distance_to(you) < 3.4):
		p.look_spot = you
	p.track(dt, at, atan2(-dir.x, dir.y), v, stand)


## The person closest to the middle of the picture.
func aimed(far: float) -> Person:
	var best: Person
	var top := 0.975
	for k in people:
		var p: Person = people[k]
		var d: Vector3 = p.position + Vector3(0, 0.9 if p.who.begins_with("child") else 1.35, 0) - game.cam.position
		if d.length() < far and p.tag:  # not an agent who drives a car away
			var f: float = d.normalized().dot(-game.cam.basis.z)
			if f > (0.90 if d.length() < 2.4 else top) and (not best or f > top):
				best = p
				top = f
	return best


func body_of(tag: RefCounted) -> Person:
	for k in people:
		if people[k].tag == tag and not k.ends_with("_1"):
			return people[k]
	return null
