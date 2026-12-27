extends RefCounted
const Localidad=preload("res://bahia/identidades.gd")
## Coordenadas objetivo X/Z. La posición final se ajusta a carreteras y costa.
const Bases=preload("res://bahia/guarniciones.gd")
const ORIGINAL = [
	["Faro de Puerto Viejo",1170,7270,"faro"],
	["Hospital de la ciudad",1600,4180,"hospital"],
	["Campo municipal",1480,4380,"campo"],
	["Estación del oeste",980,4000,"estacion"],
	["Estación del este",7080,4000,"estacion"],
	["Control aéreo",1545,1540,"torre"],
	["Patrulla costera",1550,6700,"policia"],
	["Parroquia de Santa Bruma",3740,7480,"iglesia"],
	["Naves del astillero",6640,6990,"fabrica"],
	["Caserío del valle",4510,3210,"granja"],
	["Huertas de la ribera",4280,4700,"granja"],
	["Cultivos de Paso Norte",4820,4050,"granja"],
	["Silos del sur",5090,5410,"granja"],
	["Trigal de poniente",2850,5480,"granja"],
	["Prados de la cantera",5980,5660,"granja"],
	["Granja de los pinos",2330,3130,"granja"],
	["Gasolinera norte",3210,1360,"gas"],
	["Gasolinera del puerto",1390,6040,"gas"],
	["Gasolinera del este",6480,2890,"gas"],
	["Gasolinera del sur",6540,6020,"gas"],
	["Poblado del cruce",3010,4020,"pueblo"],
	["Barrio de la colina",5550,3950,"pueblo"],
	["Aldea del molino",2480,4790,"pueblo"],
	["Casas de la sierra",5220,1440,"pueblo"],
	["Barrio del lago",1980,6080,"pueblo"],
	["Pescadores de poniente",895,6200,"pueblo"],
	["Colonia ferroviaria",1520,3700,"pueblo"],
	["Barrio portuario",1740,6790,"pueblo"],
	["Ribera de Santa Bruma",4380,7530,"pueblo"],
	["Taller del norte",2420,1720,"fabrica"],
	["Comisaría central",1430,3910,"policia"],
	["Campamento del bosque",920,2700,"camp"],
	["Campamento del río",3530,5390,"camp"],
	["Campamento del risco",7090,5560,"camp"],
	["Campamento de la presa",4320,2210,"camp"],
	["Campamento oriental",5310,2880,"camp"],
	["Campamento de la isla",3490,6480,"camp"],
	["Puesto de vigilancia",4200,1120,"puesto"],
	["Entrada del cuartel",6570,2150,"puesto"],
	["Depósito de combustible",6770,5190,"fabrica"],
	["Pinar del oeste",1060,5180,"camp"],
	["Barrio universitario",1540,4510,"pueblo"],
	["La arboleda",3060,2370,"camp"],
	["Control de la cantera",7120,3480,"puesto"]
]
const Avenues=preload("res://bahia/avenidas.gd")
var avenues=Avenues.new()
const POINTS=ORIGINAL+Bases.POINTS+Avenues.DISTRICTS
const BUILDINGS = {
	"old-farmhouse":10.8,"red-wooden-barn":10.4,"brick-train-station":13.5,
	"old-stone-church":11.8,"abandoned-gas-station":10.2,"airport-control-tower":7.8,
	"abandoned-hospital-building":13.4,"abandoned-factory-building":13.5,
	"police-station-building":10.5,"red-lighthouse":7.1
}
var stops=[]
var reserved=[]
# Bandas libres medidas desde el centro de las manzanas, en metros.
var gardens=[]
var approaches=[]
var street_points=PackedVector2Array()
var rail_points=PackedVector2Array()
var build_count=0
var game
var roads=preload("res://bahia/destinos.gd").new()
var selected=-1
var held=false

