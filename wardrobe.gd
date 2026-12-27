extends RefCounted
## Visual equipment only. Never changes inventory, armour, collision or damage.
const REGIONS=["upper","lower","boots","head","hands"]
var body_id:String
var skeleton:Skeleton3D
var regions={}
var worn={}
var fitted={}
var hidden=StandardMaterial3D.new()

func bind(model:Node3D,body:String,sk:Skeleton3D):
	body_id=body
	skeleton=sk
	hidden.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hidden.albedo_color=Color.TRANSPARENT
	hidden.alpha_scissor_threshold=.5
	for part in model.find_children("*","MeshInstance3D",true,false):
		if part.name.begins_with("Cloth_"):
			var slot="lower" if "jeans" in part.name else "upper"
			fitted[slot]=part.mesh
			part.hide()
			continue
		for i in part.mesh.get_surface_count():
			var mat=part.get_active_material(i)
			var region=part.mesh.surface_get_material(i).resource_name.get_slice("_",0)
			if region in REGIONS:regions[region]=[part,i,mat]

func remove(slot:String):
	if not worn.has(slot):return
	var region=regions[slot]
	region[0].set_surface_override_material(region[1],region[2])
	worn[slot].free()
	worn.erase(slot)

## Garments share the specific body's exported bind pose, UV seam and bone indices.
func wear(slot:String,body:String,garment:ArrayMesh)->bool:
	if body!=body_id or not regions.has(slot) or not garment or not garment.get_surface_count():return false
	var region=regions[slot]
	var source:MeshInstance3D=region[0]
	for i in garment.get_surface_count():
		var arrays=garment.surface_get_arrays(i)
		if arrays[Mesh.ARRAY_BONES]==null or arrays[Mesh.ARRAY_WEIGHTS]==null:return false
		for index in arrays[Mesh.ARRAY_BONES]:
			if index<0 or index>=source.skin.get_bind_count():return false
	remove(slot)
	var piece=MeshInstance3D.new()
	piece.name="Wear_"+slot
	piece.mesh=garment
	piece.skin=source.skin
	source.add_sibling(piece)
	piece.transform=source.transform
	piece.skeleton=piece.get_path_to(skeleton)
	if slot!="upper":
		region[0].set_surface_override_material(region[1],hidden)
	worn[slot]=piece
	return true

func equip_fitted(slot:String)->bool:
	if not fitted.has(slot):return false
	var mesh=fitted[slot]
	if slot=="lower":
		mesh=denim_sample()
	else:
		mesh=mesh.duplicate()
		var fabric=mesh.surface_get_material(0).duplicate()
		fabric.normal_enabled=true
		fabric.normal_texture=preload("res://public/materials/cloth_nor_gl.jpg")
		fabric.normal_scale=.44
		fabric.roughness=.92
		fabric.metallic_specular=.18
		fabric.uv1_scale=Vector3(5,5,1)
		fabric.cull_mode=BaseMaterial3D.CULL_DISABLED
		fabric.albedo_color={"bruno":Color("586052"),"ines":Color("76483a"),"dario":Color("414d58"),"vera":Color("665744")}[body_id]
		mesh.surface_set_material(0,fabric)
	return wear(slot,body_id,mesh)

func denim_sample()->ArrayMesh:
	if not fitted.has("lower"):return null
	var mesh=fitted.lower.duplicate()
	var cloth=StandardMaterial3D.new()
	cloth.albedo_texture=preload("res://public/materials/denim_diff.jpg")
	cloth.normal_enabled=true
	cloth.normal_texture=preload("res://public/materials/denim_nor_gl.jpg")
	cloth.normal_scale=.36
	cloth.uv1_scale=Vector3(4,4,1)
	cloth.albedo_color=Color("8494a6")
	mesh.surface_set_material(0,cloth)
	return mesh
