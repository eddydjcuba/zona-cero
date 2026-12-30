extends Node3D

signal footfall(surface:String,running:bool,relative:Vector3)
signal danger(relative:Vector3)
signal creature(kind:String,relative:Vector3)
var calls={}
var last_chorus=0.

func _voices(players,dt):
	last_chorus-=dt
	var next={}
	var nearest=null
	var radius=18.
	var impacts={}
	for p in players:
		if not p.alive or not p.has("species"):continue
		var offset=Vector3(p.x,0,p.y)-listener
		var distance=offset.length()
		if distance>65.:continue
		var old=calls.get(p.id,{})
		var action=p.attack
		var fresh=old.get("attack","")!=action or old.get("phase",0.)>p.attack_phase
		var rallied=p.get("horde",0)!=0 and old.get("pack",0)==0
		next[p.id]={"attack":action,"phase":p.attack_phase,"pack":p.get("horde",0)}
		if action!="" and p.attack_phase>=.45 and p.attack_phase<.65 and (fresh or old.get("phase",0.)<.45):
			if not impacts.has(action) or impacts[action].length()>distance:impacts[action]=offset
		if distance<radius and not p.stunned and ((fresh and action!="") or rallied or growl_time<=0):
			nearest=[p.species,offset]
			radius=distance
	calls=next
	for action in impacts:creature.emit(action,impacts[action])
	if nearest and last_chorus<=0.:
		creature.emit(nearest[0],nearest[1])
		last_chorus=.32
		growl_time=rng.randf_range(2.6,5.25)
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
const Sight=preload("res://sight.gd")
var sight=Sight.new(world.obstacles)
var camera_elevation=0.
var local_bay
var local_body=-1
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

func _prepare_sky():
	if not is_inside_tree() or is_queued_for_deletion():return
	var env=camera.environment
	var sky=Sky.new()
	var panorama=PanoramaSkyMaterial.new()
	panorama.panorama=load("res://public/materials/autumn_field.hdr")
	sky.sky_material=panorama
	env.sky=sky
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.background_energy_multiplier=.63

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
		# Avoid allocating a panorama for an arena closed before its first draw.
		RenderingServer.frame_pre_draw.connect(_prepare_sky,CONNECT_ONE_SHOT)
	camera.environment = env
	if not DisplayServer.get_name()=="headless":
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
	if local_bay:
		add_child(effects)
		_setup_glow()
		return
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
	if local_bay: return local_bay.surface_at(point)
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

func _supply(item):
	var node=Node3D.new()
	add_child(node)
	var at=Vector3(item.x,0,item.y)
	var inside=surface_at(at)=="wood"
	if inside:at.y=.139 if local_bay else .13
	node.position=at
	var art=ItemArt.item(item.type)
	var mesh=load(art.held_model if item.type=="pistol" else art.ground_model).instantiate()
	node.add_child(mesh)
	if item.type=="pistol":mesh.rotation.z=PI*.5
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
	node.set_meta("bottom",mesh.position.y+box.position.y)
	var turn=posmod(hash(Vector3i(roundi(item.x*100),roundi(item.y*100),item.type.hash())),1000)/999.-.5
	node.rotation.y=(.82 if item.type in ["rifle","shotgun"] else 0.)+turn*(.46 if inside else 1.14)
	if item.type!="pistol":
		var tint="f5d5b3" if item.type=="shotgun" else "eff6ff" if item.type=="rifle" else "ffffff"
		for part in parts:part.material_override=materials.finish("salvage",tint)
	var shadow=materials.shadow(node,Vector3.ZERO,box.size.x*1.44,box.size.z*1.44,.48 if inside else .57)
	shadow.position.y=.005
	var ptr=_box(node,Vector3(0,box.size.y+.26,0),Vector3(.105,.105,.032),"ffad54",true)
	ptr.name="Acento"
	ptr.visible=false
	ptr.global_rotation_degrees=Vector3(-37,45,45)
	ptr.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func sync_items(state,me):
	var kept={}
	var eye=_eye(me)
	var origin=Vector2(me.x,me.y)
	if not local_bay and supply_walls.is_empty():
		for obstacle in world.obstacles:
			var extent=Vector3(obstacle.w,obstacle.h,1.)
			supply_walls.append(AABB(Vector3(obstacle.x,obstacle.y,0.)-extent*.5,extent))
	var walls=local_bay.walls_at(origin) if local_bay else supply_walls
	var chosen=Pickup.choose(origin,state.loot,0.,walls) if me.get("alive",true) else {}
	for i in state.loot:
		if absf(i.x-me.x)>26 or absf(i.y-me.y)>26: continue
		if not Catalog.is_ground(i.type) and not (local_bay and i.type=="pistol"):continue
		var target=Vector3(i.x,.16,i.y)
		if local_bay:
			if surface_at(target)=="wood":target.y+=.139
			if not _bay_clear(eye,target):continue
		elif not sight.clear(eye,target):continue
		var k=Vector3(i.x,i.y,Catalog.GROUND_ORDER.find(i.type))
		if not supplies.has(k): supplies[k]=_supply(i)
		supplies[k].get_node("Acento").visible=is_same(i,chosen)
		kept[k]=true
	for k in supplies.keys():
		if not kept.has(k):
			supplies[k].queue_free()
			supplies.erase(k)

