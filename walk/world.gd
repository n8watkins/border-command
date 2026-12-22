class_name World
extends Node3D
## Builds the stretch of road from the generated data: ground, fence, plants, tower, SUV, prints, sky and light.

const CELL := 24.0
const SUN_AZIMUTH := 66.0  # degrees right of straight ahead
const SUN_HEIGHT := 12.5
const SKY_SUN_AZIMUTH := 34.8  # where the sun sits in the sky photo

var data: Dictionary
var near_info: Dictionary
var near_h := PackedFloat32Array()
var solids := {}  # cell -> Array of Vector3(x, z, radius)
var sun: DirectionalLight3D
var env: Environment
var cam_attr: CameraAttributesPractical
var rotor: Node3D
var heli: Node3D
var beacons: Array[OmniLight3D] = []
var find_pos: Vector3
var sun_dir: Vector3
var _models := {}
var _kind := ""

const SOLID := {"boulder_2": 1.1, "boulder_3": 1.3, "boulder_5": 0.55, "boulder_6": 0.55, "saguaro_a": 0.35, "saguaro_b": 0.4, "saguaro_c": 0.3,
	"cholla_a": 0.45, "cholla_b": 0.35, "pear_a": 0.6, "pear_b": 0.5, "burchellii_medium": 0.9, "burchellii_small": 0.6}
## model or model family -> the scan its textures come from
const SCAN := {"burchellii": "searsia_burchellii", "lucida": "searsia_lucida", "othonna": "othonna_cerarioides", "rooibos": "wild_rooibos_bush", "grass": "grass_medium_02",
	"branch": "dry_branches_medium_01", "boulder_2": "namaqualand_boulder_02", "boulder_3": "namaqualand_boulder_03", "boulder_5": "namaqualand_boulder_05",
	"boulder_6": "namaqualand_boulder_06", "rock_a": "namaqualand_boulders_01", "rock_b": "namaqualand_boulders_01", "rock_c": "namaqualand_rocks_01", "stone": "namaqualand_stones_01"}
## kind prefix -> [near distance, far distance, near casts shadow, far casts shadow]
const RANGE := {"grass": [26.0, 60.0, true, false], "stone": [14.0, 38.0, false, false], "rock": [40.0, 110.0, true, false], "branch": [30.0, 70.0, true, false],
	"rooibos": [32.0, 420.0, true, true], "lucida": [38.0, 520.0, true, true], "othonna": [34.0, 420.0, true, true], "burchellii": [48.0, 620.0, true, true],
	"boulder": [45.0, 400.0, true, true], "saguaro": [60.0, 900.0, true, true], "cholla": [30.0, 160.0, true, true], "pear": [22.0, 160.0, true, true]}


func build() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	near_info = data.near
	_light()
	_ground()
	_mountains()
	_scatter()
	_fence()
	_set_pieces()
	_prints()
	_dust()


func tex(n: String) -> Texture2D:
	return load("res://tex/" + n)


# ---------------------------------------------------------------- light and sky
func _light() -> void:
	var az := deg_to_rad(SUN_AZIMUTH)
	var el := deg_to_rad(SUN_HEIGHT)
	sun_dir = Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, -sun_dir)
	sun.light_color = Color(1.0, 0.71, 0.44)
	sun.light_energy = 3.3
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
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://tex/sky.hdr")
	pano.energy_multiplier = 0.95
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, -deg_to_rad(SUN_AZIMUTH - SKY_SUN_AZIMUTH), 0)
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
	env.fog_light_color = Color(0.60, 0.50, 0.48)
	env.fog_light_energy = 0.75
	env.fog_sun_scatter = 0.05
	env.fog_aerial_perspective = 0.45
	env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0045
	env.volumetric_fog_albedo = Color(0.95, 0.84, 0.72)
	env.volumetric_fog_anisotropy = 0.72
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.12
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.16
	cam_attr = CameraAttributesPractical.new()
	cam_attr.auto_exposure_enabled = true
	cam_attr.auto_exposure_scale = 0.42
	cam_attr.auto_exposure_speed = 1.1
	cam_attr.auto_exposure_min_sensitivity = 60.0
	cam_attr.auto_exposure_max_sensitivity = 420.0
	var we := WorldEnvironment.new()
	we.environment = env
	we.camera_attributes = cam_attr
	add_child(we)


# ---------------------------------------------------------------- ground
func _ground_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	for k in ["dirt_d", "dirt_n", "dirt_arm", "gravel_d", "gravel_n", "gravel_arm", "rocky_d", "rocky_n"]:
		m.set_shader_parameter(k, tex(k + ".jpg"))
	m.set_shader_parameter("tread", tex("tread.png"))
	m.set_shader_parameter("noise_t", tex("noise.png"))
	return m


func _ground() -> void:
	var mat := _ground_material()
	for part in ["far", "near"]:
		var info: Dictionary = data[part]
		var raw := FileAccess.get_file_as_bytes("res://data/%s.bin" % part).to_float32_array()
		var nx := int(info.nx)
		var ns := int(info.ns)
		var st := float(info.step)
		if part == "near":
			near_h.resize(nx * ns)
			for i in nx * ns:
				near_h[i] = raw[i * 6]
		var cs := 50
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
						ix.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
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
				add_child(mi)


## Ground height at a point, smooth between samples.
func ground(x: float, z: float) -> float:
	var st := float(near_info.step)
	var fx := clampf((x - near_info.x0) / st, 0, near_info.nx - 1.001)
	var fs := clampf((-z - near_info.s0) / st, 0, near_info.ns - 1.001)
	var i := int(fx)
	var j := int(fs)
	var u := fx - i
	var w := fs - j
	var nx := int(near_info.nx)
	var a := j * nx + i
	return lerpf(lerpf(near_h[a], near_h[a + 1], u), lerpf(near_h[a + nx], near_h[a + nx + 1], u), w)


