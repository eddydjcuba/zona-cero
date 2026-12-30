shader_type spatial;
// Orthographic lens. Positions in metres; screen coordinates keep UI unaffected.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D depth_tex:hint_depth_texture,repeat_disable,filter_nearest;
uniform sampler2D visibility:repeat_enable,filter_nearest;
uniform bool flat_view=false;
uniform vec2 eye_xz;
uniform float view_range;
uniform float ortho_height=15.0;
uniform vec2 center_xz;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	float depth=texture(depth_tex,uv).r;
	vec3 ndc=vec3(uv*2.-1.,mix(CLIP_SPACE_FAR,1.,depth));
	vec4 world=INV_VIEW_MATRIX*INV_PROJECTION_MATRIX*vec4(ndc,1.);
	vec2 offset=world.xz/world.w-eye_xz;
	if(flat_view){
		vec2 plane=(uv-.5)*ortho_height*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
		offset=center_xz-eye_xz+vec2(.707*plane.x+1.175*plane.y,1.175*plane.y-.707*plane.x);
	}
	float distance_m=length(offset);
	float angle=atan(offset.y,offset.x)/6.2831853;
	float step_u=1./float(textureSize(visibility,0).x);
	// Una muestra abierta al lado de un muro nunca prolonga su alcance.
	float a=texture(visibility,vec2(angle,.5)).r;
	float b=texture(visibility,vec2(angle+step_u,.5)).r;
	float limit=min(a,b)*view_range;
	float mist=smoothstep(limit-.02,limit+.10,distance_m);
	mist=max(mist,smoothstep(view_range*.84,view_range,distance_m));
	float haze=.5+.25*sin(uv.x*9.+TIME*.12)+.25*cos(uv.y*7.-TIME*.085);
	ALBEDO=mix(vec3(.033,.044,.048),vec3(.064,.077,.082),haze);
	ALPHA=mist;
}
