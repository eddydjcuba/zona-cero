extends RefCounted
## Vehicles are cover. Keep shell and glass opaque and cut them away together.
const FINISHES=["a8ad9e","79634b","cfc9b1","536056","743f31","496069","978873","536563","876050"]
const METAL = """
shader_type spatial;
uniform sampler2D chips : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grime : repeat_enable,filter_linear_mipmap;
uniform sampler2D dent : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D corrosion : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D surroundings : repeat_enable,filter_linear_mipmap;
uniform vec3 color;
uniform vec3 viewer;
uniform float age;
uniform int category;
varying vec3 loc;
varying vec3 axis;
varying vec3 wp;
void vertex(){
	loc=VERTEX;
	axis=NORMAL;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 offset=wp-viewer;
	vec2 screen=vec2(.707*(offset.x-offset.z),.426*(offset.x+offset.z)-.799*(offset.y-.98));
	if(offset.x+offset.z>.58 && offset.y>.52 && length(screen*vec2(1.,.69))<.76)discard;
	vec3 norm=abs(axis);
	vec2 p=norm.y>max(norm.x,norm.z)?loc.xz:vec2(norm.x>norm.z?loc.z:loc.x,-loc.y);
	vec2 uv=p*.82+vec2(.17,2.13)*age;
	vec3 stains=texture(corrosion,p*.96).rgb;
	float stain=dot(stains,vec3(.32,.56,.12));
	vec3 iron=texture(chips,uv).rgb;
	vec3 arm=texture(grime,uv*1.58).rgb;
	vec2 bump=texture(dent,uv).rg-.5;
	float ox=texture(chips,p*vec2(.92,.54)+vec2(age,0.)).r;
	float dirt=clamp(dot(iron,vec3(.33,.56,.11)),0.,1.);
	float dust=1.-smoothstep(.11,.77,loc.y+.42*(arm.r-.72)+.15*(ox-.5));
	float polish=.55;
	vec3 coat=color;
	float metal=.12;
	if(category==0){
		// Fired paint wears along the wheel wells, panel edges and bonnet.
		float belt=1.-smoothstep(.00,.08,abs(loc.y-1.087));
		float rust=smoothstep(.404,.535,(iron.r-iron.b)*.67+abs(arm.g-.56)*.22+.065*age+.07*belt+.14*dust+.095*(ox-.5)+.32*(.36-stain));
		coat*=clamp(.71+.60*dirt+(ox-.44)*.26,.43,1.28);
		coat*=clamp(.76+stain*.54,.61,1.04);
		coat=mix(coat,iron*vec3(.84,.75,.58),.87*rust);
		if(abs(loc.x)>.91 && loc.y<1.06 && loc.y>.96 && norm.x>.78){
			float chalk=smoothstep(.11,.48,stain)*smoothstep(.17,.34,arm.r);
			coat=mix(coat,vec3(.30,.26,.21),.77*chalk);
		}
		polish=clamp(.28+arm.g*.23+.35*rust,.19,.91);
		metal=.34-.25*rust;
	} else if(category==1){
		// The curved windscreen reflects the same environment as the other metals.
		vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec2 pano=vec2(atan(reflected.z,reflected.x)/6.283185+.5,acos(clamp(reflected.y,-1.,1.))/3.14159);
		vec3 light=textureLod(surroundings,pano+bump*.013,1.35).rgb;
		float film=smoothstep(.42,.81,ox*.52+dirt*.42+.27*(1.-arm.r));
		// Reflections of the tree line cross the windshield as the glass curves.
		vec2 tree=vec2(.39+p.x*.18+p.y*.03,.408-(loc.y-1.44)*.32);
		vec3 grove=textureLod(surroundings,tree+bump*.009,1.).rgb;
		coat=mix(vec3(.042,.069,.076),vec3(.108,.159,.19),smoothstep(1.12,1.73,loc.y));
		coat+=min(sqrt(max(vec3(.0),light))*.14,vec3(.17))+film*.052+min(sqrt(grove)*.32,vec3(.23));
		coat*=.83+.37*stain;
		polish=.33+.23*film;
		metal=.063;
	} else if(category==2){
		coat*=.58+.97*dirt;
		polish=.85;
		metal=.0;
	} else if(category==3){
		coat*=.65+.68*dirt;
		polish=.28+.29*arm.g;
		metal=.75;
	} else {
		coat*=.85+.16*sin(233.*p.x)*sin(164.*p.y);
		polish=.23;
		metal=.36;
	}
	float grime_amount=clamp(dust*(.31+.51*dirt),0.,.78);
	coat=mix(coat,vec3(.25,.196,.141)*(.39+arm.r*.49),grime_amount);
	ALBEDO=coat*(.61+.39*smoothstep(.0,.45,loc.y));
	ROUGHNESS=mix(polish,.95,grime_amount);
	METALLIC=metal*(1.-grime_amount);
	SPECULAR=category==1?.16:.28;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX*MODEL_MATRIX)*vec3(bump.x,bump.y,bump.y)*(category==1?.028:.18));
}
"""
var shader=Shader.new()
var materials={}
var paint=[]
func _init():
	shader.code=METAL

func make(idx:int)->Node3D:
	var rover=load("res://models/rover.glb").instantiate()
	var color=Color(FINISHES[idx%FINISHES.size()])
	for part in rover.find_children("*","MeshInstance3D",true,false):
		var label=String(part.name)
		var key=label+(str(idx) if label in ["Roof","Enamel"] else "")
		if not materials.has(key):
			var mat=ShaderMaterial.new()
			mat.shader=shader
			var c:Color=part.mesh.surface_get_material(0).albedo_color
			if label=="Enamel":c=color
			if label=="Roof":c=color.lerp(Color("b6b5a6"),.61)
			var group=0
			if label=="Glass":group=1
			elif label in ["Tire","Gasket","Case","Canvas"]:group=2
			elif label in ["Steel","Rim"]:group=3
			elif label in ["Lens","Amber","Brake"]:group=4
			mat.set_shader_parameter("category",group)
			mat.set_shader_parameter("color",Vector3(c.r,c.g,c.b))
			mat.set_shader_parameter("age",.47+.47*sin(idx*1.843))
			for entry in [["chips","Diffuse"],["grime","arm"],["dent","nor_gl"]]:
				mat.set_shader_parameter(entry[0],load("res://public/materials/rusty_painted_metal_"+entry[1]+".jpg"))
			mat.set_shader_parameter("surroundings",load("res://public/materials/forest_grove.hdr"))
			mat.set_shader_parameter("corrosion",load("res://public/materials/concrete_moss_Diffuse.jpg"))
			materials[key]=mat
			paint.append(mat)
		part.material_override=materials[key]
	return rover

func locate(p:Vector3):
	for mat in paint:mat.set_shader_parameter("viewer",p)
