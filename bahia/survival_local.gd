extends "res://sim.gd"
## Solo se instancia en modo local. El servidor y el entrenamiento conservan World.
var map
var focus=Vector2.ZERO
var human=0
var grid={}
const Pack=preload("res://inventory_rules.gd")
var pack_id=0
var last_pack=-INF

func rally_scream(caller):
	_gather(caller.aim_point,caller)

func _gather(point:Vector2,caller=null):
	if caller==null and _clock-last_pack<1.5:return
	var group=[]
	for bot in _players.values():
		if not bot.alive or not bot.infected or not bot.bot:continue
		if caller!=null:
			if _pos(bot).distance_to(_pos(caller))>65. or not _visible(caller,bot):continue
		elif _pos(bot).distance_to(point)>38.:continue
		group.append(bot)
	if group.size()<3:return
	last_pack=_clock
	pack_id+=1
	group.sort_custom(func(a,b):return _pos(a).distance_squared_to(point)<_pos(b).distance_squared_to(point))
	# Los flancos buscan la última fuente audible, nunca la posición futura.
	var count=mini(9,group.size())
	for i in count:
		var bot=group[i]
		bot.horde=pack_id
		bot.alert=_clock+(14. if caller!=null else 10.)
		var flank=point+Vector2.from_angle(TAU*i/count)*(1.6 if i%2 else .85)
		bot.goal=flank if _pos(bot).distance_to(point)<45. and _free(flank) else point
		bot.route.clear()
		bot.rethink=minf(bot.rethink,_clock+.06*i)
var boxes={}
var buildings={}
var nav_cache={}
var spawn_no=0
var ground=[]
var fauna=preload("res://bahia/fauna_combat.gd").new()
const TILE=16

func _init(scene):
	super(0,0)
	map=scene
	_items.clear()
	_bounds=Rect2(.35,.35,7999.3,7999.3)
	world={"size":8000,"spawns":[],"loot":[]}
	# Indexar los volúmenes a la altura del personaje, sin convertir suelos en paredes.
	for node in map.island.find_children("*","CollisionShape3D",true,false):
		if node.disabled or not node.shape is BoxShape3D: continue
		var shape=node.shape.size
		var bounds=node.global_transform*AABB(-shape*.5,shape)
		var rect=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
		if bounds.end.y<.3:
			if node.get_parent() in map.docks: ground.append(rect)
			continue
		if bounds.position.y>1.: continue
		var wall=AABB(Vector3(rect.position.x,rect.position.y,-.5),Vector3(rect.size.x,rect.size.y,1))
		for tile in tiles(rect.grow(2.2)):
			if not grid.has(tile):
				grid[tile]=[]
				boxes[tile]=[]
			grid[tile].append(rect.grow(RADIUS))
			boxes[tile].append(wall)
	for bridge in map.island.get_node("Puentes").spans:
		var line=bridge[0]
		for d in range(int(bridge[1]),int(bridge[2]),3):
			ground.append(Rect2(line.sample_baked(d)-Vector2.ONE*5.5,Vector2.ONE*11))
	for point in map.regions.stops:
		if point.kind not in ["pueblo","avenida"]: continue
		var p=Vector2(point.x,point.z)
		if _free(p): world.spawns.append({"x":p.x,"y":p.y})
	for v in map.spawns:
		if _free(v): world.spawns.append({"x":v.x,"y":v.y})
	focus=_pos(world.spawns[0])
	var order=Catalog.GROUND_ORDER
	for entry in map.rooms:
		var room=entry.room
		var p=room.global_position
		var extent=Vector2(entry.x,entry.z)
		if absf(room.global_basis.x.z)>.5: extent=Vector2(entry.z,entry.x)
		var footprint=Rect2(Vector2(p.x,p.z)-extent,extent*2)
		for tile in tiles(footprint):
			if not buildings.has(tile): buildings[tile]=[]
			buildings[tile].append(footprint)
		for local in [Vector3.ZERO,Vector3(0,0,entry.z-1.1),Vector3(0,0,entry.z+1.65)]:
			var pos=room.to_global(local)
			var point=Vector2(pos.x,pos.z)
			if _free(point): supply(point,order[_items.size()%order.size()])
	for entry in world.spawns:
		var point=_pos(entry)
		for delta in [Vector2(1,0),Vector2(-1,0),Vector2(0,1)]:
			if _free(point+delta):
				supply(point+delta,"water")
				break
	for i in 10: _add(fauna.ZOMBIES[i%3].capitalize(),true,true)
	for i in 12: _add(fauna.MUTANTS[i%4].capitalize(),true,true)
	print("Bahía local · suministros ",_items.size()," · entradas ",map.rooms.size())

