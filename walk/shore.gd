class_name Shore
extends Node3D
## How the arrivals by sea look, and how you take part in them on foot: boats, lines, life vests, blankets, how people swim,
## and the questions you can ask. sea.gd decides what happens. Nothing here runs in El Paso, or while nobody is at the water.

const ORANGE := Color(0.93, 0.27, 0.05)
const TEAL := Color(0.05, 0.42, 0.44)
const DOCK_Y := -1.5
const CHIN := {"adult": 1.45, "child": 1.13}
const SEAT_Z := {"landing": [-0.95, 0.15, 1.15], "guard": [1.75, 2.35, -1.9]}
const FLOOR_Y := {"landing": 0.13, "guard": 0.24}
const VOICES := {"mother": "WOMAN", "elder": "OLDER MAN", "youth": "YOUNG MAN", "worker": "MAN"}
const SAYS := {"mother": "This is my child. We only want to get warm.", "elder": "The child is with me. We only want to get warm.",
	"youth": "The child is with me. We only want to get warm.", "worker": "The child is with me. We only want to get warm."}
const TAGS := {"swim": "Swimming", "towed": "On the line", "minded": "Child, safe"}

var game: Node3D
var speed := 0.0  # of the person `where` was last asked about
var clock := 0.0  # runs like the water's own clock, so people ride its swell
var kits := {}  # area -> its boats, rings and so on
var crew := {}  # kind of boat -> whoever steers it
var gear := {}  # Person -> {"vest", "wrap"}
var lean := {}  # group and person -> how far they lie in the water
var beside := {}  # group -> where the child is, while it steps aside or back
var posed := {}  # Person -> the frame it was last posed
var speaks := {}  # group id -> until when they gesture
var rope: ImmediateMesh
var rope_mat: StandardMaterial3D
var _frame := 0
var _mats := {}
var _sewn := {}


func build(g: Node3D) -> void:
	game = g
	rope = ImmediateMesh.new()
	var n := MeshInstance3D.new()
	n.mesh = rope
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	rope_mat = StandardMaterial3D.new()
	rope_mat.albedo_color = Color(0.95, 0.62, 0.12)
	rope_mat.cull_mode = BaseMaterial3D.CULL_DISABLED


func _process(dt: float) -> void:
	clock += dt


# ---------------------------------------------------------------- heights
## Height of the water in this area, with its swell.
func level() -> float:
	if game.here == "fl":
		return World.SEA.fl + 0.03 * sin(clock * 1.1)
	return World.SEA.ca + 0.09 * sin(clock * 0.62) + 0.05 * sin(clock * 0.97 + 1.0)


## The ground, or Miami's dock and its ramp, under a point (u, v).
func floor_at(q: Vector2) -> float:
	if game.here == "fl" and q.x > 35.1:
		if Sea.RAMP.grow(0.25).has_point(q):
			return lerpf(0.02, DOCK_Y, clampf(inverse_lerp(Sea.RAMP.position.x + 0.2, Sea.RAMP.end.x, q.x), 0, 1))
		if Sea.DOCK.grow(0.1).has_point(q):
			return DOCK_Y
	return game.world.at(q.x, q.y).y


## Where a body stands. Out of its depth it floats, whatever the seabed does.
func at(q: Vector2, chin: float = CHIN.adult) -> Vector3:
	var p: Vector3 = game.world.at(q.x, q.y)
	if game.here == "tx":
		return p
	p.y = floor_at(q)
	if game.here == "ca" and p.y > World.SEA.ca + 0.2:
		return p
	if game.here == "fl" and q.x < Sea.DOCK.end.x:
		return p
	if game.here == "fl" and q.x < Sea.DOCK.end.x + 0.7 and Sea.DOCK.grow(1.0).has_point(q):  # up over the edge of the dock
		return Vector3(p.x, lerpf(DOCK_Y, level() - chin, (q.x - Sea.DOCK.end.x) / 0.7), p.z)
	p.y = maxf(p.y, level() - chin)
	return p


## True when the feet of someone here do not reach the ground.
func afloat(q: Vector2, chin: float) -> bool:
	return Sea.off(game.here, q) > (0.7 if game.here == "fl" else 2.0) and floor_at(q) < level() - chin + 0.12


## The same for you, for main.gd: x and z in, height out.
func ground(x: float, z: float) -> float:
	if game.here != "fl" or not kits.has("fl"):
		return game.world.ground(x, z)
	return floor_at(game.world.uv(Vector3(x, 0, z)))


## How far you get on foot. In Miami that is the quay, its ramp and the dock.
func hold(p: Vector2, line: Vector2, far: Dictionary) -> Vector2:
	if game.here != "fl":
		p.x = clampf(p.x, line.x - far.left, line.y + far.right)
		return p
	p.x = maxf(p.x, line.x - far.left)
	var was: float = game.world.uv(game.pos).x
	var q: Vector2 = game.world.uv(Vector3(p.x, 0, p.y))
	var dock := Sea.DOCK.grow(-0.35)
	if was > 35.0:
		if q.x < Sea.DOCK.position.x + 0.3:
			if was >= Sea.DOCK.position.x + 0.3 and (q.y < Sea.RAMP.position.y + 0.3 or q.y > Sea.RAMP.end.y - 0.3):
				q = Vector2(Sea.DOCK.position.x + 0.3, clampf(q.y, dock.position.y, dock.end.y))  # the edge toward the quay
			else:
				q.y = clampf(q.y, Sea.RAMP.position.y + 0.3, Sea.RAMP.end.y - 0.3)
		else:
			q.y = clampf(q.y, dock.position.y, dock.end.y)
		q.x = minf(q.x, dock.end.x)
	elif q.x > 34.9 and (q.y < Sea.RAMP.position.y + 0.2 or q.y > Sea.RAMP.end.y - 0.2):
		q.x = 34.9
	return Vector2(game.world.line(q.y + game.world.gate).y + q.x, -(q.y + game.world.gate))


## Where you come down on Miami's quay or dock.
func land(p: Vector2) -> Vector2:
	if p.x > 34.6 and not Sea.RAMP.grow(-0.3).has_point(p):
		return p.clamp(Sea.DOCK.position + Vector2.ONE * 0.4, Sea.DOCK.end - Vector2.ONE * 0.4) if p.x > 37.5 else Vector2(33.5, p.y)
	return p


# ---------------------------------------------------------------- bodies, called by folk.gd
func _chin(g: Border.Group, i: int) -> float:
	return CHIN.child if g.looks[i] == "child" else CHIN.adult


## Where someone's feet are. `q` is where folk.gd would put them on land, `fwd` the way they face.
func where(g: Border.Group, i: int, q: Vector2, fwd: Vector2, dt: float) -> Vector3:
	var w: Sea.Wet = g.wet
	speed = g.speed
	if g.state == "aboard":
		speed = 0
		var n: MeshInstance3D = _node(w.on) if w.on else null
		var kind := "guard" if w.on and w.on.kind == "guard" else "landing"
		var seat := Vector3((0.27 if i else -0.27) if g.looks.size() > 1 else (0.2 if w.seat % 2 else -0.2), FLOOR_Y[kind], SEAT_Z[kind][w.seat % 3])
		return n.transform * seat if n else at(q)
	if w.kin and i == 1 and g.state == "ashore":  # stepping aside and back at walking pace
		var to: Vector2 = w.kin.spot if w.kin.apart else q
		var now: Vector2 = beside.get(g.id, q)
		if w.kin.apart or now.distance_to(q) > 0.3:
			var next := now.move_toward(to, dt * 1.0)
			speed = maxf(speed, now.distance_to(next) / maxf(dt, 0.001))
			q = next
		beside[g.id] = q
	var chin := _chin(g, i)
	var key := g.id * 2 + i
	if not g.state in ["swim", "towed"] or not afloat(q, chin):
		lean.erase(key)
		return at(q, chin)
	speed = 0
	if i == 1:
		q = g.pos + Vector2(fwd.y, -fwd.x) * 0.52 + fwd * 0.05
	var want := 0.42 if g.state == "towed" else (0.75 if w.cold < 0.75 else 0.3)
	lean[key] = lerpf(lean.get(key, want), want, 1.0 - exp(-dt * 1.5))
	var l: float = lean[key]
	# the chin rides on the water and the body hangs from it
	var p: Vector3 = game.world.at(q.x, q.y)
	var f := Vector3(fwd.x, 0, -fwd.y)
	p.y = level() + (0.07 if i or chin < 1.2 else 0.01) + 0.03 * sin(clock * 2.1 + key)
	return p - f * chin * sin(l) - Vector3.UP * chin * cos(l)


