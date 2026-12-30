extends Node
const Mercado=preload("res://bahia/mercados.gd")
const Localidad=preload("res://bahia/identidades.gd")
## Escenario compartido por el recorrido de arte y Survival local.
const ART := "res://models/bahia/sectores/"

var base_east=preload("res://bahia/base_militar.gd").new()
var base_gallery="--cuartel" in OS.get_cmdline_user_args()
var air=preload("res://bahia/aerodromo.gd").new()
var air_gallery="--aerodromo" in OS.get_cmdline_user_args()
var ports=preload("res://bahia/puertos.gd").new()
var port_gallery="--puertos" in OS.get_cmdline_user_args()
var riberas=preload("res://bahia/riberas.gd").new()
var bridges_gallery="--puentes" in OS.get_cmdline_user_args()
var senales=preload("res://bahia/senales.gd").new()
var sign_gallery="--carteles" in OS.get_cmdline_user_args()
var arcenes=preload("res://bahia/arcenes.gd").new()
var road_gallery="--arcenes" in OS.get_cmdline_user_args()
var regions=preload("res://bahia/comarcas.gd").new()
var streets=preload("res://bahia/calles.gd").new()
var art=preload("res://bahia/arte_alfa.gd").new()
var rail=preload("res://bahia/ferrocarril.gd").new()
var docks=[]
var atlas=preload("res://bahia/atlas.gd").new()
var overview=false
var barrios="--barrios" in OS.get_cmdline_user_args()
var streets_view=0
const TOUR=[21,22,23,24,25,26,27,28,29,42,51,52,53,54,55,56]
var circuit = "--comarcas" in OS.get_cmdline_user_args()
var gallery = "--galeria" in OS.get_cmdline_user_args()
const HOTKEYS=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_B]
var island = preload("res://bahia/isla.tscn").instantiate()
var actor
var body := CharacterBody3D.new()
var state := {"id":1,"bot":false,"infected":false,"angle":1.57,"armor":0,"weapon":"rifle","reload":0.0}
var starts := []
var tick := 0
var test := "--check" in OS.get_cmdline_user_args()
var integrated=false
@onready var root=get_tree().root

func quit(code=0):
	get_tree().quit(code)

func mount_survival(detail):
	integrated=true
	add_child(island)
	island.add_child(streets)
	island.set_process(false)
	island.set_process_unhandled_input(false)
	island.camera.current=false
	add_child(body)
	add_child(title)
	add_child(chart)
	title.hide()
	chart.hide()
	island.add_child(art)
	art.field.setup(art,clampi(detail,1,3))
	layout_map()
	for light in island.vegetation.get_children():
		if light is DirectionalLight3D: light.visible=false
	art.roadside(self)

func follow_player(point,camera):
	body.position=point
	var indoors=cutaway(point)
	island.vegetation.forest.locate(point,indoors)
	art.follow(point,camera)
	island.vegetation.update_view(point,camera)


func boot():
	if base_gallery or air_gallery or port_gallery or bridges_gallery or sign_gallery or road_gallery or barrios or circuit or gallery or OS.get_cmdline_user_args().has("--atlas") or OS.get_cmdline_user_args().has("--vista") or OS.get_cmdline_user_args().has("--foto"):
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
		root.content_scale_size=Vector2i(1440,810)
	root.add_child(island)
	island.add_child(streets)
	island.set_process(false)
	island.set_process_unhandled_input(false)
	island.camera.size = 35
	island.camera.far = 500
	root.add_child(body)
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.36
	shape.position.y = 0.65
	body.add_child(shape)
	actor = preload("res://survivor.gd").new()
	root.add_child(actor)
	actor.setup(state,true)
	island.add_child(art)
	art.field.setup(art,2)
	layout_map()
	art.setup(island)
	art.roadside(self)
	root.title = "Bahía del Vigía   |   WASD   ·   Mayús correr   ·   H entradas   ·   1–9, 0 y B sectores   ·   Tab isla   ·   M mapa   ·   Z/X zoom   ·   Esc salir"

func demo_tick(dt):
	if not body.is_inside_tree(): return false
	if Input.is_key_pressed(KEY_ESCAPE): return true
	for i in HOTKEYS.size():
		if Input.is_key_pressed(HOTKEYS[i]): visit(i)
	var pressed := Input.is_key_pressed(KEY_P)
	if pressed and not held:
		next = (next+1)%spawns.size()
		body.position = flat(spawns[next])
		title.text = "  Aparición %02d   ·   M mapa   ·   1–9, 0 y B sectores" % (next+1)
	held = pressed
	var browse=int(Input.is_key_pressed(KEY_K))-int(Input.is_key_pressed(KEY_J))
	if browse and not regions.held: visit_landmark(regions.selected+browse)
	regions.held=browse!=0
	var base_key=Input.is_key_pressed(KEY_L)
	if base_key and not base_east.held: visit_base()
	base_east.held=base_key
	var air_key=Input.is_key_pressed(KEY_F)
	if air_key and not air.held: visit_air()
	air.held=air_key
	var port_key=Input.is_key_pressed(KEY_N)
	if port_key and not ports.held: visit_port()
	ports.held=port_key
	var bridge_key=Input.is_key_pressed(KEY_V)
	if bridge_key and not riberas.held: visit_bridge()
	riberas.held=bridge_key
	var sign_key=Input.is_key_pressed(KEY_T)
	if sign_key and not senales.held: visit_sign()
	senales.held=sign_key
	var road_key=Input.is_key_pressed(KEY_R)
	if road_key and not arcenes.held: visit_road()
	arcenes.held=road_key
	var jump = Input.is_key_pressed(KEY_H)
	if jump and not key_held: inspect_room((room_index+1)%rooms.size())
	key_held = jump
	if Input.is_key_pressed(KEY_Z): zoom_out = 14
	if Input.is_key_pressed(KEY_X): zoom_out = 35
	if Input.is_key_pressed(KEY_G): zoom_out = 96
	overview=Input.is_key_pressed(KEY_TAB) or ("--atlas" in OS.get_cmdline_user_args() and tick>=3)
	if overview or Input.is_key_pressed(KEY_M) or ("--chart" in OS.get_cmdline_user_args() and tick==24):
		chart.visible = true
		if "--atlas" in OS.get_cmdline_user_args() and not RenderingServer.frame_post_draw.is_connected(save_sector):
			RenderingServer.frame_post_draw.connect(save_sector,CONNECT_ONE_SHOT)
		if "--chart" in OS.get_cmdline_user_args() and not RenderingServer.frame_post_draw.is_connected(photo): RenderingServer.frame_post_draw.connect(photo,CONNECT_ONE_SHOT)
		chart.queue_redraw()
		return false
	chart.visible = false
	var move := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized().rotated(-PI/4)
	if test: move = Vector2.ZERO
	var before := body.position
	body.velocity = Vector3(move.x,0,move.y)*(6.3 if Input.is_key_pressed(KEY_SHIFT) else 3.8)
	body.move_and_slide()
	var pos := body.position
	if island.shore_distance(pos.x,pos.z)<=0:
		var ray := PhysicsRayQueryParameters3D.create(pos+Vector3.UP*0.25,pos-Vector3.UP)
		ray.exclude = [body.get_rid()]
		if body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): body.position = before
	if move.length()>0: state.angle = move.angle()
	actor.position = body.position
	actor.pose(state,dt,before.distance_to(body.position)/dt,state.angle,0.)
	var indoors = cutaway(body.position)
	island.camera.size = lerpf(island.camera.size,12.0 if indoors else zoom_out,1-exp(-dt*7))
	island.center = body.position + Vector3.UP*0.8
	island.camera.position = island.center + Vector3.ONE*maxf(30.0,island.camera.size*.53)
	island.camera.look_at(island.center)
	art.follow(body.position,island.camera)
	if tick%12==0:
		island.vegetation.update_view(island.center,island.camera)
	tick+=1
	if tick==4 and (base_gallery or air_gallery or port_gallery or bridges_gallery or sign_gallery or road_gallery or barrios or circuit or gallery or "--vista" in OS.get_cmdline_user_args()):
		RenderingServer.frame_post_draw.connect(save_sector,CONNECT_ONE_SHOT)
	if tick>=3 and not RenderingServer.frame_post_draw.is_connected(photo) and "--foto" in OS.get_cmdline_user_args():
		RenderingServer.frame_post_draw.connect(photo,CONNECT_ONE_SHOT)
	if test and tick==5:
		for start in starts:
			var check = PhysicsShapeQueryParameters3D.new()
			check.shape = body.get_child(0).shape
			check.transform = Transform3D(Basis.IDENTITY,start+Vector3.UP*0.65)
			check.exclude = [body.get_rid()]
			if not body.get_world_3d().direct_space_state.intersect_shape(check).is_empty() or (start!=starts[10] and island.shore_distance(start.x,start.z)<1):
				push_error(str("Visita bloqueada ",start))
				valid = false
		var rooms_ok=verify_rooms()
		var map_ok=verify_map() and patios.verify(body) and arcenes.verify(self) and base_east.verify(self) and air.verify(self) and ports.verify(self) and riberas.verify(self) and senales.views.size()==16
		valid = rooms_ok and map_ok and valid and plots.size()==78+regions.build_count+air.HANGARS.size()+base_east.BUILDINGS and homes==242 and cache.size()==120+Mercado.MODELS.size()+patios.MODELS.size()+ports.MODELS.size()+air.MODELS.size()+base_east.MODELS.size()
		print("PASEO ",body.position," contact ",body.get_slide_collision_count())
		quit(0 if spawns.size()==16 and starts.size()==11 and valid else 1)
	return false