func tracer(e):
	pending_fire.append(e)

func aim_at(cursor:Vector2,me:Dictionary)->float:
	var origin=camera.project_ray_origin(cursor)
	var ray=camera.project_ray_normal(cursor)
	var height=.37 if me.get("stance")=="prone" else (.84 if me.get("stance")=="crouched" else 1.16)
	var dest=origin+ray*((height-origin.y)/ray.y)
	var pos=actors[player_id].position if actors.has(player_id) else Vector3(me.x,0,me.y)
	return atan2(dest.z-pos.z,dest.x-pos.x)

var pools:Array[MeshInstance3D]=[]

func _show_pools(active:Array):
	while pools.size()>active.size():
		pools.pop_back().queue_free()
	for i in active.size():
		if i==pools.size():
			var patch=MeshInstance3D.new()
			patch.mesh=PlaneMesh.new()
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://bahia/charco.gdshader")
			patch.material_override=mat
			patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(patch)
			pools.append(patch)
		var pool=active[i]
		var at=Vector3(pool.x,.037,pool.y)
		if surface_at(at)=="wood":at.y+=.139
		pools[i].position=at
		pools[i].scale=Vector3(pool.radius,1.,pool.radius)

func render(state:Dictionary,me:Dictionary,dt:float,aim:float):
	player_id=me.id
	if local_bay:_show_pools(state.get("pools",[]))
	var localpos=Vector3(me.x,0,me.y)
	listener=localpos
	var eye=_eye(me)
	if lens_mat:_update_visibility(eye)
	growl_time-=dt
	if local_bay:_voices(state.players,dt)
	var closest=Vector3.ONE*100
	var remaining=actors.keys()
	for event in pending_fire:shots[event.id]=.12
	for p in state.players:
		var id=p.id
		var pos=Vector3(p.x,0,p.y)
		if pos.distance_squared_to(localpos)>740:continue
		if surface_at(pos)=="wood":pos.y=.139
		if p.alive and p.infected and pos.distance_squared_to(localpos)<closest.length_squared():closest=pos-localpos
		remaining.erase(id)
		if local_bay and p.bot and p.has("species"):
			if not actors.has(id):
				var enemy=preload("res://bahia/fauna_actor.gd").new()
				add_child(enemy)
				enemy.position=pos
				enemy.setup(p)
				enemy.footfall.connect(_contact.bind(id))
				materials.shadow(enemy,Vector3.ZERO,1.56,1.33,.69)
				actors[id]=enemy
			var enemy=actors[id]
			var travel=enemy.position.distance_to(pos)
			var advance=pos if travel>1.8 else enemy.position.lerp(pos,1.-exp(-18.*dt))
			var pace=0. if travel>1.8 else enemy.position.distance_to(advance)/maxf(dt,.001)
			enemy.position=advance
			enemy.pose(p,dt,pace,shots.get(id,0.))
			enemy.visible=enemy.visible and _bay_clear(eye,Vector3(advance.x,local_bay._height(p),advance.z)) and local_bay._visible(me,p)
			shots[id]=maxf(0.,shots.get(id,0.)-dt)
			continue
		if not actors.has(id):
			var actor=Survivor.new()
			add_child(actor)
			actor.position=pos
			actor.online=online
			if not online and id==me.id:actor.appearance=local_body
			actor.setup(p,id==me.id)
			actor.footfall.connect(_contact.bind(id))
			materials.shadow(actor,Vector3.ZERO,1.56,1.33,.69)
			actors[id]=actor
		var unit=actors[id]
		if p.alive:
			if unit.fall_time>0.:
				unit.visual.transform=Transform3D.IDENTITY
				unit._arms.visible=true
				unit._reset_gait(p.angle)
				unit.actions.previous.clear()
				unit.actions.current=""
			unit.fall_time=0.
		elif not p.infected:
			unit.fall_time+=dt
			if unit.fall_time<1.35:
				unit.actions.sample(unit,"fall",unit.fall_time/.86,p.angle)
			if unit.prop:unit.prop.visible=false
			if unit.wrap:unit.wrap.visible=false
			for drop in unit.drops:drop.visible=false
		unit.visible=p.alive or (not p.infected and unit.fall_time<1.35)
		var old:Vector3=unit.position
		var snap=old.distance_squared_to(pos)>3.2
		unit.position=pos if snap else old.lerp(pos,1-exp(-18*dt))
		var disp:Vector3=unit.position-old
		var speed=Vector2(disp.x,disp.z).length()/maxf(.0001,dt)
		if p.alive: unit.pose(p,dt,minf(6.3,speed),aim if id==me.id and p.stance!="prone" else p.angle,shots.get(id,0.0))
		if id!=me.id:unit.visible=unit.visible and (local_bay._visible(me,p) if local_bay else sight.sees(me,p))
		shots[id]=maxf(0,shots.get(id,0)-dt)
	for id in remaining:
		actors[id].queue_free()
		actors.erase(id)
		shots.erase(id)
	# The flash belongs to this rendered pose, after interpolation and recoil.
	for event in pending_fire:
		var shooter=actors.get(event.id)
		if not shooter:shots.erase(event.id)
		if event.id!=me.id and (not shooter or not shooter.visible):continue
		effects.fire(event,shooter.muzzle() if shooter and shooter.visible else null)
	pending_fire.clear()
	var here=actors[me.id].position
	camera_elevation=lerpf(camera_elevation,float(me.get("elevation",here.y)),1.-exp(-5.*dt))
	camera.position=Vector3(here.x,camera_elevation,here.z)+DIR*49+Vector3.UP*.79
	smooth_zoom=lerpf(smooth_zoom,zoom,1-exp(-12*dt))
	camera.size=smooth_zoom
	if lens_mat:
		lens_mat.set_shader_parameter("ortho_height",smooth_zoom)
		lens_mat.set_shader_parameter("center_xz",Vector2(here.x,here.z))
	if local_bay: local_bay.map.follow_player(here,camera)
	materials.locate(here)
	cars.locate(here)
	trees.locate(here)
	effects.track(here,dt)
	if not local_bay and growl_time<=0 and closest.length()<14:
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

