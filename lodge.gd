extends RefCounted
## Independent roof assemblies share the original footprint and hide with the roof.
const TINT=["967e6f","af8e74","acbdb8","73837d","8c8a7a","ac7560","738282","80878b","a6856e"]
const FINISH={
	"Wood":["weathered_plank_siding",2.1,.85,.0],
	"Zinc":["rusty_painted_metal",1.48,.55,.58],
	"Masonry":["concrete_moss",1.43,.83,.0],
	"Slate":["wood_planks_dirt",2.54,.75,.0],
	"Sheet":["worn_corrugated_iron",3.6,.58,.39],
	"Paint":["rusty_painted_metal",1.94,.39,.1],
	"Glass":["worn_asphalt",2.7,.18,.49]
}
const SURFACE="""
shader_type spatial;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:filter_linear_mipmap,repeat_enable;
uniform sampler2D arm:filter_linear_mipmap,repeat_enable;
uniform vec3 paint;
uniform float span;
uniform float rough;
uniform float metal;
uniform bool glazing;
varying vec3 local;
varying vec3 axis;
void vertex(){
	local=VERTEX;
	axis=NORMAL;
}
void fragment(){
	vec3 n=abs(axis);
	bool top=n.y>max(n.x,n.z);
	vec2 uv=top?local.xz*vec2(1.,1.083):vec2(n.x>n.z?local.z:local.x,-local.y);
	uv/=span;
	vec3 diffuse=texture(grain,uv).rgb;
	vec3 map=texture(arm,uv).rgb;
	vec2 relief_xy=texture(relief,uv).rg*2.-1.;
	vec3 bump=top?vec3(relief_xy.x,0.,relief_xy.y):
		(n.x>n.z?vec3(0.,relief_xy.y,relief_xy.x):vec3(relief_xy,0.));
	float luminance=dot(diffuse,vec3(.25,.63,.12));
	vec3 painted=COLOR.rgb*paint;
	float edge=mix(.77,1.,smoothstep(.0,.14,local.y));
	if(glazing){
		ALBEDO=painted*(.76+luminance*.48);
		ROUGHNESS=rough*.67+.19*luminance;
		SPECULAR=.74;
	}else{
		vec3 pigment=painted*clamp(.91+(luminance-.38)*1.67,.34,1.51);
		ALBEDO=clamp(mix(pigment,diffuse*paint,.14)*mix(.54,1.,map.r)*edge,vec3(.013),vec3(.91));
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX*MODEL_MATRIX)*bump*.48);
		ROUGHNESS=mix(rough,map.g,.46);
		SPECULAR=.34;
	}
	METALLIC=metal;
}
"""
var shader=Shader.new()
var finishes={}

func _init():
	shader.code=SURFACE

func _finish(kind:String,idx:int):
	var painted=kind=="Slate" or kind=="Sheet"
	var key=kind+str(idx) if painted else kind
	if finishes.has(key):return finishes[key]
	var spec=FINISH[kind]
	var mat=ShaderMaterial.new()
	mat.shader=shader
	var path="res://public/materials/"+spec[0]
	mat.set_shader_parameter("grain",load(path+"_Diffuse.jpg"))
	mat.set_shader_parameter("relief",load(path+"_nor_gl.jpg"))
	mat.set_shader_parameter("arm",load(path+"_arm.jpg"))
	mat.set_shader_parameter("span",spec[1])
	mat.set_shader_parameter("rough",spec[2])
	mat.set_shader_parameter("metal",spec[3])
	mat.set_shader_parameter("glazing",kind=="Glass")
	var tint=Color(TINT[idx]) if painted else Color.WHITE
	var gain=1.59 if painted else 1.06
	mat.set_shader_parameter("paint",Vector3(tint.r,tint.g,tint.b)*gain)
	finishes[key]=mat
	return mat

func _part(key:String,idx:int,parent:Node3D,pos:=Vector3.ZERO):
	var obj=load("res://models/lodge_"+key+".glb").instantiate()
	parent.add_child(obj)
	obj.position=pos
	for piece in obj.find_children("*","MeshInstance3D",true,false):
		piece.material_override=_finish(String(piece.name).get_slice("_",0),idx)

func install(idx:int,roof:Node3D,building_parent:Node3D,at:Vector3):
	_part("frame",idx,roof)
	_part("slate" if idx in [0,1,4,6,8] else "tin",idx,roof)
	_part("front",idx,building_parent,at)
	if idx in [3,5,6]:
		_part("solar",idx,roof)
	elif idx==2:
		_part("clinic",idx,roof)
	elif idx in [0,4,8]:
		_part("dormer",idx,roof,Vector3(-.52 if idx==0 else 1.67,0,0))
	if idx!=3:
		var flank=2.83 if idx in [0,2,7] else -3.16
		_part("stack",idx,roof,Vector3(flank,3.97,.88))
