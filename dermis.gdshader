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

void fragment() {
	// Baked visibility, cheek warmth and beard coverage follow facial morphs.
	vec3 skin = texture(complexion, UV).rgb * tint;
	float close_up = 1.0-smoothstep(.00045,.0025,length(fwidth(UV)));
	float pores = (grain(floor(UV*2950.0))-.5)*close_up;
	float beard = COLOR.b*(.4+.52*pores);
	skin *= vec3(1.0,.945,.925)+COLOR.g*vec3(.07,-.038,-.028);
	skin = mix(skin,skin*vec3(.20,.23,.28),beard);
	ALBEDO=skin*(.35+.65*COLOR.r)*(1.+.072*pores);
	AO=COLOR.r;
	ROUGHNESS=clamp(.55+.15*beard+.062*pores+.12*(1.-COLOR.r),.38,.82);
	SPECULAR=.285;
	vec3 n=texture(relief,UV).rgb;
	n.xy+=vec2(pores,-pores)*.041;
	NORMAL_MAP=n;
	NORMAL_MAP_DEPTH=.79;
	BACKLIGHT=skin*vec3(.105,.034,.02);
}
