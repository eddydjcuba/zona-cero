extends RefCounted
## A roster of interchangeable appearances. Network identity, hit boxes and inventory
## stay entirely in the simulation. Explicit previews are local to training.
const IDS=["bruno","ines","dario","vera"]
const HEIGHT=[1.093,1.04,1.074,1.053]
const PLAYERS=[preload("res://models/adult_bruno.glb"),preload("res://models/adult_ines.glb"),
	preload("res://models/adult_dario.glb"),preload("res://models/adult_vera.glb")]
const SKIN=[Color("fff8f1"),Color("fff7ee"),Color("fff9ee"),Color("fff6ec")]
const HAIR=[Color("392b24"),Color("312423"),Color("534b43"),Color("653d2c")]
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
				var region=src.resource_name.get_slice("_",0)
				var idx=IDS.find(root.scene_file_path.get_file().get_basename().trim_prefix("adult_"))
				if idx>=0:
					if region in ["head","upper","lower","hands","boots"]:
						mat=ShaderMaterial.new()
						mat.shader=preload("res://dermis.gdshader")
						mat.set_shader_parameter("complexion",src.albedo_texture)
						mat.set_shader_parameter("relief",src.normal_texture)
						mat.set_shader_parameter("tint",SKIN[idx])
					elif region=="Hair":
						mat=ShaderMaterial.new()
						mat.shader=preload("res://strands.gdshader")
						mat.set_shader_parameter("shade",HAIR[idx])
						mat.set_shader_parameter("strands",src.albedo_texture)
					elif region=="Iris":
						mat=ShaderMaterial.new()
						mat.shader=preload("res://iris.gdshader")
						mat.set_shader_parameter("pigment",src.albedo_texture)
						mat.set_shader_parameter("tone",[Color("667353"),Color("553b2d"),Color("463426"),Color("637f79")][idx])
					elif region=="Cornea":
						mat.roughness=.095
						mat.metallic_specular=.64
					elif region=="Eye":
						mat.roughness=.32
						mat.albedo_color=Color("ece6da")
					elif region in ["Briefs","Binding","Stitch"]:
						mat.normal_enabled=true
						mat.normal_texture=preload("res://public/materials/cloth_nor_gl.jpg")
						mat.normal_scale=.27
						mat.uv1_scale=Vector3(6,6,1)
					elif region in ["Eyebrow","Eyelash"]:
						mat.albedo_color=HAIR[idx].lightened(.115 if region=="Eyebrow" else .025)
						mat.cull_mode=BaseMaterial3D.CULL_DISABLED
						if region=="Eyebrow":
							mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
							mat.albedo_color.a=.96
						else:mat.alpha_scissor_threshold=.41
					elif region=="Cloth":
						mat.cull_mode=BaseMaterial3D.CULL_DISABLED
				if infected:mat.albedo_color*=Color("9ea68c")
				materials[key]=mat
			node.set_surface_override_material(i,materials[key])