func photo():
	var img = root.get_texture().get_image()
	img.resize(960,540)
	img.save_png("user://BahiaInterior"+str(preview)+".png")
	if preview==ROOM_SHOTS.size()-1 or "--chart" in OS.get_cmdline_user_args(): quit()
	else:
		preview+=1
		show_room()
		tick = 0

var sites = ["Puerto Viejo","Santa Bruma","Ciudad","Paso Norte","Aeródromo","Base militar","Búnker","Cantera","Isla de Cuarentena","Astillero","Puente del valle"]
var anchors = [Vector2(1450,6850),Vector2(4050,7510),Vector2(1550,4050),Vector2(4200,4050),Vector2(1650,1750),Vector2(6550,1950),Vector2(4050,950)]
var zones = []
var spawns = []
var plots = []
var next = -1
var held = false
var valid = true
var mask: Image
var lodge = preload("res://lodge.gd").new()
var chart = Control.new()
var title = Label.new()
var roads = []
var links = []


func flat(v):
	return Vector3(v.x,0,v.y)

func visit(i):
	body.position = starts[i]
	zoom_out=26.0 if i in [7,9,10] else 18.0
	island.camera.size=zoom_out
	title.text = "  %s   ·   1–9, 0 y B sectores   ·   P aparición   ·   J/K lugares   ·   Tab isla   ·   M zonas   ·   Z/X zoom" % sites[i]

func clear_plot(v,margin):
	for x in [-margin,0,margin]:
		for z in [-margin,0,margin]:
			var a = v+Vector2(x,z)
			if island.shore_distance(a.x,a.y)<16 or island.vegetation.blocked(a,mask,[]): return false
	return true

func layout_map():
	compact_maps=RenderingServer.get_video_adapter_name().contains("Basic Render")
	mask = island.get_node("Relieve").mesh.surface_get_material(0).get_shader_parameter("routes").get_image()
	var routes = preload("res://bahia/rutas.gd")
	for path in routes.ROADS + routes.TRACKS:
		var curve = routes.curve(path)
		var line = PackedVector2Array()
		for j in range(0,int(curve.get_baked_length()),4): line.append(curve.sample_baked(j))
		roads.append(line)
	starts.clear()
	for i in 7:
		var military = i>=4
		var origin = anchors[i]
		var count = 0
		var entry = Vector2.INF
		var rows = [1,1,2,1,1,2,1][i]
		var cols = [4,5,6,3,3,4,2][i]
		for row in range(-rows,rows+1):
			if row==0: continue
			for col in range(-cols,cols+1):
				var v = origin+Vector2(col*18,sign(row)*(26+(abs(row)-1)*24))
				if not clear_plot(v,8): continue
				var face = -sign(row)
				var variant = (3 if count%2 else 7) if military else (count+i*3)%9
				house(v,face,variant,military,count,i)
				plots.append(v)
				var door = v+Vector2(0,face*10)
				if door.distance_to(origin)<entry.distance_to(origin) and island.shore_distance(door.x,door.y)>5: entry=door
				count+=1
		if count<3: valid=false
		starts.append(flat({1:Vector2(4104,7494),2:Vector2(1456,4011),5:Vector2(6554,1910)}.get(i,entry)))
		var radius = [92,106,132,77,86,110,63][i]
		zones.append({"name":sites[i],"x":origin.x,"z":origin.y,"radius_m":radius,"buildings":count})
		print(zones.back())
	rail.build(island)
	preload("res://bahia/destinos.gd").new().build(self)
	for i in [0,1]:
		for side in [-1,1]:
			var n = 0
			for d in range(155,465,12):
				var v = anchors[i]+Vector2(side*d,55 if n%2 else -55)
				if not clear_plot(v,2): continue
				var ok = true
				for s in spawns:
					if v.distance_to(s)<55: ok=false
				for zone in zones:
					if v.distance_to(Vector2(zone.x,zone.z))<zone.radius_m+45: ok=false
				if ok:
					spawns.append(v)
					n+=1
				if n==4: break
	regions.build(self)
	arcenes.build(self)
	riberas.build(self)
	streets.join_tiles()
	print("SPAWNS ",spawns.size()," LOTS ",plots.size())
	if test:
		for path in DirAccess.get_files_at(ART):
			if path.ends_with(".glb") and not cache.has(path.get_basename()): print("Sin usar ", path)
	print("MODELS ",cache.size()," · Fachadas PBR ",facades.finishes.size())
	var data = {"landmarks":regions.stops,"lots":placed,"zones":zones,"player_spawns":[],"footprints":[]}
	for v in spawns: data.player_spawns.append([v.x,v.y])
	for v in plots: data.footprints.append([v.x,v.y])
	if valid and spawns.size()==16 and not test and not integrated:
		var file = FileAccess.open("user://Bahia.json",FileAccess.WRITE)
		if file: file.store_string(JSON.stringify(data,"  "))
	if integrated: return
	root.add_child(title)
	title.add_theme_constant_override("outline_size",6)
	root.add_child(chart)
	chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chart.draw.connect(draw_chart)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sector="): preview = clampi(int(arg.get_slice("=",1)),1,11)-1
	var point=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--parada="): point=int(arg.get_slice("=",1))-1
	if circuit: point=maxi(0,point)
	if base_gallery or "--base-este" in OS.get_cmdline_user_args():
		visit_base()
	elif air_gallery or "--pista" in OS.get_cmdline_user_args():
		visit_air()
	elif port_gallery or "--puerto" in OS.get_cmdline_user_args():
		visit_port()
	elif bridges_gallery or "--puente" in OS.get_cmdline_user_args():
		visit_bridge()
	elif sign_gallery or "--cartel" in OS.get_cmdline_user_args():
		visit_sign()
	elif road_gallery or "--arcen" in OS.get_cmdline_user_args():
		visit_road()
	elif barrios:
		street_camera()
	elif point>=0:
		visit_landmark(point)
		preview=point+11
	elif gallery:
		preview=0
		visit(0)
	elif "--foto" in OS.get_cmdline_user_args():
		preview = 12 if "--tiendas" in OS.get_cmdline_user_args() else 0
		show_room()
	elif preview>=0:
		visit(preview)
	else:
		visit(0)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-33,-28,0)
	sun.light_energy = 1.32
	sun.light_color=Color("ffe6cd")
	sun.shadow_bias=.018
	sun.shadow_normal_bias=.62
	sun.light_angular_distance=.52
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 115
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	island.add_child(sun)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.08
	env.tonemap_white=4.0
	island.camera.environment = env

