shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_t : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth_t : hint_depth_texture, filter_nearest;
uniform vec3 deep : source_color = vec3(0.012, 0.075, 0.10);
uniform vec3 shallow : source_color = vec3(0.07, 0.27, 0.27);
uniform float chop = 1.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float h(vec2 p) {
	return texture(noise_t, p / 23.0 + TIME * vec2(0.010, 0.004)).r + 0.6 * texture(noise_t, p / 9.0 - TIME * vec2(0.012, 0.021)).g
		+ 0.3 * texture(noise_t, p / 3.1 + TIME * vec2(-0.03, 0.035)).b;
}

void fragment() {
	float dist = length(VERTEX);
	float e = 0.35 + dist * 0.004;
	float c = h(wp.xz);
	vec2 g = vec2(h(wp.xz + vec2(e, 0.0)) - c, h(wp.xz + vec2(0.0, e)) - c) / e * chop * 0.55 / (1.0 + dist * 0.004);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x, 1.0, -g.y)), 0.0)).xyz);
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_t, SCREEN_UV).r, 1.0);
	float below = max(0.0, VERTEX.z - q.z / q.w);
	float shore = 1.0 - smoothstep(0.0, 3.2, below);
	float wave = 0.5 + 0.5 * sin(below * 3.0 - TIME * 0.9 + c * 5.0);
	float foam = shore * smoothstep(0.55, 0.9, wave * 0.6 + c * 0.35) + smoothstep(1.32, 1.5, c) * 0.35 * chop;
	foam = clamp(foam, 0.0, 1.0);
	ALBEDO = mix(mix(deep, shallow, exp(-below * 0.16)), vec3(0.85, 0.88, 0.86), foam * 0.8);
	ROUGHNESS = mix(0.10, 0.6, foam) + min(0.25, dist * 0.0006);
	SPECULAR = 0.5;
	ALPHA = clamp(0.35 + below * 0.6, 0.0, 1.0);
}
