shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 shade : source_color;
void fragment() {
	vec4 tex=texture(strands,UV,.38);
	float variation=dot(tex.rgb,vec3(.27,.61,.12));
	if (!FRONT_FACING) NORMAL=-NORMAL;
	float highlight=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float fine=sin(1000.*UV.x+3.*sin(17.*UV.y))*(1.-smoothstep(.001,.005,fwidth(UV.x)));
	float lock=sin(183.*UV.x+1.7*sin(9.*UV.y))*(1.-smoothstep(.004,.021,fwidth(UV.x)));
	ALBEDO=shade*(1.+.023*lock)*(.29+variation*1.22)*(.45+.55*COLOR.r)*(1.+.045*fine);
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=.18;
	ROUGHNESS=.59-.145*variation+.016*fine;
	SPECULAR=.24+.012*lock;
	NORMAL_MAP=vec3(.5+.018*fine,.5+.005*lock,1.);
	BACKLIGHT=ALBEDO*vec3(.17,.105,.075);
	AO=COLOR.r;
	RIM=.13*highlight;
	RIM_TINT=.78;
}
