shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// Things kilometers away: only an outline in the haze. COLOR is their own color, its alpha how much haze lies in front.
uniform vec3 haze = vec3(0.60, 0.60, 0.62);
uniform float dark = 0.0;  // 1 at night, when they are only a shape against the sky

void fragment() {
	ALBEDO = mix(mix(COLOR.rgb, haze, COLOR.a), vec3(0.012, 0.017, 0.032), dark);
}
