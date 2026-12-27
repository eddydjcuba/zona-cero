extends RefCounted
const Mercado=preload("res://bahia/mercados.gd")
const Localidad=preload("res://bahia/identidades.gd")
## Coordenadas locales. La franja central de cinco metros queda transitable.
var crossings=[]
var entries=[]
var shelters=[]

func cutaway(point):
	for shelter in shelters:
		var delta=shelter[1]-point
		var half=shelter[2]*.5
		var entry=maxf(delta.x-half.x,delta.z-half.z)
		var exit_dist=minf(delta.x+half.x,delta.z+half.z)
		shelter[0].visible=not (entry<exit_dist and exit_dist>0 and entry<shelter[2].y-.25)


func gap(index):
	return (index%3-1)*18

func move_front(region,game,lot,key,index,upper,urban):
	var x=0 if urban else gap(index)
	var old_z=0 if upper else -18
	var empty=region.roads.site(game,Vector2(lot.position.x+x,lot.position.z+old_z))
	empty.rotation.y=0.0 if upper else PI
	game.streets.pavement(empty,index,true)
	# Alternar esquinas opuestas con dos fachadas sobre una calle lateral.
	var side=1 if index%2==0 else -1
	if not upper and index%3!=0: side=-side
	var depth=-26 if urban else (0 if upper else -18)
	var corner=Vector2(side*(11 if urban else 63),depth)
	region.building(lot,key,corner,1,true,-side)
	var doorway=game.rooms.back()
	var doorstep=doorway.door
	var walk=8.3-doorway.z
	game.finish_mesh(lot,Vector3(corner.x-side*(doorway.z+walk*.5),.045,depth),Vector3(walk,.05,2.2),"concrete_pavement","bbb3a9",3.6)
	var street=lot.to_global(Vector3(corner.x-side*11,0,depth))
	entries.append([street,doorstep])
	return street

