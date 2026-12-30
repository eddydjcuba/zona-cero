extends SceneTree
## Escenario de prueba en metros, con física de Godot y simulación real de Bahía.
class Island extends Node3D:
	func shore_distance(x,z):return 1. if x<150. else -1.

class Bridges extends Node:
	var spans=[]

var errors=0
var checks=0
var island=Island.new()

func wall(x,z,width,height,depth):
	var body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(width,height,depth)
	body.position=Vector3(x,height*.5,z)
	island.add_child(body)
	body.add_child(shape)

func check(result,label):
	checks+=1
	if not result:
		push_error(label)
		errors+=1

func _initialize():run.call_deferred()

func run():
	root.add_child(island)
	var bridges=Bridges.new()
	bridges.name="Puentes"
	island.add_child(bridges)
	wall(100,100,.2,2.,6.)
	wall(105,100,.3,.68,2.)
	wall(110,98,.2,2.,3.)
	wall(110,102,.2,2.,3.)
	await physics_frame
	await physics_frame
	var world={"island":island,"docks":[],"rooms":[],"regions":{"stops":[]},"spawns":[Vector2(98.,100.)]}
	var sim=preload("res://bahia/survival_local.gd").new(world)
	sim._players.clear()
	var human=sim.add("Control")
	var p=sim._players[human]
	p.hp=50.
	p.guns.pistol.mag=6
	sim._perform(p,"reload")
	sim._perform(p,"med")
	check(sim._hands_busy(p) and p.reload==0. and p.med==0,"Botiquin guarda el arma y corta la recarga")
	sim.input(human,{"aim":true,"fire":true,"action":"reload"})
	sim.step(1./30.)
	check(not p.aiming and p.guns.pistol.mag==6 and p.reload==0.,"Sin apuntar, disparar ni recargar durante la cura")
	check(sim.snapshot().players[0].treatment>0.,"Cura visible en la partida")
	for tick in 46:
		sim.input(human,{})
		sim.step(1./30.)
	check(not sim._hands_busy(p) and p.guns.pistol.mag==6,"Recupera el arma y conserva las balas")
	p.hp=100.
	p.med=1
	sim._perform(p,"med")
	check(not sim._hands_busy(p) and p.med==1,"No guarda el arma si la cura se rechaza")
	var q=sim._players[sim._add("Tirador",true,false)]
	p.shield=0.
	q.shield=0.
	q.weapon="pistol"
	p.x=99.4
	p.y=100.
	p.angle=0.
	sim._perform(p,"prone")
	check(p.stance=="standing","Rechaza postura contra pared")
	p.angle=PI*.5
	sim._perform(p,"prone")
	check(p.stance=="prone","Permite tumbarse en paralelo")
	p.angle=PI
	sim._move(p,{},1./30.)
	check(sim._fits(sim._pos(p),p.angle) and absf(angle_difference(p.angle,PI))>.2,"Frena el giro antes de cruzar la pared")
	p.x=98.
	p.angle=0.
	p.ground_angle=0.
	for tick in 100:sim._move(p,{"dx":1.},1./30.)
	check(p.x<99.2 and p.x>99. and sim._fits(sim._pos(p),0.),"Detiene los hombros")
	p.x=109.
	for tick in 70:sim._move(p,{"dx":1.},1./30.)
	check(p.x>111.,"Cruza el hueco de un metro")
	check(not sim._fits(Vector2(149.8,110.),0.),"Orilla")
	p.x=106.
	q.x=104.
	q.y=100.
	q.angle=0.
	check(sim._shot_limit(p,sim._pos(p),Vector2.LEFT,4.)<1.,"La barrera detiene el disparo bajo")
	check(sim._shot_limit(q,sim._pos(q),Vector2.RIGHT,4.)>3.9,"La barrera deja pasar el disparo alto")
	q.x=101.
	check(not sim._visible(q,p),"La cobertura tapa al objetivo tumbado")
	for weapon in ["shotgun","rifle","pistol"]:
		if weapon!="pistol":sim._equip(q,weapon)
		q.weapon=weapon
		q.cooldown=0.
		sim._fire(q)
		check(p.hp==100,"Sin daño a través de cobertura con "+weapon)
	p.stance="standing"
	check(sim._visible(q,p),"Se ve al objetivo al levantarse")
	p.stance="prone"
	p.x=117.
	p.y=100.
	p.angle=PI*.5
	q.x=114.
	q.y=99.25
	q.cooldown=0.
	sim._fire(q)
	check(p.hp<100,"Impacto en las piernas")
	var shot=sim._events.back()
	check(shot.get("hit")==human and shot.start_height>1. and shot.hit_height<.4,"Trayectoria de pie hacia el suelo")
	var health=p.hp
	q.y=100.85
	q.cooldown=0.
	sim._fire(q)
	check(p.hp==health,"Sin impacto fuera del cuerpo")
	q.y=100.35
	q.cooldown=0.
	sim._fire(q)
	check(p.hp<health,"Impacto en los hombros")
	health=p.hp
	p.angle=0.
	q.cooldown=0.
	sim._fire(q)
	check(p.hp==health,"Perfil frontal estrecho")
	print("Posturas de Bahía ",checks," pruebas, ",errors," fallos")
	quit(1 if errors else 0)
