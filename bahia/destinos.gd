extends RefCounted

func site(game,p):
	var lot=StaticBody3D.new()
	game.island.add_child(lot)
	lot.position=game.flat(p)
	return lot

func path(game,a,b,width):
	var segment=site(game,(a+b)*0.5)
	segment.rotation.y=-a.direction_to(b).angle()
	game.yard(segment,Vector3.ZERO,Vector2(a.distance_to(b)+width,width),false)
	game.roads.append(PackedVector2Array([a,b]))
	game.links.append([a,b])

func dock(game,shore,direction):
	var deck=site(game,shore)
	deck.rotation.y=0 if direction>0 else PI
	game.panel(deck,Vector3(10,-0.14,0),Vector3(48,0.30,8),"c8ae8a","wood_planks_dirt")
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(48,0.30,8)
	shape.position=Vector3(10,-0.14,0)
	deck.add_child(shape)
	for x in range(-8,35,6):
		for side in [-1,1]:
			var pos=Vector3(x,-0.35,side*3.82)
			game.panel(deck,pos,Vector3(0.38,2.15,0.38),"755d47","weathered_plank_siding")
			game.block(deck,Vector3(x,0,side*3.82),Vector3(0.4,1.5,0.4))
	game.asset(deck,"fishing-trawler",Vector3(22,-1.08,-7.8),14,PI/2,false)
	game.art.field.luggage(deck.to_global(Vector3(8,0,2.1)),2)
	game.block(deck,Vector3(8,0,2.1),Vector3(2.2,2,1.4))
	game.roads.append(PackedVector2Array([shore,shore+Vector2(direction*34,0)]))
	game.docks.append(deck)

func building(game,origin,sector):
	for offset in [Vector2.ZERO,Vector2(20,0),Vector2(-20,0),Vector2(0,-20),Vector2(20,-20)]:
		var v=origin+offset
		if game.clear_plot(v,8):
			game.house(v,1,2 if sector==8 else 5,false,1,sector)
			game.plots.append(v)
			return v
	game.valid=false
	push_error("Parcela no disponible "+str(origin))
	return origin

func build(game):
	var quarry=Vector2(6750,4200)
	var q=site(game,quarry)
	game.yard(q,Vector3(30,0,-1),Vector2(47,42),false)
	game.asset(q,"yellow-excavator",Vector3(19,0,1),9.4,0.63)
	game.asset(q,"dump-truck",Vector3(34,0,3),8.3,-0.7)
	var rng=RandomNumberGenerator.new()
	rng.seed=841
	for i in 56:
		var p=Vector3(rng.randf_range(10,46),0,rng.randf_range(9,16))
		if i%3==0: p=Vector3(rng.randf_range(38,48),0,rng.randf_range(-6,8))
		if not game.clear_plot(quarry+Vector2(p.x,p.z),0):continue
		game.art.field.boulder(q.to_global(p))
		game.block(q,p,Vector3(1.6,2,1.4))
	building(game,quarry+Vector2(32,-29),7)
	game.starts.append(q.to_global(Vector3(26,0,2)))
	var clinic=building(game,Vector2(4132,6444),8)
	var ward=site(game,clinic)
	game.asset(ward,"white-ambulance",Vector3(8,0,6),5.7,0.42)
	game.art.field.concrete(ward.to_global(Vector3(-6,0,9)))
	game.block(ward,Vector3(-6,0,9),Vector3(4.9,2,0.5))
	path(game,clinic+Vector2(0,6),Vector2(4100,6470),6)
	game.starts.append(ward.to_global(Vector3(1,0,8)))
	var port=Vector2(6278,6942)
	dock(game,port,-1)
	path(game,port+Vector2(10,0),Vector2(6750,7050),9)
	var yard=site(game,port)
	game.yard(yard,Vector3(26,0,0),Vector2(52,52),true)
	game.asset(yard,"port-container-crane",Vector3(12,0,-13),20,PI/2)
	game.asset(yard,"forklift",Vector3(16,0,6),4.1,0.7)
	for i in 4:
		game.asset(yard,"shipping-container",Vector3(28+i*5,0,11),4.3)
	building(game,port+Vector2(58,-15),9)
	game.starts.append(yard.to_global(Vector3(7,0,0)))
	game.starts.append(Vector3(4100,0,5850))
	game.art.field.luggage(yard.to_global(Vector3(12,0,3)),1)
	game.block(yard,Vector3(12,0,3),Vector3(2.2,2,1.4))
	game.art.field.concrete(yard.to_global(Vector3(4,0,-5)))
	game.block(yard,Vector3(4,0,-5),Vector3(4.9,2,0.5))
	var west=Vector2(1866,6946)
	dock(game,west,1)
	path(game,Vector2(1548,6850),west-Vector2(10,0),6)
	for i in 4:
		var pos=game.starts[i+7]
		game.zones.append({"name":game.sites[i+7],"x":pos.x,"z":pos.z,"radius_m":[64,48,79,25][i],"buildings":int(i<3)})
	game.streets.join_tiles()
	streets(game)
	airstrip(game)
	for x in [980,7080]:
		var depot=site(game,Vector2(x,4000))
		game.yard(depot,Vector3(7,0,0),Vector2(9,32),true)
		game.asset(depot,"railroad-crossing-signal",Vector3(3,0,-3),1.46)
		game.art.field.luggage(depot.to_global(Vector3(6,0,-6)),0)
		game.block(depot,Vector3(6,0,-6),Vector3(2.2,2,1.4))
		game.asset(depot,"shipping-container",Vector3(7,0,10),4.4)


