class_name Measure
extends Node
## Plays fixed scenes for tools-src/speed.mjs, which times them from the page: --measure=<scene>,<scene>  or  --measure=pics:<scene>,...
## Prints "MEASURE begin <scene>", "MEASURE step <what>" and "MEASURE end <scene> <numbers>"; the page does the rest.

## scene -> [area, view, u, v, yaw or height, turn, hour, weather, extra]
const SCENES := {
	"map": ["tx", "map"],
	"tx_near": ["tx", "area", -1, 3, 40, -57, 13], "tx_far": ["tx", "area", -1, 3, 150, -57, 13], "tx_low": ["tx", "area", -1, 3, 18, -57, 17],
	"ca_near": ["ca", "area", -1, 3, 40, -57, 13], "ca_far": ["ca", "area", -20, 40, 165, -57, 13],
	"fl_near": ["fl", "area", -1, 3, 40, -57, 13], "fl_far": ["fl", "area", -1, 3, 150, -57, 13],
	"tx_line": ["tx", "ground", -8, -3, -80, -3, 13], "ca_line": ["ca", "ground", -8, -3, -80, -3, 13], "fl_line": ["fl", "ground", -8, -3, -80, -3, 13],
	"tx_crowd": ["tx", "ground", 2.4, 2.6, -90, -4, 17, "clear", "crowd"], "ca_crowd": ["ca", "ground", 2.4, 2.6, -90, -4, 17, "clear", "crowd"], "fl_crowd": ["fl", "ground", 2.4, 2.6, -90, -4, 17, "clear", "crowd"],
	"tx_fence": ["tx", "ground", -9.5, -30, 0, -3, 8], "ca_fence": ["ca", "ground", -9.5, -30, 0, -3, 8], "fl_fence": ["fl", "ground", -9.5, -30, 0, -3, 8],
	"tx_night": ["tx", "ground", -8, -3, -80, -3, 22], "tx_night_above": ["tx", "area", -1, 3, 60, -57, 22],
	"ca_night": ["ca", "ground", -8, -3, -80, -3, 22], "ca_night_above": ["ca", "area", -1, 3, 60, -57, 22],
	"fl_night": ["fl", "ground", -8, -3, -80, -3, 22], "fl_night_above": ["fl", "area", -1, 3, 60, -57, 22],
	"tx_dusk": ["tx", "ground", -8, -3, -80, -3, 18.7], "tx_dusk_above": ["tx", "area", -1, 3, 60, -57, 18.7],
	"ca_dusk": ["ca", "ground", -8, -3, -80, -3, 18.7], "ca_dusk_above": ["ca", "area", -1, 3, 60, -57, 18.7],
	"fl_dusk": ["fl", "ground", -8, -3, -80, -3, 18.7], "fl_dusk_above": ["fl", "area", -1, 3, 60, -57, 18.7],
	"tx_dust": ["tx", "ground", -8, -3, -80, -3, 14, "dust:1"], "tx_dust_above": ["tx", "area", -1, 3, 60, -57, 14, "dust:1"],
	"fl_storm": ["fl", "ground", -8, -3, -80, -3, 14, "storm:1+wind:1"], "fl_storm_above": ["fl", "area", -1, 3, 60, -57, 14, "storm:1+wind:1"],
	"ca_beach": ["ca", "ground", -40, 128, 160, 0, 15],
	"fl_boats": ["fl", "area", 26, 20, 60, -57, 13, "clear", "boats"], "ca_boats": ["ca", "area", -90, 150, 60, 60, 13, "clear", "boats"],
	"tx_towers": ["tx", "area", -1, 10, 80, -57, 17, "clear", "towers"], "tx_towers_night": ["tx", "area", -1, 10, 60, -57, 22, "clear", "towers"],
}

var game: Node3D
var secs := 5.0


func run(what: String) -> void:
	Gauge.on = true
	Gauge.tell = true
	secs = float(game.args.get("sec", "5"))
	for part: String in game.args.get("without", "").split("+", false):
		_without(part)
	var pics := what.begins_with("pics:")
	for one in what.trim_prefix("pics:").split(","):
		seed(7)
		match one:
			"entry":
				await _entry()
			"moves":
				await _moves()
			"events":
				await _events()
			"tools":
				await _tools()
			"long":
				await _long()
			_:
				await _put(SCENES[one])
				if pics:
					await _picture(one)
				else:
					await _still(one, SCENES[one])


