extends RefCounted
## Textured surfaces on vertex-painted meshes. No UV seams across adjacent wall panels.
const SURFACES={
	"salvage":["concrete_moss",.71,.49],
	"back":["weathered_plank_siding",2.6,.9],
	"wing":["weathered_plank_siding",2.6,.9],
	"service":["weathered_plank_siding",2.6,.9],
	"porch":["weathered_plank_siding",2.6,.9],
	"interior":["wood_planks_dirt",1.42,.48],
	"crate":["wood_planks_dirt",1.42,.78],
	"fence":["wood_planks_dirt",1.65,.83],
	"roof":["worn_corrugated_iron",3.54,.92],
	"rock":["mossy_rock",1.62,1.0],
	"barrel":["rusty_painted_metal",1.59,.74],
	"wagon":["rusty_painted_metal",2.57,.53],
	"tower":["rusty_painted_metal",1.5,.49],
	"gateway":["wood_planks_dirt",1.53,.37],
	"pole":["wood_planks_dirt",1.72,.55],
	"barrier":["concrete_moss",1.9,.72],
	"cone":["rusty_painted_metal",.85,.25],
	"floor":["wood_planks_dirt",3.4,.97],
}
const SURFACE_CODE="""
shader_type spatial;
uniform sampler2D diffuse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap;
uniform float blend=0.8;
uniform float span=2.;
uniform int kind=0;
uniform vec3 paint=vec3(1.);
uniform vec3 survivor_pos;
uniform bool cutaway=false;
varying vec3 pos;
varying vec3 local_normal;
varying vec3 wp;
void vertex(){
	pos=VERTEX;
	local_normal=NORMAL;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(cutaway){
		vec3 delta=wp-survivor_pos;
		vec2 v=vec2(.707*(delta.x-delta.z),.426*(delta.x+delta.z)-.799*(delta.y-.95));
		float cut=length(v*vec2(.91,.73));
		if(delta.x+delta.z>0.0 && delta.y>.3 && cut<1.14)discard;
	}
	vec3 n=abs(local_normal);
	bool top=n.y>max(n.x,n.z);
	bool side=n.x>n.z;
	vec2 coord=top ? pos.xz : vec2(side?pos.z:pos.x,-pos.y);
	if(kind==1 && top)coord.y*=1.083;
	if(kind==2)coord.y*=.86;
	vec2 uv=coord/span;
	vec3 d=texture(diffuse,uv).rgb;
	vec3 packed=texture(arm,uv).rgb;
	vec3 bump=texture(normal_tex,uv).rgb*2.0-1.0;
	vec3 paint_color=COLOR.rgb*paint;
	float raw=dot(d,vec3(.3,.55,.15));
	float intensity=dot(paint_color,vec3(.3,.55,.15));
	float amount=blend*smoothstep(.045,.245,intensity);
	vec3 material=mix(paint_color,paint_color*clamp((raw-.33)*2.48+.89,.25,1.82),amount);
	material=mix(material,d*paint,amount*.27);
	if(kind==2 && pos.y>2.38)material*=mix(1.0,.63,smoothstep(2.38,2.77,pos.y));
	if(kind==3 && pos.y>1.06 && pos.y<1.638 && paint_color.b>paint_color.r && intensity<.36){
		material=vec3(.10,.16,.18)+vec3(.15,.21,.23)*smoothstep(1.06,1.68,pos.y)*(.74+raw*.5);
		amount*=.18;
	}
	float contact=.66+.34*smoothstep(.02,.58,pos.y);
	if(kind==4){
		contact=.59+.39*smoothstep(.1,1.1,min(3.-abs(pos.z),4.-abs(pos.x)));
		material=d*vec3(.76,.59,.43);
	}
	material*=contact*mix(1.,packed.r,.54*amount);
	ALBEDO=clamp(material,vec3(0.),vec3(.93));
	vec3 axis=top?vec3(bump.x,0.,bump.y):(side?vec3(0.,bump.y,bump.x):vec3(bump.x,bump.y,0.));
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX*MODEL_MATRIX)*axis*amount*.45);
	ROUGHNESS=clamp(mix(.78,packed.g,amount),.37,.99);
	SPECULAR=.26;
	if(kind==1 || kind==3)METALLIC=packed.b*.4;
}
"""
const SHADE_CODE="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength=.7;
void fragment(){
	vec2 d=abs(UV*2.0-1.);
	float a=1.-smoothstep(.13,1.,dot(d,d));
	ALBEDO=vec3(.035,.047,.044);
	ALPHA=strength*a;
}
"""
var surface=Shader.new()
var shade=Shader.new()
var library={}
var shades={}
var cutting=[]
func _init():
	surface.code=SURFACE_CODE
	shade.code=SHADE_CODE
func finish(asset:String,tint="ffffff"):
	var key=asset+tint
	if library.has(key):return library[key]
	var mat=ShaderMaterial.new()
	mat.shader=surface
	var parameters=SURFACES[asset]
	var path="res://public/materials/"+parameters[0]
	mat.set_shader_parameter("diffuse",load(path+"_Diffuse.jpg"))
	mat.set_shader_parameter("normal_tex",load(path+"_nor_gl.jpg"))
	mat.set_shader_parameter("arm",load(path+"_arm.jpg"))
	mat.set_shader_parameter("span",parameters[1])
	mat.set_shader_parameter("blend",parameters[2])
	var c=Color(tint)
	mat.set_shader_parameter("paint",Vector3(c.r,c.g,c.b))
	var is_wall=asset in ["back","wing","service","porch"]
	var type=2 if is_wall else 0
	if asset=="roof":type=1
	if asset=="wagon":type=3
	if asset=="floor":type=4
	mat.set_shader_parameter("kind",type)
	if is_wall or asset in ["gateway","pole","fence","wagon"]:
		mat.set_shader_parameter("cutaway",true)
		cutting.append(mat)
	library[key]=mat
	return mat
func locate(pos:Vector3):
	for item in cutting:item.set_shader_parameter("survivor_pos",pos)

func shadow(parent:Node3D,offset:Vector3,width:float,depth:float,strength=.64):
	if not shades.has(strength):
		var mat=ShaderMaterial.new()
		mat.shader=shade
		mat.set_shader_parameter("strength",strength)
		var mesh=PlaneMesh.new()
		mesh.size=Vector2.ONE
		mesh.material=mat
		shades[strength]=mesh
	var instance=MeshInstance3D.new()
	instance.mesh=shades[strength]
	instance.scale=Vector3(width,1,depth)
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position=offset+Vector3.UP*.019
	parent.add_child(instance)
	return instance
