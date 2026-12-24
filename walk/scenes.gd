class_name Scenes
extends Node3D
## How trouble at the line looks, and how you deal with it: the bodies in it, what is in their hands, spray and taser,
## the choices on the ground and the panel from above. The rules are in trouble.gd; nothing here decides anything.

## Bends joints on top of the captured move, before the hands reach (see limbs.gd).
class Bend extends SkeletonModifier3D:
	var lean := 0.0  # forward at the waist
	var hip := Vector2.ZERO  # left, right: thigh forward
	var knee := Vector2.ZERO
	var drop := 0.0  # meters the hips sink
	var shake := 0.0
	var goal := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
	var lie := 0.0  # 0 upright, 1 flat on the back
	var act := ""
	var since := 0.0
	var fresh := true
	var _ix := {}

	func _turn(sk: Skeleton3D, bone: String, angle: float) -> void:
		if absf(angle) < 0.002:
			return
		if not bone in _ix:
			_ix[bone] = sk.find_bone(bone)
		var g := sk.get_bone_global_pose(_ix[bone])
		g.basis = Basis(Vector3.RIGHT, angle) * g.basis
		sk.set_bone_global_pose(_ix[bone], g)

	func _process_modification_with_delta(_dt: float) -> void:
		var sk := get_skeleton()
		if drop > 0.002:
			var p := sk.find_bone("Pelvis")
			var g := sk.get_bone_global_pose(p)
			g.origin.y -= drop
			sk.set_bone_global_pose(p, g)
		var j := shake * sin(since * 71.0) * 0.06
		_turn(sk, "L Thigh", hip.x + j)
		_turn(sk, "R Thigh", hip.y - j)
		_turn(sk, "L Calf", -knee.x)
		_turn(sk, "R Calf", -knee.y)
		_turn(sk, "Spine1", -lean * 0.5 + j)
		_turn(sk, "Spine2", -lean * 0.5)


