extends RefCounted
const TUG="harbor-tugboat"
const RIB="rigid-inflatable-boat"
const MOTOR="small-motor-boat"
const BOLLARD="harbor-mooring-bollard"
const BUOY="red-navigation-buoy"
const RING="weathered-red-lifebuoy"
const OPEN="open-shipping-container"
const STEEL="40-foot-shipping-container"
const CRANE="mobile-crane"
const MODELS=[TUG,RIB,MOTOR,BOLLARD,BUOY,RING,OPEN,STEEL,CRANE]
var views=[]
var selected=-1
var held=false
var hulls=[]

func boat(game,deck,key,x,z,length,depth,yaw,list_angle):
	var at=Vector3(x,-depth,z)
	var pivot=Node3D.new()
	deck.add_child(pivot)
	pivot.position=at
	pivot.rotation=Vector3(0,yaw,list_angle)
	game.asset(pivot,key,Vector3.ZERO,length,0,false)
	hulls.append(pivot.global_position)

func pier(game,deck,industrial):
	for side in [-1,1]:
		for x in [1,13,25,31]:
			var at=Vector3(x,.05,side*3.39)
			game.asset(deck,BOLLARD,at,.55,0,false)
			game.block(deck,at,Vector3(.43,2,.43))
			game.art.materials.shadow(deck,at-Vector3.UP*.027,.94,.94,.64)
		for x in [4,16,28]:
			var post=Vector3(x,.17,side*4.12)
			game.art.field.put("tyre",deck.to_global(post),side*.12,Vector3.ONE*1.24)
		for x in range(-6,33,3):
			game.panel(deck,Vector3(x,.019,side*3.09),Vector3(1.92,.012,.105),"e4be73","concrete_moss")
		game.asset(deck,RING,Vector3(10,.17,side*3.55),.83,0,false)
		game.asset(deck,BUOY,Vector3(40,-.65,side*12),1.02,0,false)
	for i in 4:
		var spot=Vector3(14+4.7*i,.055,2.45 if i%2 else -2.47)
		var height=game.asset(deck,"wooden-crate",spot,1.15,.12*i)
		if i%2 and height!=null:
			game.asset(deck,"worn-cardboard-box",Vector3(spot.x,height+.034,spot.z),.68,.17,false)
		game.asset(deck,"wicker-laundry-basket" if not industrial else "trash-bag",spot+Vector3(1.13,0,.02),.71,.45,false)
	boat(game,deck,"fishing-trawler",22,-8.7,14,1.08,PI/2,.085)
	boat(game,deck,RIB,13,6.45,5.3,.55,1.47,-.07)
	boat(game,deck,MOTOR,26,6.97,6.4,.84,1.68,.18)
	if industrial:
		boat(game,deck,TUG,26,16,9.4,2.08,1.76,-.12)
		boat(game,deck,MOTOR,11,-15.4,6.2,1.32,.44,.49)
	else:
		boat(game,deck,"wooden-rowboat",6,-6.21,3.89,.65,1.31,-.29)
		boat(game,deck,TUG,42,1.7,8.8,1.94,.08,.21)
		game.yard(deck,Vector3(-21,0,12),Vector2(22,19),true)
		game.asset(deck,CRANE,Vector3(-19,.062,12),11.6,1.22)
		game.asset(deck,OPEN,Vector3(-28,.06,16),4.65,.08)
		game.asset(deck,"wooden-workbench",Vector3(-12,.065,6.8),2.2,.2)
		game.asset(deck,"ship-anchor",Vector3(-12,.065,11.2),2.31,-.32)
	views.append([deck.to_global(Vector3(20,0,0)),31.0])
	views.append([deck.to_global(Vector3(29,0,0)),19.0])
	if not industrial: views.append([deck.to_global(Vector3(-10,0,1)),39.0])

func freight(game,yard):
	game.asset(yard,CRANE,Vector3(10,.065,17),13.8,1.24)
	for i in 3:
		var pos=Vector3(31,.065,-20+i*5.7)
		var top=game.asset(yard,STEEL,pos,10.5)
		if i!=1 and top!=null:
			game.asset(yard,STEEL,Vector3(pos.x,top+.035,pos.z),10.5,PI)
		game.asset(yard,"shipping-container",pos+Vector3(10,0,0),5.2,PI/2)
		game.panel(yard,pos+Vector3(0,-.012,2.66),Vector3(13,.015,.14),"dec67e","concrete_moss")
	for i in 2:
		game.asset(yard,OPEN,Vector3(24+8*i,.065,20),5.6,-.09+i*.23)
		for j in 3:
			game.asset(yard,"wooden-crate",Vector3(22+i*8+j*1.45,.065,15.8),1.22,.18*j)
	for i in 13:
		game.panel(yard,Vector3(20+i*2,.066,-3),Vector3(.23,.018,1.5),"d5b556","concrete_moss")
		yard.get_child(-1).rotation.y=.54
	views.append([yard.to_global(Vector3(19,0,0)),54.0])
	views.append([yard.to_global(Vector3(26,0,1)),31.0])

func verify(game):
	for p in hulls:
		if game.island.shore_distance(p.x,p.z)>=0:
			push_error(str("Casco en tierra ",p))
			return false
	for deck in game.docks:
		for side in [-1,1]:
			var start=deck.to_global(Vector3(-8,0,side*1.0))
			if game.body.test_move(Transform3D(Basis.IDENTITY,start),deck.global_basis.x*40):
				push_error(str("Paso lateral bloqueado ",start))
				return false
	print("Cascos sobre agua ",hulls.size()," · pasos laterales 4")
	return hulls.size()==10 and views.size()==7
