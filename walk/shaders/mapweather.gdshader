shader_type canvas_item;
// Weather over the three places on the country map: drifting clouds with their shadow, shafts of rain, blowing dust and fog.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec2 pin[3];  // on the map, 1400 x 737
uniform vec4 levels[3];  // dust, fog, light rain, storm
uniform vec2 more[3];  // wind, heat
uniform float flash = 0.0;
uniform float t = 0.0;

float cloud(vec2 p, float speed) {
	float a = texture(noise_t, p / 330.0 + vec2(t * speed, 0.0)).r;
	float b = texture(noise_t, p / 118.0 + vec2(t * speed * 1.8, t * speed * 0.3)).r;
	return clamp((a * 0.6 + b * 0.4 - 0.5) * 2.3 + 0.5, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * vec2(1400.0, 737.0);
	vec4 o = vec4(0.0);  // premultiplied
	for (int i = 0; i < 3; i++) {
		vec4 l = levels[i];
		vec2 d = p - pin[i];
		float any = max(max(max(l.x, l.y), max(l.z, l.w)), max(more[i].x, more[i].y));
		if (any < 0.01 || abs(d.x) > 175.0 || abs(d.y) > 130.0) {
			continue;
		}
		float hole = mix(0.45, 1.0, smoothstep(12.0, 34.0, length(d)));  // the pin stays easy to find
		float sun = more[i].y * exp(-dot(d, d) / 5200.0);  // heat: a warm glow that breathes
		o = mix(o, vec4(1.0, 0.50, 0.16, 1.0), 0.34 * sun * (0.85 + 0.15 * sin(t * 1.3)));

		float gray = max(l.w, l.z * 0.8);
		vec2 c = d + vec2(0.0, 46.0);
		float disk = 1.0 - smoothstep(0.35, 1.0, length(c / vec2(135.0, 52.0)));
		float n = cloud(p + vec2(0.0, 300.0 * float(i)), 0.012);
		float puff = smoothstep(0.66, 0.98, n * 0.62 + disk * 0.72) * gray;
		// shadow on the land, then rain, then the cloud
		vec2 e = d + vec2(-14.0, -6.0);
		o = mix(o, vec4(0.0, 0.01, 0.03, 1.0), 0.42 * gray * (1.0 - smoothstep(0.3, 1.0, length(e / vec2(120.0, 50.0)))));
		float slant = d.x + d.y * 0.22;
		float shaft = smoothstep(0.38, 0.70, texture(noise_t, vec2(slant / 70.0, d.y / 900.0 - t * 0.05)).r);
		float streak = texture(noise_t, vec2(slant / 13.0, d.y / 210.0 - t * 0.55)).g;
		float under = smoothstep(-52.0, -22.0, d.y) * (1.0 - smoothstep(10.0, 62.0, d.y + 16.0 * (n - 0.5))) * (1.0 - smoothstep(55.0, 108.0, abs(slant)));
		o = mix(o, vec4(0.62, 0.74, 0.88, 1.0), gray * under * shaft * smoothstep(0.35, 0.75, streak) * 0.62 * hole);
		vec3 top = mix(vec3(0.80, 0.84, 0.89), vec3(0.30, 0.34, 0.41), clamp((c.y + 30.0) / 62.0 + (n - 0.5) * 1.4, 0.0, 1.0));
		top = mix(top, top * 0.72, l.w);
		top += vec3(0.75, 0.80, 1.0) * flash * l.w * exp(-dot(c, c) / 2600.0);
		o = mix(o, vec4(top, 1.0), puff * 0.95);

		// dust: tan streaks tearing along the ground
		float body = 1.0 - smoothstep(0.35, 1.0, length((d + vec2(0.0, 4.0)) / vec2(150.0, 62.0)));
		float s1 = texture(noise_t, vec2(p.x / 260.0 - t * 0.075, p.y / 74.0 + 0.04 * sin(p.x / 34.0 + t))).r;
		s1 = clamp((s1 - 0.5) * 2.2 + 0.5, 0.0, 1.0);
		float s2 = texture(noise_t, vec2(p.x / 95.0 - t * 0.16, p.y / 32.0)).r;
		s2 = clamp((s2 - 0.5) * 2.2 + 0.5, 0.0, 1.0);
		float dust = smoothstep(0.55, 1.15, body + (s1 * 0.65 + s2 * 0.35) - 0.12) * l.x;
		o = mix(o, vec4(mix(vec3(0.60, 0.38, 0.19), vec3(0.93, 0.71, 0.44), s1 * 0.6 + s2 * 0.4), 1.0), dust * 0.88 * hole);

		// fog: low, pale and slow
		float bank = 1.0 - smoothstep(0.25, 1.0, length((d + vec2(18.0, 0.0)) / vec2(120.0, 46.0)));
		float f = smoothstep(0.55, 1.10, bank + cloud(p * vec2(0.8, 1.7), 0.006) - 0.10) * l.y;
		o = mix(o, vec4(0.86, 0.90, 0.93, 1.0), f * 0.78 * hole);

		// wind: long thin gusts
		float w = smoothstep(0.66, 0.80, texture(noise_t, vec2(p.x / 420.0 - t * 0.14, p.y / 26.0)).r) * exp(-dot(d / vec2(110.0, 42.0), d / vec2(110.0, 42.0)));
		o = mix(o, vec4(0.90, 0.95, 1.0, 1.0), w * more[i].x * 0.55 * hole);
	}
	COLOR = vec4(o.rgb / max(o.a, 0.001), o.a) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
