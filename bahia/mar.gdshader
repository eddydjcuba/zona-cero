shader_type spatial;
render_mode unshaded;
varying vec2 world;
uniform sampler2D detail:repeat_enable,filter_linear_mipmap;
uniform sampler2D coast:filter_linear,repeat_disable;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	// Reducir el paralaje con la orilla en la cámara de paseo.
	if(PROJECTION_MATRIX[1][1]>.01) VERTEX.y+=.46;
}
void fragment(){
	vec2 p=world;
	vec2 grid=vec2(textureSize(coast,0));
	float shore=(texture(coast,(p/8000.*(grid-1.)+.5)/grid).r-.5)*96.;
	shore += .64*sin(p.x*.81+sin(p.y*.43)) + .42*sin(p.y*1.6-p.x*.35);
	float depth=max(-shore,0.);
	vec2 drift=vec2(TIME*.011,TIME*.008);
	vec2 a=texture(detail,p*vec2(.072,.16)+drift).rg-.5;
	vec2 b=texture(detail,p.yx*.32-drift+a*.035).rg-.5;
	float shine=smoothstep(.08,.25,a.r+b.r*.62);
	float patches=texture(detail,p/95.).r;
	vec3 sea=mix(vec3(.018,.084,.122),vec3(.052,.19,.235),patches);
	vec3 shallows=mix(vec3(.34,.43,.36),vec3(.085,.37,.37),smoothstep(0.,6.,depth));
	vec3 water=mix(shallows,sea,smoothstep(3.,36.,depth+patches*3.));
	float surge=.74+.39*sin(TIME*1.35+p.x*.13+p.y*.19);
	float wash=1.-smoothstep(.03,.56,abs(depth-surge+a.g*1.6+b.r*.88));
	float lace=smoothstep(-.10,.12,a.r+b.g+.04);
	float foam=wash*lace*.81+.42*(1.-smoothstep(.04,.46,depth));
	// Reflejos alargados del sol sobre la superficie plana.
	float sparkle = smoothstep(.16,.34,a.g-b.r*.64)*smoothstep(.02,.21,a.r+b.g);
	water += vec3(.51,.43,.32)*sparkle;
	ALBEDO=mix(water+vec3(.27,.35,.37)*shine,vec3(.83,.91,.84),foam);
}