## What the body does while it stands.
func stand(g: Border.Group, i: int, was: String) -> String:
	match g.state:
		"aboard":
			return "crouch"
		"ashore", "minded":
			if clock < speaks.get(g.id * 2 + i, 0.0):
				return "talk"
			if g.wet.cold > 0.3 and g.state == "ashore" and not g.talking:
				return "crouch"
			return "listen" if g.talking else "nervous" if i == 0 else ""
		"carer":
			return "talk" if g.t > 0 else ""
	return was


func _reach(r: Limbs.Reach, dt: float, to: Vector3, fingers: Vector3, thumb: Vector3, elbow: Vector3, curl: float) -> void:
	r.w = move_toward(r.w, 1.0, dt * 3.0)
	r.at = to
	r.fingers = fingers
	r.thumb = thumb
	r.elbow = elbow
	r.curl = Vector3(curl * 0.6, curl, curl)


## After folk.gd has placed a body: how it lies in the water, what the arms do, and what it wears.
func pose(p: Person, g: Border.Group, i: int, spot: Vector3, dt: float) -> void:
	posed[p] = _frame
	var w: Sea.Wet = g.wet
	var key := g.id * 2 + i
	var wet: bool = g.state in ["aboard", "swim", "towed"]
	_wear(p, "vest", g.looks[i] == "child" and (wet or g.state == "ashore" and w.tended < 1.0))
	if g.kind == "care" and i == 0:
		_wear(p, "badge", g.state == "carer" or g.state == "leaving")
	_wear(p, "wrap", not wet and w.tended >= 1.0 and g.state in ["ashore", "caught", "minded"])
	if g.state == "aboard":
		p.position = spot
		var n: MeshInstance3D = _node(w.on) if w.on else null
		if n:
			p.rotation.y = n.rotation.y
		return
	if not key in lean:
		_loosen(p, dt)
		return
	p.position = spot
	p.rotation.x = -lean[key]
	var chin := _chin(g, i)
	var top := spot + p.global_basis * Vector3(0, chin, 0)
	top.y = level()
	var f := Vector3(-sin(p.rotation.y), 0, -cos(p.rotation.y))
	var r := Vector3(cos(p.rotation.y), 0, -sin(p.rotation.y))
	var size := 0.8 if chin < 1.2 else 1.0
	p.look_spot = top + f * 8.0 + Vector3(0, 0.8, 0)
	if g.state == "towed" or g.looks.size() > 1:  # both hands on the ring
		var ring := ring_at(g)
		for s: float in [-1.0, 1.0]:
			var side := r * s * 0.17 * size
			var hand := ring - f * 0.16 + side + Vector3(0, 0.09, 0)
			_reach(p.limbs.left if s < 0 else p.limbs.right, dt, hand, (f * 0.8 - Vector3.UP * 0.5).normalized(), -r * s, Vector3.DOWN + r * s * 0.8, 0.6)
		return
	var tired := clampf(w.cold, 0, 1)
	var c := fmod(clock * lerpf(0.62, 0.3, tired) + key * 0.37, 1.0)  # out, around and back
	var out := sin(PI * c)
	var ahead := lerpf(0.62, 0.22, smoothstep(0.0, 0.7, c)) if c < 0.7 else lerpf(0.22, 0.62, smoothstep(0.7, 1.0, c))
	for s: float in [-1.0, 1.0]:
		var hand := top + f * ahead * size + r * s * (0.14 + 0.42 * out) * size + Vector3(0, 0.04 - 0.16 * out, 0)
		_reach(p.limbs.left if s < 0 else p.limbs.right, dt, hand, (f + r * s * out * 0.8).normalized(), (r * -s + Vector3.UP * 0.3).normalized(), Vector3.DOWN + r * s, 0.15)


## The same for an agent, who swims out part of the way and pulls on the line.
func pose_agent(p: Person, a: Border.Agent, dt: float) -> void:
	if game.here == "tx" or (not a.task in ["rescue"] and not p in posed):
		return
	posed[p] = _frame
	var chin: float = CHIN.adult
	var f := Vector3(-sin(p.rotation.y), 0, -cos(p.rotation.y))
	var r := Vector3(cos(p.rotation.y), 0, -sin(p.rotation.y))
	if afloat(a.pos, chin):
		var l := move_toward(-p.rotation.x, 0.75 if a.speed > 0.2 else 0.2, dt)
		p.rotation.x = -l
		var top: Vector3 = game.world.at(a.pos.x, a.pos.y)
		top.y = level()
		p.position = top + Vector3(0, 0.05, 0) - f * chin * sin(l) - Vector3.UP * chin * cos(l)
		if a.busy != "haul":
			p.play("idle")
			var c := fmod(clock * 0.7, 1.0)
			for s: float in [-1.0, 1.0]:
				var out := sin(PI * c)
				var hand := top + f * lerpf(0.65, 0.2, sin(PI * c * 0.5)) + r * s * (0.14 + 0.45 * out) + Vector3(0, 0.05 - 0.15 * out, 0)
				_reach(p.limbs.left if s < 0 else p.limbs.right, dt, hand, (f + r * s * out * 0.8).normalized(), -r * s, Vector3.DOWN + r * s, 0.15)
			return
	elif p.rotation.x != 0.0:
		p.rotation.x = move_toward(p.rotation.x, 0.0, dt * 1.5)
	if a.busy != "haul":
		_loosen(p, dt)
		return
	# hand over hand
	for s: float in [-1.0, 1.0]:
		_reach(p.limbs.left if s < 0 else p.limbs.right, dt, hands(p, s), (-r * s * 0.7 + f * 0.6).normalized(), Vector3.UP, Vector3.DOWN + r * s * 0.7, 0.95)


## Where a hand is while someone pulls on a line. s is -1 for the left one.
func hands(p: Person, s: float) -> Vector3:
	var f := Vector3(-sin(p.rotation.y), 0, -cos(p.rotation.y))
	var r := Vector3(cos(p.rotation.y), 0, -sin(p.rotation.y))
	var c := fmod(clock * 0.75 + (0.5 if s < 0 else 0.0), 1.0)
	var pull := c / 0.6 if c < 0.6 else 1.0 - (c - 0.6) / 0.4
	return p.position + Vector3(0, 1.14, 0) + f * lerpf(0.52, 0.24, pull) + r * s * 0.07


func _loosen(p: Person, dt: float) -> void:
	p.rotation.x = 0
	p.limbs.left.w = move_toward(p.limbs.left.w, 0.0, dt * 3.0)
	p.limbs.right.w = move_toward(p.limbs.right.w, 0.0, dt * 3.0)


## Made once, while the area loads.
func _clothes(what: String, small: bool) -> ArrayMesh:
	var key := "%s %s" % [what, small]
	if not key in _sewn:
		_sewn[key] = _wrap_mesh(small) if what == "wrap" else _badge_mesh() if what == "badge" else _vest_mesh(small, ORANGE)
	return _sewn[key]


## Puts something on someone's chest or shoulders, or takes it off.
func _wear(p: Person, what: String, on: bool) -> void:
	var has: Dictionary = gear.get(p, {})
	if not on:
		if what in has:
			has[what].visible = false
		return
	if not what in has:
		var small := p.who.begins_with("child")
		var hold_ := BoneAttachment3D.new()
		hold_.bone_name = "Spine2"
		p.sk.add_child(hold_)
		var n := MeshInstance3D.new()
		n.mesh = _clothes(what, small)
		n.transform = p.sk.get_bone_global_rest(p.sk.find_bone("Spine2")).affine_inverse()
		hold_.add_child(n)
		has[what] = n
		gear[p] = has
	has[what].visible = true


