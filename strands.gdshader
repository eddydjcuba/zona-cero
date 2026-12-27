shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 shade : source_color;
void fragment() {
	vec4 tex=texture(strands,UV,.38);
	float variation=dot(tex.rgb,vec3(.27,.61,.12));
	float highlight=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float fine=sin(1000.*UV.x+3.*sin(17.*UV.y))*(1.-smoothstep(.001,.005,fwidth(UV.x)));
	ALBEDO=shade*(.29+variation*1.22)*(.45+.55*COLOR.r)*(1.+.1*fine);
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=.18;
	ROUGHNESS=.59-.145*variation+.045*fine;
	SPECULAR=.21;
	AO=COLOR.r;
	RIM=.13*highlight;
	RIM_TINT=.78;
}
