class_name World
extends Node3D
## Builds one area from the generated data: ground, fence, crossing, plants, tower, sky and light.

const CELL := 24.0
## sun: degrees right of straight ahead, height; sky: photo and where the sun sits in it
const LOOK := {
	"tx": {"sun": [66.0, 12.5], "color": Color(1.0, 0.71, 0.44), "power": 3.3, "sky": "sky", "sky_sun": 34.8, "haze": Color(0.60, 0.50, 0.48), "air": Color(0.95, 0.84, 0.72), "fog": 0.0045, "warm": 1.16},
	"ca": {"sun": [-62.0, 17.0], "color": Color(1.0, 0.80, 0.58), "power": 3.2, "sky": "sky_ca", "sky_sun": 35.9, "haze": Color(0.62, 0.62, 0.66), "air": Color(0.92, 0.88, 0.84), "fog": 0.007, "warm": 1.12},
	"fl": {"sun": [118.0, 27.0], "color": Color(1.0, 0.90, 0.76), "power": 3.4, "sky": "sky_fl", "sky_sun": 72.3, "haze": Color(0.58, 0.66, 0.72), "air": Color(0.88, 0.93, 0.95), "fog": 0.005, "warm": 1.14},
}
const SEA := {"ca": -13.4, "fl": -2.0}
## How far you get in an area, in (u, v) like the border. land: where you can come down, focus: what the camera above can look at,
## walk: first and last meter ahead, left of the road and right of the fence on foot.
const LIMITS := {
	"tx": {"land": [Vector2(-30, -40), Vector2(22, 60)], "focus": [Vector2(-60, -80), Vector2(46, 150)], "walk": [-9.0, 205.0], "left": 30.0, "right": 44.0},
	"ca": {"land": [Vector2(-205, -185), Vector2(68, 235)], "focus": [Vector2(-205, -185), Vector2(68, 215)], "walk": [-130.0, 300.0], "left": 200.0, "right": 70.0},
	"fl": {"land": [Vector2(-30, -40), Vector2(22, 60)], "focus": [Vector2(-60, -80), Vector2(46, 150)], "walk": [-9.0, 205.0], "left": 30.0, "right": 33.0},
}
const WADE := 0.95  # how deep you can go into the water
const STEEP := 0.95  # rise per meter that nobody climbs

var area := "tx"
var gate := 60.0
var lids: Array[MeshInstance3D] = []  # the roofs over the gate and the tent
var leaves: Array[MeshInstance3D] = []  # the two halves of the gate
var leaf_at := 1.0
var data: Dictionary
var grids: Array[Grid] = []  # the ground you can stand on, finest first
var water := -1000.0  # height of the water, where you can walk into it
var solids := {}  # cell -> Array of Vector3(x, z, radius)
var sun: DirectionalLight3D
var env: Environment
var cam_attr: CameraAttributesPractical
var rotor: Node3D
var heli: Node3D
var beacons: Array[OmniLight3D] = []
var sun_dir: Vector3
var glare := 1.0  # how much the sun can blind the camera
var dark := 0.0  # 1 at night
var lamps: Array = []  # [light, how strong at night]
# what the weather does to the light, set by skies.gd
var sunlight := 1.0  # how much of the sun comes through
var gloom := 0.0  # 1 when it is so dark by day that the lamps are on
var gray := 0.0  # rain and fog
var tan_ := 0.0  # dust
var flash := 0.0  # lightning
var gale := 0.0
var flag: ShaderMaterial
var city: ShaderMaterial
var skyline: ShaderMaterial  # what stands kilometers away
var _sky: ShaderMaterial
var _sky_at := -1.0
var _base := {}
var _models := {}
var _kind := ""

const SOLID := {"boulder_2": 1.1, "boulder_3": 1.3, "boulder_5": 0.55, "boulder_6": 0.55, "saguaro_a": 0.35, "saguaro_b": 0.4, "saguaro_c": 0.3,
	"palm_a": 0.35, "palm_b": 0.35, "cholla_a": 0.45, "cholla_b": 0.35, "pear_a": 0.6, "pear_b": 0.5, "burchellii_medium": 0.9, "burchellii_small": 0.6}
## model or model family -> the scan its textures come from
const SCAN := {"burchellii": "searsia_burchellii", "lucida": "searsia_lucida", "othonna": "othonna_cerarioides", "rooibos": "wild_rooibos_bush", "grass": "grass_medium_02",
	"branch": "dry_branches_medium_01", "boulder_2": "namaqualand_boulder_02", "boulder_3": "namaqualand_boulder_03", "boulder_5": "namaqualand_boulder_05",
	"boulder_6": "namaqualand_boulder_06", "rock_a": "namaqualand_boulders_01", "rock_b": "namaqualand_boulders_01", "rock_c": "namaqualand_rocks_01", "stone": "namaqualand_stones_01"}
## kind prefix -> [near distance, far distance, near casts shadow, far casts shadow]
const RANGE := {"grass": [26.0, 60.0, true, false], "stone": [14.0, 38.0, false, false], "rock": [40.0, 110.0, true, false], "branch": [30.0, 70.0, true, false],
	"rooibos": [32.0, 420.0, true, true], "lucida": [38.0, 520.0, true, true], "othonna": [34.0, 420.0, true, true], "burchellii": [48.0, 620.0, true, true],
	"palm": [55.0, 900.0, true, true], "boulder": [45.0, 400.0, true, true], "saguaro": [60.0, 900.0, true, true], "cholla": [30.0, 160.0, true, true], "pear": [22.0, 160.0, true, true]}


class Grid:
	var x0 := 0.0
	var s0 := 0.0
	var step := 1.0
	var nx := 0
	var ns := 0
	var h := PackedFloat32Array()

	func _init(info: Dictionary) -> void:
		x0 = info.x0
		s0 = info.s0
		step = info.step
		nx = int(info.nx)
		ns = int(info.ns)
		h.resize(nx * ns)

	func holds(x: float, s: float) -> bool:
		return x >= x0 and s >= s0 and x < x0 + (nx - 1) * step and s < s0 + (ns - 1) * step

const PATCHED := {"lucida": "lucida_e", "othonna": "othonna_e", "burchellii": "burchellii_small", "palm": "palm_a"}


func build(area_: String) -> void:
	area = area_
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s/world.json" % area))
	gate = data.gate
	if data.has("shore"):
		water = data.shore.level
	visible = false
	_light()
	_ground()
	await _breathe()
	_mountains()
	await _scatter()
	await _breathe()
	await _fence()
	_set_pieces()
	_site()
	await _breathe()
	if area in SEA:
		_sea()
	if area == "fl":
		_harbor()
	if area == "ca":
		_bay()
	_dust()
	if simple():
		await _breathe()
		await _one_site()
		for n: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			if n.material_override == null and not range(n.get_surface_override_material_count()).any(func(i: int) -> bool: return n.get_surface_override_material(i) != null):
				n.mesh = _flat(n.mesh)
				await _turn()
		await _one_shadow()
	visible = true


## The start screen shows while a browser loads and shares its one thread, so let it have a turn now and then.
func _breathe() -> void:
	if simple() and is_inside_tree():
		await get_tree().process_frame


## After making a model out of another one, which reads that one back from the graphics card: one in each frame, so that the card is never held up for long.
func _turn() -> void:
	if _made:
		_made = false
		await _breathe()


var _made := false


