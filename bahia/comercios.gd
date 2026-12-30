extends RefCounted
## Semiejes mínimos del local de 3,35 × 2,9 m. El corredor de la puerta
## cruza la tienda sin invadir los mostradores ni los expositores.
const STYLES = {
	"brick-bakery-shop":["terracotta_floor_tiles","c49c7f","8d5231"],
	"corner-cafe-building":["herringbone_parquet","c6a88b","305148"],
	"pharmacy-store-building":["blue_floor_tiles_01","c8dedb","38736c"],
	"hardware-store-building":["old_wood_floor","867668","894a35"],
	"convenience-store-building":["terracotta_floor_tiles","a7a897","455866"],
	"bookstore-storefront":["herringbone_parquet","a19578","704237"]
}
const SHELF = "supermarket-shelf-unit"
const FRIDGE = "white-top-freezer-refrigerator"
const TABLE = "dining-table-set"

func furnish(game,room,key,x,z,index) -> bool:
	if not STYLES.has(key): return false
	var style=STYLES[key]
	game.finish_mesh(room,Vector3(0,.062,0),Vector3(2*x-.19,.022,2*z-.19),style[0],style[1],1.85)
	var side=1 if index%2 else -1
	var service=side*(x-1.28)
	var customer=-service
	var yaw=-side*PI/2
	var back=-z+.81
	var front=z-.92
	var till_z=.46 if index%3 else -.24
	if z<3.3: till_z=0.0
	_counter(game,room,service,till_z,style[2],side)
	game.panel(room,Vector3(0,.081,z-.68),Vector3(1.48,.012,.85),style[2],"cloth")
	match key:
		"corner-cafe-building":
			game.asset(room,"drip-coffee-maker",Vector3(service,.988,till_z+.6),.4,yaw,false)
			game.asset(room,FRIDGE,Vector3(service,.108,back),.95)
			game.asset(room,"potted-snake-plant",Vector3(service,.108,front),.44)
			for i in (3 if z>3.7 else 2):
				var pz=(i-1)*z*.61 if z>3.7 else (-1 if i==0 else 1)*z*.49
				game.asset(room,TABLE,Vector3(customer,.108,pz),1.68,-yaw)
		"brick-bakery-shop":
			game.asset(room,"electric-toaster",Vector3(service,.988,till_z+.56),.34,0,false)
			game.asset(room,"potted-basil-herb-plant",Vector3(service,.988,till_z+.12),.21,0,false)
			for i in [-1,1]:
				game.asset(room,"white-electric-range-stove",Vector3(service+i*.49,.108,back),.84)
			game.asset(room,SHELF,Vector3(customer,.108,back),1.91)
			game.asset(room,TABLE,Vector3(customer,.108,front-.24),1.69,-yaw)
			game.asset(room,"wooden-workbench",Vector3(service,.108,front+.24),1.77,PI)
		"pharmacy-store-building":
			game.asset(room,FRIDGE,Vector3(service,.108,back),.82)
			game.asset(room,"metal-school-locker",Vector3(service,.108,front),.76,PI)
			game.asset(room,"wooden-park-bench",Vector3(customer,.108,front),1.85,PI)
			game.asset(room,SHELF,Vector3(-side*(x-.58),.108,back+.57),1.9,-yaw)
			for j in 5:
				var p=Vector3(service,.953+.09,till_z+.22+j*.135)
				game.panel(room,p,Vector3(.26,.18,.115),"ebe7d2")
				game.panel(room,p+Vector3(0,.094,0),Vector3(.065,.01,.116),style[2])
		"bookstore-storefront":
			game.asset(room,"stack-of-books",Vector3(service,.988,till_z+.41),.44,yaw+.17,false)
			game.asset(room,"bedside-table-lamp",Vector3(service,.988,till_z+.8),.23,0,false)
			game.asset(room,"beige-three-seat-sofa",Vector3(customer,.108,front),1.96,PI)
			game.asset(room,"distressed-wooden-shelf",Vector3(service,.108,back),1.54)
			for i in 2:
				var place=Vector3(customer,.108,back+.1+i*1.46)
				var top=game.asset(room,"wooden-coffee-table",place,1.59)
				for j in [-1,0,1]:
					game.asset(room,"stack-of-books",Vector3(customer+.5*j,top+.035,place.z),.36,.13*(j+i),false)
		"hardware-store-building":
			game.asset(room,"vintage-wooden-radio",Vector3(service,.988,till_z+.51),.37,yaw,false)
			game.asset(room,"wooden-workbench",Vector3(customer,.108,back),1.94)
			game.asset(room,"distressed-wooden-shelf",Vector3(service,.108,back),1.76)
			for i in 2:
				game.asset(room,"metal-school-locker",Vector3(customer+.79*i-.4,.108,front),.73,PI)
			game.prop(room,"crate",Vector3(service,.073,front))
			game.block(room,Vector3(service,.073,front),Vector3(2.2,1.7,1.4))
		"convenience-store-building":
			game.asset(room,FRIDGE,Vector3(service,.108,back),.98)
			for i in 2:
				game.asset(room,SHELF,Vector3(customer,.108,(2*i-1)*z*.47),1.9,-yaw)
			if x>4.8:
				game.asset(room,SHELF,Vector3(-side*1.74,.108,0),1.85,yaw)
			game.asset(room,"wicker-laundry-basket",Vector3(service,.108,front+.2),.42)
	return true

func _counter(game,room,x,z,paint,side):
	var base=Vector3(x,.48,z)
	game.panel(room,base,Vector3(.75,.81,1.96),paint)
	game.panel(room,Vector3(x,.918,z),Vector3(.84,.07,2.04),"d2b999","wood_planks_dirt")
	game.panel(room,Vector3(x-side*.38,.21,z),Vector3(.04,.11,1.96),"4e4338")
	game.block(room,base,Vector3(.8,1.45,2.0))
	# Caja sobre el tablero, orientada hacia el dependiente.
	game.panel(room,Vector3(x,1.02,z-.54),Vector3(.41,.134,.45),"333739")
	game.panel(room,Vector3(x-side*.1,1.19,z-.54),Vector3(.12,.21,.43),"434443")
	game.panel(room,Vector3(x-side*.17,1.19,z-.54),Vector3(.025,.11,.32),"92a99f")