func prop(parent,key,pos,yaw=0.0):
	var mesh = load("res://models/"+key+".glb").instantiate()
	parent.add_child(mesh)
	mesh.position = pos
	mesh.rotation.y = yaw
	if art.materials.SURFACES.has(key):
		for part in mesh.find_children("*","MeshInstance3D",true,false):
			part.material_override=art.materials.finish(key)

func block(parent,pos,dimensions):
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = dimensions
	parent.add_child(shape)
	shape.position = pos+Vector3.UP

const SETS = [
	["abandoned-brick-house","cape-cod-house","beta","abandoned-warehouse-building","blue-seaside-cottage","burnt-house","brick-bungalow-house","beta","abandoned-cabin"],
	["blue-seaside-cottage","english-stone-cottage","cape-cod-house","beta","abandoned-house","gambrel-barn-shed","european-house"],
	["brick-apartment-building","abandoned-brick-house","beta","soviet-panel-apartment-block","european-house","abandoned-warehouse-building","brick-bungalow-house","abandoned-house"],
	["abandoned-cabin","brick-bungalow-house","beta","gambrel-barn-shed"],
	["aircraft-hangar","military-transport-helicopter","military-checkpoint","quonset-hut-garage","military-barracks-building","aircraft-hangar","army-cargo-truck","metal-water-tower"],
	["military-barracks-building","armored-personnel-carrier","military-checkpoint","quonset-hut-garage","military-barracks-building","army-cargo-truck","metal-water-tower","military-utility-4x4","concrete-bunker","military-transport-helicopter","military-barracks-building","military-checkpoint","armored-personnel-carrier","military-barracks-building","quonset-hut-garage","army-cargo-truck","military-utility-4x4","concrete-bunker"],
	["concrete-bunker","military-checkpoint","armored-personnel-carrier","concrete-bunker","quonset-hut-garage"]
]
var patios=preload("res://bahia/patios.gd").new()
# En renderizado por software no conservar mapas 2K para objetos diminutos.
var compact_maps=false
func compact_texture(tex):
	if tex==null or tex.get_width()<=1024: return tex
	var img=tex.get_image()
	if img==null or img.is_empty(): return tex
	if img.has_mipmaps():
		var offset=img.get_mipmap_offset(1)
		img=Image.create_from_data(img.get_width()/2,maxi(1,img.get_height()/2),true,img.get_format(),img.get_data().slice(offset))
	else:
		if img.is_compressed() and img.decompress()!=OK: return tex
		img.resize(img.get_width()/2,maxi(1,img.get_height()/2))
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

var cache = {}
var facades=preload("res://bahia/fachadas.gd").new()
var placed = []
var preview = -1
func asset(lot,key,at,span,yaw=0.0,solid=true):
	var building=Localidad.EXTRA.has(key) or regions.Avenues.SHOPS.has(key) or regions.BUILDINGS.has(key) or key not in OPEN_AIR and key in SETS[0]+SETS[1]+SETS[2]+SETS[3]+SETS[4]+SETS[5]+SETS[6]
	if not cache.has(key):
		var packed = load(ART+key+".glb") as PackedScene
		if not packed:
			valid = false
			push_error("Falta el modelo "+key)
			return
		var source = packed.instantiate()
		var parts = source.find_children("*","MeshInstance3D",true,false)
		if parts.size()!=1:
			source.free()
			valid = false
			push_error("Se esperaba una sola malla en "+key)
			return
		cache[key] = parts[0].mesh
		source.free()
	if not cache[key].has_meta("tuned"):
		for i in cache[key].get_surface_count():
			var surface = cache[key].surface_get_material(i)
			if surface is StandardMaterial3D:
				if compact_maps:
					var scaled={}
					for slot in ["albedo_texture","roughness_texture","normal_texture","metallic_texture","ao_texture"]:
						var tex=surface.get(slot)
						if tex==null: continue
						if not scaled.has(tex): scaled[tex]=compact_texture(tex)
						surface.set(slot,scaled[tex])
				surface.albedo_color = Color("a0a296") if key in ["sandbag-wall-barricade","military-checkpoint","quonset-hut-garage","military-utility-4x4","brick-bungalow-house"] else Color("cecbc4")
				if key in ["double-bed-with-headboard","bedroom-wardrobe","wooden-workbench","distressed-wooden-shelf"]:
					surface.albedo_color = Color("867766") if key=="bedroom-wardrobe" else Color("879192")
				if key in ["white-top-freezer-refrigerator","white-electric-range-stove","white-porcelain-toilet","pedestal-bathroom-sink","clawfoot-bathtub","glass-shower-cabin","stainless-steel-kitchen-sink"]:
					surface.albedo_color=Color("898d8f")
				surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				surface.metallic = 0.13
				surface.metallic_specular = 0.18
				if key in air.MODELS+base_east.MODELS:
					surface.albedo_color=Color("aba598")
					surface.normal_scale=1.07
					surface.metallic=.32
					surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					facades.finish(key,surface)
				elif key in ports.MODELS:
					surface.albedo_color=Color("92877b") if key in [ports.TUG,ports.STEEL,ports.CRANE] else Color("c2bdae")
					surface.normal_scale=1.12
					surface.metallic=.41 if key in [ports.STEEL,ports.CRANE,ports.BOLLARD,ports.TUG] else .06
					surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				elif key in patios.MODELS:
					surface.albedo_color=Color("b2aea2") if key==patios.WHITE else Color("d7d2c6")
					surface.metallic=.46 if key in [patios.CART,patios.CAN] else .01
					surface.normal_scale=1.04
					surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				elif key in Mercado.MODELS:
					surface.albedo_color=Color("e1d7c6") if key in [Mercado.CRATE,Mercado.STALL] else Color("dadcd5")
					surface.normal_scale=.92
					surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					surface.metallic=.56 if key==Mercado.CART else .02
					surface.metallic_specular=.34 if key==Mercado.CART else .16
				elif building: facades.finish(key,surface)
				elif lot is StaticBody3D and lot.has_meta("interior"):
					surface.metallic=0.035
					surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				else: surface.roughness_texture = null
				surface.roughness = .61 if key==Mercado.CART else .84
				if key=="glass-shower-cabin":
					surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					surface.albedo_color = Color(0.53,0.69,0.74,0.46)
					surface.roughness = 0.27
					surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		cache[key].set_meta("tuned",true)
	var obj = MeshInstance3D.new()
	obj.mesh = cache[key]
	var bounds = obj.get_aabb()
	var factor = span/maxf(bounds.size.x,bounds.size.z)
	var size = bounds.size*factor
	obj.scale = Vector3.ONE*factor
	obj.rotation.y = yaw
	var mid = bounds.get_center()
	mid.y = bounds.position.y
	obj.position = at - obj.basis*mid - Vector3.UP*0.035
	lot.add_child(obj)
	if key in air.MODELS+base_east.MODELS and facades.finishes.has(key): obj.material_override=facades.finishes[key]
	if key in ["wooden-garden-gazebo",Mercado.TENT,Mercado.SHADE]:
		regions.avenues.plazas.shelters.append([obj,lot.to_global(at),size])
	if building:
		facades.dress(self,obj,key,size,mid)
		furnish(lot,obj,"clinic" if key=="abandoned-hospital-building" else key,at,clampf(size.x*0.93,6.7,13.7),clampf(size.z*0.93,5.8,11.4))
		return
	if lot.has_meta("interior") and at.y<.2:
		var shadow=art.materials.shadow(lot,at-Vector3.UP*.044,size.x*1.47+.12,size.z*1.52+.12,.6)
		shadow.rotation.y=yaw
	if solid:
		var box = BoxShape3D.new()
		box.size = Vector3(size.x*0.91,size.y,size.z*0.91)
		var collider = CollisionShape3D.new()
		collider.shape = box
		collider.position = at + Vector3.UP*size.y/2
		collider.rotation.y = yaw
		lot.add_child(collider)
	return at.y+size.y-.035