## True in a browser, where Godot has only its simpler renderer: no lit air, no automatic exposure.
static func simple() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func tex(n: String) -> Texture2D:
	return load("res://tex/" + n)


# ---------------------------------------------------------------- light and sky
func _light() -> void:
	var lk: Dictionary = LOOK[area]
	var az := deg_to_rad(lk.sun[0])
	var el := deg_to_rad(lk.sun[1])
	sun_dir = Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.transform = Transform3D().looking_at(-sun_dir)
	sun.light_color = lk.color
	sun.light_energy = lk.power
	sun.light_angular_distance = 0.12  # any wider and the fence's stripes blur away
	sun.light_volumetric_fog_energy = 1.5
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 170.0
	sun.directional_shadow_split_1 = 0.055
	sun.directional_shadow_split_2 = 0.16
	sun.directional_shadow_split_3 = 0.42
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.85

	env = Environment.new()
	var sky := Sky.new()
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://shaders/sky.gdshader")
	_sky.set_shader_parameter("photo", load("res://tex/%s.hdr" % lk.sky))
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, -deg_to_rad(lk.sun[0] - lk.sky_sun), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00042
	env.fog_light_color = lk.haze
	env.fog_light_energy = 0.75
	env.fog_sun_scatter = 0.05
	env.fog_aerial_perspective = 0.45
	env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = lk.fog
	env.volumetric_fog_albedo = lk.air
	env.volumetric_fog_anisotropy = 0.72
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.12
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = lk.warm
	cam_attr = CameraAttributesPractical.new()
	cam_attr.auto_exposure_enabled = true
	cam_attr.auto_exposure_scale = 0.42
	cam_attr.auto_exposure_speed = 1.1
	cam_attr.auto_exposure_min_sensitivity = 60.0
	cam_attr.auto_exposure_max_sensitivity = 420.0
	if simple():
		_simple_light()
	_base = {"ambient": env.ambient_light_energy, "fog": env.fog_light_energy, "exposure": env.tonemap_exposure}
	env.ambient_light_color = Color(0.22, 0.27, 0.38)
	var we := WorldEnvironment.new()
	we.environment = env
	we.camera_attributes = cam_attr
	add_child(we)


## Puts sun, moon, sky, haze and lamps where they are at this time of day.
func set_hour(h: float) -> void:
	var lk: Dictionary = LOOK[area]
	var up := h > 6.0 and h < 18.5
	var el := 52.0 * sin(PI * (h - 6.0) / 12.5) if up else -40.0 * sin(PI * fposmod(h - 18.5, 24.0) / 11.5)
	# the sun ends the day where the photo of the evening sky has it
	var az := deg_to_rad(float(lk.sun[0]) + (17.5 - clampf(h, 5.0, 19.5)) * 13.0 * (1.0 if lk.sun[0] > 0 else -1.0))
	var e := deg_to_rad(el)
	sun_dir = Vector3(sin(az) * cos(e), sin(e), -cos(az) * cos(e))
	var moon := Vector3(-sin(az + 0.6) * 0.72, 0.69, cos(az + 0.6) * 0.72).normalized()
	var high := smoothstep(16.0, 32.0, el)
	dark = 1.0 - smoothstep(-9.0, 3.0, el)
	glare = smoothstep(-1.0, 8.0, el) * (1.0 - 0.6 * high)
	if el > -3.0:
		sun.transform = Transform3D().looking_at(-sun_dir)
		sun.light_color = (lk.color as Color).lerp(Color(1.0, 0.95, 0.88), high)
		sun.light_energy = lk.power * smoothstep(-1.5, 9.0, el) * (1.0 + 0.15 * high)
	else:
		sun.transform = Transform3D().looking_at(-moon)
		sun.light_color = Color(0.58, 0.70, 1.0)
		sun.light_energy = (0.34 if simple() else 0.22) * (1.0 - smoothstep(-10.0, -4.0, el))
	if simple():  # with no sun at all every surface needs another shader, and preparing those stopped the game for three seconds at dusk
		sun.light_energy = maxf(sun.light_energy, 0.002)
	sun.visible = sun.light_energy > 0.001 if simple() else sun.light_energy > 0.005
	env.ambient_light_energy = _base.ambient * lerpf(1.0, 1.2, high)
	env.ambient_light_sky_contribution = 1.0 - 0.75 * dark
	env.fog_light_color = (lk.haze as Color).lerp(Color(0.62, 0.70, 0.80), high * 0.6).lerp(Color(0.055, 0.075, 0.13), dark)
	env.fog_light_energy = _base.fog * (1.0 - 0.45 * dark)
	env.adjustment_saturation = lk.warm * (1.0 - 0.35 * dark)  # eyes and cameras lose color in the dark
	env.tonemap_exposure = _base.exposure * (1.0 - 0.18 * high + 0.25 * dark)
	env.volumetric_fog_density = lk.fog * (1.0 - 0.65 * high) * (1.0 - 0.5 * dark)
	_weather(high)
	var lit := maxf(1.0 - smoothstep(1.0, 12.0, el), 0.6 * smoothstep(0.45, 0.8, gloom))
	for l in lamps:
		l[0].light_energy = l[1] * lit
		l[0].visible = lit > 0.02
	if city:
		city.set_shader_parameter("lit", 0.12 + 0.9 * dark)
	if skyline:
		skyline.set_shader_parameter("dark", dark)
	if absf(h - _sky_at) > 0.06:  # a new sky is costly, so it moves in small steps
		_sky_at = h
		env.sky_rotation = Vector3(0, -(az - deg_to_rad(float(lk.sky_sun))), 0)
		var to := Basis.from_euler(env.sky_rotation).inverse()
		_sky.set_shader_parameter("sun", to * sun_dir)
		_sky.set_shader_parameter("moon", to * moon)
		_sky.set_shader_parameter("day", high)
		_sky.set_shader_parameter("night", dark)
		_sky.set_shader_parameter("cover", maxf(1.0 - sunlight, gray))
		_sky.set_shader_parameter("dust", tan_)


## The light of the hour, as it comes through clouds, rain or dust.
func _weather(high: float) -> void:
	glare *= sunlight * sunlight
	if sunlight > 0.999 and gray < 0.001 and tan_ < 0.001:
		return
	var by_day := 1.0 - dark
	sun.light_energy *= sunlight
	sun.light_color = sun.light_color.lerp(Color(1.0, 0.62, 0.34), tan_ * 0.6 * by_day)
	env.ambient_light_energy *= lerpf(1.0, 0.80, gray) * lerpf(1.0, 0.92, tan_) + 0.22 * flash
	env.fog_light_color = env.fog_light_color.lerp(Color(0.40, 0.44, 0.48), gray * 0.8 * by_day).lerp(Color(0.62, 0.43, 0.27), tan_ * 0.8 * by_day)
	env.adjustment_saturation *= 1.0 - 0.20 * gray
	env.tonemap_exposure *= 1.0 + 0.10 * high * maxf(gray, tan_)


## The browser's stand-in for lit air and automatic exposure: brighter shade, warmer haze, and half the shadow work.
func _simple_light() -> void:
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.16
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 3.0  # coarser shadows draw stripes on the ground without this
	env.ambient_light_energy = 1.25
	env.tonemap_exposure = 1.12
	env.adjustment_contrast = 1.0
	env.fog_density = 0.0032
	env.fog_sun_scatter = 0.2
	env.fog_light_energy = 0.9
	env.fog_aerial_perspective = 0.3
	env.fog_sky_affect = 0.22


