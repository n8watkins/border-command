class_name Cars
extends RefCounted
## People who come by car: the lanes they queue in, the booths, secondary inspection, and the way out. No drawing here; see traffic.gd.
## Only areas in AT have car lanes. A group there still is a Border.Group with papers, thirst and a story; its car says where it sits.
## A car moves along a line that its rear axle follows, so it steers like a real one. It yields to people, always.
## Places are Vector2(u, v) as in border.gd. A car that comes in heads to -u, so the driver sits on its -v side, where the booth is.

const AT := {"tx": {
	"lanes": [-13.0, -18.0, -23.0],  # the middle of each lane; the last one has to be bought
	"out": -34.3,  # the lane back
	"bays": [-14.5, -17.9, -21.3, -24.7],  # secondary inspection, across the road: two cars in each, one behind the other
	"wait": Vector2(-16.4, -27.5),  # where people stand while their car is looked at, and on from there
	"behind": -32.0,  # the way out behind it
	"join": -52.0,  # and where that meets the road
	"gate": [Vector2(-26.5, -9.7), Vector2(-36.5, -32.1)],  # the openings in the fence, from and to
	"far": 178.0,  # where cars first appear, beyond the rise
	"road": -150.0,  # and where they are gone on our side
}}
const BY_CAR := {"family": 0.85, "asylum": 0.5, "worker": 0.9, "visitor": 0.9}  # 8 in 10 overall
const KINDS := {"family": ["sedan", "suv", "van", "old"], "asylum": ["old", "sedan", "compact"], "worker": ["pickup", "old", "pickup", "van"], "visitor": ["compact", "sedan", "suv"]}
const COLORS := [0, 0, 0, 0, 1, 1, 1, 2, 2, 3, 3, 4, 5, 5, 6, 7]  # of the paints in traffic.gd, as often as people buy them: white and silver most
const READY := 0.8  # a check takes this much of the usual time: the papers are out by the time the car gets to the booth, which makes up for moving up
const WINDOW := -2.15  # the driver's window stops here, so that no nose reaches the barrier
const BOOTH := Rect2(-4.3, -3.35, 2.9, 1.2)  # of each lane, from its middle
const ROAD := -11.0  # our side of the patrol road for whoever drives away
const BAY := [-26.4, -20.0]  # how far the nose of a car goes into a bay: the first one, and the one behind it
const TURN := 4.8  # tightest turn of the rear axle
const GAP := 2.1  # between bumpers in the queue
const ROOM := 0.25  # what a car on its way keeps clear of others
const SLOW := 3.4  # around corners
const FAST := 11.0
const OUT := 1.1  # seconds from opening the door until they stand beside it
const BOXED := 3.0  # seconds without getting anywhere, before somebody on foot looks for another way between the cars
const COOL := 0.3  # how much faster than nothing people get thirsty in a car, against standing in the sun
const DRY := 0.25  # from here on an agent brings water to a car; the same as for a bottle from your belt, see chat.gd
const HURRY := 1.8  # how fast a chief gets out of the lane
const STAY := 70.0  # in secondary, as long as in the tent

static var SIZE: Dictionary = {}  # of each kind, from data/cars.json


class Car:
	var id := 0
	var kind := "":
		set(k):
			kind = k
			_size = Cars.SIZE.get(k, {})
	var _size := {}
	var color := 0
	var lane := 0
	var group: Border.Group
	var phase := "lane"  # lane, drive, bay
	var axle := Vector2.ZERO  # the middle of the rear axle
	var dir := Vector2(-1, 0)
	var speed := 0.0
	var turn := 0.0  # of the front wheels, in radians, plus is left
	var rolled := 0.0  # meters driven, for the wheels
	var brake := false
	var bay := -1
	var plan := ""  # in, process, back: once it is decided
	var way := PackedVector2Array()  # what the rear axle follows
	var top := PackedFloat32Array()  # how fast at each point of it
	var at := 0.0  # meters along it
	var wait := 0.0
	var stuck := 0.0
	var waited := 0.0  # seconds it has stood in the queue
	var room := INF  # meters free ahead when it last looked
	var look := 0.0  # seconds until it looks again
	var gap := GAP
	var officer := false  # nobody left in it, so an agent drives it away
	var gone := false
	var window := 0.0  # above 0 the driver's window is kept open
	var open := 0.0  # seconds the driver's door stays open; see hold_door
	var last := []  # where it was a step ago, so it is drawn moving evenly
	var leave := 0.0  # seconds until those in it, who were asked to, stand beside it

	func size() -> Dictionary:
		return _size

	func right() -> Vector2:
		return Vector2(dir.y, -dir.x)

	func mid() -> Vector2:
		return axle - dir * size().axles[1]

	## A place in the car: meters right of the middle, and ahead of it.
	func place(x: float, y: float) -> Vector2:
		return mid() + right() * x + dir * y

	func seat(i := 0) -> Vector2:
		var s: Array = size().seats[i]
		return place(s[0], s[1])

	## Beside the driver's door.
	func door() -> Vector2:
		return place(-size().wide / 2 - 0.62, size().seats[0][1] + 0.05)

	## It stands, and will not drive off before whoever it belongs to lets it.
	func still() -> bool:
		return speed == 0.0 and (phase != "drive" or open > 0.0 or group != null and (group.talking or not group.seated))

	func nose() -> Vector2:
		return place(0, size().len / 2)

	func tail() -> Vector2:
		return place(0, -size().len / 2)


var rng := {}  # its own numbers, so that who comes and when stays as it is
var arms := {}  # area -> how far each barrier is up, 0 to 1
var gates := {}  # area -> how far the car gate is open
var _id := 0
var _walkers: Array[Vector2] = []


var chiefs := {}  # area -> where you left its chief standing when you went up
var aside := {}  # area -> where that chief is walking to, out of the way


func _init(seed_ := 0) -> void:
	if SIZE.is_empty():
		SIZE = JSON.parse_string(FileAccess.get_file_as_string("res://data/cars.json"))
	for k: String in AT:
		rng[k] = RandomNumberGenerator.new()
		if seed_:
			rng[k].seed = seed_ * 31 + 5
		arms[k] = [0.0, 0.0, 0.0]
		gates[k] = 1.0