func build(scene):
	game=scene
	for p in game.plots: reserve(p,Vector2(11,13))
	for p in game.spawns: reserve(p,Vector2(12,12))
	for p in game.starts: reserve(Vector2(p.x,p.z),Vector2(18,18))
	reserve(Vector2(1490,1610),Vector2(23,316))
	for p in [Vector2(980,4000),Vector2(7080,4000)]: reserve(p,Vector2(16,22))
	for i in range(0,game.rail.line.size(),6): rail_points.append(game.rail.line[i])
	for line in game.roads:
		for i in range(0,line.size(),3): street_points.append(line[i])
	for entry in POINTS:
		var kind=entry[3]
		var target=Vector2(entry[1],entry[2])
		var half=Vector2(24,19)
		match kind:
			"guarnicion": half=Vector2(52,38)
			"campo": half=Vector2(66,55)
			"granja": half=Vector2(91,71)
			"pueblo": half=Vector2(76,53)
			"avenida": half=Vector2(58,46)
			"camp": half=Vector2(14,13)
			"estacion": half=Vector2(15,13)
		var chosen=choose(target,half,kind)
		if chosen.is_empty():
			push_error("Falta emplazamiento para "+entry[0])
			game.valid=false
			continue
		var p=chosen[0]
		var access=chosen[1]
		var entry_z=34 if kind=="campo" else (11 if kind in ["pueblo","avenida"] else 9)
		var exit_point=p+Vector2(0,entry_z)
		var mark=reserve(p,half)
		var lot=roads.site(game,p)
		if kind not in ["campo","granja","pueblo","avenida","guarnicion"]:
			for side in [-1,1]:
				for j in 5:
					game.art.field.verge(lot.to_global(Vector3(side*(half.x-3),0,j*2.65-8)),4)
		var before=game.rooms.size()
		var spot=populate(lot,kind,stops.size(),access)
		var here=lot.to_global(spot)
		stops.append({"name":entry[0],"kind":kind,"x":here.x,"z":here.z,"buildings":game.rooms.size()-before})
		# El acceso llega por el borde más próximo y continúa hasta la calle interior.
		var turns=approach(p,access,half,kind)
		var gate=turns[0]
		var elbow=turns[1]
		approaches.append([game.flat(access),game.flat(elbow),game.flat(gate),game.flat(exit_point),here])
		if elbow!=gate: roads.path(game,elbow,gate,5.2)
		if elbow!=access: roads.path(game,elbow,access,5.2 if kind!="camp" else 2.8)
		if kind in ["pueblo","avenida"]:
			for end in [-1,1]:
				roads.path(game,p+Vector2(end*44,11),p+Vector2(end*half.x,11),5.2)
		else:
			roads.path(game,p+Vector2(-half.x,entry_z),p+Vector2(half.x,entry_z),5.2)
		clear_trees(mark.grow(4))
		if kind in ["pueblo","avenida"]:
			gardens.append([p,kind=="pueblo",avenues.plazas.gap(stops.size()-1)])
		clear_link(gate,elbow)
		clear_link(elbow,access)
		if kind not in ["camp","estacion"] and game.spawns.all(func(a):return a.distance_to(p)>=minf(half.x,55)+45):
			game.zones.append({"name":entry[0],"x":p.x,"z":p.y,"radius_m":minf(half.x,55),"buildings":game.rooms.size()-before})
	# Los patios portuarios deben quedar libres incluso tras regenerar las arboledas.
	for deck in game.docks:
		var west=deck.global_basis.x.x>0
		var center=deck.to_global(Vector3(-21,0,12) if west else Vector3(-26,0,0))
		var half=Vector2(13,11) if west else Vector2(27,27)
		clear_trees(reserve(Vector2(center.x,center.z),half))
	game.air.build(game)
	game.base_east.build(game)
	restore_woods()
	game.senales.build(game)
	print("Comarcas ",stops.size()," · edificios nuevos ",build_count)
	game=null

func reserve(p,half):
	var rect=Rect2(p-half,2*half)
	reserved.append(rect)
	return rect

