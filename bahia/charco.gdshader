shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec2 p=UV*2.-1.;
	float ripple=sin(11.*p.x+TIME)*cos(16.*p.y-TIME);
	float r=length(p)+.025*ripple;
	if(r>1.) discard;
	float edge=smoothstep(.85,.99,r);
	ALBEDO=mix(vec3(.075,.14,.018),vec3(.55,.75,.105),edge+.07*ripple);
	EMISSION=vec3(.08,.16,.009)*(.6+edge);
	ROUGHNESS=.21;
}
