class_name Readout
extends CanvasLayer
## F3: how fast the game really runs here, and on which graphics chip. Costs nothing while it is closed.

const HITCH := 16.7  # milliseconds a frame may take at 60 a second

var text: Label
var _gaps := PackedFloat32Array()
var _from := 0
var _last := 0
var _hitches := 0
var _worst := 0.0
var _chip := ""


static func add(to: Node, hud: Hud) -> Readout:
	var r := Readout.new()
	r.layer = 20
	r.visible = false
	to.add_child(r)
	var p := hud.panel(0.84)
	p.position = Vector2(12, 12)
	r.add_child(p)
	r.text = hud.label(14)
	p.add_child(r.text)
	r.set_process(false)
	return r


func toggle() -> void:
	visible = not visible
	set_process(visible)
	Gauge.on = visible
	Gauge.clear()
	_gaps.clear()
	_hitches = 0
	_worst = 0.0
	_last = 0
	_from = Time.get_ticks_msec()
	text.text = "Measuring"
	if not _chip:
		_chip = str(JavaScriptBridge.eval("window.graphicsChip || ''")) if OS.has_feature("web") else RenderingServer.get_video_adapter_name()


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	if _last:
		var ms := (now - _last) / 1000.0
		_gaps.append(ms)
		if ms > HITCH * 1.5:  # a frame that missed its turn on a 60 Hz screen
			_hitches += 1
		_worst = maxf(_worst, ms)
	_last = now
	if Time.get_ticks_msec() - _from < 1000 or _gaps.is_empty():
		return
	_from = Time.get_ticks_msec()
	_gaps.sort()
	var n := _gaps.size()
	var sum := 0.0
	for g in _gaps:
		sum += g
	var parts := Gauge.read()
	var names := parts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return parts[a] > parts[b])
	var size := get_window().size
	var info := func(what: int) -> int: return RenderingServer.get_rendering_info(what)
	text.text = "%d fps   frame %.1f ms, slowest 1 in 100 %.1f ms, slowest %.1f ms\n%d long frames and at worst %.0f ms since you pressed F3\n%s\n%d x %d%s, %d draws, %dk triangles, %d MB of pictures and models\n%s" % [
		roundi(1000.0 * n / sum), sum / n, _gaps[mini(n - 1, int(n * 0.99))], _gaps[n - 1], _hitches, _worst, _chip if _chip else "Unknown graphics chip",
		size.x, size.y, "" if get_viewport().scaling_3d_scale > 0.995 else " (3D at %d%%)" % roundi(get_viewport().scaling_3d_scale * 100),
		info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, info.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1000000,
		"  ".join(names.slice(0, 6).map(func(k: String) -> String: return "%s %.1f" % [k, parts[k]]))]
	(text.get_parent() as Control).reset_size()
	_gaps.clear()
	Gauge.clear()