# ---------------------------------------------------------------- ground
func _ground_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	for k in ["dirt_d", "dirt_n", "dirt_arm", "gravel_d", "gravel_n", "gravel_arm", "rocky_d", "rocky_n"]:
		m.set_shader_parameter(k, tex(k + ".jpg"))
	m.set_shader_parameter("tread", tex("tread.png"))
	m.set_shader_parameter("noise_t", tex("noise.png"))
	m.set_shader_parameter("gate", gate)
	m.set_shader_parameter("harbor", float(area == "fl"))
	m.set_shader_parameter("green", float(area == "ca"))
	m.set_shader_parameter("beach", -11.0 if area == "ca" else -100.0)
	m.set_shader_parameter("tide", water)
	if simple():  # without lit air the asphalt reads as a black hole and the sand on it as rust
		m.set_shader_parameter("tar_tone", 0.19)
		m.set_shader_parameter("blown", 0.22)
	return m


func _ground() -> void:
	var mat := _ground_material()
	for part in ["far", "mid", "near"]:
		if not part in data:
			continue
		var info: Dictionary = data[part]
		var bytes := FileAccess.get_file_as_bytes("res://data/%s/%s.bin" % [area, part])
		var raw := _unpack(bytes, info) if "unit" in info else bytes.to_float32_array()
		var nx := int(info.nx)
		var ns := int(info.ns)
		var st := float(info.step)
		if part != "far":
			var g := Grid.new(info)
			for i in nx * ns:
				g.h[i] = raw[i * 6]
			grids.push_front(g)
		var gone: float = info.get("low", -INF)  # ground nobody sees is left out
		var cs := 100 if simple() else 50
		for cz in range(0, ns - 1, cs):
			for cx in range(0, nx - 1, cs):
				var w := mini(cs, nx - 1 - cx) + 1
				var h := mini(cs, ns - 1 - cz) + 1
				var v := PackedVector3Array()
				var n := PackedVector3Array()
				var uv := PackedVector2Array()
				var ix := PackedInt32Array()
				for j in h:
					for i in w:
						var q := ((cz + j) * nx + cx + i) * 6
						v.append(Vector3(info.x0 + (cx + i) * st, raw[q], -(info.s0 + (cz + j) * st)))
						n.append(Vector3(raw[q + 1], raw[q + 2], raw[q + 3]))
						uv.append(Vector2(raw[q + 4], raw[q + 5]))
				for j in h - 1:
					for i in w - 1:
						var a := j * w + i
						if minf(minf(v[a].y, v[a + 1].y), minf(v[a + w].y, v[a + w + 1].y)) <= gone:
							continue
						ix.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
				if ix.is_empty():
					continue
				var arr := []
				arr.resize(Mesh.ARRAY_MAX)
				arr[Mesh.ARRAY_VERTEX] = v
				arr[Mesh.ARRAY_NORMAL] = n
				arr[Mesh.ARRAY_TEX_UV] = uv
				arr[Mesh.ARRAY_INDEX] = ix
				var am := ArrayMesh.new()
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				am.surface_set_material(0, mat)
				var mi := MeshInstance3D.new()
				mi.mesh = am
				mi.set_meta("ground", true)
				if part == "far" and "mid" in data:  # too far out to throw a shadow on anything you see
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mi)


## The packed ground of world.py's grid16, laid out like the other files: height, normal, distance from road and fence.
func _unpack(b: PackedByteArray, info: Dictionary) -> PackedFloat32Array:
	var nx := int(info.nx)
	var ns := int(info.ns)
	var n := nx * ns
	var rows := b.slice(0, ns * 8).to_float32_array()
	var hs := ns * 8
	var ns_x := hs + n * 2
	var ns_z := ns_x + n
	var out := PackedFloat32Array()
	out.resize(n * 6)
	for j in ns:
		for i in nx:
			var k := j * nx + i
			var q := k * 6
			var a := b.decode_s8(ns_x + k) / 127.0
			var c := b.decode_s8(ns_z + k) / 127.0
			var x: float = info.x0 + i * info.step
			out[q] = info.low + b.decode_u16(hs + k * 2) * info.unit
			out[q + 1] = a
			out[q + 2] = sqrt(maxf(0.0, 1.0 - a * a - c * c))
			out[q + 3] = c
			out[q + 4] = x - rows[j * 2]
			out[q + 5] = x - rows[j * 2 + 1]
	return out


## Ground height at a point, smooth between samples.
func ground(x: float, z: float) -> float:
	var g := grids[-1]
	for q in grids:
		if q.holds(x, -z):
			g = q
			break
	var fx := clampf((x - g.x0) / g.step, 0, g.nx - 1.001)
	var fs := clampf((-z - g.s0) / g.step, 0, g.ns - 1.001)
	var i := int(fx)
	var j := int(fs)
	var u := fx - i
	var w := fs - j
	var nx := g.nx
	var a := j * nx + i
	return lerpf(lerpf(g.h[a], g.h[a + 1], u), lerpf(g.h[a + nx], g.h[a + nx + 1], u), w)


## The ground, or the water over it.
func surface(x: float, z: float) -> float:
	return maxf(ground(x, z), water)


## Which way is up at a point (x, z), and by how much per meter.
func slope(p: Vector2) -> Vector2:
	return Vector2(ground(p.x + 0.6, p.y) - ground(p.x - 0.6, p.y), ground(p.x, p.y + 0.6) - ground(p.x, p.y - 0.6)) / 1.2


## One step from `was` to `p` (x, z), held back by deep water and by a face too steep to walk on.
func footing(was: Vector2, p: Vector2) -> Vector2:
	if water < -999.0:
		return p
	var up := slope(p)
	if up.length() > STEEP and up.length() > slope(was).length():
		var n := up.normalized()
		p -= n * (p - was).dot(n)  # along the face
		if slope(p).length() > STEEP:
			p = was
	for i in 3:  # back to where you can still stand
		var under := water - WADE - ground(p.x, p.y)
		if under <= 0:
			break
		up = slope(p)
		p += up.normalized() * minf(0.5, under / maxf(up.length(), 0.02))
	return p


## The closest place toward the gate where someone can stand, for a spot (u, v).
func dry(p: Vector2) -> Vector2:
	if water < -999.0:
		return p
	var home := Vector2(9.0 if p.x > 0 else -9.0, 0)
	for i in 400:
		var a := at(p.x, p.y)
		if a.y > water - WADE * 0.6 and slope(Vector2(a.x, a.z)).length() < STEEP or p.distance_to(home) < 1.0:
			break
		p = p.move_toward(home, 0.7)
	return p


## Road center and fence line, by distance ahead.
func line(s: float) -> Vector2:
	var p: Array = data.path
	var f := clampf(s - p[0][0], 0, p.size() - 1.001)
	var i := int(f)
	return Vector2(p[i][1], p[i][2]).lerp(Vector2(p[i + 1][1], p[i + 1][2]), f - i)