func supply(point,kind):
	_items.append({"x":point.x,"y":point.y,"type":kind,"ready":0.0})

func tiles(rect):
	var ids=[]
	for x in range(floori(rect.position.x/TILE),floori(rect.end.x/TILE)+1):
		for y in range(floori(rect.position.y/TILE),floori(rect.end.y/TILE)+1):
			ids.append(Vector2i(x,y))
	return ids

func surface_at(pos):
	var p=Vector2(pos.x,pos.z)
	for rect in buildings.get(Vector2i(p/TILE),EMPTY):
		if rect.has_point(p): return "wood"
	var color=map.mask.get_pixelv(Vector2i(p*map.mask.get_width()/8000.))
	return "asphalt" if color.r>.1 else ("gravel" if color.g>.1 else "grass")

func walls_at(point):
	var result:Array[AABB]=[]
	result.assign(boxes.get(Vector2i(point/TILE),EMPTY))
	return result

func _free(point:Vector2)->bool:
	if not _bounds.has_point(point): return false
	for rect in grid.get(Vector2i(point/TILE),EMPTY):
		if rect.has_point(point): return false
	if map.island.shore_distance(point.x,point.y)>0: return true
	for rect in ground:
		if rect.has_point(point): return true
	return false

# Los extremos siguen el desplazamiento de la pelvis en survivor.gd.
const HEELS=-.83
const SHOULDERS=.39

func _fits(center:Vector2,angle:float)->bool:
	var axis=Vector2.from_angle(angle)
	for i in 7:
		if not _free(center+axis*lerpf(HEELS,SHOULDERS,i/6.)):return false
	return true

func _turn(center:Vector2,previous:float,requested:float)->float:
	var delta=angle_difference(previous,requested)
	if absf(delta)<.00001:return previous
	var count=ceili(absf(delta)/.14)
	var angle=previous
	for i in count:
		var next=previous+delta*(i+1)/count
		if not _fits(center,next):break
		angle=next
	return wrapf(angle,-PI,PI)

func _height(p)->float:
	var point=_pos(p)
	var raised=0.
	for rect in buildings.get(Vector2i(point/TILE),EMPTY):
		if rect.has_point(point):
			raised=.139
			break
	match p.get("species",""):
		"rastrero":return raised+.72
		"salobre":return raised+.28
		"vocero","coraza":return raised+1.43
	return raised+(.34 if p.stance=="prone" else (.83 if p.stance=="crouched" else 1.24))

func _visible(p,q)->bool:
	var origin=_pos(p)
	return _ray(origin,_pos(q)-origin,1.,_height(p),_height(q))>=1.

func _emit(kind:String,data:Dictionary):
	if kind=="shot":
		data.start_height=_height(_players[data.id])
		data.hit_height=_height(_players[data.hit]) if data.hit!=null else data.start_height
		var source=_pos(data)
		for listener in _players.values():
			if listener.bot and listener.alive and listener.id!=data.id and _pos(listener).distance_to(source)<24.:
				listener.goal=source
				listener.alert=_clock+6.
				listener.route.clear()
		_gather(source)
	super(kind,data)

func _shot_limit(p,origin,direction,reach_m):
	var level=_height(p)
	return _ray(origin,direction,reach_m,level,level)