# ---------------------------------------------------------------- every frame
## Boats, rings, foam and lines. Called after folk.gd has placed everyone.
func sync(dt: float) -> void:
	_frame += 1
	_ask_again()
	for p: Person in posed.keys():  # whoever is done with the sea, or whose body went to someone else
		if posed[p] < _frame - 1:
			posed.erase(p)
			p.rotation.x = 0
			p.limbs.left.w = 0
			p.limbs.right.w = 0
			for k in gear.get(p, {}):
				gear[p][k].visible = false
	rope.clear_surfaces()
	if not game.here in kits:
		return
	var a: Border.Area = game.sim.areas[game.here]
	var c: Sea.Coast = game.sim.sea.coasts[game.here]
	var kit: Dictionary = kits[game.here]
	var foams := 0
	var rings := 0
	for k in crew:
		crew[k].visible = false
	for kind in ["landing", "adrift", "guard"]:
		var o: Sea.Boat = c.guard if kind == "guard" else null
		if kind != "guard":
			for q in c.boats:
				if q.kind == kind:
					o = q
		var n: MeshInstance3D = kit[kind]
		if not o:
			n.visible = false
			continue
		_float(n, o, dt)
		if kind != "adrift":
			_steer(kind, o, n, dt)
		if o.speed > 0.6 or o.tow:
			foams = _foam(kit, foams, n.position + n.basis.z * (3.4 + o.speed * 0.55), Vector2(2.6, 3.0 + o.speed * 1.5), n.rotation.y, clampf(o.speed / 5.0, 0.25, 0.9))
			foams = _foam(kit, foams, n.position - n.basis.z * 1.2, Vector2(3.4, 6.0), n.rotation.y, clampf(o.speed / 9.0, 0.1, 0.6))
	var drew := false
	if c.guard and c.guard.tow:
		drew = true
		_line(kit.guard.transform * Vector3(0, 0.8, 3.2), kit.adrift.transform * Vector3(0, 0.75, -3.0), 0.5)
	for g in a.groups:
		if not g.wet or not g.state in ["swim", "towed"]:
			continue
		var many := g.looks.size() > 1
		var where_ := ring_at(g)
		foams = _foam(kit, foams, _chest(g), Vector2.ONE * (2.3 if many else 1.7) * (1.0 + 0.08 * sin(clock * 1.7 + g.id)), clock * 0.1 + g.id, 0.5)
		if (many or g.state == "towed") and rings < kit.rings.size():
			var n: MeshInstance3D = kit.rings[rings]
			rings += 1
			n.visible = true
			n.position = where_
			n.rotation = Vector3(0.16 * sin(clock * 1.3 + g.id), g.id, 0.12)
		if g.state == "towed":
			var from := Vector3.INF
			if g.wet.by_you:
				from = game.cam.global_transform * Vector3(0.18, -0.34, -0.45)
			elif g.wet.by:
				var p: Person = game.folk.body_of(g.wet.by)
				if p:
					from = (hands(p, -1) + hands(p, 1)) / 2
			if from != Vector3.INF:
				_line(from, where_ + Vector3(0, 0.05, 0), 0.35)
	for i in range(foams, kit.foam.size()):
		kit.foam[i].visible = false
	for i in range(rings, kit.rings.size()):
		kit.rings[i].visible = false


func _chest(g: Border.Group) -> Vector3:
	var p: Vector3 = game.world.at(g.pos.x, g.pos.y)
	p.y = level()
	return p


## The ring a swimmer holds: in front of the chest, between the two if they are two.
func ring_at(g: Border.Group) -> Vector3:
	var f := Vector3(g.heading.x, 0, -g.heading.y).normalized()
	var r := f.cross(Vector3.UP)
	return _chest(g) + f * 0.52 + (r * 0.26 if g.looks.size() > 1 else Vector3.ZERO) + Vector3(0, 0.03, 0)


func _node(o: Sea.Boat) -> MeshInstance3D:
	return kits[game.here][o.kind] if game.here in kits else null


func _float(n: MeshInstance3D, o: Sea.Boat, dt: float) -> void:
	var to: Vector3 = game.world.at(o.pos.x, o.pos.y)
	var turn := atan2(-o.heading.x, o.heading.y)
	var y := level()
	var up_ := 0.0
	if game.here == "ca" and o.kind == "landing":  # the bow slides up on the sand
		up_ = 0.07 * smoothstep(9.0, 3.5, Sea.off("ca", o.pos))
	if not n.visible or n.position.distance_to(to) > 30:
		n.position = Vector3(to.x, y, to.z)
		n.rotation.y = turn
	n.visible = true
	n.position = Vector3(lerpf(n.position.x, to.x, 1.0 - exp(-dt * 7.0)), y + up_ * 2.0, lerpf(n.position.z, to.z, 1.0 - exp(-dt * 7.0)))
	n.rotation.y = lerp_angle(n.rotation.y, turn, 1.0 - exp(-dt * 5.0))
	var plane := clampf(o.speed / 9.0, 0, 1) * 0.09
	var sky: Dictionary = game.sim.weather.now(game.here)
	var rough := 1.0 + 1.8 * maxf(sky.storm, sky.wind * 0.7)  # as skies.gd does with the water
	var roll := 0.035 * rough * sin(clock * 0.9 + o.id) + (0.17 if o.kind == "adrift" else 0.0)
	n.rotation.x = 0.025 * rough * sin(clock * 1.2 + o.id * 2.0) + plane + up_
	n.rotation.z = roll


## Someone at the wheel, so no boat drives itself.
func _steer(kind: String, o: Sea.Boat, n: MeshInstance3D, dt: float) -> void:
	if not kind in crew:
		var p := Person.new()
		add_child(p)
		p.setup("cole" if kind == "guard" else "youth3", false)
		crew[kind] = p
		if kind == "guard":
			_wear(p, "vest", true)
	var p: Person = crew[kind]
	p.visible = true
	p.fresh = true
	var spot := n.transform * (Vector3(0, FLOOR_Y.guard, 0.95) if kind == "guard" else Vector3(0.28, FLOOR_Y.landing, 2.15))
	p.track(dt, spot, n.rotation.y, 0.0, "" if kind == "guard" else "crouch")
	p.position = spot
	p.rotation.y = n.rotation.y
	if kind == "guard":  # hands on the wheel
		for s: float in [-1.0, 1.0]:
			_reach(p.limbs.left if s < 0 else p.limbs.right, dt, n.transform * Vector3(0.17 * s, 1.32, 0.52), -n.basis.z, Vector3.UP, Vector3.DOWN + n.basis.x * s * 0.5, 0.8)
	else:
		_reach(p.limbs.left, dt, n.transform * Vector3(-0.02, 0.92, 2.62), (n.basis.z - n.basis.x * 0.5).normalized(), -n.basis.x, Vector3.DOWN, 0.8)


func _foam(kit: Dictionary, i: int, p: Vector3, size: Vector2, turn: float, much: float) -> int:
	if i >= kit.foam.size():
		return i
	var n: MeshInstance3D = kit.foam[i]
	n.visible = true
	n.position = Vector3(p.x, level() + 0.03, p.z)
	n.rotation.y = turn
	n.scale = Vector3(size.x, 1, size.y)
	(n.material_override as StandardMaterial3D).albedo_color.a = much
	return i + 1


## A line that hangs a little.
func _line(a: Vector3, b: Vector3, sag: float) -> void:
	rope.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, rope_mat)
	var n := 14
	var last := a
	for i in n + 1:
		var f := float(i) / n
		var p := a.lerp(b, f) - Vector3(0, sag * 4.0 * f * (1.0 - f), 0)
		p.y = maxf(p.y, minf(level() + 0.03, minf(a.y, b.y) + 0.02))
		var along := (b - a) if i == 0 else (p - last)
		last = p
		var view: Vector3 = game.cam.global_position - p
		var side := along.cross(view).normalized() * maxf(0.007, view.length() * 0.0011)
		rope.surface_set_normal(view.normalized())
		rope.surface_add_vertex(p - side)
		rope.surface_set_normal(view.normalized())
		rope.surface_add_vertex(p + side)
	rope.surface_end()


