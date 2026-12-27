extends RefCounted
## A roster of interchangeable appearances. Network identity, hit boxes and inventory
## stay entirely in the simulation. Explicit previews are local to training.
const IDS=["bruno","ines","dario","vera"]
const HEIGHT=[1.,1.,1.,1.]
const HIGH_DETAIL=[preload("res://models/civil_bruno.glb"),preload("res://models/civil_ines.glb"),
	preload("res://models/civil_dario.glb"),preload("res://models/civil_vera.glb")]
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

static var materials={}

static func dress(root:Node3D,infected:bool):
	for node in root.find_children("*","MeshInstance3D",true,false):
		for i in node.mesh.get_surface_count():
			var src=node.mesh.surface_get_material(i)
			if not src is StandardMaterial3D:continue
			var key=[src,infected]
			if not materials.has(key):
				var mat=src.duplicate()
				mat.metallic_specular=.27
				mat.roughness=.88
				mat.normal_scale=.9
				if infected:mat.albedo_color*=Color("9ea68c")
				materials[key]=mat
			node.set_surface_override_material(i,materials[key])
