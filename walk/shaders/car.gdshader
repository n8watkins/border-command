shader_type spatial;
// Every vehicle: paint, trim, lamps, wheels, plates and seats in one surface, so all cars of a kind at one distance are one draw.
// COLOR.a says what a face is (PARTS in tools-src/build_cars.py): 0 body, 1 lamp, 2 wheel, 3 plain, 4 plate, 5 dark glass, 7 spare wheel.
// INSTANCE_CUSTOM is this car: paint + 8 * which plate, 2 * brake + headlights, how far the wheels rolled, how they are turned.
uniform vec3 paints[8];
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;  // of this kind; alpha is 1 where there is paint
uniform sampler2D parts : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_t : repeat_enable, filter_linear_mipmap;
uniform vec4 axles;  // where the front and the rear one are, the size of a wheel, half the track
uniform float wear = 0.3;  // 0 fresh from the wash, 1 twenty years in the desert
uniform sampler2D sky_t : source_color, repeat_enable, filter_linear_mipmap;  // the sky and the desert, for what shines
uniform vec3 daylight = vec3(1.0);  // how bright that is now
uniform vec4 seats = vec4(0.4, 0.6, 0.0, 0.9);  // how far out they are, how high, and where the front and the rear ones are

vec3 around(vec3 r, float blur) {
	return textureLod(sky_t, vec2(atan(r.x, r.z) * 0.1591549, 0.5 - asin(clamp(r.y, -1.0, 1.0)) * 0.3183099), blur).rgb * daylight;
}
varying flat vec4 own;
varying vec3 at_;
varying vec3 up_;
varying vec3 hub;  // from the middle of the wheel, turning with it
varying vec3 eye;  // where you are, as the car sees it

