class_name You
extends Node3D
## Your own body as the vest camera sees it: legs, chest and arms. The hands are placed in front of the camera.

## Where a hand goes for each gesture, for the right hand, as seen by the camera (right, up, back):
## place, finger direction, thumb direction, elbow direction, curl of thumb, index and the rest.
const POSE := {
	"ready": [Vector3(0.22, -0.25, -0.38), Vector3(-0.30, -0.05, -0.95), Vector3(-0.35, 0.93, 0.0), Vector3(0.8, -1, 0.3), Vector3(0.35, 0.42, 0.5)],
	"halt": [Vector3(0.17, -0.07, -0.50), Vector3(-0.05, 1, -0.12), Vector3(-1, 0, 0.1), Vector3(0.7, -1, 0), Vector3(0.25, 0.05, 0.07)],
	"point": [Vector3(0.15, -0.14, -0.52), Vector3(-0.12, 0.14, -1), Vector3(-0.85, 0.5, 0), Vector3(0.8, -1, 0.2), Vector3(0.8, 0.0, 0.95)],
	"beckon": [Vector3(0.18, -0.15, -0.44), Vector3(-0.25, 0.8, -0.5), Vector3(0.95, 0.2, -0.2), Vector3(0.8, -1, 0.2), Vector3(0.2, 0.25, 0.3)],
	"touch": [Vector3(0.13, -0.09, -0.56), Vector3(-0.40, -0.12, -0.9), Vector3(-0.9, 0.1, -0.2), Vector3(1, -0.2, 0.2), Vector3(0.2, 0.12, 0.3)],
	"spray": [Vector3(0.09, -0.10, -0.47), Vector3(-0.10, 0.05, -1), Vector3(-0.1, 1, 0), Vector3(0.9, -1, 0.2), Vector3(0.2, 0.75, 0.9)],
	"taser": [Vector3(0.05, -0.14, -0.45), Vector3(-0.06, 0.04, -1), Vector3(-0.1, 1, 0), Vector3(0.9, -1, 0.2), Vector3(0.5, 0.35, 0.95)],
	"brace": [Vector3(0.03, -0.20, -0.41), Vector3(-0.30, 0.25, -1), Vector3(-0.3, 1, 0), Vector3(0.9, -1, 0.2), Vector3(0.4, 0.7, 0.8)],
	"grab": [Vector3(0.17, -0.13, -0.60), Vector3(-0.18, 0.0, -1), Vector3(-0.75, 0.6, 0), Vector3(0.9, -0.8, 0.2), Vector3(0.5, 0.65, 0.75)],
	"hip": [Vector3(0.30, -0.56, -0.08), Vector3(0.05, -0.75, -0.6), Vector3(-0.3, 0.55, -0.7), Vector3(0.8, 0.1, 1.0), Vector3(0.45, 0.6, 0.7)],
	"carry": [Vector3(0.20, -0.21, -0.43), Vector3(-0.16, 0.10, -1), Vector3(-0.12, 1, 0), Vector3(0.9, -1, 0.2), Vector3(0.45, 0.62, 0.92)],
	"dangle": [Vector3(0.17, -0.12, -0.42), Vector3(-0.45, -0.15, -0.9), Vector3(-0.75, 0.6, 0.0), Vector3(0.9, -1, 0.2), Vector3(0.75, 0.85, 0.9)],
	"talk": [Vector3(0.11, -0.13, -0.27), Vector3(-0.75, 0.45, -0.35), Vector3(0.15, 0.95, 0.2), Vector3(0.9, -1, 0.1), Vector3(0.45, 0.62, 0.92)],
	"palm": [Vector3(0.19, -0.23, -0.43), Vector3(-0.15, 0.12, -1), Vector3(0.95, 0.15, -0.1), Vector3(0.9, -1, 0.2), Vector3(0.15, 0.18, 0.25)],
}

var game: Node3D
var body: Person
var right := "ready"
var left := "ready"
var right_t := 0.0
var left_t := 0.0
var _now := {}
var show_ := 1.0  # how far the resting hands are held up in view


func build(g: Node3D) -> void:
	game = g
	body = Person.new()
	add_child(body)
	body.setup("ortiz", false, "you")
	for mi in body.sk.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():  # so you never see through an open cuff or collar
			var m: StandardMaterial3D = mi.get_surface_override_material(i).duplicate()
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(i, m)
	# the headless body would cast a headless shadow, so a whole one casts it instead
	var whole: Node = load("res://models/people/ortiz.glb").instantiate()
	for mi in whole.find_children("*", "MeshInstance3D", true, false):
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh
		c.skin = mi.skin
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		body.sk.add_child(c)
		c.skeleton = NodePath("..")
	whole.free()


func do(hand: String, pose: String, sec: float) -> void:
	if hand == "right":
		right = pose
		right_t = sec
	else:
		left = pose
		left_t = sec


func tick(dt: float, crouched: float) -> void:
	var cam: Camera3D = game.cam
	var v: float = game.vel.length()
	var back := Vector3(sin(game.look.x), 0, cos(game.look.x))
	body.position = game.pos + back * (0.02 - 0.26 * crouched + 0.20 * smoothstep(0.55, 1.1, -game.look.y) * (1.0 - crouched))
	body.rotation.y = game.look.x
	if crouched > 0.35:
		body.play("crouch")
	elif v > 0.2:
		var clip := "jog" if v > 2.2 else "walk"
		body.play(clip, v / float(Person._speed[clip].speed))
	else:
		body.play("idle")
	right_t -= dt
	left_t -= dt
	if right_t <= 0:
		right = game.kit.rest_pose()
	if left_t <= 0:
		left = "ready"
	_hand(body.limbs.right, right, 1.0, dt, v)
	_hand(body.limbs.left, left, -1.0, dt, v)


func _hand(r: Limbs.Reach, pose: String, side: float, dt: float, v: float) -> void:
	var cam: Camera3D = game.cam
	var m := Vector3(side, 1, 1)
	var p: Array = POSE[pose]
	var k := "r" if side > 0 else "l"
	if not k in _now:
		_now[k] = p.duplicate()
	var n: Array = _now[k]
	var quick := 1.0 - exp(-dt * (9.0 if pose != "ready" else 5.0))
	for i in 5:
		n[i] = n[i].lerp(p[i], quick)
	var at: Vector3 = n[0]
	var curl: Vector3 = n[4]
	if pose == "ready":
		# the arms swing with the steps and hang back down when you stand still or look away
		var swing: float = sin(game.stride * PI) * side * clampf(v / 1.55, 0, 1.6)
		at += Vector3(-0.02 * absf(swing), 0.035 * swing, -0.10 * swing)
		show_ = lerpf(show_, 1.0 if v > 0.5 else 0.0, 1.0 - exp(-dt * 1.2))
		at.y -= (1.0 - show_) * 0.10
	elif pose == "beckon":
		var c := 0.5 + 0.5 * sin(game.clock * 9.0)
		curl = Vector3(0.2, 0.2 + 0.7 * c, 0.25 + 0.7 * c)
	r.w = 1.0
	r.at = cam.global_transform * (at * m)
	r.fingers = cam.global_basis * (n[1] * m)
	r.thumb = cam.global_basis * (n[2] * m)
	r.elbow = cam.global_basis * (n[3] * m)
	r.curl = curl
