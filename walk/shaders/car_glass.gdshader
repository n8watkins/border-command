shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
// The panes of a car near you: clear when you look straight in, a mirror of the sky from the side, a little dust.
uniform sampler2D noise_t : repeat_enable, filter_linear_mipmap;
uniform float wear = 0.3;
uniform sampler2D sky_t : source_color, repeat_enable, filter_linear_mipmap;  // the sky and the desert, for what shines
uniform vec3 daylight = vec3(1.0);  // how bright that is now

vec3 around(vec3 r, float blur) {
	return textureLod(sky_t, vec2(atan(r.x, r.z) * 0.1591549, 0.5 - asin(clamp(r.y, -1.0, 1.0)) * 0.3183099), blur).rgb * daylight;
}
varying vec3 at_;

void vertex() {
	at_ = VERTEX;
}

void fragment() {
	vec3 n = dot(NORMAL, VIEW) > 0.0 ? NORMAL : -NORMAL;
	float grazing = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	vec3 to = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	to = normalize(to + vec3(0.0, 0.45, 0.0));  // panes are curved and lean in, so they show more sky than ground
	float dust = texture(noise_t, at_.zy * 0.8).r * texture(noise_t, at_.zy * 2.7).r * wear * 0.45;
	ALBEDO = mix(vec3(0.006, 0.010, 0.009), vec3(0.27, 0.20, 0.13), clamp(dust * 2.0, 0.0, 0.8));
	ALPHA = clamp(0.32 + 0.56 * grazing + dust * 0.5, 0.0, 0.92);
	EMISSION = around(to, 0.5) * (0.34 + 0.85 * grazing) * (1.0 - dust);
	ROUGHNESS = 0.3;
}