# ---------------------------------------------------------------- what you do on the ground
func _swimmer() -> Border.Group:
	var k: String = game.here
	if not k in kits or not Sea.by_water(k, game.world.uv(game.pos)):
		return null
	var best: Border.Group
	var top := 0.96
	for g: Border.Group in game.sim.areas[k].groups:
		if g.wet and (g.state == "swim" or g.state == "towed" and not g.wet.by_you) and g.pos.distance_to(game.sim.player) < Sea.THROW:
			var f: float = (_chest(g) - game.cam.position).normalized().dot(-game.cam.basis.z)
			if f > top:
				top = f
				best = g
	return best


func _odd(g: RefCounted) -> bool:
	return g is Border.Group and g.wet and g.wet.kin and g.wet.kin.odd and not g.wet.kin.done and g.state == "ashore"


## You talk to them once they have reached the place where they sit down. On the dock there is no room for the child to
## step aside, nor for an agent to stand with it.
func _settled(g: RefCounted) -> bool:
	return _odd(g) and g.path.is_empty()


## What E would do at the water. Empty when it has nothing to do with the sea.
func can_use() -> String:
	return at_hand(game.folk.aimed(Meet.FAR))[1]


## The same with who it is about: [body, words]. p is who you point at.
func at_hand(p: Person) -> Array:
	if not game.here in kits:
		return [p, ""]
	var g := _swimmer()
	if g:
		return [game.folk.body_of(g), "Throw a line" if g.state == "swim" else ""]
	if p and _settled(p.tag):
		return [p, "Talk to " + Chat.pronoun(p.look)]
	return [p, "Give them a blanket" if p and _cold(p.tag) else ""]


func use() -> bool:
	if not game.here in kits:
		return false
	var g := _swimmer()
	if g and g.state == "swim":
		game.you.do("right", "point", 1.2)
		game.sim.sea.throw_line(game.sim, game.here, g)
		game.hud.words("YOU: Grab the line! I've got you.", 2.5)
		return true
	var p: Person = game.folk.aimed(3.4)
	if p and _cold(p.tag):
		_warm(p.tag)
		game.hud.words("YOU: Here, take this. You are safe now.", 3.0)
		return true
	if not p or not _settled(p.tag):
		return false
	if _cold(p.tag, true):
		_warm(p.tag)
	game.talk_with = p.tag
	game.talk_who = p.part
	game.talk_with.talking = true
	game.you.do("right", "palm", 1.6)
	if p.part == 0:
		_says(p.tag, 0, SAYS[p.tag.looks[0]])
	_choices()
	return true


func _cold(g: RefCounted, odd := false) -> bool:
	return g is Border.Group and g.wet and g.state == "ashore" and g.wet.tended < 1.0 and (odd or not _odd(g))


func _warm(g: Border.Group) -> void:
	game.you.do("right", "palm", 2.0)
	g.wet.tended = 1.0
	g.wet.cold = minf(g.wet.cold, 0.25)
	game.sim.areas[game.here].count.helped += 1
	game.sim._feel(0.8, 0)


func _says(g: Border.Group, i: int, text: String) -> void:
	speaks[g.id * 2 + i] = clock + 2.6
	game.chat.say(g, i, text)


## What they said on the beach. It is the same story at the gate.
func told(g: Border.Group) -> String:
	var k: Sea.Kin = g.wet.kin
	var fact := ""
	var adult: String = VOICES[g.looks[0]].get_slice(" ", 0 if g.looks[0] == "mother" else VOICES[g.looks[0]].get_slice_count(" ") - 1).capitalize()
	for q: String in Sea.QUESTIONS:
		if q == "papers":
			if q in k.asked:
				fact += "\nPapers: %s" % k.says[q][0]
			continue
		if q in k.asked or q in k.heard:
			fact += "\n%s." % {"name": "Name", "birthday": "Birthday", "going": "Going"}[q]
		if q in k.asked:
			fact += " %s: %s" % [adult, k.says[q][0]]
		if q in k.heard:
			fact += "%s Child: %s" % ["\n   " if q in k.asked else "", k.says[q][1]]
	return fact


func _choices() -> void:
	var g: Border.Group = game.talk_with
	var k: Sea.Kin = g.wet.kin
	var kid: bool = Chat.child(g, game.talk_who)
	var fact := "An adult and a child, and the story does not quite add up." + told(g)
	if not k.apart:
		fact += "\n%s" % ("An agent is coming to stand with the child." if k.want_apart else "The child says nothing with the adult so close.")
	elif not kid:
		fact += "\nThe child is a few steps aside. Point at the child to ask."
	var list := [["1", "Let them go on together"], ["2", "Send to processing"]]
	if k.apart:
		list.append(["3", "Keep the child with a care worker"])
	if not kid or k.apart:
		for i in (3 if kid else 4):
			var q: String = Sea.QUESTIONS[i]
			if not q in (k.heard if kid else k.asked):
				list.append([str(i + 4), {"name": "What's your name?", "birthday": "When is your birthday?"}.get(q, Sea.QUESTION_NAMES[q]) if kid else Sea.QUESTION_NAMES[q]])
	if not k.apart and not k.want_apart:
		list.append(["8", "Ask the child alone"])
	# on the side where the child is not
	var child: Vector3 = game.cam.global_transform.affine_inverse() * at(k.spot if k.apart or k.want_apart else g.pos)
	var adult: Vector3 = game.cam.global_transform.affine_inverse() * at(g.pos)
	game.hud.choices(fact, list + [["E", "Leave it to your agents"]], (k.apart or k.want_apart) and child.x > adult.x)


## Your answer to one of those choices. True when it was about the sea.
func choose(g: Border.Group, n: int) -> bool:
	if not _odd(g):
		return false
	var k: Sea.Kin = g.wet.kin
	var sea: Sea = game.sim.sea
	var kid: bool = Chat.child(g, game.talk_who)
	if n <= 3:
		if n == 3 and not k.apart:  # not before you have heard the child
			return true
		game.you.do("right", ["beckon", "point", "halt"][n - 1], 2.0)
		game.talk_with = null
		game.hud.choices("", [])
		game.chat.you(["All right. You can go on together.", "Somebody will make a few calls. You can wait where it is warm.", "You come with us. The child stays here, with someone who will help."][n - 1])
		sea.judge(game.sim, game.here, g, ["together", "check", "split"][n - 1])
	elif n == 8:
		if not k.apart and not k.want_apart:
			sea.aside(game.sim, g)
			game.chat.you("Come and stand over here for a moment. You are not in trouble.")
			_choices()
	elif n < (7 if kid else 8) and (not kid or k.apart) and not Sea.QUESTIONS[n - 4] in (k.heard if kid else k.asked):
		var q: String = Sea.QUESTIONS[n - 4]
		sea.ask(g, q, kid)
		if q == "papers":
			game.hud.words(k.says[q][0], 3.4)
		else:
			_says(g, 1 if kid else 0, k.says[q][1 if kid else 0])
		_choices()
	return true


## Keeps the list of choices up to date while an agent walks over.
var _was_apart := false


func _ask_again() -> void:
	var g: Border.Group = game.talk_with
	if not g or not _odd(g):
		_was_apart = false
		return
	if g.wet.kin.apart != _was_apart:
		_was_apart = g.wet.kin.apart
		if _was_apart:
			_choices()


# ---------------------------------------------------------------- from above
## Words over the people and boats at the water: [place, text, urgent].
func tags() -> Array:
	var out := []
	if not game.here in kits:
		return out
	for g: Border.Group in game.sim.areas[game.here].groups:
		if not g.wet:
			continue
		var s: String = TAGS.get(g.state, "")
		if g.state == "swim":
			s = "Child in the water" if g.wet.kin else ("Worn out" if g.wet.cold > 0.65 else s)
		elif _odd(g):
			s = "Story does not add up"
		elif g.state == "ashore" and g.wet.cold > 0.3:
			s = "Cold"
		elif g.state == "carer":
			s = "Care worker"
		if s:
			var p := _chest(g) if g.state in ["swim", "towed"] else at(g.pos)
			out.append([p + Vector3(0, 0.9 if g.state in ["swim", "towed"] else 2.0, 0), s, g.state == "swim"])
	var c: Sea.Coast = game.sim.sea.coasts[game.here]
	for o: Sea.Boat in c.boats + ([c.guard] if c.guard else []):
		if o.seen:
			var p: Vector3 = game.world.at(o.pos.x, o.pos.y)
			p.y = level() + 2.4
			out.append([p, {"landing": "Boat coming in" if o.state == "in" else "Boat", "adrift": "Boat adrift", "guard": "Coast Guard"}[o.kind], false])
	return out


