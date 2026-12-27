extends RefCounted
const Mercado=preload("res://bahia/mercados.gd")
const Localidad=preload("res://bahia/identidades.gd")

const DISTRICTS=[
	["Mercado central",1660,4010,"avenida"],
	["Paseo de la estación",1390,4110,"avenida"],
	["Ensanche de la ciudad",1510,3890,"avenida"],
	["Comercio de Puerto Viejo",1450,6960,"avenida"],
	["Alameda de Santa Bruma",4010,7420,"avenida"],
	["Mercado de Paso Norte",4290,4090,"avenida"]
]
const SHOPS={
	"brick-bakery-shop":8.2,"pharmacy-store-building":11.4,"corner-cafe-building":9.4,
	"hardware-store-building":10.1,"convenience-store-building":11.6,"bookstore-storefront":7.4
}
const FLATS=["brick-apartment-building","soviet-panel-apartment-block"]
var life=preload("res://bahia/abandono.gd").new()
var plazas=preload("res://bahia/plazas.gd").new()
var fronts=[]
var links=[]

func avenue(region,game,lot,index,urban):
	var z=11 if urban else -29
	var keys=SHOPS.keys()
	var homes=Localidad.HOMES[index+1]
	# Mercado continuo, tiendas de esquina o dos grupos separados por viviendas.
	# La tienda central de cada avenida mantiene la salida a la plaza.
	var retail_lots=[0,2,4]
	match index+1:
		51,55,29,42: retail_lots=[1,2,3]
		21,26,27,52,54: retail_lots=[0,1,2]
		22,23,25,56: retail_lots=[2,3,4]
	var shops=0
	var dwellings=0
	for side in [-1,1]:
		for j in 5:
			var x=18*(j-2)
			var key
			# Las tiendas miran a la cámara desde la acera norte. Los edificios
			# altos quedan al fondo y la fila sur conserva una silueta baja.
			var retail=(j in retail_lots) if side<0 else (j==index%5)
			if retail:
				key=keys[(index+shops)%keys.size()]
				shops+=1
			else:
				if urban and side<0 and (index+1 in [51,52,53] or j==1):
					key=FLATS[(index+dwellings)%2]
				else:
					key=homes[dwellings%homes.size()]
				dwellings+=1
			if (urban and side<0 and x==0) or (not urban and side>0 and x==plazas.gap(index)):
				var entry=plazas.move_front(region,game,lot,key,index,urban,urban)
				fronts.append([entry,game.rooms.back().door])
				continue
			region.building(lot,key,Vector2(x,z+side*11),-side,true)
			var item=game.rooms.back()
			fronts.append([lot.to_global(Vector3(x,0,z)),item.door])
			var length=11-item.z-5.45
			if length>.1:
				game.finish_mesh(lot,Vector3(x,.054,z+side*(5.45+length*.5)),Vector3(2.25,.05,length),"concrete_pavement","c4bdb1",3.6)
	streetscape(game,lot,z,index,true)
	life.street(game,lot,z,index,true,0 if urban else plazas.gap(index))
	plazas.plaza(region,game,lot,index,urban)
	var p=Vector2(lot.position.x,lot.position.z+z)
	game.roads.append(PackedVector2Array([p-Vector2(45,0),p+Vector2(45,0)]))
	if not urban:
		for end in [-1,1]:
			var corner=p+Vector2(end*52,0)
			links.append([game.flat(p),game.flat(corner),game.flat(corner+Vector2(0,40)),game.flat(p+Vector2(0,40))])
			region.roads.path(game,p+Vector2(end*44,0),corner,5.7)
			region.roads.path(game,corner,corner+Vector2(0,40),5.7)
	return Vector3(0,0,z)

