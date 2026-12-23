shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// The dark under a car, darkest at the tires. Pulled a little towards you, so uneven ground does not swallow it.

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w += normalize(CAMERA_POSITION_WORLD - w) * 0.10;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.62, q.x) * smoothstep(1.0, 0.80, q.y);
	ALBEDO = vec3(0.012, 0.009, 0.007);
	ALPHA = edge * 0.74;
}