func _mountains() -> void:
	var cols := [Color(0.20, 0.15, 0.115), Color(0.20, 0.155, 0.14), Color(0.21, 0.17, 0.17)]
	if area != "tx":
		cols = [Color(0.10, 0.12, 0.075), Color(0.13, 0.14, 0.12), Color(0.16, 0.17, 0.18)]
	for k in data.rings.size():
		var ring: Dictionary = data.rings[k]
		var n: int = ring.h.size()
		var r: float = ring.r
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := [[1.0, -40.0, 0.0], [1.03, 0.0, 0.35], [1.07, 0.0, 0.72], [1.10, 0.0, 1.0], [1.2, 0.0, 0.55]]
		for row in rows.size():
			for i in n + 1:
				var a := TAU * i / n
				var hh: float = ring.h[i % n]
				var hn: float = ring.h[(i + row * 2 + 1) % n]
				var fold: float = (hn - hh) * 0.9
				var rr: float = r * rows[row][0] + fold * 1.6 * (1.0 if row in [1, 2] else 0.0)
				st.add_vertex(Vector3(sin(a) * rr, rows[row][1] + hh * rows[row][2] + (fold * 0.25 if row == 2 else 0.0), -cos(a) * rr))
		for row in rows.size() - 1:
			for i in n:
				var a := row * (n + 1) + i
				var b := a + n + 1
				for q in [a, b, a + 1, a + 1, b, b + 1]:
					st.add_index(q)
		st.generate_normals()
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[k]
		m.roughness = 1.0
		m.metallic_specular = 0.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


# ---------------------------------------------------------------- models
func model(file: String) -> Dictionary:
	if file in _models:
		return _models[file]
	var out := {}
	var root: Node = load("res://models/%s.glb" % file).instantiate()
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = c.mesh
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, _material(file, mesh.surface_get_material(i)))
		out[String(c.name)] = mesh
	root.free()
	_models[file] = out
	return out


var _mats := {}


