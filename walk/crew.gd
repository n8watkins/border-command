class_name Crew
extends Node3D
## The two agents with you: Ortiz and Bell. They follow, wait, search, guard a spot or go back to the truck.

const ORDERS := ["follow", "search", "guard", "hold", "truck"]  # clockwise from the top of the wheel
const NAMES := {"follow": "Follow me", "search": "Search there", "guard": "Guard that spot", "hold": "Wait here", "truck": "Back to the truck"}
const SLOT := {"ortiz": Vector2(-1.7, 1.5), "bell": Vector2(1.5, 2.6)}  # sideways, ahead, along the way you walk

var game: Node3D
var world: World
var agents: Array[Person] = []
var job := {}  # name -> order
var spot := {}  # name -> where the order is
var told := {}  # name -> already reported on this search
var wait := {}  # name -> seconds until the next small thing they do
var chat := {"ortiz": 0, "bell": 0}
var ok_n := 0
var later: Array[Dictionary] = []  # lines and moves waiting their turn
var way := 0.0  # the direction you have been walking


func build(g: Node3D) -> void:
	game = g
	world = g.world
	for w in ["ortiz", "bell"]:
		var p := Person.new()
		p.name = w
		add_child(p)
		p.setup(world, w, w == "bell")
		agents.append(p)


func reset() -> void:
	later.clear()
	way = game.yaw
	for p in agents:
		job[p.who] = "follow"
		told[p.who] = true
		wait[p.who] = randf_range(5, 9)
		var s := _slot(p)
		p.position = Vector3(s.x, world.ground(s.x, s.z), s.z)
		p.heading = way
		p.vel = Vector3.ZERO
		p.goal = Vector3.INF
		p.mouth.stop()


func find(w: String) -> Person:
	return agents[0] if w == "ortiz" else agents[1]


func _clear(at: Vector3) -> Vector3:
	var l := world.line(-at.z)
	at.x = clampf(at.x, l.x - 28.0, l.y - 0.9)
	at.z = clampf(at.z, -204.0, 8.0)
	return at


func _slot(p: Person) -> Vector3:
	var s: Vector2 = SLOT[p.who]
	var fwd := Vector3(-sin(way), 0, -cos(way))
	var right := Vector3(cos(way), 0, -sin(way))
	return _clear(game.pos + right * s.x + fwd * s.y)


## The agent you are looking at, if one is close to the middle of the picture.
func aimed(far := 14.0) -> Person:
	var best: Person
	var top := 0.975
	for p in agents:
		var d: Vector3 = p.position + Vector3(0, 1.3, 0) - game.cam.position
		if d.length() < far:
			var f: float = d.normalized().dot(-game.cam.basis.z)
			if f > (0.90 if d.length() < 2.2 else top):
				best = p
				top = f
	return best


func order(what: String, only: Person, at: Vector3) -> void:
	var n := 0
	var said: float = game.shout("order_" + what)
	later = later.filter(func(q: Dictionary) -> bool: return only and q.who != only.who)
	for p in agents:
		if only and p != only:
			continue
		p.mouth.stop()
		job[p.who] = what
		told[p.who] = what != "search"
		var off := Vector3.ZERO
		if not only:
			off = Vector3(-0.9 if p.who == "ortiz" else 0.9, 0, 0.7 if p.who == "ortiz" else -0.5)
		match what:
			"hold":
				spot[p.who] = p.position
			"truck":
				var s: Array = world.data.suv
				spot[p.who] = Vector3(s[0] + 1.9, 0, s[2] + (0.9 if p.who == "ortiz" else -1.0))
			_:
				spot[p.who] = _clear(at + off)
		p.look = null
		p.look_spot = game.cam.position
		if n == 0 or not only:
			ok_n += 1
			later.append({"who": p.who, "in": said + 0.25 + n * 0.9, "key": "%s_ok_%d" % [p.who, ok_n / 2 % 3 + 1], "go": true})
		n += 1


## Press E next to an agent.
func talk(p: Person) -> void:
	chat[p.who] = chat[p.who] % 3 + 1
	p.face = game.pos
	var sec: float = game.speak_as(p, "%s_chat_%d" % [p.who, chat[p.who]], "talk_f" if p.woman else "talk")
	wait[p.who] = sec + 3.0


func tick(dt: float) -> void:
	if game.vel.length() > 0.5:
		way = lerp_angle(way, atan2(-game.vel.x, -game.vel.y), 1.0 - exp(-dt * 1.6))
	for q in later:
		q["in"] -= dt
	while not later.is_empty() and later[0]["in"] <= 0:
		var q: Dictionary = later.pop_front()
		var p := find(q.who)
		game.speak_as(p, q.key)
		if q.get("go"):
			p.look_spot = Vector3.INF
	for p in agents:
		_think(p, dt)
		var others: Array = [Vector3(game.pos.x, game.pos.z, 0.38)]
		for o in agents:
			if o != p:
				others.append(Vector3(o.position.x, o.position.z, 0.30))
		p.step(dt, others)


func _waiting_to_answer(p: Person) -> bool:
	return later.any(func(q: Dictionary) -> bool: return q.who == p.who and q.get("go"))


func _think(p: Person, dt: float) -> void:
	wait[p.who] -= dt
	if _waiting_to_answer(p):
		return
	var to_you: float = Vector2(p.position.x - game.pos.x, p.position.z - game.pos.z).length()
	if job[p.who] == "follow":
		var s := _slot(p)
		var off := Vector2(s.x - p.position.x, s.z - p.position.z).length()
		var moving: bool = game.vel.length() > 0.4
		# start late and stop early, so they do not shuffle about at every step you take
		if p.arrived():
			if off > (1.3 if moving else 2.6):
				p.go(s, off > 5.0)
		else:
			p.go(s, off > (3.4 if p.hurry else 5.5) or game.vel.length() > 2.2)
			if not moving and off < 0.9:
				p.goal = Vector3.INF
		p.face = Vector3.INF
	else:
		var s: Vector3 = spot[p.who]
		var off := Vector2(s.x - p.position.x, s.z - p.position.z).length()
		if off > 0.5 and p.arrived() and p.acting <= 0:
			p.go(s, off > 12.0)
		if off <= 0.5 or p.arrived():
			if not told[p.who] and off < 1.2:
				told[p.who] = true
				p.act("crouch", 5.0)
				later.append({"who": p.who, "in": 2.4, "key": p.who + "_" + _what_is_at(p.position)})
				wait[p.who] = 7.0
			elif job[p.who] == "guard":
				# stand with their back to you and watch the ground beyond
				p.face = p.position * 2.0 - game.pos if to_you > 1.0 else p.face
			elif job[p.who] == "truck":
				p.face = p.position + Vector3(3, 0, 0)
	# heads: at you when you are close or talking, otherwise around
	if p.mouth.playing or to_you < 2.4 or game.mouth_busy():
		p.look_spot = game.cam.position
	elif wait[p.who] < 0:
		wait[p.who] = randf_range(4, 10)
		var a := p.heading + randf_range(-1.2, 1.2)
		p.look_spot = p.position + Vector3(-sin(a) * 12, randf_range(0.4, 2.0), -cos(a) * 12)
		if p.arrived() and p.acting <= 0 and job[p.who] != "follow" and randf() < 0.4:
			p.act("look", 4.4)


func _what_is_at(at: Vector3) -> String:
	var f := world.find_pos
	if Vector2(at.x - f.x, at.z - f.z).length() < 5.0:
		return "pack"
	for s in world.data.steps:
		if Vector2(at.x - s[0], at.z - s[1]).length() < 2.2:
			return "tracks"
	return "none"