## What each act does to a body: lean, hips (left, right), knees (left, right), how far the hips sink, lying down.
const SHAPE := {
	"grapple": [0.42, 0.45, -0.35, 0.50, 0.25, 0.07, 0.0],
	"shoved": [-0.12, 0.35, -0.25, 0.35, 0.25, 0.04, 0.0],
	"floored": [0.55, 0.75, 0.35, 1.25, 0.55, 0.0, 1.0],
	"shocked": [0.10, 0.30, 0.12, 0.55, 0.25, 0.0, 1.0],
	"sit": [0.42, 2.20, 2.32, 1.72, 1.62, 0.79, 0.0],
	"held": [0.30, 0.06, -0.04, 0.12, 0.08, 0.01, 0.0],
	"sprayed": [0.75, 0.35, 0.15, 0.50, 0.40, 0.06, 0.0],
	"grab": [0.28, 0.40, -0.20, 0.35, 0.20, 0.04, 0.0],
	"hold": [0.12, 0.15, -0.10, 0.15, 0.10, 0.01, 0.0],
	"taser": [0.10, 0.22, -0.18, 0.22, 0.16, 0.02, 0.0],
	"spray": [0.08, 0.22, -0.18, 0.22, 0.16, 0.02, 0.0],
	"escort": [0.06, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"cuffed": [0.05, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	# sitting in a car, see traffic.gd: at the wheel, papers out of the window, an arm on the door, a passenger, and fainted
	"drive": [-0.20, 1.40, 1.36, 1.02, 0.80, 0.0, 0.0],
	"hand": [-0.12, 1.40, 1.36, 1.02, 0.80, 0.0, 0.0],
	"sill": [-0.16, 1.40, 1.36, 1.02, 0.80, 0.0, 0.0],
	"ride": [-0.20, 1.42, 1.40, 1.08, 1.02, 0.0, 0.0],
	"slump": [0.42, 1.40, 1.36, 1.02, 0.80, 0.0, 0.0],
	"behind": [0.10, 0.04, -0.03, 0.08, 0.06, 0.01, 0.0],
	"cuff": [0.20, 0.18, -0.12, 0.20, 0.14, 0.02, 0.0],
}
## The captured move underneath.
const CLIP := {"argue": "angry", "angry": "angry", "stand": "look", "talk": "talk", "hands": "listen"}
const WHO := {"mother": "WOMAN", "elder": "OLDER MAN", "youth": "YOUNG MAN", "worker": "WORKER"}
## What you say when you step in.
const YOU := {"ask": "What is going on here?", "leave": "It's fine. Carry on.", "talk": ["Easy. Look at me. Let's sort this out.", "Everybody take a step back. Talk to me."],
	"run": "Stop! Stay where you are!", "child": "Hey there. Are you looking for someone?", "grab": "That's enough. Hands behind your back.", "spray": "Back off! Pepper spray!", "taser": "Taser! Taser!",
	"line": "All right. Back to your place in line.", "process": "Go to the tent past the gate. They'll hear you there.", "back": "You are done here today. Turn around.", "jail": "You're being detained. Hands behind your back, please."}
const PRESS := {"ask_force": "Chief, we have the bodycam pictures. Why did that take so much force?", "ask_unsafe": "Chief, someone got hurt while your agents stood by. Why did nobody step in?",
	"ask_jail": "Chief, you kept someone in a cell for nothing. How did that happen?"}
const CLOUD := 26

var game: Node3D
var cells: Cells  # the jail
var frozen := false  # a staged picture holds still
var warm := false  # behind the loading screen, draw one of everything so nothing stops the game later
var menu := false  # the choices are open
var scene: Trouble.Scene  # what they are about
var wheel_on := false  # the wheel shows what to do here, not orders
var bent := {}  # Person -> Bend
var props := {}  # name -> MeshInstance3D
var puffs: MultiMesh
var cloud := {}  # the last spray: {"from", "to", "t", "hit"}
var wires: Array[MeshInstance3D] = []
var spark: MeshInstance3D
var zap := {}
var down := 0.0  # how far you are knocked down, 0 to 1
var layer_: CanvasLayer
var marks: Control
var haze: ColorRect
var box: PanelContainer
var box_title: Label
var box_text: Label
var box_rows: VBoxContainer
var _rows := []
var _asked_n := -1
var _said_n := 0
var _shot_n := 0
var _news_n := {}
var sign_at := Rect2()  # where the sign over the trouble is, seen from above
var _toast := ""
var _toast_left := 0.0
var _slow := 0.0
var _held := 0.0  # how far your hands have closed on someone


func build(g: Node3D) -> void:
	game = g
	cells = Cells.new()
	add_child(cells)
	cells.build(g)
	layer_ = CanvasLayer.new()
	layer_.layer = 2
	add_child(layer_)
	haze = ColorRect.new()
	haze.set_anchors_preset(Control.PRESET_FULL_RECT)
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haze.visible = false
	layer_.add_child(haze)
	marks = Control.new()
	marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer_.add_child(marks)
	marks.draw.connect(_draw_marks)
	box = game.desk._box(0.90)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.offset_right = -24
	box.offset_top = Desk.TOP + 64
	box.visible = false
	layer_.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	box.add_child(v)
	box_title = game.desk._title("", 17)
	v.add_child(box_title)
	box_text = game.hud.label(15)
	box_text.custom_minimum_size = Vector2(380, 0)
	box_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(box_text)
	box_rows = VBoxContainer.new()
	box_rows.add_theme_constant_override("separation", 3)
	v.add_child(box_rows)
	_props()


func reset() -> void:
	cells.reset()
	menu = false
	scene = null
	wheel_on = false
	_said_n = 0
	_shot_n = 0
	_news_n = {}
	_toast_left = 0.0
	cloud = {}
	zap = {}
	down = 0.0
	box.visible = false


func _mat(c: Color, bright := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	if bright:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


var _colors := {}


## One material for each color, for everything people hold.
func shared(c: Color) -> StandardMaterial3D:
	if not c in _colors:
		_colors[c] = _mat(c)
	return _colors[c]


func _box_mesh(name_: String, size: Vector3, c: Color, at := Vector3.ZERO, to: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = shared(c)
	mi.mesh = b
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if to:
		to.add_child(mi)
	else:
		add_child(mi)
		mi.visible = false
		props[name_] = mi
	return mi


func _tube(name_: String, r: float, h: float, c: Color, at := Vector3.ZERO, to: Node3D = null) -> MeshInstance3D:
	var mi := _box_mesh(name_, Vector3.ONE, c, at, to)
	var t := CylinderMesh.new()
	t.top_radius = r
	t.bottom_radius = r
	t.height = h
	t.radial_segments = 14
	t.rings = 1
	t.material = shared(c)
	mi.mesh = t
	return mi


## What the news asks about force. Words only, there is no recording.
static func press_lines() -> Dictionary:
	var out := {}
	for k: String in PRESS:
		out[k] = {"who": "reporter", "text": PRESS[k], "stream": hush(PRESS[k])}
	return out


## What people hold. Each hangs in the hand with -Z along the fingers and Y toward the thumb.
func _props() -> void:
	_box_mesh("phone", Vector3(0.012, 0.075, 0.155), Color(0.03, 0.03, 0.035))
	_box_mesh("", Vector3(0.002, 0.066, 0.140), Color(0.35, 0.55, 0.75), Vector3(0.0075, 0, 0), props.phone)
	var bottle := _tube("bottle", 0.034, 0.17, Color(0.55, 0.78, 0.92))
	_tube("", 0.016, 0.045, Color(0.16, 0.36, 0.72), Vector3(0, 0.105, 0), bottle)
	_tube("", 0.0345, 0.06, Color(0.93, 0.94, 0.95), Vector3(0, 0.01, 0), bottle)
	var knife := _box_mesh("knife", Vector3(0.016, 0.024, 0.105), Color(0.42, 0.10, 0.07))
	_box_mesh("", Vector3(0.017, 0.007, 0.085), Color(0.75, 0.77, 0.80), Vector3(0, 0.012, -0.004), knife)
	for who: String in ["a", "b"]:  # an agent's, and yours
		var can := _tube("spray_" + who, 0.019, 0.115, Color(0.045, 0.045, 0.05))
		_tube("", 0.0195, 0.022, Color(0.85, 0.16, 0.08), Vector3(0, 0.045, 0), can)
		_box_mesh("", Vector3(0.018, 0.018, 0.034), Color(0.07, 0.07, 0.075), Vector3(0, 0.068, -0.008), can)
		var gun := _box_mesh("taser_" + who, Vector3(0.030, 0.034, 0.140), Color(0.90, 0.70, 0.04))
		var dark := Color(0.05, 0.05, 0.055)
		_box_mesh("", Vector3(0.020, 0.012, 0.120), Color(0.90, 0.70, 0.04), Vector3(0, 0.021, -0.006), gun)
		_box_mesh("", Vector3(0.026, 0.100, 0.038), dark, Vector3(0, -0.058, 0.040), gun)  # the grip
		_box_mesh("", Vector3(0.034, 0.036, 0.034), dark, Vector3(0, 0, -0.084), gun)  # the cartridge
		_box_mesh("", Vector3(0.026, 0.030, 0.006), dark, Vector3(0, 0, 0.072), gun)  # the back, with a small green light
		_box_mesh("", Vector3(0.006, 0.006, 0.003), Color(0.2, 0.9, 0.35), Vector3(0, 0.006, 0.076), gun)
		for e: float in [-0.008, 0.008]:
			_box_mesh("", Vector3(0.004, 0.007, 0.010), dark, Vector3(e, 0.030, 0.045), gun)
	for i in 3:  # what drivers hold out of the window
		var card := _box_mesh("pass%d" % i, Vector3(0.006, 0.088, 0.125), Color(0.10, 0.17, 0.13))
		_box_mesh("", Vector3(0.002, 0.110, 0.165), Color(0.90, 0.88, 0.82), Vector3(-0.005, 0.004, -0.012), card)
	var sheets := _box_mesh("papers", Vector3(0.15, 0.002, 0.21), Color(0.93, 0.92, 0.87))
	for i in 3:
		_box_mesh("", Vector3(0.15, 0.002, 0.21), Color(0.90, 0.89, 0.84), [Vector3(0.5, 0.0, 0.3), Vector3(-0.35, 0.0, 0.55), Vector3(0.2, 0.0, -0.45)][i], sheets).rotation.y = i * 1.3

	var round_ := GradientTexture2D.new()
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	round_.width = 64
	round_.height = 64
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	round_.gradient = grad
	var m := _mat(Color.WHITE, true)
	m.albedo_texture = round_
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	var q := QuadMesh.new()
	q.material = m
	puffs = MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.use_colors = true
	puffs.mesh = q
	puffs.instance_count = CLOUD
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = puffs
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1000, 8000))
	mm.visible = false
	props["cloud"] = mm
	add_child(mm)
	for i in 2:
		var w := _tube("wire%d" % i, 0.0028, 1.0, Color(0.80, 0.86, 0.92))
		var wm: StandardMaterial3D = _mat(Color(0.80, 0.86, 0.92), true)
		wm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # an agent behind you may shoot past your ear
		wm.distance_fade_min_distance = 0.25
		wm.distance_fade_max_distance = 1.2
		(w.mesh as CylinderMesh).material = wm
		wires.append(w)
	spark = MeshInstance3D.new()
	var sq := QuadMesh.new()
	var sm: StandardMaterial3D = m.duplicate()
	sm.albedo_color = Color(0.65, 0.85, 1.0, 1.0)
	sm.vertex_color_use_as_albedo = false
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sq.material = sm
	spark.mesh = sq
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spark.visible = false
	add_child(spark)


# ---------------------------------------------------------------- bodies, called from folk.gd
## Where someone in a scene is and what they do: [place, facing, speed, move].
func pose(g: Border.Group, i: int, at: Vector2, fwd: Vector2) -> Array:
	var s: Trouble.Scene = game.sim.trouble.of(g)
	if not s:
		return [at, fwd, g.speed, ""]
	if Trouble.child(g):
		return [s.kid, s.kid_way, s.kid_speed, ""] if i == 1 and s.kid != Vector2.INF else [at, g.heading, g.speed, ""]
	return [g.pos, fwd, g.speed, clip(act_of(s, g))]


func act_of(s: Trouble.Scene, g: Border.Group) -> String:
	return s.act[s.who.find(g)]


func clip(act: String) -> String:
	return "crouch" if act == "crouch" else CLIP.get(act, "")


## The same for an agent: what they do with their body in a scene. Empty when they are not in one.
func agent_act(g: Border.Agent) -> String:
	if g.floored > 0:
		return g.busy if g.busy in ["sprayed", "shocked", "cuffed"] else "floored"
	if g.task == "jail" and g.target:
		if g.pos.distance_to(g.target.pos) > 1.1:
			return ""
		var h: Jail.Held = game.sim.trouble.jail.find(g.target)
		return "escort" if h and h.stage == "walk" else ("cuff" if h and h.on >= 0 and h.on < Jail.CUFF else "hold")
	return g.busy if g.task == "trouble" and g.speed < 0.5 else ""


## Bend a body into an act. Call it every frame the act lasts; it straightens by itself after.
func bend(p: Person, act: String, first: bool) -> void:
	var b: Bend = bent.get(p)
	if not b:
		b = p.sk.get_node_or_null("Bend")
		if not b:
			b = Bend.new()
			b.name = "Bend"
			p.sk.add_child(b)
			p.sk.move_child(b, 0)  # the hands reach from where the body has gone
		b.active = true
		bent[p] = b
	if first:
		b.set_meta("now", true)
	if b.act != act:
		b.act = act
		b.since = 0.0
	b.fresh = true


func _bodies(dt: float) -> void:
	for p: Person in bent.keys():
		var b: Bend = bent[p]
		if not b.fresh or not p.visible:
			b.act = ""
		b.fresh = false
		b.since += dt
		var want: Array = SHAPE.get(b.act, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		var k := 1.0 - exp(-dt * (7.0 if b.act else 4.0))
		if b.has_meta("now") or not p.visible:
			k = 1.0
			b.remove_meta("now")
		var falls: bool = b.act in ["floored", "shocked"]
		b.lean = lerpf(b.lean, want[0], k)
		b.hip = b.hip.lerp(Vector2(want[1], want[2]), k)
		b.knee = b.knee.lerp(Vector2(want[3], want[4]), k)
		b.drop = lerpf(b.drop, want[5], k)
		b.lie = 1.0 if k == 1.0 and falls else move_toward(b.lie, want[6] if b.act != "shocked" or b.since > 0.35 else 0.0, dt * (2.4 if falls else 0.9))
		if k == 1.0 and not falls:
			b.lie = 0.0
		b.shake = 1.0 if b.act == "shocked" and b.since < 1.8 else 0.0
		var body: Node3D = p.get_child(0)
		var tip := smoothstep(0.0, 1.0, b.lie) if not falls else b.lie * b.lie
		# flat on the back, the middle of the body where the person stands
		body.transform = Transform3D(Basis(Vector3.RIGHT, tip * 1.50), Vector3(0, 0.13 * tip, -0.80 * tip))
		_hands(p, b, dt)
		if not b.act and b.lie <= 0.0 and absf(b.lean) + b.hip.length() + b.drop < 0.02 and p.limbs.left.w <= 0.0 and p.limbs.right.w <= 0.0:
			b.active = false
			body.transform = Transform3D.IDENTITY
			bent.erase(p)


## The person this one is busy with.
func _other(p: Person) -> Person:
	if p.tag is Border.Agent and p.tag.task == "jail":
		return game.folk.body_of(p.tag.target) if p.tag.target else null
	var s: Trouble.Scene = game.sim.trouble.scenes.get(game.here)
	if not s:
		return null
	if p.tag is Border.Agent:
		var i := s.hold if s.hold >= 0 else int(s.doing.get("i", 0))
		return game.folk.body_of(s.who[i]) if i < s.who.size() else null
	if s.kind == "shove" and s.victim:
		return game.folk.body_of(s.victim)
	for g in s.who:
		if g != p.tag:
			return game.folk.body_of(g)
	return null


func _hands(p: Person, b: Bend, dt: float) -> void:
	var l := p.limbs.left
	var r := p.limbs.right
	var lw := 0.0
	var rw := 0.0
	var o := _other(p)
	var t := b.since
	# places on this body, a little ahead of the chest and so on; x is to its right
	var on := func(x: float, y: float, ahead: float) -> Vector3: return p.global_transform * Vector3(x, y, -ahead)
	var way := func(x: float, y: float, ahead: float) -> Vector3: return p.global_basis * Vector3(x, y, -ahead)
	match b.act:
		"grapple", "grab":
			if o:
				lw = 1.0
				rw = 1.0
				var a: float = 0.05 * sin(t * 3.1)
				var to := (o.position - p.position).normalized()
				for q: Array in [[l, -0.19], [r, 0.19]]:
					var h: Limbs.Reach = q[0]
					h.at = o.position + p.global_basis * Vector3(q[1], (1.30 if q[1] > 0 else 1.16) + a * signf(q[1]), 0) - to * 0.17
					h.fingers = (to + Vector3(0, 0.25, 0)).normalized()
					h.thumb = way.call(-signf(q[1]) * 0.6, 0.8, 0)
					h.elbow = way.call(signf(q[1]) * 1.0, -0.6, 0)
					h.curl = Vector3(0.5, 0.7, 0.8)
		"shoved":
			lw = 1.0
			rw = 1.0
			for q: Array in [[l, -1.0], [r, 1.0]]:
				var h: Limbs.Reach = q[0]
				h.at = on.call(q[1] * 0.20, 1.24, 0.30)
				h.fingers = way.call(-q[1] * 0.15, 1.0, 0.15)
				h.thumb = way.call(-q[1], 0.1, 0.0)
				h.elbow = way.call(q[1], -1.0, 0)
				h.curl = Vector3(0.2, 0.15, 0.2)
		"hold", "escort":
			if o:
				lw = 1.0
				rw = 1.0
				for q: Array in [[l, -0.23, 1.22], [r, 0.10, 1.02]]:
					var h: Limbs.Reach = q[0]
					h.at = o.global_transform * Vector3(q[1], q[2], 0.17)
					h.fingers = way.call(0.0, 0.1, 1.0)
					h.thumb = way.call(-signf(q[1]) * 0.7, 0.7, 0)
					h.elbow = way.call(signf(q[1]), -1.0, 0)
					h.curl = Vector3(0.7, 0.8, 0.9)
		"cuff":  # one wrist and then the other, as in kit.gd
			if o:
				lw = 1.0
				rw = 1.0
				var h: Jail.Held = game.sim.trouble.jail.find(o.tag)
				var at := Kit.wrist(o, "R" if not h or h.on < 1.2 else "L")
				var to: Vector3 = p.global_basis * Vector3(0, 0, -1)
				var side: Vector3 = p.global_basis.x
				r.at = at - to * (0.14 + 0.04 * absf(sin(t * 2.6))) + side * 0.035 + Vector3(0, 0.02, 0)
				r.fingers = to - side * 0.2 + Vector3(0, -0.2, 0)
				r.thumb = Vector3.UP - side * 0.4
				l.at = at - to * 0.12 - side * 0.07 + Vector3(0, 0.10, 0)
				l.fingers = to + side * 0.3 + Vector3(0, -0.3, 0)
				l.thumb = Vector3.UP + side * 0.5
				for q: Array in [[l, -1.0], [r, 1.0]]:
					q[0].elbow = way.call(q[1], -0.7, 0)
					q[0].curl = Vector3(0.45, 0.62, 0.72)
		"held", "cuffed", "behind":
			lw = 1.0
			rw = 1.0
			for q: Array in [[l, -1.0], [r, 1.0]]:
				var h: Limbs.Reach = q[0]
				h.at = on.call(q[1] * 0.07, 0.99 + q[1] * 0.025, -0.21)
				h.fingers = way.call(-q[1] * 0.8, -0.55, 0.0)
				h.thumb = way.call(0.0, 0.5, -0.4)
				h.elbow = way.call(q[1] * 0.9, 0.1, -0.8)
				h.curl = Vector3(0.4, 0.5, 0.6)
		"sprayed":
			lw = 1.0
			rw = 1.0
			var head := p.sk.global_transform * p.sk.get_bone_global_pose(p.sk.find_bone("Head")).origin
			for q: Array in [[l, -1.0], [r, 1.0]]:  # the head has gone forward and down with the waist
				var h: Limbs.Reach = q[0]
				h.at = head + way.call(q[1] * 0.085, -0.20 + 0.012 * sin(t * 9.0 + q[1]), 0.36)
				h.fingers = way.call(-q[1] * 0.45, 1.0, -0.15)
				h.thumb = way.call(q[1] * 0.4, 0.2, -1.0)
				h.elbow = way.call(q[1] * 1.0, -0.8, 0.3)
				h.curl = Vector3(0.2, 0.3, 0.35)
		"floored", "shocked":
			lw = clampf(b.lie * 1.4 - 0.4, 0.0, 1.0)
			rw = lw
			var stiff: float = 0.03 * sin(t * 60.0) * b.shake
			for q: Array in [[l, -1.0], [r, 1.0]]:
				var h: Limbs.Reach = q[0]
				# one hand on the ground, the other over the chest
				var flat: bool = b.act == "shocked" or q[1] < 0
				h.at = on.call(q[1] * (0.44 if flat else 0.10), 0.09 if flat else 0.40, -0.10 if flat else -0.32) + Vector3(0, stiff, 0)
				h.fingers = way.call(q[1] * 0.5, 0.0, 0.8) if flat else way.call(-0.9, 0.1, 0.3)
				h.thumb = way.call(-q[1] * 0.8, 0.0, 0.5) if flat else way.call(0.2, 0.3, -1.0)
				h.elbow = way.call(q[1], 0.15, 0)
				h.curl = Vector3(0.4, 0.5, 0.55)
		"sit":
			lw = 1.0
			rw = 1.0
			for q: Array in [[l, -1.0], [r, 1.0]]:
				var h: Limbs.Reach = q[0]
				h.at = on.call(q[1] * 0.07, 0.42 + q[1] * 0.02, 0.44)
				h.fingers = way.call(-q[1] * 1.0, -0.25, 0.25)
				h.thumb = way.call(0.0, 0.9, -0.4)
				h.elbow = way.call(q[1], -0.4, -0.2)
				h.curl = Vector3(0.3, 0.45, 0.5)
		"drive", "hand", "sill":
			lw = 1.0
			rw = 1.0
			var hips: float = p.get_meta("hips", 0.9)
			for q: Array in [[l, -1.0], [r, 1.0]]:
				var h: Limbs.Reach = q[0]
				h.at = on.call(q[1] * 0.205, hips + 0.375, 0.375)
				h.fingers = way.call(-q[1] * 0.30, 0.45, 0.85)
				h.thumb = way.call(-q[1] * 0.75, 0.55, 0.0)
				h.elbow = way.call(q[1] * 0.55, -1.0, 0)
				h.curl = Vector3(0.55, 0.85, 0.9)
			if b.act != "drive":
				var door: float = p.get_meta("door", 0.55)
				var sill: float = p.get_meta("sill", 1.35)
				if b.act == "hand":
					l.at = on.call(-door - 0.13, sill + 0.13, 0.17)
					l.fingers = way.call(-0.95, 0.28, 0.20)
					l.thumb = way.call(0.15, 0.6, 0.8)
					l.elbow = way.call(-0.2, -1.0, -0.3)
					l.curl = Vector3(0.55, 0.45, 0.6)
					for i in 3:
						if not props["pass%d" % i].visible:
							_hold("pass%d" % i, p, l, Vector3(0.150, 0.0, 0.020))
							break
				else:
					l.at = on.call(-door + 0.03, sill + 0.055, 0.30)
					l.fingers = way.call(0.25, -0.12, 1.0)
					l.thumb = way.call(0.9, 0.35, 0.0)
					l.elbow = way.call(-0.9, -0.1, -0.6)
					l.curl = Vector3(0.3, 0.35, 0.4)
		"ride", "slump":
			lw = 1.0
			rw = 1.0
			var hips: float = p.get_meta("hips", 0.9)
			var k: float = hips / 0.9
			for q: Array in [[l, -1.0], [r, 1.0]]:
				var h: Limbs.Reach = q[0]
				h.at = on.call(q[1] * 0.12 * k, hips + 0.14 * k, 0.24 * k)
				h.fingers = way.call(-q[1] * 0.55, -0.10, 0.8)
				h.thumb = way.call(-q[1] * 0.7, 0.4, 0.0)
				h.elbow = way.call(q[1] * 0.8, -0.8, -0.2)
				h.curl = Vector3(0.25, 0.3, 0.35)
		"film":
			rw = 1.0
			r.at = on.call(0.09, 1.52, 0.42)
			r.fingers = way.call(-0.25, 0.9, 0.25)
			r.thumb = way.call(-0.9, -0.25, 0.1)
			r.elbow = way.call(0.7, -1.0, 0)
			r.curl = Vector3(0.35, 0.45, 0.5)
			_hold("phone", p, r, Vector3(0.095, 0.0, 0.034))
		"thing":
			rw = 1.0
			r.at = on.call(0.30, 0.98, 0.20)
			r.fingers = way.call(0.05, -0.25, 1.0)
			r.thumb = way.call(-0.15, 1.0, 0.25)
			r.elbow = way.call(0.5, -0.4, -1.0)
			r.curl = Vector3(0.6, 0.75, 0.8)
			var s: Trouble.Scene = game.sim.trouble.scenes.get(game.here)
			if s and s.fine:
				_hold("bottle", p, r, Vector3(0.080, 0.035, 0.045))
			else:
				_hold("knife", p, r, Vector3(0.10, 0.02, 0.034))
		"point":
			if o:
				rw = 1.0
				var to: Vector3 = (o.position + Vector3(0, 1.15, 0) - on.call(0.2, 1.42, 0)).normalized()
				r.at = on.call(0.2, 1.42, 0) + to * 0.52
				r.fingers = to
				r.thumb = way.call(-0.6, 0.8, 0)
				r.elbow = way.call(0.6, -1.0, 0)
				r.curl = Vector3(0.8, 0.0, 0.95)
		"hands":  # open and in sight
			lw = 0.9
			rw = 0.9
			for q: Array in [[l, -1.0], [r, 1.0]]:
				var h: Limbs.Reach = q[0]
				h.at = on.call(q[1] * 0.27, 1.20, 0.28)
				h.fingers = way.call(q[1] * 0.15, 1.0, 0.2)
				h.thumb = way.call(-q[1], 0.15, 0.0)
				h.elbow = way.call(q[1] * 0.6, -1.0, 0)
				h.curl = Vector3(0.15, 0.12, 0.18)
		"spray", "taser":
			if o:
				rw = 1.0
				var from: Vector3 = on.call(0.16, 1.40, 0)
				var to := (o.position + Vector3(0, 1.45 if b.act == "spray" else 1.15, 0) - from).normalized()
				r.at = from + to * 0.50
				r.fingers = to
				r.thumb = Vector3.UP
				r.elbow = way.call(0.7, -1.0, 0)
				r.curl = Vector3(0.4, 0.6, 0.95)
				var up := smoothstep(0.12, 0.45, t)  # from the belt first
				r.at = _belt_spot(p).lerp(r.at, up)
				r.fingers = way.call(0.0, -0.9, 0.35).lerp(r.fingers, up)
				b.set_meta("out", [b.act + "_a", game.clock])
				if b.act == "taser":
					lw = 1.0
					l.at = r.at + way.call(-0.055, -0.05, -0.05)
					l.fingers = (to + way.call(0.35, 0.2, 0)).normalized()
					l.thumb = Vector3.UP
					l.elbow = way.call(-0.7, -1.0, 0)
					l.curl = Vector3(0.4, 0.7, 0.8)
				if t > 0.12:
					_grip(b.act + "_a", p)
		"":
			var out: Array = b.get_meta("out", ["", -9.0])
			var gone: float = game.clock - out[1]
			if gone < 0.55 and r.w > 0.3:  # and back to the belt
				rw = 1.0
				r.at = r.at.lerp(_belt_spot(p), 1.0 - exp(-dt * 9.0))
				r.fingers = r.fingers.lerp(way.call(0.0, -0.9, 0.35), 1.0 - exp(-dt * 9.0))
				_grip(out[0], p)
	l.w = move_toward(l.w, lw, dt * 4.0)
	r.w = move_toward(r.w, rw, dt * 4.0)


## Where an agent's belt is, on the right hip.
func _belt_spot(p: Person) -> Vector3:
	return p.global_transform * Vector3(0.24, 0.95, -0.02)


## Puts a thing into a hand that has reached its place. An arm can be too short for where the hand should go,
## so the thing follows the wrist itself. in_ is how far it sits from the wrist: along the fingers, toward the thumb, into the palm.
func _hold(name_: String, p: Person, r: Limbs.Reach, in_: Vector3) -> void:
	if r.w < 0.75:
		return
	var left := r == p.limbs.left
	var wrist: BoneAttachment3D = p.sk.get_node_or_null("WristL" if left else "Wrist")
	if not wrist:
		wrist = BoneAttachment3D.new()
		wrist.name = "WristL" if left else "Wrist"
		p.sk.add_child(wrist)
		wrist.bone_name = "L Hand" if left else "R Hand"
		return  # it finds its place with the next frame
	var f := r.fingers.normalized()
	var t := (r.thumb - f * r.thumb.dot(f)).normalized()
	var across := t.cross(-f)
	var pr: Node3D = props[name_]
	pr.visible = true
	pr.global_transform = Transform3D(Basis(across, t, -f), wrist.global_position + f * in_.x + t * in_.y - across * in_.z * (-1.0 if left else 1.0))


func _grip(name_: String, p: Person) -> void:
	_hold(name_, p, p.limbs.right, {"spray": Vector3(0.080, 0.020, 0.036), "torch": Vector3(0.10, 0.012, 0.034), "water": Vector3(0.080, 0.035, 0.045), "radio": Vector3(0.080, 0.030, 0.040)}.get(name_.get_slice("_", 0), Vector3(0.095, 0.050, 0.034)))


# ---------------------------------------------------------------- every frame
func tick(dt: float) -> void:
	for k in props:
		props[k].visible = warm
	cells.tick(dt)
	if warm:
		var at: Vector3 = game.cam.position - game.cam.global_basis.z * 3.0
		for k in props:
			if k != "cloud":
				props[k].position = at
		for i in CLOUD:
			puffs.set_instance_transform(i, Transform3D(Basis(), at))
			puffs.set_instance_color(i, Color(1, 1, 1, 0.5))
		spark.visible = true
		spark.position = at
		return
	_bodies(dt)
	var t: Trouble = game.sim.trouble
	var s: Trouble.Scene = t.here(game.here) if game.here else null
	if s and s.said and s.said.n > _said_n:
		_said_n = s.said.n
		_speak(s)
	if s and s.shot and s.shot.n > _shot_n:
		_shot_n = s.shot.n
		_fire(s)
	for k: String in t.news:
		if t.news[k].n > _news_n.get(k, 0):
			_news_n[k] = t.news[k].n
			if k == game.here and game.mode != "map":
				_toast = t.news[k].text
				_toast_left = 7.0
				if game.mode == "ground":
					game.hud.note(_toast)
	_toast_left -= dt
	_things(dt, s)
	_you(dt, s)
	if menu:
		var far := 16.0 if s and (s.kind == "child" or "run" in s.act) else 10.5
		if s != scene or game.mode != "ground" or t.you_down > 0 or not _near(s, far):
			shut()
		else:
			_show()
	marks.visible = game.mode != "map" and not game.zooming
	marks.queue_redraw()
	_slow -= dt
	if _slow <= 0:
		_slow = 0.15
		_panel(s)


func _near(s: Trouble.Scene, far: float) -> bool:
	return s != null and game.sim.player.distance_to(s.middle()) < far


## Someone in it says a line: words on the screen, a moving mouth.
func _speak(s: Trouble.Scene) -> void:
	if s.said.i >= s.who.size():
		return
	var p: Person = game.folk.body_of(s.who[s.said.i])
	if game.mode == "ground":
		if game.sim.player.distance_to(s.middle()) < 18.0:
			tell(WHO.get(s.who[s.said.i].looks[0], ""), s.said.text)
			if p:
				game.voices.say(p, Voices.of(s.who[s.said.i], 0), s.said.text)


func tell(who: String, text: String) -> void:
	if not who:
		game.voices.you(text)
	game.hud.note_text.text = "%s: %s" % [who, text] if who else text
	game.hud.note_box.reset_size()
	game.hud.note_left = 1.8 + text.length() * 0.05


## A silent sound as long as the words, so mouths and captions keep time without a recording.
static func hush(text: String) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = 8000
	var b := PackedByteArray()
	b.resize(int((0.6 + text.length() * 0.055) * 8000))
	w.data = b
	return w


func _fire(s: Trouble.Scene) -> void:
	var o: Person = game.folk.body_of(s.who[s.shot.i]) if s.shot.i < s.who.size() else null
	if not o:
		return
	var p: Person = game.folk.body_of(s.shot.by) if s.shot.by else null
	if p or not s.shot.by:
		shoot(s.shot.how, p, o, s.shot.hit)


## The spray or the wires, from someone's right hand to someone else. by is null for yourself.
func shoot(how: String, by: Person, o: Person, hit: bool) -> void:
	var from: Vector3
	if by:
		var p := by
		from = p.limbs.right.at + p.limbs.right.fingers * 0.12
	else:
		from = game.you.body.limbs.right.at - game.cam.global_basis.z * 0.14
	var to := o.position + Vector3(0, 1.52, 0)
	match how:
		"spray":
			cloud = {"from": from, "to": to, "t": 0.0, "hit": hit}
		"taser":
			zap = {"from": from, "who": o, "t": 0.0, "hit": hit, "by": by, "miss": o.position + o.global_basis.x * 0.5 + Vector3(0, 0.3, 0)}


func _things(dt: float, s: Trouble.Scene) -> void:
	# loose papers, around whoever chases them
	if s and s.kind == "run" and s.fine and s.who:
		var pr: Node3D = props.papers
		pr.visible = true
		var q: Vector2 = s.who[0].pos + s.who[0].heading * (1.0 + 0.5 * sin(game.clock * 2.0))
		var lift: float = 0.22 + 0.2 * sin(game.clock * 3.3) if s.act[0] == "run" else 0.02
		pr.position = game.world.at(q.x, q.y) + Vector3(0, lift, 0)
		pr.rotation = Vector3(0.5 * sin(game.clock * 4.0), game.clock * 1.5, 0.5 * cos(game.clock * 3.0)) if s.act[0] == "run" else Vector3(0, 0.6, 0)
	if cloud:
		cloud.t += dt
		if cloud.t > 2.6:
			cloud = {}
		else:
			props.cloud.visible = true
			var wind: Vector3 = Vector3(0.35, 0.05, 0.25) if cloud.hit else (cloud.from - cloud.to).normalized() * 0.9
			for i in CLOUD:
				var born := i * 0.022
				var age: float = cloud.t - born
				var u := fposmod(i * 0.618, 1.0)
				var far := 1.0 - exp(-maxf(age, 0.0) * 6.0)
				var off := Vector3(sin(i * 2.4), cos(i * 1.7), sin(i * 3.9 + 1.0)) * (0.03 + 0.26 * far * (0.4 + 0.6 * u))
				var at: Vector3 = cloud.from.lerp(cloud.to, far * (0.72 + 0.38 * u)) + off + wind * maxf(age, 0.0) * 0.6
				var size: float = (0.05 + 0.50 * far + 0.18 * maxf(age, 0.0)) if age > 0 else 0.0
				puffs.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * maxf(size, 0.001)), at))
				puffs.set_instance_color(i, Color(0.98, 0.80, 0.55, 0.40 * clampf(age * 12.0, 0.0, 1.0) * (1.0 - smoothstep(0.8, 1.9, age))))
	spark.visible = false
	if zap:
		zap.t += dt
		var o: Person = zap.who
		if zap.t > 2.4 or not o.visible:
			zap = {}
		else:
			var chest: Vector3 = o.sk.global_transform * o.sk.get_bone_global_pose(o.sk.find_bone("Spine2")).origin
			var from: Vector3 = zap.from
			if zap.by == null:
				from = game.you.body.limbs.right.at - game.cam.global_basis.z * 0.20 + game.cam.global_basis.y * 0.05
			for i in 2:
				var to: Vector3 = (chest + (from - chest).normalized() * 0.13 + Vector3(0, 0.10 - 0.22 * i, 0)) if zap.hit else zap.miss + Vector3(0, 0, 0.3 * i)
				to = from.lerp(to, clampf(zap.t * 14.0, 0.02, 1.0))
				var d := to - from
				wires[i].visible = true
				wires[i].global_transform = Transform3D(Limbs.arc(Vector3.UP, d) * Basis.from_scale(Vector3(1, d.length(), 1)), from + d / 2)
			spark.visible = zap.hit and zap.t > 0.07 and zap.t < 1.8 and fmod(zap.t, 0.09) < 0.055
			spark.position = chest + (from - chest).normalized() * 0.17 + Vector3(0, 0.10 - 0.22 * (int(zap.t * 23.0) % 2), 0)
			spark.scale = Vector3.ONE * (0.16 + 0.12 * absf(sin(zap.t * 57.0)))


