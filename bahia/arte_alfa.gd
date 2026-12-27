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
	env.ambient_light_color=Color("c3d6ec")
	env.ambient_light_energy=.59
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
	lens.set_shader_parameter("level",3)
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
	if terrain_game != null: refresh_ground(pos)


func dress(lot,key,idx,military):
	var at = lot.global_position
	var extent = 4.8 if not military else 7.2
	for side in [-1,1]:
		var edge = lot.to_global(Vector3(side*extent,0,4.16))
		field.verge(edge,4)
		field.verge(edge+Vector3(1.3,0,0.4),3)
		field.verge(lot.to_global(Vector3(side*7,0,-5.35)),3)
	# Objetos bajos pegados al cerramiento, fuera del paso central.
	var corner=lot.to_global(Vector3(-7.05,0,-3.8))
	var angle=lot.rotation.y
	if military:
		field.put("fuel",corner,angle+0.28,Vector3.ONE*1.28,true)
		field.put("box",corner+Vector3(0,0,0.68),angle-0.15,Vector3.ONE,true)
	else:
		var group=posmod(roundi(at.x*7+at.z*11),5)
		var props=[["bag","bag"],["drum","fuel"],["tyre","tyre"],["box","bag"],["stump","log"]][group]
		for j in 2:
			var offset=Vector3(0,0,0.85*j).rotated(Vector3.UP,angle)
			var size=0.62 if props[j]=="log" else 0.93+0.14*j
			field.put(props[j],corner+offset,angle+group*0.42-j*0.6,Vector3.ONE*size,true)
		field.verge(corner+Vector3(0.35,0,0.35),3)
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
	light.light_color=Color("ffd3a2")
	light.light_energy=1.18
	light.omni_range=5.4
	room.add_child(light)



func roadside(game):
	terrain_game=game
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

# Una sola malla de hierba por celda, con semilla estable al volver de otro sector.
const CELL = 32
var terrain_game
var patches = {}
var previous = Vector2i(-100,-100)

func refresh_ground(pos):
	var here=Vector2i(floori(pos.x/CELL),floori(pos.z/CELL))
	if here==previous: return
	previous=here
	for key in patches.keys():
		if abs(key.x-here.x)>2 or abs(key.y-here.y)>2:
			patches[key].queue_free()
			patches.erase(key)
	for x in range(here.x-2,here.x+3):
		for z in range(here.y-2,here.y+3):
			var key=Vector2i(x,z)
			if not patches.has(key):
				patches[key]=ground_cell(key)

