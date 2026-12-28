shader_type spatial;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tone : source_color;

void fragment() {
	// Both irises share one atlas, with separate UV islands.
	vec2 center=UV.x<.5 ? vec2(.294,.6995) : vec2(.705,.2982);
	vec2 offset=(UV-center)/vec2(.107,.104);
	float radius=length(offset);
	float aa=clamp(fwidth(radius),.015,.25);
	float pupil=smoothstep(.34-aa,.34+aa,radius);
	float limbus=smoothstep(.78-aa,1.+aa,radius);
	vec3 iris=tone*(.55+texture(pigment,UV).rgb)*(.98-.62*limbus);
	ALBEDO=mix(vec3(.005,.004,.003),iris,pupil);
	ROUGHNESS=.21;
	SPECULAR=.42;
}