## --without=hud+people: leaves something out, to see what it costs.
func _without(part: String) -> void:
	match part:
		"hud":
			for n: CanvasLayer in game.find_children("*", "CanvasLayer", true, false):
				if n is Hud or n is Desk:
					n.get_child(0).modulate.a = 0.0
					for c in n.get_children():
						if c is CanvasItem:
							c.set_block_signals(true)
							RenderingServer.canvas_item_set_visible(c.get_canvas_item(), false)
		"people":
			game.folk.visible = false
		"lens":
			game.post_rect.modulate.a = 0.0
			RenderingServer.canvas_item_set_visible(game.post_rect.get_canvas_item(), false)
		"world":
			for w: World in game.worlds.values():
				for n in w.get_children():
					if n is MeshInstance3D or n is MultiMeshInstance3D:
						n.layers = 0
		"plants":
			for w: World in game.worlds.values():
				for n in w.get_children():
					if n is MultiMeshInstance3D:
						n.layers = 0
		"shadows":
			for w: World in game.worlds.values():
				w.sun.shadow_enabled = false
		"glow":
			for w: World in game.worlds.values():
				w.env.glow_enabled = false
		"smooth":
			game.get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		"pixels":  # three out of four
			game.get_viewport().scaling_3d_scale = 0.5


func say(s: String) -> void:
	print("MEASURE ", s)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _put(q: Array) -> void:
	var k: String = q[0]
	if q[1] == "map":
		game.go_map()
		await _frames(90)
		return
	game.sim.clock = fposmod(float(q[6]) - Border.DAWN, 24.0) * Border.HOUR
	game._hold_weather(k, q[7] if q.size() > 7 else "clear")
	var extra: String = q[8] if q.size() > 8 else ""
	if extra == "crowd":
		game.sim.set_open(k, false)
		for i in 900:
			game.sim.tick(0.1)
	if q[1] == "area":
		await game.enter(k)
		game.map_zoom = 1.0
		game.zooming = false
		game.focus = Vector2(q[2], q[3])
		game.height = q[4]
		game.height_to = q[4]
		game.turn_ = deg_to_rad(q[5])
	else:
		await game._stand(k, q[2], q[3], q[4], q[5])
	if extra == "boats":
		game.shore.stage("sea_boat", k)
	if extra == "towers":
		game.desk.shop.stage("build:towerA3+towerB3+mastC1+towerD3+mastE1+agentX1+agentX1")
	await _frames(40)
	await _pause(0.7)


func _pause(sec: float) -> void:
	var to := Time.get_ticks_msec() + sec * 1000
	while Time.get_ticks_msec() < to:
		await get_tree().process_frame


func _open(one: String) -> void:
	Gauge.clear()
	say("begin " + one)


func _close(one: String) -> void:
	var vp: RID = game.get_viewport().get_viewport_rid()
	var info := func(type: int, what: int) -> int: return RenderingServer.viewport_get_render_info(vp, type, what)
	if game.args.has("heavy"):
		_heavy(one)
	say("end %s %s" % [one, JSON.stringify({"parts": Gauge.read(), "scale": game.get_viewport().scaling_3d_scale, "reach": game.reach, "people": game.folk.people.size(), "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"mem": snappedf(OS.get_static_memory_usage() / 1e6, 0.1), "video": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6, 0.1),
		"seen_draws": info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), "shadow_draws": info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)})])


## --heavy: the models that send the most triangles to the card from here, each counted once and without shadows.
func _heavy(one: String) -> void:
	var by := {}
	var view: Array[Plane] = game.cam.get_frustum()
	for n: GeometryInstance3D in game.world.find_children("*", "GeometryInstance3D", true, false):
		var many := n is MultiMeshInstance3D
		var mesh: Mesh = n.multimesh.mesh if many else n.mesh if n is MeshInstance3D else null
		if mesh == null or not n.is_visible_in_tree() or n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var box := n.global_transform * n.get_aabb()
		var far: float = box.get_center().distance_to(game.cam.global_position)
		if far < n.visibility_range_begin or (n.visibility_range_end > 0 and far >= n.visibility_range_end):
			continue
		var over := n.get_node_or_null(n.visibility_parent) as GeometryInstance3D if n.visibility_parent else null  # the patch that stands in for it farther away
		if over and (over.global_transform * over.get_aabb()).get_center().distance_to(game.cam.global_position) >= over.visibility_range_begin:
			continue
		if view.any(func(p: Plane) -> bool: return p.distance_to(box.get_support(-p.normal)) > 0.0):
			continue
		var tris := 0
		for i in mesh.get_surface_count():
			var ix: int = mesh.surface_get_array_index_len(i) if mesh is ArrayMesh else 0
			tris += (ix if ix else mesh.surface_get_array_len(i) if mesh is ArrayMesh else 0) / 3
		var count: int = n.multimesh.instance_count if many else 1
		var e: Array = by.get_or_add(mesh, [0.0, 0, 0, "%s, shown from %d to %d m" % [n.get_meta("kind", n.name), n.visibility_range_begin, n.visibility_range_end]])
		e[0] += tris * count / 1000.0
		e[1] += mesh.get_surface_count()
		e[2] += count
	var rows := by.values()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("MEASURE note heavy %s: %d thousand triangles, %d draws" % [one, rows.reduce(func(t: float, r: Array) -> float: return t + r[0], 0.0), rows.reduce(func(t: int, r: Array) -> int: return t + r[1], 0)])
	for r: Array in rows.slice(0, 14):
		print("MEASURE note   %d thousand in %d draws, %d x %s" % r)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for r: Array in rows.slice(0, 8):
		print("MEASURE note   most draws: %d thousand in %d draws, %d x %s" % r)


