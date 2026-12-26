extends Node3D
## Reutiliza la biblioteca de la primera alfa a escala de la isla.
var materials = preload("res://materials.gd").new()
var field = preload("res://field.gd").new()
var lens = ShaderMaterial.new()

func setup(island):
	for node in island.vegetation.get_children():
		if node is DirectionalLight3D:
			node.visible=false
	var camera = island.camera
	var env = camera.environment
	env.ambient_light_color=Color("c3d1dc")
	env.ambient_light_energy=0.52
	var sky = Sky.new()
	var panorama = PanoramaSkyMaterial.new()
	panorama.panorama=preload("res://public/materials/autumn_field.hdr")
	sky.sky_material=panorama
	env.sky=sky
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.background_energy_multiplier=0.63
	var quad = MeshInstance3D.new()
	quad.mesh=QuadMesh.new()
	quad.mesh.size=Vector2(2,2)
	lens.shader=preload("res://optics.gdshader")
	lens.set_shader_parameter("level",2)
	lens.set_shader_parameter("clip_range",camera.far-camera.near)
	lens.render_priority=-99
	quad.material_override=lens
	quad.position.z=-camera.near-1
	quad.extra_cull_margin=120
	quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(quad)

func follow(pos,camera):
	lens.set_shader_parameter("ortho_height",camera.size)
	lens.set_shader_parameter("center_xz",Vector2(pos.x,pos.z))
	materials.locate(pos)


func dress(lot,key,idx,military):
	var at = lot.global_position
	var extent = 4.8 if not military else 7.2
	for side in [-1,1]:
		var edge = lot.to_global(Vector3(side*extent,0,4.16))
		field.verge(edge,4)
		field.verge(edge+Vector3(1.3,0,0.4),3)
		field.verge(lot.to_global(Vector3(side*7,0,-5.35)),3)
	if key=="beta":
		field.dwelling(at,idx)
	if idx%3==0:
		field.shoulder(lot.to_global(Vector3(5.6,0,3.9)),idx)
	materials.shadow(lot,Vector3(0,0.015,0),14.7,12.5,0.72)
	if idx%2==0:
		var pole = preload("res://models/pole.glb").instantiate()
		lot.add_child(pole)
		pole.position=Vector3(-7.65,0,4.34)
		for m in pole.find_children("*","MeshInstance3D",true,false):
			m.material_override=materials.finish("pole")
		field.verge(pole.global_position,4)

func lamp(room):
	var light = OmniLight3D.new()
	light.position=Vector3(-1.2,2.65,-1.15)
	light.light_color=Color("ffbe82")
	light.light_energy=1.18
	light.omni_range=5.4
	room.add_child(light)



func roadside(game):
	# Recuperar los grupos de cobertura visual sin ocupar carreteras ni umbrales.
	for i in game.starts.size():
		if i>=7: continue
		var at=game.starts[i]
		for side in [-1,1]:
			for j in 13:
				var v=Vector2(at.x+side*(9+j*4.3),at.z+sin(j*2.5)*16)
				if not game.clear_plot(v,1): continue
				var free=true
				for p in game.plots:
					if abs(v.x-p.x)<11.5 and abs(v.y-p.y)<13.5: free=false
				for road in game.links:
					if Geometry2D.get_closest_point_to_segment(v,road[0],road[1]).distance_to(v)<5.0:
						free=false
				if not free:continue
				var origin=game.flat(v)
				field.verge(origin,3)
				if j%2==0:
					game.island.vegetation.forest.plant(self,origin,(j/2)%2,0.65+j*0.046,j*2.2)
					materials.shadow(self,origin,5.2,4.8,0.76)
				else:
					field.woods(origin)