static func has(k: String) -> bool:
	return k in AT


# ---------------------------------------------------------------- the lanes, on foot and by car. Lane 0 is for people on foot where there are cars.
static func stand(k: String, lane: int) -> Vector2:
	return Vector2(WINDOW, AT[k].lanes[lane - 1]) if has(k) and lane else Border.LANES[lane]


## Where the agent of a lane stands.
static func desk(k: String, lane: int) -> Vector2:
	return Vector2(WINDOW - 0.05, AT[k].lanes[lane - 1] - 1.62) if has(k) and lane else Border.DESKS[lane]


## The lanes someone should be working now, most needed first: whoever is being checked, then whoever has waited longest at the front.
func posts(b: Border, a: Border.Area) -> Array:
	var n := b.works.lanes(a.key)
	if not has(a.key):
		return range(n)
	var need := {0: 0.0, 1: 0.0, 2: 0.0}
	if n > 2:
		need[3] = 0.0
	for g in a.groups:
		if g.lane >= 0 and g.state == "check":
			need[g.lane] += 1000.0
		elif not g.car and g.state in ["line", "coming"] and g.pos.x < 9.0:
			need[0] = maxf(need[0], 10.0 + minf(g.waited, 200.0))
	for c in a.cars:
		if c.phase == "lane" and c.group and c.plan == "" and c.nose().x < 7.0 and c.group.state in ["line", "coming"]:
			need[c.lane] = maxf(need[c.lane], 10.0 + minf(c.waited, 200.0))
	for o in a.agents:
		if o.task == "gate" and o.lane >= 0 and need.get(o.lane, 0.0) > 0.0:
			need[o.lane] += 60.0  # it is a walk from one to the other, and both lanes stand still meanwhile
	var out := need.keys()
	out.sort_custom(func(x: int, y: int) -> bool: return need[x] > need[y] if need[x] != need[y] else x < y)
	return out.slice(0, n)


## In how many lanes somebody is at the front, or about to be. Each lane has a line of its own, so each of these needs an agent.
func fronts(a: Border.Area) -> int:
	var on := {}
	for g in a.groups:
		if not g.car and g.state in ["line", "coming", "check"] and g.pos.x < 9.0:
			on[0] = true
	for c in a.cars:
		if c.phase == "lane" and c.group and c.plan == "" and c.nose().x < 7.0 and c.group.state in ["line", "coming", "check"]:
			on[c.lane] = true
	return on.size()


## How many cars stand in the lanes, or are about to.
static func waiting(a: Border.Area) -> int:
	return a.line().filter(func(g: Border.Group) -> bool: return g.car != null).size()


## The line in words: "7 cars and 2 on foot waiting", or only "5 waiting" where nobody comes by car.
static func words(a: Border.Area) -> String:
	if not has(a.key):
		return "%d waiting" % a.waiting()
	var n := waiting(a)
	var walk_ := a.waiting() - n
	if n == 0:
		return "%d on foot waiting" % walk_ if walk_ else "Nobody waiting"
	return "%d car%s%s waiting" % [n, "" if n == 1 else "s", " and %d on foot" % walk_ if walk_ else ""]


# ---------------------------------------------------------------- coming and going
## The way around the gate on foot, for somebody who would cross at v. On the side of the car lanes it is farther out.
static func around(v: float) -> Array[Vector2]:
	if v < 0:
		v = -37.0 + (v + 12.0) * 0.9
	var side := signf(v)
	return [Vector2(52, v + 9.0 * side), Vector2(20, v), Vector2(0, v), Vector2(-24, v + 6 * side)] as Array[Vector2]


## Who in a wave comes by car: about eight in ten of those who go to the gate. Its own dice, so the waves stay what they are.
static func plan(w: Waves.Wave) -> void:
	if not has(w.area):
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(w.who.map(func(q: Dictionary) -> int: return roundi(q.v * 1000.0)))
	for q in w.who:
		if not q.around and r.randf() < BY_CAR[q.kind]:
			q.by = "car"


## Asphalt or concrete here, off the main road? The same places as in shaders/ground.gdshader. For what a step sounds like.
static func paved(k: String, u: float, v: float) -> bool:
	return has(k) and (u > -36.6 and v > -27.2 and v < -9.3 or u > -34.2 and v > -36.7 and v < -31.7 or u > -34.6 and u < -29.4 and v > -55.0 and v < -9.4
		or u > -34.6 and u < -8.4 and v > -54.4 and v < -49.6 or u > -29.2 and u < -12.6 and v > -31.6 and v < -27.2)


## Someone new: on foot, or in a car of their own.
func arrive(b: Border, a: Border.Area, g: Border.Group) -> void:
	if not has(a.key):
		return
	var r: RandomNumberGenerator = rng[a.key]
	var by_car: bool = r.randf() < BY_CAR[g.kind]
	if g.wave:  # known since the evening before
		by_car = g.by == "car"
	var kind: String = KINDS[g.kind][r.randi() % KINDS[g.kind].size()]
	var color: int = COLORS[r.randi() % COLORS.size()]
	if g.state == "runner":  # nobody walks up the road first: they come through the open desert
		var way := around(g.path[2].y)
		g.pos = way.pop_front()
		b._send(g, way)
		g.by = "foot"
		return
	g.by = "car" if by_car else "foot"
	if not by_car:
		return
	var c := Car.new()
	_id += 1
	c.id = _id
	c.kind = kind
	c.color = color
	c.gap = r.randf_range(1.8, 2.7)
	c.group = g
	g.car = c
	g.seated = true
	g.path.clear()
	c.lane = 1
	for i in range(2, b.works.lanes(a.key) + 1):
		if _full(a, i) < _full(a, c.lane):
			c.lane = i
	var last: float = AT[a.key].far
	for o in a.cars:
		if o.lane == c.lane and o.phase == "lane":
			last = maxf(last, o.tail().x + 8.0 + c.size().len)
	c.axle = Vector2(last, AT[a.key].lanes[c.lane - 1])
	c.speed = FAST
	a.cars.append(c)
	_sit(c)