## What happens to you: the thing in your hand, being knocked over, spray in your eyes.
func _you(dt: float, s: Trouble.Scene) -> void:
	var t: Trouble = game.sim.trouble
	down = move_toward(down, 1.0 if t.you_down > 0.7 else 0.0, dt * (4.5 if t.you_down > 0.7 else 1.5))
	haze.visible = game.mode == "ground" and t.you_blind > 0
	if haze.visible:
		haze.color = Color(0.86, 0.52, 0.24, clampf(t.you_blind * 0.5, 0.0, 0.80) * (0.88 + 0.12 * sin(game.clock * 13.0)))
	if game.mode != "ground":
		return
	var you: You = game.you
	if s and s.stage == "held" and s.by == null and s.hold >= 0 and s.act[s.hold] == "held" and _near(s, 1.9):
		you.do("right", "grab", 0.2)
		you.do("left", "grab", 0.2)
		var o: Person = game.folk.body_of(s.who[s.hold])
		if o:  # your hands on his arms
			for q: Array in [[you.body.limbs.left, -0.25, 1.14], [you.body.limbs.right, 0.25, 1.14]]:
				var h: Limbs.Reach = q[0]
				var at := o.global_transform * Vector3(q[1], q[2], 0.10)
				if at.distance_to(game.cam.position) < 0.95:
					_held = minf(1.0, _held + dt * 2.0)
					h.at = h.at.lerp(at, smoothstep(0.0, 1.0, _held))
	else:
		_held = 0.0


