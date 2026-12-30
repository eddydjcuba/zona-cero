shader_type spatial;
// Orthographic lens. Positions in metres; screen coordinates keep UI unaffected.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D screen_tex:hint_screen_texture,repeat_disable,filter_linear;
uniform sampler2D depth_tex:hint_depth_texture,repeat_disable,filter_nearest;
uniform int level=2;
uniform float ortho_height=15.0;
uniform float clip_range=64.0;
uniform vec2 center_xz;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
float ahead(vec2 uv,float z){
	return (texture(depth_tex,uv).r-z)*clip_range;
}
// Comparing opposite depth samples rejects smooth changes on the road slope.
float pair_occlusion(vec2 p,vec2 stride,float z,float r){
	float a=ahead(p+stride,z);
	float b=ahead(p-stride,z);
	float diff=max(a,b);
	float rejection=1.0-smoothstep(.45,1.65,diff);
	return smoothstep(.02,.16+r,.5*(a+b))*rejection;
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 pixel=1./VIEWPORT_SIZE;
	vec2 plane=(uv-.5)*ortho_height*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
	vec2 ground=center_xz+vec2(.707*plane.x+1.175*plane.y,1.175*plane.y-.707*plane.x);
	vec3 col=texture(screen_tex,uv).rgb;
	float falloff=dot(uv-.5,uv-.5);
	if(level>1){
		// Faint moving canopy and shafts of cool skylight between trees.
		vec2 g=ground*.203+vec2(.044,-.02)*TIME;
		float shade=sin(g.x+g.y*.51)+.51*cos(g.y*2.321+sin(g.x*2.1))+.33*sin(g.y*4.01-g.x*2.75);
		float soft=smoothstep(-1.02,1.32,shade);
		col*=mix(vec3(.89,.92,.965),vec3(1.055,1.03,1.),soft);
		float skylight=.053*(1.-smoothstep(.0,.79,uv.y))*(.28+.72*soft);
		col+=vec3(.92,.94,.95)*skylight;
	}
	if(level>2){
		float z=texture(depth_tex,uv).r;
		float radius=.115/ortho_height;
		vec2 uv_m=vec2(pixel.x/pixel.y,1.)*radius;
		float occ=pair_occlusion(uv,uv_m*vec2(.58,0.),z,.03)
			+pair_occlusion(uv,uv_m*vec2(0.,.62),z,.03)
			+pair_occlusion(uv,uv_m*vec2(.61,.61),z,.08)
			+pair_occlusion(uv,uv_m*vec2(-.83,.83),z,.09)
			+pair_occlusion(uv,uv_m*vec2(1.45,-.47),z,.16)
			+pair_occlusion(uv,uv_m*vec2(.53,1.74),z,.19);
		col*=1.-.061*occ;
	}
	if(level>0){
	float lum=dot(col,vec3(.24,.64,.12));
	// Cool shadows, warmer highlights, and a gentle toe for detail in dark fabric.
	col=mix(vec3(lum),col,.91);
	col+=vec3(.011,.021,.026)*(1.-smoothstep(.03,.39,lum));
	col+=vec3(.033,.013,-.018)*smoothstep(.44,.98,lum);
	col*=1.-.22*smoothstep(.08,.49,falloff);
	}
	ALBEDO=clamp(col,0.,1.);
	ALPHA=1.;
}