func approach(p,access,half,kind):
	var axis=34 if kind=="campo" else (11 if kind in ["pueblo","avenida"] else 9)
	var gate=Vector2(clampf(access.x,p.x-half.x,p.x+half.x),p.y+axis)
	if kind in ["pueblo","avenida","guarnicion"]:
		var side=1 if access.x>p.x else -1
		gate.x=p.x+side*(49 if kind=="guarnicion" else 52)
		return [gate,Vector2(gate.x,access.y)]
	return [gate,gate]

func choose(target,half,kind):
	var nearby=[]
	for p in street_points:
		if p.distance_squared_to(target)<560*560 and game.island.shore_distance(p.x,p.y)>12:
			nearby.append(p)
	var tracks=[]
	for p in rail_points:
		if p.distance_squared_to(target)<540*540: tracks.append(p)
	var best=INF
	var result=[]
	for i in 330:
		var angle=i*2.39996
		var v=target+(Vector2.from_angle(angle)*(i*1.12)).round()
		if kind=="estacion":
			v=target+Vector2(-22, -20-i*2)
			if i>45: break
		if v.distance_to(target)>=best: continue
		var box=Rect2(v-half,half*2)
		var conflict=false
		for rect in reserved:
			if rect.intersects(box):
				conflict=true
				break
		if conflict:continue
		for point in tracks:
			if box.grow(5).has_point(point):
				conflict=true
				break
		if conflict:continue
		var nearest=Vector2.INF
		var dist=INF
		for point in nearby:
			var cost=point.distance_to(v+Vector2(0,half.y))
			if cost<dist:
				dist=cost
				nearest=point
		if dist>(550 if kind=="faro" else 370): continue
		var score=v.distance_to(target)+dist*0.64
		if kind=="faro": score+=absf(game.island.shore_distance(v.x,v.y)-30)*9
		if score>=best: continue
		for x in range(int(box.position.x),int(box.end.x)+10,10):
			for z in range(int(box.position.y),int(box.end.y)+10,10):
				var a=Vector2(minf(x,box.end.x),minf(z,box.end.y))
				if game.island.shore_distance(a.x,a.y)<8 or game.island.vegetation.blocked(a,game.mask,[]):
					conflict=true
					break
			if conflict:break
		if conflict:continue
		if nearest.y<v.y+5 and absf(nearest.x-v.x)<half.x: continue
		var turns=approach(v,nearest,half,kind)
		turns.append(nearest)
		for segment in 2:
			var a=turns[segment]
			var b=turns[segment+1]
			for j in range(0,ceili(a.distance_to(b)),3):
				var q=a.move_toward(b,j)
				if game.island.shore_distance(q.x,q.y)<4: conflict=true; break
				for old in reserved:
					if old.has_point(q): conflict=true; break
				if conflict:break
			if conflict:break
		if conflict:continue
		best=score
		result=[v,nearest]
	return result

func clear_trees(box):
	var cells=game.island.vegetation.cells
	for x in range(floori(box.position.x/100),floori(box.end.x/100)+1):
		for z in range(floori(box.position.y/100),floori(box.end.y/100)+1):
			var cell=cells.get(Vector2i(x,z),[])
			for i in range(cell.size()-1,-1,-1):
				var v=cell[i].origin
				if box.has_point(Vector2(v.x,v.z)): cell.remove_at(i)

func clear_link(a,b):
	for j in range(0,ceili(a.distance_to(b)),6):
		var v=a.move_toward(b,j)
		clear_trees(Rect2(v-Vector2.ONE*6,Vector2.ONE*12))

func building(lot,key,offset,face=1,paired=false,turn=0):
	var p=lot.position+game.flat(offset)
	game.plots.append(Vector2(p.x,p.z))
	build_count+=1
	if not BUILDINGS.has(key) and not Avenues.SHOPS.has(key):
		game.house(Vector2(p.x,p.z),face,build_count%9,false,build_count,0,key,paired,turn)
		return
	var site=roads.site(game,Vector2(p.x,p.z))
	site.rotation.y=turn*PI*.5 if turn else (PI if face<0 else 0.0)
	game.placed.append({"model":key,"x":p.x,"z":p.z,"yaw":site.rotation.y})
	if not turn: game.streets.pavement(site,build_count,paired)
	game.art.dress(site,key,build_count,false)
	if paired and not turn: game.patios.build(game,site,key)
	game.asset(site,key,Vector3.ZERO,BUILDINGS.get(key,Avenues.SHOPS.get(key)))

