class_name Patrol
extends RefCounted
## Driving, for you and for the agents: how a vehicle moves, what stops it, and who is at the wheel. No drawing here; see drive.gd.
## Nothing here knows which kind of vehicle it is: a Ride holds any Cars.Car, so taking somebody's car over needs no other rules.
## It has no way to run anyone over: it brakes hard for whoever is ahead, and never moves onto a place where someone stands.

const AT := {"tx": Vector2(-8.0, 13.0)}  # where the patrol car stands, facing along the fence, away from the car lanes
const KIND := "suv"
const LIVERY := 32  # in place of the number of a plate: white with a green band, see car.gdshader
const TOP := 16.7  # 60 km/h
const BACK := 5.0
const PULL := 3.6
const BRAKE := 9.0
const ROLL := 1.3  # how fast it slows down by itself
const EDGE := [Vector2(-75, -66), Vector2(85, 142)]  # as far as the ground is worth driving on
const LOCK := 0.58  # how far the front wheels turn
const FAR := 14.0  # meters an agent has to gain before they take the car
const AGENT_TOP := 12.0
const ROAD := -9.3  # between the concrete blocks on the patrol road


class Ride:
	var car: Cars.Car
	var by: RefCounted  # the agent at the wheel, or null
	var you := false  # or you
	var goal := 0.0  # how far along the fence an agent drives
	var held := 0.0  # seconds it has not got any further
	var home := Vector2.ZERO

	func idle() -> bool:
		return by == null and not you


var rides := {}  # area -> Ride


func _init() -> void:
	for k: String in AT:
		var r := Ride.new()
		r.car = Cars.Car.new()
		r.car.id = -100
		r.car.kind = KIND
		r.car.phase = "bay"
		r.car.dir = Vector2(0, 1)
		r.home = AT[k]
		r.car.axle = AT[k] + r.car.dir * r.car.size().axles[1]
		rides[k] = r


func of(k: String) -> Ride:
	return rides.get(k)


# ---------------------------------------------------------------- the vehicle itself
## Moves it on. want is (right, forward) from -1 to 1. blocks are round things in the way, as (u, v, radius).
func move(b: Border, a: Border.Area, r: Ride, want: Vector2, brake: bool, dt: float, blocks: Array = [], top := TOP) -> void:
	var c := r.car
	var s := c.size()
	var v := c.speed  # minus is backward
	var people := _people(b, a, r)
	var free := ahead(c, people, 1.0 if v > 0.05 or absf(v) <= 0.05 and want.y >= 0.0 else -1.0)
	var to := 0.0
	var rate := ROLL
	if want.y > 0.05:
		to = top * want.y
		rate = PULL if v >= 0.0 else BRAKE
	elif want.y < -0.05:
		to = BACK * want.y
		rate = PULL if v <= 0.0 else BRAKE
	if brake:
		to = 0.0
		rate = BRAKE
	# nobody gets hit: never faster than it can still stop
	var most := sqrt(2.0 * BRAKE * 0.8 * maxf(0.0, free - 0.9))
	if absf(to) > most:
		to = most * signf(to)
	if absf(v) > most:
		rate = 40.0 if free < 0.9 else BRAKE * 1.3
	c.brake = brake or rate > ROLL and absf(to) < absf(v) - 0.05
	v = move_toward(v, to, rate * dt)
	# the faster, the less the wheels turn
	var lock := LOCK / (1.0 + absf(v) * absf(v) * 0.012)
	c.turn = move_toward(c.turn, -want.x * lock, dt * (1.6 if want.x else 2.4))  # plus is left
	c.speed = v
	c.last = []
	if absf(v) < 0.02 and to == 0.0:
		c.speed = 0.0
		return
	var base: float = s.axles[0] - s.axles[1]
	var turned: float = v * tan(c.turn) / base * dt
	var was := [c.axle, c.dir]
	var bad := blocked(a, r, people, blocks)
	c.dir = c.dir.rotated(turned).normalized()
	c.axle += c.dir * v * dt
	c.rolled += v * dt
	if not bad and blocked(a, r, people, blocks):
		c.axle = was[0]
		c.dir = was[1]
		c.speed = 0.0
	_step_aside(b, a, r, dt)