func _material(file: String, src: Material) -> Material:
	var n := src.resource_name if src else ""
	var key := (file if file in SCAN else file.get_slice("_", 0)) + ":" + n
	if key in _mats:
		return _mats[key]
	var out: Material = src
	if n in ["rust"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/rust.gdshader")
		for k in ["rust_d", "rust_n", "rust_arm"]:
			m.set_shader_parameter(k, tex(k + ".jpg"))
		m.set_shader_parameter("noise_t", tex("noise.png"))
		out = m
	elif n.ends_with("leaves") or n.ends_with("twigs") or n.begins_with("grass"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/foliage.gdshader")
		m.set_shader_parameter("albedo_t", tex("scan/%s_d.png" % SCAN[file.get_slice("_", 0)]))
		var look := {"grass": [Color(0.95, 0.84, 0.66), 0.25, 0.55], "rooibos": [Color(1.35, 1.25, 0.95), 0.45, 0.5], "lucida": [Color(1.25, 1.2, 0.9), 0.42, 0.55],
			"othonna": [Color(1.2, 1.2, 1.0), 0.35, 0.4], "burchellii": [Color(1.5, 1.35, 0.85), 0.5, 0.7]}
		var l: Array = look.get(file.get_slice("_", 0), [Color.WHITE, 0.4, 0.5])
		if area != "tx":  # by the sea they are green, not the straw of the desert
			l = [Color(0.86, 0.88, 0.84), 0.0, l[2] * 0.5]
		m.set_shader_parameter("tint", l[0])
		m.set_shader_parameter("dry", l[1])
		m.set_shader_parameter("glow", l[2])
		m.set_shader_parameter("sway", 3.0 if n.begins_with("grass") else 1.0)
		out = m
	elif file in SCAN or file.get_slice("_", 0) in SCAN:
		var scan: String = SCAN.get(file, SCAN.get(file.get_slice("_", 0)))
		var path := "scan/%s_d" % scan
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex(path + (".jpg" if ResourceLoader.exists("res://tex/" + path + ".jpg") else ".png"))
		m.albedo_color = Color(1.0, 0.86, 0.72) if file.begins_with("stone") or file == "rock_c" else Color(1.0, 0.94, 0.86)
		m.normal_enabled = true
		m.normal_texture = tex("scan/%s_n.jpg" % scan)
		m.roughness = 0.92
		m.metallic_specular = 0.25
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		out = m
	elif n == "saguaro" or n == "pear":
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex(n + ".png")
		m.albedo_color = Color(0.80, 0.70, 0.55) if n == "pear" else Color(0.74, 0.76, 0.66)
		m.roughness = 0.72
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		out = m
	elif n == "spine":
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.72, 0.42)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(0.85, 0.62, 0.3)
		out = m
	elif n == "concrete":
		src.albedo_color = Color(0.36, 0.28, 0.21)
	elif n == "carglass" or n == "darkglass":
		src.roughness = 0.06
		src.metallic_specular = 0.9
	elif n == "paint":
		src.clearcoat_enabled = true
		src.clearcoat = 0.5
	out.resource_name = n  # the areas share the models, so the next one finds this material in place of the first
	_mats[key] = out
	return out


func _pick(m: Dictionary, prefix: String) -> Mesh:
	for k in m:
		if k.begins_with(prefix):
			return m[k]
	return null


func _multi(mesh: Mesh, xf: Array, from: float, to: float, shadow: bool, origin: Vector3) -> MultiMeshInstance3D:
	if mesh == null or xf.is_empty():
		return null
	if simple():  # all of them from the same point, so that it is not told to the graphics card again for every draw; distances count from the middle anyway
		origin = Vector3.ZERO
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		var t: Transform3D = xf[i]
		t.origin -= origin
		mm.set_instance_transform(i, t)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.set_meta("kind", _kind)
	n.position = origin
	n.visibility_range_begin = from
	n.visibility_range_end = to
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _patch(key: Array) -> Array:
	return [PATCHED.get(key[0].get_slice("_", 0), key[0]), floori(key[1] / 3.0), floori(key[2] / 3.0)]


func _scatter() -> void:
	var cells := {}
	var wide: Grid = grids[-1] if "mid" in data else null
	var patches := {}  # the same plants over three cells by three, one kind and one draw per patch, for when you are far away
	for p in data.points:
		var close: bool = wide.holds(p[1], -p[3]) if wide else absf(p[3]) < 245
		var size := CELL if close else CELL * 4
		var key := [p[0], floori(p[1] / size), floori(p[3] / size), size]
		var b := Basis(Vector3.UP, p[4]).scaled(Vector3.ONE * p[5])
		if p[0].begins_with("stone") or p[0].begins_with("rock") or p[0].begins_with("boulder"):
			b = b * Basis(Vector3.RIGHT, sin(p[4] * 7.0) * 0.25)
		if not key in cells:
			cells[key] = []
		var xf := Transform3D(b, Vector3(p[1], p[2], p[3]))
		cells[key].append(xf)
		if wide and close and not simple() and key[0].get_slice("_", 0) in PATCHED:
			var pk := _patch(key)
			if not pk in patches:
				patches[pk] = []
			patches[pk].append(xf)
		if p[0] in SOLID:
			var c := Vector2i(floori(p[1] / 4), floori(p[3] / 4))
			if not c in solids:
				solids[c] = []
			solids[c].append(Vector3(p[1], p[3], SOLID[p[0]] * p[5]))
	if simple():
		await _scatter_simple(cells)
		return
	var over := {}
	for pk in patches:
		var r: Array = RANGE[pk[0].get_slice("_", 0)]
		_kind = pk[0].get_slice("_", 0)
		var o := Vector3((pk[1] + 0.5) * CELL * 3, patches[pk][0].origin.y, (pk[2] + 0.5) * CELL * 3)
		over[pk] = _multi(_pick(model(pk[0]), "far_"), patches[pk], 95.0, r[1], false, o)
	for key in cells:
		var r: Array = RANGE[key[0].get_slice("_", 0)]
		_kind = key[0].get_slice("_", 0)
		var m := model(key[0])
		var size: float = key[3]
		var xf: Array = cells[key]
		var o := Vector3((key[1] + 0.5) * size, xf[0].origin.y, (key[2] + 0.5) * size)
		if size == CELL:
			for n: MultiMeshInstance3D in [_multi(_pick(m, "near_"), xf, 0, r[0], r[2], o), _multi(_pick(m, "far_"), xf, r[0], r[1], r[3], o)]:
				if n and _patch(key) in over:
					n.visibility_parent = n.get_path_to(over[_patch(key)])  # shown only while the patch is not
		else:
			_multi(_pick(m, "far_"), xf, 0, r[1] + 300, false, o)


## The browser spends its time on the number of draws, not on what is in them. So there, detail starts closer in, only what is near
## throws a shadow, and the farther away plants are the more of them share one draw: every shape by itself up close, then one shape
## per kind and cell, then patches of three by three cells, then of nine by nine. Of each place only one of these shows at a time.
func _scatter_simple(cells: Dictionary) -> void:
	const EXACT := 45.0  # from here all bushes of a kind have the same shape
	var tiers := {}  # [model, cells across, x, z] -> where they stand
	for key: Array in cells:
		var kind: String = key[0].get_slice("_", 0)
		var name_: String = "rooibos_a" if kind == "rooibos" else PATCHED.get(kind, key[0])
		var many: Array = [3, 9] if key[3] == CELL else [0]
		if RANGE[kind][1] < 150.0 and key[3] == CELL:
			continue
		if name_ != key[0] or kind in PATCHED or kind == "rooibos":
			many.push_front(1)
		for k: int in many if key[3] == CELL else [0]:
			var t: Array = [name_, k, floori(key[1] / float(k)), floori(key[2] / float(k))] if k else [name_, 0, key[1], key[2]]
			tiers.get_or_add(t, []).append_array(cells[key])
	for t: Array in tiers:  # first every model, one in each frame, and then the many places they stand
		var mesh := _joined(_pick(model(t[0]), "far_"), true)
		await _turn()
		for share: float in [THIN[t[1]]] if t[1] else [THIN[3], THIN[9]]:
			_thin(mesh, share)
			await _turn()
	for key: Array in cells:
		if key[3] == CELL:
			_joined(_pick(model(key[0]), "far_"), true)
			await _turn()
			_joined(_pick(model(key[0]), "near_"), false)
			await _turn()
	var shown := {}
	for t: Array in tiers:
		var kind: String = t[0].get_slice("_", 0)
		_kind = kind
		var size: float = CELL * (t[1] if t[1] else 4)
		var o := Vector3((t[2] + 0.5) * size, tiers[t][0].origin.y, (t[3] + 0.5) * size)
		var end: float = RANGE[kind][1] * 0.7 if t[1] else RANGE[kind][1] + 300.0
		var mesh := _joined(_pick(model(t[0]), "far_"), true)
		if t[1]:
			shown[t] = _multi(_thin(mesh, THIN[t[1]]), tiers[t], {1: EXACT, 3: 95.0, 9: 250.0}[t[1]], end, false, o)
		else:
			_multi(_thin(mesh, THIN[3]), tiers[t], 0, 200, false, o)
			_multi(_thin(mesh, THIN[9]), tiers[t], 200, end, false, o)
	for t: Array in tiers:
		if t[1] in [1, 3]:
			_under(shown[t], shown, t[0], t[1] * 3, t[2] / 3.0, t[3] / 3.0)
	for key: Array in cells:
		if key[3] != CELL:
			continue
		var kind: String = key[0].get_slice("_", 0)
		_kind = kind
		var r: Array = RANGE[kind]
		var name_: String = "rooibos_a" if kind == "rooibos" else PATCHED.get(kind, key[0])
		var xf: Array = cells[key]
		var o := Vector3((key[1] + 0.5) * CELL, xf[0].origin.y, (key[2] + 0.5) * CELL)
		var m := model(key[0])
		var alone: bool = not [name_, 1, key[1], key[2]] in shown
		var shade: MultiMeshInstance3D = null
		if r[2] and r[0] > 26.0:  # the lighter shape throws the shadow: one draw, and a tenth of the triangles
			shade = _multi(_joined(_pick(m, "far_"), true), xf, 0, r[0] * 0.55, true, o)
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for n: MultiMeshInstance3D in [shade, _multi(_joined(_pick(m, "near_"), false), xf, 0, r[0] * 0.55, false, o),
				_multi(_joined(_pick(m, "far_"), true), xf, r[0] * 0.55, r[1] * 0.7 if alone else EXACT, false, o)]:
			_under(n, shown, name_, 3, key[1] / 3.0, key[2] / 3.0)


## Shows n only while the bigger patch it belongs to is too close to show itself.
func _under(n: GeometryInstance3D, shown: Dictionary, name_: String, k: int, x: float, z: float) -> void:
	var t := [name_, k, floori(x), floori(z)]
	if n and t in shown:
		n.visibility_parent = n.get_path_to(shown[t])


var _join := {}


## The same model with fewer materials, for fewer draws: leaves and twigs in one, and with all of it the stems too.
func _joined(mesh: Mesh, all: bool) -> Mesh:
	if mesh == null:
		return null
	var leafy := func(i: int) -> bool: return mesh.surface_get_material(i) is ShaderMaterial
	var count := range(mesh.get_surface_count()).filter(leafy).size()
	if count == 0 or mesh.get_surface_count() == 1:
		return _flat(mesh, all)
	if [mesh, all] in _join:
		return _join[[mesh, all]]
	_made = true
	var out := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf: Material
	for i in mesh.get_surface_count():
		if all or leafy.call(i):
			st.append_from(mesh, i, Transform3D.IDENTITY)
			if leafy.call(i):
				leaf = mesh.surface_get_material(i)
	st.set_material(leaf)
	st.commit(out)
	for i in mesh.get_surface_count():
		if not all and not leafy.call(i):
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
			out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(i))
	_join[[mesh, all]] = out
	return out


var _flats := {}


## The same model with all its plain one-color materials in one, see flat.gdshader. rough: also those that let light through.
func _flat(mesh: Mesh, rough := false) -> Mesh:
	if not mesh is ArrayMesh or mesh.get_surface_count() < 2:
		return mesh
	if [mesh, rough] in _flats:
		return _flats[[mesh, rough]]
	var plain := range(mesh.get_surface_count()).filter(func(i: int) -> bool:
		var m := mesh.surface_get_material(i) as StandardMaterial3D
		return m and not (m.albedo_texture or m.normal_enabled or m.emission_enabled or m.clearcoat_enabled or m.transparency or m.shading_mode != 1 or m.vertex_color_use_as_albedo or m.backlight_enabled and not rough) and mesh.surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES)
	var out := mesh
	if plain.size() > 1:
		_made = true
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tone := PackedColorArray()
		var gloss := PackedVector2Array()
		var kind := PackedVector2Array()
		for i: int in plain:
			var m: StandardMaterial3D = mesh.surface_get_material(i)
			st.append_from(mesh, i, Transform3D.IDENTITY)
			var n := tone.size() + (mesh as ArrayMesh).surface_get_array_len(i)
			tone.append_array(_same(n - tone.size(), m.albedo_color))
			gloss.append_array(_same(n - gloss.size(), Vector2(m.metallic_specular, 0)))
			kind.append_array(_same(n - kind.size(), Vector2(m.roughness, m.metallic)))
		var arrays := st.commit_to_arrays()
		arrays[Mesh.ARRAY_COLOR] = tone
		arrays[Mesh.ARRAY_TEX_UV] = gloss
		arrays[Mesh.ARRAY_TEX_UV2] = kind
		arrays[Mesh.ARRAY_TANGENT] = null
		out = ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if not "flat" in _mats:
			_mats.flat = ShaderMaterial.new()
			_mats.flat.shader = load("res://shaders/flat.gdshader")
		out.surface_set_material(0, _mats.flat)
		for i in mesh.get_surface_count():
			if not i in plain:
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
				out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(i))
	_flats[[mesh, rough]] = out
	return out