## Being knocked down, on top of where the vest camera is. Called after the camera has been placed.
func shake(cam: Camera3D) -> void:
	if down <= 0.0:
		return
	var k := smoothstep(0.0, 1.0, down)
	cam.position.y -= 0.95 * k
	cam.basis = cam.basis * Basis.from_euler(Vector3(0.42 * k, 0.0, 0.50 * k))


# ---------------------------------------------------------------- on the ground
## The person in a scene you are looking at, as [scene, index, body]. Empty when there is none.
func aimed() -> Array:
	var s: Trouble.Scene = game.sim.trouble.here(game.here)
	if not s or game.sim.trouble.you_down > 0 or not _near(s, 14.0 if s.kind == "child" or "run" in s.act else 9.0):
		return []
	var best := []
	var top := 0.0
	for i in s.who.size():
		for part in s.who[i].looks.size():
			var p: Person = game.folk.people.get("g%d_%d" % [s.who[i].id, part])
			if not p:
				continue
			var up := 0.35 if s.act[i] in ["floored", "shocked"] else (0.7 if s.act[i] in ["sit", "crouch"] or part == 1 else 1.3)
			var d: Vector3 = p.position + Vector3(0, up, 0) - game.cam.position
			var f: float = d.normalized().dot(-game.cam.basis.z)
			if f > (0.80 if d.length() < 3.0 else 0.93) and f > top:
				best = [s, i, p]
				top = f
	return best


