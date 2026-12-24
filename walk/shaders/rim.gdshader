shader_type spatial;
// A soft line around whoever you point at: the same body a finger wider, seen from the inside, so only the edge shows.
render_mode unshaded, cull_front, blend_mix, depth_draw_always, shadows_disabled, fog_disabled;

uniform vec4 tone : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float light = 1.0;
uniform float width = 0.0030; // of the distance, so it stays as thin on the screen far away
uniform float much = 0.0;

void vertex() {
	vec3 away = VERTEX - (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float far = length(away);
	// and a little farther back, or there is a line around every lip and nostril
	VERTEX += NORMAL * clamp(width * far, 0.004, 0.022) + away / far * 0.07;
}

void fragment() {
	ALBEDO = tone.rgb * light;
	ALPHA = 0.85 * much;
}
