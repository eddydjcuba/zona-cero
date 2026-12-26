shader_type spatial;
render_mode unshaded;
varying vec2 world;
uniform sampler2D detail:repeat_enable,filter_linear_mipmap;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 drift=vec2(TIME*.011,TIME*.008);
	vec2 a=texture(detail,world*vec2(.072,.16)+drift).rg-.5;
	vec2 b=texture(detail,world.yx*.32-drift+a*.035).rg-.5;
	float shine=smoothstep(.075,.23,a.r+b.r*.54);
	float patches=texture(detail,world/95.).r;
	ALBEDO=mix(vec3(.035,.16,.22),vec3(.085,.32,.34),patches)+vec3(.25,.34,.36)*shine;
}
