shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D albedo_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float dry = 0.4;
uniform float sway = 1.0;
uniform float gale = 0.0;  // 0 a breeze, 1 a storm
uniform float glow = 0.5;
uniform float cut = 0.4;
varying float vary;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vary = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.54);
	float gust = 0.55 + 0.45 * sin(TIME * 0.7 + o.x * 0.08 + o.z * 0.05);
	float k = sway * VERTEX.y * VERTEX.y * 0.018 * gust;
	float f = sway * 0.006 * VERTEX.y;
	k *= 1.0 + gale * 2.6;
	f *= 1.0 + gale * 2.2;
	VERTEX.x -= gale * sway * VERTEX.y * VERTEX.y * 0.022;
	VERTEX.x += k * (0.7 + sin(TIME * 1.9 + o.x + vary * 6.0)) + f * sin(TIME * 7.0 + VERTEX.z * 9.0 + vary * 20.0);
	VERTEX.z += k * 0.6 * sin(TIME * 1.5 + o.z) + f * cos(TIME * 6.1 + VERTEX.x * 9.0);
}

void fragment() {
	vec4 t = texture(albedo_t, UV);
	float g = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	vec3 c = mix(t.rgb, g * vec3(1.55, 1.18, 0.62), clamp(dry + (vary - 0.5) * 0.35, 0.0, 1.0)) * tint.rgb * (0.8 + 0.4 * vary);
	ALBEDO = c;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	BACKLIGHT = c * glow * vec3(1.3, 1.1, 0.6);}