const RAYS := 768
const VIEW_RANGE := 27.0
var last_eye := Vector3.INF
var distances := Image.create(RAYS,1,false,Image.FORMAT_RF)
var visibility_texture: ImageTexture
var directions=PackedVector3Array()

func _eye(p:Dictionary)->Vector3:
	var eye=sight.eye(p)
	if local_bay:
		if surface_at(eye)=="wood":eye.y+=.139
	return eye

func _bay_clear(eye:Vector3,target:Vector3)->bool:
	var delta=target-eye
	if delta.length_squared()>VIEW_RANGE*VIEW_RANGE:return false
	return local_bay._ray(Vector2(eye.x,eye.z),Vector2(delta.x,delta.z),1.,eye.y,target.y)>=1.

func _bay_distances(eye:Vector3):
	if directions.is_empty():
		for i in RAYS:
			var axis=Vector2.from_angle(TAU*i/RAYS)
			directions.append(Vector3(axis.x,0.,axis.y)*VIEW_RANGE)
	var physics=local_bay.map.island.get_world_3d().direct_space_state
	var ray=PhysicsRayQueryParameters3D.create(eye,eye+directions[0])
	for i in RAYS:
		ray.to=eye+directions[i]
		var hit=physics.intersect_ray(ray)
		var fraction=1. if hit.is_empty() else eye.distance_to(hit.position)/VIEW_RANGE
		distances.set_pixel(i,0,Color(fraction,0,0))

func _update_visibility(eye: Vector3):
	if eye.distance_squared_to(last_eye) < .0004: return
	last_eye = eye
	if local_bay:_bay_distances(eye)
	else:_training_distances(eye)
	if visibility_texture == null:
		visibility_texture = ImageTexture.create_from_image(distances)
		if lens_mat:
			lens_mat.set_shader_parameter("visibility",visibility_texture)
			lens_mat.set_shader_parameter("view_range",VIEW_RANGE)
	else:
		visibility_texture.update(distances)
	if lens_mat:lens_mat.set_shader_parameter("eye_xz",Vector2(eye.x,eye.z))

func _training_distances(eye:Vector3):
	distances.fill(Color(1,0,0))
	# Only cast across each obstacle's angular extent, wrapping at 360 degrees.
	for box in sight.boxes:
		if box.end.y < eye.y: continue
		var delta: Vector3 = box.get_center()-eye
		var center := Vector2(delta.x,delta.z)
		var radius := Vector2(box.size.x,box.size.z).length()*.5
		var d := center.length()
		if d > VIEW_RANGE+radius: continue
		var mid := center.angle()*RAYS/TAU
		var spread := asin(radius/d)*RAYS/TAU if d>radius else RAYS*.5
		for i in range(floori(mid-spread),ceili(mid+spread)+1):
			var dir := Vector2.from_angle(TAU*i/RAYS)
			var hit = box.intersects_segment(eye,eye+Vector3(dir.x,0,dir.y)*VIEW_RANGE)
			if hit == null: continue
			var idx := posmod(i,RAYS)
			var value := eye.distance_to(hit)/VIEW_RANGE
			if value < distances.get_pixel(idx,0).r:
				distances.set_pixel(idx,0,Color(value,0,0))