func streets(game):
	var rows={}
	for point in game.streets.frontages:
		var row=roundi(point.y)
		if not rows.has(row): rows[row]=[]
		rows[row].append(point.x)
	for row in rows:
		var xs=rows[row]
		xs.sort()
		var first=xs[0]
		for i in xs.size():
			if i+1<xs.size() and xs[i+1]-xs[i]<19: continue
			var left=Vector2(first-8,row)
			var right=Vector2(xs[i]+8,row)
			var best=INF
			var start=left
			var end=left
			for line in game.roads:
				for p in line:
					if abs(p.y-row)>95 or p.x<left.x-95 or p.x>right.x+95: continue
					var candidate=Geometry2D.get_closest_point_to_segment(p,left,right)
					var distance=p.distance_to(candidate)
					if distance>=best: continue
					var blocked=false
					for v in game.plots:
						if v.distance_to(Geometry2D.get_closest_point_to_segment(v,p,candidate))<6.5:
							blocked=true
							break
					if blocked: continue
					for j in range(0,ceili(distance)+1,3):
						var q=candidate.move_toward(p,j)
						if game.island.shore_distance(q.x,q.y)<3: blocked=true
					if not blocked:
						best=distance
						start=candidate
						end=p
			if best<INF and best>0.5: path(game,start,end,6.2)
			game.roads.append(PackedVector2Array([left,right]))
			if i+1<xs.size():first=xs[i+1]

func airstrip(game):
	var runway=site(game,Vector2(1490,1610))
	game.yard(runway,Vector3.ZERO,Vector2(38,608),true)
	path(game,Vector2(1490,1750),Vector2(1592,1750),11)
	for z in range(-258,260,12):
		game.panel(runway,Vector3(0,0.025,z),Vector3(0.38,0.012,6),"e7ded0")
	for side in [-1,1]:
		game.panel(runway,Vector3(side*13,0.025,0),Vector3(0.26,0.012,544),"e7ded0")
		for i in 10:
			game.panel(runway,Vector3(-10.8+2.4*i,0.026,side*269),Vector3(1.15,0.012,13),"e7ded0")
	game.roads.append(PackedVector2Array([Vector2(1490,1336),Vector2(1490,1884)]))