## Looks around for a while, the same way each time.
func _still(one: String, q: Array) -> void:
	_open(one)
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < secs * 1000:
		var t := (Time.get_ticks_msec() - from) / 1000.0
		if q[1] == "ground":
			game.yaw = deg_to_rad(q[4]) + 0.5 * sin(t * TAU / 5.0)
		elif q[1] == "area":
			game.turn_ = deg_to_rad(q[5]) + 0.3 * sin(t * TAU / 5.0)
			game.focus = Vector2(q[2], q[3]) + Vector2(0, 8.0 * sin(t * TAU / 5.0))
		await get_tree().process_frame
	_close(one)


## The same moment every time, for pictures side by side.
func _picture(one: String) -> void:
	Engine.time_scale = 0.0
	game.set_process(false)
	for i in 30:
		game._process(0.05)
		await get_tree().process_frame
	await _pause(0.4)
	say("picture " + one)
	await _pause(2.5)
	game.set_process(true)
	Engine.time_scale = 1.0


## Goes into an area nobody has been to.
func _entry() -> void:
	for k: String in ["tx", "ca", "fl"]:
		game.go_map()
		await _pause(1.5)
		_open("entry_" + k)
		await game.enter(k)
		say("step there")
		await _pause(3.0)
		_close("entry_" + k)


## Up, down, in and out.
func _moves() -> void:
	for k: String in ["tx", "ca", "fl"]:
		game.sim.clock = 6.0 * Border.HOUR
		game._hold_weather(k, "clear")
		await game.enter(k)
		await _pause(1.5)
	game.go_map()
	await _pause(1.5)
	for k: String in ["tx", "ca", "fl"]:
		_open("moves_" + k)
		say("step enter")
		await game.enter(k)
		await _pause(2.0)
		say("step land")
		game.land(Vector2(-8, 4))
		await _pause(1.5)
		say("step turn")
		var from := Time.get_ticks_msec()
		var at: float = game.yaw
		while Time.get_ticks_msec() - from < 3000:
			game.yaw = at + TAU * (Time.get_ticks_msec() - from) / 3000.0
			await get_tree().process_frame
		say("step rise")
		game.rise()
		await _pause(1.5)
		say("step far")
		game.height_to = 165
		await _pause(1.5)
		say("step map")
		game.go_map()
		await _pause(1.5)
		_close("moves_" + k)


## Things that turn up while you play.
func _events() -> void:
	var sim: Border = game.sim
	sim.clock = 6.0 * Border.HOUR
	game._hold_weather("tx", "clear")
	await game._stand("tx", -8, 3, -80, -3)
	await _pause(1.5)
	_open("events_tx")
	say("step news")
	sim.areas.tx.press_wait = 0
	sim._call_press(sim.areas.tx, "turned")
	await _pause(6.0)
	say("step trouble")
	await _set_up(func() -> void:
		sim.trouble.on = false
		for i in 300:
			if sim.trouble.start(sim, "tx", "fight", false):
				break
			sim.tick(0.1)
		sim.trouble.on = true)
	await _pause(4.0)
	say("step dust")
	game._hold_weather("tx", "dust:1")
	await _pause(3.0)
	say("step night")
	game._hold_weather("tx", "clear")
	sim.clock = 11.0 * Border.HOUR
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 5000:  # dusk in five seconds
		sim.clock += get_process_delta_time() * Border.HOUR * 0.8
		await get_tree().process_frame
	say("step tower")
	await _set_up(func() -> void: game.desk.shop.stage("build:towerA3+mastC1"))
	await _pause(1.5)
	say("step hire")
	await _set_up(func() -> void: game.desk.shop.stage("build:towerA3+mastC1+agentX1+agentX1"))
	await _pause(2.0)
	_close("events_tx")
	for k: String in ["fl", "ca"]:
		sim.clock = 6.0 * Border.HOUR
		game._hold_weather(k, "clear")
		if k == "fl":
			await game._stand(k, 20, 10, -80, -3)
		else:
			await game._stand(k, -60, 128, 90, -3)
		await _pause(1.5)
		_open("events_" + k)
		say("step boat")
		await _set_up(func() -> void: game.shore.stage("sea_boat", k))
		await _pause(5.0)
		say("step landed")
		await _set_up(func() -> void: game.shore.stage("sea_land", k))
		await _pause(4.0)
		say("step rescue")
		await _set_up(func() -> void: game.shore.stage("sea_tow", k))
		await _pause(4.0)
		say("step storm")
		game._hold_weather(k, "storm:1+wind:1")
		await _pause(4.0)
		_close("events_" + k)


