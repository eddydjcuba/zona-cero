extends "res://sim.gd"
## Solo se instancia en modo local. El servidor y el entrenamiento conservan World.
var map
var focus=Vector2.ZERO
var human=0
var grid={}
var boxes={}
var buildings={}
var nav_cache={}
var spawn_no=0
var ground=[]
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
	for i in 10: _add(NAMES[i],true,false)
	for i in 12: _add("Infectado",true,true)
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

func _trace(origin:Vector2,direction:Vector2,limit:float)->float:
	var start=Vector3(origin.x,.65,origin.y)
	var delta=Vector3(direction.x,0,direction.y)
	if delta.is_zero_approx(): return limit
	var ray=PhysicsRayQueryParameters3D.create(start,start+delta*limit)
	var hit=map.island.get_world_3d().direct_space_state.intersect_ray(ray)
	return limit if hit.is_empty() else start.distance_to(hit.position)/delta.length()

func _random_pos()->Vector2:
	return focus+Vector2.from_angle(_rng.randf()*TAU)*_rng.randf_range(18.,72.)

func _spawn(p,first:bool):
	if p.bot:
		super(p,first)
		return
	human=p.id
	p.aiming=false
	super(p,true)
	focus=_pos(p)

func _loot(p):
	_loot_walls=walls_at(_pos(p))
	super(p)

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

func _perform(p,action):
	if p.id==human and action=="prone":
		p.stance="standing" if p.stance=="prone" else "prone"
		return
	super(p,action)

func _move(p,intent,dt):
	if p.id==human:
		var aim=intent.get("aim",false)
		p.aiming=aim
		if aim or p.stance=="prone":
			intent=intent.duplicate()
			intent.sprint=false
			var speed=3.8 if p.stance!="crouched" else 2.
			var target=(.57 if aim else .97) if p.stance=="prone" else speed*.65
			var axis=Vector2(intent.get("dx",0.),intent.get("dy",0.)).limit_length()*target/speed
			intent.dx=axis.x
			intent.dy=axis.y
	super(p,intent,dt)

func snapshot() -> Dictionary:
	var state=super()
	for row in state.players:
		if row.id==human:row.aiming=_players[human].get("aiming",false)
	return state

func step(dt:float):
	if _players.has(human): focus=_pos(_players[human])
	super(dt)
