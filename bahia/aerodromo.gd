extends RefCounted
const CARGO="military-cargo-plane"
const TWIN="light-twin-engine-airplane"
const JET="jet-trainer-aircraft"
const TUG="aircraft-tow-tug"
const FUEL="aircraft-fuel-tanker-truck"
const CART="airport-baggage-cart"
const WIND="airport-windsock"
const POWER="aircraft-ground-power-unit"
const MODELS=[CARGO,TWIN,JET,TUG,FUEL,CART,WIND,POWER]
const HANGARS=[1470,1502,1534,1566]
const VIEWS=[
	["Plataforma oeste",1429,1518,64],
	["Transporte abandonado",1436,1479,42],
	["Talleres",1406,1534,31],
	["Repostaje",1432,1576,37],
	["Rodaje sur",1472,1660,47],
	["Umbral norte",1490,1350,53],
	["Avioneta accidentada",1489,1845,34]]
var selected=-1
var held=false
var doors=[]
var planes=0

func aircraft(game,key,x,z,length,yaw,bank=0.):
	var lot=game.regions.roads.site(game,Vector2(x,z))
	lot.rotation.y=yaw
	var shell=Node3D.new()
	lot.add_child(shell)
	shell.rotation.z=bank
	game.asset(shell,key,Vector3.UP*.08,length,0,false)
	# El fuselaje y las alas dejan libres las esquinas del estacionamiento.
	game.block(lot,Vector3.ZERO,Vector3(length*.22,2,length*.88))
	game.block(lot,Vector3.ZERO,Vector3(length*.89,2,length*.19))
	game.art.materials.shadow(lot,Vector3.UP*.064,length*.54,length*1.09,.72)
	game.art.materials.shadow(lot,Vector3.UP*.065,length*1.12,length*.36,.59)
	for side in [-1,1]:
		var edge=Vector3(side*length*.43,.09,length*.14)
		game.art.field.verge(lot.to_global(edge),3)
		game.asset(lot,"worn-cardboard-box",edge+Vector3(0,0,.95),.57,side*.2,false)
	# Pérdidas de aceite y restos del tren de aterrizaje.
	for j in 4:
		var leak=Vector3(sin(j*3.7)*length*.14,.07,cos(j*1.84)*length*.28)
		var stain=game.art.materials.shadow(lot,leak,1.6+j*.42,1.14+j*.35,.91)
		stain.rotation.y=j*1.78
	var debris=lot.to_global(Vector3(length*.28,.09,-length*.28))
	game.art.field.put("tyre",debris,.52,Vector3.ONE*1.2,true)
	game.art.field.put("drum",debris+Vector3(1,0,.6),.17,Vector3.ONE,true)
	planes+=1

