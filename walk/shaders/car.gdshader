shader_type spatial;
// Every vehicle: paint, trim, lamps, wheels, plates and seats in one surface, so all cars of a kind at one distance are one draw.
// COLOR.a says what a face is (PARTS in tools-src/build_cars.py): 0 body, 1 lamp, 2 wheel, 3 plain, 4 plate, 5 dark glass, 7 spare wheel.
// INSTANCE_CUSTOM is this car: paint + 8 * which plate, 2 * brake + headlights, how far the wheels rolled, how they are turned.
uniform vec3 paints[8] : source_color;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;  // of this kind; alpha is 1 where there is paint
uniform sampler2D parts : source_color, filter_linear_mipmap;
uniform sampler2D noise_t : repeat_enable, filter_linear_mipmap;
uniform vec4 axles;  // where the front and the rear one are, the size of a wheel, half the track
uniform float wear = 0.3;  // 0 fresh from the wash, 1 twenty years in the desert
varying flat vec4 own;
varying vec3 at_;
varying vec3 up_;

void vertex() {
	own = INSTANCE_CUSTOM;
	float part = floor(COLOR.a * 7.0 + 0.5);
	if (part == 2.0) {
		bool ahead = VERTEX.z < 0.5 * (axles.x + axles.y);
		vec3 c = vec3(sign(VERTEX.x) * axles.w, axles.z, ahead ? axles.x : axles.y);
		float s = sin(own.z), k = cos(own.z);
		mat3 roll = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, k, -s), vec3(0.0, s, k));
		if (ahead) {
			float a = sin(own.w), b = cos(own.w);
			roll = mat3(vec3(b, 0.0, -a), vec3(0.0, 1.0, 0.0), vec3(a, 0.0, b)) * roll;
		}
		VERTEX = c + roll * (VERTEX - c);
		NORMAL = roll * NORMAL;
	}
	if (part == 4.0) {
		float n = floor(own.x / 8.0);
		UV = vec2(2.0 / 3.0, 0.5) + vec2((UV.x + mod(n, 2.0)) / 6.0, (UV.y + floor(n / 2.0)) / 8.0);
	}
	at_ = VERTEX;
	up_ = NORMAL;
}

void fragment() {
	float part = floor(COLOR.a * 7.0 + 0.5);
	float plate = floor(own.x / 8.0);
	float brake = step(2.0, own.y);
	float lights = own.y - 2.0 * brake;
	float n = texture(noise_t, at_.zy * 0.31 + plate * 0.17).r;
	float fine = texture(noise_t, at_.zy * vec2(1.9, 1.3) + at_.x * 0.7).r;
	float dirty = wear * (0.55 + 0.45 * fract(plate * 0.37 + 0.2));
	// dust: from the road up the sides, and settled on what looks up
	float dust = (smoothstep(1.05, 0.12, at_.y + 0.35 * (n - 0.5)) * 0.85 + max(up_.y, 0.0) * 0.34) * (0.35 + 1.1 * n * fine) * dirty * 1.6;
	dust = clamp(dust, 0.0, 0.92);
	vec3 dirt = vec3(0.33, 0.235, 0.15);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	if (part == 0.0) {
		vec4 t = texture(skin, UV);
		float paint = smoothstep(0.55, 0.9, t.a);
		vec3 p = paints[int(mod(own.x, 8.0) + 0.5)] * t.rgb;
		float old = smoothstep(0.6, 1.0, wear);
		// the sun bleaches what looks up, and rust starts low down and at the edges
		p = mix(p, vec3(dot(p, vec3(0.33))) * 0.8 + 0.12, old * max(up_.y, 0.0) * (0.25 + 0.5 * n));
		float rust = old * smoothstep(0.60, 0.72, n * 0.72 + fine * 0.35 + smoothstep(0.75, 0.25, at_.y) * 0.16);
		p = mix(p, vec3(0.13, 0.052, 0.022) * (0.5 + fine), rust);
		float shine = clamp(t.a / 0.42, 0.0, 1.0);
		ALBEDO = mix(mix(t.rgb, p, paint), dirt, dust * mix(0.75, 0.85, paint));
		METALLIC = (1.0 - paint) * smoothstep(0.75, 1.0, shine) * (1.0 - dust);
		float r = mix(mix(0.75, 0.16, shine), mix(0.13, 0.48, max(old * 0.8, rust)), paint);
		ROUGHNESS = mix(r, 0.92, clamp(dust * 1.25, 0.0, 1.0));
		SPECULAR = mix(0.5, 0.72, paint);
		CLEARCOAT = paint * (1.0 - clamp(dust * 1.6 + old * 0.6, 0.0, 1.0));
		CLEARCOAT_ROUGHNESS = 0.05;
	} else if (part == 1.0) {
		vec3 t = texture(parts, UV).rgb;
		ALBEDO = mix(t, dirt, dust * 0.5);
		ROUGHNESS = mix(0.10, 0.6, dust);
		SPECULAR = 0.7;
		float white = smoothstep(0.55, 0.85, t.b / max(t.r, 0.02));
		float red = smoothstep(0.35, 0.12, t.g / max(t.r, 0.02)) * smoothstep(0.02, 0.10, t.r);
		EMISSION = at_.z < 0.0 ? (t + 0.15) * vec3(1.0, 0.92, 0.76) * white * lights * 5.0 : (t + vec3(0.12, 0.0, 0.0)) * vec3(1.0, 0.12, 0.07) * red * (lights * 0.9 + brake * 4.5);
	} else if (part == 2.0 || part == 7.0) {
		vec4 t = texture(parts, UV);
		float rim = smoothstep(0.1, 0.3, t.a);
		float d = clamp(dirty * (0.15 + 0.7 * n * fine), 0.0, 0.8);
		ALBEDO = mix(t.rgb, dirt * 0.8, d * mix(0.55, 0.6, rim));
		METALLIC = rim * 0.75 * (1.0 - d);
		ROUGHNESS = mix(0.88, 0.34 + 0.5 * d, rim);
	} else if (part == 4.0) {
		ALBEDO = mix(texture(parts, UV).rgb, dirt, dust * 0.4);
		ROUGHNESS = 0.42;
	} else if (part == 5.0) {
		ALBEDO = mix(vec3(0.012, 0.015, 0.016), dirt, dust * 0.30);
		ROUGHNESS = mix(0.04, 0.5, dust * 0.6);
		SPECULAR = 0.8;
	} else {
		ALBEDO = COLOR.rgb * (0.8 + 0.4 * fine);
		ROUGHNESS = 0.78;
	}
}
