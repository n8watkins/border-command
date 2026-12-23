shader_type spatial;
render_mode cull_disabled;
// The flag by the gate: pole and cloth in one, with the paint in COLOR. The cloth hangs from x = 0 and blows along x.
uniform float gale = 0.0;  // 0 a breeze, 1 a storm

void vertex() {
	float x = max(VERTEX.x - 0.06, 0.0) * step(6.3, VERTEX.y) * step(VERTEX.y, 7.9);
	float ripple = sin(x * 4.2 - TIME * 5.0 + VERTEX.y * 0.8) + 0.45 * sin(x * 7.1 - TIME * 8.3);
	float fast = sin(x * 5.6 - TIME * 13.0 + VERTEX.y * 1.1);
	VERTEX.z += x * mix(ripple * 0.07, fast * 0.10 + ripple * 0.03, gale);
	VERTEX.y -= x * x * mix(0.20, 0.02, gale) - x * 0.02 * sin(TIME * 2.1);
	VERTEX.x -= x * mix(0.16, 0.0, gale);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = COLOR.rgb * 0.35;
}
