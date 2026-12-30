extends RefCounted
## Interiores de uso público. Las posiciones se expresan en metros desde el
## centro del local. El eje X=0 sigue libre desde la puerta hasta el fondo.
const LOCKER = "metal-school-locker"
const SHELF = "distressed-wooden-shelf"
const BENCH = "wooden-workbench"
const SOFA = "beige-three-seat-sofa"
const BUNK = "metal-bunk-bed"

func furnish(game,room,key,x,z,utility,military,index) -> bool:
	var side = -1 if index%2 else 1
	var back = -z+1.35
	var front = z-1.25
	var lateral = x-1.25
	var timber = ["a6815e","876b53","a99980"][index%3]
	match key:
		"old-stone-church":
			_floor(game,room,x,z,"old_wood_floor","967755")
			game.panel(room,Vector3(0,.085,0),Vector3(1.38,.013,2*z-.4),"882d2c","cloth")
			for sx in [-1,1]:
				game.panel(room,Vector3(sx*.585,.094,0),Vector3(.048,.008,2*z-.45),"b89663")
				var width = x-1.65
				var rows = 4 if z>4 else 3
				for i in rows:
					_seat(game,room,sx*(1.13+width*.5),lerpf(-z+2.1,z-.94,float(i)/(rows-1)),width,timber)
				game.asset(room,"wooden-nightstand",Vector3(sx*1.52,.112,-z+.64),.58)
				game.asset(room,"bedside-table-lamp",Vector3(sx*1.52,.767,-z+.64),.25,0,false)
				game.asset(room,SHELF,Vector3(sx*(x-.87),.112,-z+.42),.94)
		"brick-train-station":
			_floor(game,room,x,z,"terracotta_floor_tiles","bcac9b")
			for row in 3:
				_seat(game,room,-side*lateral,lerpf(-z+1.1,z-1.1,row*.5),1.83,timber)
			for i in 3:
				game.asset(room,LOCKER,Vector3(side*(x-.73),.112,-z+.83+i*.82),.75,-side*PI/2)
			_desk(game,room,side*lateral,front,timber,false)
		"red-lighthouse":
			_floor(game,room,x,z,"old_wood_floor","99856a")
			game.asset(room,BUNK,Vector3(-x+.95,.112,back),2.02)
			game.asset(room,SHELF,Vector3(-x+.81,.112,z-.48),.92,PI)
			_desk(game,room,lateral,-z+1,timber,true)
			game.asset(room,"kitchen-gas-stove",Vector3(x-.71,.112,z-.84),.74,-PI/2)
			game.asset(room,"wooden-nightstand",Vector3(x-.68,.112,z-1.63),.56)
			game.asset(room,"stovetop-tea-kettle",Vector3(x-.68,.746,z-1.63),.27,0,false)
		"clinic":
			_floor(game,room,x,z,"blue_floor_tiles_01","c8d8d6")
			for sx in [-1,1]:
				var beds = 2 if x>=5.2 else 1
				for i in beds:
					var bx = sx*(x-1.13-i*1.97)
					game.asset(room,"adjustable-hospital-bed",Vector3(bx,.112,back),2.09)
					game.asset(room,"wooden-nightstand",Vector3(bx-sx*.87,.112,-z+.64),.47)
				game.asset(room,LOCKER,Vector3(sx*(x-.72),.112,front),.77,-sx*PI/2)
			game.asset(room,"pedestal-bathroom-sink",Vector3(-side*(x-.47),.112,.22),.6,side*PI/2)
			if x>=4.6: _desk(game,room,side*2.21,front,"7d9392",false)
		_:
			if military:
				_guard(game,room,key,x,z,side,index)
			elif utility:
				_yard(game,room,key,x,z,side,index)
			else:
				return false
	return true

func _floor(game,room,x,z,style,tint):
	game.finish_mesh(room,Vector3(0,.062,0),Vector3(2*x-.19,.022,2*z-.19),style,tint,1.95)

