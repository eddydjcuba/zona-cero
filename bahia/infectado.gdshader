shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D pigment: source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D relief: hint_normal,filter_linear_mipmap_anisotropic;
uniform float variant;
varying float height;
void vertex(){
	height=VERTEX.y*length(MODEL_MATRIX[1].xyz);
}
float hash(vec2 v){
	vec3 p=fract(v.xyx*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float stain(vec2 p){
	vec2 cell=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),f.x),mix(hash(cell+vec2(0,1)),hash(cell+vec2(1.)),f.x),f.y);
}
void fragment(){
	vec3 c=texture(pigment,UV).rgb;
	float luma=dot(c,vec3(.27,.61,.12));
	float patch=stain(UV*24.+variant)*.66+stain(UV*101.)*.24+stain(UV*290.)*.1;
	float warm=smoothstep(.018,.145,c.r-c.b)*smoothstep(1.43,1.61,height);
	vec3 base=mix(c,vec3(luma),.38+.44*warm);
	base*=mix(vec3(.75,.77,.68),vec3(1.14,1.29,1.15),warm);
	float dirt=smoothstep(.48,.83,patch)*(1.-smoothstep(.0,.65,height));
	float wound=smoothstep(.62,.755,patch)*smoothstep(.77,1.35,height);
	ALBEDO=mix(base*(1.-.69*dirt),vec3(.115,.014,.011)*(.39+luma),wound);
	NORMAL_MAP=texture(relief,UV).rgb;
	ROUGHNESS=.86-.26*wound;
	SPECULAR=.24;
}