func _full(a: Border.Area, lane: int) -> float:
	var n := 0.0
	for c in a.cars:
		if c.lane == lane and c.phase == "lane":
			n += c.size().len + c.gap
	return n


## The day has already started when you arrive: whoever is there stands in the queue.
func settle_in(a: Border.Area) -> void:
	for i in range(1, 4):
		var c0: Car
		for c in _lane(a, i):
			c.axle.x = _stop(c) if not c0 else c0.tail().x + c.gap + (c.axle.x - c.nose().x)
			c.speed = 0.0
			c0 = c
			_sit(c)


## A queue of this many cars, for pictures and for measuring.
func fill(b: Border, a: Border.Area, n: int) -> void:
	for g in a.groups.duplicate():
		if g.car:
			a.groups.erase(g)
	a.cars.clear()
	for i in 400:
		if a.cars.size() >= n:
			break
		b._arrive(a)
		var g: Border.Group = a.groups[-1]
		if g.car:
			g.state = "line"
			g.thirst = 0.0
			g.car.color = [0, 4, 1, 5, 6, 0, 4, 5, 3, 2, 0, 7][a.cars.size() % 12]  # every paint, to judge them by
		else:
			a.groups.erase(g)
	settle_in(a)


## It is decided. Whoever is in the queue still has to wait until the cars ahead are gone.
func settle(b: Border, g: Border.Group, v: String) -> void:
	var c := g.car
	c.plan = v
	g.t = 0
	g.path.clear()
	if not g.seated:
		b._send(g, [c.door()])


# For whoever talks to people or takes them away. A car does not move while its door is open, while its people are out of it, or
# while g.talking is set. Everyone in it is a Person of their own with tag = group.
#   Cars.still(g)       does their car stand still? Only then ask them out
#   Cars.beside(g)      where to stand: at the driver's window, or in front of someone on foot
#   hold_door(g, s)     open the driver's door, and keep it open for s seconds; 0 shuts it
#   ask_out(g)          the door opens, and a moment later they stand beside it. They get back in once nobody talks to them
#   step_out(g)         they stand beside the open door
#   get_in(b, g)        call it until it says true: they walk back to the door and sit down
#   abandon(g)          they are not coming back; an agent drives the car away
static func still(g: Border.Group) -> bool:
	return g.car == null or g.car.still()


func hold_door(g: Border.Group, sec := 1.5) -> void:
	if g.car and (sec == 0.0 or g.car.speed == 0.0):
		g.car.open = sec


## Everybody out, please. Only while the car stands still.
func ask_out(g: Border.Group) -> void:
	if g.car and g.seated and g.car.speed == 0.0 and g.car.leave <= 0.0:
		hold_door(g, OUT + 1.6)
		g.car.leave = OUT


## They get out, to do something or to be taken away.
func step_out(g: Border.Group) -> void:
	if g.car and g.seated:
		hold_door(g, 1.6)
		g.car.leave = 0.0
		g.seated = false
		g.seat = {}
		g.pos = g.car.door()
		g.heading = g.car.right()  # so whoever is with them stands behind them along the car, clear of the open door
		g.form = g.heading if g.talking else Vector2.ZERO
		if g.looks.size() > 2 or g.talking:  # and the father, or you, have the place at the door
			g.pos -= g.car.dir * 0.8
		g.speed = 0.0


## Back at their car.
func step_in(g: Border.Group) -> void:
	hold_door(g, 0.7)
	g.seated = true
	g.path.clear()
	_sit(g.car)


func get_in(b: Border, g: Border.Group) -> bool:
	if g.seated or not g.car:
		return true
	if g.pos.distance_to(g.car.door()) < 0.4:
		step_in(g)
		return true
	if g.path.is_empty():
		b._send(g, [g.car.door()])
	return false


## They will not be back for their car, so an agent drives it away.
func abandon(g: Border.Group) -> void:
	if not g.car:
		return
	step_out(g)
	var c := g.car
	g.car = null
	g.lane = -1
	c.group = null
	c.officer = true
	c.wait = 7.0
	c.plan = "in"


## Where to stand to give them water, or to talk to them.
static func beside(g: Border.Group) -> Vector2:
	return g.car.door() if g.car and g.seated else g.pos + Vector2(-0.3, 1.1)


## How fast someone gets thirsty in their car, against standing in the sun: shade and moving air help, until the wait gets long.
func sun(g: Border.Group) -> float:
	return COOL * (1.0 + 1.6 * smoothstep(60.0, 240.0, g.car.waited))


func _sit(c: Car) -> void:
	var g := c.group
	if g and g.seated:
		g.pos = c.seat()
		g.heading = c.dir
		g.speed = c.speed
		if g.seat.is_empty():
			g.seat = {"inside": true, "at": Vector2.INF, "each": func(i: int) -> Vector2: return c.seat(Traffic.place(g, i)), "leave": ask_out.bind(g)}
		g.seat.moving = c.speed != 0.0 or not c.still()
		if g.seat.at != g.pos:
			g.seat.at = g.pos
			g.seat.door = c.door()


# ---------------------------------------------------------------- time going on
func step(b: Border, a: Border.Area, dt: float) -> void:
	if not has(a.key):
		return
	_step_aside(b, a, dt)
	_walkers = _people(b, a)
	for c in a.cars:
		c.last = [c.axle, c.dir, c.rolled, c.turn]
		c.open = maxf(0.0, c.open - dt)
		if c.leave > 0.0:
			c.leave -= dt
			if c.leave <= 0.0 and c.group:
				step_out(c.group)
	for i in range(1, 4):
		var ahead: Car
		for c in _lane(a, i):
			_queue(b, a, c, ahead, dt)
			ahead = c
	for c in a.cars.duplicate():
		match c.phase:
			"drive":
				_drive(b, a, c, dt)
			"bay":
				_parked(b, a, c, dt)
		_sit(c)
	_unbox(a, dt)
	var up := [false, false, false]
	var open := a.open
	for c in a.cars:
		if c.axle.x > 14.0 or c.axle.x < -18.0:
			continue
		var nose := c.nose().x
		var tail := c.tail().x
		open = open or nose < 6.0 and tail > -1.0 and c.mid().y > -28.0
		if c.lane and c.phase == "drive" and c.bay != -2 and tail > -7.6 and nose < 1.0 and absf(c.mid().y - AT[a.key].lanes[c.lane - 1]) < 2.0:
			up[c.lane - 1] = true
	for i in 3:
		var way: bool = up[i] or b.patrol.near(a.key, Vector2(-5.4, AT[a.key].lanes[i]), 6.5)
		arms[a.key][i] = move_toward(arms[a.key][i], 1.0 if way else 0.0, dt * 1.5)
	open = open or b.patrol.near(a.key, Vector2(0, -18), 16.0)
	gates[a.key] = move_toward(gates[a.key], 1.0 if open else 0.0, dt * 0.4)


