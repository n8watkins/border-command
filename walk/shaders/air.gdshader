shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_test_disabled, depth_draw_never, blend_premul_alpha;
// What hangs in the air: blowing dust, sea fog, the gray of rain, and the clouds overhead. One pass over the whole picture, only in bad weather.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_t : hint_depth_texture, filter_nearest;
uniform float thick = 0.0;  // per meter, on the ground
uniform float tall = 12.0;  // meters up until it is a third as thick
uniform float ground = 0.0;
uniform float rough = 0.5;  // 0 an even haze, 1 torn into gusts
uniform vec2 grain = vec2(40.0, 13.0);  // how long and how wide a gust is
uniform vec2 wind = vec2(1.0, 0.0);
uniform vec2 drift = vec2(0.0);  // how far the air has blown, in meters
uniform vec3 tone = vec3(0.5);
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_tone = vec3(0.0);  // the sun shining through it
uniform float cover = 0.0;  // clouds
uniform float shade = 1.0;  // how light the clouds are
uniform vec2 cloud_drift = vec2(0.0);
uniform vec3 flash_way = vec3(0.0, 0.3, 1.0);
uniform float flash = 0.0;
uniform vec3 lamp_at[4];
uniform vec3 lamp_tone = vec3(0.0);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float gust(vec3 p) {
	vec2 q = vec2(dot(p.xz, wind), dot(p.xz, vec2(-wind.y, wind.x))) - vec2(drift.x, drift.y);
	float a = texture(noise_t, vec2(q.x / grain.x, q.y / grain.y + p.y / grain.y * 0.8) * 0.5).r;
	float b = texture(noise_t, vec2(q.x * 1.35 / grain.x, (q.y + p.y) / grain.y * 1.7) * 0.9 + 0.31).b;
	return clamp((a * 0.65 + b * 0.35 - 0.5) * 2.6 + 0.5, 0.0, 1.6);
}

void fragment() {
	float raw = texture(depth_t, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw * 2.0 - 1.0, 1.0);
#else
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
#endif
	bool sky = raw < 0.000012;
	vec3 to = sky ? vec3((SCREEN_UV * 2.0 - 1.0) / vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]), -1.0) : v.xyz / v.w;
	float dist = sky ? 5000.0 : length(to);
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(to, 0.0)).xyz);
	vec3 eye = CAMERA_POSITION_WORLD;
	float up = max(eye.y - ground, 0.0);
	float y = abs(dir.y) < 0.0005 ? 0.0005 : dir.y;

	// everything on the way there, thinning out with height
	float lost = thick * tall / y * (exp(-up / tall) - exp(-max(up + y * dist, -4.0) / tall));
	// gusts: looked up at three places along the way, from where the air gets thick
	float from = up > tall * 2.0 && dir.y < 0.0 ? min((up - tall * 2.0) / -dir.y, dist) : 0.0;
	float reach = min(dist, from + 75.0) - from;
	float g = gust(eye + dir * (from + reach * 0.16)) * 0.35 + gust(eye + dir * (from + reach * 0.45)) * 0.35 + gust(eye + dir * (from + reach * 0.9)) * 0.30;
	lost = max(0.0, lost) * mix(1.0, g, rough);
	float a = 1.0 - exp(-lost);
	float s = max(dot(dir, sun), 0.0);
	vec3 c = tone * mix(1.0, 0.72 + 0.5 * g, rough) + sun_tone * (pow(s, 24.0) * 0.55 + pow(s, 4.0) * 0.30);

	// lamps glow in it at night
	vec3 glow = vec3(0.0);
	if (lamp_tone.r > 0.001) {
		for (int i = 0; i < 4; i++) {
			vec3 q = lamp_at[i] - eye;
			float b = dot(q, dir);
			float h = sqrt(max(dot(q, q) - b * b, 0.09));
			glow += (atan((min(dist, 400.0) - b) / h) + atan(b / h)) / h;
		}
		glow *= lamp_tone * min(thick * 14.0, 0.5);
	}

	vec3 back = vec3(0.0);
	float over = 0.0;
	if (sky && cover > 0.004) {
		float rise = max(dir.y, 0.0);
		vec2 q = dir.xz / (rise + 0.16);
		float n1 = texture(noise_t, q * 0.055 + cloud_drift).r;
		float n2 = texture(noise_t, q * 0.17 + cloud_drift * 1.7 + n1 * 0.10).r;
		float n = n1 * 0.62 + n2 * 0.38;
		over = smoothstep(1.05 - cover * 1.15, 1.35 - cover * 1.15, n + 0.12) * smoothstep(-0.02, 0.03, dir.y);
		over = max(over, cover * smoothstep(0.75, 1.0, cover) * smoothstep(-0.02, 0.02, dir.y));
		float body = smoothstep(0.30, 0.72, n);
		vec3 gray = mix(vec3(0.62, 0.66, 0.71), vec3(0.17, 0.195, 0.23), body * cover) * shade;
		gray += sun_tone * pow(s, 6.0) * 0.25 * (1.0 - cover * 0.8);
		float lit = pow(max(dot(dir, flash_way), 0.0), 7.0);
		gray += vec3(0.62, 0.68, 0.86) * flash * (lit * (0.35 + 0.9 * (1.0 - body)) + 0.05);
		back = gray * over;
	}
	vec3 rgb = c * a + glow * mix(1.0, g, rough * 0.5) + back * (1.0 - a);
	ALBEDO = rgb;
	ALPHA = clamp(1.0 - (1.0 - a) * (1.0 - over), 0.0, 1.0);
}
