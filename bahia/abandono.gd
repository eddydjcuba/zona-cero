extends RefCounted
## Elementos fijos de la calle. Las coordenadas son locales al solar.
const CAR = "rusty-abandoned-car"
const TRUCK = "rusty-old-pickup-truck"
const BUS = "rusty-abandoned-bus"
const TRASH = "trash-bag"
const BOX = "worn-cardboard-box"
const CONE = "orange-traffic-cone"
const STOP = "red-octagonal-stop-sign"
const WARNING = "warning-road-sign"
const SIGNAL = "street-traffic-light"

func street(game,lot,z,index,commercial,gap):
	var rng=RandomNumberGenerator.new()
	rng.seed=58103+index*283+(97 if commercial else 0)
	# Entre dos portales hay 18 m. Concentrar los restos en dos o tres
	# huecos y conservar siempre el eje central y las dos bocacalles.
	var clear_slot=rng.randi_range(0,3)
	var bus_slot=(clear_slot+1)%4
	for j in 4:
		var x=-27+18*j
		if absf(x-gap)<7: continue
		var side=1 if rng.randf()>.5 else -1
		if j!=clear_slot and (commercial or j!=(clear_slot+2)%4):
			var bus=commercial and index%3==0 and j==bus_slot
			var kind=BUS if bus else (CAR if rng.randf()<.59 else TRUCK)
			var span=6.35 if bus else (4.02 if kind==CAR else 4.44)
			var skew=.018 if bus else .082
			var at=Vector3(x+rng.randf_range(-1.6,1.6),.046,z+side*2.14)
			var yaw=side*PI*.5+rng.randf_range(-skew,skew)
			_vehicle(game,lot,at,kind,span,yaw)
			var tail=at-Vector3(side*(span*.5+.72),.035,0)
			if bus or (j+index)%3==0:
				for k in 2:
					_small(game,lot,CONE,tail+Vector3(-side*.65*k,0,-side*.35*k),.39,.7*k)
			else:
				game.art.field.put("tyre",lot.to_global(tail),yaw,Vector3.ONE*1.14,true)
		# En el bordillo opuesto, lejos de las jardineras y del paso peatonal.
		if j==clear_slot or j==bus_slot or rng.randf()<.4:
			_rubbish(game,lot,Vector3(x+side*3.84,.011,z-side*2.87),rng)
	for end in [-1,1]:
		var kind=SIGNAL if commercial and end>0 else (STOP if end>0 or commercial else WARNING)
		# Aprovechar la esquina sin contenedor al otro lado del paso de cebra.
		var at=Vector3(end*42.45,.072,z-end*3.96)
		var span=.69 if kind==SIGNAL else (.97 if kind==STOP else .73)
		game.asset(lot,kind,at+Vector3.UP*.035,span,-end*PI*.5,false)
		game.block(lot,at,Vector3(.2,2.2,.2))
		game.art.materials.shadow(lot,at,.65,.65,.54)

func frontage(game,lot,index):
	# Frentes antiguos de 18 m con la calle a ocho metros de la fachada.
	var rng=RandomNumberGenerator.new()
	rng.seed=roundi(lot.position.x*217+lot.position.z*53)+index
	if rng.randf()<.43:
		var side=1 if rng.randf()<.5 else -1
		var at=Vector3(side*4.69,.046,6.03)
		_vehicle(game,lot,at,CAR if rng.randf()<.6 else TRUCK,3.91,PI*.5+rng.randf_range(-.06,.06))
		_rubbish(game,lot,Vector3(-side*5.27,.011,5.46),rng)
	else:
		_rubbish(game,lot,Vector3(rng.randf_range(-6.3,-3.4),.011,5.5),rng)

func _vehicle(game,lot,at,key,span,yaw):
	game.asset(lot,key,at,span,yaw)
	var width=span*(.35 if key==BUS else .44)
	var shade=game.art.materials.shadow(lot,at-Vector3.UP*.035,width*1.6,span*1.31,.82)
	shade.rotation.y=yaw

func _small(game,lot,key,base,span,yaw):
	game.asset(lot,key,base+Vector3.UP*.035,span,yaw,false)
	game.art.materials.shadow(lot,base,span*1.48,span*1.36,.59)

func _rubbish(game,lot,base,rng):
	var count=rng.randi_range(2,4)
	for i in count:
		var p=base+Vector3((i-1)*.56,0,rng.randf_range(-.17,.17))
		var key=BOX if i==1 and rng.randf()<.65 else TRASH
		_small(game,lot,key,p,rng.randf_range(.32,.52),rng.randf_range(0,TAU))
