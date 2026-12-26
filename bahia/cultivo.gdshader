shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D soil:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D wheat:source_color,repeat_enable,filter_linear_mipmap;
uniform vec4 tint:source_color;
void fragment(){
	vec2 p=UV*vec2(82.,52.);
	float edge=min(min(p.x,82.-p.x),min(p.y,52.-p.y));
	// El patrón de humedad se mantiene continuo entre parcelas contiguas.
	vec2 world = MODEL_MATRIX[3].xz + p;
	float moisture = texture(wheat,world/38.).g;
	float grain = texture(wheat,world/5.6).g;
	float furrow = p.x+.16*sin(p.y*.28)+.23*(moisture-.38);
	float ridge = .5+.5*cos(furrow*7.6);
	float fade = smoothstep(.13,.55,fwidth(p.x));
	float row = mix(smoothstep(.06,.72,ridge+grain-.38),.57,fade);
	float wheel = abs(abs(mod(furrow,17.)-8.5)-.77);
	float lane = mix(smoothstep(.11,.38,wheel),.94,fade);
	float growth = lane*(.18+.82*row)*smoothstep(.14,1.45,edge+grain-.38);
	vec3 earth = texture(soil,world/3.4).rgb*vec3(.63,.62,.68);
	vec3 stalks = mix(tint.rgb,earth,.19)*(.35+.94*grain+.59*moisture);
	ALBEDO = mix(earth*(.63+.32*lane),stalks,growth);
	NORMAL = normalize(NORMAL + TANGENT*.26*sin(furrow*7.6)*growth*(1.-fade));
	ROUGHNESS=.94;
}
