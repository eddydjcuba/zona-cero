shader_type spatial;

uniform sampler2D grass_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
	vec3 grass = mix(texture(grass_albedo, UV * 0.15).rgb, texture(grass_albedo, UV).rgb, 0.32);
	vec3 rock = mix(texture(rock_albedo, UV * 0.19).rgb, texture(rock_albedo, UV).rgb, 0.32);
	float patches = 0.37 + 0.12 * sin(UV.x * 0.28) * sin(UV.y * 0.21);
	vec3 rock_grass = mix(rock * vec3(0.77, 0.82, 0.78), grass * vec3(0.57, 0.75, 0.60), patches);
	float shore = clamp(COLOR.r, 0.0, 1.0);
	ALBEDO = mix(rock_grass, vec3(0.28, 0.25, 0.21), shore * 0.78) * 0.72;
	NORMAL_MAP = texture(rock_normal, UV).rgb;
	ROUGHNESS = mix(0.91, 0.72, shore);
}