## Do cars come through here?
static func driveway(k: String, p: Vector2) -> bool:
	return paved(k, p.x, p.y) or has(k) and p.y < -9.0 and absf(p.x - ROAD) < 2.6


## You went up and left your chief standing in a lane: they walk off it, and the cars wait until they have.
func _step_aside(b: Border, a: Border.Area, dt: float) -> void:
	if b.player_area == a.key or not a.key in chiefs:
		return
	var p: Vector2 = chiefs[a.key]
	if not driveway(a.key, p):
		aside.erase(a.key)
		return
	if not a.key in aside:
		aside[a.key] = _curb(a, p)
	var to: Vector2 = aside[a.key]
	chiefs[a.key] = walk(a, p, (to - p).limit_length(HURRY * dt), to)


## The nearest place beside the lanes, on the same side of the fence.
func _curb(a: Border.Area, p: Vector2) -> Vector2:
	for i in range(1, 60):
		for n in 24:
			var q := p + Vector2.from_angle(TAU * n / 24.0) * i * 0.5
			if absf(q.x) > 2.5 and signf(q.x) == signf(p.x) and not driveway(a.key, q) and not solids(a).any(func(o: Array) -> bool: return _inside(o, q)):
				return q + (q - p).normalized() * 0.3
	return p


## The cars of a lane, the first one first.
func _lane(a: Border.Area, lane: int) -> Array:
	var out := a.cars.filter(func(c: Car) -> bool: return c.lane == lane and c.phase == "lane")
	out.sort_custom(func(x: Car, y: Car) -> bool: return x.axle.x < y.axle.x)
	return out


func _people(b: Border, a: Border.Area) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for g in a.agents:
		if g != b.driven:
			out.append(g.pos)
	for g in a.groups:
		if not g.seated:
			out.append(g.pos)
	var s: Trouble.Scene = b.trouble.scenes.get(a.key)
	if s and s.kid != Vector2.INF:
		out.append(s.kid)
	if b.player_area == a.key:
		out.append(b.player)
	elif a.key in chiefs:
		out.append(chiefs[a.key])
	var r := b.patrol.of(a.key)
	if r and (r.car.mid().y < -4.0 or r.car.speed != 0.0):
		out.append_array(b.patrol.outline(a.key))
	return out


## Where the rear axle of a car stands when its driver's window is at the booth.
func _stop(c: Car) -> float:
	return WINDOW + c.size().seats[0][1] - c.size().axles[1]


func _queue(b: Border, a: Border.Area, c: Car, ahead: Car, dt: float) -> void:
	var g := c.group
	var stop := _stop(c)
	var to := stop
	if ahead:
		to = maxf(stop, ahead.tail().x + c.gap + (c.axle.x - c.nose().x))
	else:  # someone who just left may still be in front
		for o in a.cars:
			if o.phase == "drive" and absf(o.mid().y - c.axle.y) < 2.6 and o.mid().x < c.mid().x and o.tail().x > -14.0:
				to = maxf(to, o.tail().x + 1.6 + (c.axle.x - c.nose().x))
	var left := c.axle.x - to
	if g and not g.seated and g.state in ["line", "coming", "check"] and not g.talking and g.stun <= 0.0 and not g.story_away():
		get_in(b, g)  # nobody wants anything from them anymore
	var hold := c.open > 0.0 or g != null and (g.talking or not g.seated)
	var nose := c.nose() if left > 0.02 or c.speed > 0.0 else Vector2.INF
	for p in _walkers if nose != Vector2.INF else [] as Array[Vector2]:
		var d := p - nose
		if absf(d.y) < c.size().wide / 2 + 0.35 and d.x < 0.3 and d.x > -left - 1.0:
			left = minf(left, -d.x - 0.9)
	if hold:
		left = 0.0
	var first := ahead == null and to == stop
	# already decided: on without stopping, once the way is free
	c.wait = maxf(0.0, c.wait - dt)
	if first and c.plan and not hold and c.wait <= 0 and c.axle.x < stop + 1.2 and _leave(b, a, c):
		return
	if c.speed == 0.0 and (left < 0.9 if not first else left < 0.04):
		left = 0.0  # nobody moves up for a hand's breadth
		c.stuck = 0.0
	elif c.speed == 0.0 and c.stuck < 0.5:  # it takes a moment to notice
		c.stuck += dt
		left = 0.0
	if left <= 0.02:
		_speed(c, 0.0, dt, 6.0)
		if c.speed < 0.3:
			c.speed = 0.0
	else:
		c.stuck = 1.0
		_speed(c, minf(FAST, sqrt(2.0 * 1.7 * left) + 0.15), dt, 4.5)
		var go := minf(c.speed * dt, left)
		c.axle.x -= go
		c.rolled += go
	if c.speed == 0.0:
		c.waited += dt
		if g and g.state == "coming" and g.seated:
			g.state = "line"
	# at the booth
	if first and g and g.state == "line" and c.speed == 0.0 and absf(c.axle.x - stop) < 0.3 and a.open and not g.talking and g.seated and b._staff(a, c.lane):
		g.state = "check"
		g.lane = c.lane
		g.t = 0


func _speed(c: Car, to: float, dt: float, hard := 3.0) -> void:
	c.brake = to < c.speed - 0.02 or to < 0.05
	c.speed = move_toward(c.speed, to, dt * (hard if to < c.speed else 1.9))