func _people(b: Border, a: Border.Area, r: Ride) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for g in a.agents:
		if g != r.by and g != b.driven:
			out.append(g.pos)
	for g in a.groups:
		if not g.seated:
			out.append(g.pos)
			if g.looks.size() > 1:  # the second one walks beside the first
				var h := g.heading.normalized()
				out.append(g.pos + Vector2(h.y, -h.x) * 0.75 - h * 0.15)
				out.append(g.pos + Vector2(-h.y, h.x) * 0.75 - h * 0.15)
	var s: Trouble.Scene = b.trouble.scenes.get(a.key)
	if s and s.kid != Vector2.INF:
		out.append(s.kid)
	if b.player_area == a.key and not r.you:
		out.append(b.player)
	elif b.player_area != a.key and a.key in b.cars.chiefs:
		out.append(b.cars.chiefs[a.key])
	return out


## Meters until somebody is in the way, forward (1) or backward (-1). It looks where the wheels are taking it.
static func ahead(c: Cars.Car, people: Array[Vector2], way: float) -> float:
	var s := c.size()
	var out := INF
	var far := 3.0 + c.speed * c.speed / (2.0 * BRAKE * 0.7)
	var base: float = s.axles[0] - s.axles[1]
	var bend := tan(c.turn) / base
	for p in people:
		var d := p - c.axle
		var x := d.dot(c.dir) * way
		var end: float = (s.len / 2 - s.axles[1]) if way > 0 else (s.len / 2 + s.axles[1])
		if x < end - 0.3 or x > end + far:
			continue
		var side := d.dot(c.right()) + 0.5 * bend * x * x  # to the left of the way it takes
		if absf(side) < s.wide / 2 + 0.55:
			out = minf(out, x - end)
	return maxf(out, 0.0)


## Would it stand in something: the fence, another car, a booth, somebody, or one of the round things?
static func blocked(a: Border.Area, r: Ride, people: Array[Vector2], blocks: Array) -> bool:
	var c := r.car
	var s := c.size()
	var m := c.mid()
	var right := c.right()
	var hl: float = s.len / 2
	var hw: float = s.wide / 2
	for x: float in [-hl, -hl / 2, 0.0, hl / 2, hl]:
		for y: float in [-hw, hw]:
			var p := m + c.dir * x + right * y
			if p.x < EDGE[0].x or p.y < EDGE[0].y or p.x > EDGE[1].x or p.y > EDGE[1].y:
				return true
			if absf(p.x) < 0.45 and not _gate(a.key, p.y):
				return true
	for o in a.cars:
		if Cars.touch(m, c.dir, s, o.mid(), o.dir, o.size(), 0.06):
			return true
	if Cars.has(a.key):
		for v: float in Cars.AT[a.key].lanes:
			if Cars.touch(m, c.dir, s, Vector2(-1.5, v - 2.76), Vector2(-1, 0), {"len": 9.6, "wide": 1.25}):  # the island of the booth
				return true
	for p in people:
		if _over(p - m, c.dir, right, hl + 0.12, hw + 0.12) < 0.0:
			return true
	for q: Vector3 in blocks:
		if _over(Vector2(q.x, q.y) - m, c.dir, right, hl, hw) < q.z:
			return true
	return false


static func _over(d: Vector2, dir: Vector2, right: Vector2, hl: float, hw: float) -> float:
	var q := Vector2(absf(d.dot(dir)) - hl, absf(d.dot(right)) - hw)
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0)


## Is the fence open here for a car?
static func _gate(k: String, v: float) -> bool:
	return Cars.has(k) and Cars.AT[k].gate.any(func(g: Vector2) -> bool: return v > g.x + 0.1 and v < g.y - 0.1)


## Whoever stands or walks in its way moves over.
func _step_aside(b: Border, a: Border.Area, r: Ride, dt: float) -> void:
	var c := r.car
	if c.speed < 0.8:
		return
	for g: RefCounted in a.agents + a.groups:
		if g == r.by or g == b.driven:
			continue
		if g is Border.Group and (g.seated or g.state in ["down", "custody", "care", "trouble", "check"]) or g is Border.Agent and g.floored > 0:
			continue
		var d: Vector2 = g.pos - c.mid()
		var x := d.dot(c.dir)
		var y := d.dot(c.right())
		if x > 1.0 and x < 6.0 + c.speed * 1.4 and absf(y) < c.size().wide / 2 + 0.9:
			var go := c.right() * (signf(y) if y else 1.0) * 1.9 * dt
			g.pos = Cars.walk(a, g.pos, go, g.pos + go)


# ---------------------------------------------------------------- you
## Beside the driver's door, close enough to get in?
func can_enter(k: String, p: Vector2) -> bool:
	var r := of(k)
	return r != null and r.idle() and r.car.speed == 0.0 and r.car.door().distance_to(p) < 1.7


func enter(k: String) -> void:
	var r := of(k)
	r.you = true
	r.car.open = 0.6