## E. True when it was about a scene.
func use() -> bool:
	if menu:
		shut()
		return true
	var q := aimed()
	if cells.menu or not q:
		return cells.use()
	scene = q[0]
	menu = true
	scene.yours = maxf(scene.yours, 12.0)
	_rows = []
	_show()
	return true


func shut() -> void:
	cells.shut()
	if menu:
		menu = false
		_rows = []
		game.hud.choices("", [])


## What can be done now, in the order of the keys: [key, what, words, can it be done].
func options(s: Trouble.Scene, i: int) -> Array:
	var t: Trouble = game.sim.trouble
	if s.stage == "held":
		return [["1", "line", "Back in line", true], ["2", "process", "Send to processing", true], ["3", "back", "Turn them back", true], ["4", "jail"] + _jail_row(s)]
	var kid := Trouble.child(s.who[i])
	var out := [["1", "ask", "Ask what is behind it" if s.asked else "Ask what is going on", not s.heard], ["2", "leave", "It's fine, leave them be", true]]
	for how: String in (["talk"] if kid else Trouble.HOW.keys()):
		var no := t.why_not(game.sim, s, how, i)
		var c := t.chance(game.sim, s, how, i)
		if s.fine:  # what you see must not give it away
			c = 0.7
		out.append([str(out.size() + 1), how, ("Kneel down and talk" if kid else Trouble.HOW[how].name) + (": " + no.to_lower() if no and no != "Wait" else ("" if kid else [": long shot", ": could work", ": good odds"][0 if c < 0.4 else (1 if c < 0.68 else 2)])), no == ""])
	return out


