shader_type spatial;
// Weathered steel, mapped in world space so no two bollards match.
uniform sampler2D rust_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
varying vec3 op;
varying float bar;
varying vec3 wp;

void vertex() {
	op = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bar = floor((VERTEX.x + 1.25) / 0.25) + floor(MODEL_MATRIX[3].z * 3.1) * 10.0;
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(0.0001, 0.0, 0.0));
	BINORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float id = fract(sin(bar * 12.9898) * 43758.5453);
	vec2 uv = vec2(op.x + op.z, -op.y) * vec2(1.1, 0.55) + vec2(id * 7.3, id * 3.1);
	vec3 c = texture(rust_d, uv).rgb;
	vec3 n = texture(rust_n, uv).xyz;
	vec3 arm = texture(rust_arm, uv).rgb;
	float streak = texture(noise_t, vec2((op.x + op.z) * 1.9 + id, op.y * 0.05 + id)).g;
	float patches = texture(noise_t, vec2(op.x + op.z + id * 5.0, op.y * 0.7) * 0.5).r;
	c *= mix(vec3(0.55, 0.45, 0.42), vec3(1.25, 0.98, 0.80), streak);
	c = mix(c, vec3(0.34, 0.13, 0.05) * (0.6 + patches), 0.45 * smoothstep(0.4, 0.75, patches));
	c *= 0.80 + 0.35 * id;
	// dust splashed up from the ground
	c = mix(c, vec3(0.44, 0.31, 0.20), 0.65 * exp(-max(op.y, 0.0) * 3.2));
	c = mix(vec3(dot(c, vec3(0.33))), c, 0.78);  // old rust is browner than fresh rust
	ALBEDO = c * 0.62;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = clamp(arm.g * 0.9 + 0.1, 0.45, 1.0);
	METALLIC = 0.15;
	AO = arm.r * mix(0.55, 1.0, clamp(op.y * 1.5, 0.0, 1.0));
	SPECULAR = 0.35;
}
