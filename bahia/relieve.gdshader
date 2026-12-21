shader_type spatial;
render_mode unshaded;
varying vec3 pos;
void vertex(){
	pos = VERTEX;
}
void fragment(){
	vec3 n = normalize(cross(dFdx(pos),dFdy(pos)));
	if(n.y < 0.0) n = -n;
	float light = clamp(dot(n,normalize(vec3(-0.9,0.58,-0.65))),0.0,1.0);
	vec3 soil = mix(vec3(.25,.36,.22),vec3(.45,.52,.31),smoothstep(12.,95.,pos.y));
	soil = mix(soil,vec3(.54,.51,.46),smoothstep(110.,320.,pos.y) + (1.-smoothstep(110.,320.,pos.y))*smoothstep(.15,.55,1.-n.y));
	soil = mix(vec3(.78,.70,.51),soil,smoothstep(1.,10.,pos.y));
	ALBEDO = soil * (.52 + light * .98);
}
