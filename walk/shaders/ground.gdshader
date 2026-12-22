shader_type spatial;
// UV = (meters from road center, meters from fence). World position drives the texture tiling.
uniform sampler2D dirt_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rocky_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rocky_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tread : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

vec4 track(float lat, float center, float s, float shift) {
	float u = (lat - center) / 0.27 + 0.5;
	float in_track = smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.92, u);
	return vec4(texture(tread, vec2(clamp(u, 0.02, 0.98), s / 0.95 + shift)).xyz, in_track);
}

void fragment() {
	vec2 p = wp.xz;
	vec3 big = texture(noise_t, p / 41.0).rgb;
	vec3 mid = texture(noise_t, p / 9.0).rgb;
	float lat = UV.x;
	float a = abs(lat);
	float road = 1.0 - smoothstep(1.9, 3.5, a + (mid.r - 0.5) * 2.2);
	float dist = length(VERTEX);

	// two scales of each texture hide the tiling
	float hide = smoothstep(0.35, 0.65, mid.b);
	vec2 r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	vec3 dc = mix(texture(dirt_d, p / 2.6).rgb, texture(dirt_d, r / 3.7).rgb, hide);
	vec3 dn = mix(texture(dirt_n, p / 2.6).xyz, texture(dirt_n, r / 3.7).xyz, hide);
	vec3 gc = mix(texture(gravel_d, p / 2.2).rgb, texture(gravel_d, r / 3.1).rgb, hide);
	vec3 gn = mix(texture(gravel_n, p / 2.2).xyz, texture(gravel_n, r / 3.1).xyz, hide);
	vec3 rc = texture(rocky_d, r / 3.4).rgb;
	vec3 rn = texture(rocky_n, r / 3.4).xyz;
	float rocky = smoothstep(0.45, 0.7, big.r * 0.6 + mid.g * 0.5) * (1.0 - road);

	vec3 col = mix(gc, dc * vec3(1.06, 0.98, 0.90), road);
	vec3 nor = mix(gn, dn, road);
	col = mix(col, rc, rocky);
	nor = mix(nor, rn, rocky);
	vec3 arm = mix(texture(gravel_arm, p / 2.2).rgb, texture(dirt_arm, p / 2.6).rgb, road);

	// worn wheel paths, with crisp tread where the soil is soft
	float wheel = exp(-pow((a - 0.82) / 0.30, 2.0));
	col = mix(col, dc * vec3(1.30, 1.18, 1.05), wheel * 0.75);
	col *= 1.0 - 0.16 * exp(-pow(a / 0.35, 2.0)) - 0.14 * exp(-pow((a - 1.45) / 0.3, 2.0));
	float s = -wp.z;
	float wob = 0.10 * sin(s * 0.11) + 0.05 * sin(s * 0.31 + 1.0);
	vec4 t = track(lat, 0.86 + wob, s, 0.0);
	vec4 t2 = track(lat, -0.80 + wob, s, 0.37);
	vec4 t3 = track(lat, 0.50 - wob * 2.2, s, 0.7);
	t = mix(t, t2, t2.w);
	t.w = max(t.w, t2.w);
	t = mix(t, t3, t3.w * 0.6 * step(t.w, 0.5));
	float soft = smoothstep(0.30, 0.62, texture(noise_t, vec2(lat * 0.2, s) / 13.0).g * 0.6 + mid.r * 0.5) * (1.0 - smoothstep(12.0, 45.0, dist));
	float tr = t.w * soft;
	nor = mix(nor, vec3(t.xy, nor.z), tr * 0.72);
	col *= 1.0 - tr * 0.13;

	// rust washes off the bollards into the soil
	float stain = exp(-pow(UV.y / 0.75, 2.0)) * (0.55 + 0.45 * mid.g);
	col = mix(col, col * vec3(0.78, 0.50, 0.36), stain);

	col *= mix(vec3(0.86, 0.84, 0.80), vec3(1.14, 1.06, 0.98), big.r);
	col = mix(vec3(dot(col, vec3(0.33))), col, 0.92) * vec3(1.05, 0.97, 0.89);
	// distant slopes read as scrub
	float scrub = smoothstep(35.0, 160.0, dist) * smoothstep(0.42, 0.62, texture(noise_t, p / 17.0).r) * (1.0 - road);
	col = mix(col, col * vec3(0.72, 0.70, 0.66), smoothstep(7.0, 22.0, a) * 0.75);  // off the road the soil is darker and duller
	col = mix(col, vec3(0.12, 0.11, 0.055), scrub * 0.7);

	ALBEDO = col;
	NORMAL_MAP = nor;
	NORMAL_MAP_DEPTH = mix(1.35, 0.6, smoothstep(10.0, 60.0, dist));
	ROUGHNESS = clamp(arm.g * 0.25 + 0.75, 0.0, 1.0);
	AO = mix(1.0, arm.r, 0.85);
	SPECULAR = 0.22;
}
