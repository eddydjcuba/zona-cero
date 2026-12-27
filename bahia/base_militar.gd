extends RefCounted
const Tower=preload("res://bahia/torre_vigia.gd")
const APC="wheeled-armored-personnel-carrier"
const TRUCK="military-utility-truck"
const TANK="vintage-world-war-tank"
const LIGHT="portable-light-tower"
const BARRIER="striped-road-barricade"
const TOOL="military-air-compressor"
const MODELS=[APC,TRUCK,TANK,LIGHT,BARRIER,TOOL]
const BUILDINGS=8
const CENTER=Vector2(6710,1950)
const VIEWS=[["Base este",0,0,96],["Control oeste",-53,0,32],["Barracones",0,-25,45],["Torre norte",-51,-53,35],["Parque blindado",13,31,43],["Taller",38,33,32],["Control este",52,0,32]]
var held=false
var selected=-1
var lanes=[]
var towers=[]

func build(game):
	var region=game.regions
	var site=region.roads.site(game,CENTER)
	region.clear_trees(region.reserve(CENTER,Vector2(76,74)))
	region.roads.path(game,Vector2(6550,1950),CENTER+Vector2(72,0),10)
	region.clear_link(Vector2(6550,1950),CENTER)
	lanes.append([Vector3(6550,0,1950),Vector3(6782,0,1950)])
	game.yard(site,Vector3(0,0,34),Vector2(98,46),true)
	game.yard(site,Vector3(0,0,-30),Vector2(99,53),true)
	for side in [-1,1]:
		for end in [-1,1]:
			var tower=region.roads.site(game,CENTER+Vector2(side*59,end*61))
			Tower.build(game,tower)
			towers.append(tower)
			for j in 9:
				var fence=Vector3(side*63,0,end*(11+j*5.5))
				game.prop(site,"fence",fence,PI/2)
				game.block(site,fence,Vector3(.27,2,5.45))
				if j%2: game.art.field.woods(site.to_global(fence+Vector3(side*2,0,0)))
		for j in range(-10,11):
			var edge=Vector3(j*5.5,0,side*65)
			game.prop(site,"fence",edge)
			game.block(site,edge,Vector3(5.4,2,.28))
			if j%3==0: game.art.field.woods(site.to_global(edge+Vector3(0,0,side*2)))
		building(game,site,Vector2(side*55,-10),"military-checkpoint",11)
		game.asset(site,LIGHT,Vector3(side*59,0,9),3.16,side*.31)
		for flank in [-1,1]:
			game.asset(site,BARRIER,Vector3(side*65,0,flank*5.2),2.74,PI/2)
			game.asset(site,"sandbag-wall-barricade",Vector3(side*57,0,flank*5.7),3.6,PI/2)
		for j in 6:
			game.panel(site,Vector3(side*61,.065,-3+j*1.2),Vector3(.62,.017,.76),"e1c879","concrete_moss")
	for x in [-30,0,30]:
		for z in [-46,-18]:
			building(game,site,Vector2(x,z),"military-barracks-building",15.4)
			game.asset(site,"wooden-crate",Vector3(x+10,.08,z),1.54,.21)
			game.asset(site,"sandbag-wall-barricade",Vector3(x-9,.08,z+6),3.52)
			game.art.field.verge(site.to_global(Vector3(x+8,.04,z-3)),4)
	for x in [-15,15]:
		lanes.append([site.to_global(Vector3(x,0,0)),site.to_global(Vector3(x,0,-56))])
	for i in 9:
		var x=-39+(i%5)*18
		var z=20 if i<5 else 45
		var p=Vector3(x,.08,z)
		var yaw=sin(i*2.3)*.47
		var key=[APC,TRUCK,TANK,"military-utility-4x4","army-cargo-truck"][i%5]
		var length=4.7 if i==3 or i==8 else 7.2
		game.asset(site,key,p,length,yaw)
		game.art.materials.shadow(site,p-Vector3.UP*.037,6,9,.83).rotation.y=yaw
		game.art.field.put("tyre",site.to_global(p+Vector3(3,0,2)),yaw,Vector3.ONE,true)
		game.art.field.verge(site.to_global(p+Vector3(-2.14,0,1.8)),4)
		for j in [-1,1]:
			game.panel(site,p+Vector3(j*5,-.021,0),Vector3(.15,.013,10),"d3bf87","concrete_moss")
	game.asset(site,TOOL,Vector3(34,.08,39),2.6)
	game.asset(site,"wooden-workbench",Vector3(39,.08,40),2.4)
	game.asset(site,"shipping-container",Vector3(39,.06,49),6.4,PI/2)
	lanes.append([site.to_global(Vector3(-47,0,32)),site.to_global(Vector3(47,0,32))])
	game.zones.append({"name":"Cuartel este","x":CENTER.x,"z":CENTER.y,"radius_m":74,"buildings":BUILDINGS})

func building(game,site,local,key,span):
	var p=CENTER+local
	var lot=game.regions.roads.site(game,p)
	game.plots.append(p)
	game.placed.append({"model":key,"x":p.x,"z":p.y,"yaw":0})
	game.asset(lot,key,Vector3.ZERO,span)
	var door=game.rooms.back().door
	lanes.append([door+Vector3(0,0,4),door])
	game.finish_mesh(site,Vector3(local.x,.04,local.y+8),Vector3(2.2,.052,8),"concrete_pavement","aaab98",3.5)

func follow(point):
	for tower in towers:
		var d=tower.position-point
		tower.visible=not (absf(d.x-d.z)<4.3 and d.x+d.z>0 and d.x+d.z<21)

func verify(game):
	for path in lanes:
		if game.body.test_move(Transform3D(Basis.IDENTITY,path[0]),path[1]-path[0]):
			push_error(str("Acceso militar ocupado ",path))
			return false
	print("Base este: ",lanes.size()," pasos libres, ",towers.size()," torres")
	return lanes.size()==12 and towers.size()==4
