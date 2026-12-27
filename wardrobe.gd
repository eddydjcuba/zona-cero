extends RefCounted
## Visual equipment only. Never changes inventory, armour, collision or damage.
const REGIONS=["upper","lower","boots","head","hands"]
var body_id:String
var skeleton:Skeleton3D
var regions={}
var worn={}
var hidden=StandardMaterial3D.new()

func bind(model:Node3D,body:String,sk:Skeleton3D):
	body_id=body
	skeleton=sk
	hidden.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hidden.albedo_color=Color.TRANSPARENT
	hidden.alpha_scissor_threshold=.5
	for part in model.find_children("*","MeshInstance3D",true,false):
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
	region[0].set_surface_override_material(region[1],hidden)
	worn[slot]=piece
	return true

func denim_sample()->ArrayMesh:
	var r=regions.lower
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,r[0].mesh.surface_get_arrays(r[1]))
	var cloth=StandardMaterial3D.new()
	cloth.albedo_texture=preload("res://public/materials/denim_diff.jpg")
	cloth.normal_enabled=true
	cloth.normal_texture=preload("res://public/materials/denim_nor_gl.jpg")
	cloth.normal_scale=.36
	cloth.uv1_scale=Vector3(8,8,1)
	mesh.surface_set_material(0,cloth)
	return mesh
