extends SceneTree
## Time in each function of the rules over the same week, main and cars. Runs on either branch.


class Timed extends Border:
	var sum := {}
	var n := {}
	var heads := {}

	func _add(k: String, t: int) -> void:
		sum[k] = sum.get(k, 0) + Time.get_ticks_usec() - t
		n[k] = n.get(k, 0) + 1

	func _step(dt: float) -> void:
		var t := Time.get_ticks_usec()
		super(dt)
		_add("_step", t)
		for k in areas:
			heads[k + " groups"] = heads.get(k + " groups", 0) + areas[k].groups.size()
			heads[k + " agents"] = heads.get(k + " agents", 0) + areas[k].agents.size()

	func _group(a: Area, g: Group, dt: float) -> void:
		var t := Time.get_ticks_usec()
		super(a, g, dt)
		_add("_group " + a.key, t)

	func _agent(a: Area, g: Agent, dt: float) -> void:
		var t := Time.get_ticks_usec()
		super(a, g, dt)
		_add("_agent " + a.key, t)

	func _assign(a: Area) -> void:
		var t := Time.get_ticks_usec()
		super(a)
		_add("_assign " + a.key, t)

	func _line_up(a: Area) -> void:
		var t := Time.get_ticks_usec()
		super(a)
		_add("_line_up " + a.key, t)


func _init() -> void:
	var b := Timed.new(3)
	var play: Script = load("res://balance.gd")
	for i in 20000:
		if i % 20 == 1:
			play.act(b, "balanced")
		b.tick(0.1)
	var steps: float = b.n["_step"]
	print("COST steps %d" % steps)
	for k in b.sum:
		print("COST %-14s %.4f ms a step, %.2f calls, %.1f us each" % [k, b.sum[k] / 1000.0 / steps, b.n[k] / steps, b.sum[k] / float(b.n[k])])
	print("COST ", b.heads.keys().map(func(k: String) -> String: return "%s %.1f" % [k, b.heads[k] / steps]))
	quit()
