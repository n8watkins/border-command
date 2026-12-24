class_name Pace
extends Node
## Picture on "auto", in a browser: draws the 3D picture smaller while the game misses 60 frames a second, and larger again later.
## Words and menus are not part of it. If even the smallest picture brings nothing it goes back to where it was, because then the pixels were
## not what took the time. That is only judged at the bottom: a frame waits for the screen, so one step alone often shows no gain where three do.

const STEPS := [1.0, 0.85, 0.72, 0.6, 0.5]
const LATE := 20.0  # ms: a frame that missed its turn, on a screen of 60 Hz and on faster ones
const SHARE := 0.01  # of the frames may be late
const LOOK := 2.0  # seconds before each decision
const GAIN := 0.9  # the way down has to bring the time of a frame to this
const NO_USE := 90.0  # seconds until it is tried again after it brought nothing; twice as long each time
const CALM := 20.0  # seconds without trouble before a step up; twice as long after each one that failed
const LONGEST := 320.0

var game: Node3D
var at := 0
var _last := 0
var _gaps := PackedFloat32Array()
var _sum := 0.0
var _down := 0.0  # the time of a frame before the way down that is being tried
var _top := 0  # the step it started from
var _rest := NO_USE
var _up := false  # the step up that is being tried
var _hold := 0.0
var _calm := 0.0
var _wait := CALM


static func start(g: Node3D, on: bool) -> void:
	var p: Pace = g.get_node_or_null("Pace")
	if p == null and on:
		p = Pace.new()
		p.name = "Pace"
		p.game = g
		g.add_child(p)
	if p:
		p.at = 0
		p._clear()
		p.set_process(on)


func _clear() -> void:
	_gaps.clear()
	_sum = 0.0
	_last = 0


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var gap := (now - _last) / 1000.0
	var first := _last == 0
	_last = now
	if not game.ready_ or game.halted() or gap > 250.0:  # loading, a menu, or the page was out of sight
		_clear()
		return
	if first:
		return
	_gaps.append(gap)
	_sum += gap
	if _sum < LOOK * 1000.0:
		return
	var was := at
	judge(_gaps, _sum / 1000.0)
	if at != was:
		game.get_viewport().scaling_3d_scale = STEPS[at]
	_clear()


## What the frames of the last seconds say. Changes at.
func judge(gaps: PackedFloat32Array, secs: float) -> void:
	var mean := secs * 1000.0 / gaps.size()
	var late := 0
	for g in gaps:
		late += int(g > LATE)
	var bad := late > maxf(2.0, SHARE * gaps.size())  # one or two are something else that happened
	_hold = maxf(0.0, _hold - secs)
	if _up:
		_up = false
		if bad:
			at += 1
			_wait = minf(_wait * 2.0, LONGEST)
			_calm = 0.0
			return
	if bad:
		_calm = 0.0
		if at < STEPS.size() - 1:
			if _hold == 0.0:
				if _down == 0.0:
					_down = mean
					_top = at
				at += 1
		elif _down > 0.0:
			if mean > _down * GAIN:
				at = _top
				_hold = _rest
				_rest = minf(_rest * 2.0, 1200.0)
			_down = 0.0
		return
	_down = 0.0
	_calm += secs
	if at > 0 and _calm >= _wait:
		_calm = 0.0
		_up = true
		at -= 1


# ---------------------------------------------------------------- for tests
## Plays minutes on a made-up PC: of a frame, "rest" ms do not depend on the pixels and "pixels" ms do. Returns where it ends and how often it changed.
static func play(rest: float, pixels: float, minutes: float, hz := 60.0) -> Array:
	var p := Pace.new()
	var turns := 0
	var t := 0.0
	while t < minutes * 60.0:
		var one: float = ceilf((rest + pixels * STEPS[p.at] * STEPS[p.at]) * hz / 1000.0 - 0.001) * 1000.0 / hz  # the screen shows it at its next turn
		var gaps := PackedFloat32Array()
		gaps.resize(ceili(LOOK * 1000.0 / one))
		gaps.fill(one)
		var was := p.at
		p.judge(gaps, one * gaps.size() / 1000.0)
		turns += int(p.at != was)
		t += LOOK
	var out := [p.at, turns]
	p.free()
	return out


static func selftest(check: Callable) -> void:
	check.call(play(4.0, 6.0, 10.0) == [0, 0], "auto picture: a fast PC keeps the full picture")
	var weak := play(5.0, 20.0, 30.0)
	check.call(weak[0] in [2, 3] and weak[1] < 20, "a slow graphics chip gets a smaller picture, without going back and forth (step %d, %d changes in half an hour)" % weak)
	var busy := play(24.0, 1.0, 30.0)
	check.call(busy[1] <= 30 and busy[0] == 0, "where fewer pixels bring nothing the picture stays full (step %d, %d changes in half an hour)" % busy)