func house(v,face,idx,military,count,sector,custom="",paired=false,turn=0):
	var lot = StaticBody3D.new()
	island.add_child(lot)
	lot.position = flat(v)
	lot.rotation.y = turn*PI*.5 if turn else (PI if face<0 else 0)
	var catalog = SETS[sector] if sector<7 else [["abandoned-warehouse-building"],["beta"],["quonset-hut-garage"]][sector-7]
	var key = catalog[count%catalog.size()] if custom.is_empty() else custom
	art.dress(lot,key,count,military)
	placed.append({"model":key,"x":v.x,"z":v.y,"yaw":lot.rotation.y})
	if military:
		yard(lot,Vector3.ZERO,Vector2(18,13),true)
		yard(lot,Vector3(0,0,8),Vector2(20,5),true)
	else:
		if not turn: streets.pavement(lot,count,paired)
		if custom.is_empty() and sector<4: regions.avenues.frontage(self,lot,count,sector)
		if key=="beta":
			prop(lot,"cone",Vector3(3.8,0,3.47))
			prop(lot,"cone",Vector3(4.58,0,3.62))
			var signboard=Label3D.new()
			signboard.text=sites[sector].to_upper()
			signboard.font_size=56
			signboard.pixel_size=0.0045
			signboard.modulate=Color("f4dfb3")
			signboard.position=Vector3(0,2.55,3.28)
			lot.set_meta("sign",signboard)
			lot.add_child(signboard)
	if military:
		var span = {"army-cargo-truck":7.2,"military-utility-4x4":4.6,"armored-personnel-carrier":6.6,"metal-water-tower":5.2,"military-barracks-building":14.2,"concrete-bunker":13.5,"military-transport-helicopter":12.5}.get(key,11.8)
		var yaw = 0.0
		if key in ["army-cargo-truck","military-utility-4x4","armored-personnel-carrier"]: yaw=0.34
		asset(lot,key,Vector3.ZERO,span,yaw)
		for x in [-5.5,0,5.5]:
			prop(lot,"fence",Vector3(x,0,-7))
		block(lot,Vector3(0,0,-7),Vector3(16.5,2,0.4))
		if count%2==0 or sector==6:
			asset(lot,"sandbag-wall-barricade",Vector3(-5,0,7),3.7,-0.14)
		else:
			prop(lot,"barrier",Vector3(4,0,7))
			block(lot,Vector3(4,0,7),Vector3(5.5,2,0.55))
		if span<9:
			prop(lot,"crate",Vector3(6,0,2))
			block(lot,Vector3(6,0,2),Vector3(2.2,2,1.4))
			asset(lot,"sandbag-wall-barricade",Vector3(-6,0,0),3.2,PI/2)
		return
	var forest = island.vegetation.forest
	if count%3!=0:
		forest.plant(lot,Vector3(6.8,0,-4.2),count%2,0.60+0.09*(count%4),count*1.7)
	if not turn and (paired or sector<4 and custom.is_empty()):
		patios.build(self,lot,key)
	else:
		for j in 5:
			forest.plant(lot,Vector3(7.4,0,-1.6+j*1.12),j%2,0.11+0.035*((j+count)%3),j*3.7)
	if count%3!=1:
		prop(lot,"fence",Vector3(-7.7,0,1),PI/2)
		block(lot,Vector3(-7.7,0,1),Vector3(0.35,2,5.5))
	if count%2==0:
		prop(lot,"barrel",Vector3(6,0,4.5))
		block(lot,Vector3(6,0,4.5),Vector3(1.1,2,1.1))
	if key!="beta":
		var span = {"mountain-chalet":9.7,"red-brick-cottage":9.2,"craftsman-bungalow-house":9.4,"german-half-timbered-house":8.2,"soviet-panel-apartment-block":10.7,"brick-apartment-building":11.6,"gambrel-barn-shed":6.3,"abandoned-cabin":7.7,"abandoned-warehouse-building":10.5}.get(key,8.2+0.42*(count%4))
		asset(lot,key,Vector3(0,0,-0.7),span,PI if face<0 and key in ["english-stone-cottage","cape-cod-house","blue-seaside-cottage","brick-bungalow-house"] else 0.0)
		if count%3==0 and span<9.5:
			prop(lot,"wagon",Vector3(-6,0,0))
			block(lot,Vector3(-6,0,0),Vector3(2.1,2,4.3))
		return
	var exterior = Node3D.new()
	lot.add_child(exterior)
	furnish(lot,exterior,"clinic" if sector==8 else key,Vector3.ZERO,8,6)
	var roof = Node3D.new()
	exterior.add_child(roof)
	lodge.install(idx,roof,exterior,Vector3.ZERO)
	facades.trim(self,exterior,idx)
	prop(exterior,"gateway",Vector3(0,0,3))
	for wall in [["back",0,-3,8.3,0.3],["wing",-4,0,0.3,6],["porch",-2.6,3,2.8,0.3],["porch",2.6,3,2.8,0.3],["service",4,-2,0.3,2],["service",4,2,0.3,2]]:
		var loc = Vector3(wall[1],0,wall[2])
		prop(exterior,wall[0],loc,PI/2 if wall[3]<wall[4] else 0)
	if count%3==0:
		prop(lot,"rover" if military else "wagon",Vector3(-6,0,0))
		block(lot,Vector3(-6,0,0),Vector3(2.1,2,4.3))

