shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D aerial_grass_rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D forest_floor_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D mossy_rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 pos;
uniform sampler2D routes : filter_linear_mipmap, repeat_disable;
uniform sampler2D coast : filter_linear, repeat_disable;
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
	vec3 meadow = mix(vec3(.165,.29,.145),vec3(.37,.35,.215),dry);
	vec3 blades = texture(aerial_grass_rock,rotated/2.8).rgb;
	meadow *= .21 + grass.g*1.24 + variation.r*.43 + blades*.74;
	vec3 duff = leaves*vec3(.50,.65,.56)*(.64+variation.g);
	vec3 soil = mix(meadow,duff,woods*.82);
	soil = mix(soil,leaves*.76,smoothstep(.47,.69,variation.r+.23*(rock.g-.42))*.64);
	soil = mix(soil,rock*vec3(.94,.93,.97),smoothstep(.32,.75,-patch)*(1.-smoothstep(800.,2400.,p.y)));
	vec2 grid = vec2(textureSize(coast,0));
	float shore = (texture(coast,(p/8000.*(grid-1.)+.5)/grid).r-.5)*96.;
	shore += .64*sin(p.x*.81+sin(p.y*.43)) + .42*sin(p.y*1.6-p.x*.35);
	float beach = shore + 8.*(variation.r-.44) + 2.*(rock.g-.42);
	float dry_sand = smoothstep(.35,3.8,shore + .8*rock.g + .55*sin(p.x*.42+p.y*.39));
	vec3 sand = mix(vec3(.33,.29,.22),vec3(.68,.59,.43),dry_sand)*(.58+.65*rock+.21*leaves);
	float shingle = smoothstep(.43,.7,variation.g+.24*rock.r);
	sand=mix(sand,rock*.89,shingle*.75);
	ALBEDO = mix(sand,soil,smoothstep(6.,34.,beach));
	// Normales en XZ, sin desplazar la superficie ni modificar las colisiones.
	vec2 turf = texture(aerial_grass_rock_normal,q/10.).rg*2.-1.;
	vec2 litter = texture(forest_floor_normal,rotated/3.7).rg*2.-1.;
	litter = vec2(.8*litter.x+.6*litter.y,.8*litter.y-.6*litter.x);
	vec2 stones = texture(mossy_rock_normal,q/6.3).rg*2.-1.;
	float rock_weight = max(1.-smoothstep(6.,34.,beach),smoothstep(.32,.75,-patch)*(1.-smoothstep(800.,2400.,p.y)));
	vec2 bump = mix(mix(turf,litter,woods),stones,rock_weight)*.54;
	NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(bump.x,1.,-bump.y));
	SPECULAR = mix(.38,.14,dry_sand);
	ROUGHNESS = mix(.32,.92,dry_sand);
	vec2 road = texture(routes, pos.xz / 8000.).rg;
	float distant = smoothstep(2., 10., length(fwidth(pos.xz)));
	ALBEDO = mix(ALBEDO, mix(leaves,rock,.36), min(1.,road.g*(1.+1.8*distant)));
	vec3 pavement = mix(asphalt,vec3(.98,.94,.81),distant);
	ALBEDO = mix(ALBEDO, pavement, min(1.,road.r*(1.+distant)));
	// Sobre el agua solo queda la calzada, al mismo nivel que en tierra.
	if (shore <= 0.) {
		if (textureLod(routes,p/8000.,0.).r < .5) discard;
		ALBEDO = pavement;
	}
}
