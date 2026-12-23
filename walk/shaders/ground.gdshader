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
uniform float gate = 60.0;
uniform float cars = 0.0;  // 1 where there are car lanes, as in cars.gd
uniform float harbor = 0.0;  // 1 for paved harbor land with lawns
uniform float green = 0.0;  // 1 where winter rain keeps the hills green
uniform float beach = -100.0;  // below this height the ground is sand
uniform float tide = -1000.0;  // height of the sea
uniform float tar_tone = 0.105;  // how light the asphalt is
uniform float blown = 0.45;  // how much sand lies on it
uniform float soak = 0.0;  // how wet the ground is
uniform float pelt = 0.0;  // how hard it rains on it
uniform float dusty = 0.0;  // a dust storm
uniform float blown_at = 0.0;  // how far the wind has come, in meters
varying vec3 wp;
varying float flat_;  // 1 on level ground, 0 on a wall

void vertex() {
	flat_ = NORMAL.y;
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
	float tr = t.w * soft * (1.0 - harbor);
	nor = mix(nor, vec3(t.xy, nor.z), tr * 0.72);
	col *= 1.0 - tr * 0.13;

	// rust washes off the bollards into the soil
	float stain = (1.0 - harbor) * exp(-pow(UV.y / 0.75, 2.0)) * (0.55 + 0.45 * mid.g);
	col = mix(col, col * vec3(0.78, 0.50, 0.36), stain);

	col *= mix(vec3(0.86, 0.84, 0.80), vec3(1.14, 1.06, 0.98), big.r);
	col = mix(vec3(dot(col, vec3(0.33))), col, 0.92) * vec3(1.05, 0.97, 0.89);
	// distant slopes read as scrub
	float scrub = smoothstep(35.0, 160.0, dist) * smoothstep(0.42, 0.62, texture(noise_t, p / 17.0).r) * (1.0 - road);
	col = mix(col, col * vec3(0.72, 0.70, 0.66), smoothstep(7.0, 22.0, a) * 0.75);  // off the road the soil is darker and duller
	col = mix(col, vec3(0.12, 0.11, 0.055), scrub * 0.7);

	// ground cover, sand, and the paved places
	float grow = smoothstep(0.35, 0.62, mid.g * 0.6 + big.b * 0.5) * smoothstep(4.0, 9.0, a);
	float grain = dot(gc, vec3(0.33));
	col = mix(col, grain * vec3(0.95, 1.05, 0.45), grow * green * 0.8);
	float sand = 1.0 - smoothstep(beach, beach + 1.8, wp.y);
	float bare = green * smoothstep(0.86, 0.70, flat_ + (mid.g - 0.5) * 0.16);  // sandstone shows where the bluff is steep
	float layer = texture(noise_t, vec2(wp.y * 0.21, (p.x + p.y) / 160.0)).r;
	col = mix(col, (grain * 0.7 + 0.12) * vec3(1.45, 1.08, 0.72) * mix(0.72, 1.18, layer), bare);
	float ripple = 0.94 + 0.12 * mid.b;
	col = mix(col, (grain * 0.55 + 0.17) * vec3(1.50, 1.27, 0.95) * ripple, sand * (1.0 - bare));
	float over = wp.y - tide + (mid.r - 0.5) * 0.16;  // height above the water
	float wrack = sand * smoothstep(0.07, 0.0, abs(over - 0.92 + (mid.g - 0.5) * 0.2)) * smoothstep(0.42, 0.62, big.g) * smoothstep(0.40, 0.70, texture(noise_t, p / 0.9).r);  // weed left by the high tide
	col = mix(col, vec3(0.09, 0.07, 0.04), wrack * 0.55);
	float wet = sand * (1.0 - smoothstep(0.22, 0.52, over));
	col *= 1.0 - 0.52 * wet;
	float u = UV.y;
	float v = -wp.z - gate;
	float edge = (mid.r - 0.5) * 1.6;
	float site = smoothstep(-13.4, -12.6, u + edge * 0.5) * smoothstep(27.0, 25.0, u + edge) * smoothstep(-10.2, -9.4, v + edge * 0.5) * smoothstep(9.8, 9.0, v + edge * 0.5);
	site = max(site, smoothstep(-20.6, -20.0, u) * smoothstep(-12.0, -12.6, u) * smoothstep(7.6, 8.2, v) * smoothstep(18.4, 17.8, v));
	float lanes_ = 0.0;  // the car lanes, the inspection bays behind them, and the ways in and out
	if (cars > 0.5) {
		float e = edge * 0.35;
		float in_ = smoothstep(-37.0, -36.4, u + e) * smoothstep(-27.6, -27.0, v + e) * smoothstep(-9.0, -9.5, v + e);
		float out_ = smoothstep(-34.6, -34.0, u + e) * smoothstep(-37.0, -36.5, v + e) * smoothstep(-31.4, -31.9, v + e);
		float back_ = smoothstep(-34.9, -34.4, u + e) * smoothstep(-29.0, -29.6, u + e) * smoothstep(-55.4, -54.8, v + e) * smoothstep(-9.0, -9.6, v + e);
		float join_ = smoothstep(-34.9, -34.4, u + e) * smoothstep(-8.0, -8.6, u + e) * smoothstep(-54.8, -54.2, v + e) * smoothstep(-49.2, -49.8, v + e);
		float wait_ = smoothstep(-29.6, -29.0, u + e) * smoothstep(-12.2, -12.8, u + e) * smoothstep(-31.9, -31.4, v + e) * smoothstep(-27.0, -27.4, v + e);
		float along_ = smoothstep(3.7, 3.4, a + e * 0.5) * smoothstep(-8.0, -9.0, v);
		lanes_ = clamp(in_ + out_ + back_ + join_ + wait_ + along_, 0.0, 1.0);
		site = max(site, lanes_);
	}
	float road_on = harbor * step(a, 3.6);
	float paved = clamp(max(max(site, harbor * smoothstep(-14.6, -14.4, u)), road_on), 0.0, 1.0);
	float tar = max(1.0 - harbor, road_on);
	vec3 pave = mix(vec3(0.40, 0.39, 0.37), vec3(tar_tone, tar_tone, tar_tone * 1.05), tar) * (0.62 + grain * 1.1) * mix(0.9, 1.06, big.g) * (1.0 - 0.18 * (1.0 - harbor * 0.7) * smoothstep(0.5, 0.75, mid.r));
	if (cars > 0.5) {  // concrete under the canopy and in the inspection bays, as at real booths: asphalt goes soft where cars stand, and is a black hole in the shade
		float pad = step(-7.9, u) * step(u, 3.3) * step(-25.6, v) * step(v, -9.6);
		pad = max(pad, step(-27.0, u) * step(u, -14.4) * step(-26.5, v) * step(v, -12.7));
		vec2 cut = abs(fract(vec2(u + 0.4, v + 0.5) / vec2(3.75, 5.0)) - 0.5) * vec2(3.75, 5.0);
		float joint = max(smoothstep(1.855, 1.87, cut.x), smoothstep(2.48, 2.495, cut.y));
		pave = mix(pave, vec3(0.50, 0.485, 0.45) * (0.76 + grain * 0.7) * mix(0.88, 1.06, big.g) * (1.0 - 0.45 * joint * (1.0 - smoothstep(20.0, 60.0, dist))), pad);
	}
	vec2 slab = abs(fract(vec2(u, v) / 5.0) - 0.5) * 5.0;
	pave *= 1.0 - (1.0 - tar) * 0.45 * smoothstep(2.46, 2.49, max(slab.x, slab.y)) * (1.0 - smoothstep(30.0, 90.0, dist)) * smoothstep(0.90, 0.97, flat_);  // no slabs on the slope of a quay
	float worn = smoothstep(0.25, 0.55, mid.b + grain * 0.4);
	float paint = step(abs(u - 1.35), 0.14) * step(abs(v), 3.3) + step(abs(abs(v) - 3.45), 0.06) * step(u, 1.4) * step(-6.6, u);
	float gold = 0.0;
	if (cars > 0.5 && v < -8.5) {
		paint = 0.0;
		float ins = step(-27.0, v) * step(v, -9.4);
		float l = -8.0 - v;  // lanes are 5 m apart, their middles at -13, -18 and -23
		float mid_l = abs(fract(l / 5.0) - 0.5) * 5.0;  // from the edge between two lanes: 0 is the middle... of the gap
		float div = 2.5 - mid_l;
		float in_lane = step(v, -10.5) * step(-25.5, v);
		paint += ins * step(3.6, u) * step(abs(div), 0.06) * step(-22.0, v) * step(v, -13.5) * step(fract(u / 7.0), 0.45);
		paint += step(abs(v + 10.45), 0.07) * step(-6.0, u) + step(abs(v + 25.6), 0.07) * step(3.6, u);
		paint += in_lane * step(abs(u - 3.0), 0.16) * step(mid_l, 1.75);  // stop here until it is your turn
		paint += step(abs(v + 32.2), 0.06) * step(-7.0, u) + step(abs(v + 36.4), 0.06) * step(-7.0, u);
		float bay = -11.1 - v;  // bays are 3.4 m apart
		paint += step(-27.0, u) * step(u, -14.4) * step(-26.5, v) * step(v, -12.7) * step(1.65, abs(fract(bay / 3.4) - 0.5) * 3.4 + 0.0);
		// arrows on the way to the booths and on the way out
		float t_ = mod(u, 26.0) - 12.0;
		float across = in_lane > 0.5 ? mid_l : abs(v + 34.3);
		float shaft = step(0.0, t_) * step(t_, 1.6) * step(across, 0.09);
		float way_ = in_lane > 0.5 ? t_ + 1.1 : 2.7 - t_;
		float head_ = step(0.0, way_) * step(way_, 1.1) * step(across, way_ * 0.36);
		paint += (shaft + head_) * step(8.0, u) * step(u, 64.0) * max(in_lane, step(abs(v + 34.3), 2.0));
		gold = lanes_ * step(abs(a - 0.13), 0.05) * step(v, -8.6);
		// where tires and oil have been
		float rub = exp(-pow((mid_l - 0.78) / 0.24, 2.0)) * in_lane * smoothstep(60.0, 30.0, u) * step(-7.0, u);
		float drip = exp(-pow(mid_l / 0.35, 2.0)) * in_lane * smoothstep(40.0, 10.0, u) * step(-7.0, u) * smoothstep(0.3, 0.7, mid.g);
		pave *= 1.0 - lanes_ * (0.20 * rub + 0.30 * drip);
	}
	pave = mix(pave, vec3(0.62, 0.60, 0.54), clamp(paint, 0.0, 1.0) * worn * 0.8);
	pave = mix(pave, vec3(0.62, 0.42, 0.08), clamp(gold, 0.0, 1.0) * worn * 0.8);
	float line = harbor * step(a, 0.07) * step(fract(v / 6.0), 0.55) + harbor * step(abs(a - 3.35), 0.05);
	pave = mix(pave, vec3(0.62, 0.42, 0.08), clamp(line, 0.0, 1.0) * worn * 0.8);
	pave = mix(pave, col, (1.0 - harbor) * smoothstep(0.55, 0.8, mid.g * 0.7 + grain * 0.5) * blown * (1.0 - 0.6 * lanes_));  // blown-in sand
	col = mix(col, grain * vec3(0.52, 0.80, 0.28) * mix(0.8, 1.15, mid.r), harbor * (1.0 - paved));
	col = mix(col, pave, paved);
	nor = mix(nor, mix(vec3(0.5, 0.5, 1.0), gn, 0.22), paved);

	float slick = 0.0;
	float pool = 0.0;
	if (soak > 0.004) {
		float level_ = smoothstep(0.965, 0.995, flat_);
		float dip = mix(big.g * 0.45 + mid.r * 0.55, 0.62 - grain * 0.35 + 0.25 * mid.r, 0.35) + wheel * 0.06 * (1.0 - paved);
		pool = level_ * smoothstep(0.68 - 0.17 * soak - 0.03 * paved - 0.04 * smoothstep(15.0, 60.0, dist), 0.74 - 0.17 * soak + 0.05 * smoothstep(15.0, 60.0, dist), dip) * smoothstep(0.25, 0.7, soak) * (1.0 - 0.8 * sand);
		slick = soak * mix(0.55, 1.0, paved);
		col *= mix(1.0, mix(0.50, 0.62, paved), soak);
		col = mix(col, col * 0.55, pool);
		vec2 bend = vec2(0.0);
		if (pelt > 0.01 && dist < 26.0) {  // rings where drops land
			float close = 1.0 - smoothstep(12.0, 26.0, dist);
			for (int i = 0; i < 2; i++) {
				vec2 g = p * (i == 0 ? 3.1 : 4.7) + float(i) * 7.3;
				vec2 id = floor(g);
				vec2 dice = fract(sin(vec2(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)))) * 43758.5453);
				float life = fract(TIME * (1.5 + dice.x) + dice.y * 7.0);
				vec2 d = fract(g) - 0.3 - 0.4 * dice;
				float l = length(d);
				float ring = sin((l - life * 0.42) * 46.0) * smoothstep(0.10, 0.0, abs(l - life * 0.42)) * (1.0 - life) * step(dice.x, pelt + 0.15);
				bend += d / max(l, 0.02) * ring * close;
				// the splash itself: a speck of light for a moment
				col += vec3(0.16, 0.18, 0.20) * smoothstep(0.075, 0.02, l) * smoothstep(0.16, 0.03, life) * step(dice.x, pelt) * close * paved;
			}
		}
		nor = mix(nor, vec3(0.5, 0.5, 1.0), pool * 0.96);
		nor.xy += bend * (0.10 + 0.22 * pool);
	}
	if (dusty > 0.004) {
		// sand lies over everything, and snakes of it run along the ground with the wind
		vec2 q = vec2(dot(p, vec2(-0.93, 0.37)), dot(p, vec2(-0.37, -0.93)));
		float snake = texture(noise_t, vec2((q.x - blown_at * 1.1) / 19.0, q.y / 2.6 + 0.35 * sin(q.x * 0.21))).r * 0.6
			+ texture(noise_t, vec2((q.x - blown_at * 1.5) / 7.0, q.y / 1.1)).g * 0.4;
		vec3 fine = vec3(0.50, 0.365, 0.235) * (0.8 + 0.4 * grain);
		col = mix(col, fine, dusty * (0.22 + 0.20 * mid.g));
		col = mix(col, fine * 1.35, dusty * smoothstep(0.50, 0.68, snake) * 0.55 * (1.0 - smoothstep(30.0, 80.0, dist)));
	}

	ALBEDO = col;
	NORMAL_MAP = nor;
	NORMAL_MAP_DEPTH = mix(1.35, 0.6, smoothstep(10.0, 60.0, dist)) * (1.0 - 0.45 * sand) * (1.0 - 0.8 * wet) * (1.0 - 0.35 * slick);
	ROUGHNESS = mix(clamp(arm.g * 0.25 + 0.75, 0.0, 1.0) - paved * 0.12 - wet * 0.62, mix(0.42, mix(0.05, 0.16, smoothstep(15.0, 60.0, dist)), pool), max(slick * 0.8, pool));
	AO = mix(1.0, arm.r, 0.85);
	SPECULAR = 0.22 + max(wet * 0.3, slick * 0.28);
}
