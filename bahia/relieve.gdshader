shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 pos;
uniform sampler2D routes : filter_linear_mipmap, repeat_disable;
uniform sampler2D aerial_grass_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D forest_floor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mossy_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D worn_asphalt : source_color, filter_linear_mipmap, repeat_enable;
void vertex(){
	// La rejilla horizontal solo contiene posiciones y datos de costa/bioma.
	NORMAL = vec3(0.,1.,0.);
	pos = VERTEX;
}
void fragment(){
	vec2 p = pos.xz;
	// Manchas a escala de parcela y hojarasca a escala de pisada.
	vec2 rotated = vec2(.8*p.x-.6*p.y,.6*p.x+.8*p.y);
	vec3 variation = texture(aerial_grass_rock,rotated/73.).rgb;
	vec2 q = p + .63*variation.rg;
	vec3 grass = texture(aerial_grass_rock,q/10.).rgb;
	vec3 leaves = texture(forest_floor,rotated/3.7).rgb;
	vec3 rock = texture(mossy_rock,q/6.3).rgb;
	vec3 asphalt = texture(worn_asphalt,p/6.).rgb;
	float patch = UV.y + .45*(variation.r-.44) + .18*(grass.g-.38);
	float woods = smoothstep(.02,.42,patch + .32*(1.-smoothstep(900.,3000.,p.y)));
	float dry = smoothstep(-.26,.52,-patch + .7*(variation.g-.38));
	vec3 meadow = mix(vec3(.24,.34,.19),vec3(.43,.42,.25),dry);
	meadow *= .31 + grass.g*1.35 + variation.r*.38;
	vec3 duff = leaves*vec3(.50,.65,.56)*(.64+variation.g);
	vec3 soil = mix(meadow,duff,woods*.82);
	soil = mix(soil,leaves*.76,smoothstep(.47,.69,variation.r+.23*(rock.g-.42))*.64);
	soil = mix(soil,rock*vec3(.94,.93,.97),smoothstep(.32,.75,-patch)*(1.-smoothstep(800.,2400.,p.y)));
	float beach = UV.x + 9.*(variation.r-.44) + 2.*(rock.g-.42);
	vec3 sand = vec3(.72,.64,.48)*(.56+rock)*mix(.57,1.,smoothstep(.2,5.,beach));
	ALBEDO = mix(sand,soil,smoothstep(7.,44.,beach));
	ROUGHNESS = .96;
	vec2 road = texture(routes, pos.xz / 8000.).rg;
	float distant = smoothstep(2., 10., length(fwidth(pos.xz)));
	ALBEDO = mix(ALBEDO, mix(leaves,rock,.36), min(1.,road.g*(1.+1.8*distant)));
	vec3 pavement = mix(asphalt,vec3(.98,.94,.81),distant);
	ALBEDO = mix(ALBEDO, pavement, min(1.,road.r*(1.+distant)));
	// Sobre el agua solo queda la calzada, al mismo nivel que en tierra.
	if (UV.x <= 0.) {
		if (textureLod(routes,p/8000.,0.).r < .5) discard;
		ALBEDO = pavement;
	}
}