func draw_chart():
	if overview:
		atlas.draw(self)
		return
	var scale = minf(chart.size.x,chart.size.y)/370
	var center = Vector2(body.position.x,body.position.z)
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color(0.04,0.12,0.15,0.97))
	chart.draw_set_transform(chart.size/2-center*scale,0,Vector2.ONE*scale)
	chart.draw_polyline(rail.line,Color("f0b04e"),3)
	for line in roads: chart.draw_polyline(line,Color("a7a99e"),5)
	for z in zones:
		var c = Vector2(z.x,z.z)
		chart.draw_circle(c,z.radius_m,Color(1,0.2,0.15,0.23))
		chart.draw_arc(c,z.radius_m,0,TAU,96,Color.CORAL,1)
	for v in plots: chart.draw_rect(Rect2(v-Vector2(4,3),Vector2(8,6)),Color.WHEAT)
	for stop in regions.stops: chart.draw_circle(Vector2(stop.x,stop.z),3,Color.GOLD)
	for v in spawns: chart.draw_circle(v,3,Color.AQUAMARINE)
	chart.draw_circle(center,1.8,Color.WHITE)
	chart.draw_set_transform(Vector2.ZERO)
	chart.draw_string(ThemeDB.fallback_font,Vector2(20,32),"N ↑     ROJO  infectados      VERDE  aparición      BLANCO  tú      |      Esquema local de rutas y edificios")


var ground_materials = {}
func yard(lot,pos,size,military):
	var ground = MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = size
	if not ground_materials.has(military):
		var mat = ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = """
shader_type spatial;
uniform sampler2D grain:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate:source_color,repeat_enable,filter_linear_mipmap;
uniform bool asphalt;
varying vec2 coord;
varying vec2 half_size;
void vertex(){
	coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	half_size=abs(VERTEX.xz);
}
void fragment(){
	vec2 local=(UV*2.-1.)*half_size;
	vec2 edge=half_size-abs(local);
	vec3 c=texture(grain,coord/5.).rgb;
	vec3 gravel=texture(aggregate,coord.yx/3.2).rgb;
	float patch=texture(aggregate,coord/14.).g;
	float erosion=clamp((patch-.28)*1.6+(gravel.r-.3)*.82,-.32,.5);
	float margin=min(edge.x,edge.y);
	ALPHA=smoothstep(-.06,.83,margin+erosion);
	float wheels=abs(abs(local.y+.08*sin(local.x*.54)+.17*erosion)-.86);
	float tracks=(1.-smoothstep(.10,.47,wheels))*(1.-smoothstep(3.4,4.6,half_size.y));
	vec3 base=mix(c*vec3(.62,.68,.72),gravel*.78,asphalt ? .08 : .42);
	float verge=1.-smoothstep(.1,1.14,margin+erosion);
	ALBEDO=mix(base,gravel*vec3(.44,.53,.29),verge*.55)*(1.+erosion*.48-tracks*.29);
	ROUGHNESS=clamp(.87+erosion*.19-tracks*.23,.48,.98);
	SPECULAR=.19;
}
"""
		mat.set_shader_parameter("grain",load("res://bahia/asphalt_02.jpg" if military else "res://bahia/gravel_road.jpg"))
		mat.set_shader_parameter("aggregate",preload("res://public/materials/mossy_rock_Diffuse.jpg"))
		mat.set_shader_parameter("asphalt",military)
		ground_materials[military]=mat
	ground.material_override=ground_materials[military]
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(ground)
	ground.position=pos+Vector3.UP*0.018


const ROOM_SHOTS=["abandoned-brick-house","european-house","brick-apartment-building","beta","clinic","old-stone-church","red-lighthouse","military-barracks-building","brick-train-station","red-wooden-barn","police-station-building","old-farmhouse","brick-bakery-shop","pharmacy-store-building","corner-cafe-building","hardware-store-building","convenience-store-building","bookstore-storefront"]
func show_room():
	var model=ROOM_SHOTS[preview]
	for item in rooms:
		if item.key==model:
			body.position = item.room.global_position
			island.camera.size = maxf(9.5,(item.x+item.z)*1.09+2.1)
			title.text = ["Puerto Viejo","Casa familiar","Apartamento","Casa original","Hospital","Iglesia","Faro","Cuartel","Estación","Granero","Comisaría","Casa rural","Panadería","Farmacia","Cafetería","Ferretería","Alimentación","Librería"][preview]
			return
var shops=preload("res://bahia/comercios.gd").new()
var locales=preload("res://bahia/locales.gd").new()
var rooms = []
var zoom_out = 18.0
var room_index = -1
var key_held = false
var finishes = {}
var box_meshes={}
const OPEN_AIR = ["army-cargo-truck","military-utility-4x4","armored-personnel-carrier","metal-water-tower","military-transport-helicopter"]

func panel(parent,pos,size,color,texture=""):
	var piece = MeshInstance3D.new()
	if not box_meshes.has(size):
		var shape=BoxMesh.new()
		shape.size=size
		box_meshes[size]=shape
	piece.mesh=box_meshes[size]
	var id = color+texture
	if not finishes.has(id):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		if texture!="":
			mat.albedo_texture = load("res://public/materials/"+texture+"_Diffuse.jpg")
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3.ONE*0.44
		finishes[id] = mat
	piece.material_override = finishes[id]
	parent.add_child(piece)
	piece.position = pos

func wall(room,x,z,w,d,tall,paint):
	var h = 1.66 if tall else 0.55
	panel(room,Vector3(x,h/2,z),Vector3(w,h,d),paint,"weathered_plank_siding")
	panel(room,Vector3(x,0.13,z),Vector3(w+0.04,0.14,d+0.04),"574834")
	panel(room,Vector3(x,h,z),Vector3(w+0.02,0.075,d+0.02),"51483c")
	block(room,Vector3(x,0,z),Vector3(w,2,d))

func furnish(lot,shell,key,center,w,d):
	var room = StaticBody3D.new()
	lot.add_child(room)
	room.position = center
	room.set_meta("interior",true)
	var x = w/2.0
	var z = d/2.0
	var forward = lot.basis.z.dot(Vector3(1,0,1))>0
	var right_facing=lot.basis.x.dot(Vector3(1,0,1))
	var utility = key in ["red-wooden-barn","abandoned-factory-building","abandoned-gas-station","quonset-hut-garage","aircraft-hangar","abandoned-warehouse-building","gambrel-barn-shed"]
	var military = key in ["airport-control-tower","police-station-building","military-barracks-building","military-checkpoint","concrete-bunker"]
	var paint = "97a493" if military else ("b4b8b6" if utility else ["c9c4ab","a4bdb9","ccb091","abb297","bba59e"][rooms.size()%5])
	var opening = 1.2 if utility else 0.97
	panel(room,Vector3(0,0.015,0),Vector3(w,0.07,d),"babbbb" if military or utility else "e4bf95","worn_asphalt" if military or utility else "wood_planks_dirt")
	wall(room,0,-z,w+0.2,0.18,forward,paint)
	for sign_x in [-1,1]:
		wall(room,sign_x*x,0,0.18,d,sign_x*right_facing<0,paint)
		wall(room,sign_x*(x+opening)/2,z,x-opening,0.18,not forward,paint)
		panel(lot,center+Vector3(sign_x*opening,0.13,z+0.55),Vector3(0.13,0.2,1.1),"dfa858")
	panel(lot,center+Vector3(0,0.04,z+0.55),Vector3(opening*2,0.08,1.1),"795e44","wood_planks_dirt")
	if key!="concrete-bunker":
		var edge = -1 if right_facing>0 else 1
		var glass_x = edge*(x-0.11)
		for offset in [-0.38,0.38]:
			panel(room,Vector3(glass_x,1.12,offset),Vector3(0.045,0.61,0.71),"749198")
		for rail in [-0.77,0,0.77]:
			panel(room,Vector3(glass_x,1.12,rail),Vector3(0.11,0.7,0.055),"4d4636")
		for level in [0.79,1.45]:
			panel(room,Vector3(glass_x,level,0),Vector3(0.14,0.065,1.6),"584d3e")
		if forward:
			panel(room,Vector3(0,1.09,-z+0.109),Vector3(1.34,0.76,0.05),"504338")
			panel(room,Vector3(0,1.09,-z+0.15),Vector3(1.19,0.63,0.04),"758c8e")
			panel(room,Vector3(0,1.09,-z+0.18),Vector3(0.045,0.66,0.045),"514839")
			panel(room,Vector3(0,0.72,-z+0.17),Vector3(1.45,0.065,0.21),"554539")
	if not shops.furnish(self,room,key,x,z,rooms.size()) and not locales.furnish(self,room,key,x,z,utility,military,rooms.size()):
		home(room,x,z,key)
	art.lamp(room)
	room.visible=false
	var door = room.to_global(Vector3(0,0,z+1.55))
	placed.back()["door"] = [door.x,door.z]
	# El rayo jugador–cámara avanza por igual en X, Y y Z.
	var height=shell.get_aabb().size.y*shell.scale.y if shell is MeshInstance3D else 4.0
	rooms.append({"room":room,"shell":shell,"height":height,"x":x,"z":z,"door":door,"key":key})

