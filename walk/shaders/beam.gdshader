shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// The light a car throws on the road, and the glare of its lamps. Painted, because a real lamp for each car is too much for a browser.
uniform float glare = 0.0;  // 1 for the glare: a round spot that faces you
varying flat vec4 own;

void vertex() {
	own = COLOR;
	if (glare > 0.5) {
		vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float facing = max(0.0, dot(normalize(CAMERA_POSITION_WORLD - c), normalize(MODEL_MATRIX[2].xyz)));  // a lamp shines along its z
		own.a *= pow(facing, own.g > 0.5 ? 3.0 : 1.2);
		float size = length(MODEL_MATRIX[0].xyz);
		c += normalize(CAMERA_POSITION_WORLD - c) * 0.12;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), vec4(c, 1.0));
	}
}

void fragment() {
	float a;
	if (glare > 0.5) {
		float d = length(UV - 0.5) * 2.0;
		a = pow(max(0.0, 1.0 - d), 2.6) + 0.5 * smoothstep(0.28, 0.05, d);
	} else {
		// UV.x across, UV.y from the bumper on
		float far = UV.y;
		float x = abs(UV.x - 0.5) * 2.0;
		float two = exp(-pow((x - 0.34 * (1.0 - far * 0.7)) / (0.20 + 0.25 * far), 2.0));
		a = two * smoothstep(0.0, 0.10, far) * pow(max(0.0, 1.0 - far), 1.6) * smoothstep(1.0, 0.75, x);
	}
	ALBEDO = own.rgb * own.a * a;
}