func _shot_contact(p,q,offset,direction,limit):
	if q.stance!="prone":return super(p,q,offset,direction,limit)
	var axis=Vector2.from_angle(q.angle)
	var closest=INF
	# Discos solapados para pies, piernas, torso y hombros.
	for i in 9:
		var center=offset+axis*lerpf(HEELS,SHOULDERS,i/8.)
		var along=center.dot(direction)
		var radius=lerpf(.18,.29,i/8.)
		# La dispersión amplía el margen lateral, nunca adelanta el impacto.
		var spread=.06*maxf(0.,along) if p.weapon=="shotgun" else 0.
		var lateral=maxf(0.,absf(center.cross(direction))-spread)
		var chord=radius*radius-lateral*lateral
		if chord<0.:continue
		var half_length=sqrt(chord)
		if along+half_length<0.:continue
		var dist=maxf(0.,along-half_length)
		if dist<limit and dist<closest:
			closest=dist
	if closest==INF:return INF
	if _ray(_pos(p),direction*closest,1.,_height(p),_height(q))<1.:return INF
	return closest

func _trace(origin:Vector2,direction:Vector2,limit:float)->float:
	return _ray(origin,direction,limit,.65,.65)

func _ray(origin:Vector2,direction:Vector2,limit:float,level:float,end_level:float)->float:
	var start=Vector3(origin.x,level,origin.y)
	var delta=Vector3(direction.x,end_level-level,direction.y)
	if delta.is_zero_approx(): return limit
	var ray=PhysicsRayQueryParameters3D.create(start,start+delta*limit)
	var hit=map.island.get_world_3d().direct_space_state.intersect_ray(ray)
	return limit if hit.is_empty() else start.distance_to(hit.position)/delta.length()

func _random_pos()->Vector2:
	return focus+Vector2.from_angle(_rng.randf()*TAU)*_rng.randf_range(18.,72.)

func _spawn(p,first:bool):
	if p.bot:
		p.horde=0
		super(p,first)
		var role=p.get("species",fauna.ZOMBIES[(p.id-1)%3] if p.id<=10 else fauna.MUTANTS[(p.id-11)%4])
		fauna.setup(p,role)
		return
	human=p.id
	p.aiming=false
	p.bandaging=false
	p.use_delay=0.
	super(p,true)
	Pack.reset(p)
	focus=_pos(p)

func _loot(p):
	var chosen=Loot.choose(_pos(p),_items,_clock,walls_at(_pos(p)))
	if chosen.is_empty():
		_message(p,"Sin suministros al alcance")
		return
	var kind=chosen.type
	var dst=p.layout.find_key(kind)
	if dst==null:dst=Pack.stow(p.layout,kind)
	var reason=inventory_move(kind,Pack.ground_key(chosen),dst)
	_message(p,reason if reason else LABELS[kind]+" +1")

func inventory_move(item:String,source:String,destination:String)->String:
	var p=_players.get(human)
	if not p or not p.alive or _hands_busy(p):return "Acción no disponible"
	_loot_walls=walls_at(_pos(p))
	return _transfer(p,item,source,destination)