func populate(lot,kind,index,access):
	if kind=="avenida": return avenues.avenue(self,game,lot,index,true)
	if kind=="guarnicion":
		build_count+=3
		return Bases.new().populate(game,lot,index-ORIGINAL.size())
	var front=Vector3(0,0,9)
	if kind in ["hospital","policia","gas","fabrica","puesto"]: apron(lot)
	if kind in ["iglesia","hospital","policia","gas","puesto","estacion","faro","camp"]:
		for side in [-1,1]:
			for i in 4:
				var pos=Vector3(side*(7.5+i*1.65),0,-8.0+sin(i*2.9)*1.7)
				game.island.vegetation.forest.plant(lot,pos,i%2,0.67+i*0.14,1.22*i)
				game.art.materials.shadow(lot,pos,5,5,0.69)
	match kind:
		"pueblo":
			var houses=Localidad.HOMES[index+1]
			for i in 5:
				var key=houses[(i+index)%houses.size()]
				if i*18-36==avenues.plazas.gap(index):
					avenues.plazas.move_front(self,game,lot,key,index,true,false)
				else:
					building(lot,key,Vector2(i*18-36,0),1,true)
				building(lot,houses[(i+index+2)%houses.size()],Vector2(i*18-36,22),-1,true)
			# Arbolado y maleza al fondo de los patios, lejos de los umbrales.
			for side in [-1,1]:
				for j in 19:
					var backyard=Vector3(-41+4.5*j,0,11+side*(19.5+1.3*sin(j*2.7+index)))
					if side<0 and abs(backyard.x-avenues.plazas.gap(index))<10: continue
					var world=lot.to_global(backyard)
					game.art.field.woods(world)
					if (j+index)%3!=1:
						game.island.vegetation.forest.plant(lot,backyard,j%2,0.47+0.11*((j+index)%5),j*2.3)
						game.art.materials.shadow(lot,backyard,5,5,0.7)
			game.asset(lot,"bus-stop-shelter",Vector3(47.5,0,3),3.8)
			avenues.streetscape(game,lot,11,index,false)
			avenues.life.street(game,lot,11,index,false,avenues.plazas.gap(index))
			avenues.avenue(self,game,lot,index,false)
			front=Vector3(0,0,11)
			game.roads.append(PackedVector2Array([Vector2(lot.position.x-43,lot.position.z+11),Vector2(lot.position.x+43,lot.position.z+11)]))
		"granja":
			building(lot,"old-farmhouse",Vector2.ZERO)
			building(lot,"red-wooden-barn",Vector2(18,0))
			game.asset(lot,"grain-silo",Vector3(30,0,-2),6)
			game.asset(lot,"metal-farm-windmill",Vector3(-16,0,-7),4.6)
			game.asset(lot,"green-farm-tractor",Vector3(-12,0,4),4.6,0.55)
			for i in 6:
				game.asset(lot,"rectangular-hay-bale",Vector3(26+2*(i%3),0,3+floori(i/3.0)*1.8),1.5,0.2)
			for sx in [-1,1]:
				for sz in [-1,1]:
					field(lot,Vector3(44*sx,0,sz*43),index+sx+sz)
			# Setos discontinuos entre cultivos, dejando libre el camino de acceso.
			for side in [-1,1]:
				var verge=game.streets
				for k in 640:
					var dx=verge.rng.randf_range(-82,82)
					if abs(dx+lot.position.x-access.x)<5: continue
					var at=lot.to_global(Vector3(dx,0.025,side*(15+verge.rng.randfn()*1.35)))
					verge._tuft(at,verge.rng.randf_range(0.14,0.48),Color("898449"))
					if k%4==0: verge._fallen(at,5)
				verge._commit()
				for j in 32:
					var x=-78+j*5
					if abs(x)<10 or (j+index)%7==0: continue
					var edge=lot.to_global(Vector3(x,0,side*(16.0+0.46*sin(j*4.8))))
					if abs(edge.x-access.x)<5: continue
					game.art.field.verge(edge,3)
					if j%3==0:
						game.island.vegetation.forest.plant(game.art,edge,j%2,0.12+0.055*(j%5),j*1.7)
			for i in 17:
				var x=-80+i*10
				for side in [-1,1]:
					var pos=lot.to_global(Vector3(x,0,side*(15.4+sin(i)*0.7)))
					if abs(pos.x-access.x)<5: continue
					game.art.field.verge(pos,4)
					if i%4==0 and abs(x)>22:
						game.island.vegetation.forest.plant(lot,pos-lot.position,i%2,0.8+0.12*sin(i),i*0.35)
					elif abs(x)>18:
						game.prop(lot,"fence",pos-lot.position)
		"campo":
			stadium(lot)
			front=Vector3(0,0,34)
		"faro":
			building(lot,"red-lighthouse",Vector2.ZERO)
			for i in 19:
				var offset=Vector3(-15+i*1.64,0,-9+sin(i*1.8)*2.8)
				game.art.field.boulder(lot.to_global(offset))
			for i in 6:
				var loc=Vector3(-7.4,0,-4.2+i*1.45)
				game.art.field.verge(lot.to_global(loc),3)
		"iglesia": building(lot,"old-stone-church",Vector2.ZERO)
		"estacion":
			building(lot,"brick-train-station",Vector2.ZERO)
			# Arbolado y maleza al fondo de los patios, lejos de los umbrales.
			for side in [-1,1]:
				for j in 19:
					var backyard=Vector3(-41+4.5*j,0,11+side*(19.5+1.3*sin(j*2.7+index)))
					var world=lot.to_global(backyard)
					game.art.field.woods(world)
					if (j+index)%3!=1:
						game.island.vegetation.forest.plant(lot,backyard,j%2,0.47+0.11*((j+index)%5),j*2.3)
						game.art.materials.shadow(lot,backyard,5,5,0.7)
			game.asset(lot,"bus-stop-shelter",Vector3(11,0,4),3.75,PI/2)
		"hospital":
			building(lot,"abandoned-hospital-building",Vector2.ZERO)
			game.asset(lot,"white-ambulance",Vector3(11,0,3),5.5,0.35)
			game.art.field.concrete(lot.to_global(Vector3(-11,0,4)))
			game.block(lot,Vector3(-11,0,4),Vector3(4.9,2,0.54))
		"policia":
			building(lot,"police-station-building",Vector2.ZERO)
			game.asset(lot,"military-utility-4x4",Vector3(-11,0,4),4.8)
		"torre":
			building(lot,"airport-control-tower",Vector2.ZERO)
			game.asset(lot,"red-propeller-airplane",Vector3(-15,0,1),11,0.31)
			game.asset(lot,"red-propeller-airplane",Vector3(15,0,1),11,-0.48)
		"puesto":
			building(lot,"military-checkpoint",Vector2.ZERO)
			for sign_x in [-1,1]:
				game.asset(lot,"sandbag-wall-barricade",Vector3(10*sign_x,0,4),5)
		"gas":
			building(lot,"abandoned-gas-station",Vector2.ZERO)
			# Arbolado y maleza al fondo de los patios, lejos de los umbrales.
			for side in [-1,1]:
				for j in 19:
					var backyard=Vector3(-41+4.5*j,0,11+side*(19.5+1.3*sin(j*2.7+index)))
					var world=lot.to_global(backyard)
					game.art.field.woods(world)
					if (j+index)%3!=1:
						game.island.vegetation.forest.plant(lot,backyard,j%2,0.47+0.11*((j+index)%5),j*2.3)
						game.art.materials.shadow(lot,backyard,5,5,0.7)
			game.asset(lot,"bus-stop-shelter",Vector3(-12,0,5),3.7)
			game.prop(lot,"wagon",Vector3(9,0,4))
			game.block(lot,Vector3(9,0,4),Vector3(2.2,2,4.3))
		"fabrica":
			building(lot,"abandoned-factory-building",Vector2.ZERO)
			game.asset(lot,"forklift",Vector3(-12,0,4),4.3)
			game.asset(lot,"shipping-container",Vector3(12,0,-2),5.2)
		"camp":
			game.asset(lot,"survival-camping-tent",Vector3(-4,0,-1),3.3,0.8)
			game.asset(lot,"survival-camping-tent",Vector3(4,0,1),3.3,-1.7)
			game.asset(lot,"unlit-campfire-log-pile",Vector3.ZERO,1.2)
			game.art.field.luggage(lot.to_global(Vector3(2,0,-3)),index)
			game.block(lot,Vector3(2,0,-3),Vector3(2.2,2,1.4))
			front=Vector3(0,0,5)
	return front