## Handcuffs, or why not: [words, can it be done].
func _jail_row(s: Trouble.Scene, above := false) -> Array:
	var t: Trouble = game.sim.trouble
	var no := t.jail.why_not(game.sim, s.area, s.who[s.hold], s.by, t.reason(s), above)
	return ["Handcuffs, and to jail" + (": " + no.to_lower() if no else " for " + Jail.WHY[t.reason(s)]), no == ""]


func facts(s: Trouble.Scene) -> String:
	var f := s.title() + "."
	if s.title().ends_with("!"):
		f = s.title()
	if s.heat == 3:
		f += "\nSomeone is on the ground."
	f += "\nYou see: " + s.info().see if s.seen else "\nLook closer, or ask."
	if s.asked:
		f += "\nThey say: " + s.info().say + (" " + s.more()[0] if s.heard else "")
	if s.who.any(func(g: Border.Group) -> bool: return Trouble.child(g)):
		f += "\nNever use force on a child."
	if s.stage == "held":
		f = {"held": "You have them. What now?" if s.by == null else s.by.name + " has them. What now?", "hands": "They have calmed down. What now?"}.get(s.act[s.hold], "They are not fighting anymore. What now?")
		if s.asked or s.seen:
			f += "\n" + s.info().see
	return f


func _target() -> int:
	if scene.stage == "held":
		return scene.hold
	var q := aimed()
	if q:
		_asked_n = q[1]
	return clampi(_asked_n, 0, scene.who.size() - 1)


func _show() -> void:
	var o := options(scene, _target())
	var now := [facts(scene)] + o
	if now == _rows:
		return
	_rows = now
	var list := o.map(func(q: Array) -> Array: return [q[0], q[2]])
	game.hud.choices(now[0], list + [["E", "Leave it to your agents"]])
	for i in o.size():  # what cannot be done now stays in its place, but pale
		if not o[i][3]:
			var c: Array = game.hud.talk_rows.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
			c[i].modulate.a = 0.45


## A number key. True when the choices here are open.
func choose(n: int) -> bool:
	if cells.choose(n):
		return true
	if not menu:
		return false
	var o := options(scene, _target())
	if n >= 1 and n <= o.size() and o[n - 1][3]:
		go(o[n - 1][1])
	return true


## You do it.
func go(what: String) -> void:
	var t: Trouble = game.sim.trouble
	var s := scene
	var i := _target()
	var you: You = game.you
	var line: Variant = YOU["child" if what == "talk" and s.kind == "child" else ("run" if what == "talk" and s.act[i] == "run" else what)]
	match what:
		"ask":
			you.do("right", "palm", 1.6)
			tell("", line)
			game.after(1.3, func() -> void: t.ask(game.sim, s))
		"leave":
			you.do("right", "beckon", 1.4)
			tell("", line)
			shut()
			t.leave(game.sim, s)
		"line", "process", "back":
			you.do("right", {"line": "point", "process": "point", "back": "halt"}[what], 2.0)
			tell("", line)
			shut()
			t.decide(game.sim, s, what)
		"jail" when s.by == null and s.act[s.hold] == "held":  # you have them, so you put the handcuffs on
			tell("", line)
			shut()
			game.sim.force.cuff_held(s, s.hold)
		"jail":
			you.do("right", "grab", 1.4)
			you.do("left", "grab", 1.4)
			tell("", line)
			shut()
			t.decide(game.sim, s, what)
		_:
			if t.act(game.sim, s, what, i):
				return
			tell("", line[t._n % 2] if line is Array else line)
			match what:
				"talk":
					you.do("right", "halt", 3.0)
				"grab":
					you.do("right", "grab", 1.6)
					you.do("left", "grab", 1.6)
				"spray":
					you.do("right", "spray", 2.2)
				"taser":
					you.do("right", "taser", 3.0)
					you.do("left", "brace", 3.0)


## The wheel (Q) over someone in a scene shows the same choices in a circle.
func wheel_open() -> bool:
	var q := aimed()
	wheel_on = not q.is_empty()
	if wheel_on:
		scene = q[0]
		scene.yours = maxf(scene.yours, 10.0)
	return wheel_on


func wheel_list() -> Array:
	return options(scene, _target()) if wheel_on and scene and scene.stage != "done" else []


