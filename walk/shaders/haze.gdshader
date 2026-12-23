shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// Things kilometers away: only an outline in the haze. COLOR is their own color, its alpha how much haze lies in front.
uniform vec3 haze = vec3(0.60, 0.60, 0.62);

void fragment() {
	ALBEDO = mix(COLOR.rgb, haze, COLOR.a);
}