func build(game):
	var region=game.regions
	var roads=region.roads
	var strip=roads.site(game,Vector2(1490,1610))
	region.clear_trees(region.reserve(Vector2(1430,1556),Vector2(63,151)))
	region.clear_trees(region.reserve(Vector2(1518,1847),Vector2(16,22)))
	# Plataforma de mantenimiento y calles de rodaje. Se conserva el eje de pista.
	game.yard(strip,Vector3(-68,0,-54),Vector2(102,286),true)
	for z in [-178,-4,60]:
		game.yard(strip,Vector3(-32,.003,z),Vector2(68,15),true)
		game.panel(strip,Vector3(-32,.069,z),Vector3(61,.012,.18),"e5b950","concrete_moss")
		for j in 6:
			game.panel(strip,Vector3(-24,.071,z-5+j*2),Vector3(.38,.012,1.2),"ebc769")
	for z in HANGARS:
		var pos=Vector2(1388,z)
		var bay=roads.site(game,pos)
		bay.rotation.y=PI/2
		game.plots.append(pos)
		game.placed.append({"model":"aircraft-hangar","x":pos.x,"z":pos.y,"yaw":bay.rotation.y})
		game.asset(bay,"aircraft-hangar",Vector3.ZERO,19.5)
		doors.append(game.rooms.back().door)
		for side in [-1,1]:
			game.panel(bay,Vector3(side*8,.061,12),Vector3(.16,.012,8),"d9c37e")
			game.asset(bay,"orange-traffic-cone",Vector3(side*7.56,.086,11),.44,0,false)
		game.asset(bay,"wooden-crate",Vector3(10.9,.07,5),1.43,.17)
		game.asset(bay,POWER,Vector3(-10.7,.07,6.4),2.39,.36)
		game.art.field.luggage(bay.to_global(Vector3(10.5,.06,8)),1)
		game.art.field.verge(bay.to_global(Vector3(-10,0,-3)),4)
	for z in range(-167,77,8):
		game.panel(strip,Vector3(-87,.061,z),Vector3(.18,.012,4.2),"ded4ab","concrete_moss")
	for side in [-1,1]:
		for z in range(-272,273,16):
			var pos=Vector3(15.45*side,.07,z)
			game.panel(strip,pos+Vector3.UP*.14,Vector3(.19,.32,.19),"545553")
			game.panel(strip,pos+Vector3.UP*.35,Vector3(.23,.13,.23),"ecba59")
			if z%48==0: game.art.field.verge(strip.to_global(Vector3(18.6*side,0,z)),4)
		for end in [-1,1]:
			for j in 8:
				var stripe=Vector3(side*(2.8+j*.19),.065,end*(210-j*4.4))
				game.panel(strip,stripe,Vector3(.14+.03*j,.009,4.31),"49453f","worn_asphalt")
			for j in 3:
				game.panel(strip,Vector3(side*8.1,.064,end*(237-j*25)),Vector3(2.8,.01,9),"d7d3bd","concrete_moss")
		game.asset(strip,WIND,Vector3(side*22,.05,side*224),2.6,side*.83)
	aircraft(game,CARGO,1430,1470,29,.31,-.037)
	aircraft(game,TWIN,1422,1510,13,-.78)
	aircraft(game,JET,1448,1528,12,1.15,.085)
	aircraft(game,TWIN,1419,1563,14,1.46,-.13)
	aircraft(game,CARGO,1425,1642,31,-.66,.043)
	aircraft(game,JET,1450,1686,12.4,.46)
	aircraft(game,TWIN,1504,1846,14,.72,.19)
	for v in [[FUEL,-40,-146,8.6,.2],[TUG,-72,-121,3.6,-.4],[FUEL,-44,-46,8.6,1.81],[TUG,-47,36,3.7,.62],["rusty-old-pickup-truck",21,242,4.6,-.72],["army-cargo-truck",-97,27,7.3,.35]]:
		game.asset(strip,v[0],Vector3(v[1],.075,v[2]),v[3],v[4])
	for j in 5:
		game.asset(strip,CART,Vector3(-55+j*3.17,.075,-25+.23*j),2.59,.07*j)
	for i in 9:
		var p=Vector3(18+sin(i)*2,.04,227+i*1.9)
		game.art.field.put("tyre",strip.to_global(p),i*.81,Vector3.ONE,true)
		game.art.field.verge(strip.to_global(p),4)
	# Aspas de pista cerrada y parches en las juntas del hormigón.
	for end in [-1,1]:
		for diagonal in [-1,1]:
			game.panel(strip,Vector3(0,.081,end*287),Vector3(1.48,.012,15),"f3c14a","concrete_moss")
			strip.get_child(-1).rotation.y=diagonal*.64
	for j in 40:
		var p=Vector3(-23.5+sin(j*.86)*1.38,.077,-180+j*6.77)
		if absf(p.z+178)<8 or absf(p.z+4)<8 or absf(p.z-60)<8: continue
		game.panel(strip,p,Vector3(2.3+.73*cos(j),.009,.23),"554d40","concrete_moss")
		game.art.field.verge(strip.to_global(p),4)
		if j%4==0: game.art.field.put("tyre",strip.to_global(p+Vector3(0,0,.8)),j*.91,Vector3.ONE,true)
	for j in 23:
		var p=Vector3(-111,.064,-171+j*10.5)
		game.art.field.woods(strip.to_global(p))
		if j%3==0: game.asset(strip,"sandbag-wall-barricade",p+Vector3(-1,0,2.8),3.5,PI/2)
	for z in [-110,-65,8,45]:
		for side in [-1,1]:
			game.panel(strip,Vector3(-64,.071,z+side*4.4),Vector3(13,.01,.19),"d8bc75","concrete_moss")
		game.panel(strip,Vector3(-70.5,.071,z),Vector3(.19,.01,8.95),"d8bc75","concrete_moss")

	game.zones.append({"name":"Plataforma oeste","x":1428,"z":1518,"radius_m":72,"buildings":doors.size()})

func verify(game):
	var paths=[]
	for x in [1485,1490,1495]:
		paths.append([Vector3(x,0,1314),Vector3(x,0,1906)])
	for z in [1432,1606,1670]:
		paths.append([Vector3(1403,0,z),Vector3(1490,0,z)])
	for door in doors: paths.append([Vector3(1403,0,door.z),door])
	for route in paths:
		if game.body.test_move(Transform3D(Basis.IDENTITY,route[0]),route[1]-route[0]):
			push_error(str("Paso bloqueado en aeródromo ",route))
			return false
	print("Aeródromo: ",planes," aviones nuevos, ",doors.size()," hangares nuevos, ",paths.size()," recorridos libres")
	return doors.size()==HANGARS.size() and planes==7
