shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A way on the ground, lit softly: brightest in the middle, with slow waves running the way people will walk.

uniform vec4 tint : source_color = vec4(1.0);
uniform float show = 1.0;

void fragment() {
	float edge = smoothstep(0.0, 0.4, UV.x) * smoothstep(1.0, 0.6, UV.x);
	float run = fract(UV.y / 6.0 - TIME * 0.22);
	float flow = 0.5 + 0.5 * smoothstep(0.35, 0.8, run) * smoothstep(1.0, 0.9, run);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * edge * flow * show * smoothstep(0.0, 5.0, UV.y);
}
