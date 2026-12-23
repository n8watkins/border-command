class_name Gauge
extends RefCounted
## A stopwatch for the parts of a frame. Off unless a speed test or the F3 readout wants it.

static var on := false
static var spent := {}  # part -> microseconds since the last clear
static var frames := 0
static var _from := 0


## Call at the start of a stretch of work, then lap("name") after each part of it.
static func start() -> void:
	if on:
		_from = Time.get_ticks_usec()


static func lap(part: String) -> void:
	if on:
		var now := Time.get_ticks_usec()
		spent[part] = spent.get(part, 0) + now - _from
		_from = now


static func clear() -> void:
	spent.clear()
	frames = 0


## Milliseconds per frame for each part.
static func read() -> Dictionary:
	var out := {}
	for k: String in spent:
		out[k] = snappedf(spent[k] / 1000.0 / maxi(frames, 1), 0.001)
	return out
