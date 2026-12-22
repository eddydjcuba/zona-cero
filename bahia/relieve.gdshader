shader_type spatial;
render_mode unshaded;
varying vec3 pos;
uniform sampler2D routes : filter_linear_mipmap, repeat_disable;
uniform sampler2D aerial_grass_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D forest_floor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mossy_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D worn_asphalt : source_color, filter_linear_mipmap, repeat_enable;
void vertex(){
	pos = VERTEX;
}
void fragment(){
	vec2 p = pos.xz;
	vec3 grass = texture(aerial_grass_rock,p/14.).rgb;
	vec3 leaves = texture(forest_floor,p/4.).rgb;
	vec3 rock = texture(mossy_rock,p/7.).rgb;
	vec3 asphalt = texture(worn_asphalt,p/6.).rgb;
	float patch = UV.y + 0.22 * (texture(aerial_grass_rock,p/160.).r - .5);
	float woods = smoothstep(.02,.42,patch + .32*(1.-smoothstep(900.,3000.,p.y)));
	vec3 meadow = mix(vec3(.33,.47,.25),vec3(.64,.59,.34),smoothstep(.18,.63,-patch));
	vec3 soil = mix(meadow * (.55 + grass),vec3(.13,.26,.18)*(.58+leaves),woods);
	soil = mix(soil,rock*vec3(.94,.93,.97),smoothstep(.32,.75,-patch)*(1.-smoothstep(800.,2400.,p.y)));
	vec3 sand = vec3(.78,.69,.48)*(.6+rock);
	ALBEDO = mix(sand,soil,smoothstep(8.,55.,UV.x));
	vec2 road = texture(routes, pos.xz / 8000.).rg;
	float distant = smoothstep(2., 10., length(fwidth(pos.xz)));
	ALBEDO = mix(ALBEDO, vec3(.86,.59,.31)*(.56+grass), min(1.,road.g*(1.+1.8*distant)));
	vec3 pavement = mix(asphalt,vec3(.98,.94,.81),distant);
	ALBEDO = mix(ALBEDO, pavement, min(1.,road.r*(1.+distant)));
	// Sobre el agua solo queda la calzada, al mismo nivel que en tierra.
	if (UV.x <= 0.) {
		if (textureLod(routes,p/8000.,0.).r < .5) discard;
		ALBEDO = pavement;
	}
}
