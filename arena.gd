extends Node3D

signal footfall(surface:String,running:bool,relative:Vector3)
signal danger(relative:Vector3)
var lodge=preload("res://lodge.gd").new()
var cars=preload("res://vehicle.gd").new()
var field=preload("res://field.gd").new()
var materials=preload("res://materials.gd").new()
var trees=preload("res://forest.gd").new()
var effects=preload("res://effects.gd").new()
var growl_time=1.45
var listener=Vector3.ZERO
var quality={"foliage":2,"lighting":2,"post":2}
var lens_mat:ShaderMaterial
var glow_material=ShaderMaterial.new()
var glow_quad=QuadMesh.new()

const World = preload("res://world.gd")
const Catalog = preload("res://item_catalog.gd")
const ItemArt = preload("res://item_presentation.gd")
const Terrain = preload("res://terrain.gd")
const Survivor = preload("res://survivor.gd")
const FNT = preload("res://public/BarlowCondensed-SemiBold.ttf")
const ANGLE = 37.0
const DIR = Vector3(0.56472,0.601815,0.56472)
var world = World.new()
var camera = Camera3D.new()
var zoom = 14.8
var smooth_zoom = 14.8
var actors = {}
var supplies = {}
var obscurers = []
var shots = {}
var pending_fire=[]
var online=false
var mats = {}
var shapes = {}
var sun = DirectionalLight3D.new()
var player_id
var rng = RandomNumberGenerator.new()
var focused = false

func _ready():
	trees.compact=quality.foliage==0
	rng.seed = 987
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom
	camera.near = 17
	camera.far = 81
	camera.rotation_degrees = Vector3(-ANGLE,45,0)
	add_child(camera)
	camera.current = true
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("918563")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c3d1dc")
	env.ambient_light_energy = .52
	if quality.lighting>0:
		var sky=Sky.new()
		var panorama=PanoramaSkyMaterial.new()
		panorama.panorama=load("res://public/materials/autumn_field.hdr")
		sky.sky_material=panorama
		env.sky=sky
		env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
		env.background_energy_multiplier=.63
	camera.environment = env
	if quality.post>0:
		var lens=MeshInstance3D.new()
		var quad=QuadMesh.new()
		quad.size=Vector2(2,2)
		lens_mat=ShaderMaterial.new()
		lens_mat.shader=preload("res://optics.gdshader")
		lens_mat.set_shader_parameter("level",quality.post)
		lens_mat.render_priority=-99
		quad.material=lens_mat
		lens.mesh=quad
		lens.position.z=-camera.near-1
		lens.extra_cull_margin=120
		lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera.add_child(lens)
	sun.rotation_degrees = Vector3(-37,-52,0)
	sun.light_color = Color("ffe0bf")
	sun.light_energy = 1.14
	sun.shadow_blur = 1.0
	sun.shadow_bias = .025
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 73
	add_child(sun)
	var surface=Terrain.new()
	surface.compact=quality.foliage<=1
	surface.rich=quality.foliage==3
	add_child(surface)
	add_child(effects)
	_setup_glow()
	_scenery()

func _mat(col:String,bright=false):
	var key=col+str(bright)
	if not mats.has(key):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(col)
		mat.roughness=1
		if bright: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[key]=mat
	return mats[key]

func _box(parent,p,s,col,bright=false):
	var node=MeshInstance3D.new()
	if not shapes.has(s):
		var cube=BoxMesh.new()
		cube.size=s
		shapes[s]=cube
	node.mesh=shapes[s]
	node.material_override=_mat(col,bright)
	node.position=p
	parent.add_child(node)
	return node

func _model(file:String,at:Vector3,tint="ffffff"):
	var model=load(file if file.begins_with("res://") else "res://models/"+file+".glb").instantiate()
	add_child(model)
	model.position=at
	var mat=materials.finish("salvage","dbd5c9") if file.get_file().begins_with("drop_") else materials.finish(file,tint)
	for child in model.find_children("*","MeshInstance3D",true,false):
		child.material_override=mat
	return model

