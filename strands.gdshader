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
	float fine=fibre(flow*630.)*(1.-smoothstep(.00045,.0024,fwidth(flow)));
	float lock=fibre(flow*93.)*(1.-smoothstep(.002,.014,fwidth(flow)));
	ALBEDO=shade*(.87+.13*COLOR.b+.15*lock)*(.29+variation*1.22)*(.38+.62*COLOR.r)*(1.+.24*fine);
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=.14+COLOR.g*(.10+.15*fine);
	ROUGHNESS=.60-.13*variation+.045*fine+.04*lock;
	SPECULAR=.24+.012*lock;
	NORMAL_MAP=vec3(.5+.048*fine,.5+.014*lock,1.);
	BACKLIGHT=ALBEDO*vec3(.17,.105,.075);
	AO=COLOR.r;
	RIM=.13*highlight;
	RIM_TINT=.78;
}
