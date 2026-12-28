shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D complexion : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);

float grain(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * .1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x+h.y)*h.z);
}

// Interpolate colour variation across pores without hard texel edges.
float tissue(vec2 p) {
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),
		mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.)),f.x),f.y)-.5;
}

void fragment() {
	// Baked visibility, cheek warmth and beard coverage follow facial morphs.
	vec3 skin = texture(complexion, UV).rgb * tint;
	float close_up = 1.0-smoothstep(.00045,.0025,length(fwidth(UV)));
	float pores = tissue(UV*2150.)*close_up;
	float mottling=tissue(UV*93.)*(1.-smoothstep(.002,.012,length(fwidth(UV))));
	skin*=1.+mottling*vec3(.075,.032,.016);
	float velvet=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.)*(1.-COLOR.b);
	// Alpha stores facial oil coverage in bind space, independent of the UV seams.
	float oil=clamp((1.-COLOR.a)*1.2143,0.,1.);
	float follicles=smoothstep(.22,.46,tissue(UV*1230.))*close_up;
	float beard = COLOR.b*(.34+.24*pores+.42*follicles);
	skin *= vec3(1.0,.945,.925)+COLOR.g*vec3(.07,-.038,-.028);
	skin = mix(skin,skin*vec3(.20,.23,.28),beard);
	ALBEDO=skin*(.50+.50*COLOR.r)*(1.+.072*pores);
	AO=COLOR.r;
	ROUGHNESS=clamp(.545-.145*oil+.15*beard+.09*pores+.08*mottling+.045*COLOR.g+.12*(1.-COLOR.r),.38,.82);
	SPECULAR=.29+.075*oil-.06*beard;
	RIM=.085*velvet;
	RIM_TINT=.86;
	vec3 n=texture(relief,UV).rgb;
	n.xy+=vec2(pores,tissue(UV*2150.+31.)*close_up)*.065;
	NORMAL_MAP=n;
	NORMAL_MAP_DEPTH=.84-.11*oil;
	BACKLIGHT=skin*vec3(.105,.034,.02);
}