func field(lot,at,index):
	var crop=MeshInstance3D.new()
	crop.mesh=PlaneMesh.new()
	crop.mesh.size=Vector2(82,52)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://bahia/cultivo.gdshader")
	mat.set_shader_parameter("soil",preload("res://public/materials/forest_floor_Diffuse.jpg"))
	mat.set_shader_parameter("wheat",preload("res://public/materials/aerial_grass_rock_Diffuse.jpg"))
	mat.set_shader_parameter("tint",Color(["c0a35a","8a9853","b48347","667c43"][posmod(index,4)]))
	crop.material_override=mat
	lot.add_child(crop)
	crop.position=at+Vector3.UP*0.02

func stadium(lot):
	game.yard(lot,Vector3.ZERO,Vector2(127,88),false)
	game.panel(lot,Vector3(0,0.025,0),Vector3(100,0.03,62),"668359","aerial_grass_rock")
	for sx in [-1,1]:
		game.asset(lot,"soccer-goal-net",Vector3(48*sx,0,0),6.5,-sx*PI/2)
		game.panel(lot,Vector3(sx*46,0.055,0),Vector3(0.16,0.02,58),"ddd9bb")
		game.panel(lot,Vector3(0,0.055,sx*29),Vector3(92,0.02,0.16),"ddd9bb")
		game.panel(lot,Vector3(sx*31,0.055,0),Vector3(0.16,0.02,30),"ddd9bb")
		for side in [-1,1]:
			game.panel(lot,Vector3(sx*38.5,0.055,side*15),Vector3(15,0.02,0.16),"ddd9bb")
	for j in range(-2,3):
		game.asset(lot,"stadium-bleacher-stand",Vector3(j*16,0,-36),15.6)
	game.panel(lot,Vector3(0,0.055,0),Vector3(0.15,0.02,58),"ddd9bb")
	for i in 48:
		var a=TAU*i/48
		game.panel(lot,Vector3(cos(a)*8,0.055,sin(a)*8),Vector3(0.16,0.02,1.08),"ddd9bb")
		lot.get_child(-1).rotation.y=-a