## From the booth to where it was told to go. false when it has to wait for others first.
func _leave(b: Border, a: Border.Area, c: Car) -> bool:
	if fmod(b.clock, 0.4) >= Border.STEP:
		return false
	var q: Dictionary = AT[a.key]
	var lane: float = q.lanes[c.lane - 1]
	var way: PackedVector2Array
	var bay := -1
	match c.plan:
		"process":
			for i in q.bays.size() * 2:  # empty ones first
				var n: int = q.bays.size()
				var taken := func(k: int) -> bool: return a.cars.any(func(o: Car) -> bool: return o.bay == k)
				if taken.call(i) or i < n and taken.call(i + n):
					continue
				var w := swerve(c.axle, Vector2(BAY[i / n] + c.axle.x - c.nose().x, q.bays[i % n]))
				if _clear(a, c, w):
					bay = i
					way = w
					break
			if bay < 0:
				return false
		"back":
			way = bend([c.axle, Vector2(ROAD, lane), Vector2(ROAD, q.out), Vector2(q.far, q.out)])
		_:
			way = bend([c.axle, Vector2(ROAD, lane), Vector2(ROAD, q.road)])
	if bay < 0 and not _clear(a, c, way):
		return false
	c.bay = bay
	c.phase = "drive"
	_follow(c, way)
	c.wait = 0.7  # until the barrier is up
	return true


func _follow(c: Car, way: PackedVector2Array) -> void:
	c.way = way
	c.at = 0.0
	c.stuck = 0.0
	c.top = PackedFloat32Array()
	var n := way.size()
	c.top.resize(n)
	for i in n:
		var v := FAST if absf(way[i].y) > 48.0 or way[i].x > 12.0 else 6.5
		if i > 0 and i < n - 1 and absf((way[i] - way[i - 1]).angle_to(way[i + 1] - way[i])) > 0.02:
			v = SLOW
		c.top[i] = v
	c.top[n - 1] = 0.15 if c.bay >= 0 else FAST
	for i in range(n - 2, -1, -1):  # slow down in time
		c.top[i] = minf(c.top[i], sqrt(c.top[i + 1] * c.top[i + 1] + 2.0 * 1.8 * way[i].distance_to(way[i + 1])))


func _drive(b: Border, a: Border.Area, c: Car, dt: float) -> void:
	c.wait = maxf(0.0, c.wait - dt)
	if c.wait > 0 or c.open > 0.0 or c.group and (c.group.talking or not c.group.seated):
		return _speed(c, 0.0, dt, 6.0)
	# is there somebody, or another car, where this one is about to be?
	c.look -= dt
	if c.look <= 0.0:  # five times a second is enough: in between it counts down what it drove
		c.room = minf(_ahead(a, c), _give_way(a, c))
		c.look = 0.2
	var free := c.room
	c.stuck = c.stuck + dt if free < 0.3 and c.speed < 0.1 else 0.0
	var i := _index(c)
	var want := minf(c.top[i], sqrt(2.0 * 3.0 * maxf(0.0, free - 0.3)))
	_speed(c, want, dt, 7.0)
	c.room -= c.speed * dt
	c.at += c.speed * dt
	c.rolled += c.speed * dt
	_put(c)
	if c.at >= _length(c.way) - 0.03:
		if c.bay >= 0 and c.plan == "process":
			c.phase = "bay"
			c.speed = 0.0
			c.turn = 0.0
			c.brake = false
			c.wait = 0.0
		else:
			c.gone = true
			a.cars.erase(c)
			if c.group:
				a.groups.erase(c.group)
				c.group.seat = {}  # they point at each other, and nothing else would let go of them
				c.group = null


const STEP_ := 0.25  # meters between the points of a way


func _length(way: PackedVector2Array) -> float:
	return (way.size() - 2) * STEP_ + way[-1].distance_to(way[-2])


func _index(c: Car) -> int:
	return clampi(ceili(c.at / STEP_), 0, c.way.size() - 1)


## Where a rear axle is after s meters, and which way that goes.
static func _along(way: PackedVector2Array, s: float) -> Array:
	var i := clampi(int(s / STEP_), 0, way.size() - 2)
	var d := (way[i + 1] - way[i]).normalized()
	var p := way[i] + d * (s - i * STEP_)
	var e := (way[mini(i + 2, way.size() - 1)] - way[i + 1]).normalized() if i + 2 < way.size() else d
	return [p, d.lerp(e, clampf((s - i * STEP_) / STEP_, 0, 1)).normalized()]


func _put(c: Car) -> void:
	var q := _along(c.way, c.at)
	c.axle = q[0]
	var before: Vector2 = _along(c.way, maxf(0.0, c.at - 0.3))[1]
	var after: Vector2 = _along(c.way, c.at + 0.6)[1]
	var bend_ := before.angle_to(after) / 0.9  # how sharply it turns, per meter
	var wheel: float = c.size().axles[0] - c.size().axles[1]
	c.turn = lerpf(c.turn, atan(bend_ * wheel), 0.35)
	c.dir = q[1]


## In a bay: out of the car, a look at everything, back in, and on.
func _parked(b: Border, a: Border.Area, c: Car, dt: float) -> void:
	var g := c.group
	if not g:  # its driver was taken away here
		c.wait = maxf(0.0, c.wait - dt)
		if c.wait <= 0:
			_out(b, a, c, true)
		return
	if g.state != "tent" or g.talking:
		return
	g.t += dt
	for o in a.groups:
		if o.rest == g and o.state == "tent" and o.path.is_empty():  # out of the jail, and back with them
			b.stories.join(b, a, o, g)
			break
	if g.t < STAY - 20.0:
		if g.seated and g.t > 2.0:
			step_out(g)
			b._send(g, [bench(a.key, c)])
	elif not g.seated and g.t > STAY - 18.0:
		if g.path.is_empty():
			if g.pos.distance_to(c.door()) < 0.3:
				step_in(g)
			else:
				b._send(g, [c.door()])
	elif g.seated and g.t > STAY and fmod(b.clock, 0.5) < dt:
		if _out(b, a, c, g.honest):
			g.state = "leaving"
			if g.honest:
				b.stakes.released(a.key)


## Where the people of a car wait while it is looked at.
static func bench(k: String, c: Car) -> Vector2:
	return AT[k].wait - Vector2(1.5 * maxi(0, c.bay), 0.0)