func _transfer(p:Dictionary,id:String,src:String,dst:String) -> String:
	var rule:=Catalog.definition(id)
	if rule.is_empty() or src.is_empty() or dst.is_empty(): return "Objeto desconocido"
	var from_key:=Pack.shortcut(src)
	var to_key:=Pack.shortcut(dst)
	var ground:={}
	if src.begins_with("g"):
		for it in _items:
			if it.type==id and it.ready<=_clock and Pack.ground_key(it)==src:
				ground=Loot.choose(_pos(p),[it],_clock,_loot_walls)
				if not ground.is_empty(): break
		if ground.is_empty(): return "Objeto fuera de alcance"
	elif (p.belt[from_key] if from_key>=0 else p.layout.get(src))!=id or Pack.quantity(p,id)<=0:
		return "El objeto ya no está ahí"
	if dst=="ground":
		if not ground.is_empty(): return "Ya está en el suelo"
		if from_key>=0:
			p.belt[from_key]=null
			return ""
		var spot=_pos(p)
		for i in 16:
			var candidate=_pos(p)+Vector2.from_angle(p.angle+i*2.4)*(.62+.045*i)
			if _free(candidate) and Loot._clear(_pos(p),candidate,_loot_walls) and _items.all(func(it):return it.ready>_clock or _pos(it).distance_to(candidate)>.26):
				spot=candidate
				break
		_drop(p,id,spot-_pos(p))
		if id in weapons:
			if id=="pistol":_items.back().gun=p.guns[id].duplicate()
			else:p.primary=null
			p.guns.erase(id)
		elif id=="armor": p.armor=0
		else: p[id]-=1
		if id==p.weapon:
			p.weapon=""
			p.reload=0.0
			p.aiming=false
		Pack.sync(p)
		return ""
	if ground.is_empty():
		if to_key>=0:
			Pack.assign(p,id,to_key)
			return ""
		return Pack.move(p,id,dst)
	if Pack.quantity(p,id)>=rule.max_stack: return "Pila completa"
	if rule.family=="weapon" and id!="pistol" and p.primary!=null: return "Ya llevas un arma larga"
	var trial:=p.duplicate()
	trial.layout=p.layout.duplicate()
	trial.guns=p.guns.duplicate()
	trial.belt=p.belt.duplicate()
	if rule.family=="weapon":
		if id!="pistol":trial.primary=id
		var cap:int=weapons[id].capacity
		trial.guns[id]=ground.get("gun",{"mag":cap,"reserve":cap*2}).duplicate()
	elif id=="armor": trial.armor=ground.get("armor",100)
	else: trial[id]+=1
	if to_key>=0:
		Pack.assign(trial,id,to_key)
		dst=trial.layout.find_key(id) if trial.layout.values().has(id) else Pack.stow(trial.layout,id)
	var error:=Pack.move(trial,id,dst)
	if error!="": return error
	Pack.sync(trial)
	var slot=0 if id=="pistol" else 1
	if rule.family=="weapon" and to_key<0 and trial.belt[slot]==null:trial.belt[slot]=id
	p.merge(trial,true)
	if ground.has("expires"): _items.erase(ground)
	else: ground.ready=_clock+REFILL_SECONDS
	return ""

func _ai(p)->Dictionary:
	return fauna.ai(self,p)

func _damage(victim,attacker,power:int):
	if not victim.alive:return
	super(victim,attacker,power)
	if victim.bot and (not victim.alive or power>=20):
		fauna.interrupt(victim,_clock,.55)

func _think(p,origin:Vector2):
	if origin.distance_to(focus)>155:
		_spawn(p,false)
		return
	var tile=Vector2i(origin/32)
	if not nav_cache.has(tile):
		var nav=AStarGrid2D.new()
		nav.region=Rect2i(tile*32-Vector2i(18,18),Vector2i(68,68))
		nav.offset=Vector2(.5,.5)
		nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		nav.update()
		for x in range(nav.region.position.x,nav.region.end.x):
			for y in range(nav.region.position.y,nav.region.end.y):
				if not _free(Vector2(x+.5,y+.5)): nav.set_point_solid(Vector2i(x,y))
		if nav_cache.size()>=36: nav_cache.erase(nav_cache.keys()[0])
		nav_cache[tile]=nav
	_nav=nav_cache[tile]
	super(p,origin)

func _path(origin,goal):
	var end=Vector2i(origin.move_toward(goal,16.))
	if not _nav.is_in_boundsv(end) or _nav.is_point_solid(end): return PackedVector2Array()
	return _nav.get_point_path(Vector2i(origin),end,true)

# Las posturas extendidas solo se envían al visor local. Sin cambios de protocolo.
func input(id,data:Dictionary):
	super(id,data)
	if id==human and _players.has(id) and _players[id].alive:
		_players[id].intent["aim"]=is_same(data.get("aim"),true)

func _hands_busy(p)->bool:
	return p.id==human and p.get("bandaging",false) and p.use_delay>0. and p.alive

func _fire(p):
	if not _hands_busy(p) and p.guns.has(p.weapon):super(p)

