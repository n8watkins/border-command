shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Rain and flying sand, all in one draw: every quad is one streak that keeps its place in the world, in a box that goes with the camera.
// VERTEX holds where in the box it starts (0 to 1), UV which corner this is, UV2 two dice.
uniform vec3 middle;
uniform vec3 size = vec3(28.0, 18.0, 28.0);
uniform vec3 moved;  // how far the drops have come, in boxes
uniform vec3 way = vec3(0.0, -9.0, 0.0);  // meters a second
uniform float amount = 0.0;
uniform float shutter = 0.02;  // seconds the camera's shutter is open: longer is longer streaks
uniform float wide = 0.0026;
uniform float alpha = 0.3;
uniform vec3 tone = vec3(0.5);  // the light of the sky in them
uniform vec3 lamp_at[4];
uniform vec3 lamp_way[4];
uniform vec3 lamp_tone = vec3(0.0);
uniform vec3 torch_tone = vec3(0.0);
uniform vec4 roof[4];  // from x, z to x, z
uniform float roof_y[4];
varying vec4 look;

void vertex() {
	float quick = 0.8 + 0.2 * floor(UV2.x * 2.999);
	vec3 p = middle + size * (fract(VERTEX + moved * quick - middle / size) - 0.5);
	bool dry = false;
	for (int i = 0; i < 4; i++) {
		dry = dry || (p.y < roof_y[i] && p.x > roof[i].x && p.z > roof[i].y && p.x < roof[i].z && p.z < roof[i].w);
	}
	vec3 eye = CAMERA_POSITION_WORLD;
	float dist = length(p - eye);
	vec3 dir = normalize(way);
	vec3 side = normalize(cross(dir, p - eye) + vec3(1e-5));
	float pixel = 2.0 * dist / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float w = max(wide * (0.7 + 0.6 * UV2.y), pixel * 0.75);
	float thin = min(1.0, wide * 1.6 / w);  // thinner than a pixel is fainter, not wider
	float len = length(way) * shutter * (0.6 + 0.8 * UV2.y);
	p += dir * len * (UV.y - 0.5) + side * w * UV.x;

	vec3 light = tone;
	for (int i = 0; i < 4; i++) {
		vec3 d = p - lamp_at[i];
		float l = length(d);
		light += lamp_tone * smoothstep(0.52, 0.80, dot(d / max(l, 0.01), lamp_way[i])) * 30.0 / (18.0 + l * l);
	}
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
	light += torch_tone * smoothstep(0.88, 0.97, dot(normalize(p - eye), ahead)) / (1.0 + dist * dist * 0.06);
	float edge = 1.0 - smoothstep(0.32, 0.5, max(abs(p.x - middle.x) / size.x, abs(p.z - middle.z) / size.z));
	look = vec4(light, alpha * mix(0.35, 1.0, thin) * smoothstep(0.5, 1.6, dist) * edge * (0.45 + 0.55 * UV2.y));
	if (dry || UV2.x * 0.37 + UV2.y * 0.63 > amount || look.a < 0.004) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	}
}

void fragment() {
	float across = 1.0 - UV.x * UV.x;
	ALBEDO = look.rgb;
	ALPHA = look.a * across * smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.6, UV.y);
}