## On from the bay, or back over the border.
func _out(b: Border, a: Border.Area, c: Car, on: bool) -> bool:
	var q: Dictionary = AT[a.key]
	var by := Vector2(q.behind, c.axle.y)
	var way := bend([c.axle, by, Vector2(q.behind, q.join), Vector2(ROAD, q.join), Vector2(ROAD, q.road)] if on else [c.axle, by, Vector2(q.behind, q.out), Vector2(q.far, q.out)])
	if not _clear(a, c, way):
		return false
	c.phase = "drive"
	c.plan = "in" if on else "back"
	c.bay = -2
	_follow(c, way)
	return true


# ---------------------------------------------------------------- keeping clear of each other
## Do two cars overlap, each grown by some room?
static func touch(p: Vector2, d: Vector2, s: Dictionary, q: Vector2, e: Vector2, t: Dictionary, room := 0.0) -> bool:
	var gap := q - p
	var hp := Vector2(s.len / 2 + room, s.wide / 2 + room)
	var hq := Vector2(t.len / 2, t.wide / 2)
	if gap.length() > hp.length() + hq.length():
		return false
	for ax: Vector2 in [d, d.orthogonal(), e, e.orthogonal()]:
		var r := hp.x * absf(ax.dot(d)) + hp.y * absf(ax.dot(d.orthogonal())) + hq.x * absf(ax.dot(e)) + hq.y * absf(ax.dot(e.orthogonal()))
		if absf(gap.dot(ax)) > r:
			return false
	return true


## Meters this car can still go along its way before it is too close to somebody or something.
func _ahead(a: Border.Area, c: Car) -> float:
	var far := clampf(c.speed * c.speed / 5.0 + 1.6, 1.6, 26.0)
	var s := c.size()
	var others := a.cars.filter(func(o: Car) -> bool: return o != c and o.mid().distance_to(c.mid()) < far + 8.0)
	var near := _walkers.filter(func(p: Vector2) -> bool: return p.distance_to(c.mid()) < far + 5.0)
	if others.is_empty() and near.is_empty():
		return INF
	var step_ := 0.5 if far < 6.0 else 1.0
	var x := step_
	while x <= far:
		var q := _along(c.way, minf(c.at + x, _length(c.way)))
		var d: Vector2 = q[1]
		var m: Vector2 = q[0] - d * s.axles[1]
		for o: Car in others:
			# already closer than that: it may go on past it, but not into it
			var room := 0.04 if touch(c.mid(), c.dir, s, o.mid(), o.dir, o.size(), ROOM) else ROOM
			if touch(m, d, s, o.mid(), o.dir, o.size(), room) and not touch(c.mid(), c.dir, s, o.mid(), o.dir, o.size(), room):
				if c.stuck < 4.0 or o.phase != "drive":
					return x - step_
		for p: Vector2 in near:
			var w := p - m
			if absf(w.dot(d)) < s.len / 2 + 0.5 and absf(w.dot(d.orthogonal())) < s.wide / 2 + 0.3:
				var v := p - c.mid()  # someone already beside it is not in the way
				if absf(v.dot(c.dir)) > s.len / 2 + 0.1 or absf(v.dot(c.dir.orthogonal())) > s.wide / 2 + 0.25:
					return x - step_
		x += step_
	return INF


## From secondary back onto the road: whoever comes from the booths goes first. Meters until where to wait for them.
func _give_way(a: Border.Area, c: Car) -> float:
	var q: Dictionary = AT[a.key]
	if c.bay != -2 or c.plan != "in":
		return INF
	var left: float = -14.4 - c.nose().x
	if left < -0.4 or absf(c.nose().y - q.join) > 3.0:
		return INF
	for o in a.cars:
		if o != c and o.phase == "drive" and o.bay == -1 and o.plan == "in" and o.mid().x < -7.0 and o.nose().y > q.join - 9.0 and o.mid().y < q.join + 26.0:
			return maxf(0.0, left)
	return INF


## Can it drive this way now without meeting anyone else who is already on theirs?
func _clear(a: Border.Area, c: Car, way: PackedVector2Array) -> bool:
	var s := c.size()
	var movers := a.cars.filter(func(o: Car) -> bool: return o != c and o.phase == "drive")
	var still := a.cars.filter(func(o: Car) -> bool: return o != c and o.phase != "drive" and o.axle.x < 6.0)
	var full := _length(way)
	# past everything that stands, with at least the room _ahead() asks for on the way, or it sets off and then never gets there
	var x0 := 0.0
	while x0 <= minf(full, 48.0):
		var q0 := _along(way, x0)
		var m0: Vector2 = q0[0] - q0[1] * s.axles[1]
		for o: Car in still:
			if touch(m0, q0[1], s, o.mid(), o.dir, o.size(), ROOM + 0.05) and not (o.phase == "lane" and o.lane == c.lane):
				if not touch(c.mid(), c.dir, s, o.mid(), o.dir, o.size(), ROOM + 0.05):  # beside it from the start is no obstacle
					return false
		x0 += 0.5
	var t := 0.0
	while t < 14.0:
		var x := maxf(0.0, t - 1.0) * 3.6
		if x > full:
			break
		var q := _along(way, x)
		var d: Vector2 = q[1]
		var m: Vector2 = q[0] - d * s.axles[1]
		for o: Car in movers:
			for off: float in [-1.4, 0.0, 1.4]:
				if t + off < 0:
					continue
				var y := _later(o, t + off)
				if not y.is_empty() and touch(m, d, s, y[0], y[1], o.size(), 0.5):
					return false
		t += 0.5
	return true


## Where a car that is on its way will be in t seconds: [its middle, its direction]. Empty once it is gone.
func _later(o: Car, t: float) -> Array:
	var x := o.at
	if o.stuck < 1.5:
		x += maxf(0.0, t - o.wait) * clampf(o.speed, 3.4, 9.0)
	if x > _length(o.way):
		if o.bay < 0:
			return []
		x = _length(o.way)
	var q := _along(o.way, x)
	return [q[0] - q[1] * o.size().axles[1], q[1]]


