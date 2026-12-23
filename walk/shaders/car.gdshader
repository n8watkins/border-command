shader_type spatial;
// Every vehicle: paint, trim and lamps in one surface, so a kind of car is one draw however many there are.
// COLOR.a says what a face is: 0 paint, 1/3 trim with its own color, 2/3 headlights, 1 tail lights.
// INSTANCE_CUSTOM is this car: which paint, brakes on, headlights on, how dusty.
uniform vec3 paints[8] : source_color;
uniform sampler2D noise_t : repeat_enable, filter_linear_mipmap;
varying flat vec4 own;
varying vec3 at_;
varying vec3 up_;

void vertex() {
	own = INSTANCE_CUSTOM;
	at_ = VERTEX;
	up_ = NORMAL;
}

void fragment() {
	float part = COLOR.a * 3.0;
	float n = texture(noise_t, at_.zy * 0.35 + own.w * 7.0).r;
	float dust = clamp(smoothstep(0.95, 0.15, at_.y) * 0.75 + max(up_.y, 0.0) * 0.30, 0.0, 1.0) * (0.35 + 0.9 * n) * (0.25 + 0.75 * own.w);
	vec3 dirt = vec3(0.30, 0.21, 0.13);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	if (part < 0.5) {
		ALBEDO = mix(paints[int(own.x + 0.5)], dirt, dust * 0.55);
		ROUGHNESS = mix(0.24, 0.85, clamp(dust * 1.3, 0.0, 1.0));
		SPECULAR = 0.6;
	} else if (part < 1.5) {
		float bright = max(COLOR.r, max(COLOR.g, COLOR.b));
		ALBEDO = mix(COLOR.rgb, dirt, dust * 0.4);
		ROUGHNESS = mix(0.62, 0.35, smoothstep(0.30, 0.40, bright));
	} else if (part < 2.5) {
		ALBEDO = vec3(0.62, 0.63, 0.62);
		ROUGHNESS = 0.12;
		EMISSION = vec3(1.0, 0.93, 0.78) * own.z * 5.0;
	} else {
		ALBEDO = vec3(0.24, 0.008, 0.008);
		ROUGHNESS = 0.16;
		EMISSION = vec3(1.0, 0.035, 0.015) * (own.z * 0.5 + own.y * 2.6);
	}
}
