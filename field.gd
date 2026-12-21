extends RefCounted
## Poly Haven scans. Anchors correspond to the original gameplay obstacles.
## All random choices use a private generator so scene detail never changes spawns.
const LEAF = """
shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D cut : filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
varying float tone;
void vertex(){
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=.6*sin(pos.x*1.38+pos.z*.54+TIME*1.91)+.4*sin(TIME*3.16-pos.z*2.75);
	VERTEX.x+=wind*.13*VERTEX.y;
	tone=.59+.5*smoothstep(.0,.31,pos.y)+.08*sin(pos.x+pos.z*.513);
}
void fragment(){
	if(texture(cut,UV).r<.39)discard;
	vec3 leaf=texture(albedo,UV).rgb;
	leaf=mix(leaf,vec3(dot(leaf,vec3(.25,.67,.08))),.26)*vec3(.98,.98,.85);
	ALBEDO=leaf*tone;
	NORMAL_MAP=texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH=.42;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	NORMAL=normalize(NORMAL+VIEW_MATRIX[1].xyz*.83);
	ROUGHNESS=.87;
	EMISSION=leaf*.065;
}
"""
var meshes={}
var rng=RandomNumberGenerator.new()
var cover_rng=RandomNumberGenerator.new()
var stage:Node3D
var tier:int

func setup(scene:Node3D,detail:int):
	stage=scene
	tier=detail
	rng.seed=902175
	cover_rng.seed=591310
	var library=load("res://models/field.glb").instantiate()
	var shader=Shader.new()
	shader.code=LEAF
	var leaves={}
	for n in library.find_children("*","MeshInstance3D",true,false):
		var key=String(n.name)
		var mesh:Mesh=n.mesh
		var plant="fern" if key.begins_with("fern") else ("nettle" if key.begins_with("nettle") else "")
		if plant!="":
			# Duplicate the mesh before replacing the imported material for subsequent sessions.
			mesh=mesh.duplicate()
			if not leaves.has(plant):
				var material=ShaderMaterial.new()
				material.shader=shader
				var src=mesh.surface_get_material(0)
				material.set_shader_parameter("albedo",src.albedo_texture)
				material.set_shader_parameter("relief",src.normal_texture)
				material.set_shader_parameter("cut",load("res://public/materials/"+("fern_02" if plant=="fern" else "nettle_plant")+"_alpha.png"))
				leaves[plant]=material
			mesh.surface_set_material(0,leaves[plant])
		meshes[key]=mesh
	library.free()

func put(key:String,p:Vector3,yaw:=0.,size:=Vector3.ONE,shade:=false):
	var obj=MeshInstance3D.new()
	obj.mesh=meshes[key]
	obj.position=p
	obj.rotation.y=yaw
	obj.scale=size
	stage.add_child(obj)
	if shade:
		var dim=obj.mesh.get_aabb().size*size
		var shadow=stage.materials.shadow(stage,p,dim.x*1.74+.22,dim.z*1.63+.19,.71)
		shadow.rotation.y=yaw
	return obj

func verge(at:Vector3,amount:int):
	var count=mini(amount,[0,1,3,5][tier])
	for i in count:
		var a=rng.randf()*TAU
		var q=at+Vector3(sin(a),0,cos(a))*rng.randf_range(.1,.56)
		if i==0 or i==3:
			put("fern"+str(rng.randi_range(0,3)),q,a,Vector3.ONE*rng.randf_range(.76,1.26))
		else:
			put("nettle"+str(rng.randi_range(0,5)),q,a,Vector3.ONE*rng.randf_range(1.4,2.35))
	if count>0:stage.materials.shadow(stage,at,1.63,1.44,.43)

func woods(at:Vector3):
	if tier==0:return
	var dir=Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)
	verge(at+dir*.56,4)
	var roll=rng.randf()
	if roll<.14:
		put("stump",at-dir*.97-Vector3.UP*.085,rng.randf()*TAU,Vector3.ONE*.73,true)
	elif roll<.29:
		var p=at-dir*.93-Vector3.UP*.026
		put("log",p,atan2(dir.x,dir.z),Vector3.ONE*.86,true)
		verge(p,2)

func boulder(at:Vector3):
	var key="stone"+str(cover_rng.randi_range(0,5))
	var size=meshes[key].get_aabb().size
	put(key,at-Vector3.UP*.165,cover_rng.randf_range(-.19,.19),Vector3(1.98,cover_rng.randf_range(1.02,1.52),1.65)/size)
	verge(at+Vector3(.74,0,.57),4)

func luggage(at:Vector3,idx:int):
	# A cluster of supplies inside the shared 2.2 by 1.4 metre crate footprint.
	for j in 2:
		for side in [-1,1]:
			var p=at+Vector3(-.35,.474*j,.299*side)
			put("locker",p,cover_rng.randf_range(-.035,.035),Vector3(1.085,1.02,1.1))
	put("box",at+Vector3(-.46,.95,.08),.16,Vector3.ONE*1.17)
	put("drum",at+Vector3(.658,0,-.28),.65,Vector3.ONE,true)
	if idx%2==0:
		put("fuel",at+Vector3(.591,0,.369),-.47,Vector3.ONE*1.3,true)
		put("fuel",at+Vector3(.706,0,.065),-.24,Vector3.ONE*1.3,true)
	else:
		put("bag",at+Vector3(.65,0,.394),.47,Vector3.ONE,true)
	verge(at+Vector3(-1.05,0,.46),3)

func concrete(at:Vector3):
	for i in [-1,0,1]:
		put("bollard",at+Vector3(i*1.69,0,0),.008*i,Vector3(1.079,1.26,.94))
	verge(at+Vector3(-2.31,0,.42),4)

func shoulder(at:Vector3,idx:int):
	var offset=Vector3(1.34,0,-1.24)
	for i in (idx%3+1):
		put("tyre",at+offset+Vector3(.043*i,.19*i,0),-.86*i,Vector3.ONE*1.16,i==0)
	verge(at+Vector3(1.23,0,.21),4)
	verge(at+Vector3(-.96,0,-1.95),3)

func dwelling(at:Vector3,idx:int):
	for side in [-1,1]:
		var q=at+Vector3(3.31*side,0,3.34)
		verge(q,5)
		verge(at+Vector3(4.25,0,side*2.14),5)
	if idx%3==0:
		put("bag",at+Vector3(-2.55,0,3.42),.26,Vector3.ONE,true)
		put("bag",at+Vector3(-2.99,0,3.51),-.51,Vector3.ONE*.76,true)
		put("drum",at+Vector3(4.48,0,-1.88),.15,Vector3.ONE,true)
	else:
		put("tyre",at+Vector3(-3.11,0,3.45),-.7,Vector3.ONE*1.12,true)
		put("tyre",at+Vector3(-3.06,.182,3.48),.234,Vector3.ONE*1.12)
