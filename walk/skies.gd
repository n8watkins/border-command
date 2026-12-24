class_name Skies
extends Node3D
## Shows and sounds the weather that weather.gd works out: rain and sand in the air, haze and clouds, wet and dusty ground,
## bending plants, the clouds on the country map, rain, wind and thunder.
## In clear weather none of it is drawn.

const DROPS := 4200
## haze per meter of air, how high it reaches, how torn into gusts, its color by day, how much sun it takes, how much of the sky it covers
const AIR := {
	"dust": {"thick": 0.044, "tall": 34.0, "rough": 0.72, "tone": Color(0.64, 0.46, 0.30), "sun": 0.86, "cover": 0.0},
	"fog": {"thick": 0.036, "tall": 30.0, "rough": 0.50, "tone": Color(0.63, 0.66, 0.68), "sun": 0.90, "cover": 0.92},
	"rain": {"thick": 0.0035, "tall": 240.0, "rough": 0.35, "tone": Color(0.46, 0.50, 0.54), "sun": 0.90, "cover": 0.92},
	"storm": {"thick": 0.0105, "tall": 260.0, "rough": 0.55, "tone": Color(0.31, 0.35, 0.385), "sun": 0.93, "cover": 1.0},
	"wind": {"thick": 0.0, "tall": 60.0, "rough": 0.5, "tone": Color(0.55, 0.60, 0.65), "sun": 0.12, "cover": 0.45},
	"heat": {"thick": 0.0008, "tall": 40.0, "rough": 0.2, "tone": Color(1.0, 0.93, 0.82), "sun": 0.0, "cover": 0.0},
}
const FLASH_GAP := [7.0, 16.0]  # seconds between two glows in the clouds: never a flicker

var game: Node3D
var rehearse := false:  # draws everything once, while the browser prepares
	set(on):
		rehearse = on
		_at = ""  # nothing of it stays for the first real visit
var flash := 0.0
var cover := 0.0  # how much of a roof is over you, 0 to 1 (ambience.gd): no rain falls there
var held := false  # for pictures: the lightning at its brightest, straight ahead
var drops: MeshInstance3D
var air: MeshInstance3D
var over: ColorRect  # the country map's weather
var _rain: ShaderMaterial
var _haze: ShaderMaterial
var _map: ShaderMaterial
var _q := {}  # what is shown now, trailing the rules a little
var _at := ""
var _world: World
var _ground: ShaderMaterial
var _leaves: Array[ShaderMaterial] = []
var _sea: ShaderMaterial
var _moved := Vector3.ZERO
var _drift := Vector2.ZERO
var _clouds := Vector2.ZERO
var _t := 0.0
var _gust := 1.0
var _next := 5.0
var _glow := -1.0  # seconds since the last lightning
var _bolt := Vector3(0, 0.3, 1)
var _thunder := -1.0
var _far := 0.0
var _dice := RandomNumberGenerator.new()  # its own, so nothing else changes with it


func build(g: Node3D) -> void:
	game = g
	_dice.seed = 77
	_rain = ShaderMaterial.new()
	_rain.shader = load("res://shaders/drops.gdshader")
	_rain.render_priority = 2
	drops = _node(_streaks(), _rain)
	_haze = ShaderMaterial.new()
	_haze.shader = load("res://shaders/air.gdshader")
	_haze.render_priority = 1
	_haze.set_shader_parameter("noise_t", load("res://tex/noise.png"))
	var q := QuadMesh.new()
	air = _node(q, _haze)
	_map = ShaderMaterial.new()
	_map.shader = load("res://shaders/mapweather.gdshader")
	_map.set_shader_parameter("noise_t", load("res://tex/noise.png"))
	_map.set_shader_parameter("pin", PackedVector2Array(Border.AREAS.map(func(k: String) -> Vector2: return Desk.PIN[k])))
	over = ColorRect.new()
	over.material = _map
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	game.desk.map_pic.add_child(over)


func _node(mesh: Mesh, m: ShaderMaterial) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -5000, Vector3.ONE * 10000)
	n.visible = false
	add_child(n)
	return n


