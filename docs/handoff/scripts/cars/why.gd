extends SceneTree
## why.gd -- <style> <seeds with commas>: which line of the rules moves public trust, and by how much over a week


class Watched extends Border:
	var by := {}

	func _mood(p: float, w: float) -> void:
		var was := public
		super(p, w)
		var from := "?"
		for t in Engine.capture_script_backtraces():
			for i in t.get_frame_count():
				var f := t.get_frame_function(i)
				if not f in ["_mood", "_feel"]:
					from = "%s:%d %s" % [t.get_frame_file(i).get_file(), t.get_frame_line(i), f]
					break
		var q: Array = by.get_or_add(from, [0, 0.0, 0.0])
		q[0] += 1
		q[1] += p
		q[2] += public - was


func _init() -> void:
	var u := OS.get_cmdline_user_args()
	var play: Script = load("res://balance.gd")
	var all := {}
	var ends := []
	var over8 := {"tx": 0, "ca": 0, "fl": 0}
	var seeds := u[1].split(",")
	for s in seeds:
		var b := Watched.new(int(s))
		var i := 0
		while b.stakes.over.is_empty() and i < 60000:
			i += 1
			if i % 20 == 1:
				play.act(b, u[0])
			b.tick(0.1)
			for k in over8:
				if b.areas[k].waiting() > 8:
					over8[k] += 1
		ends.append(roundi(b.public))
		for k in b.by:
			var q: Array = all.get_or_add(k, [0, 0.0, 0.0])
			for n in 3:
				q[n] += b.by[k][n]
	print("WHY %s ends %s; seconds a week with a line over 8: %s" % [u[0], ends, over8.keys().map(func(k: String) -> String: return "%s %d" % [k, over8[k] / 10 / seeds.size()])])
	var keys := all.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return absf(all[x][1]) > absf(all[y][1]))
	for k in keys:
		if absf(all[k][1]) / seeds.size() > 0.4:
			print("WHY   %7.1f a week, %6.1f times  %s" % [all[k][1] / seeds.size(), float(all[k][0]) / seeds.size(), k])
	quit()
