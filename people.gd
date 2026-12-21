extends RefCounted
## A roster of interchangeable appearances. Network identity, hit boxes and inventory
## stay entirely in the simulation. Explicit previews are local to training.
const IDS=["bruno","ines","dario","vera"]
const HEIGHT=[1.067,1.024,1.099,1.045]
const HIGH_DETAIL=[preload("res://models/athlete_bruno.glb"),preload("res://models/athlete_ines.glb"),
	preload("res://models/athlete_dario.glb"),preload("res://models/athlete_vera.glb")]
const PROPS={"pistol":preload("res://models/held_pistol.glb"),
	"rifle":preload("res://models/held_rifle.glb"),"shotgun":preload("res://models/held_shotgun.glb")}
const REACH={"pistol":.19,"rifle":.665,"shotgun":.779}
const EQUIPMENT={"torso":preload("res://models/carrier.glb")}

static func index_for(p:Dictionary,local:bool,online:bool)->int:
	if local and not online:
		for opt in OS.get_cmdline_user_args():
			if opt.begins_with("--personaje="):
				var i=IDS.find(opt.get_slice("=",1).to_lower())
				if i>=0:return i
		return 0
	return posmod(int(p.id)-1,IDS.size())

const COMPLEXION=[Color("cb886d"),Color("d39b7a"),Color("b47d5f"),Color("d99e82")]
static var materials={}

static func dress(root:Node3D,infected:bool):
	if DisplayServer.get_name()=="headless":return
	for node in root.find_children("*","MeshInstance3D",true,false):
		for i in node.mesh.get_surface_count():
			var src=node.mesh.surface_get_material(i)
			if not src is StandardMaterial3D:continue
			var key=[src,infected]
			if materials.has(key):
				node.set_surface_override_material(i,materials[key])
				continue
			var mat=src.duplicate()
			var slot=src.resource_name.get_slice("_",0)
			if src.resource_name=="Face_vera":
				mat.albedo_color=Color("dec1a9")
				mat.roughness=.76
				mat.metallic_specular=.24
			if slot in ["Feet","Arms","Thighs","Dermis"]:
				mat.albedo_color=COMPLEXION[IDS.find(src.resource_name.get_slice("_",1))]
				mat.roughness=.64
				mat.metallic_specular=.25
				mat.normal_scale=.36
			if slot in ["Vest","Vent","Shorts","Panel","Elastic"]:
				mat.normal_enabled=true
				mat.normal_texture=preload("res://public/materials/cloth_nor_gl.jpg")
				mat.normal_scale=.19
				mat.uv1_scale=Vector3(5,5,1)
			if infected:mat.albedo_color*=Color("9ea68c")
			materials[key]=mat
			node.set_surface_override_material(i,mat)