## Road center and fence line, by distance ahead.
func line(s: float) -> Vector2:
	var p: Array = data.path
	var f := clampf(s - p[0][0], 0, p.size() - 1.001)
	var i := int(f)
	return Vector2(p[i][1], p[i][2]).lerp(Vector2(p[i + 1][1], p[i + 1][2]), f - i)


func _mountains() -> void:
	var cols := [Color(0.20, 0.15, 0.115), Color(0.20, 0.155, 0.14), Color(0.21, 0.17, 0.17)]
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
	_mats[key] = out
	return out


func _pick(m: Dictionary, prefix: String) -> Mesh:
	for k in m:
		if k.begins_with(prefix):
			return m[k]
	return null


func _multi(mesh: Mesh, xf: Array, from: float, to: float, shadow: bool, origin: Vector3) -> void:
	if mesh == null or xf.is_empty():
		return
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


func _scatter() -> void:
	var cells := {}
	for p in data.points:
		var size := CELL if absf(p[3]) < 245 else CELL * 4
		var key := [p[0], floori(p[1] / size), floori(p[3] / size), size]
		var b := Basis(Vector3.UP, p[4]).scaled(Vector3.ONE * p[5])
		if p[0].begins_with("stone") or p[0].begins_with("rock") or p[0].begins_with("boulder"):
			b = b * Basis(Vector3.RIGHT, sin(p[4] * 7.0) * 0.25)
		if not key in cells:
			cells[key] = []
		cells[key].append(Transform3D(b, Vector3(p[1], p[2], p[3])))
		if p[0] in SOLID:
			var c := Vector2i(floori(p[1] / 4), floori(p[3] / 4))
			if not c in solids:
				solids[c] = []
			solids[c].append(Vector3(p[1], p[3], SOLID[p[0]] * p[5]))
	for key in cells:
		var r: Array = RANGE[key[0].get_slice("_", 0)]
		_kind = key[0].get_slice("_", 0)
		var m := model(key[0])
		var size: float = key[3]
		var xf: Array = cells[key]
		var o := Vector3((key[1] + 0.5) * size, xf[0].origin.y, (key[2] + 0.5) * size)
		if size == CELL:
			_multi(_pick(m, "near_"), xf, 0, r[0], r[2], o)
			_multi(_pick(m, "far_"), xf, r[0], r[1], r[3], o)
		else:
			_multi(_pick(m, "far_"), xf, 0, r[1] + 300, false, o)


func _fence() -> void:
	_kind = "fence"
	var m := model("fence")
	var cut_at := Vector2(data.find[0], data.find[2])
	var best := 0
	for i in data.panels.size():
		var p: Array = data.panels[i]
		var q: Array = data.panels[best]
		if Vector2(p[0], p[2]).distance_to(cut_at) < Vector2(q[0], q[2]).distance_to(cut_at):
			best = i
	for g in range(0, data.panels.size(), 8):
		var xf := []
		var mid := Vector3.ZERO
		for i in range(g, mini(g + 8, data.panels.size())):
			var p: Array = data.panels[i]
			# panel runs along its local x; its far side (+y in Blender, -z here) faces away from the road
			var t := Transform3D(Basis(Vector3.UP, p[3] - PI / 2), Vector3(p[0], p[1], p[2]))
			if i == best:
				var c := MeshInstance3D.new()
				c.mesh = m["near_cut"]
				c.transform = t
				add_child(c)
				find_pos = t.origin - Vector3(1.0, 0, 0)
			else:
				xf.append(t)
			mid = t.origin
		_multi(m["near_fence"], xf, 0, 75, true, mid)
		_multi(m["far_fence"], xf, 75, 1200, true, mid)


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
	# what the tracks lead to
	var fp := find_pos
	var put := func(n: String, dx: float, dz: float, yaw: float, tilt := 0.0) -> void:
		var q := _place("finds", n, Vector3(fp.x + dx, ground(fp.x + dx, fp.z + dz) + 0.01, fp.z + dz), yaw)
		if tilt != 0.0:
			q.rotation.z = tilt
			q.position.y += 0.085
	put.call("backpack", -0.35, 0.55, 2.1)
	put.call("jug", -0.95, 0.15, 0.6)
	put.call("jug", -0.75, -0.45, 1.0, PI / 2)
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


func _prints() -> void:
	var al := [tex("boot_a.png"), tex("boot_a_r.png")]
	var no := [tex("boot_n.png"), tex("boot_n_r.png")]
	for p in data.steps:
		var d := Decal.new()
		d.texture_albedo = al[int(p[3])]
		d.texture_normal = no[int(p[3])]
		d.size = Vector3(0.14, 0.5, 0.35)
		d.albedo_mix = 0.85
		d.normal_fade = 0.2
		d.position = Vector3(p[0], ground(p[0], p[1]), p[1])
		d.rotation.y = p[2]
		d.distance_fade_enabled = true
		d.distance_fade_begin = 28
		d.distance_fade_length = 10
		add_child(d)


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
	add_child(p)


func animate(t: float) -> void:
	rotor.rotation.y = t * 31.0
	var a := t * 0.028 + 0.5
	heli.position = Vector3(-60 + sin(a) * 260, 92 + sin(t * 0.3) * 2, -520 + cos(a) * 90)
	heli.rotation = Vector3(-0.08, atan2(-cos(a) * 260, sin(a) * 90), 0.05)
	for i in beacons.size():
		beacons[i].light_energy = 5.0 if fmod(t + i * 0.7, 1.8) < 0.16 else 0.0
