shader_type canvas_item;
// Night vision from a drone: one color, soft in the fog and from high up, warm things glow, grain, dark corners.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 banks[6];           // fog: x, y and radius in meters
uniform float fog = 0.0;         // the same sums as Night.fog_at()
uniform vec2 at = vec2(0.0);     // the middle of the picture, in meters
uniform vec2 span = vec2(100.0); // what fits into the picture, in meters
uniform float high = 0.5;        // 0 low, 1 high
uniform float t = 0.0;
uniform float noise = 0.0;       // 1: no picture

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}

float lum(vec2 uv) { return textureLod(screen, uv, 0.0).r; }

void fragment() {
	vec2 m = at + (UV - 0.5) * span;
	float f = 0.0;
	for (int i = 0; i < 6; i++) {
		f = max(f, 1.0 - smoothstep(banks[i].z * 0.35, banks[i].z, distance(m, banks[i].xy)));
	}
	f = fog * (0.15 + 0.85 * f);
	float wisp = n(m * 0.035 + t * 0.05) * 0.6 + n(m * 0.09 - t * 0.08) * 0.4;
	float thick = clamp(f * mix(0.4, 0.9, high) * (0.75 + 0.5 * wisp), 0.0, 0.96);
	vec2 px = SCREEN_PIXEL_SIZE * (0.8 + 1.4 * high + 5.0 * thick);
	float v = lum(SCREEN_UV) * 0.28;
	float glow = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		vec2 d = vec2(cos(a), sin(a));
		v += lum(SCREEN_UV + d * px) * 0.09;
		glow += max(0.0, lum(SCREEN_UV + d * px * 5.0) - 0.55);
	}
	v += glow * 0.07;
	v = mix(v, 0.30 + 0.10 * wisp, thick);
	float g = h(floor(FRAGCOORD.xy / 2.0) + floor(t * 20.0) * 17.0) - 0.5;
	v += g * (0.05 + 0.05 * high);
	v = mix(v, 0.16 + g * 0.5, noise);
	vec2 c = UV - 0.5;
	v *= 1.0 - dot(c, c) * 1.05;
	v = clamp(v, 0.0, 1.0);
	vec3 cold = vec3(0.012, 0.045, 0.030);
	vec3 mid = vec3(0.17, 0.53, 0.27);
	vec3 warm = vec3(0.93, 1.0, 0.80);
	COLOR = vec4(v < 0.5 ? mix(cold, mid, v * 2.0) : mix(mid, warm, v * 2.0 - 1.0), 1.0);
}