func cutaway(point):
	base_east.follow(point)
	regions.avenues.plazas.cutaway(point)
	var inside = false
	for item in rooms:
		var p = item.room.to_local(point)
		var delta = item.room.global_position-point
		var margin = 0.38 if item.room.visible else 0.12
		var within = abs(p.x)<=item.x+margin and abs(p.z)<=item.z+margin
		var approach = abs(p.x)<1.4 and p.z>0 and p.z<item.z+1.25
		var rotated=absf(item.room.global_basis.x.z)>.5
		var rx=item.z if rotated else item.x
		var rz=item.x if rotated else item.z
		var behind = maxf(delta.x-rx,delta.z-rz)<minf(delta.x+rx,delta.z+rz) and minf(delta.x+rx,delta.z+rz)>0 and maxf(delta.x-rx,delta.z-rz)<item.height-.25
		var reveal = within or approach or behind
		if item.room.visible!=reveal:
			item.room.visible=reveal
			item.shell.visible=not reveal
			var lot=item.room.get_parent()
			if lot.has_meta("sign"): lot.get_meta("sign").visible=not reveal
		if within or approach: inside = true
	return inside

func inspect_room(i):
	room_index = i
	body.position = rooms[i].door
	title.text = "  Acceso %d / %d   ·   H siguiente   ·   WASD caminar   ·   1–9, 0 y B sectores" % [i+1,rooms.size()]

func verify_rooms():
	var passed = 0
	for item in rooms:
		body.position = item.door
		var direction = -item.room.global_basis.z
		var step = direction*(item.z+1.55)
		var blocked = false
		for child in item.room.get_children():
			if child is CollisionShape3D and child.position.y!=1.0:
				var q = PhysicsShapeQueryParameters3D.new()
				q.shape = body.get_child(0).shape
				q.exclude = [body.get_rid()]
				q.transform = Transform3D(Basis.IDENTITY,Vector3(child.global_position.x,0.65,child.global_position.z))
				blocked = not body.get_world_3d().direct_space_state.intersect_shape(q).is_empty()
				if blocked: break
		var ok = body.move_and_collide(step)==null
		cutaway(body.position)
		ok = ok and blocked and item.room.visible and not item.shell.visible
		ok = ok and body.test_move(body.transform,direction*(item.z+1.0))
		if item.room.has_meta("targets"): ok = routes_home(item) and ok
		var exit_hit = body.move_and_collide(-step)
		ok = ok and exit_hit==null and body.position.distance_to(item.door)<0.04
		cutaway(Vector3.ZERO)
		ok = ok and item.shell.visible and not item.room.visible
		if ok: passed+=1
		else: push_error(str(item.key," ",item.door," at ",body.position))
	print("VIVIENDAS ",homes)
	print("INTERIORES ",passed," / ",rooms.size())
	return passed==376+air.HANGARS.size()+base_east.BUILDINGS and rooms.size()==66+regions.build_count+air.HANGARS.size()+base_east.BUILDINGS
var homes = 0
var finishes_pbr = {}
var maps = {}

func finish_mesh(parent,at,dimensions,style,tint,scale_m=2.4):
	var key = style+tint+str(scale_m)
	if not finishes_pbr.has(key):
		var mat = ORMMaterial3D.new()
		if not maps.has(style):
			maps[style] = {}
			for channel in ["Diffuse","nor_gl","arm"]:
				var texture = load(ART+style+"_"+channel+".jpg") as Texture2D
				if not texture: valid = false
				maps[style][channel] = texture
		mat.albedo_color = Color(tint)
		mat.albedo_texture = maps[style].Diffuse
		mat.orm_texture = maps[style].arm
		mat.normal_enabled = true
		mat.normal_texture = maps[style].nor_gl
		mat.normal_scale = .86
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE/scale_m
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		finishes_pbr[key] = mat
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = dimensions
	mesh.material_override = finishes_pbr[key]
	mesh.position = at
	parent.add_child(mesh)

func divider(room,cx,cz,width,depth,tint):
	finish_mesh(room,Vector3(cx,0.47,cz),Vector3(width,0.90,depth),"painted_plaster_wall",tint)
	panel(room,Vector3(cx,0.93,cz),Vector3(width+0.02,0.065,depth+0.02),"634f3e")
	panel(room,Vector3(cx,0.145,cz),Vector3(width+0.04,0.14,depth+0.04),"624735")
	block(room,Vector3(cx,0,cz),Vector3(width,2,depth))

