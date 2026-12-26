shader_type spatial;
uniform sampler2D soil:source_color,repeat_enable;
uniform sampler2D wheat:source_color,repeat_enable;
uniform vec4 tint:source_color;
void fragment(){
	vec2 p=UV*vec2(82.,52.);
	float edge=min(min(p.x,82.-p.x),min(p.y,52.-p.y));
	float grain=texture(wheat,p/9.).g;
	float row=smoothstep(.08,.38,abs(fract(p.x/1.12+grain*.08)-.5));
	float lane=smoothstep(.5,1.3,abs(mod(p.x,16.)-8.));
	float growth=lane*row*smoothstep(.2,1.7,edge);
	ALBEDO=mix(texture(soil,p/4.).rgb*.8,tint.rgb*(.62+grain),growth);
	ROUGHNESS=.94;
}