void vertex() {
	own = INSTANCE_CUSTOM;
	float part = floor(COLOR.a * 7.0 + 0.5);
	hub = vec3(0.0);
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	if (part == 2.0) {
		bool ahead = VERTEX.z < 0.5 * (axles.x + axles.y);
		vec3 c = vec3(sign(VERTEX.x) * axles.w, axles.z, ahead ? axles.x : axles.y);
		hub = VERTEX - c;
		float s = sin(own.z), k = cos(own.z);
		mat3 roll = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, k, -s), vec3(0.0, s, k));
		if (ahead) {
			float a = sin(own.w), b = cos(own.w);
			roll = mat3(vec3(b, 0.0, -a), vec3(0.0, 1.0, 0.0), vec3(a, 0.0, b)) * roll;
		}
		VERTEX = c + roll * hub;
		NORMAL = roll * NORMAL;
	}
	if (part == 4.0) {
		float n = mod(floor(own.x / 8.0), 32.0);
		UV = vec2(2.0 / 3.0, 0.5) + vec2((UV.x + mod(n, 4.0)) / 12.0, (UV.y + floor(n / 4.0)) / 16.0);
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
	// some come straight from the wash, others have the whole desert on them
	float dirty = clamp(wear * (0.25 + 1.3 * fract(plate * 0.37 + 0.2)), 0.0, 1.0);
	float arch = max(1.0 - abs(length(at_.zy - vec2(axles.x, axles.z)) - axles.z) * 5.0, 1.0 - abs(length(at_.zy - vec2(axles.y, axles.z)) - axles.z) * 5.0);
	float dust = (smoothstep(0.80, 0.22, at_.y + 0.3 * (n - 0.5)) * 0.9 + max(arch, 0.0) * 0.5 + max(up_.y, 0.0) * 0.10) * (0.35 + 1.1 * n * fine + 0.3 * fine) * dirty * 1.5;
	dust = clamp(dust, 0.0, 0.85);
	vec3 dirt = vec3(0.27, 0.19, 0.12);
	float side = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float grazing = pow(1.0 - side, 5.0);
	vec3 to = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	if (part == 0.0) {
		vec4 t = texture(skin, UV);
		float paint = smoothstep(0.55, 0.9, t.a);
		// the picture has old shading in it, a quarter of the light on the doors: keep the gaps and folds, not the gloom
		vec3 fold = pow(max(t.rgb, vec3(0.0)), vec3(0.28));
		vec3 p = paints[int(mod(own.x, 8.0) + 0.5)] * fold * mix(0.72, 1.0, smoothstep(0.25, 0.95, at_.y));  // the ground gives less light than the sky
		if (plate > 31.5) {  // the agency's own: white, with a green band that climbs toward the back
			float side_ = smoothstep(0.75, 0.6, abs(up_.y)) * smoothstep(0.75, 0.6, abs(up_.z));
			float band = at_.y - 0.62 - 0.22 * at_.z;
			vec3 green = vec3(0.010, 0.075, 0.040) * mix(0.6, 1.0, smoothstep(0.25, 0.95, at_.y));
			p = mix(p, green, side_ * smoothstep(-0.005, 0.005, band) * smoothstep(0.305, 0.295, band));
			p = mix(p, green, side_ * smoothstep(0.335, 0.345, band) * smoothstep(0.405, 0.395, band));
		}
		float old = smoothstep(0.6, 1.0, wear);
		// the sun bleaches what looks up, and rust starts low down and at the edges
		p = mix(p, vec3(dot(p, vec3(0.33))) * 0.8 + 0.06, old * max(up_.y, 0.0) * (0.2 + 0.4 * n));
		float rust = old * smoothstep(0.70, 0.78, n * 0.72 + fine * 0.35 + smoothstep(0.75, 0.25, at_.y) * 0.16);
		p = mix(p, vec3(0.13, 0.052, 0.022) * (0.5 + fine), rust);
		float shine = clamp(t.a / 0.42, 0.0, 1.0);
		float well = (1.0 - paint) * smoothstep(0.05, 0.02, max(t.r, max(t.g, t.b))) * step(shine, 0.8);  // wheel wells and the underside stay black
		ALBEDO = mix(mix(t.rgb * (0.6 - 0.45 * well), p, paint), dirt, dust * (1.0 - 0.85 * well));
		float chrome = (1.0 - paint) * smoothstep(0.75, 1.0, shine) * (1.0 - dust);
		METALLIC = 0.0;
		ROUGHNESS = mix(mix(mix(0.8, 0.3, shine), 0.32, paint), 0.95, max(dust, rust * 0.8));
		float gloss = paint * (1.0 - clamp(dust * 1.4, 0.0, 1.0)) * (1.0 - rust) * (1.0 - 0.55 * old);
		// clear coat: a sharp picture of the sky over the color, strong where you look along the metal
		vec3 mirror = around(to, 0.6 + 3.0 * old);
		mirror *= mirror * 1.25;  // bright sky stays, the haze goes
		EMISSION = mirror * (gloss * (0.055 + 0.85 * grazing) + chrome * 0.80 * t.r * (0.4 + 0.6 * t.r));
		ALBEDO *= 1.0 - gloss * (0.10 + 0.5 * grazing) - chrome * 0.75;
		// in the shade the whole sky and the bright desert light it: bluish from above, warm from below
		EMISSION += ALBEDO * daylight * mix(vec3(0.62, 0.56, 0.50), vec3(0.42, 0.45, 0.50), clamp(up_.y * 0.5 + 0.5, 0.0, 1.0));
	} else if (part == 1.0) {
		vec3 t = texture(parts, UV).rgb;
		// the glass is clear and the lamp behind it: a dark bowl of mirror with a bulb, moving as you walk past
		vec3 in_ = normalize(at_ - eye);
		float deep = 0.07;
		vec2 rel = (COLOR.rg - 0.5) * 0.6 + in_.xy / max(abs(in_.z), 0.35) * deep * vec2(1.0, 1.0);
		float big = max(0.035, COLOR.b * 0.2);
		float r = length(rel) / big;
		float white = smoothstep(0.55, 0.85, t.b / max(t.r, 0.02)) * step(at_.z, 0.0);
		float red = smoothstep(0.35, 0.12, t.g / max(t.r, 0.02)) * smoothstep(0.02, 0.10, t.r) * step(0.0, at_.z);
		float amber = clamp(1.0 - white - red, 0.0, 1.0);
		vec3 ribs = t * t;
		vec3 bowl = around(normalize(vec3(rel.x / big * 1.4, rel.y / big * 1.4, at_.z < 0.0 ? -0.6 : 0.6)), 2.0);
		float ring = smoothstep(1.02, 0.95, r) * smoothstep(0.20, 0.55, r);
		float bulb = smoothstep(0.24, 0.17, r);
		vec3 clear = mix(vec3(0.02) + ribs * 0.16, bowl * (0.10 + 0.35 * r) + ribs * 0.10, smoothstep(1.02, 0.95, r)) + bulb * vec3(0.32, 0.32, 0.30) - smoothstep(0.06, 0.0, abs(r - 0.98)) * 0.03;
		vec3 behind = ribs * vec3(1.0, 0.7, 0.7) * (0.55 + 0.9 * ring) + bulb * t * 0.6;
		ALBEDO = mix(max(mix(behind, clear, white), 0.0), dirt, dust * 0.4);
		ROUGHNESS = 0.25;
		EMISSION = around(to, 0.5) * (0.05 + 0.75 * grazing) * (1.0 - dust);
		float hot = 0.35 + 2.4 * exp(-r * r * 3.0);
		EMISSION += vec3(1.0, 0.92, 0.76) * white * lights * hot * 3.2;
		EMISSION += vec3(1.0, 0.05, 0.03) * (t.r * 0.9 + 0.1) * red * hot * (lights * 0.35 + brake * 1.7);
		EMISSION += vec3(1.0, 0.42, 0.06) * amber * t.r * lights * 0.35;
	} else if (part == 2.0 || part == 7.0) {
		vec4 t = texture(parts, UV);
		float rim = smoothstep(0.1, 0.3, t.a);
		float d = clamp(dirty * (0.12 + 0.8 * n * fine), 0.0, 0.7);
		vec3 rubber = vec3(0.0085, 0.0085, 0.009);
		if (part == 2.0) {
			float far = length(hub.yz) / axles.z;
			float turn = atan(hub.y, hub.z);
			float across = abs(hub.x);
			float tread = smoothstep(0.955, 0.97, far);
			// blocks and grooves around, rings and raised letters on the side
			float groove = max(smoothstep(0.004, 0.002, abs(across - 0.030)), smoothstep(0.004, 0.002, abs(across - 0.068)));
			groove = max(groove, step(0.80, fract(turn * 11.0 + across * 14.0)) * smoothstep(0.02, 0.04, across));
			float wall = smoothstep(0.004, 0.001, abs(far - 0.80)) + smoothstep(0.004, 0.001, abs(far - 0.90));
			wall += step(0.80, far) * step(far, 0.90) * step(0.55, fract(turn * 9.0)) * step(abs(sin(turn)), 0.55) * step(0.3, texture(noise_t, vec2(turn * 1.3, far * 3.0)).r) * 0.5;
			rubber *= mix(1.0 + wall * 1.1, 1.0 - groove * 0.8, tread);
			d *= mix(0.75, 1.35, tread);
		}
		float shade = 1.0 - 0.5 * smoothstep(0.35, 0.0, t.r) * rim;
		ALBEDO = mix(mix(rubber, t.rgb * 0.46 * shade, rim), dirt * 0.7, d * mix(0.34, 0.55, rim));
		ROUGHNESS = mix(0.93, 0.38 + 0.4 * d, rim);
		SPECULAR = mix(0.22, 0.6, rim);
		EMISSION = around(to, 3.0) * rim * (0.16 + 0.3 * grazing) * (1.0 - d) * smoothstep(0.05, 0.4, t.r);
	} else if (part == 4.0) {
		ALBEDO = mix(texture(parts, UV).rgb * 0.85, dirt, dust * 0.35);
		ROUGHNESS = 0.42;
	} else if (part == 5.0) {
		// panes of a car farther off: no inside there, so the seats are found along the way you look
		vec3 in_ = normalize(at_ - eye);
		float seat = 0.0;
		for (int i = 0; i < 2; i++) {
			float t = ((i == 0 ? seats.z : seats.w) + 0.25 - at_.z) / (abs(in_.z) < 0.05 ? 0.05 : in_.z);
			vec3 q = at_ + in_ * t;
			float off = abs(abs(q.x) - seats.x);
			float head = smoothstep(0.14, 0.12, off) * smoothstep(0.53, 0.55, q.y - seats.y) * smoothstep(0.79, 0.76, q.y - seats.y);
			float back = smoothstep(0.25, 0.22, off) * smoothstep(0.57, 0.53, q.y - seats.y);
			seat = max(seat, step(0.02, t) * max(head, back));
		}
		ALBEDO = mix(vec3(0.006, 0.008, 0.008), dirt, dust * 0.25);
		ROUGHNESS = 0.35;
		vec3 room = mix(vec3(0.075, 0.080, 0.085), vec3(0.018, 0.018, 0.020), seat) * daylight;
		vec3 shown = min(around(normalize(to + vec3(0.0, 0.25, 0.0)), 1.5), vec3(0.75) * daylight);  // never a white plate, even with the sun in it
		EMISSION = mix(room, shown, 0.16 + 0.55 * grazing) * (1.0 - dust * 0.6);
	} else {
		ALBEDO = COLOR.rgb * (0.8 + 0.4 * fine);
		EMISSION = (COLOR.rgb + 0.012) * daylight * 0.20;  // light that comes in through the windows from everywhere
		ROUGHNESS = 0.78;
	}
}