func home(room,x,depth,key):
	var n = homes
	var style=posmod(roundi(room.global_position.x*31+room.global_position.z*13),997)
	homes+=1
	var side = -1 if n%2==0 else 1
	var rear = -1 if n%4<2 else 1
	var bath_end = -rear if n%6>=3 else rear
	var wet_side = -side
	var closed = n%3==1
	var hall = 0.68 if x<4 else 0.79
	var palette = ["a4bfb4","dfceac","98acbb","dab9a6","bac2a1","c3b1a2"][n%6]
	var worn = "abandoned" in key or key=="burnt-house"
	var timber = "old_wood_floor" if worn or style%4==1 else "herringbone_parquet"
	finish_mesh(room,Vector3(0,0.046,0),Vector3(x*2,0.042,depth*2),timber,"968575" if worn else ["b7a38a","b7aaa0","af9480","c0b597"][style%4],3.0)
	var zones_home = {"Dormitorio":[side,rear],"Baño":[wet_side,bath_end],"Cocina":[wet_side,-bath_end],"Sala":[side,-rear]}
	var targets = []
	var bed_shift = -rear*minf(maxf(depth-2.84,0),[0.58,-0.32,0.15,0.44][n%4] if depth>3.25 else 0.08)
	var bath_shift = bath_end*minf(maxf(depth-2.75,0),1.18 if n%3!=0 else 0.32)
	var cuts = {side:bed_shift,wet_side:bath_shift}
	for name in zones_home:
		var sx = zones_home[name][0]
		var sz = zones_home[name][1]
		var mx = sx*(hall+x)*0.5
		var split = cuts[sx]
		var z = depth-split*sz
		var mz = split+sz*z*0.5
		var fx = sx*(x-0.59)
		var fz = sz*(depth-0.58)
		var yaw = -sx*PI/2
		var path_x = hall+0.57
		if name=="Dormitorio" or name=="Baño" or (name=="Cocina" and closed):
			var segment = (z-1.18)/2.0
			for cz in [sz*segment/2,sz*(z-segment/2)]:
				divider(room,sx*hall,split+cz,0.135,segment,palette)
			panel(room,Vector3(sx*hall,0.08,mz),Vector3(0.19,0.025,1.18),"7a5a3f")
		if name=="Baño" or name=="Cocina":
			var tile = "blue_floor_tiles_01" if name=="Baño" or n%3==0 else "terracotta_floor_tiles"
			finish_mesh(room,Vector3(mx,0.067,mz),Vector3(x-hall,0.022,z),tile,"b5c7ca" if name=="Baño" else "c7b49c",1.75)
		match name:
			"Dormitorio":
				if x<3.6 or style%7==1:
					asset(room,"wooden-bunk-bed" if style%7==1 else "metal-bunk-bed",Vector3(sx*(x-0.83),0.115,split+sz*(z-1.28)),2.06,PI if sz>0 else 0.0)
				else:
					asset(room,["double-bed-with-headboard","wooden-platform-bed","upholstered-queen-bed"][style%3],Vector3(sx*(x-1.025),0.115,split+sz*(z-1.27)),2.0,PI if sz>0 else 0.0)
				if x>=3.98:
					var top=asset(room,"wooden-nightstand",Vector3(sx*(x-2.28),0.115,fz),0.51,PI if sz>0 else 0.0)
					asset(room,["bedside-table-lamp","vintage-wooden-radio","stack-of-books"][style%3],Vector3(sx*(x-2.28),top+.035,fz),0.29,yaw,false)
				if x>4.75:
					panel(room,Vector3(sx*2.05,0.082,mz),Vector3(1.43,0.02,2.03),"886552","cloth")
				if z>=3.7:
					asset(room,"bedroom-wardrobe",Vector3(sx*(x-1.0),0.115,split+sz*0.46),1.18,0 if sz>0 else PI)
			"Baño":
				if x>3.75:
					asset(room,"wicker-laundry-basket",Vector3(sx*(x-2.32),.115,sz*(depth-.45)),.48,0,false)
				if z>3.32 and n%3!=1:
					asset(room,"clawfoot-bathtub",Vector3(sx*(x-1.03),0.122,split+sz*(z-0.69)),1.67)
				else:
					asset(room,"glass-shower-cabin",Vector3(sx*(x-0.68),0.122,split+sz*(z-0.68)),0.95,yaw)
				asset(room,"white-porcelain-toilet",Vector3(fx,0.122,split+sz*0.52),0.72,yaw)
				var sink = "wooden-bathroom-vanity" if z>=3.3 and n%2 else "pedestal-bathroom-sink"
				asset(room,sink,Vector3(sx*(x-0.43),0.122,split+sz*(z-0.73)/2),0.85 if sink=="wooden-bathroom-vanity" else 0.57,yaw)
				if sx*room.global_basis.x.dot(Vector3(1,0,1))<0:
					var mirror_z=split+sz*(z-.73)/2
					panel(room,Vector3(sx*(x-.12),1.29,mirror_z),Vector3(.06,.62,.81),"574838")
					panel(room,Vector3(sx*(x-.16),1.29,mirror_z),Vector3(.025,.51,.69),"869fa4")
				if x>4.25:
					panel(room,Vector3(sx*(x-2.28),.42,split+sz*.26),Vector3(.65,.07,.39),"7b654b")
					asset(room,"folded-bath-towel",Vector3(sx*(x-2.28),.49,split+sz*.26),.32,.18,false)
			"Cocina":
				asset(room,"white-top-freezer-refrigerator",Vector3(fx,0.122,fz),0.79,yaw)
				asset(room,"kitchen-gas-stove" if n%3 else "white-electric-range-stove",Vector3(fx,0.122,split+sz*0.58),0.69,yaw)
				var length = z-1.98
				panel(room,Vector3(fx,0.44,mz),Vector3(0.69,0.74,length),"9c815d","wood_planks_dirt")
				block(room,Vector3(fx,0,mz),Vector3(0.69,2,length))
				panel(room,Vector3(fx,0.836,mz),Vector3(0.75,0.065,length+0.02),"bfb8a5")
				asset(room,"stainless-steel-kitchen-sink",Vector3(fx,0.9,mz),0.71,yaw,false)
				var drawers=maxi(1,floori(length/.49))
				for j in drawers:
					var dz=mz-length*.5+(j+.5)*length/drawers
					panel(room,Vector3(fx-sx*.35,.46,dz),Vector3(.04,.61,length/drawers-.025),["53665c","865944","b8aa88"][style%3])
					panel(room,Vector3(fx-sx*.39,.65,dz),Vector3(.04,.03,.21),"494641")
				if length>1.35:
					asset(room,["stovetop-tea-kettle","drip-coffee-maker","electric-toaster"][style%3],Vector3(fx,.904,mz+.51),.29,yaw,false)
					asset(room,"potted-basil-herb-plant",Vector3(fx,.904,mz-.52),.21,0,false)
				if x>4.7 and z>=3.4:
					asset(room,"dining-table-set",Vector3(sx*2.62,0.12,mz),1.52)
			"Sala":
				var rug = ["754135","39545b","987345","62566c","656942"][style%5]
				panel(room,Vector3(mx,0.078,mz),Vector3(x-hall-0.28,0.016,z-0.58),"ad9370","cloth")
				panel(room,Vector3(mx,0.09,mz),Vector3(x-hall-0.49,0.012,z-0.81),rug,"cloth")
				if n%4==1:
					# Mantener la silla interior fuera del paso del personaje.
					var width=minf(1.76,x-path_x-.66)
					asset(room,"dining-table-set",Vector3(sx*(x-.20-width*.5),0.14,mz),width)
				else:
					asset(room,["beige-three-seat-sofa","mid-century-modern-sofa","blue-velvet-sofa","black-leather-sofa"][style%4],Vector3(sx*(x-0.73),0.14,mz),2.08,yaw)
					if x>=3.9:
						var top=asset(room,"round-coffee-table" if style%2 else "wooden-coffee-table",Vector3(sx*(x-1.87),.14,mz),.83 if style%2 else 1.08,yaw)
						asset(room,"stack-of-books" if style%3 else "vintage-wooden-radio",Vector3(sx*(x-1.87),top+.035,mz),.32,yaw+.14,false)
				if z>3.65:
					var top=asset(room,"wooden-nightstand",Vector3(fx,.14,fz),.58,yaw)
					asset(room,"vintage-crt-television" if style%2 else "bedside-table-lamp",Vector3(fx,top+.035,fz),.51 if style%2 else .31,yaw,false)
				if z>3.25:
					asset(room,"potted-snake-plant",Vector3(sx*(x-.4),.13,split+sz*.38),.34,0,false)
		targets.append(Vector3(sx*path_x,0,mz))
	for sx in [-1,1]:
		divider(room,sx*(x+hall)*0.5,cuts[sx],x-hall,0.14,palette)
	room.set_meta("targets",targets)
	placed.back()["partition_z"] = [cuts[-1],cuts[1]]
	placed.back()["rooms"] = zones_home
	placed.back()["closed_kitchen"] = closed

func routes_home(item):
	var start = body.position
	for t in item.room.get_meta("targets"):
		var bend = item.room.to_global(Vector3(0,0,t.z))
		for dest in [bend,item.room.to_global(t),bend,start]:
			if body.move_and_collide(dest-body.position)!=null:
				push_error(str("Paso bloqueado ",item.key," ",t," ",item.room.to_local(body.position)))
				body.position = start
				return false
	return true

