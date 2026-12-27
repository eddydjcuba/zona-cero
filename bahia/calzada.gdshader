shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool paved;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 world_uv;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void vertex(){
	world_uv = VERTEX.xz/5.;
	// Separación visual para el búfer de profundidad. La colisión queda en Y=0.
	VERTEX.y += paved ? 0.05 : 0.025;
}
void fragment(){
	float x = abs(UV.x);
	// El árido sigue la curva y las manchas grandes cruzan los empalmes en coordenadas de isla.
	vec3 aggregate = texture(gravel, UV/4.).rgb;
	vec3 tar = texture(asphalt, world_uv).rgb;
	float stain = texture(asphalt, world_uv.yx*.237).r;
	float wear = clamp((tar.r-.35)*2.9+(stain-.35)*1.5,-.9,.9);
	aggregate = mix(aggregate,vec3(dot(aggregate,vec3(.3,.6,.1))),.31)*(.99+.32*wear);
	float open_road = smoothstep(10.,18.,UV2.x);
	float far_view = smoothstep(1.,9.,length(fwidth(UV)));
	float drift = .09*sin(UV.y*.27)+.08*sin(UV.y*.47);
	float track = abs(UV.x+drift);
	vec3 map_color;
	vec2 grain = texture(relief,world_uv).rg*2.-1.;
	vec2 bump = grain*(paved ? .28 : .48)*(1.-far_view);
	NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(bump.x,1.,-bump.y));
	float damp = smoothstep(.54,.82,1.-stain+wear*.16);
	SPECULAR = .19+.12*damp;
	if (paved) {
		float tires = (1.-smoothstep(.06,.47,abs(abs(track-2.1)-.83)))*open_road;
		vec3 base = tar*(.93-.16*tires+.34*(stain-.35));
		float edge = smoothstep(4.38,5.6,x+wear*.58)*open_road;
		float aa = clamp(fwidth(UV.x)*.55,.02,.32);
		float stripe = min(x,abs(x-4.1));
		float paint = 1.-smoothstep(.083-aa,.083+aa,stripe);
		paint *= min(1.,.083/aa)*open_road;
		if (x<2.1 && mod(UV.y,9.)>3.6) paint = 0.;
		base *= 1.-.13*damp;
		base = mix(base,vec3(.87,.83,.68),paint*clamp(.61+.64*wear,0.,.91));
		ALBEDO = mix(base,aggregate,edge);
		ROUGHNESS = .86-.14*tires+.09*edge-.23*damp;
		map_color = vec3(.97,.93,.79);
	} else {
		float rut = (1.-smoothstep(.085,.48,abs(track-.94+wear*.1)))*open_road;
		float fringe = smoothstep(1.65,2.93,x+wear*.65);
		float median = (1.-smoothstep(.03,.58,track))*smoothstep(.22,.53,stain);
		vec3 earth = aggregate*vec3(.96,1.04,1.)*(1.-rut*.23);
		ALBEDO = mix(earth,vec3(.29,.345,.17)*(.94+.37*wear),(.83*fringe+.52*median)*open_road);
		ROUGHNESS = .95-.24*rut-.11*damp;
		map_color = vec3(.85,.59,.32);
	}
	// La vista táctica mantiene el contraste incluso con el sol bajo.
	ALBEDO *= 1.-far_view;
	EMISSION = map_color*far_view;
}