func ground_cell(key):
	var game=terrain_game
	var origin=Vector2(key)*CELL
	var bounds=Rect2(origin,Vector2.ONE*CELL).grow(6)
	var nearby=[]
	for rect in game.regions.reserved:
		if bounds.intersects(rect): nearby.append(rect)
	var paths=[]
	for link in game.links:
		if bounds.intersects(Rect2(link[0],link[1]-link[0]).abs(),true): paths.append(link)
	var layer=preload("res://terrain.gd").new()
	layer.compact=true
	layer.material=game.streets.material
	layer.rng.seed=154873+key.x*7919+key.y
	var group=Node3D.new()
	add_child(group)
	var rng=layer.rng
	var scale_px=game.mask.get_width()/8000.0
	var plants={}
	var gardens=[]
	for garden in game.regions.gardens:
		if bounds.intersects(Rect2(garden[0]-Vector2(76,53),Vector2(152,106))):
			gardens.append(garden)
	for i in 172:
		var p=origin+Vector2(rng.randf(),rng.randf())*CELL
		var shore=game.island.shore_distance(p.x,p.y)
		if shore<0.9: continue
		var pixel=Vector2i(p*scale_px)
		if not Rect2i(Vector2i.ZERO,game.mask.get_size()).has_point(pixel): continue
		if game.mask.get_pixelv(pixel).v>0.01: continue
		var skip=false
		for rect in nearby:
			if rect.has_point(p):
				skip=true
				break
		if skip:
			# Recuperar solo franjas verdes, sin abrir las reservas de otros destinos.
			for garden in gardens:
				var d=p-garden[0]
				if absf(d.x)>43: continue
				var row=absf(fposmod(d.x,18.)-9.)<1.18
				var yard=d.y>30.5 and d.y<(51 if garden[1] else 44)
				var alley=row and (absf(d.y-22)<4 or (absf(d.y)<4 and absf(d.x-(garden[2] if garden[1] else 0))>10))
				if yard or alley:
					skip=false
					break
		if skip: continue
		for link in paths:
			if Geometry2D.get_closest_point_to_segment(p,link[0],link[1]).distance_squared_to(p)<25:
				skip=true
				break
		if skip: continue
		var base=game.flat(p)
		if shore<13:
			if i%3==0:
				for j in 5:
					var stone=MeshInstance3D.new()
					stone.mesh=field.meshes["stone"+str(rng.randi_range(0,5))]
					var width=rng.randf_range(.43,1.48) if j==0 else rng.randf_range(.09,.48)
					var box=stone.mesh.get_aabb()
					stone.scale=Vector3(width,width*rng.randf_range(.26,.61),width*.74)/box.size
					stone.rotation.y=rng.randf_range(0,TAU)
					var center=p+Vector2(rng.randfn()*.62,rng.randfn()*.49)
					var pixel_center=Vector2i(center*scale_px)
					var blocked=game.island.shore_distance(center.x,center.y)<width*.6
					blocked=blocked or not Rect2i(Vector2i.ZERO,game.mask.get_size()).has_point(pixel_center) or game.mask.get_pixelv(pixel_center).v>.01
					for link in paths:
						if Geometry2D.get_closest_point_to_segment(center,link[0],link[1]).distance_squared_to(center)<25: blocked=true
					if blocked:
						stone.free()
						continue
					stone.position=game.flat(center)-Vector3.UP*.025-stone.basis*box.get_center()
					group.add_child(stone)
			if shore<3.5: continue
			if shore<8 and rng.randf()<.67:
				var reed="nettle"+str(rng.randi_range(0,5))
				if not plants.has(reed): plants[reed]=[]
				for j in 6:
					var stem=base+Vector3(rng.randf_range(-.66,.66),0,rng.randf_range(-.62,.62))
					var size=rng.randf_range(1.35,2.17)
					plants[reed].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size,size*1.32,size)),stem))
		var lush=game.island.noise.get_noise_2dv(p*4.3)
		if shore>9 and rng.randf()<.19+lush*.34:
			var species=("fern"+str(rng.randi_range(0,3))) if i%2 else ("nettle"+str(rng.randi_range(0,5)))
			if not plants.has(species): plants[species]=[]
			for j in 4:
				var offset=Vector3(rng.randf_range(-.65,.65),0,rng.randf_range(-.65,.65))
				var height=rng.randf_range(.85,1.65) if i%2 else rng.randf_range(1.45,2.42)
				var rotation=Basis(Vector3.UP,rng.randf()*TAU)
				plants[species].append(Transform3D(rotation.scaled(Vector3.ONE*height),base+offset))
		var tone=Color("435c2a").lerp(Color("ab9658"),clampf(.37-lush*.63+rng.randf()*.24,0.,1.))
		for j in 9:
			var q=base+Vector3(rng.randfn()*0.45,0.012,rng.randfn()*0.38)
			layer._tuft(q,rng.randf_range(.15,.51),tone)
		if i%3==0: layer._fallen(base+Vector3.UP*0.018,7)
	game.arcenes.detail(game,key,plants,layer)
	for species in plants:
		game.island.vegetation.add_batch(group,field.meshes[species],plants[species])
	layer._commit()
	for mesh in layer.get_children():
		layer.remove_child(mesh)
		group.add_child(mesh)
	layer.free()
	return group
