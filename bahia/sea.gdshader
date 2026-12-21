shader_type spatial;
render_mode cull_disabled;

void fragment() {
	float ripple = sin(UV.x * 52.0 + UV.y * 18.0 + TIME * 0.45) * sin(UV.y * 39.0 - UV.x * 8.0 - TIME * 0.35);
	ALBEDO = mix(vec3(0.045, 0.16, 0.19), vec3(0.075, 0.21, 0.23), ripple * 0.5 + 0.5);
	METALLIC = 0.08;
	ROUGHNESS = 0.24;
}