func wheel_pick(i: int) -> void:
	var o := wheel_list()
	wheel_on = false
	if i >= 0 and i < o.size() and o[i][3]:
		go(o[i][1])


# ---------------------------------------------------------------- from above
func _panel(s: Trouble.Scene) -> void:
	var up: bool = game.mode == "area" and not game.zooming and not game.desk.rules_box.visible and not game.desk.capital.visible
	box.visible = up and (s != null or _toast_left > 0 or cells.open)
	if not box.visible:
		return
	var text := ""
	var rows := []
	if cells.open:
		box_title.text = cells.title()
		text = cells.text()
		rows = cells.rows_above()
	elif not s:
		box_title.text = "It is over"
		text = _toast
	else:
		box_title.text = s.title()
		if s.stage == "held":
			text = facts(s)
			rows = [["Back in line", "line"], ["Send to processing", "process"], ["Turn them back", "back"]]
			var j := _jail_row(s, true)
			if j[1]:
				rows.append([j[0], "jail"])
		else:
			text = facts(s).trim_prefix(s.title()).trim_prefix(".").strip_edges().replace("Look closer, or ask.", "Hard to tell from up here. Send someone, or go there.")
			var who: String = game.desk.picked.name if game.desk.picked else "the nearest agent"
			if s.sent:
				text += "\n%s is on it." % s.sent.name
			rows = [["Send %s to take a look" % who, "look"], ["Tell %s: %s" % [who, "talk to them"], "talk"]]
			if not s.who.any(func(g: Border.Group) -> bool: return Trouble.child(g)):
				rows += [["Tell %s: grab and hold" % who, "grab"], ["Tell %s: pepper spray" % who, "spray"], ["Tell %s: taser" % who, "taser"]]
			rows += [["It's fine, leave them be", "leave"]]
		rows.append(["T  Go there yourself", "go"])
	box_text.text = text
	if rows != box.get_meta("rows", []):
		box.set_meta("rows", rows)
		for c in box_rows.get_children():
			box_rows.remove_child(c)
			c.queue_free()
		for q: Array in rows:
			var b: Button = game.desk._button(q[0], func() -> void: from_above(q[1]))
			b.custom_minimum_size.y = 31
			box_rows.add_child(b)
	box.reset_size()


func from_above(what: String) -> void:
	if cells.open:
		if what == "jail":
			cells.open = false
		else:
			cells.from_above(what)
		_slow = 0.0
		return
	var t: Trouble = game.sim.trouble
	var s: Trouble.Scene = t.here(game.here)
	if not s:
		return
	match what:
		"go":
			visit()
		"leave":
			t.leave(game.sim, s)
		"line", "process", "back", "jail":
			t.decide(game.sim, s, what)
		_:
			t.send(game.sim, s, game.desk.picked, what)
	_slow = 0.0


## Down to your own feet, a few steps from it and facing it.
func visit() -> void:
	var s: Trouble.Scene = game.sim.trouble.here(game.here)
	if not s or game.mode != "area" or game.zooming:
		return
	if s.stage == "on" and not s.claimed:
		game.sim.trouble.claim(s)
	var m := s.middle()
	game.land(m + (Vector2(-2.4, 3.0) if m.x > 2.0 else Vector2(-3.0, 2.2)))
	look_at_scene(s)


func look_at_scene(s: Trouble.Scene) -> void:
	var m := s.middle()
	var to: Vector3 = game.world.at(m.x, m.y) - game.pos
	game.yaw = atan2(-to.x, -to.z)
	game.look = Vector2(game.yaw, game.pitch)
	game.last_look = game.look


func tone(s: Trouble.Scene) -> Color:
	return Desk.RED if s.heat >= 2 and s.stage == "on" else (Desk.TEAL if s.stage == "held" else Desk.AMBER)


