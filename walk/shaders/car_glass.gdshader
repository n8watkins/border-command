shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
// The panes of a car near you: clear when you look straight in, a mirror from the side, a little dust at the rim.
uniform sampler2D noise_t : repeat_enable, filter_linear_mipmap;
uniform float wear = 0.3;
varying vec3 at_;

void vertex() {
	at_ = VERTEX;
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float side = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	float dust = texture(noise_t, at_.zy * 0.8).r * texture(noise_t, at_.zy * 2.7).r * wear * 0.55;
	ALBEDO = mix(vec3(0.015, 0.022, 0.021), vec3(0.33, 0.25, 0.17), clamp(dust * 2.0, 0.0, 0.8));
	ALPHA = clamp(0.20 + 0.62 * side + dust * 0.6, 0.0, 0.9);
	ROUGHNESS = 0.04 + dust * 0.5;
	SPECULAR = 0.9;
}