func _seat(game,room,x,z,width,tint):
	for end in [-1,1]:
		game.panel(room,Vector3(x+end*(width*.5-.14),.29,z),Vector3(.10,.43,.44),tint,"wood_planks_dirt")
	game.panel(room,Vector3(x,.51,z),Vector3(width,.095,.5),tint,"wood_planks_dirt")
	game.panel(room,Vector3(x,.77,z+.22),Vector3(width,.38,.079),tint,"wood_planks_dirt")
	game.block(room,Vector3(x,.06,z),Vector3(width,1.14,.54))

func _desk(game,room,x,z,tint,lit):
	for end in [-1,1]:
		game.panel(room,Vector3(x+end*.72,.408,z),Vector3(.16,.684,.68),tint,"wood_planks_dirt")
	game.panel(room,Vector3(x,.79,z),Vector3(1.83,.08,.82),tint,"wood_planks_dirt")
	game.block(room,Vector3(x,.055,z),Vector3(1.83,1.42,.82))
	for i in 3:
		game.panel(room,Vector3(x-.46+i*.05,.84+i*.017,z),Vector3(.26,.017,.34),["9c6747","6f816c","d6ccad"][i])
		room.get_child(-1).rotation.y=.28*i
	if lit:
		game.asset(room,"bedside-table-lamp",Vector3(x+.59,.865,z),.32,0,false)
	else:
		game.panel(room,Vector3(x+.48,.99,z),Vector3(.58,.32,.42),"65706d","rusty_painted_metal")

func _guard(game,room,key,x,z,side,index):
	var bunks = key=="military-barracks-building"
	var office = key in ["airport-control-tower","police-station-building"]
	if office: _floor(game,room,x,z,"herringbone_parquet","998874")
	var y = .112 if office else .087
	for sx in [-1,1]:
		if bunks or (sx==-side and not office):
			var count = 2 if bunks and x>4.7 else 1
			for i in count:
				game.asset(room,BUNK,Vector3(sx*(x-1.03-i*1.89),y,-z+1.39),2.08)
		elif office or key=="military-checkpoint":
			_desk(game,room,sx*(x-1.36),-z+.9,"727b68",sx==side)
		else:
			game.asset(room,BENCH,Vector3(sx*(x-1.31),y,-z+1.1),1.76)
		if office and sx==-side:
			game.asset(room,SOFA,Vector3(sx*(x-.84),y,z-1.36),1.92,-sx*PI/2)
		else:
			var count = 1 if z<3.6 or index%3==0 else 2
			for i in count:
				game.asset(room,LOCKER,Vector3(sx*(x-.72),y,z-.79-i*.81),.77,-sx*PI/2)
	if x>5 and z>3.3:
		game.asset(room,"dining-table-set",Vector3(side*2.14,y,1.12),1.84)

func _yard(game,room,key,x,z,side,index):
	var barn = key in ["red-wooden-barn","gambrel-barn-shed"]
	var pump = key=="abandoned-gas-station"
	var lift = key in ["abandoned-factory-building","aircraft-hangar"] and z>3.3
	game.asset(room,BENCH,Vector3(-side*(x-1.34),.087,-z+1.09),1.81)
	var count = clampi(floori((2*z-2.55)/1.09),2,5)
	for i in count:
		var px = side*(x-.54)
		var pz = -z+.83+i*1.09
		if barn:
			game.asset(room,"rectangular-hay-bale",Vector3(side*(x-.78),.087,pz),.98)
		elif pump and i==0:
			game.asset(room,"white-top-freezer-refrigerator",Vector3(side*(x-.65),.087,pz),.79,-side*PI/2)
		else:
			game.asset(room,SHELF,Vector3(px,.087,pz),.91+.055*((i+index)%3),-side*PI/2)
	if lift:
		game.asset(room,"forklift",Vector3(-side*(x-1.21),.087,z-2.02),3.15,PI)
	else:
		_desk(game,room,-side*(x-1.33),z-.93,"8f7a5d",pump)
	var pos = Vector3(side*(x-1.46),.055,z-1.12)
	game.prop(room,"crate",pos)
	game.block(room,pos,Vector3(2.2,1.7,1.4))
	for sx in [-1,1]:
		for i in 4:
			game.panel(room,Vector3(sx*.88,.056,(i-1.5)*z*.44),Vector3(.064,.009,z*.29),"d9b564")
