shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 shade : source_color;
// Strand groups vary along the UV flow. Fade the finest fibres before aliasing.
float fibre(float x) {
	float cell=floor(x);
	float t=smoothstep(0.,1.,fract(x));
	return mix(fract(sin(cell)*4137.7),fract(sin(cell+1.)*4137.7),t)-.5;
}
void fragment() {
	vec4 tex=texture(strands,UV,.08);
	float variation=dot(tex.rgb,vec3(.27,.61,.12));
	if (!FRONT_FACING) NORMAL=-NORMAL;
	float highlight=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float flow=UV.x+.0022*sin(14.*UV.y+UV.x*9.);
	float root=mix(.78,1.,smoothstep(.18,.93,COLOR.r));
	float tip=smoothstep(.25,.94,COLOR.g);
	float fine=fibre(flow*630.)*(1.-smoothstep(.00045,.0024,fwidth(flow)));
	float lock=fibre(flow*93.)*(1.-smoothstep(.002,.014,fwidth(flow)));
	ALBEDO=shade*root*(.91+.14*COLOR.b+.20*lock+.11*tip)*(.29+variation*1.22)*(.45+.55*COLOR.r)*(1.+.36*fine);
	ALPHA=tex.a;
	// Break up the cut edge of the cards only when individual fibres resolve.
	ALPHA_SCISSOR_THRESHOLD=.14+tip*(.12+.32*fine);
	ROUGHNESS=.60-.13*variation+.045*fine+.04*lock;
	float glint=pow(1.-abs(dot(normalize(BINORMAL),VIEW)),3.);
	SPECULAR=.18+.12*glint+.045*lock;
	NORMAL_MAP=vec3(.5+.081*fine,.5+.021*lock,1.);
	BACKLIGHT=ALBEDO*vec3(.17,.105,.075);
	AO=COLOR.r;
	RIM=.13*highlight;
	RIM_TINT=.78;
}