func test_approaches(actor,island):
	var passed=0
	for i in approaches.size():
		var route=approaches[i]
		var clear=true
		for j in range(1,route.size()):
			var a=route[j-1]
			var b=route[j]
			if a.distance_to(b)<0.001: continue
			if actor.test_move(Transform3D(Basis.IDENTITY,a),b-a):
				push_error(str(stops[i].name," tramo bloqueado ",a," → ",b))
				clear=false
			for k in range(0,ceili(a.distance_to(b)),2):
				var p=a.move_toward(b,k)
				if island.shore_distance(p.x,p.z)<=0:
					push_error(str(stops[i].name," tramo sumergido ",p))
					clear=false
					break
		if clear: passed+=1
	print("Accesos desde la red de caminos ",passed," / ",approaches.size())
	return passed==POINTS.size()

func restore_woods():
	# Las reservas originales se hicieron antes de tener parcelas individuales.
	var vegetation=game.island.vegetation
	var exclusion=reserved.duplicate()
	for link in game.links:
		var a=link[0]
		var b=link[1]
		for i in range(0,ceili(a.distance_to(b)),10):
			exclusion.append(Rect2(a.move_toward(b,i)-Vector2.ONE*10,Vector2.ONE*20))
	for p in rail_points: exclusion.append(Rect2(p-Vector2.ONE*12,Vector2.ONE*24))
	exclusion.append(Rect2(6230,6895,128,100))
	exclusion.append(Rect2(6730,4160,84,80))
	var by_tile={}
	for box in exclusion:
		for x in range(floori(box.position.x/100),floori(box.end.x/100)+1):
			for z in range(floori(box.position.y/100),floori(box.end.y/100)+1):
				var id=Vector2i(x,z)
				if not by_tile.has(id):by_tile[id]=[]
				by_tile[id].append(box)
	var rng=RandomNumberGenerator.new()
	rng.seed=88141
	var count=0
	for area in vegetation.RESERVAS.values():
		for x in range(int(area.x-area.z),int(area.x+area.z),10):
			for z in range(int(area.y-area.w),int(area.y+area.w),10):
				var p=Vector2(x+rng.randf_range(-4,4),z+rng.randf_range(-4,4))
				var tile=Vector2i(p/100)
				if rng.randf()>0.51+game.island.noise.get_noise_2dv(p*2.0)*0.65:continue
				if game.island.shore_distance(p.x,p.y)<15 or vegetation.blocked(p,game.mask,by_tile.get(tile,[])):continue
				var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.65,1.48))
				if not vegetation.cells.has(tile):vegetation.cells[tile]=[]
				vegetation.cells[tile].append(Transform3D(basis,game.flat(p)))
				count+=1
	var planted=0
	for garden in gardens:
		var origin=garden[0]
		var village=garden[1]
		var gap=garden[2] if village else 0
		# Los árboles bajos ocupan medianeras y patios, fuera de la plaza.
		for z in ([-40,-18,0,22] if village else [0,22]):
			for x in [-27,-9,9,27]:
				if z in [-18,0] and abs(x-gap)<11: continue
				if rng.randf()<.22: continue
				var p=origin+Vector2(x+rng.randf_range(-.38,.38),z+rng.randf_range(-2.6,2.6))
				planted+=plant_tree(p,rng,.39,.67)
		# Arboledas irregulares en los márgenes sin ocupar los accesos en X=±52.
		for x in range(-43,44,5):
			for z in ([34,41,48,-49] if village else [34,41]):
				var p=origin+Vector2(x+rng.randf_range(-1.6,1.6),z+rng.randf_range(-1.35,1.35))
				if rng.randf()<.63+.38*game.island.noise.get_noise_2dv(p*3.0):
					planted+=plant_tree(p,rng,.52,1.19)
	print("Árboles en jardines y lindes ",planted)
	var total=0
	for cell in vegetation.cells.values(): total+=cell.size()
	print("Árboles en claros ",count," · Total en celdas ",total)

func plant_tree(p,rng,low,high):
	var vegetation=game.island.vegetation
	if game.island.shore_distance(p.x,p.y)<6 or vegetation.blocked(p,game.mask,[]): return 0
	var tile=Vector2i(p/vegetation.TILE)
	var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(low,high))
	if not vegetation.cells.has(tile): vegetation.cells[tile]=[]
	vegetation.cells[tile].append(Transform3D(basis,game.flat(p)))
	return 1

func apron(lot):
	game.yard(lot,Vector3(0,0,1),Vector2(40,18),true)
	for side in [-1,1]:
		for i in 4:
			game.panel(lot,Vector3(side*(9.25+2.9*i),0.025,3.25),Vector3(0.09,0.01,5.5),"d6c997")
		for i in 3:
			game.prop(lot,"fence",Vector3(side*(9+5.5*i),0,-7))
			game.block(lot,Vector3(side*(9+5.5*i),0,-7),Vector3(5.4,2,0.4))
		for i in 4:
			game.art.field.verge(lot.to_global(Vector3(side*(8+3.2*i),0,-6.5)),4)
	game.art.field.luggage(lot.to_global(Vector3(-10,0,-3)),1)
	game.block(lot,Vector3(-10,0,-3),Vector3(2.2,2,1.4))
