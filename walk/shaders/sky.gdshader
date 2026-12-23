shader_type sky;
// The whole day from one photo of a low sun: open blue sky at noon, the photo itself when the sun is low, stars at night.
uniform sampler2D photo : filter_linear, source_color, hint_default_black, repeat_enable;
uniform float day = 0.0;    // 1 when the sun is high
uniform float night = 0.0;  // 1 when it is dark
uniform float cover = 0.0;  // clouds or haze, 0 to 1: for the light on things, the clouds you see are in air.gdshader
uniform float dust = 0.0;
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform vec3 moon = vec3(0.0, 1.0, 0.0);

float h(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void sky() {
	vec3 p = texture(photo, SKY_COORDS).rgb * 0.95;
	float y = max(EYEDIR.y, 0.0);
	// the sun in the photo stays low, so by day it is held back and the real one drawn on top
	vec3 clouds = min(p, vec3(mix(200.0, 1.1, day)));
	vec3 blue = mix(vec3(0.55, 0.68, 0.84), vec3(0.11, 0.27, 0.60), pow(y, 0.5));
	vec3 c = mix(clouds, blue + dot(clouds, vec3(0.33)) * 0.25, day * 0.72);
	float s = dot(EYEDIR, sun);
	c += day * vec3(1.0, 0.94, 0.84) * (smoothstep(0.9996, 0.9999, s) * 24.0 + pow(max(s, 0.0), 220.0) * 0.8);

	vec3 dark = mix(vec3(0.020, 0.028, 0.055), vec3(0.005, 0.009, 0.024), pow(y, 0.6));
	float cloud = smoothstep(0.15, 0.9, dot(min(p, vec3(1.0)), vec3(0.33)));
	dark += cloud * vec3(0.016, 0.021, 0.034);
	vec3 cell = floor(EYEDIR * 190.0);
	vec3 off = fract(EYEDIR * 190.0) - 0.5;
	float r = h(cell);
	dark += step(0.9965, r) * smoothstep(0.35, 0.0, length(off)) * (0.25 + 0.9 * h(cell + 7.0)) * (1.0 - cloud * 0.8) * smoothstep(0.02, 0.25, y);
	float m = dot(EYEDIR, moon);
	dark += vec3(0.80, 0.86, 1.0) * (smoothstep(0.99975, 0.99985, m) * 2.2 + pow(max(m, 0.0), 600.0) * 0.10);
	COLOR = mix(c, dark, night);
	// behind closed clouds the sky itself goes gray too, or its blue would shine along every roof edge
	vec3 dull = mix(vec3(0.36, 0.39, 0.43), vec3(0.50, 0.35, 0.22), dust) * (0.55 + 0.75 * y) * mix(1.0, 0.03, night);
	COLOR = mix(COLOR, dull, AT_CUBEMAP_PASS ? cover * 0.92 : smoothstep(0.55, 0.9, cover));
}
