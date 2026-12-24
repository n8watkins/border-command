shader_type canvas_item;
// The body camera: wide lens, color fringing, turn blur, sensor grain, compression blocks, dark corners.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float amount = 1.0;      // the "camera effects" slider
uniform vec2 smear = vec2(0.0);  // how fast the view is turning, in screen widths per frame
uniform float flare = 0.0;
uniform vec2 sun_uv = vec2(0.5);
uniform float fade = 1.0;
uniform float glitch = 0.0;
uniform float clean = 0.0;       // 1 while inspecting something
uniform float t = 0.0;
uniform vec2 shimmer = vec2(0.0, 0.5);  // heat: how much, and how high the horizon is

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec2 lens(vec2 uv, float k) {
	vec2 c = uv - 0.5;
	float r2 = dot(c * vec2(1.25, 0.9), c * vec2(1.25, 0.9));
	return 0.5 + c * (1.0 + k * r2) / (1.0 + k * 0.60);
}

void fragment() {
	float fx = amount;
	vec2 uv = UV;
	float line = h(vec2(floor(uv.y * 48.0), floor(t * 24.0)));
	uv.x += glitch * step(0.82, line) * (line - 0.9) * 0.35;
	if (shimmer.x > 0.01) {
		float band = exp(-abs(uv.y - shimmer.y + 0.004) * 34.0) * shimmer.x;
		uv.y += band * 0.0016 * (sin(uv.y * 520.0 - t * 9.0 + sin(uv.x * 37.0 + t * 1.7) * 2.0) + 0.6 * sin(uv.x * 170.0 + uv.y * 300.0 - t * 13.0));
		uv.x += band * 0.0007 * sin(uv.y * 410.0 - t * 11.0);
	}
	float k = 0.34 * fx;
	vec3 col = vec3(0.0);
	float ca = 0.0024 * fx * (1.0 - 0.6 * clean);
	vec2 sm = smear * fx;
	float jitter = h(UV * 931.0 + t) - 0.5;
	int looks = dot(sm, sm) > 1e-8 ? 7 : 1;  // standing still, all seven would be the same
	for (int i = 0; i < looks; i++) {
		vec2 u = uv + sm * ((float(i) + jitter) / 6.0 - 0.5);
		vec2 d = u - 0.5;
		float e = dot(d, d) * 2.0;
		col.r += textureLod(screen, lens(u + d * ca * e, k), 0.0).r;
		col.g += textureLod(screen, lens(u, k), 0.0).g;
		col.b += textureLod(screen, lens(u - d * ca * e, k), 0.0).b;
	}
	col /= float(looks);
	vec2 px = 1.0 / vec2(textureSize(screen, 0));
	vec3 soft = (textureLod(screen, lens(uv + px * vec2(1.6, 0.0), k), 0.0).rgb + textureLod(screen, lens(uv - px * vec2(1.6, 0.0), k), 0.0).rgb
		+ textureLod(screen, lens(uv + px * vec2(0.0, 1.6), k), 0.0).rgb + textureLod(screen, lens(uv - px * vec2(0.0, 1.6), k), 0.0).rgb) * 0.25;
	// cheap in-camera sharpening
	col += (col - soft) * 0.45 * fx * (1.0 - smoothstep(0.0, 0.01, length(sm)));

	float asp = px.y / px.x;
	// veiling glare and a smudge on the plastic cover
	vec2 sd = (UV - sun_uv) * vec2(asp, 1.0);
	float g = exp(-dot(sd, sd) * 5.0) * 0.30 + exp(-length(sd) * 2.2) * 0.16;
	g += exp(-abs(sd.y) * 46.0) * exp(-abs(sd.x) * 1.7) * 0.16;
	float smudge = 0.75 + 0.5 * h(floor(UV * vec2(9.0, 5.0)));
	col += vec3(1.0, 0.72, 0.42) * g * flare * mix(1.0, smudge, 0.25) * mix(0.5, 1.0, fx);

	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	// compression: faint 8 px blocks, worst in the dark and while turning
	vec2 block = floor(FRAGCOORD.xy / 8.0);
	float bn = h(block + floor(t * 12.0)) - 0.5;
	col += bn * fx * (1.0 - 0.7 * clean) * (0.012 + 0.03 * clamp(length(sm) * 40.0, 0.0, 1.0)) * (1.2 - lum);
	float gr = h(FRAGCOORD.xy + fract(t * 7.31) * 517.0) + h(FRAGCOORD.xy * 1.7 + fract(t * 3.17) * 911.0) - 1.0;
	col += gr * fx * (1.0 - 0.6 * clean) * mix(0.060, 0.020, clamp(lum * 1.6, 0.0, 1.0));

	// the look: lifted greenish blacks, warm highlights, slightly drained
	col = mix(vec3(lum), col, mix(1.0, 0.90, fx));
	col = mix(col, col * vec3(0.98, 1.01, 0.95) + vec3(0.010, 0.014, 0.013), fx);
	vec2 v = (UV - 0.5) * vec2(1.12, 1.0);
	col *= mix(1.0, smoothstep(0.86, 0.36, length(v)), 0.62 * fx);
	COLOR = vec4(col * fade, 1.0);
}
