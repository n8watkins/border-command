class_name Sight
extends RefCounted
## What stands in the way of a camera or a light: the containers in Miami, and the edge of the bluff in San Diego.
## Everywhere else the ground is flat enough not to matter. Places are (u, v) like the border.

## Rows of containers. Nothing sees through them or over them.
const WALLS := {"fl": [Rect2(5.2, 46.9, 8.6, 78.9)]}
## Height of the ground in whole meters, a row every 8 m along the fence from FROM.y, a column every 10 m across it from FROM.x.
## works_test.gd compares it with the ground in data/ca.
const FROM := Vector2(-120.0, -96.0)
const STEP := Vector2(10.0, 8.0)
const HEIGHTS := {"ca": [
	[0, 0, 3, 4, 4, 3, 2, 2, 1, 0, 0, -1, -1, -1, -1, -1, -1, -2],
	[-3, 0, 2, 3, 4, 4, 3, 2, 0, 0, 0, 0, 0, 0, -1, -1, -1, -2],
	[-1, 1, 1, 2, 4, 3, 3, 2, 1, 0, 0, 0, 0, 0, -1, -1, -1, -2],
	[1, 1, 1, 2, 3, 3, 3, 2, 1, 0, 0, 0, 0, 0, 0, -1, -1, -2],
	[-3, 1, 1, 1, 2, 3, 3, 2, 1, 0, 0, 0, 0, 0, 0, 0, -1, -1],
	[-5, 1, 1, 1, 1, 2, 3, 2, 1, 0, 0, 0, 0, 0, 0, -1, -1, -1],
	[-10, -2, 1, 1, 1, 2, 2, 2, 1, 0, 0, 0, 0, 0, 0, 0, -1, -1],
	[-11, -9, 1, 1, 1, 1, 2, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, -1],
	[-12, -9, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, -1],
	[-12, -11, -9, -2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, -1],
	[-12, -12, -11, -8, -1, 1, 0, 0, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0],
	[-12, -12, -12, -11, -3, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0],
	[-12, -12, -12, -11, -8, -1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0],
	[-13, -12, -12, -12, -11, -7, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, -1],
	[-13, -13, -12, -12, -11, -11, -3, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, -1],
	[-13, -13, -12, -12, -12, -11, -7, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1],
	[-14, -13, -13, -12, -12, -12, -10, -4, 0, 0, -1, -1, 0, 0, -1, -1, -1, -2],
	[-14, -14, -13, -12, -12, -12, -12, -9, -3, 0, -2, -2, 0, 0, 0, -1, -1, -1],
	[-14, -14, -13, -13, -12, -12, -12, -11, -7, 0, -3, -2, -1, 0, 0, 0, -1, -2],
	[-15, -14, -14, -13, -13, -12, -12, -11, -7, -3, -3, -3, -2, 0, 0, -1, -1, -1],
	[-15, -14, -14, -13, -13, -12, -12, -12, -11, -8, -3, -4, -2, -1, 0, 0, -1, -1],
	[-15, -15, -14, -14, -13, -13, -12, -12, -11, -9, -4, -5, -3, -1, 0, 0, -1, -1],
	[-16, -15, -15, -14, -13, -13, -12, -12, -12, -11, -8, -6, -4, -1, 0, 0, 0, -1],
	[-16, -15, -15, -14, -14, -13, -13, -12, -12, -11, -10, -7, -5, -2, 0, 0, 0, -1],
	[-16, -16, -15, -15, -14, -13, -13, -12, -12, -12, -11, -8, -6, -2, 0, 0, 0, 0],
	[-17, -16, -15, -15, -14, -14, -13, -13, -12, -12, -11, -9, -7, -3, 0, 0, 0, 0],
	[-17, -16, -16, -15, -15, -14, -14, -13, -12, -12, -12, -11, -9, -3, 0, 0, 0, 0],
	[-17, -17, -16, -16, -15, -14, -14, -13, -13, -12, -12, -12, -10, -7, 0, 0, 0, 0],
	[-30, -17, -16, -16, -15, -15, -14, -14, -13, -13, -12, -12, -11, -9, -3, 0, 0, -1],
	[-30, -25, -17, -16, -16, -15, -15, -14, -13, -13, -12, -12, -12, -11, -7, 0, 0, -1],
	[-30, -30, -17, -17, -16, -16, -15, -14, -14, -13, -13, -12, -12, -11, -11, -3, 0, -1],
	[-30, -30, -30, -17, -16, -16, -15, -15, -14, -14, -13, -13, -12, -12, -11, -8, -1, -1],
	[-30, -30, -30, -30, -17, -16, -16, -15, -15, -14, -14, -13, -12, -12, -12, -11, -8, -1],
	[-30, -30, -30, -30, -17, -17, -16, -16, -15, -14, -14, -13, -13, -12, -12, -12, -11, -6],
	[-30, -30, -30, -30, -30, -17, -17, -16, -15, -15, -14, -14, -13, -13, -12, -12, -12, -11],
]}
const EDGE := 5.0  # from the bluff you do not see the beach, nor the other way round: ground this much lower or higher is hidden


static func height(k: String, at: Vector2) -> float:
	if not k in HEIGHTS:
		return 0.0
	var h: Array = HEIGHTS[k]
	var p := ((at - FROM) / STEP).clamp(Vector2.ZERO, Vector2(h[0].size() - 1.001, h.size() - 1.001))
	var i := int(p.x)
	var j := int(p.y)
	return lerpf(lerpf(h[j][i], h[j][i + 1], p.x - i), lerpf(h[j + 1][i], h[j + 1][i + 1], p.x - i), p.y - j)


## How far a camera or a light gets from its place toward another one: up to `far`, or to where something hides the rest.
static func reach(k: String, from: Vector2, to: Vector2, far: float) -> float:
	if to.is_equal_approx(from) or not (k in WALLS or k in HEIGHTS):
		return far
	var way := (to - from).normalized()
	var foot := height(k, from)
	var r := 1.0
	while r < far:
		var p := from + way * r
		if absf(height(k, p) - foot) > EDGE or WALLS.get(k, []).any(func(w: Rect2) -> bool: return w.has_point(p)):
			return r
		r += 1.0
	return far


static func sees(k: String, from: Vector2, at: Vector2, far: float) -> bool:
	var d := from.distance_to(at)
	return d < far and reach(k, from, at, d) >= d