func _same(n: int, what: Variant) -> Variant:
	var list: Variant = PackedColorArray() if what is Color else PackedVector2Array()
	list.resize(n)
	list.fill(what)
	return list


## How many of its twigs and leaves a plant keeps in a browser when it is drawn in patches of one cell, of three by three and of nine by nine.
## A bush a hundred meters away is ten pixels high and had 850 triangles, and there are thousands of them.
const THIN := {1: 0.6, 3: 0.3, 9: 0.1}

var _thinned := {}


## The same plant with a share of its twigs and leaves, each so much bigger that it stays as full. Whatever is a large part of it stays.
func _thin(mesh: Mesh, share: float) -> Mesh:
	if mesh == null or mesh.get_surface_count() != 1 or mesh.surface_get_array_index_len(0) < 900:
		return mesh
	if [mesh, share] in _thinned:
		return _thinned[[mesh, share]]
	_made = true
	var arrays := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var up := range(v.size())  # corners at the same place belong together, and so do those of one triangle
	var top := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	var at := {}
	for i in v.size():
		up[i] = at.get_or_add(v[i].snapped(Vector3.ONE * 0.0005), i)
	for t in range(0, ix.size(), 3):
		up[top.call(ix[t + 1])] = top.call(ix[t])
		up[top.call(ix[t + 2])] = top.call(ix[t])
	var boxes := {}  # piece -> the room it takes
	for i in ix:
		var p: int = top.call(i)
		boxes[p] = boxes[p].expand(v[i]) if p in boxes else AABB(v[i], Vector3.ZERO)
	if boxes.size() < 40:  # a cactus with two arms is not a bush
		_thinned[[mesh, share]] = mesh
		return mesh
	var big := mesh.get_aabb().size.length() * 0.45
	var kept := {}  # piece -> how much bigger
	var left := 0.0
	for p: int in boxes:
		if boxes[p].size.length() > big:
			kept[p] = 1.0
			continue
		left += share
		if left >= 1.0:
			left -= 1.0
			kept[p] = minf(1.0 / sqrt(share), 2.4)
	var out := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if top.call(ix[t]) in kept:
			out.append_array([ix[t], ix[t + 1], ix[t + 2]])
	for i in v.size():
		var p: int = top.call(i)
		if p in kept:
			var mid: Vector3 = boxes[p].get_center()
			v[i] = mid + (v[i] - mid) * kept[p]
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = out
	var thin := ArrayMesh.new()
	thin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	thin.surface_set_material(0, mesh.surface_get_material(0))
	_thinned[[mesh, share]] = thin
	return thin


## Puts everything that never moves around the crossing into one model for each stretch, with one draw for each color.
func _one_site() -> void:
	var still := {}  # stretch -> what stands there
	var met := {}
	for n: MeshInstance3D in find_children("*", "MeshInstance3D", false, false):
		if n.has_meta("prop") and not n in lids and not n in leaves and n.get_surface_override_material_count() > 0 and (n.get_surface_override_material(0) == null or n.has_meta("painted")):
			still.get_or_add(floori(n.position.z / 60.0), []).append(n)
	for k: int in still:
		var by := {}  # material name -> SurfaceTool
		for n: MeshInstance3D in still[k]:
			for i in n.mesh.get_surface_count():
				var m := n.get_active_material(i)
				if not m.resource_name in by:
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					st.set_material(m)
					by[m.resource_name] = st
				by[m.resource_name].append_from(n.mesh, i, n.transform)
			_made = not n.mesh in met
			met[n.mesh] = true
			n.free()
			await _turn()
		var out := ArrayMesh.new()
		for name_: String in by:
			by[name_].commit(out)
		var one := MeshInstance3D.new()
		one.mesh = out
		add_child(one)


## Everything of many materials throws its shadow as one piece, which is one draw instead of one for each material.
func _one_shadow() -> void:
	var plain := StandardMaterial3D.new()
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	var done := {}
	for n: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or n.mesh == null or n.mesh.get_surface_count() < 2:
			continue
		if not n.mesh in done:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in n.mesh.get_surface_count():
				st.append_from(n.mesh, i, Transform3D.IDENTITY)
			st.set_material(plain)
			done[n.mesh] = st.commit()
			_made = true
		var shade := MeshInstance3D.new()
		shade.name = "Shade"
		shade.mesh = done[n.mesh]
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		n.add_child(shade)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await _turn()


func _fence() -> void:
	_kind = "fence"
	var mesh := area == "fl"
	var m := model("harbor" if mesh else "fence")
	for g in range(0, data.panels.size(), 8):
		var xf := []
		var mid := Vector3.ZERO
		for i in range(g, mini(g + 8, data.panels.size())):
			var p: Array = data.panels[i]
			# panel runs along its local x; its far side (+y in Blender, -z here) faces away from the road
			var t := Transform3D(Basis(Vector3.UP, p[3] - PI / 2), Vector3(p[0], p[1], p[2]))
			xf.append(t)
			mid = t.origin
		_multi(m["near_mesh" if mesh else "near_fence"], xf, 0, 45 if mesh else 75, true, mid)
		var far := m["far_mesh" if mesh else "far_fence"] as Mesh
		_multi(_joined(far, true) if simple() else far, xf, 45 if mesh else 75, 1200, true, mid)
		await _turn()


func _place(file: String, name_: String, pos: Vector3, yaw := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = model(file)[name_]
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	return n


func _set_pieces() -> void:
	for t in data.towers:
		_place("tower", "tower", Vector3(t[0], t[1], t[2]), 0.4)
		if simple():  # a lamp of another type would double the number of shaders to prepare, for a glow 18 m up
			continue
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.1, 0.05)
		l.omni_range = 7
		l.position = Vector3(t[0], t[1] + 18.4, t[2])
		add_child(l)
		beacons.append(l)
	var s: Array = data.suv
	var car := _place("suv", "near_suv", Vector3(s[0], ground(s[0], s[2]) + 0.02, s[2]), 0.16)
	# settle the car on the slope
	var f := Vector3(sin(0.16), 0, cos(0.16)) * -1.5
	var r := Vector3(cos(0.16), 0, -sin(0.16)) * 0.86
	var hgt := func(o: Vector3) -> Vector3:
		var q := Vector3(s[0], 0, s[2]) + o
		q.y = ground(q.x, q.z)
		return q
	var a: Vector3 = hgt.call(f + r)
	var b: Vector3 = hgt.call(f - r)
	var c: Vector3 = hgt.call(-f + r)
	var d: Vector3 = hgt.call(-f - r)
	var up := (c - b).cross(a - d).normalized()
	if up.y < 0:
		up = -up
	var fw := ((a + b) - (c + d)).normalized()
	var right := fw.cross(up).normalized()
	car.transform = Transform3D(Basis(right, up, -right.cross(up).normalized() * -1.0).orthonormalized(), (a + b + c + d) / 4.0)
	for k in range(-2, 3):
		var cc := Vector2i(floori((s[0] + f.x * k * 0.55) / 4), floori((s[2] + f.z * k * 0.55) / 4))
		if not cc in solids:
			solids[cc] = []
		solids[cc].append(Vector3(s[0] + f.x * k * 0.55, s[2] + f.z * k * 0.55, 1.25))
	# patrol helicopter, far off
	heli = Node3D.new()
	add_child(heli)
	var hb := MeshInstance3D.new()
	hb.mesh = model("heli")["heli_body"]
	heli.add_child(hb)
	rotor = MeshInstance3D.new()
	rotor.mesh = model("heli")["heli_rotor"]
	rotor.position = Vector3(0, 1.8, -0.5)
	heli.add_child(rotor)