## Out again, on the side where there is room. Returns where you stand.
func leave(k: String, a: Border.Area) -> Vector2:
	var r := of(k)
	r.you = false
	r.car.speed = 0.0
	r.car.turn = 0.0
	r.car.brake = false
	r.car.open = 1.2
	var out := r.car.place(-r.car.size().wide / 2 - 0.62, r.car.size().seats[0][1] + 0.85)  # behind the open door, not in its swing
	if signf(out.x) != signf(r.car.mid().x) or a.cars.any(func(o: Cars.Car) -> bool: return Cars.touch(out, Vector2(1, 0), {"len": 0.6, "wide": 0.6}, o.mid(), o.dir, o.size())):
		out = r.car.place(r.car.size().wide / 2 + 0.62, r.car.size().seats[0][1])
	return out


# ---------------------------------------------------------------- agents
## Where this agent should go now, on the way to a place. INF while they are driving.
func agent(b: Border, a: Border.Area, g: Border.Agent, to: Vector2, dt: float) -> Vector2:
	var r := of(a.key)
	if not r:
		return to
	var c := r.car
	if r.by == g:
		_drive(b, a, r, g, dt)
		return Vector2.INF
	if g.task != "chase" and g.task != "patrol":
		return to
	# only while it stands beside the road the way they left it: they go straight along the fence and back
	if not r.idle() or c.speed != 0.0 or c.dir.y < 0.98 or absf(c.mid().x - r.home.x) > 1.8:
		return to
	var door := c.door()
	var far := g.pos.distance_to(door)
	var go := g.task == "chase" and to.x < 0.0 and to.y - c.mid().y > FAR and g.pos.y < c.mid().y + 5.0 and far < 45.0
	var bring := g.task == "patrol" and c.mid().y - r.home.y > 6.0 and far < 16.0
	if not go and not bring:
		return to
	if far > 0.6:
		return door
	r.by = g
	r.goal = to.y - 3.0 if go else r.home.y
	r.held = 0.0
	c.open = 0.7
	return Vector2.INF


func _drive(b: Border, a: Border.Area, r: Ride, g: Border.Agent, dt: float) -> void:
	var c := r.car
	if g.task == "chase" and g.target and g.target.state == "runner" and r.goal > r.home.y + 1.0:
		r.goal = maxf(r.goal, minf(g.target.pos.y - 3.0, 62.0))
	var left := r.goal - c.mid().y
	var was := c.last
	var from := [c.axle, c.dir, c.rolled, c.turn]
	if c.open <= 0.0:
		var pace := minf(1.0, sqrt(2.0 * 3.0 * absf(left)) / AGENT_TOP) if left > 0 else -minf(1.0, sqrt(2.0 * 2.0 * absf(left)) / BACK)
		var over := c.mid().x - lerpf(r.home.x, ROAD, smoothstep(2.0, 9.0, c.mid().y - r.home.y))  # to the middle of the way
		var steer := -over * 0.25 - c.dir.x * 1.6 if left > 0 else c.dir.x * 1.6 - over * 0.2
		move(b, a, r, Vector2(clampf(steer, -1, 1), pace), absf(left) < 0.4, dt, [], AGENT_TOP)
	c.last = from
	r.held = r.held + dt if absf(c.speed) < 0.1 else 0.0
	g.pos = c.seat()
	g.heading = c.dir
	g.speed = 0.0
	g.busy = "drive"
	if c.speed == 0.0 and c.open <= 0.0 and (absf(left) < 0.6 or r.held > 5.0) or not g in a.agents:
		r.by = null
		c.brake = false
		c.turn = 0.0
		c.open = 1.2
		c.last = []
		g.busy = ""
		g.pos = c.door()
	elif was.is_empty() and c.speed == 0.0:
		c.last = []


## Time going on, in the steps of the border.
func step(b: Border, a: Border.Area, dt: float) -> void:
	var r := of(a.key)
	if r:
		if r.by and (r.by == b.driven or not r.by in a.agents):  # they left, or they are you now
			r.by = null
			r.car.speed = 0.0
		r.car.open = maxf(0.0, r.car.open - dt)
		if r.idle():
			r.car.last = []


## For the cars in the lanes: places around it that they keep clear of.
func outline(k: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var r := of(k)
	if r:
		for y: float in [-0.5, 0.0, 0.5]:
			for x: float in [-0.5, 0.5]:
				out.append(r.car.place(x * r.car.size().wide, y * r.car.size().len))
	return out


## Is it about to go through here?
func near(k: String, p: Vector2, far: float) -> bool:
	var r := of(k)
	return r != null and r.car.speed != 0.0 and r.car.mid().distance_to(p) < far