# ---------------------------------------------------------------- lines to drive along
## From corner to corner, with the corners rounded as far as a car can turn.
static func bend(pts: Array) -> PackedVector2Array:
	var line: PackedVector2Array = [pts[0]]
	for i in range(1, pts.size() - 1):
		var a: Vector2 = (pts[i] - pts[i - 1]).normalized()
		var b: Vector2 = (pts[i + 1] - pts[i]).normalized()
		var ang := a.angle_to(b)
		if absf(ang) < 0.01:
			continue
		var turn := TURN
		if i + 2 < pts.size():  # two corners close together
			turn = minf(turn, pts[i].distance_to(pts[i + 1]) / 2 / tan(absf(ang) / 2))
		if i > 1:
			turn = minf(turn, pts[i].distance_to(pts[i - 1]) / 2 / tan(absf(ang) / 2))
		var cut := turn * tan(absf(ang) / 2)
		var from: Vector2 = pts[i] - a * cut
		var c := from + a.rotated(signf(ang) * PI / 2) * turn
		var n := maxi(2, ceili(absf(ang) * turn / 0.2))
		for j in n + 1:
			line.append(c + (from - c).rotated(ang * j / n))
	line.append(pts[-1])
	return _even(line)


## Across to another line in the same direction: one turn, and one back.
static func swerve(from: Vector2, to: Vector2) -> PackedVector2Array:
	var side := signf(to.y - from.y)
	var wide := absf(to.y - from.y)
	var far := absf(to.x - from.x)
	var first := 1.85 if side < 0 else 3.05  # past the booth: its own, or the one of the next lane
	var room := far - first - 2.0
	if wide < 0.05:
		return _even([from, to])
	var ang := 0.05
	var m := 0.0
	while ang < PI / 2:  # the gentlest that fits
		m = (wide - 2 * TURN * (1 - cos(ang))) / sin(ang)
		if m >= 0 and 2 * TURN * sin(ang) + m * cos(ang) <= room:
			break
		if m < 0:
			m = 0.0
			break
		ang += 0.02
	ang = minf(ang, PI / 2)
	m = maxf(0.0, m)
	var line: PackedVector2Array = [from]
	var p := Vector2(from.x - first, from.y)
	line.append(p)
	var h := Vector2(-1, 0)
	for turn: float in [-side, side]:  # heading -u, a turn to +v is to the right
		var n := maxi(2, ceili(ang * TURN / 0.2))
		var c := p + h.rotated(turn * PI / 2) * TURN
		for j in range(1, n + 1):
			line.append(c + (p - c).rotated(turn * ang * j / n))
		p = line[-1]
		h = h.rotated(turn * ang)
		if turn == -side:
			p += h * m
			line.append(p)
	line.append(Vector2(minf(to.x, p.x - 0.1), p.y))
	return _even(line)


