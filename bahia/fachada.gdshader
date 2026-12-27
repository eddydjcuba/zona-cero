shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D packed_map : filter_linear_mipmap;
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
varying vec3 world;
varying vec3 axis;
varying float age;

void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	age = fract(dot(MODEL_MATRIX[3].xz,vec2(.0331,.0763)));
}
void fragment(){
	vec3 paint = texture(pigment,UV).rgb*tint;
	vec3 pbr = texture(packed_map,UV).rgb;
	vec3 n = abs(axis);
	float wall = 1.-smoothstep(.22,.69,n.y);
	vec2 uv = vec2(n.x>n.z ? world.z : world.x,-world.y);
	// Cubiertas visibles desde arriba, con desgaste continuo entre faldones.
	float roof = smoothstep(.28,.86,axis.y);
	vec3 mottling = texture(patina,world.xz/5.4).rgb;
	float patina_mask = smoothstep(.12,.54,mottling.g+age*.16);
	paint *= mix(vec3(1.),mix(vec3(.60,.66,.62),vec3(1.08,1.02,.93),patina_mask),roof*.76);
	vec3 plaster = texture(grain,uv/3.8).rgb;
	vec3 damp = texture(patina,uv*vec2(.37,.095)).rgb;
	float streak = texture(patina,uv*vec2(1.5,.16)).r;
	float base = 1.-smoothstep(.03,.68+damp.g*1.1,world.y);
	float dirt = wall*clamp(base*.52 + (.55-damp.r)*.34 + (.48-streak)*.21,0.,.78);
	float fade = smoothstep(.26,.86,paint.g)*wall;
	paint *= mix(vec3(1.),mix(vec3(.82,.88,.9),vec3(1.,.9,.76),age),fade);
	paint *= mix(vec3(1.),clamp(.62+plaster*.85,vec3(.43),vec3(1.33)),wall*.82);
	ALBEDO = mix(paint,paint*vec3(.46,.49,.39)+damp*.08,dirt);
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = 1.06;
	ROUGHNESS = clamp(.14+pbr.g*.71+dirt*.2+roof*.13*patina_mask,.29,.96);
	METALLIC = pbr.b*.28;
	SPECULAR = .29;
}
