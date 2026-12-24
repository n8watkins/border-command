shader_type spatial;
// The other half of rim.gdshader: a little light along the edges of the body itself.
// It is mixed in, not added: white clothes under a lamp would start to glare.
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tone : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float light = 1.0;
uniform float much = 0.0;

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = tone.rgb * light;
	ALPHA = (0.03 + 0.5 * edge) * much;
}