# ---------------------------------------------------------------- models, all made here
## Adds what the sea needs to an area, hidden until there is a use for it. Called while the area loads.
func furnish(w: World) -> void:
	if not w.area in Sea.COAST:
		return
	for small: bool in [true, false]:
		for what: String in ["vest", "wrap", "badge"]:
			_clothes(what, small)
	var kit := {"landing": _add(w, _panga(false)), "adrift": _add(w, _panga(true)), "guard": _add(w, _rib()), "rings": [], "foam": []}
	for i in 5:
		kit.rings.append(_add(w, _ring()))
	var tex := _foam_picture()
	for i in 12:
		var q := PlaneMesh.new()
		var n := _add(w, q)
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		m.metallic_specular = 0.1
		m.render_priority = 1  # over the sea, which is see-through too
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kit.foam.append(n)
	if w.area == "fl":
		_dock(w)
	kits[w.area] = kit


func _add(w: World, mesh: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.visible = false
	w.add_child(n)
	return n


func _paint(rough: float, spec := 0.5, metal := 0.0) -> StandardMaterial3D:
	var key := "%s %s %s" % [rough, spec, metal]
	if not key in _mats:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = rough
		m.metallic_specular = spec
		m.metallic = metal
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


func _foam_picture() -> ImageTexture:
	var n := 128
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.045
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length() / (n / 2.0)
			var streak := smoothstep(-0.12, 0.45, noise.get_noise_2d(x, y) + 0.35 * noise.get_noise_2d(x * 3.1, y * 3.1))
			img.set_pixel(x, y, Color(0.90, 0.94, 0.94, (1.0 - smoothstep(0.25, 1.0, d)) * streak))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## A surface through rows of points. Each row is one cross-section; tone gives the color of the strip between two points of a row.
static func _loft(st: SurfaceTool, rows: Array, tone: Callable, smooth := 0) -> void:
	st.set_smooth_group(smooth if smooth else -1)
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			var c: Color = tone.call(i, j)
			var q := [rows[i][j], rows[i + 1][j], rows[i][j + 1], rows[i][j + 1], rows[i + 1][j], rows[i + 1][j + 1]]
			for p: Vector3 in q:
				st.set_color(c)
				st.add_vertex(p)


static func _box(st: SurfaceTool, c: Vector3, size: Vector3, col: Color, b := Basis()) -> void:
	st.set_smooth_group(-1)
	for f in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var n: Vector3 = f
		var s := Vector3(n.y, n.z, n.x)
		var t := n.cross(s)
		var p := []
		for k in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			p.append(c + b * ((n + s * k[0] + t * k[1]) * size * 0.5))
		for i in [0, 2, 1, 1, 2, 3]:
			st.set_color(col)
			st.add_vertex(p[i])


static func _tube(st: SurfaceTool, path: Array, r: float, tone: Callable, sides := 8, closed := false) -> void:
	var rows := []
	for i in path.size():
		var a: Vector3 = path[(i - 1 + path.size()) % path.size()] if closed or i > 0 else path[i]
		var b: Vector3 = path[(i + 1) % path.size()] if closed or i < path.size() - 1 else path[i]
		var d := (b - a).normalized()
		var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var t := s.cross(d)
		var row := []
		for k in sides + 1:
			row.append(path[i] + (s * cos(TAU * k / sides) + t * sin(TAU * k / sides)) * r)
		rows.append(row)
	if closed:
		rows.append(rows[0])
	_loft(st, rows, tone, 1)


static func _done(st: SurfaceTool, m: Material, into: ArrayMesh = null) -> ArrayMesh:
	st.generate_normals()
	st.index()
	st.set_material(m)
	return st.commit(into)


## An open fishing boat, 6.6 m long, bow toward -z, water at y = 0.
func _panga(old: bool) -> ArrayMesh:
	var band := Color(0.10, 0.33, 0.52) if not old else Color(0.33, 0.44, 0.43)
	var white := Color(0.86, 0.86, 0.82) if not old else Color(0.66, 0.64, 0.57)
	var under := Color(0.36, 0.10, 0.08) if not old else Color(0.30, 0.17, 0.13)
	var inside := Color(0.62, 0.66, 0.64) if not old else Color(0.50, 0.49, 0.43)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var out := []
	var inner := []
	var rim := []
	for i in n + 1:
		var f := float(i) / n  # 0 at the stern
		var z := lerpf(3.1, -3.5, f)
		var wide := 0.84 * (1.0 - pow(maxf(0.0, (f - 0.42) / 0.58), 2.3)) * (0.93 + 0.07 * smoothstep(0.0, 0.3, f)) + 0.015
		var top := 0.60 + 0.46 * pow(f, 2.6)
		var keel := -0.30 + 0.62 * pow(maxf(0.0, (f - 0.62) / 0.38), 2.2)
		var row := []
		var row2 := []
		for s: float in [-1.0, 1.0]:
			var half := [Vector3(s * wide, top, z), Vector3(s * wide * 0.97, top - 0.17, z), Vector3(s * wide * 0.90, maxf(keel + 0.05, 0.05), z), Vector3(s * wide * 0.70, maxf(keel + 0.02, -0.14), z)]
			var in_ := [Vector3(s * maxf(0.0, wide - 0.05), top, z), Vector3(s * maxf(0.0, wide * 0.92 - 0.05), minf(top, maxf(0.13, keel + 0.12)), z)]
			if s > 0:
				half.reverse()
				in_.reverse()
				row.append(Vector3(0, keel, z))
			row.append_array(half)
			row2.append_array(in_)
		out.append(row)
		inner.append(row2)
		rim.append([row[0], row[-1]])
	_loft(st, out, func(_i: int, j: int) -> Color: return band if j in [0, 7] else white if j in [1, 6] else under, 1)
	_loft(st, inner, func(_i: int, j: int) -> Color: return inside if j != 1 else inside * 0.8, 0)
	# the stern
	var a: Array = out[0]
	for i in range(1, a.size() - 1):
		for p: Vector3 in [a[0], a[i], a[i + 1]]:
			st.set_color(white)
			st.add_vertex(p)
	for s in 2:
		_tube(st, rim.map(func(q: Array) -> Vector3: return q[s]), 0.036, func(_i: int, _j: int) -> Color: return white * 0.92, 6)
	_tube(st, [rim[0][0], rim[0][1]], 0.036, func(_i: int, _j: int) -> Color: return white * 0.92, 6)
	for z: float in [-1.95, -0.85, 0.35, 1.5]:
		_box(st, Vector3(0, 0.36, z), Vector3(1.44 if z > -1.5 else 0.92, 0.05, 0.27), Color(0.45, 0.33, 0.20) if old else Color(0.55, 0.42, 0.27))
	# the motor: down in the water, or tilted up on the boat nobody steers
	var tilt := Basis(Vector3.RIGHT, 0.95 if old else 0.0)
	var hinge := Vector3(0, 0.66, 3.22)
	var dark := Color(0.09, 0.10, 0.11)
	_box(st, hinge + tilt * Vector3(0, 0.34, 0.10), Vector3(0.30, 0.42, 0.46), dark, tilt)
	_box(st, hinge + tilt * Vector3(0, 0.42, 0.10), Vector3(0.31, 0.06, 0.47), Color(0.75, 0.76, 0.74), tilt)
	_box(st, hinge + tilt * Vector3(0, -0.34, 0.12), Vector3(0.11, 0.96, 0.19), dark.lightened(0.12), tilt)
	_box(st, hinge + tilt * Vector3(0, -0.70, 0.14), Vector3(0.30, 0.03, 0.34), dark.lightened(0.12), tilt)
	_box(st, hinge + Vector3(0, -0.04, -0.04), Vector3(0.26, 0.26, 0.10), dark)
	if not old:
		_tube(st, [hinge + Vector3(0, 0.26, -0.10), Vector3(-0.02, 0.90, 2.58)], 0.022, func(_i: int, _j: int) -> Color: return dark, 6)
	# what lies about
	_box(st, Vector3(-0.42, 0.29, 2.55), Vector3(0.24, 0.32, 0.36), Color(0.62, 0.09, 0.05))
	_box(st, Vector3(-0.42, 0.47, 2.50), Vector3(0.05, 0.06, 0.2), Color(0.16, 0.02, 0.02))
	if old:
		_box(st, Vector3(0.35, 0.22, -0.3), Vector3(0.36, 0.18, 0.5), Color(0.18, 0.20, 0.26), Basis(Vector3.UP, 0.5))
		_box(st, Vector3(-0.3, 0.20, 0.9), Vector3(0.24, 0.24, 0.3), Color(0.70, 0.71, 0.68), Basis(Vector3.UP, -0.7))
	else:
		var coil := []
		for i in 28:
			coil.append(Vector3(cos(i * 0.9) * 0.15, 0.17 + i * 0.004, -1.45 + sin(i * 0.9) * 0.15))
		_tube(st, coil, 0.017, func(_i: int, _j: int) -> Color: return Color(0.72, 0.66, 0.48), 5)
	return _done(st, _paint(0.62 if old else 0.42, 0.4))


## The Coast Guard's boat: a rigid hull with an orange tube around it, 7.4 m long.
func _rib() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grey := Color(0.55, 0.57, 0.58)
	var white := Color(0.88, 0.89, 0.88)
	var dark := Color(0.09, 0.10, 0.11)
	var n := 14
	var hull := []
	var deck := []
	for i in n + 1:
		var f := float(i) / n
		var z := lerpf(3.3, -3.3, f)
		var wide := 0.98 * (1.0 - pow(maxf(0.0, (f - 0.5) / 0.5), 2.4)) + 0.02
		var keel := -0.36 + 0.66 * pow(maxf(0.0, (f - 0.6) / 0.4), 2.0)
		hull.append([Vector3(-wide, 0.42, z), Vector3(-wide * 0.8, maxf(keel + 0.02, 0.0), z), Vector3(0, keel, z), Vector3(wide * 0.8, maxf(keel + 0.02, 0.0), z), Vector3(wide, 0.42, z)])
		deck.append([Vector3(-wide, 0.24, z), Vector3(wide, 0.24, z)])
	_loft(st, hull, func(_i: int, _j: int) -> Color: return white, 1)
	_loft(st, deck, func(_i: int, _j: int) -> Color: return grey, 0)
	_box(st, Vector3(0, 0.32, 3.28), Vector3(1.9, 0.55, 0.08), white)
	# the tube: along one side, around the bow and back
	var path := []
	for i in 41:
		var f := i / 40.0 * 2.0 - 1.0
		var g := absf(f)
		var z := lerpf(-3.62, 3.55, pow(g, 1.25))
		var wide := 1.12 * pow(sin(minf(1.0, g * 1.9) * PI / 2), 0.75)
		path.append(Vector3(signf(f) * wide, 0.50 + 0.22 * pow(1.0 - g, 2.0), z))
	_tube(st, path, 0.25, func(i: int, _j: int) -> Color: return Color(0.90, 0.24, 0.04) if i % 10 != 5 else Color(0.80, 0.20, 0.04), 12)
	for s: float in [-1.0, 1.0]:  # the ends are closed
		_tube(st, [Vector3(s * 1.12, 0.50, 3.55), Vector3(s * 1.12, 0.50, 3.78)], 0.18, func(_i: int, _j: int) -> Color: return dark, 12)
		_box(st, Vector3(s * 1.12, 0.50, 3.79), Vector3(0.25, 0.25, 0.02), dark)
	# where it is steered
	_box(st, Vector3(0, 0.72, 0.20), Vector3(0.74, 0.96, 0.46), white)
	_box(st, Vector3(0, 1.24, 0.30), Vector3(0.70, 0.05, 0.42), dark, Basis(Vector3.RIGHT, -0.35))
	_box(st, Vector3(0, 1.48, 0.00), Vector3(0.68, 0.42, 0.02), Color(0.16, 0.22, 0.26), Basis(Vector3.RIGHT, -0.3))
	var wheel := []
	for i in 14:
		wheel.append(Vector3(cos(TAU * i / 14) * 0.17, 1.32 + sin(TAU * i / 14) * 0.15, 0.55 - sin(TAU * i / 14) * 0.07))
	_tube(st, wheel, 0.016, func(_i: int, _j: int) -> Color: return dark, 6, true)
	_box(st, Vector3(0, 0.52, 1.35), Vector3(0.70, 0.56, 0.36), grey)
	# the arch at the back, with a light on it
	var arch := [Vector3(-0.92, 0.3, 2.75), Vector3(-0.86, 1.5, 2.85), Vector3(-0.62, 1.98, 2.9), Vector3(0.62, 1.98, 2.9), Vector3(0.86, 1.5, 2.85), Vector3(0.92, 0.3, 2.75)]
	_tube(st, arch, 0.035, func(_i: int, _j: int) -> Color: return grey, 8)
	_box(st, Vector3(0, 2.10, 2.9), Vector3(0.16, 0.16, 0.16), Color(0.10, 0.25, 0.85))
	_box(st, Vector3(0.36, 2.06, 2.9), Vector3(0.38, 0.09, 0.2), white)
	for s: float in [-0.36, 0.36]:
		_box(st, Vector3(s, 0.98, 3.62), Vector3(0.34, 0.50, 0.50), dark)
		_box(st, Vector3(s, 1.12, 3.62), Vector3(0.35, 0.06, 0.51), Color(0.75, 0.76, 0.74))
		_box(st, Vector3(s, 0.22, 3.64), Vector3(0.12, 1.2, 0.2), dark.lightened(0.12))
	return _done(st, _paint(0.42, 0.4))


func _ring() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path := []
	for i in 32:
		path.append(Vector3(cos(TAU * i / 32) * 0.28, 0, sin(TAU * i / 32) * 0.28))
	_tube(st, path, 0.065, func(i: int, _j: int) -> Color: return Color(0.93, 0.93, 0.90) if i % 8 < 2 else ORANGE, 10, true)
	return _done(st, _paint(0.6, 0.4))


## Miami's landing: a wooden dock on floats, and a ramp from the quay down to it.
func _dock(w: World) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 6
	var d := Sea.DOCK
	var o := w.at(d.position.x, d.get_center().y)
	var wood := Color(0.47, 0.41, 0.33)
	var planks := int(d.size.y / 0.2)
	for i in planks:
		var z := (i + 0.5) / planks * d.size.y - d.size.y / 2
		_box(st, Vector3(d.size.x / 2, DOCK_Y - 0.03, z), Vector3(d.size.x, 0.05, 0.185), wood * r.randf_range(0.82, 1.12))
	for x: float in [0.08, d.size.x - 0.08]:
		_box(st, Vector3(x, DOCK_Y - 0.16, 0), Vector3(0.14, 0.24, d.size.y), wood * 0.62)
	for z: float in [-1.0, 1.0]:
		_box(st, Vector3(d.size.x / 2, DOCK_Y - 0.16, z * (d.size.y / 2 - 0.07)), Vector3(d.size.x, 0.24, 0.14), wood * 0.62)
	for i in 5:
		_box(st, Vector3(d.size.x / 2, DOCK_Y - 0.55, (i - 2) * 2.35), Vector3(d.size.x - 0.5, 0.62, 1.5), Color(0.13, 0.15, 0.17))
	# piles that hold it in place, tires for boats to lie against, a ladder and a ring for swimmers
	for q: Array in [[-0.16, -0.9], [-0.16, 0.9]]:
		_tube(st, [Vector3(q[0], -7.0, q[1] * d.size.y / 2), Vector3(q[0], 0.55, q[1] * d.size.y / 2)], 0.15, func(_i: int, _j: int) -> Color: return Color(0.24, 0.21, 0.18), 10)
		_box(st, Vector3(q[0], 0.58, q[1] * d.size.y / 2), Vector3(0.26, 0.06, 0.26), Color(0.80, 0.80, 0.76))
	for z: float in [-4.4, -2.2, 2.2, 4.4]:
		var tire := []
		for i in 14:
			tire.append(Vector3(d.size.x + 0.09, DOCK_Y - 0.22 + sin(TAU * i / 14) * 0.21, z + cos(TAU * i / 14) * 0.21))
		_tube(st, tire, 0.085, func(_i: int, _j: int) -> Color: return Color(0.06, 0.06, 0.065), 8, true)
	for z: float in [-0.24, 0.24]:
		_tube(st, [Vector3(d.size.x + 0.05, -3.2, z), Vector3(d.size.x + 0.05, DOCK_Y + 0.75, z), Vector3(d.size.x - 0.3, DOCK_Y + 0.8, z), Vector3(d.size.x - 0.38, DOCK_Y, z)], 0.024, func(_i: int, _j: int) -> Color: return Color(0.72, 0.73, 0.72), 8)
	for i in 5:
		_box(st, Vector3(d.size.x + 0.05, DOCK_Y - 0.25 - i * 0.3, 0), Vector3(0.05, 0.035, 0.46), Color(0.66, 0.67, 0.66))
	# the ramp, with cleats and rails
	var q := Sea.RAMP
	var from := Vector3(q.position.x - d.position.x - 0.15, 0.05, 0)
	var to := Vector3(q.end.x - d.position.x + 0.35, DOCK_Y + 0.05, 0)
	var slope := Basis(Vector3.BACK, atan2(to.y - from.y, to.x - from.x))
	var long := from.distance_to(to)
	_box(st, (from + to) / 2 - Vector3(0, 0.05, 0), Vector3(long, 0.07, q.size.y - 0.3), Color(0.56, 0.57, 0.57), slope)
	for i in 11:
		_box(st, from.lerp(to, (i + 0.5) / 11.0) + Vector3(0, 0.0, 0), Vector3(0.05, 0.05, q.size.y - 0.4), Color(0.42, 0.43, 0.43), slope)
	for s: float in [-1.0, 1.0]:
		var z := s * (q.size.y / 2 - 0.16)
		for y: float in [0.55, 1.02]:
			_tube(st, [from + Vector3(0, y, z), to + Vector3(0, y, z)], 0.026, func(_i: int, _j: int) -> Color: return Color(0.86, 0.66, 0.10), 8)
		for i in 4:
			var foot := from.lerp(to, 0.02 + i * 0.32) + Vector3(0, 0, z)
			_tube(st, [foot, foot + Vector3(0, 1.02, 0)], 0.026, func(_i: int, _j: int) -> Color: return Color(0.86, 0.66, 0.10), 8)
	# the paving of the quay goes on under the sea, so a bottom of mud covers it
	var mud := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(700, 900)
	mud.mesh = flat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.15, 0.13)
	m.roughness = 1.0
	m.disable_receive_shadows = true
	mud.material_override = m
	mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mud.position = Vector3(w.at(35.8, 38).x + 350.0, -6.8, w.at(35.8, 38).z)
	w.add_child(mud)
	var n := MeshInstance3D.new()
	n.mesh = _done(st, _paint(0.85, 0.25))
	n.position = Vector3(o.x, 0, o.z)
	n.rotation.y = atan2(w.line(w.gate + d.end.y).y - w.line(w.gate + d.position.y).y, d.size.y) * -1.0
	w.add_child(n)


