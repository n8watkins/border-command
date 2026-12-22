class_name Limbs
extends SkeletonModifier3D
## Runs after the captured motion: turns the head toward something, moves the jaw, and reaches with the hands.

## One hand's order, in world space. w is how far the hand has left the captured motion (0 to 1).
class Reach:
	var w := 0.0
	var at := Vector3.ZERO
	var fingers := Vector3.FORWARD  # where the fingers point
	var thumb := Vector3.UP  # across the knuckles, toward the thumb
	var elbow := Vector3.DOWN  # which way the elbow hangs
	var curl := Vector3(0.3, 0.3, 0.3)  # thumb, index, the other three: 0 is straight, 1 is a fist

var look_w := 0.0
var look_at_ := Vector3.ZERO
var jaw := 0.0
var left := Reach.new()
var right := Reach.new()
var _ix := {}


func _bone(sk: Skeleton3D, n: String) -> int:
	if not n in _ix:
		_ix[n] = sk.find_bone(n)
	return _ix[n]


static func arc(a: Vector3, b: Vector3) -> Basis:
	a = a.normalized()
	b = b.normalized()
	var c := a.cross(b)
	if c.length() < 1e-5:
		return Basis.IDENTITY
	return Basis(c.normalized(), a.angle_to(b))


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	var inv := sk.global_transform.affine_inverse()
	if look_w > 0.01:
		_head(sk, inv)
	if jaw > 0.01:
		var j := _bone(sk, "MJaw")
		var g := sk.get_bone_global_pose(j)
		var h := sk.get_bone_global_pose(_bone(sk, "Head")).basis * sk.get_bone_global_rest(_bone(sk, "Head")).basis.inverse()
		g.basis = Basis((h * Vector3.RIGHT).normalized(), -jaw * 0.20) * g.basis
		sk.set_bone_global_pose(j, g)
	if left.w > 0.002:
		_reach(sk, inv, "L ", left, -1.0)
	if right.w > 0.002:
		_reach(sk, inv, "R ", right, 1.0)


func _head(sk: Skeleton3D, inv: Transform3D) -> void:
	var hi := _bone(sk, "Head")
	var ni := _bone(sk, "Neck")
	var g := sk.get_bone_global_pose(hi)
	var fwd := g.basis * sk.get_bone_global_rest(hi).basis.inverse() * Vector3.FORWARD
	var to := inv * look_at_ - g.origin
	# no further than a neck turns, measured from the chest
	var yaw_ := clampf(atan2(-to.x, -to.z), -1.15, 1.15)
	var pit := clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.7, 0.5)
	var want := Vector3(-sin(yaw_) * cos(pit), sin(pit), -cos(yaw_) * cos(pit))
	var half := Basis.IDENTITY.slerp(arc(fwd, want), 0.5 * look_w)
	for i in [ni, hi]:
		var b := sk.get_bone_global_pose(i)
		b.basis = half * b.basis
		sk.set_bone_global_pose(i, b)


func _reach(sk: Skeleton3D, inv: Transform3D, s: String, r: Reach, hand_sign: float) -> void:
	var ui := _bone(sk, s + "UpperArm")
	var fi := _bone(sk, s + "Forearm")
	var hi := _bone(sk, s + "Hand")
	var u := sk.get_bone_global_pose(ui)
	var f := sk.get_bone_global_pose(fi)
	var h := sk.get_bone_global_pose(hi)
	var l1 := u.origin.distance_to(f.origin)
	var l2 := f.origin.distance_to(h.origin)

	# where the hand has to be, eased in from where the captured motion has it
	var ease_ := smoothstep(0.0, 1.0, r.w)
	var fd := (inv.basis * r.fingers).normalized()
	var td := (inv.basis * r.thumb).normalized()
	td = (td - fd * td.dot(fd)).normalized()
	var rest := sk.get_bone_global_rest(hi)
	var lf := (rest.basis.inverse() * (sk.get_bone_global_rest(_bone(sk, s + "Finger2")).origin - rest.origin)).normalized()
	var lt := rest.basis.inverse() * (sk.get_bone_global_rest(_bone(sk, s + "Finger1")).origin - sk.get_bone_global_rest(_bone(sk, s + "Finger4")).origin)
	lt = (lt - lf * lt.dot(lf)).normalized()
	var want := Basis(fd, td, fd.cross(td)) * Basis(lf, lt, lf.cross(lt)).inverse()
	want = Basis(h.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), ease_))
	var at := h.origin.lerp(inv * r.at, ease_)

	# shoulder, elbow, wrist
	var to := at - u.origin
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995)
	var dir := to.normalized()
	at = u.origin + dir * d
	var bend := (f.origin - u.origin).lerp((inv.basis * r.elbow).normalized() * l1, ease_)
	bend = (bend - dir * bend.dot(dir)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var elbow := u.origin + dir * a + bend * sqrt(maxf(l1 * l1 - a * a, 0.0))
	u.basis = arc(f.origin - u.origin, elbow - u.origin) * u.basis
	sk.set_bone_global_pose(ui, u)
	f = sk.get_bone_global_pose(fi)
	h = sk.get_bone_global_pose(hi)
	f.basis = arc(h.origin - f.origin, at - f.origin) * f.basis
	# share the twist of the hand with the forearm, or the wrist pinches
	var ax := (at - elbow).normalized()
	var now := f.basis * sk.get_bone_global_rest(fi).basis.inverse() * rest.basis * lt
	var then := want * lt
	now = now - ax * now.dot(ax)
	then = then - ax * then.dot(ax)
	if now.length() > 0.1 and then.length() > 0.1:
		f.basis = Basis(ax, now.signed_angle_to(then, ax) * 0.85 * ease_) * f.basis
	sk.set_bone_global_pose(fi, f)
	h = sk.get_bone_global_pose(hi)
	h.basis = want
	h.origin = at
	sk.set_bone_global_pose(hi, h)

	# fingers bend toward the palm
	var fw := want * lf
	var tw := want * lt
	var palm := tw.cross(fw) * hand_sign
	var axis := fw.cross(palm).normalized()
	for k in 5:
		var c: float = [r.curl.x, r.curl.y, r.curl.z, r.curl.z, r.curl.z][k]
		var turn := axis
		if k == 0:
			turn = (fw.cross(palm) * 0.35 - fw * 0.9 * hand_sign).normalized()
			c *= 0.45
		var parent := h
		for seg in ["", "1", "2"]:
			var i := _bone(sk, s + "Finger" + str(k) + seg)
			if i < 0:
				break
			var still := sk.get_bone_pose(i)
			var g := parent * sk.get_bone_rest(i)
			g.basis = Basis(turn, c * [1.25, 1.55, 1.0][["", "1", "2"].find(seg)]) * g.basis
			if ease_ < 0.999:
				g = (parent * still).interpolate_with(g, ease_)
			sk.set_bone_global_pose(i, g)
			parent = g
			# the next joint turns on top of this one, so the axis stays the same