## A tag over it. On the ground it sticks to the edge of the picture while you look elsewhere.
func _draw_marks() -> void:
	sign_at = Rect2()
	var s: Trouble.Scene = game.sim.trouble.here(game.here) if game.here else null
	if not s or menu or cells.menu or game.wheel or game.fly < 1.0:
		return
	var ground: bool = game.mode == "ground"
	var m := s.middle()
	var far: float = game.sim.player.distance_to(m)
	if ground and far < 3.2:
		return
	var w: Vector3 = game.world.at(m.x, m.y) + Vector3(0, 2.25, 0)
	var win := marks.size
	var cam: Camera3D = game.cam
	var p := cam.unproject_position(w)
	var text: String = Trouble.KINDS[s.kind].tag if s.stage == "on" else ("Held" if s.act[s.hold] == "held" else "Under control")
	if ground:
		text += "  %d m" % roundi(far)
	var c := tone(s)
	var font: Font = game.hud.font
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var arrow := 0.0
	if ground:
		var l := cam.global_transform.affine_inverse() * w
		if l.z > -0.5 or p.x < 60 or p.x > win.x - 60:
			arrow = 1.0 if l.x > 0 else -1.0
			p = Vector2(win.x - size.x / 2 - 74 if arrow > 0 else size.x / 2 + 74, win.y * 0.44)
		p.y = clampf(p.y, 130, win.y - 220)
	elif cam.is_position_behind(w):
		return
	var r := Rect2(p + Vector2(-size.x / 2 - 9, -44 if not ground else -28), Vector2(size.x + 18, 26))
	if not ground:
		if game.desk.panels().any(func(o: Rect2) -> bool: return o.intersects(r)):
			return
		sign_at = r.grow_side(SIDE_BOTTOM, 7)
	marks.draw_rect(r, Color(Desk.INK, 0.80))
	marks.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), c)
	marks.draw_string(font, r.position + Vector2(10, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
	if arrow:
		var x := r.end.x + 10 if arrow > 0 else r.position.x - 10
		marks.draw_colored_polygon(PackedVector2Array([Vector2(x, r.position.y + 3), Vector2(x, r.end.y - 3), Vector2(x + 13 * arrow, r.get_center().y)]), c)
	else:
		marks.draw_colored_polygon(PackedVector2Array([Vector2(p.x - 6, r.end.y), Vector2(p.x + 6, r.end.y), Vector2(p.x, r.end.y + 7)]), Color(Desk.INK, 0.80))


# ---------------------------------------------------------------- for pictures and tests
## Sets up a scene at once. what is trouble:<kind>:<fine or bad>[:<what is done>[:<seconds until the picture>]].
## Several things can be done one after the other: look, ask, menu, wheel, or anything from Trouble.HOW, joined with +.
## An agent does it when it ends in @, and it goes wrong when it ends in !.
func stage(what: String, off: Vector2, turn: float, tilt: float) -> void:
	frozen = false
	var q := what.split(":")
	var b: Border = game.sim
	var t := b.trouble
	var a: Border.Area = b.areas[game.here]
	t.scenes.erase(game.here)
	for g in a.groups:
		if g.state == "trouble":
			g.state = "line"
	for i in 3000:
		b.trouble.on = false
		if t.start(b, game.here, q[1], q[2] == "fine"):
			break
		b.tick(0.1)
	t.on = true
	var s: Trouble.Scene = t.scenes[game.here]
	if s.stage == "gather":
		for i in s.who.size():
			s.who[i].pos = t._mark(s, i)
			s.who[i].path.clear()
		if s.victim:
			s.victim.pos = s.spot + Vector2(-0.4, 0)
	var secs := float(q[4]) if q.size() > 4 else 1.0
	b.tick(0.11)
	if game.mode == "ground":
		game.land(s.middle() + off)
		game.fly = 1.0
		game.you.visible = true
		for g in a.agents:  # out of the picture until they are needed
			if g != s.victim and g.pos.distance_to(s.middle()) < 9.0:
				g.pos = Vector2(-4.0, -1.0 + g.id)
		if q.size() > 3 and "grab" in q[3]:  # closer than you can land
			var close := s.middle() + off
			game.pos = game.world.at(close.x, close.y)
	else:
		game.focus = s.middle()
	s.turn = off.angle() + PI / 2 if off else 0.5  # two people side by side, not one behind the other
	cloud = {}
	zap = {}
	game.hud.note_left = 0.0
	game.you.right_t = 0.0
	game.you.left_t = 0.0
	s.yours = 60.0
	var watch := func(sec: float) -> void:
		var to: float = game.clock + sec
		while game.clock < to and s.stage != "done":
			if game.mode == "ground":
				look_at_scene(s)
				game.yaw += deg_to_rad(turn)
				game.look = Vector2(game.yaw, deg_to_rad(tilt))
				game.pitch = deg_to_rad(tilt)
				game.last_look = game.look
			await get_tree().process_frame
	await watch.call(0.8)
	for one: String in (q[3].split("+", false) if q.size() > 3 else PackedStringArray()):
		var how := one.trim_suffix("!").trim_suffix("@")
		if how in ["look", "ask"]:
			s.seen = true
			if how == "ask":
				t.ask(b, s)
		elif how == "menu":
			await watch.call(0.2)
			use()
		elif how == "wheel":
			game.open_wheel()
			game.wheel_pick = Vector2(70, 60)
		elif how == "jail":
			scene = s
			go("jail")
		elif how == "drop":
			t._drop(s)
		elif how == "shoved":
			s.t = 2.4
		elif how in t.HOW:
			var by: Border.Agent = null
			if "@" in one:
				by = a.agents[(s.victim.id + 1) % 4 if s.victim else 1]
				by.pos = s.who[0].pos + Vector2(-0.35, 1.0).normalized() * {"talk": 1.5, "grab": 0.7, "spray": 2.3, "taser": 3.4}[how]
				by.order = "auto"
				s.seen = true
				t.send(b, s, by, how)
			for i in 200:  # until the dice say what the picture needs
				var before: int = t._rng[game.here].state
				var hit: bool = t._rng[game.here].randf() < t.chance(b, s, how, 0, by)
				if hit == not one.ends_with("!"):
					t._rng[game.here].state = before
					break
			scene = s
			if by == null:
				go(how)
			else:
				for i in 60:
					if not s.shot and s.stage == "on":
						await watch.call(0.1)
				continue
			await watch.call(Trouble.HOW[how].time + 0.12)
	await watch.call(secs)
	frozen = true


## Every control for trouble at the line, the way a player would use it. The rules are tested in border_test.gd.
func selftest(check: Callable, run: Callable) -> void:
	var t: Trouble = game.sim.trouble
	var words := func() -> String:
		return " ".join(game.hud.talk_rows.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).map(func(n: Node) -> String: return (n.get_child(1) as Label).text))
	await stage("trouble:film:fine:look:0.2", Vector2(-1.4, 1.2), 0, -4)
	frozen = false
	run.call(1)
	check.call(game.can_use() == "Step in", "you can step in when something is going on (%s)" % game.can_use())
	game._key(KEY_E, true)
	run.call(2)
	check.call(menu and game.hud.talk_box.visible and "Pepper spray" in words.call() and "Taser" in words.call(), "E shows what you can do")
	game._key(KEY_1, true)
	run.call(40)
	check.call(t.here("tx") != null and t.here("tx").asked and "They say" in game.hud.talk_fact.text, "you can ask, and hear their side")
	game._key(KEY_2, true)
	run.call(5)
	check.call(t.here("tx") == null and not menu, "and say it is fine")
	await stage("trouble:child:fine::3", Vector2(-1.5, 1.2), 0, -10)
	frozen = false
	run.call(1)
	game._key(KEY_E, true)
	run.call(2)
	var said: String = words.call()
	check.call(menu and not "Grab" in said and not "spray" in said and not "Taser" in said, "with a child there is nothing but words to choose (%s; %s)" % [said, game.meet.now.do])
	for k: int in [KEY_4, KEY_5, KEY_6]:
		game._key(k, true)
	check.call(t.here("tx").doing.is_empty() and t.here("tx").shot.is_empty(), "and no key does anything else")
	shut()
	await stage("trouble:fight:bad:look:0.2", Vector2(1.7, 1.6), 0, -6)
	frozen = false
	run.call(1)
	game._key(KEY_Q, true)
	check.call(game.wheel and wheel_on and game.wheel_names().size() == 6 and "Taser" in game.wheel_names()[5], "Q shows the same in a circle")
	game.wheel_pick = Vector2.from_angle(TAU * 5 / 6 - PI / 2) * 100
	for i in 200:  # so that it hits
		var was: int = t._rng.tx.state
		if t._rng.tx.randf() < 0.5:
			t._rng.tx.state = was
			break
	game._key(KEY_Q, false)
	run.call(20)
	var s := t.here("tx")
	check.call(s != null and s.stage == "held" and s.act[s.hold] == "shocked", "and the taser works from the wheel")
	run.call(20)
	check.call(bent.get(game.folk.body_of(s.who[s.hold])) != null and bent[game.folk.body_of(s.who[s.hold])].lie > 0.9, "he lies on the ground")
	game._key(KEY_E, true)
	run.call(2)
	check.call("Turn them back" in words.call(), "then you decide what happens to him")
	var g := s.who[s.hold]
	game._key(KEY_3, true)
	run.call(60)
	check.call(g.verdict == "back" and g.state == "leaving" and t.here("tx") == null, "and he goes")
	run.call(60)
	check.call(bent.values().all(func(b: Bend) -> bool: return b.act in ["drive", "ride", "hand", "sill"] or b.act == "" and b.since < 3.0), "everybody stands up straight again, but for those in a car (%s)" % ", ".join(bent.values().map(func(b: Bend) -> String: return b.act)))
	await stage("trouble:fight:bad:look:0.2", Vector2(1.1, 0.6), 0, -6)
	frozen = false
	run.call(1)
	t._rng.tx.seed = 3
	s = t.here("tx")
	s.stage = "held"  # the grab itself has its own test
	s.t = 0.0
	s.hold = 0
	s.act[0] = "held"
	run.call(2)
	game._key(KEY_E, true)
	run.call(2)
	check.call("Handcuffs, and to jail" in words.call(), "you can put someone who was stopped in handcuffs")
	g = s.who[0]
	game._key(KEY_4, true)
	run.call(85)  # one wrist, then the other
	check.call(g.state == "custody" and bent.has(game.folk.body_of(g)) and props.ring00.visible, "and they stand in handcuffs")
	t.jail.hand_over(game.sim, g)  # you could walk them there yourself: see kit.gd
	run.call(900)
	check.call(t.jail.find(g) != null and t.jail.find(g).stage == "in", "an agent has brought them to a cell")
	game.land(Vector2(-13.4, -3.2))
	game.fly = 1.0
	game.yaw = PI / 2
	game.look = Vector2(game.yaw, 0)
	game.last_look = game.look
	run.call(3)
	check.call(game.can_use() == "Look into the cells", "you can look into the cells (%s)" % game.can_use())
	game._key(KEY_E, true)
	run.call(2)
	check.call("Let out" in words.call(), "and see who is there")
	game._key(KEY_1, true)
	run.call(2)
	check.call(t.jail.find(g) == null, "and let them out")
	game.rise()
	run.call(40)
	game._key(KEY_J, true)
	run.call(20)
	check.call(box.visible and "Jail" in box_title.text, "J shows the jail from above")
	game._key(KEY_J, true)
	run.call(20)
	check.call(not cells.open, "and closes it")
	await stage("trouble:argue:bad::0.1", Vector2.ZERO, 0, 0)
	frozen = false
	run.call(5)
	check.call(box.visible and box_rows.get_child_count() == 7, "from above there is a panel with what you can order")
	t.here("tx").yours = 0.0
	(box_rows.get_child(2) as Button).pressed.emit()
	check.call(t.here("tx").sent != null and t.here("tx").sent.task == "trouble", "a button sends an agent")
	game._key(KEY_T, true)
	run.call(20)
	check.call(game.mode == "ground" and _near(t.here("tx"), 6.0), "and T takes you there")
	run.call(700)
	check.call(not t.scenes.has("tx") or t.here("tx") == null or t.here("tx").t < 30.0, "the agents settle it")
	t.scenes.erase("tx")
	for q: Border.Group in game.sim.areas.tx.groups:
		if q.state == "trouble":
			q.state = "caught"
