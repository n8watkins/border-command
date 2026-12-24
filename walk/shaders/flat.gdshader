shader_type spatial;
render_mode cull_disabled;
// Many plain materials in one draw: the mesh itself carries what each had. COLOR: the color, UV: specular, UV2: roughness and metal.
varying vec3 tone;

void vertex() {
	vec3 c = COLOR.rgb;
	tone = OUTPUT_IS_SRGB ? c : mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void fragment() {
	ALBEDO = tone;
	SPECULAR = UV.x;
	ROUGHNESS = UV2.x;
	METALLIC = UV2.y;
}
