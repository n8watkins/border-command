class_name Film
extends RefCounted
## Slow camera moves through the living game, for the film behind the start screen (tools-src/film.sh).
## --film=area,hour,seconds,from,to,look,then,fov[,stage[,weather]];the next one...   A place is u:v:height over the ground.
## The camera goes from "from" to "to" while it turns from "look" to "then". stage is what Shop.stage or Shore.stage takes,
## weather what --smooth takes. Prints where each move starts, in frames. With --stills it only saves its first and last picture.

var game: Node3D


func run(g: Node3D) -> void:
	game = g
	for q: CanvasLayer in game.find_children("*", "CanvasLayer", true, false):  # no text of any kind
		q.offset.y = 1e5
	game.torch_on = false
	var n := 0
	for one: String in game.args.film.split(";"):
		n += 1
		await _move(one.split(","), "film%d" % n)


func _spot(s: String) -> Vector3:
	var c := s.split(":")
	var p: Vector3 = game.world.at(float(c[0]), float(c[1]))
	p.y = game.world.surface(p.x, p.z) + float(c[2])
	return p


func _move(q: PackedStringArray, file: String) -> void:
	var stage := q[8] if q.size() > 8 else ""
	game.sim.clock = fposmod(float(q[1]) - Border.DAWN, 24.0) * Border.HOUR
	if q.size() > 9:
		game._hold_weather(q[0], q[9])
	await game._stand(q[0], -9, -3, 0, 0)
	if stage.begins_with("sea"):
		game.shore.stage(stage, q[0])
		print("FILM they are at ", game.shore._star.pos)
	elif stage:
		game.desk.shop.stage("build:" + stage)
	game.sim.clock = fposmod(float(q[1]) - Border.DAWN, 24.0) * Border.HOUR  # setting a scene takes hours
	var a := [_spot(q[3]), _spot(q[4])]
	var b := [_spot(q[5]), _spot(q[6])]
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 70.0
	lens.dof_blur_far_transition = 110.0
	lens.dof_blur_amount = 0.04
	game.cam.attributes = lens
	var at := [0.0]
	game.film = func() -> void:
		game.you.visible = false
		game.post_rect.visible = false
		game.world.get_node("Motes").visible = false  # a speck close by is a square
		var cam: Camera3D = game.cam
		cam.fov = float(q[7])
		cam.position = a[0].lerp(a[1], at[0])
		cam.look_at(b[0].lerp(b[1], at[0]))
		var t: float = game.clock  # a hand holds it, just
		cam.rotate_object_local(Vector3.RIGHT, (sin(t * 0.9) + 0.5 * sin(t * 2.3 + 1.0)) * 0.0012)
		cam.rotate_object_local(Vector3.UP, (sin(t * 0.7 + 2.0) + 0.4 * sin(t * 1.9)) * 0.0014)
	await game._frames(40)  # the shadows and the light in the air settle
	if game.args.has("stills"):
		for i in 2:
			at[0] = float(i)
			await game._frames(40)
			game.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [file, i])
		print("SHOT ", file)
	else:
		print("FILM ", file, " from ", Engine.get_frames_drawn())
		var from: float = game.clock
		var long := float(q[2])
		while game.clock - from < long:
			at[0] = (game.clock - from) / long
			await game.get_tree().process_frame
		print("FILM ", file, " to ", Engine.get_frames_drawn())
	game.film = Callable()