func plaza(region,game,lot,index,urban):
	var x=0 if urban else gap(index)
	var a=Vector2(lot.position.x+x,lot.position.z+11)
	var b=a-Vector2(0,37 if urban else 40)
	var side=1 if index%2==0 else -1
	var path=[game.flat(a),game.flat(b)]
	if urban:
		var bend=b-Vector2(side*52,0)
		var outlet=Vector2(bend.x,a.y)
		region.roads.path(game,b,bend,5.7)
		region.roads.path(game,bend,outlet,5.7)
		path.append(game.flat(bend))
		path.append(game.flat(outlet))
		game.yard(lot,Vector3(-side*23,.006,-33),Vector2(34,17),true)
		for i in 4:
			var parking=Vector3(-side*(12+i*7),.018,-34)
			game.yard(lot,parking,Vector2(7.1,9),true)
			game.panel(lot,parking+Vector3(3.22,.029,0),Vector3(.12,.015,6.3),"cfbf8b")
			if (i+index)%3!=0:
				game.asset(lot,"rusty-old-pickup-truck" if i%2 else "rusty-abandoned-car",parking+Vector3.UP*.055,4.48,.17*sin(index+i))
		for j in 7:
			var spot=Vector3(-side*(10+6*j),0,-41)
			game.island.vegetation.forest.plant(lot,spot,j%2,.7+sin(j)*.13,j*1.8)
			game.art.field.woods(lot.to_global(spot))
		for k in 9:
			var tree=Vector3(side*(13+4*k),0,-13-3*sin(index+k))
			game.island.vegetation.forest.plant(lot,tree,k%2,.46+.1*(k%4),k*1.7)
			game.art.field.woods(lot.to_global(tree))
	else:
		for flank in [-1,1]:
			for j in 8:
				var outer=Vector3(flank*(71+sin(j)),0,j*6-31)
				game.art.field.woods(lot.to_global(outer))
				if j%3!=0: game.island.vegetation.forest.plant(lot,outer,j%2,.52+.12*(j%4),j*1.4)
	crossings.append(path)
	game.roads.append(PackedVector2Array([a,b]))
	var style=Localidad.SQUARES[index+1]
	var garden=index+1 in [22,29,42,53,55]
	var quay=index+1 in [25,26,54]
	var depot=index+1 in [21,27,28,51,52]
	# Las bandas laterales abren un crucero en el jardín, o bahías alternas
	# de carga en los mercados. El eje de paso siempre mide al menos 4,8 m.
	for j in 10:
		var crosswalk=garden and j in [4,5]
		var surface=Localidad.PAVING if crosswalk else style[0]
		var tone="c7bea7" if crosswalk else style[1]
		game.finish_mesh(lot,Vector3(x,.046,3.55-2.76*j),Vector3(15.6,.06,2.755),surface,tone,3.8)
	var promenade=Localidad.STONE_ROAD if style[0]==Localidad.PAVING else Localidad.PAVING
	game.finish_mesh(lot,Vector3(x,.078,-8.9),Vector3(4.86,.012,27.6),promenade,"aba799" if depot else "c1baaa",3.3)
	for edge in [-1,1]:
		var offset=edge*side*(2.5 if depot else (1.65 if quay else 0.0))
		var focus=Vector3(x+edge*5,.11,-9+offset)
		game.finish_mesh(lot,Vector3(x+edge*2.44,.087,-8.9),Vector3(.34,.016,27.6),"concrete_pavement","948b7f",2.0)
		if garden:
			for sign_z in [-1,1]:
				var bed=focus+Vector3(1.13*edge,.07,sign_z*4.66)
				game.panel(lot,bed,Vector3(1.6,.21,2.9),"75604c","wood_planks_dirt")
				game.block(lot,bed,Vector3(1.6,.55,2.9))
				for i in [-1,0,1]:
					game.art.field.verge(lot.to_global(bed+Vector3(0,.11,i*.87)),4)
		elif quay:
			game.panel(lot,focus-Vector3.UP*.032,Vector3(4.72,.028,6.6),"ae9b85","wood_planks_dirt")
		elif depot:
			for sign_z in [-1,1]:
				game.panel(lot,focus+Vector3(0,-.03,sign_z*3.1),Vector3(4.8,.015,.12),"c7af77","concrete_moss")
		else:
			game.finish_mesh(lot,focus-Vector3.UP*.03,Vector3(4.8,.014,5.8),Localidad.STONE_ROAD,"bca584",3.2)
		for j in 13:
			var border=Vector3(x+edge*7.84,.06,3.25-j*2.05)
			game.panel(lot,border,Vector3(.22,.15,2.02),"948872","concrete_moss")
			if (j+index)%3!=0: game.art.field.verge(lot.to_global(border+Vector3(edge*.33,0,0)),3)
		for k in [-1,1]:
			var spot=Vector3(x+edge*5,.106,-9+k*10)
			if Mercado.stand(game,lot,index+1,edge,k,side,spot): continue
			if k==edge*side or index+1 in [21,27,28,51]:
				Localidad.landmark(game,lot,style[4],spot,edge)
				if style[4]!="wooden-canoe":
					game.art.field.verge(lot.to_global(spot+Vector3(edge*.64,0,.32)),3)
				continue
			game.panel(lot,spot,Vector3(2.2,.29,2.2),"968261","wood_planks_dirt")
			game.block(lot,spot,Vector3(2.2,1,2.2))
			game.island.vegetation.forest.plant(lot,spot,1,.5+.08*k,index+k)
			game.art.field.verge(lot.to_global(spot+Vector3.UP*.16),3)
			game.asset(lot,"wooden-park-bench",spot-Vector3(0,0,k*2.36),1.93,-edge*PI/2)
		Localidad.landmark(game,lot,style[2 if edge==side else 3],focus,edge)

func verify(actor):
	var passed=0
	if shelters.is_empty(): return false
	for shelter in shelters:
		cutaway(shelter[1])
		if shelter[0].visible: return false
		cutaway(Vector3.ZERO)
		if not shelter[0].visible: return false
	print("Quioscos con recorte ",shelters.size())
	for route in crossings+entries:
		var clear=true
		for i in range(1,route.size()):
			if actor.test_move(Transform3D(Basis.IDENTITY,route[i-1]),route[i]-route[i-1]):
				push_error(str("Bloqueo en plaza o lateral ",route[i-1]," → ",route[i]))
				clear=false
		if clear: passed+=1
	print("Plazas y accesos laterales ",passed," / ",crossings.size()+entries.size())
	return passed==42 and entries.size()==26
