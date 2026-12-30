extends RefCounted
const Routes=preload("res://bahia/rutas.gd")
const Street=preload("res://bahia/abandono.gd")
var cells={}
var blocked={}
var checks=[]
var views=[]
var selected=-1
var held=false
var vehicles=0
var signs=0
var patches=0
var rng=RandomNumberGenerator.new()
var street=Street.new()

func reserve(rect):
	for x in range(floori(rect.position.x/32),floori(rect.end.x/32)+1):
		for z in range(floori(rect.position.y/32),floori(rect.end.y/32)+1):
			var key=Vector2i(x,z)
			if not blocked.has(key): blocked[key]=[]
			blocked[key].append(rect)

func free_site(game,p,r):
	if game.island.shore_distance(p.x,p.y)<r+4: return false
	for rect in blocked.get(Vector2i(p/32),[]):
		if rect.has_point(p): return false
	var scale_px=game.mask.get_width()/8000.
	for x in [-r,0,r]:
		for z in [-r,0,r]:
			var pixel=Vector2i((p+Vector2(x,z))*scale_px)
			if not Rect2i(Vector2i.ZERO,game.mask.get_size()).has_point(pixel) or game.mask.get_pixelv(pixel).v>.01: return false
	return true

func build(game):
	rng.seed=717091
	for box in game.regions.reserved: reserve(box.grow(6))
	for p in game.regions.rail_points: reserve(Rect2(p-Vector2.ONE*16,Vector2.ONE*32))
	for link in game.links:
		for d in range(0,ceili(link[0].distance_to(link[1]))+1,6):
			reserve(Rect2(link[0].move_toward(link[1],d)-Vector2.ONE*11,Vector2.ONE*22))
	var rural=[]
	var main=[]
	for n in Routes.ROADS.size()+Routes.TRACKS.size():
		var paved=n<Routes.ROADS.size()
		var line=game.roads[n]
		var width=6. if paved else 3.
		var next_car=rng.randi_range(12,44)
		for i in range(5,line.size()-5,2):
			var center=line[i]
			var tangent=(line[i+1]-line[i-1]).normalized()
			var normal=Vector2(-tangent.y,tangent.x)
			var side=1 if rng.randf()<.5 else -1
			var wreck=false
			if i>=next_car:
				var at=center+normal*side*(width+6.3)
				if free_site(game,at,4.2):
					var lot=StaticBody3D.new()
					game.island.add_child(lot)
					lot.position=game.flat(at)
					lot.rotation.y=atan2(tangent.x,tangent.y)+rng.randf_range(-.31,.31)
					var car=Street.TRUCK if rng.randf()<.44 else Street.CAR
					street._vehicle(game,lot,Vector3.UP*.04,car,4.55,0)
					game.art.field.put("tyre",lot.to_global(Vector3(1.58,0,-1.26)),rng.randf()*TAU,Vector3.ONE,true)
					game.art.field.verge(lot.to_global(Vector3(-1.14,0,.78)),4)
					game.art.field.verge(lot.to_global(Vector3(.55,0,2.47)),4)
					vehicles+=1
					wreck=true
					next_car=i+rng.randi_range(52,119)
					checks.append([line[i-2],line[i+2]])
					var examples=main if paved else rural
					if examples.size()<4: examples.append([center,paved])
			if wreck or (i%38==5 and rng.randf()<.53):
				var sign=center+normal*side*(width+3.35)-tangent*side*5
				if free_site(game,sign,1.05):
					var pole=StaticBody3D.new()
					game.island.add_child(pole)
					pole.position=game.flat(sign)
					if not wreck and signs%3!=0:
						game.senales.limit(game,pole,60 if paved else 30)
					else:
						game.asset(pole,Street.WARNING,Vector3.UP*.04,.89,atan2(-side*tangent.x,-side*tangent.y),false)
					game.block(pole,Vector3.ZERO,Vector3(.19,2.2,.19))
					game.art.field.verge(pole.position,2)
					signs+=1
					checks.append([line[i-2],line[i+2]])
			for edge in [-1,1]:
				if edge==side and wreck: continue
				if rng.randf()<.16: continue
				var p=center+normal*edge*(width+rng.randf_range(3.7,6.9))
				if not free_site(game,p,1.8): continue
				var key=Vector2i(p/game.art.CELL)
				if not cells.has(key): cells[key]=[]
				cells[key].append([p,tangent,rng.randi()])
				patches+=1
	for j in maxi(main.size(),rural.size()):
		if j<main.size(): views.append(main[j])
		if j<rural.size(): views.append(rural[j])
	blocked.clear()
	print("Límites de velocidad ",game.senales.limits)
	print("Arcenes: ",vehicles," vehículos, ",signs," señales, ",patches," grupos de vegetación")

func detail(game,key,batches,layer):
	var local=RandomNumberGenerator.new()
	for cluster in cells.get(key,[]):
		local.seed=cluster[2]
		var rock=local.randf()<.48
		var along=game.flat(cluster[1])
		var base=game.flat(cluster[0])
		for j in 12:
			var at=base+along*local.randf_range(-1.55,1.55)+along.cross(Vector3.UP)*local.randf_range(-.68,.68)
			var name="fern"+str(local.randi_range(0,3)) if j%3==0 else "nettle"+str(local.randi_range(0,5))
			var size=Vector3.ONE*local.randf_range(.91,1.72)*(1. if j%3==0 else 1.41)
			var basis=Basis(Vector3.UP,local.randf()*TAU)
			if rock and j<4:
				name="stone"+str(local.randi_range(0,5))
				var box=game.art.field.meshes[name].get_aabb()
				var width=local.randf_range(.85,1.74) if j==0 else local.randf_range(.23,.77)
				size=Vector3(width,width*local.randf_range(.49,.94),width*.78)/box.size
				at-=basis*(box.get_center()*size)
			else:
				layer._tuft(at,local.randf_range(.26,.58),Color("718044"))
			if not batches.has(name): batches[name]=[]
			batches[name].append(Transform3D(basis.scaled_local(size),at))

func verify(game):
	for pair in checks:
		if game.body.test_move(Transform3D(Basis.IDENTITY,game.flat(pair[0])),game.flat(pair[1]-pair[0])):
			push_error(str("Vía bloqueada en ",pair[0]))
			return false
	print("Tramos de arcén comprobados ",checks.size())
	return views.size()==8 and signs>0 and patches>0