func _perform(p,action):
	if p.id==human:
		if _hands_busy(p) and action!="prone" and action!="crouch":return
		if action=="reload" and not p.guns.has(p.weapon):return
		var slot=Pack.shortcut(action)
		if action in ["1","2"]:slot=int(action)-1
		if slot>=0 or action=="use_hand":
			var item=p.belt[slot] if slot>=0 else p.layout.get("hands")
			if item==null or Pack.quantity(p,item)==0:return
			if item in weapons:
				Pack.move(p,item,"hands")
				return
			if item=="armor":
				Pack.move(p,item,"vest")
				return
			if item=="ammo":
				if p.guns.is_empty():
					_message(p,"Necesitas un arma")
					return
				var loaded=false
				for gun in p.guns:
					if p.guns[gun].reserve<RESERVE_LIMIT:loaded=true
					p.guns[gun].reserve=mini(RESERVE_LIMIT,p.guns[gun].reserve+weapons[gun].capacity*2)
				if not loaded:return
				p.ammo-=1
				Pack.sync(p)
				return
			action=item
	if p.id==human and action in ["food","water"] and p.use_delay<=0.:p.bandaging=false
	if p.id==human and action=="med":
		var before=p.med
		super(p,action)
		if p.med<before:
			p.bandaging=true
			p.aiming=false
			p.reload=0.
		return
	if p.id==human and action=="prone":
		if p.stance=="prone":
			p.stance="standing"
		elif _fits(_pos(p),p.angle):
			p.stance="prone"
			p.ground_angle=p.angle
		else:
			_message(p,"Sin espacio para tumbarte")
		return
	super(p,action)

func _move(p,intent,dt):
	var prone=p.id==human and p.stance=="prone"
	var before=_pos(p)
	if prone:
		p.angle=_turn(before,p.get("ground_angle",p.angle),p.angle)
		p.ground_angle=p.angle
	if p.id==human:
		var aim=intent.get("aim",false) and p.guns.has(p.weapon) and not _hands_busy(p)
		p.aiming=aim
		if aim or p.stance=="prone":
			intent=intent.duplicate()
			intent.sprint=false
			var speed=3.8 if p.stance!="crouched" else 2.
			var target=(.57 if aim else .97) if p.stance=="prone" else speed*.65
			var axis=Vector2(intent.get("dx",0.),intent.get("dy",0.)).limit_length()*target/speed
			intent.dx=axis.x
			intent.dy=axis.y
	if p.bot and p.infected and p.species in fauna.ZOMBIES:
		# The base simulation caps infected at 2.9 m/s. Scale the stride before collision checks.
		var scale_factor={"caminante":.54,"corredor":1.,"pesado":.68}[p.species]
		intent=intent.duplicate()
		intent.dx=intent.get("dx",0.)*scale_factor
		intent.dy=intent.get("dy",0.)*scale_factor
	super(p,intent,dt)
	if prone and not _fits(_pos(p),p.angle):
		if _fits(Vector2(before.x,p.y),p.angle):p.x=before.x
		elif _fits(Vector2(p.x,before.y),p.angle):p.y=before.y
		else:
			p.x=before.x
			p.y=before.y

func snapshot() -> Dictionary:
	var state=super()
	state.pools=[]
	for pool in fauna.pools:
		state.pools.append({"x":pool.x,"y":pool.y,"radius":pool.radius})
	for row in state.players:
		if row.bot:
			var bot=_players[row.id]
			row.species=bot.species
			row.horde=bot.get("horde",0)
			row.attack=bot.attack if bot.alive else ""
			row.attack_phase=fauna.phase(bot,_clock) if bot.alive else 0.
			row.stunned=bot.alive and bot.stun_until>_clock
			row.brain=bot.brain if bot.alive else "muerto"
		if row.id==human:
			var p=_players[human]
			row.layout=p.layout.duplicate()
			row.belt=p.belt.duplicate()
			row.ammo=p.ammo
			row.stamina_max=p.stamina_max
			row.mass_g=p.mass_g
			row.armed=p.guns.has(p.weapon)
			row.held_item=p.layout.get("hands","") if not _hands_busy(p) else ""
			if not p.guns.has(p.weapon):row.weapon="pistol"
			row.aiming=p.get("aiming",false)
			row.treatment=p.use_delay if _hands_busy(p) else 0.
	return state

func step(dt:float):
	if _players.has(human):focus=_pos(_players[human])
	super(dt)
	fauna.tick_pools(self)
	if _players.has(human) and _players[human].alive:Pack.sync(_players[human])
	for bot in _players.values():
		if bot.get("horde",0) and (not bot.alive or _clock>=bot.alert):
			bot.horde=0
			bot.patrol=0.
			bot.route.clear()
	if _players.has(human) and not _hands_busy(_players[human]):
		_players[human].bandaging=false
