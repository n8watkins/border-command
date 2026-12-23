shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_t : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth_t : hint_depth_texture, filter_nearest;
uniform vec3 deep : source_color = vec3(0.012, 0.075, 0.10);
uniform vec3 shallow : source_color = vec3(0.07, 0.27, 0.27);
uniform float chop = 1.0;
uniform sampler2D shore_t : filter_linear, repeat_disable;  // meters from the waterline, plus is land
uniform vec4 shore_at = vec4(0.0, 0.0, 1.0, 1.0);  // corner and size of that map
uniform vec2 shore_dir = vec2(1.0, 0.0);  // the way the beach runs
uniform float surf = 0.0;  // 1 where waves break on a beach
varying vec3 wp;

void vertex() {
	VERTEX.y += surf * (0.09 * sin(TIME * 0.62) + 0.05 * sin(TIME * 0.97 + 1.0));  // the water runs up the sand and back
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
	if (surf > 0.5) {
		g *= mix(0.3, 1.0, smoothstep(0.0, 25.0, -texture(shore_t, (vec2(wp.x, -wp.z) - shore_at.xy) / shore_at.zw).r));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x, 1.0, -g.y)), 0.0)).xyz);
	float there = texture(depth_t, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	there = there * 2.0 - 1.0;  // the browser keeps depth from -1 to 1; without this all water counts as ankle-deep and foams
#endif
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, there, 1.0);
	float below = max(0.0, VERTEX.z - q.z / q.w);
	float shore = 1.0 - smoothstep(0.0, 3.2, below);
	float wave = 0.5 + 0.5 * sin(below * 3.0 - TIME * 0.9 + c * 5.0);
	float foam = shore * smoothstep(0.55, 0.9, wave * 0.6 + c * 0.35) + smoothstep(1.32, 1.5, c) * 0.35 * chop;
	float clear = exp(-below * 0.16);
	float thick = 0.35 + below * 0.6;
	if (surf > 0.5) {
		float off = -texture(shore_t, (vec2(wp.x, -wp.z) - shore_at.xy) / shore_at.zw).r;
		// along the beach and away from it, so everything is drawn out into lines parallel to the shore
		vec2 q2 = vec2(dot(vec2(wp.x, -wp.z), shore_dir), off);
		float bend = texture(noise_t, q2 / vec2(130.0, 90.0) + TIME * 0.0015).g;
		float lace = texture(noise_t, q2 / vec2(5.2, 2.1) + vec2(0.0, TIME * 0.03)).r * 0.5 + texture(noise_t, wp.xz / 1.3).b * 0.3 + texture(noise_t, wp.xz / 0.47).g * 0.2;
		// rows of breakers roll in: a sharp front, and white water thinning out behind it
		float roll = off / 13.0 + TIME * 0.085 + bend * 1.1;
		float back = fract(roll);
		float row = fract(sin(mod(floor(roll), 61.0) * 12.9898) * 437.585);
		float zone = smoothstep(1.0, 6.0, off) * (1.0 - smoothstep(20.0, 44.0, off + row * 12.0));
		float along = smoothstep(0.36, 0.58, textureLod(noise_t, vec2(q2.x / 83.0 + row * 7.0, row), 0.0).b);
		float white = smoothstep(0.0, 0.05, back) * exp(-back * 5.0) * along * zone;
		float edge = 1.0 - smoothstep(-0.5, 3.2, off + (bend - 0.5) * 5.0);
		foam = clamp(white * 2.2 * smoothstep(0.25, 0.65, lace + white * 0.55) + edge * smoothstep(0.40, 0.66, lace) * 0.9, 0.0, 1.0);
		foam = max(foam, smoothstep(1.36, 1.5, c) * 0.3 * smoothstep(30.0, 60.0, off));
		float deepness = max(0.0, off * 0.07);
		clear = exp(-deepness * 0.75);
		thick = 0.20 + deepness * 0.85 + foam * 0.7;
		// the last film of water ends in tongues, not in a ruler line
		thick *= smoothstep(0.0, 0.9, off + 1.7 + (texture(noise_t, q2 / vec2(19.0, 40.0) + TIME * 0.004).r - 0.5) * 5.0);
	}
	foam = clamp(foam, 0.0, 1.0);
	ALBEDO = mix(mix(deep, shallow, clear), vec3(0.85, 0.88, 0.86), foam * 0.8);
	ROUGHNESS = mix(0.10, 0.6, foam) + min(0.25, dist * 0.0006);
	SPECULAR = 0.5;
	ALPHA = clamp(thick, 0.0, 1.0);
}
