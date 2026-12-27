extends RefCounted
## Los materiales se comparten por modelo. El desgaste se calcula en metros.
const SIDING=["cape-cod-house","blue-seaside-cottage","old-farmhouse","red-wooden-barn","abandoned-cabin","gambrel-barn-shed","mountain-chalet","craftsman-bungalow-house"]
const IRON=["quonset-hut-garage","aircraft-hangar","abandoned-warehouse-building","abandoned-factory-building"]
const LATERAL={
	# Distancias a los dos muros medidas sobre las mallas, como fracción del ancho.
	"red-brick-cottage":[.479,.471,2],
	"english-stone-cottage":[.487,.484,1],
	"brick-apartment-building":[.478,.479,3],
	"soviet-panel-apartment-block":[.467,.493,4],
	"cape-cod-house":[0.484,0.494,1],
	"european-house":[0.449,0.450,2],
	"blue-seaside-cottage":[0.453,0.453,2],
	"abandoned-house":[0.446,0.480,1],
	"abandoned-brick-house":[0.399,0.421,2]
}
var finishes={}

func finish(key,surface):
	if not surface.albedo_texture or not surface.normal_texture or not surface.roughness_texture: return
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://bahia/fachada.gdshader")
	mat.set_shader_parameter("pigment",surface.albedo_texture)
	mat.set_shader_parameter("relief",surface.normal_texture)
	mat.set_shader_parameter("packed_map",surface.roughness_texture)
	mat.set_shader_parameter("tint",surface.albedo_color)
	mat.set_shader_parameter("patina",preload("res://public/materials/concrete_moss_Diffuse.jpg"))
	var style="weathered_plank_siding" if key in SIDING else ("worn_corrugated_iron" if key in IRON else "concrete_moss")
	mat.set_shader_parameter("grain",load("res://public/materials/"+style+"_Diffuse.jpg"))
	finishes[key]=mat

func dress(game,obj,key,size,mid):
	if finishes.has(key): obj.material_override=finishes[key]
	if not LATERAL.has(key): return
	# El marco de referencia conserva el giro del edificio y cancela su escala de importación.
	var frame=Node3D.new()
	obj.add_child(frame)
	frame.position=mid
	frame.scale=Vector3.ONE/obj.scale
	var layout=LATERAL[key]
	var apartment=layout[2]>2
	var variation=posmod(roundi(obj.global_position.x*3+obj.global_position.z*7),5)
	var shutters=["627672","785041","435658","5d6450","80735a"][variation]
	for side in [-1,1]:
		var x=side*size.x*layout[0 if side<0 else 1]
		for row in layout[2]:
			var y=1.64+row*3.0
			if y+0.86>size.y*.83: continue
			if apartment:
				# Cornisa lateral entre plantas, unida al muro bajo las ventanas.
				game.panel(frame,Vector3(x,y-.98,0),Vector3(.29,.15,size.z*.78),"a6a49a","concrete_moss")
			for col in [-1,1]:
				var z=col*size.z*.185
				var center=Vector3(x,y,z)
				game.panel(frame,center,Vector3(.34,1.52,1.19),"514c42")
				game.panel(frame,center+Vector3(side*.18,0,0),Vector3(.04,1.32,1.01),"2d4045" if (row+col+side)%3 else "546362")
				for sign_z in [-1,1]:
					game.panel(frame,center+Vector3(side*.21,0,sign_z*.54),Vector3(.09,1.5,.085),"b5aa92")
				game.panel(frame,center+Vector3(side*.21,0,0),Vector3(.06,1.34,.045),"9d9583")
				game.panel(frame,center+Vector3(side*.21,.24,0),Vector3(.06,.06,1.1),"9d9583")
				game.panel(frame,center+Vector3(side*.18,-.76,0),Vector3(.36,.11,1.39),"ada48f","concrete_moss")
				if not key.begins_with("abandoned"):
					game.panel(frame,center+Vector3(side*.13,.77,0),Vector3(.33,.14,1.48),"b9b2a0","concrete_moss")
					if not apartment and variation!=0 and size.z>6.1:
						for hinge in [-1,1]:
							game.panel(frame,center+Vector3(side*.095,0,hinge*.805),Vector3(.23,1.42,.42),shutters,"weathered_plank_siding")

				if key.begins_with("abandoned") and (row==0 or col==side):
					for k in [-1,1]:
						var offset=Vector3(side*(.28+.04*k),.18*k,0)
						game.panel(frame,center+offset,Vector3(.07,.22,1.43),"967c59","wood_planks_dirt")
						frame.get_child(-1).rotation.x=.24*k*side

func trim(game,exterior,index):
	# Cantoneras y zócalos en las casas modulares originales.
	var paint=["89735a","64726b","8a8172","665449"][posmod(index,4)]
	for side in [-1,1]:
		for end in [-1,1]:
			game.panel(exterior,Vector3(side*4.12,1.35,end*3.1),Vector3(.19,2.7,.2),paint,"weathered_plank_siding")
		game.panel(exterior,Vector3(side*2.7,.13,3.17),Vector3(2.55,.26,.21),"99948b","concrete_moss")
	game.panel(exterior,Vector3(0,.13,-3.17),Vector3(8.18,.26,.21),"99948b","concrete_moss")
