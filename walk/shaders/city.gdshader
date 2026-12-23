shader_type spatial;
// Far-off buildings: a box with rows of windows, some of them lit.
uniform float lit = 0.4;  // how bright the windows are
varying vec3 lp;
varying vec3 ln;
varying flat vec3 tint;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = (VERTEX + 0.5) * size;
	ln = NORMAL;
	tint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec2 q = (abs(ln.x) > 0.5 ? lp.zy : lp.xy) / vec2(3.2, 3.6);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	float win = step(0.18, f.x) * step(f.x, 0.86) * step(0.25, f.y) * step(f.y, 0.8) * step(abs(ln.y), 0.5);
	float r = fract(sin(dot(cell + tint.xy * 91.0, vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = mix(tint, vec3(0.05, 0.07, 0.09), win);
	EMISSION = vec3(1.0, 0.72, 0.4) * win * step(0.8, r) * lit;
	ROUGHNESS = mix(0.9, 0.15, win);
}