## A point of the crossing on the ground: u meters past the fence, v meters along it from the gate.
func at(u: float, v: float) -> Vector3:
	var x := line(gate + v).y + u
	return Vector3(x, ground(x, -(gate + v)), -(gate + v))


## The same the other way round: which (u, v) a point in the world is.
func uv(p: Vector3) -> Vector2:
	return Vector2(p.x - line(-p.z).y, -p.z - gate)


func _solid(u: float, v: float, r: float) -> void:
	var p := at(u, v)
	var c := Vector2i(floori(p.x / 4), floori(p.z / 4))
	if not c in solids:
		solids[c] = []
	solids[c].append(Vector3(p.x, p.z, r))


func _put(file: String, name_: String, u: float, v: float, yaw := 0.0) -> MeshInstance3D:
	var n := _place(file, name_, at(u, v), yaw)
	n.set_meta("prop", true)
	return n


func _site() -> void:
	_put("gatehouse", "gatehouse", 0, 0)
	lids.append(_put("gatehouse", "roof", 0, 0))
	for s in [-1, 1]:
		leaves.append(_put("gatehouse", "leaf", 0.22, 2.35 * s))
	lids.append(_put("camp", "tent", Border.TENT.x, Border.TENT.y))
	_put("camp", "waterstand", -1.9, 7.4)
	_fly(_put("camp", "flag", -7.6, -8.6, 0.4))
	for p: Vector2 in [Vector2(-11.6, -9.0), Vector2(-11.6, 9.4), Vector2(8, -6.5), Vector2(20, 9.0)]:
		_put("camp", "mast", p.x, p.y, PI if p.x > 0 else 0.0)
		_solid(p.x, p.y, 0.4)
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.66)
		l.light_energy = 5.0
		l.spot_range = 30
		lamps.append([l, 16.0])
		l.spot_angle = 52
		var from := at(p.x, p.y) + Vector3(0, 8.6, 0)
		l.transform = Transform3D(Basis(), from).looking_at(at(-3.0 if p.x < 0 else p.x - 3.0, p.y * 0.3))
		add_child(l)
	for v in [-1.7, 1.7]:  # under the canopy
		var o: Light3D
		if simple():  # the same type as the lamps on the masts, so no extra shaders
			o = SpotLight3D.new()
			o.spot_range = 7
			o.spot_angle = 75
			o.rotation.x = -PI / 2
		else:
			o = OmniLight3D.new()
			o.omni_range = 7
		o.light_color = Color(1.0, 0.86, 0.66)
		o.light_energy = 1.6
		o.position = at(-3.6, v) + Vector3(0, 3.3, 0)
		add_child(o)
	if simple():  # and one for the ceiling, which those now miss
		var up := SpotLight3D.new()
		up.spot_range = 5
		up.spot_angle = 72
		up.rotation.x = PI / 2
		up.light_color = Color(1.0, 0.86, 0.66)
		up.light_energy = 1.3
		up.position = at(-3.6, 0) + Vector3(0, 1.9, 0)
		add_child(up)
	var rail := []
	for i in 8:
		for v in [-1.15, 1.6, 4.7]:
			if not (v == 1.6 and i > 6) and not (v == 4.7 and i == 0):
				rail.append(Transform3D(Basis(), at(3.0 + i * 2.0, v)))
	rail.append(Transform3D(Basis(Vector3.UP, PI / 2), at(2.0, 3.9)))
	_kind = "rail"
	_multi(model("camp")["rail"], rail, 0, 220, true, at(10, 0))
	for v in [-10.8, 21.5]:
		for k in [-1.8, 1.8]:
			_put("camp", "barrier", -9.5 + k * 2.0, v, 0.1 * k)
			for e in [-1.0, 0.0, 1.0]:
				_solid(-9.5 + k * 2.0, v + e, 0.4)
	for q in [[-3.35, -1.0, 0.65], [-3.35, 1.0, 0.65], [-0.9, -4.9, 0.3], [-0.9, 4.9, 0.3], [-6.3, -4.9, 0.3], [-6.3, 4.9, 0.3], [-6.3, 0, 0.3],
			[-3.6, -7.1, 1.5], [-5.2, -7.1, 1.5], [-1.9, 6.8, 0.5], [-1.9, 7.4, 0.5], [-1.9, 8.0, 0.5], [-7.6, -8.6, 0.2],
			[-18.5, 9.2, 0.6], [-18.5, 11.0, 0.6], [-18.5, 13.0, 0.6], [-18.5, 15.0, 0.6], [-18.5, 16.8, 0.6], [-12.5, 9.0, 0.15], [-12.5, 13.0, 0.15], [-12.5, 17.0, 0.15]]:
		_solid(q[0], q[1], q[2])


## Makes the flag one model that blows in the wind, its paint kept in the vertices.
func _fly(n: MeshInstance3D) -> void:
	flag = ShaderMaterial.new()
	flag.shader = load("res://shaders/flag.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n.mesh.get_surface_count():
		var a := n.mesh.surface_get_arrays(i)
		var paint: Color = (n.mesh.surface_get_material(i) as StandardMaterial3D).albedo_color
		for k: int in a[Mesh.ARRAY_INDEX]:
			st.set_color(paint)
			st.set_normal(a[Mesh.ARRAY_NORMAL][k])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][k])
	n.mesh = st.commit()
	n.set_surface_override_material(0, flag)


func _sea() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(9000, 9000)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sea.gdshader")
	m.set_shader_parameter("noise_t", tex("noise.png"))
	if area == "fl":
		m.set_shader_parameter("deep", Color(0.02, 0.16, 0.18))
		m.set_shader_parameter("shallow", Color(0.05, 0.30, 0.28))
		m.set_shader_parameter("chop", 0.5)
	if "shore" in data:  # how far the water is from the beach, for the breakers
		var f: Dictionary = data.far
		var img := Image.create_from_data(int(f.nx), int(f.ns), false, Image.FORMAT_RH, FileAccess.get_file_as_bytes("res://data/%s/shore.bin" % area))
		m.set_shader_parameter("shore_t", ImageTexture.create_from_image(img))
		m.set_shader_parameter("shore_at", Vector4(f.x0, f.s0, f.nx * f.step, f.ns * f.step))
		var l: Array = data.shore.line
		var way := Vector2(l[-1][0] - l[0][0], l[-1][1] - l[0][1]).normalized()
		m.set_shader_parameter("shore_dir", way)
		m.set_shader_parameter("surf", 1.0)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position.y = SEA[area]
	add_child(n)