func _streaks() -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var dice := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in DROPS:
		var p := Vector3(r.randf(), r.randf(), r.randf())
		var d := Vector2(r.randf(), r.randf())
		for c: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			v.append(p)
			uv.append(c)
			dice.append(d)
		for k in [0, 1, 2, 2, 1, 3]:
			ix.append(i * 4 + k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = dice
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Before the world sets its light for the hour. dt is real time, on is whether the area is on screen.
func tick(dt: float, on: bool) -> void:
	_t += dt
	var w: Weather = game.sim.weather
	if game.desk.map.visible:
		_map_tick(w)
	if not on:
		drops.visible = false
		air.visible = false
		_sound(dt, {}, 0.0)
		_at = ""  # come back to the weather as it is then
		return
	if _world != game.world:
		_meet(game.world)
	var now := w.now(game.here)
	if rehearse:
		now = {"heat": 0.1, "dust": 0.5, "fog": 0.1, "rain": 0.0, "storm": 0.5, "wind": 0.1, "wet": 0.5}
	if _at != game.here:
		_at = game.here
		_q = now.duplicate()
		_glow = -1.0
		_thunder = -1.0
	for k: String in now:
		_q[k] = move_toward(lerpf(_q[k], now[k], 1.0 - exp(-dt * 2.0)), now[k], dt * 0.01)
	var ground: bool = game.mode == "ground"
	var blow: float = maxf(maxf(_q.dust, _q.wind * 0.8), _q.storm * 0.75)
	_gust = 0.72 + 0.28 * sin(_t * 0.43) * sin(_t * 0.27 + 1.0) + 0.16 * sin(_t * 1.3)
	_lightning(dt, ground)
	_light(blow)
	_air(dt, ground, blow)
	_drops(dt, ground, blow)
	_surfaces(blow)
	_sound(dt, _q, 1.0 if ground else 0.35)


func _meet(w: World) -> void:
	_world = w
	_leaves.clear()
	_ground = null
	_sea = null
	for m: Material in w._mats.values():
		if m is ShaderMaterial and m.shader.resource_path.ends_with("foliage.gdshader"):
			_leaves.append(m)
	for n: Node in w.get_children():
		if n is MeshInstance3D and n.material_override is ShaderMaterial and n.material_override.shader.resource_path.ends_with("sea.gdshader"):
			_sea = n.material_override
		if n.has_meta("ground"):
			_ground = n.mesh.surface_get_material(0)
	if _sea:
		_sea.set_meta("chop", _sea.get_meta("chop", _sea.get_shader_parameter("chop") if _sea.get_shader_parameter("chop") else 1.0))


# ---------------------------------------------------------------- light
## Clouds and dust take the sun away and gray the shade; world.gd puts it into the light of the hour.
func _light(blow: float) -> void:
	var sun := 1.0
	var gloom := 0.0
	for k: String in AIR:
		sun *= 1.0 - AIR[k].sun * _q[k]
	gloom = clampf(maxf(_q.storm, _q.dust * 0.75), 0.0, 1.0)
	_world.sunlight = sun
	_world.gloom = gloom
	_world.gray = clampf(maxf(maxf(_q.storm, _q.rain * 0.8), _q.fog * 0.6), 0.0, 1.0)
	_world.tan_ = _q.dust
	_world.flash = flash
	_world.gale = blow
	_world.sun.shadow_opacity = lerpf(1.0, 0.45, clampf(maxf(maxf(_q.dust, _q.fog), maxf(_q.rain, _q.storm)), 0.0, 1.0))  # a sun behind something throws soft shadows


## A soft glow inside the clouds, seconds apart, and its thunder a while later.
func _lightning(dt: float, ground: bool) -> void:
	if held:
		flash = 1.0
		_bolt = Vector3(-sin(game.yaw), 0.25, -cos(game.yaw)).normalized()
		return
	_next -= dt
	if _q.storm > 0.55 and _next <= 0:
		_next = _dice.randf_range(FLASH_GAP[0], FLASH_GAP[1])
		_glow = 0.0
		var a := _dice.randf_range(-PI, PI)
		if ground:  # more often than not where you can see it
			a = game.yaw + _dice.randf_range(-1.2, 1.2)
		_bolt = Vector3(-sin(a), _dice.randf_range(0.10, 0.45), -cos(a)).normalized()
		_far = _dice.randf()
		_thunder = 1.6 + _far * 2.6
	if _glow >= 0:
		_glow += dt
		flash = smoothstep(0.0, 0.22, _glow) * exp(-maxf(0.0, _glow - 0.22) * 2.6) * (1.0 - 0.45 * _far)
		if _glow > 3.0:
			_glow = -1.0
			flash = 0.0
	else:
		flash = 0.0
	if _thunder > 0:
		_thunder -= dt
		if _thunder <= 0 and not game.auto:
			game.play("thunder%d" % _dice.randi_range(0, 1), (-9.0 if ground else -17.0) - 9.0 * _far, _dice.randf_range(0.82, 1.08))


# ---------------------------------------------------------------- the air
func _air(dt: float, ground: bool, blow: float) -> void:
	var thick := 0.0
	var tone := Vector3.ZERO
	var tall := 0.0
	var rough := 0.0
	var cover := 0.0
	for k: String in AIR:
		var a: Dictionary = AIR[k]
		var part: float = a.thick * _q[k]
		thick += part
		tone += Vector3(a.tone.r, a.tone.g, a.tone.b) * part
		tall += a.tall * part
		rough += a.rough * part
		cover = maxf(cover, a.cover * _q[k])
	air.visible = thick > 0.00005 or cover > 0.01 or rehearse
	if not air.visible:
		return
	tone /= maxf(thick, 0.000001)
	tall = tall / maxf(thick, 0.000001) if thick else 20.0
	rough /= maxf(thick, 0.000001)
	var day: float = 1.0 - _world.dark
	var low := smoothstep(0.35, 0.02, _world.sun_dir.y) * day
	var lk: Color = _world.sun.light_color
	var warm := Vector3(lk.r, lk.g, lk.b)
	tone = tone * Vector3.ONE.lerp(warm, 0.75 * low) * lerpf(1.0, 0.62, low)
	var night := Vector3(0.018, 0.022, 0.032).lerp(Vector3(0.030, 0.023, 0.017), _q.dust)
	tone = night.lerp(tone, smoothstep(0.0, 1.0, day))
	tone += Vector3(0.05, 0.055, 0.07) * flash
	if not ground:  # from above you still have to see your people
		thick *= 0.62
	var way := Vector2(-0.93, 0.37)
	var speed := lerpf(1.1, 11.0, blow) if _q.fog < 0.3 else 1.1
	_drift.x += dt * speed * _gust
	_clouds += way * dt * (0.0016 + 0.0045 * blow)
	var eye: Vector3 = game.cam.position
	_haze.set_shader_parameter("thick", thick)
	_haze.set_shader_parameter("tall", maxf(tall, 4.0))
	_haze.set_shader_parameter("rough", rough)
	_haze.set_shader_parameter("ground", _world.surface(eye.x, eye.z) if ground else _world.at(game.focus.x, game.focus.y).y)
	_haze.set_shader_parameter("grain", Vector2(46, 15) if _q.dust > 0.05 else (Vector2(70, 42) if _q.fog > 0.05 else Vector2(34, 30)))
	_haze.set_shader_parameter("wind", way)
	_haze.set_shader_parameter("drift", Vector2(fmod(_drift.x, 46.0 * 70.0 * 34.0), 0.0))
	_haze.set_shader_parameter("tone", tone)
	_haze.set_shader_parameter("sun", _world.sun_dir)
	_haze.set_shader_parameter("sun_tone", warm * day * maxf(_world.sunlight, 0.12) * (0.55 if _q.dust > _q.fog else 0.4))
	_haze.set_shader_parameter("cover", cover)
	_haze.set_shader_parameter("shade", lerpf(0.022, lerpf(1.0, 0.45, low), day))
	_haze.set_shader_parameter("cloud_drift", _clouds)
	_haze.set_shader_parameter("flash", flash * _q.storm)
	_haze.set_shader_parameter("flash_way", _bolt)
	var at := PackedVector3Array()
	for i in 4:
		at.append((_world.lamps[i][0] as Light3D).global_position)
	_haze.set_shader_parameter("lamp_at", at)
	var lit: float = (_world.lamps[0][0] as Light3D).light_energy / 16.0
	_haze.set_shader_parameter("lamp_tone", Vector3(1.0, 0.80, 0.56) * lit * 0.62)


func _drops(dt: float, ground: bool, blow: float) -> void:
	var wet: float = maxf(_q.storm, _q.rain * 0.55)
	var sand: float = _q.dust
	drops.visible = maxf(wet, sand) > 0.02 or rehearse
	if not drops.visible:
		return
	var size := Vector3(26, 15, 26) if ground else Vector3(70, 34, 70)
	var way := Vector3(-0.93, 0.0, 0.37)
	var fall := way * (1.2 + 5.0 * blow * _gust) + Vector3(0, -9.2 if _q.storm > 0.1 else -7.0, 0)
	if sand > wet:
		fall = way * (9.0 + 9.0 * _gust) + Vector3(0, -0.5, 0)
	_moved += fall * dt / size
	_moved = Vector3(fposmod(_moved.x, 5.0), fposmod(_moved.y, 5.0), fposmod(_moved.z, 5.0))  # a whole number of times for each of the speeds
	var eye: Vector3 = game.cam.position
	var ahead: Vector3 = -game.cam.basis.z
	var day: float = 1.0 - _world.dark
	var tone := Vector3(0.70, 0.76, 0.82) * lerpf(0.035, 0.80, day)
	if sand > wet:
		tone = Vector3(0.86, 0.62, 0.40) * lerpf(0.03, 0.85, day)
	tone += Vector3(0.10, 0.11, 0.14) * flash
	_rain.set_shader_parameter("middle", eye + ahead * (9.0 if ground else minf(game.height * 0.55, 34.0)))
	_rain.set_shader_parameter("size", size)
	_rain.set_shader_parameter("moved", _moved)
	_rain.set_shader_parameter("way", fall)
	_rain.set_shader_parameter("amount", sand if sand > wet else wet)
	_rain.set_shader_parameter("shutter", 0.010 if sand > wet else 0.034)
	_rain.set_shader_parameter("wide", (0.0036 if sand > wet else 0.0036) * (1.0 if ground else 2.2))
	_rain.set_shader_parameter("alpha", 0.50 if sand > wet else (0.55 if ground else 0.34))
	_rain.set_shader_parameter("tone", tone)
	var at := PackedVector3Array()
	var to := PackedVector3Array()
	for i in 4:
		var l: Light3D = _world.lamps[i][0]
		at.append(l.global_position)
		to.append(-l.global_basis.z)
	_rain.set_shader_parameter("lamp_at", at)
	_rain.set_shader_parameter("lamp_way", to)
	var lit: float = (_world.lamps[0][0] as Light3D).light_energy / 16.0
	_rain.set_shader_parameter("lamp_tone", Vector3(1.0, 0.84, 0.62) * lit * 2.4)
	_rain.set_shader_parameter("torch_tone", Vector3(1.0, 0.95, 0.86) * (0.9 if game.torch.visible else 0.0))
	var roofs := PackedVector4Array()
	var high := PackedFloat32Array()
	for i in 4:  # it stays dry under the canopy, the tent and the cells
		if i < _world.lids.size() and is_instance_valid(_world.lids[i]):
			var b: AABB = _world.lids[i].global_transform * _world.lids[i].get_aabb()
			roofs.append(Vector4(b.position.x, b.position.z, b.end.x, b.end.z))
			high.append(b.position.y + b.size.y * 0.6)
		else:
			roofs.append(Vector4.ZERO)
			high.append(-10000.0)
	_rain.set_shader_parameter("roof", roofs)
	_rain.set_shader_parameter("roof_y", high)


# ---------------------------------------------------------------- what it does to everything else
func _surfaces(blow: float) -> void:
	_ground.set_shader_parameter("soak", _q.wet)
	_ground.set_shader_parameter("pelt", maxf(_q.storm, _q.rain * 0.4))
	_ground.set_shader_parameter("dusty", _q.dust)
	_ground.set_shader_parameter("blown_at", _drift.x)
	for m in _leaves:
		m.set_shader_parameter("gale", blow * _gust)
	if _world.flag:
		_world.flag.set_shader_parameter("gale", blow)
	if _sea:
		_sea.set_shader_parameter("chop", _sea.get_meta("chop") * (1.0 + 1.1 * maxf(_q.storm, _q.wind * 0.7)))
	var line := 0.5  # where the horizon is on the screen: far things shimmer there when it is hot
	if game.mode == "ground":
		line = 0.5 + tan(game.look.y) / (2.0 * tan(deg_to_rad(game.cam.fov) / 2.0))
	game.post.set_shader_parameter("shimmer", Vector2(_q.heat * _world.glare, line))


func _map_tick(w: Weather) -> void:
	var a := PackedVector4Array()
	var b := PackedVector2Array()
	for k: String in Border.AREAS:
		var q := w.now(k)
		a.append(Vector4(q.dust, q.fog, q.rain, q.storm))
		b.append(Vector2(q.wind * (1.0 - q.storm), q.heat))
	_map.set_shader_parameter("levels", a)
	_map.set_shader_parameter("more", b)
	_map.set_shader_parameter("t", _t)
	var s := fposmod(_t, 9.0)  # a slow glow in the storm cloud
	_map.set_shader_parameter("flash", 0.55 * smoothstep(0.0, 0.3, s) * exp(-maxf(0.0, s - 0.3) * 2.2))
	over.visible = game.map_zoom < 0.6
	over.modulate.a = 1.0 - smoothstep(0.1, 0.6, game.map_zoom)


## Rain and gale follow what you see; "near" is quieter from above. main.gd keeps the everyday wind.
func _sound(dt: float, q: Dictionary, near: float) -> void:
	var rain: float = maxf(q.get("storm", 0.0), q.get("rain", 0.0) * 0.35) * near * (1.0 - cover)
	var gale: float = maxf(q.get("dust", 0.0), maxf(q.get("wind", 0.0) * 0.55, q.get("storm", 0.0) * 0.45)) * near * lerpf(0.7, 1.1, _gust)
	for s: Array in [["rain", rain, -8.0], ["gale", gale, -9.0]]:
		var p: AudioStreamPlayer = game.sounds[s[0]]
		var now := db_to_linear(p.volume_db)
		var want: float = s[1] * db_to_linear(s[2])
		p.volume_db = linear_to_db(maxf(lerpf(now, want, 1.0 - exp(-dt * 2.5)), 0.0001))
