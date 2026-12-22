extends Node3D
## Line-up of the cast for checking them: godot --path walk res://cast_test.tscn -- out.png move[,move...] [close]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var world := World.new()
	add_child(world)
	world.build()
	var close := a.size() > 2
	var all := [["ortiz", false], ["bell", true], ["mother", true], ["child", false], ["worker", false], ["youth", false], ["elder", false], ["reporter", true], ["camera", false]]
	var mv := a[1].split(",")
	var c := world.line(12.0).x
	var ps: Array[Person] = []
	var cam := Camera3D.new()
	add_child(cam)
	for i in all.size():
		var p := Person.new()
		add_child(p)
		p.setup(world, all[i][0], all[i][1])
		p.position = Vector3(c - 3.6 + i * 0.9, 0, -14.0)
		p.position.y = world.ground(p.position.x, p.position.z)
		p.heading = PI
		p.rotation.y = PI
		p.look = cam
		p.play(mv[i % mv.size()])
		p.acting = 99
		ps.append(p)
	cam.position = Vector3(c, world.ground(c, -9.0) + 1.5, -8.4)
	cam.fov = 60
	if close:
		cam.position = ps[int(a[2])].position + Vector3(0.45, 1.62 if a[2] != "3" else 1.35, 1.15)
		cam.look_at(ps[int(a[2])].position + Vector3(0.25, 1.52 if a[2] != "3" else 1.25, 0))
		cam.fov = 50
	for f in 24:
		for p in ps:
			p.step(0.04, [])
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	print("SHOT ", a[0])
	get_tree().quit()