## What you see across the bay from California: a long point, some islands, the city, and a pier down the beach.
func _bay() -> void:
	var haze := ShaderMaterial.new()
	haze.shader = load("res://shaders/haze.gdshader")
	skyline = haze
	var r := RandomNumberGenerator.new()
	r.seed = 8
	# from, to (degrees from straight ahead), distance, height
	for q in [[-104.0, -67.0, 2900.0, 105.0], [-128.0, -98.0, 2300.0, 20.0], [-17.0, -8.0, 4300.0, 190.0], [-6.5, -3.0, 4500.0, 95.0]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 40
		for i in n + 1:
			var f := float(i) / n
			var a := deg_to_rad(lerpf(q[0], q[1], f))
			var top: float = q[3] * pow(sin(PI * f), 0.55) * (0.8 + 0.13 * sin(f * 9.0 + q[3]) + 0.07 * sin(f * 31.0))
			for y: float in [-30.0, water + top]:
				st.set_color(Color(0.12, 0.14, 0.15, clampf(q[2] / 5200.0, 0, 1)))
				st.add_vertex(Vector3(sin(a) * q[2], y, -cos(a) * q[2]))
		for i in n:
			for k in [0, 1, 2, 2, 1, 3]:
				st.add_index(i * 2 + k)
		_far_off(st.commit(), haze)
	var blocks := []
	for i in 90:  # downtown, tallest in the middle
		var a := deg_to_rad(-112.0 + 4.6 * r.randfn())
		var mid := exp(-pow((rad_to_deg(a) + 112.0) / 5.0, 2.0))
		var s := Vector3(r.randf_range(16, 34), r.randf_range(12, 30) + mid * r.randf_range(5, 95), r.randf_range(16, 34)) + Vector3(0, 40, 0)
		var d := r.randf_range(2050, 2250)
		blocks.append([Transform3D(Basis(Vector3.UP, 0.6).scaled_local(s), Vector3(sin(a) * d, water - 25 + s.y / 2, -cos(a) * d)), Color(0.20, 0.21, 0.23, 0.62 + 0.14 * r.randf())])
	_boxes(blocks, haze)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.20, 0.17, 0.14)
	wood.roughness = 0.9
	var pier := []
	var out := Vector3(-0.72, 0, -0.69)  # straight out to sea
	var turn := Basis.looking_at(out)
	var foot_ := Vector3(-446, water, 318)
	for i in 26:
		var c := foot_ + out * (i * 12.0)
		pier.append([Transform3D(turn.scaled_local(Vector3(6, 0.9, 12.2)), c + Vector3(0, 7.2, 0)), Color.WHITE])
		for side in [-2.4, 2.4]:
			pier.append([Transform3D(turn.scaled_local(Vector3(0.6, 14, 0.6)), c + turn.x * side), Color.WHITE])
	for h: Array in [[300.0, 14.0, 5.5], [286.0, 9.0, 4.0], [120.0, 7.0, 3.5]]:
		pier.append([Transform3D(turn.scaled_local(Vector3(h[1], h[2], h[1])), foot_ + out * h[0] + Vector3(0, 7.6 + h[2] / 2, 0)), Color.WHITE])
	_boxes(pier, wood)


func _far_off(mesh: Mesh, m: Material) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## Many boxes in one draw: list of [transform, color].
func _boxes(list: Array, m: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var b := BoxMesh.new()
	b.material = m
	mm.mesh = b
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _harbor() -> void:
	_put("harbor", "ferry", 37.2, 4).position.y = SEA.fl + 1.75
	_put("harbor", "gangway", 33.0, 0).position.y = 0.0
	for v in range(-40, 90, 9):
		_put("harbor", "bollard", 35.2, v).position.y = 0.0
	_put("harbor", "crane", 27, 62).position.y = 0.0
	_put("harbor", "crane", 27, 118).position.y = 0.0
	# containers in stacks, each with its own color
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var cols := [Color(0.30, 0.07, 0.04), Color(0.03, 0.16, 0.17), Color(0.05, 0.09, 0.22), Color(0.50, 0.27, 0.05), Color(0.34, 0.33, 0.30)]
	var paint := []
	for col: Color in cols:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.55
		m.resource_name = "container%d" % paint.size()
		paint.append(m)
	for row in 12:
		for c in 3:
			for z in r.randi_range(1, 3):
				var n := _put("harbor", "container", 6.5 + c * 3.0, 50 + row * 6.6)
				n.set_surface_override_material(0, paint[r.randi() % 5])
				n.set_meta("painted", true)
				n.position.y = z * 2.62
	# the city across the lawns
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var b := BoxMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/city.gdshader")
	city = sm
	b.material = sm
	mm.mesh = b
	mm.instance_count = 150
	for i in 150:
		var tall := r.randf_range(12, 45) if r.randf() < 0.65 else r.randf_range(50, 130)
		var s := Vector3(r.randf_range(16, 34), tall, r.randf_range(16, 34))
		mm.set_instance_transform(i, Transform3D(Basis().scaled(s), Vector3(r.randf_range(-900, -270), tall / 2 - 1, r.randf_range(-1100, 500))))
		var tone: Color = [Color(0.55, 0.45, 0.36), Color(0.30, 0.38, 0.42), Color(0.62, 0.60, 0.56)][r.randi() % 3]
		mm.set_instance_custom_data(i, Color(0.42, 0.40, 0.37).lerp(tone, r.randf()))
	var c := MultiMeshInstance3D.new()
	c.multimesh = mm
	add_child(c)


func _dust() -> void:
	# fine dust hanging in the light, following the player (see main.gd)
	var p := GPUParticles3D.new()
	p.name = "Motes"
	p.amount = 420
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.visibility_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 16, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9, 2.2, 9)
	pm.direction = Vector3(-1, 0.1, 0.3)
	pm.spread = 35
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0, -0.02, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.007)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.85, 0.62, 0.42)
	m.backlight_enabled = true
	m.backlight = Color(1, 0.8, 0.5)
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if simple():  # the shaders of the other kind take a browser more than two seconds to prepare
		var c := CPUParticles3D.new()
		c.convert_from_particles(p)
		c.mesh = q
		c.name = "Motes"
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.free()
		add_child(c)
	else:
		add_child(p)


## From above you look through the roofs at the people under them.
func see_through(on: bool) -> void:
	for m in lids:
		m.visible = not (on and simple())  # the simple renderer cannot fade a model
		m.transparency = 0.93 if on else 0.0
		if not simple():  # there the roof is hidden, and its shadow with it
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func animate(t: float, open := true, dt := 0.0) -> void:
	leaf_at = move_toward(leaf_at, 1.0 if open else 0.0, dt * 0.45)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var p := at(0.22, s * (2.35 + 4.7 * smoothstep(0.0, 1.0, leaf_at)))
		p.y = at(0, 0).y
		leaves[i].position = p
	rotor.rotation.y = t * 31.0
	var a := t * 0.028 + 0.5
	heli.position = Vector3(-60 + sin(a) * 260, 92 + sin(t * 0.3) * 2, -520 + cos(a) * 90)
	heli.rotation = Vector3(-0.08, atan2(-cos(a) * 260, sin(a) * 90), 0.05)
	for i in beacons.size():
		beacons[i].light_energy = 5.0 if fmod(t + i * 0.7, 1.8) < 0.16 else 0.0