static func _even(line: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = [line[0]]
	var left := STEP_
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var d := a.distance_to(b)
		var x := left
		while x <= d:
			out.append(a.lerp(b, x / d))
			x += STEP_
		left = x - d
	if out[-1].distance_to(line[-1]) > 0.02 or out.size() < 2:
		out.append(line[-1])
	return out


# ---------------------------------------------------------------- people among the cars
## The openings in the fence of an area, as [from, to] along it.
static func openings(k: String) -> Array:
	return [Vector2(-2.4, 2.4)] + ([AT[k].gate[0]] if has(k) else [])


## Is this place out where the cars are?
static func among(k: String, p: Vector2) -> bool:
	return has(k) and p.y < -9.0


## One step for somebody on foot: straight on, or around the car or the booth that is in the way.
static func walk(a: Border.Area, from: Vector2, go: Vector2, to: Vector2) -> Vector2:
	if not has(a.key) or from.y > -8.0 and from.y + go.y > -8.0 or go == Vector2.ZERO:
		return from + go
	var n := go.length()
	var all := solids(a, 0.3, from)
	if all.is_empty():
		return from + go
	for q: Array in all:
		var half: Vector2 = q[2]
		var x: Vector2 = q[1]
		var y := x.orthogonal()
		var p := Vector2((from - q[0]).dot(x), (from - q[0]).dot(y))
		var e := Vector2((from + go - q[0]).dot(x), (from + go - q[0]).dot(y))
		if absf(e.x) >= half.x or absf(e.y) >= half.y:
			continue
		var t := Vector2((to - q[0]).dot(x), (to - q[0]).dot(y))
		if absf(t.x) < half.x and absf(t.y) < half.y and t.distance_to(p) < 1.2:
			return from + go  # that is where they are going: into the car, or up to its side
		if absf(p.x) < half.x - 0.01 and absf(p.y) < half.y - 0.01:  # inside, because it just stopped here: the short way out
			var out := p
			if half.x - absf(p.x) < half.y - absf(p.y):
				out.x += n * (signf(p.x) if p.x else 1.0)
			else:
				out.y += n * (signf(p.y) if p.y else 1.0)
			return q[0] + x * out.x + y * out.y
		var ways := [_around(p, t, half, 1), _around(p, t, half, -1)]
		if ways[1][0] < ways[0][0]:
			ways.reverse()
		for w: Array in ways:
			var out := p.move_toward(w[1], n)
			var at: Vector2 = q[0] + x * out.x + y * out.y
			if not all.any(func(o: Array) -> bool: return o != q and _inside(o, at)):
				return at
		return from + go
	return from + go


## walk() only sees the car right in front of it. Between parked cars that can go back and forth forever, and a car that waits for
## people to get out of its way then waits forever too, with every lane behind it. So whoever gets nowhere looks for a whole way.
func _unbox(a: Border.Area, dt: float) -> void:
	for g in a.groups:
		if g.car == null:
			continue
		if g.seated or g.path.is_empty() or g.talking or g.stun > 0.0 or not among(a.key, g.pos) or g.pos.distance_to(g.boxed_at) > 1.0:
			g.boxed = 0.0
			g.boxed_at = g.pos
			continue
		g.boxed += dt
		if g.boxed >= BOXED:
			g.boxed = 0.0
			var way := way_round(a, g.pos, g.path[-1])
			if not way.is_empty():
				g.path = way
				g.squeeze = true


const CELL := 0.3
const THIN := 0.05  # how close to a car people get when there is no other way


## A way on foot between the cars as they stand now, sideways between two bumpers if need be. Empty when there is none.
static func way_round(a: Border.Area, from: Vector2, to: Vector2) -> Array[Vector2]:
	var grid := AStarGrid2D.new()
	var low := (from.min(to) - Vector2(9, 9)) / CELL
	var high := (from.max(to) + Vector2(9, 9)) / CELL
	high.x = minf(high.x, -1.5 / CELL)  # not through the fence
	if from.x > -1.5 or to.x > -1.5:
		return [] as Array[Vector2]
	grid.region = Rect2i(Vector2i(low.floor()), Vector2i((high - low).ceil()) + Vector2i.ONE)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for q: Array in solids(a, THIN):
		var r: float = q[2].length()
		var least := Vector2i(((q[0] - Vector2(r, r)) / CELL).floor()).max(grid.region.position)
		var most := Vector2i(((q[0] + Vector2(r, r)) / CELL).ceil()).min(grid.region.end - Vector2i.ONE)
		for x in range(least.x, most.x + 1):
			for y in range(least.y, most.y + 1):
				if _inside(q, Vector2(x, y) * CELL):
					grid.set_point_solid(Vector2i(x, y))
	var start := Vector2i((from / CELL).round())
	var end := Vector2i((to / CELL).round())
	if not grid.region.has_point(start) or not grid.region.has_point(end):
		return [] as Array[Vector2]
	grid.set_point_solid(start, false)
	grid.set_point_solid(end, false)
	var out: Array[Vector2] = []
	out.assign(grid.get_point_path(start, end))
	if out.size() > 1:
		out[-1] = to
		out.remove_at(0)
	return out


## A step on such a way. When a car has come into it since, they wait, and look again. Nobody squeezes past a car that is moving.
static func squeeze(a: Border.Area, from: Vector2, go: Vector2) -> Vector2:
	for c in a.cars:
		if c.speed > 0.0 and c.mid().distance_squared_to(from) < 25.0:
			var q := [c.mid(), c.dir, Vector2(c.size().len / 2 + 0.7, c.size().wide / 2 + 0.4)]
			if _inside(q, from + go) and (from + go).distance_squared_to(c.mid()) < from.distance_squared_to(c.mid()):
				return from
	for q: Array in solids(a, 0.0, from):
		if _inside(q, from + go) and not _inside(q, from):
			return from
	return from + go


## Somewhere to stand: this place, or the nearest side of the car that is on it.
static func reach(a: Border.Area, at: Vector2) -> Vector2:
	if not has(a.key) or at.y > -8.0:
		return at
	for q: Array in solids(a, 0.32, at, 3.6):
		if _inside(q, at):
			var x: Vector2 = q[1]
			var y := x.orthogonal()
			var p := Vector2((at - q[0]).dot(x), (at - q[0]).dot(y))
			if q[2].x - absf(p.x) < q[2].y - absf(p.y):
				p.x = q[2].x * (signf(p.x) if p.x else 1.0)
			else:
				p.y = q[2].y * (signf(p.y) if p.y else 1.0)
			return q[0] + x * p.x + y * p.y
	return at


static func _inside(q: Array, at: Vector2) -> bool:
	var d: Vector2 = at - q[0]
	return absf(d.dot(q[1])) < q[2].x - 0.01 and absf(d.dot(q[1].orthogonal())) < q[2].y - 0.01


## How far it is around a box in this direction, and the first corner that way. Everything as the box sees it.
static func _around(p: Vector2, t: Vector2, half: Vector2, side: int) -> Array:
	var h := half + Vector2(0.02, 0.02)
	var corners := [Vector2(h.x, h.y), Vector2(-h.x, h.y), Vector2(-h.x, -h.y), Vector2(h.x, -h.y)]
	# which of the four sides p is on: 0 is +y, 1 is -x, 2 is -y, 3 is +x
	var over := Vector2(absf(p.x) - half.x, absf(p.y) - half.y)
	var face := (0 if p.y > 0 else 2) if over.y > over.x else (1 if p.x < 0 else 3)
	var i := (face + 1) % 4 if side > 0 else face
	if p.distance_to(corners[i]) < 0.03:  # already there
		i = posmod(i + side, 4)
	var first: Vector2 = corners[i]
	var far := p.distance_to(first)
	var at := first
	for k in 3:
		if not _cuts(at, t, half):
			break
		i = posmod(i + side, 4)
		far += at.distance_to(corners[i])
		at = corners[i]
	return [far + at.distance_to(t), first]


## Does the line from a to b go through the box?
static func _cuts(a: Vector2, b: Vector2, half: Vector2) -> bool:
	var lo := 0.0
	var hi := 1.0
	var d := b - a
	for k in 2:
		if absf(d[k]) < 0.0001:
			if absf(a[k]) >= half[k]:
				return false
			continue
		var u := (-half[k] - a[k]) / d[k]
		var v := (half[k] - a[k]) / d[k]
		lo = maxf(lo, minf(u, v))
		hi = minf(hi, maxf(u, v))
	return hi - lo > 0.001


## Everything people walk around: [middle, direction, half its length and width with room for a person].
## With a place, only what is close to it.
static func solids(a: Border.Area, room := 0.3, near := Vector2.INF, far := 8.0) -> Array:
	var out := []
	for c in a.cars:
		if c.axle.x < 60.0 and (near == Vector2.INF or absf(near.x - c.axle.x) < 8.0 and absf(near.y - c.axle.y) < 8.0 and near.distance_squared_to(c.mid()) < far * far):
			out.append([c.mid(), c.dir, Vector2(c.size().len / 2 + room, c.size().wide / 2 + room)])
	if near != Vector2.INF and (absf(near.x - BOOTH.get_center().x) > 4.0 or near.y < AT[a.key].lanes[2] - 4.0):
		return out
	for v: float in AT[a.key].lanes:
		if near != Vector2.INF and near.distance_squared_to(BOOTH.get_center() + Vector2(0, v)) > 16.0:
			continue
		out.append([BOOTH.get_center() + Vector2(0, v), Vector2(-1, 0), BOOTH.size / 2 + Vector2(room, room)])
	return out