## Everything on your belt, taken out and used for the first time, by day and again at night.
func _tools() -> void:
	var sim: Border = game.sim
	var kit: Kit = game.kit
	sim.trouble.on = false
	for hour: float in [6.0, 15.0]:
		var one := "tools_day" if hour < 12 else "tools_night"
		sim.clock = 6.0 * Border.HOUR
		game._hold_weather("tx", "clear")
		await game._stand("tx", -8, -3, -80, -3)
		var line := func() -> Array: return sim.areas.tx.line().filter(func(g: Border.Group) -> bool: return g.state == "line" and g.path.is_empty() and g.wet == null and g.looks.size() == 1 and g.looks[0] in ["worker", "youth"])
		for i in 6000:
			if line.call().size() > 2:
				break
			sim.tick(0.1)
		var who: Array = line.call()
		sim.clock = hour * Border.HOUR
		await _pause(1.5)
		_open(one)
		for tool: String in Kit.TOOLS:
			var g: Border.Group = who[(0 if tool == "taser" else 1 if tool == "spray" else 2) % who.size()] if who else null
			if g:  # after dark there may be nobody left, and then it is used on the air
				g.talking = true
				say("step walk up")
				game.pos = game.world.at(g.pos.x - 1.3, g.pos.y + 0.2)
				sim.player = Vector2(g.pos.x - 1.3, g.pos.y + 0.2)
				var to: Vector3 = game.world.at(g.pos.x, g.pos.y) - game.pos
				game.yaw = atan2(-to.x, -to.z)
				game.pitch = -0.08
				await _pause(0.8)
			say("step take out " + tool)
			kit.choose(Kit.TOOLS.find(tool))
			await _pause(1.0)
			say("step use " + tool)
			var p: Person = game.folk.person(g, 0) if g else null
			if tool in ["spray", "taser"]:
				for i in 300:  # until the dice say hit
					var was: int = sim.force.rng.state
					if sim.force.rng.randf() < 0.7:
						sim.force.rng.state = was
						break
			if tool in Force.HOW:
				kit.force(tool, p)
				if tool == "cuffs":
					await _pause(5.5)
			elif tool != "hands":
				kit.click()
			await _pause(3.0)
		_close(one)
		sim.force.stop_cuffing()


## The test's own work goes after the picture is drawn and is left out; what the game then has to build is in the next frame, which counts.
func _set_up(work: Callable) -> void:
	await RenderingServer.frame_post_draw
	work.call()
	say("skip")


## Ten minutes of play in one minute stretches, for anything that grows.
func _long() -> void:
	var minutes := int(game.args.get("minutes", "10"))
	for i in minutes:
		var k: String = ["tx", "ca", "fl"][i % 3]
		await game.enter(k)
		await _pause(2.0)
		_open("minute_%d_%s" % [i + 1, k])
		var steps := [["area", 14.0], ["ground", 30.0], ["area", 8.0]]
		for s: Array in steps:
			if s[0] == "ground":
				game.land(Vector2(-8, 4))
				game.auto_move = Vector2(0, 1)
			elif game.mode == "ground":
				game.auto_move = Vector2.ZERO
				game.rise()
			var from := Time.get_ticks_msec()
			while Time.get_ticks_msec() - from < s[1] * 1000:
				if s[0] == "ground":
					game.yaw += get_process_delta_time() * 0.5
				await get_tree().process_frame
		_close("minute_%d_%s" % [i + 1, k])