## An open band around a chest: front and back from hip to shoulder, and straps over it.
func _vest_mesh(small: bool, col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := 0.76 if small else 1.03
	var hi := 1.09 if small else 1.42
	var rx := 0.165 if small else 0.215
	var rz := 0.145 if small else 0.19
	var mid := 0.0 if small else 0.0
	var rows := []
	var ys := [lo, lo + 0.015, lo + 0.09, lo + 0.105, lo + 0.19, lo + 0.205, hi - 0.015, hi]
	var puff := [0.90, 1.0, 1.02, 0.96, 1.02, 0.96, 1.0, 0.86]
	for i in ys.size():
		var row := []
		for k in 25:
			var a := TAU * k / 24.0
			# flatter in front and behind than an oval
			row.append(Vector3(sin(a) * rx * puff[i], ys[i], mid - signf(cos(a)) * pow(absf(cos(a)), 0.7) * rz * puff[i]))
		rows.append(row)
	_loft(st, rows, func(i: int, k: int) -> Color:
		if k in [0, 23] and col == ORANGE:
			return Color(0.10, 0.10, 0.11)  # the zipper
		return Color(0.86, 0.87, 0.84) if i == 4 else col, 1)
	for s: float in [-1.0, 1.0]:
		var x := s * (0.085 if small else 0.115)
		var up_ := 1.165 if small else 1.51
		_tube(st, [Vector3(x, hi - 0.03, mid - rz * 0.86), Vector3(x, up_ - 0.03, mid - rz * 0.62), Vector3(x, up_, mid), Vector3(x, up_ - 0.03, mid + rz * 0.70), Vector3(x, hi - 0.03, mid + rz * 0.86)], 0.038 if small else 0.046, func(_i: int, _j: int) -> Color: return col, 6)
	return _done(st, _paint(0.8, 0.3))


## The care worker's card, on a band around the neck.
func _badge_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		_tube(st, [Vector3(s * 0.07, 1.47, 0.05), Vector3(s * 0.085, 1.46, -0.03), Vector3(s * 0.07, 1.38, -0.125), Vector3(s * 0.045, 1.28, -0.16), Vector3(0, 1.16, -0.165)], 0.008, func(_i: int, _j: int) -> Color: return TEAL, 6)
	_box(st, Vector3(0, 1.10, -0.168), Vector3(0.085, 0.12, 0.006), Color(0.93, 0.94, 0.92))
	_box(st, Vector3(0, 1.142, -0.170), Vector3(0.085, 0.034, 0.006), TEAL)
	return _done(st, _paint(0.6, 0.4))


## A foil blanket around the shoulders, open in front.
func _wrap_mesh(small: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0.79 if small else 1.0
	var r := RandomNumberGenerator.new()
	r.seed = 2
	var rows := []
	# height, half width, half depth
	var cut := [[1.53, 0.12, 0.13], [1.50, 0.20, 0.16], [1.44, 0.27, 0.19], [1.32, 0.305, 0.21], [1.14, 0.32, 0.225], [0.96, 0.325, 0.235], [0.80, 0.33, 0.24], [0.66, 0.335, 0.25]]
	for h in 15:
		var top: Array = cut[h / 2]
		var low: Array = cut[mini(h / 2 + 1, 7)]
		var q := []
		for m in 3:
			q.append(lerpf(top[m], low[m], (h % 2) * 0.5))
		var row := []
		for i in 57:
			var a := lerpf(0.36, TAU - 0.36, i / 56.0)
			var hang := smoothstep(1.5, 0.8, q[0])
			var fold := 1.0 + (0.05 * sin(a * 9.0) + 0.03 * sin(a * 17.0 + 1.0)) * hang + r.randf_range(-0.014, 0.014)
			row.append(Vector3(sin(a) * q[1] * fold, q[0] + r.randf_range(-0.012, 0.012) - 0.03 * hang * sin(a * 5.0), 0.02 - cos(a) * q[2] * fold) * k)
		rows.append(row)
	_loft(st, rows, func(_i: int, _j: int) -> Color: return Color(0.74, 0.75, 0.76).lerp(Color(0.54, 0.56, 0.59), r.randf()), 0)
	return _done(st, _paint(0.32, 0.6, 0.6))


# ---------------------------------------------------------------- scenes for --shot
var _star: Border.Group  # who the picture is about


## Plays the border until there is something to see: sea_boat, sea_swim, sea_tow, sea_guard, sea_ashore, sea_talk, sea_apart, sea_decide.
func stage(what: String, k: String) -> void:
	var b: Border = game.sim
	var a: Border.Area = b.areas[k]
	var c: Sea.Coast = b.sea.coasts[k]
	a.groups.assign(a.groups.filter(func(g: Border.Group) -> bool: return not g.wet))
	c.boats.clear()
	c.guard = null
	c.carer = null
	c.next = 9999
	var o := b.sea.launch(b, a, "landing" if what in ["sea_boat", "sea_land"] else "adrift", 1)
	_star = a.groups.filter(func(g: Border.Group) -> bool: return g.wet and g.wet.kin)[0]
	while not _star.wet.kin.odd or not _star.wet.kin.real:
		_star.wet.kin = b.sea._kin(c.rng, _star)
	if what == "sea_guard":
		b.order(k, null, "gate")
	for i in 4000:
		b.tick(0.1)
		if what != "sea_guard":
			_star.wet.cold = minf(_star.wet.cold, 0.5)  # or the Coast Guard may be there before the picture
		var far := Sea.off(k, _star.pos)
		match what:
			"sea_boat":
				if o.state == "in" and Sea.off(k, o.pos) < 40:
					return
			"sea_swim":
				if o.t > 14:
					return
			"sea_land":
				if o.state == "ashore" and o.t > 0.5:
					return
			"sea_tow":
				if _star.state == "towed" and far < (13.0 if k == "ca" else 9.0) or _star.state == "ashore":
					return
			"sea_guard":
				if c.guard and c.guard.pos.distance_to(_star.pos) < 14:
					return
			_:
				if _star.state == "ashore" and _star.path.is_empty() and (_star.wet.tended > 1.0 or what != "sea_ashore"):
					return


## Puts you near them, u and v meters away and looking at them, turned by yaw and pitch.
func pose_shot(what: String, u: float, v: float, turn: float, tilt: float) -> void:
	if not what in ["sea_land", "sea_tow", "sea_ashore", "sea_talk", "sea_apart", "sea_decide"]:
		return
	await game._stand(game.here, _star.pos.x + u, _star.pos.y + v, 0, tilt)
	var to: Vector3 = game.world.at(_star.pos.x, _star.pos.y) - game.pos
	game.yaw = atan2(-to.x, -to.z)
	game.look = Vector2(game.yaw, game.pitch)
	game.last_look = game.look
	await game._frames(3)
	if not what in ["sea_land", "sea_tow", "sea_ashore"]:
		game.use()
	game.yaw += deg_to_rad(turn)
	if what in ["sea_land", "sea_tow", "sea_ashore"]:
		return
	await game._frames(2)
	game.choose(4)
	if what == "sea_talk":
		game.choose(5)
		return
	game.choose(8)
	for i in 900:
		if _star.wet.kin.apart:
			break
		game.sim.tick(0.1)
	for i in 900:  # until the child has walked over
		if beside.get(_star.id, Vector2.INF).distance_to(_star.wet.kin.spot) < 0.1:
			break
		await game._frames(2)
	game.chat.turn_to(1)
	game.choose(6)
	if what == "sea_decide":
		game.choose(5)
		game.chat.turn_to(0)
		game.choose(7)


## For --trace: the families from the sea, and where they are.
func trace() -> Array:
	var out := []
	for g: Border.Group in game.sim.areas[game.here].groups:
		if g.wet and g.wet.kin:
			var p := _chest(g) if g.state in ["swim", "towed"] else at(g.pos) + Vector3(0, 1.3, 0)
			out.append({"state": g.state, "odd": g.wet.kin.odd, "real": g.wet.kin.real, "apart": g.wet.kin.apart, "you": g.wet.by_you, "end": g.wet.kin.end,
				"x": snappedf(p.x, 0.01), "y": snappedf(p.y, 0.01), "z": snappedf(p.z, 0.01), "u": snappedf(g.wet.goal.x, 0.1), "v": snappedf(g.wet.goal.y, 0.1)})
	return out


## Part of --selftest: the sea as a player meets it.
func test(check: Callable, run: Callable) -> void:
	for k: String in Sea.COAST:
		await game.enter(k)
		run.call(40)
		stage("sea_swim", k)
		run.call(20)
		var kit: Dictionary = kits[k]
		check.call(kit.adrift.visible and absf(kit.adrift.position.y - level()) < 0.2, "%s: the boat floats" % k)
		check.call(game.folk.people.values().all(func(p: Person) -> bool: return p.tag.get("wet") == null or not p.tag.state in ["swim", "towed"] or _afloat_right(p)), "%s: swimmers have their heads just over the water" % k)
		check.call(tags().any(func(t: Array) -> bool: return t[1] == "Child in the water"), "%s: from above it says who is in the water" % k)
		# out to the water on your own feet
		if k == "fl":
			game.land(Vector2(20, 38))
			game.pos = game.world.at(32, 38)
			game.yaw = -PI / 2
			game.auto_move = Vector2(0, 1)
			run.call(140)
			game.auto_move = Vector2.ZERO
			var q: Vector2 = game.world.uv(game.pos)
			check.call(Sea.DOCK.has_point(q) and absf(game.pos.y - DOCK_Y) < 0.1, "fl: you can walk down to the dock and no farther (%.1f, height %.2f)" % [q.x, game.pos.y])
		else:
			var e := Sea.entry(k, _star.pos) - Sea.up(k) * 5.0
			game.land(e)
		game.sim.order(k, null, "gate")  # leave this one to you
		run.call(30)
		var g := _star
		g.state = "swim"
		g.wet.by = null
		g.pos = Sea.entry(k, game.world.uv(game.pos)) - Sea.up(k) * 13.0
		g.wet.goal = Sea.entry(k, g.pos)
		_look_to(_chest(g))
		run.call(1)
		_look_to(_chest(g))
		check.call(can_use() == "Throw a line", "%s: you can throw a line (%s, %.0f m)" % [k, can_use(), g.pos.distance_to(game.sim.player)])
		game.use()
		check.call(g.wet.by_you and g.state == "towed", "%s: and they hold on to it" % k)
		for i in 60:
			if g.state == "ashore":
				break
			run.call(10)
		check.call(g.state == "ashore", "%s: you bring them in (%s)" % [k, g.state])
		# and ask
		game.sim.order(k, null, "auto")
		stage("sea_talk", k)
		g = _star
		g.talking = true
		run.call(2)
		await game._stand(k, g.pos.x - 1.6, g.pos.y, 0, -4)
		game.pos = at(g.pos + Vector2(-1.6, 0))
		run.call(1)
		_look_to(game.folk.body_of(g).eyes())
		run.call(1)
		_look_to(game.folk.body_of(g).eyes())
		g.path.append(g.pos + Vector2(3, 0))
		check.call(can_use() == "", "%s: you let them walk up from the water first" % k)
		g.path.clear()
		check.call(can_use().begins_with("Talk to "), "%s: you can ask about the child (%s)" % [k, can_use()])
		game.use()
		for n in [4, 5, 7]:
			game.choose(n)
		check.call(g.wet.kin.asked.size() == 3 and game.hud.talk_box.visible, "%s: three questions, three answers" % k)
		game.choose(3)
		check.call(game.talk_with == g and not g.wet.kin.done, "%s: nobody is parted before the child was heard" % k)
		game.choose(8)
		check.call(g.wet.kin.want_apart and not g.wet.kin.apart, "%s: the child waits until an agent stands there" % k)
		for i in 400:
			if g.wet.kin.apart:
				break
			run.call(5)
		run.call(1)
		check.call(g.wet.kin.apart and not "Child:" in game.hud.talk_fact.text, "%s: then the child steps aside" % k)
		game.chat.turn_to(1)
		game.choose(4)
		check.call(g.wet.kin.heard.size() == 1 and "Child:" in game.hud.talk_fact.text, "%s: and answers for itself" % k)
		game.choose(1)
		run.call(5)
		check.call(g.wet.kin.done and game.talk_with == null and g.state == "caught", "%s: and your decision counts" % k)
		game.go_map()
		run.call(30)
	check.call(not "tx" in kits, "tx: nothing of the sea in El Paso")


func _look_to(p: Vector3) -> void:
	var d: Vector3 = p - game.cam.position
	game.yaw = atan2(-d.x, -d.z)
	game.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	game.look = Vector2(game.yaw, game.pitch)
	game.look_v = Vector2.ZERO
	game._camera(0.0)


func _afloat_right(p: Person) -> bool:
	var chin: float = CHIN.child if p.who.begins_with("child") else CHIN.adult
	var y := (p.transform * Vector3(0, chin, 0)).y - level()
	return y > -0.15 and y < 0.45