func visit_base():
	base_east.selected=(base_east.selected+1)%base_east.VIEWS.size()
	var view=base_east.VIEWS[base_east.selected]
	body.position=flat(base_east.CENTER+Vector2(view[1],view[2]))
	zoom_out=view[3]
	island.camera.size=zoom_out
	title.text="  %s   ·   L siguiente vista   ·   Z/X zoom" % view[0]

func visit_air():
	air.selected=(air.selected+1)%air.VIEWS.size()
	var view=air.VIEWS[air.selected]
	body.position=Vector3(view[1],0,view[2])
	zoom_out=view[3]
	island.camera.size=zoom_out
	title.text="  %s   ·   F siguiente vista   ·   Z/X zoom" % view[0]

func visit_port():
	ports.selected=(ports.selected+1)%ports.views.size()
	var view=ports.views[ports.selected]
	body.position=view[0]
	zoom_out=view[1]
	island.camera.size=zoom_out
	title.text="  %s   ·   N siguiente vista   ·   Z/X zoom" % ("Astillero" if ports.selected<4 else "Puerto Viejo")

func visit_bridge():
	riberas.selected=(riberas.selected+1)%riberas.views.size()
	body.position=riberas.views[riberas.selected]
	zoom_out=32.
	island.camera.size=zoom_out
	title.text="  Puente %d   ·   V siguiente acceso   ·   Z/X zoom" % (1+riberas.selected/2)

func visit_sign():
	if senales.views.is_empty(): return
	senales.selected=(senales.selected+1)%senales.views.size()
	var item=senales.views[senales.selected]
	body.position=item[0]
	zoom_out=16.
	island.camera.size=zoom_out
	title.text="  %s   ·   %d m   ·   T siguiente cruce   ·   Z/X zoom" % [item[1],item[2]]

func visit_road():
	if arcenes.views.is_empty(): return
	arcenes.selected=(arcenes.selected+1)%arcenes.views.size()
	var item=arcenes.views[arcenes.selected]
	body.position=flat(item[0])
	zoom_out=26. if item[1] else 21.
	island.camera.size=zoom_out
	title.text="  %s   ·   R siguiente tramo   ·   Z/X zoom" % ("Carretera" if item[1] else "Camino rural")

func save_sector():
	var image=root.get_texture().get_image()
	image.resize(1280,720,Image.INTERPOLATE_LANCZOS)
	if "--atlas" in OS.get_cmdline_user_args():
		quit(image.save_png("user://IslaGeneral.png"))
		return
	if base_gallery:
		var saved_base=image.save_png("user://Cuartel%d.png"%base_east.selected)
		if saved_base!=OK or base_east.selected+1==base_east.VIEWS.size(): quit(saved_base)
		else:
			visit_base()
			tick=0
		return
	if air_gallery:
		var saved_air=image.save_png("user://Pista%d.png"%air.selected)
		if saved_air!=OK or air.selected+1==air.VIEWS.size(): quit(saved_air)
		else:
			visit_air()
			tick=0
		return
	if port_gallery:
		var saved_port=image.save_png("user://Puerto%d.png"%ports.selected)
		if saved_port!=OK or ports.selected+1==ports.views.size(): quit(saved_port)
		else:
			visit_port()
			tick=0
		return
	if bridges_gallery:
		var saved_bridge=image.save_png("user://Ribera%d.png"%riberas.selected)
		if saved_bridge!=OK or riberas.selected+1==riberas.views.size(): quit(saved_bridge)
		else:
			visit_bridge()
			tick=0
		return
	if sign_gallery:
		var result_sign=image.save_png("user://Cruce%d.png"%senales.selected)
		if result_sign!=OK or senales.selected+1==senales.views.size(): quit(result_sign)
		else:
			visit_sign()
			tick=0
		return
	if road_gallery:
		var saved=image.save_png("user://Arcen%d.png"%arcenes.selected)
		if saved!=OK or arcenes.selected+1==arcenes.views.size(): quit(saved)
		else:
			visit_road()
			tick=0
		return
	if barrios:
		var error=image.save_png("user://Barrio%d.png"%TOUR[streets_view])
		streets_view+=1
		if error!=OK or streets_view==TOUR.size(): quit(error)
		else:
			street_camera()
			tick=0
		return
	var result=image.save_png("user://Destino%d.png"%preview)
	if circuit and result==OK and regions.selected+1<regions.stops.size():
		preview+=1
		visit_landmark(regions.selected+1)
		tick=0
	elif gallery and result==OK and preview+1<sites.size():
		preview+=1
		visit(preview)
		tick=0
	else:
		quit(result)

func verify_map():
	if not regions.avenues.plazas.verify(body): return false
	if regions.avenues.fronts.size()!=160 or not regions.avenues.verify(body): return false
	if regions.stops.size()!=regions.POINTS.size() or not regions.test_approaches(body,island): return false
	for stop in regions.stops:
		var shape=PhysicsShapeQueryParameters3D.new()
		shape.shape=body.get_child(0).shape
		shape.transform=Transform3D(Basis.IDENTITY,Vector3(stop.x,0.65,stop.z))
		shape.exclude=[body.get_rid()]
		if not body.get_world_3d().direct_space_state.intersect_shape(shape).is_empty() or island.shore_distance(stop.x,stop.z)<1:
			push_error("Acceso bloqueado "+stop.name)
			return false
	if zones.size()<11 or sites.size()!=starts.size(): return false
	for p in spawns:
		for zone in zones:
			if p.distance_to(Vector2(zone.x,zone.z))<zone.radius_m+45:
				push_error("Aparición cercana a "+zone.name)
				return false
	if rail.line.size()<5000 or rail.line[0].distance_to(rail.line[-1])>0.1 or docks.size()!=2:
		return false
	var space=body.get_world_3d().direct_space_state
	for dock in docks:
		for x in range(-8,34,2):
			var p=dock.to_global(Vector3(x,0,0))
			var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.2,p-Vector3.UP)
			if space.intersect_ray(ray).get("collider")!=dock: return false
		var first=dock.to_global(Vector3(-8,0,0))
		if body.test_move(Transform3D(Basis.IDENTITY,first),dock.global_basis.x*40):
			push_error("Paso bloqueado en el muelle")
			return false
	var bridge=starts[10]
	var down=PhysicsRayQueryParameters3D.create(bridge+Vector3.UP*0.3,bridge-Vector3.UP)
	print("Destinos ", starts.size(), " · Muelles ",docks.size()," · Vía ",rail.line.size())
	return not space.intersect_ray(down).is_empty()

func street_camera():
	var i=TOUR[streets_view]-1
	visit_landmark(i)
	if streets_view%3!=2:
		body.position.x+=regions.avenues.plazas.gap(i) if i<50 else 0
		body.position.z-=20
	zoom_out=[88.,28.,23.][streets_view%3]
	island.camera.size=zoom_out

func visit_landmark(index):
	regions.selected=posmod(index,regions.stops.size())
	var stop=regions.stops[regions.selected]
	body.position=Vector3(stop.x,0,stop.z)
	zoom_out={"guarnicion":62.0,"campo":95.0,"torre":48.0,"granja":40.0,"faro":56.0,"hospital":36.0,"iglesia":38.0,"pueblo":44.0,"avenida":33.0}.get(stop.kind,22.0)
	island.camera.size=zoom_out
	title.text="  %s   ·   %d/%d   ·   J/K anterior y siguiente   ·   Tab isla   ·   G barrio   ·   Z/X zoom" % [stop.name,regions.selected+1,regions.stops.size()]