func _setup_glow():
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float fall=max(0.,1.-length(UV-.5)*2.);
	float k=pow(fall,3.)*.46+pow(fall,14.)*.78;
	ALBEDO=vec3(1.,.56,.19);
	ALPHA=k;
}
"""
	glow_material.shader=shader
	glow_quad.size=Vector2.ONE*1.84
	glow_quad.material=glow_material

func _lantern(at:Vector3,lit=false):
	var obj=MeshInstance3D.new()
	obj.mesh=glow_quad
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	obj.position=at
	if lit and quality.lighting>=1:
		var lamp=OmniLight3D.new()
		lamp.omni_range=3.35
		lamp.light_color=Color("ffac51")
		lamp.light_energy=1.44 if quality.lighting==1 else 1.86
		lamp.omni_attenuation=1.43
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=56
		lamp.distance_fade_length=7
		lamp.position=at+Vector3(0,-.13,.19)
		add_child(lamp)

func _cabin_light(at:Vector3):
	var lamp=OmniLight3D.new()
	lamp.position=at+Vector3(-2.25,1.64,-1.8)
	lamp.light_color=Color("ffb36b")
	lamp.omni_range=3.6
	lamp.light_energy=1.32
	lamp.omni_attenuation=1.22
	add_child(lamp)
	var point=at+Vector3(-2.2,1.54,-2.37)
	_box(self,point,Vector3(.136,.281,.159),"ffba60",true)
	_lantern(point+Vector3(0,0,.12))

func _scenery():
	field.setup(self,quality.foliage)
	for house in world.houses:
		var at=Vector3(house.x,0,house.y)
		var idx=house.index
		var roof=Node3D.new()
		add_child(roof)
		roof.position=at
		lodge.install(idx,roof,self,at)
		field.dwelling(at,idx)
		obscurers.append([roof,4.65,8.12,true])
		materials.shadow(self,at,15.9,12.6,.92)
		_box(self,at+Vector3.UP*.065,Vector3(8.22,.13,6.3),"544836").material_override=materials.finish("floor")
		_model("interior",at)
		_model("gateway",at+Vector3(0,0,3))
		var sign=Label3D.new()
		sign.text=World.sites[idx][2].to_upper()
		sign.font=FNT
		sign.font_size=68
		sign.outline_size=0
		sign.modulate=Color("f8daa0")
		_box(self,at+Vector3(0,2.388,3.477),Vector3(3.18,.441,.279),"323029")
		_box(self,at+Vector3(0,2.388,3.621),Vector3(3.10,.392,.018),"243029")
		for side in [-1,1]:
			_box(self,at+Vector3(0,2.388+side*.2,3.633),Vector3(3.11,.02,.029),"b19d72")
		sign.position=at+Vector3(0,2.383,3.65)
		add_child(sign)
		sign.pixel_size=.0051
		_box(self,at+Vector3(4,2.46,0),Vector3(.36,.69,2.38),"45372b")
		for i in [-1,1]:
			_lantern(at+Vector3(i*1.282,1.98,3.527),i==1 or quality.lighting>=3)
		if quality.lighting>=2:
			_cabin_light(at)
		_model("cone",at+Vector3(3.8,0,3.47))
		_model("cone",at+Vector3(4.58,0,3.62)).rotation.z=.16
		for k in 3:
			var bush=at+Vector3(-3.77+k*.69,0,3.57+.26*sin(k*4))
			trees.plant(self,bush,k%2,rng.randf_range(.118,.207),rng.randf_range(0,6))
	for z in [53.0,95.0,9.0]:
		_powerline(z)
	var index=-1
	for ob in world.obstacles:
		var at=Vector3(ob.x,0,ob.y)
		if ob.type!="pine":
			materials.shadow(self,at,ob.w*1.65+1.47,ob.h*1.65+1.38,.65)
		match ob.type:
			"tower":
				var mast=Node3D.new()
				add_child(mast)
				mast.position=at
				obscurers.append([mast,1.32,13.8,false])
				for k in 7:
					var colour="ac442a" if k%2 else "d6cbb0"
					var high=k*1.5
					for u in [-.62,.62]:
						for v in [-.62,.62]:
							_box(mast,Vector3(u,high+.75,v),Vector3(.12,1.5,.12),colour)
						_box(mast,Vector3(u,high+.75,0),Vector3(.08,1.9,.08),colour).rotation.x=.69 if k%2 else -.69
						_box(mast,Vector3(0,high+.75,u),Vector3(.08,1.9,.08),colour).rotation.z=.69 if k%2 else -.69
					_box(mast,Vector3(0,high,0),Vector3(1.42,.09,1.42),"493f37")
				_box(mast,Vector3(0,10.51,0),Vector3(1.56,.14,1.56),"776959")
				_box(mast,Vector3(0,10.79,0),Vector3(.29,.42,.29),"ff3d19",true)
			"wall","fence":
				if ob.w>8:index+=1
				var length=maxf(ob.w,ob.h)
				var filename="fence" if ob.type=="fence" else ("back" if length>8 else ("wing" if length>4 else ("porch" if length>2.5 else "service")))
				var tint=["eee6d5","e2b693","cedde1","92a79c","c69a7d","d4d8c2","ffe8c7","b6bbb3","a69b82"][maxi(index,0)]
				var panel=_model(filename,at,tint)
				if ob.w<ob.h:panel.rotation.y=PI/2
				if filename=="fence":
					panel.scale.x=length/5.5
					for i in 5:
						var bush=at+(Vector3.BACK if ob.w<ob.h else Vector3.RIGHT)*rng.randf_range(-length*.52,length*.52)
						bush+=Vector3(rng.randf_range(-.48,.48),0,rng.randf_range(-.48,.48))
						var height=rng.randf_range(.108,.221)
						if i<[1,2,5,5][quality.foliage]:trees.plant(self,bush,i%3,height,i*4.09)
			"pine":
				_pine(at)
				field.woods(at)
			"rock":field.boulder(at)
			"barrier":
				field.concrete(at)
				for i in [-1,1]:_lantern(at+Vector3(i*2.37,1.1,.1))
			"crate":field.luggage(at,index)
			"barrel":
				field.put("drum",at,1.34*index,Vector3.ONE*1.37)
				field.verge(at+Vector3(.37,0,.18),3)
			"car":
				var rover=cars.make(index)
				add_child(rover)
				rover.position=at
				field.shoulder(at,index)
				_model("cone",at+Vector3(.55,0,2.53))
				for i in 2:
					var shrub=at+Vector3(1.17,0,-1.51+i*.41)
					trees.plant(self,shrub,i,.163+i*.071,i*2.51)
	for n in 158:
		var edge=rng.randf_range(-15,144)
		var offset=rng.randf_range(2,12)
		_pine([Vector3(edge,0,-offset),Vector3(edge,0,128+offset),Vector3(-offset,0,edge),Vector3(128+offset,0,edge)][n%4])

func _powerline(z):
	var previous=Vector3.ZERO
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [7,30,53,75,95,118]:
		var p=Vector3(x,0,z)
		_model("pole",p)
		_lantern(p+Vector3(0,3.86,1.22))
		if previous!=Vector3.ZERO:
			for k in [-1,0,1]:
				var last
				for i in 17:
					var u=i/16.0
					var pt=previous.lerp(p,u)+Vector3(0,6.29-.7*abs(k)-4*u*(1.-u)*(.81+.155*k),k*.8)
					if i:
						var v=Vector3.UP*.019
						for corner in [last-v,last+v,pt+v,last-v,pt+v,pt-v]:st.add_vertex(corner)
					last=pt
		previous=p
	var wire=MeshInstance3D.new()
	wire.mesh=st.commit()
	wire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=_mat("262621",true)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	wire.material_override=mat
	add_child(wire)

func _pine(at):
	var kind=rng.randi_range(0,9)
	var scale_factor=rng.randf_range(.77,1.32)
	trees.plant(self,at,0 if kind<6 else (1 if kind<9 else 2),scale_factor,rng.randf_range(0,TAU))
	materials.shadow(self,at,4.48*scale_factor,4.48*scale_factor,.69)

func surface_at(point:Vector3):
	for h in world.houses:
		if absf(h.x-point.x)<4 and absf(h.y-point.z)<3.14:return "wood"
	var road=minf(absf(point.x-64),absf(point.z-64))
	if road<2.9:return "asphalt"
	if road<3.96 or absf(absf(point.x-64)-42)<1.5 or absf(absf(point.z-64)-42)<1.5:return "gravel"
	return "grass"

func _contact(point:Vector3,running:bool,who:int):
	var delta=point-listener
	var home=who==player_id
	if not home and delta.length_squared()>169:return
	var surface=surface_at(point)
	if home:effects.step(point,surface,running)
	footfall.emit(surface,running,Vector3.ZERO if home else delta)

const Pickup=preload("res://loot_selector.gd")
var supply_walls:Array[AABB]=[]
var supply_bounds={}

func _supply(item, rank=0, lift=0.0):
	var node=Node3D.new()
	add_child(node)
	var at=Vector3(item.x,0,item.y)
	var inside=surface_at(at)=="wood"
	if inside:at.y=.13
	node.set_meta("stack_rank",rank)
	node.set_meta("lift",lift)
	node.position=at
	var art=ItemArt.item(item.type)
	var mesh=load(art.ground_model).instantiate()
	node.add_child(mesh)
	mesh.scale=Vector3.ONE*art.scale
	# Medir una sola vez en el espacio del pivote, antes del giro en el plano.
	var parts=mesh.find_children("*","MeshInstance3D",true,false)
	if mesh is MeshInstance3D:parts.append(mesh)
	if not supply_bounds.has(item.type):
		var merged=null
		for part in parts:
			var local=node.global_transform.affine_inverse()*part.global_transform
			var bounds=local*part.get_aabb()
			merged=bounds if merged==null else merged.merge(bounds)
		supply_bounds[item.type]=merged
	var box:AABB=supply_bounds[item.type]
	var center=box.get_center()
	mesh.position-=Vector3(center.x,box.position.y,center.z)
	# Apoyar el modelo en el anterior sin mover el punto de interacción.
	mesh.position.y += lift
	var turn=posmod(hash(Vector3i(roundi(item.x*100),roundi(item.y*100),item.type.hash())),1000)/999.-.5
	node.rotation.y=(.82 if item.type in ["rifle","shotgun"] else 0.)+turn*(.46 if inside else 1.14)+rank*0.26
	var tint="f5d5b3" if item.type=="shotgun" else "eff6ff" if item.type=="rifle" else "ffffff"
	for part in parts:part.material_override=materials.finish("salvage",tint)
	var shadow=materials.shadow(node,Vector3.ZERO,box.size.x*1.44,box.size.z*1.44,.48 if inside else .57)
	shadow.position.y=.005+lift
	var ptr=_box(node,Vector3(0,box.size.y+lift+.26,0),Vector3(.105,.105,.032),"ffad54",true)
	ptr.name="Acento"
	ptr.visible=false
	ptr.global_rotation_degrees=Vector3(-37,45,45)
	ptr.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func sync_items(state,me):
	var kept={}
	var origin=Vector2(me.x,me.y)
	if supply_walls.is_empty():
		for obstacle in world.obstacles:
			var extent=Vector3(obstacle.w,obstacle.h,1.)
			supply_walls.append(AABB(Vector3(obstacle.x,obstacle.y,0.)-extent*.5,extent))
	var walls=supply_walls
	var chosen=Pickup.choose(origin,state.loot,0.,walls) if me.get("alive",true) else {}
	var stacks={}
	for item in state.loot:
		var point=Vector2(item.x,item.y)
		if not stacks.has(point): stacks[point]=[]
		stacks[point].append(item)
	for stack in stacks.values():
		if stack.size()>1:
			stack.sort_custom(func(a,b): return a.item_id>b.item_id)
	for stack in stacks.values():
		_sync_stack(stack,kept,origin,walls,chosen)
	for k in supplies.keys():
		if not kept.has(k):
			supplies[k].queue_free()
			supplies.erase(k)


func _sync_stack(stack,kept,origin,walls,chosen):
	var lift=0.0
	for rank in stack.size():
		var i=stack[rank]
		if absf(i.x-origin.x)>26 or absf(i.y-origin.y)>26: continue
		if not Catalog.is_ground(i.type):continue
		if not Pickup._clear(origin,Vector2(i.x,i.y),walls):continue
		var k=i.item_id
		if supplies.has(k):
			var at = supplies[k].position
			if Vector2(at.x,at.z) != Vector2(i.x,i.y) or supplies[k].get_meta("stack_rank") != rank or supplies[k].get_meta("lift") != lift:
				# Si se perdió el cuadro de retirada, recalcular apoyo y sombra.
				supplies[k].visible = false
				supplies[k].queue_free()
				supplies.erase(k)
		if not supplies.has(k): supplies[k]=_supply(i,rank,lift)
		lift+=supply_bounds[i.type].size.y
		supplies[k].get_node("Acento").visible=is_same(i,chosen)
		kept[k]=true

func tracer(e):
	pending_fire.append(e)

func aim_at(cursor:Vector2,me:Dictionary)->float:
	var origin=camera.project_ray_origin(cursor)
	var ray=camera.project_ray_normal(cursor)
	var dest=origin+ray*((1.16-origin.y)/ray.y)
	var pos=actors[player_id].position if actors.has(player_id) else Vector3(me.x,0,me.y)
	return atan2(dest.z-pos.z,dest.x-pos.x)

func render(state:Dictionary,me:Dictionary,dt:float,aim:float):
	player_id=me.id
	var localpos=Vector3(me.x,0,me.y)
	listener=localpos
	growl_time-=dt
	var closest=Vector3.ONE*100
	var remaining=actors.keys()
	for p in state.players:
		var id=p.id
		var pos=Vector3(p.x,0,p.y)
		if pos.distance_squared_to(localpos)>740:continue
		if surface_at(pos)=="wood":pos.y=.139
		if p.alive and p.infected and pos.distance_squared_to(localpos)<closest.length_squared():closest=pos-localpos
		remaining.erase(id)
		if not actors.has(id):
			var actor=Survivor.new()
			add_child(actor)
			actor.position=pos
			actor.online=online
			actor.setup(p,id==me.id)
			actor.footfall.connect(_contact.bind(id))
			materials.shadow(actor,Vector3.ZERO,1.56,1.33,.69)
			actors[id]=actor
		var unit=actors[id]
		unit.visible=p.alive
		var old:Vector3=unit.position
		var snap=old.distance_squared_to(pos)>3.2
		unit.position=pos if snap else old.lerp(pos,1-exp(-18*dt))
		var disp:Vector3=unit.position-old
		var speed=Vector2(disp.x,disp.z).length()/maxf(.0001,dt)
		if unit.visible: unit.pose(p,dt,minf(6.3,speed),aim if id==me.id else p.angle,shots.get(id,0.0))
		shots[id]=maxf(0,shots.get(id,0)-dt)
	for id in remaining:
		actors[id].queue_free()
		actors.erase(id)
		shots.erase(id)
	# The flash belongs to this rendered pose, after interpolation and recoil.
	for event in pending_fire:
		var shooter=actors.get(event.id)
		if shooter and shooter.visible:
			shots[event.id]=.12
		effects.fire(event,shooter.muzzle() if shooter and shooter.visible else null)
	pending_fire.clear()
	var here=actors[me.id].position
	camera.position=here+DIR*49+Vector3.UP*.79
	smooth_zoom=lerpf(smooth_zoom,zoom,1-exp(-12*dt))
	camera.size=smooth_zoom
	if lens_mat:
		lens_mat.set_shader_parameter("ortho_height",smooth_zoom)
		lens_mat.set_shader_parameter("center_xz",Vector2(here.x,here.z))
	materials.locate(here)
	cars.locate(here)
	trees.locate(here)
	effects.track(here,dt)
	if growl_time<=0 and closest.length()<14:
		danger.emit(closest)
		growl_time=rng.randf_range(2.6,5.25)
	for ob in obscurers:
		var d=ob[0].position-here
		var along=(d.x+d.z)*.707
		var side=absf((d.x-d.z)*.707)
		var open=(ob[3] and absf(d.x)<4.55 and absf(d.z)<3.69) or (along>0 and side<ob[1] and along<ob[2])
		if open!=ob[0].get_meta("open",false):
			ob[0].set_meta("open",open)
			for piece in ob[0].find_children("*","MeshInstance3D",true,false):
				if not ob[3] and piece.position.y<1.3:continue
				piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if open else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	focused=true