func streetscape(game,lot,z,index,commercial):
	var style=Localidad.SQUARES[index+1]
	var boulevard=index+1 in [22,29,42,53,55]
	var loading=index+1 in [21,27,28,51,54,56]
	# Cada acera queda entre el borde del asfalto y la línea de accesos.
	for side in [-1,1]:
		var curb=z+side*3.47
		for j in 10:
			var x=-40.5+9*j
			game.finish_mesh(lot,Vector3(x,.042,z+side*4.53),Vector3(8.975,.06,2.18),style[0],style[1],3.6)
			game.panel(lot,Vector3(x,.085,curb),Vector3(8.96,.12,.19),"aba798")
		for j in 4:
			var x=-27+j*18
			var at=Vector3(x,.106,z+side*4.17)
			if commercial: Mercado.curb(game,lot,at,index,j,side)
			var n=posmod(j+index+side,4)
			if n==0 or n==2:
				game.asset(lot,"double-arm-street-lamp",at,3.24,0,false)
				game.block(lot,at,Vector3(.25,3,.25))
			elif n==1:
				game.asset(lot,"wooden-park-bench",at,1.85,PI if side>0 else 0)
			else:
				game.asset(lot,"red-fire-hydrant",at,.51)
			if loading and commercial and (j+index)%2==0:
				# Reservas de descarga junto a la acera. Se respeta el centro de cada portal.
				for stripe in 5:
					var mark=Vector3(x+1.35+stripe*.78,.079,z+side*4.56)
					game.panel(lot,mark,Vector3(.14,.012,1.34),"c7aa65","concrete_moss")
					lot.get_child(-1).rotation.y=side*.52
				game.asset(lot,"worn-cardboard-box",at+Vector3(2.5,0,side*.54),.62,.23,false)
			elif boulevard or (commercial and (j+index)%2==0):
				var tree=Vector3(x+2.5,.09,z+side*4.4)
				game.panel(lot,tree,Vector3(1.38,.19,1.23),"78614c","wood_planks_dirt")
				game.block(lot,tree,Vector3(1.38,1.1,1.23))
				game.island.vegetation.forest.plant(lot,tree,(j/2+index)%2,.28+.04*((j+index)%5),x)
				game.art.field.verge(lot.to_global(tree+Vector3.UP*.1),3)
		if commercial:
			game.asset(lot,"green-metal-dumpster",Vector3(42*side,.106,z+side*4.7),1.6,side*.17)
	for end in [-1,1]:
		for i in 8:
			game.panel(lot,Vector3(end*40,.032,z-2.625+i*.75),Vector3(2.4,.012,.36),"d7d4be","concrete_moss")

func verify(actor):
	var passed=0
	for pair in fronts:
		if actor.test_move(Transform3D(Basis.IDENTITY,pair[0]),pair[1]-pair[0]):
			push_error(str("Umbral sin paso desde la acera ",pair[1]))
		else: passed+=1
	print("Accesos comerciales y residenciales ",passed," / ",fronts.size())
	var connected=0
	for route in links:
		var clear=true
		for i in range(1,route.size()):
			if actor.test_move(Transform3D(Basis.IDENTITY,route[i-1]),route[i]-route[i-1]):
				clear=false
				push_error(str("Cruce ocupado ",route[i-1]," → ",route[i]))
		if clear: connected+=1
	print("Enlaces entre calles ",connected," / ",links.size())
	return passed==fronts.size() and connected==20

func frontage(game,lot,index,sector):
	life.frontage(game,lot,index)
	# El paseo de cada núcleo continúa el pavimento de su distrito comercial.
	var style=Localidad.SQUARES[[54,55,53,56][sector]]
	var rim=["8e9999","cdbba2","989993","a8977a"][sector]
	for half in [-1,1]:
		game.finish_mesh(lot,Vector3(half*4.5,.042,4.22),Vector3(8.96,.06,1.36),style[0],style[1],3.6)
		game.panel(lot,Vector3(half*4.5,.074,4.9),Vector3(8.95,.088,.13),rim,"concrete_moss")
	var detail=Vector3(-7.1,.106,4.21)
	match sector:
		0:
			game.asset(lot,"wicker-laundry-basket",detail,.74,index*.72,false)
			game.asset(lot,"worn-cardboard-box",detail+Vector3(.84,0,.14),.51,.15,false)
		1:
			game.asset(lot,"potted-snake-plant",detail,.85,index*.49,false)
		2:
			if index%3==0:
				game.asset(lot,"double-arm-street-lamp",detail,3.24,0,false)
				game.block(lot,detail,Vector3(.25,3,.25))
		3:
			game.art.field.verge(lot.to_global(detail),5)
	if index%2:
		game.asset(lot,"wooden-park-bench",Vector3(-4.4,.106,4.26),1.72)
	else:
		game.asset(lot,"red-fire-hydrant",Vector3(-5.72,.106,4.42),.49)
