extends RefCounted
## Recintos planos de 104 × 76 m. El vial de este a oeste pasa por Z=9.
const POINTS = [
	["Destacamento del aeródromo",2250,2200,"guarnicion"],
	["Cuartel del pinar",2950,3020,"guarnicion"],
	["Batería de la sierra",4970,2080,"guarnicion"],
	["Parque móvil de la cantera",6040,4690,"guarnicion"],
	["Reserva de poniente",2120,5360,"guarnicion"],
	["Depósito del valle",4640,4920,"guarnicion"]
]
const BARRACKS = "military-barracks-building"
const POST = "military-checkpoint"
const GARAGE = "quonset-hut-garage"
const BUNKER = "concrete-bunker"
const TRUCK = "army-cargo-truck"
const APC = "armored-personnel-carrier"
const JEEP = "military-utility-4x4"
# Dos fachadas al norte del vial y otra frente a ellas. El tercer patio
# cambia de lado y de uso para que el cruce no sea idéntico en cada base.
const PLANS = [
	[["aircraft-hangar",POST,BARRACKS],"military-transport-helicopter",13.0],
	[[BARRACKS,BARRACKS,POST],JEEP,4.6],
	[[BUNKER,POST,BUNKER],APC,6.6],
	[[GARAGE,GARAGE,POST],TRUCK,7.2],
	[[BARRACKS,BUNKER,GARAGE],APC,6.6],
	[[GARAGE,BARRACKS,POST],TRUCK,7.2]
]

func populate(game,lot,index):
	var variant=posmod(index,POINTS.size())
	var plan=PLANS[variant]
	var side=1 if variant%2==0 else -1
	var offsets=[Vector2(-side*22,-8),Vector2(side*17,-6),Vector2(-side*(8+variant*3),24)]
	for i in offsets.size():
		var at=lot.to_global(game.flat(offsets[i]))
		var p=Vector2(at.x,at.z)
		game.plots.append(p)
		game.house(p,-1 if i==2 else 1,0,true,index+i,5,plan[0][i])

	# Vallado de retaguardia con salidas a pie por ambos flancos.
	for end in [-1,1]:
		var z=-34 if end<0 else 35
		for j in range(-7,8):
			if j==side*5: continue
			var pos=Vector3(j*5.5,0,z)
			game.prop(lot,"fence",pos)
			game.block(lot,pos,Vector3(5.5,2,.35))
		for k in 3:
			var pos=Vector3(end*42,0,-29+k*5.5)
			game.prop(lot,"fence",pos,PI/2)
			game.block(lot,pos,Vector3(.35,2,5.5))
		for flank in [-1,1]:
			game.asset(lot,"sandbag-wall-barricade",Vector3(end*40,0,9+flank*7),5.2,PI/2)

	# Bahías de servicio, sin invadir el paso central ni las puertas.
	var pad=Vector3(side*22,0,23)
	game.yard(lot,pad,Vector2(21,17),true)
	game.asset(lot,plan[1],pad,plan[2],side*.31)
	var rear=Vector3(-side*16,0,-25)
	game.yard(lot,rear,Vector2(27,12),true)
	for j in 2:
		var key="shipping-container" if variant in [3,5] or j==0 else JEEP
		game.asset(lot,key,rear+Vector3(j*11-5,0,0),6.2 if key!=JEEP else 4.6,j*PI/2)
	if variant in [1,4]:
		game.asset(lot,"metal-water-tower",Vector3(side*10,0,-25),5.2)
	else:
		game.asset(lot,TRUCK if variant!=2 else APC,Vector3(side*10,0,-25),7.1,-side*.34)
	for j in 4:
		var pos=Vector3(side*(23+3*j),0,-24+(j%2)*2)
		game.prop(lot,"crate",pos)
		game.block(lot,pos,Vector3(2.2,2,1.4))
	# Carril de suministros y accesos a la calzada, sin modificar la navegación.
	game.yard(lot,Vector3(0,.004,-9),Vector2(7,36),true)
	game.yard(lot,Vector3(0,.006,-25),Vector2(69,10),true)
	for offset in offsets:
		game.yard(lot,Vector3(offset.x,.004,9+sign(offset.y-9)*5),Vector2(5,10),false)
	game.yard(lot,Vector3(pad.x,.004,13),Vector2(8,9),true)
	for direction in [-1,1]:
		for k in 7:
			game.panel(lot,Vector3(direction*2.45,.036,3-3.2*k),Vector3(.13,.012,1.63),"c4ad70")
		for k in 6:
			var spot=Vector3(direction*(36.4+sin(k)),0,-13+5.75*k)
			if abs(spot.z-9)<5: continue
			game.art.field.woods(lot.to_global(spot))
			if k%2==0:
				game.island.vegetation.forest.plant(lot,spot,(k/2)%2,.45+.09*k,k*1.8)
				game.art.materials.shadow(lot,spot,4,4,.67)
		for k in 3:
			var stock=Vector3(direction*(5.55+.4*(k%2)),0,-13.8+4.7*k)
			game.art.field.luggage(lot.to_global(stock),variant+k)
			game.block(lot,stock,Vector3(2.2,1.9,1.4))
		for line in range(-6,7):
			if abs(line*5.5-side*27.5)<4: continue
			game.art.field.verge(lot.to_global(Vector3(line*5.5,0,direction*33)),3)
	if variant==0:
		# Helipuerto, pintado al ras de la plataforma.
		for dx in [-1.6,1.6]:
			game.panel(lot,pad+Vector3(dx,.034,0),Vector3(.45,.015,5.5),"dfd7b6")
		game.panel(lot,pad+Vector3(0,.034,0),Vector3(3.2,.015,.43),"dfd7b6")
	else:
		for j in [-1,1]:
			game.panel(lot,pad+Vector3(j*3,.034,0),Vector3(.12,.015,11),"dec990")
			if variant in [1,4]:
				game.asset(lot,"survival-camping-tent",pad+Vector3(j*6,0,2),3.8,j*PI*.5)
			else:
				game.asset(lot,JEEP,pad+Vector3(j*6,0,0),4.5,-.2)
	return Vector3(0,0,9)
