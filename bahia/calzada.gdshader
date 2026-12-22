shader_type spatial;
render_mode unshaded;
uniform bool paved;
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
	vec3 aggregate = texture(gravel, UV/4.).rgb;
	float wear = aggregate.r - .45;
	float open_road = smoothstep(10.,18.,UV2.x);
	float far_view = smoothstep(1.,9.,length(fwidth(UV)));
	if (paved) {
		vec3 base = texture(asphalt, world_uv).rgb;
		float edge = smoothstep(4.45,5.7,x+wear*.6)*open_road;
		float dash = step(mod(UV.y,9.),3.6)*(1.-smoothstep(.065,.11,x));
		float margin = 1.-smoothstep(.065,.11,abs(x-4.1));
		float paint = max(margin,dash)*open_road;
		base = mix(base,vec3(.87,.83,.68),paint*clamp(.68+wear,0.,1.));
		ALBEDO = mix(mix(base,aggregate,edge),vec3(.97,.93,.79),far_view);
	} else {
		float rut = 1.-smoothstep(.16,.55,abs(x-.94+wear*.15));
		vec3 earth = aggregate*vec3(.92,.95,.91)*(1.-rut*.15*open_road);
		ALBEDO = mix(earth,vec3(.85,.59,.32),far_view);
	}
}
