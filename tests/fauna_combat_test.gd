extends SceneTree
## Godot 4.6.3 --headless --path . --script res://tests/fauna_combat_test.gd
## Valores independientes de la implementación, según BAHIA-SURVIVAL.md.
const CASES={
	"dentellada":["caminante",.62,.18,1.35,1.15,13],
	"aranazo":["corredor",.32,.15,1.,1.45,10],
	"mazazo":["pesado",1.05,.23,2.,1.65,21],
	"mordida":["rastrero",.4,.15,1.1,1.3,12],
	"salto":["rastrero",.9,.3,1.8,4.,18],
	"grito":["vocero",1.3,.5,3.,65.,0],
	"zarpazo":["vocero",.55,.2,1.2,1.6,14],
	"embestida":["coraza",1.2,.45,2.4,6.,28],
	"golpe":["coraza",.95,.2,1.9,2.,22],
	"escupitajo":["salobre",1.,.2,2.,9.,8],
	"barrido":["salobre",.7,.25,1.6,1.8,15],
}
const HZ=60
const ORIGIN=Vector2(100,100)
class Island extends Node3D:
	func shore_distance(_x,_z):return 1.

class Bridges extends Node:
	var spans=[]

var sim
var enemy:Dictionary
var player:Dictionary
var checks=0
var errors=0

func check(result,label):
	checks+=1
	if not result:
		errors+=1
		push_error(label)

func advance(seconds):
	for tick in roundi(seconds*HZ):sim.step(1./HZ)

func place(p,v):
	p.x=v.x
	p.y=v.y
	p.shield=0.
	p.rethink=INF
	p.armor=0
	p.angle=0.

func actor(species,point,mutant=true):
	var p=sim._players[sim._add(species,true,mutant)]
	sim.fauna.setup(p,species)
	place(p,point)
	return p

func reset(species,distance,mutant=true):
	sim._players.clear()
	sim._events.clear()
	sim.fauna.pools.clear()
	sim._rng.seed=1407
	player=sim._players[sim.add("Control")]
	place(player,ORIGIN+Vector2.RIGHT*distance)
	enemy=actor(species,ORIGIN,mutant)
	enemy.target=player.id

func start_case(key,offset=0.):
	var row=CASES[key]
	reset(row[0],minf(6.,row[4]-.17))
	enemy.y+=offset
	player.y+=offset
	check(sim.fauna.start(sim,enemy,player,key),key+" comienza")
	check(not sim.fauna.start(sim,enemy,player,key),key+" rechaza un segundo inicio simultáneo")

func check_attack(key):
	var row=CASES[key]
	var wind=row[1]
	var active=row[2]
	var damage=row[5]
	var expected=100-damage
	start_case(key)
	var second=sim._players[sim.add("Segundo")]
	place(second,sim._pos(player)+Vector2(0,.36))
	advance(wind-.05)
	check(player.hp==100 and second.hp==100 and enemy.attack==key,key+" avisa antes del daño")
	var frame=sim.snapshot().players.filter(func(p):return p.id==enemy.id)[0]
	check(frame.species==row[0] and frame.attack==key and frame.attack_phase>0. and frame.attack_phase<.5,key+" aviso visible")
	advance(active+.1)
	check(player.hp==expected and second.hp==expected,"%s daño único a dos blancos, salud %s/%s" % [key,player.hp,second.hp])
	advance(.2)
	check(player.hp==expected and second.hp==expected,key+" no repite durante la recuperación")
	if key=="escupitajo":
		check(sim.snapshot().pools.size()==1,"Hay un solo charco visible")
		enemy.bot=false
		second.y+=8.
		advance(3.1)
		check(player.hp==expected-9 and second.hp==expected,"Charco durante tres segundos y salida sin daño posterior")
		check(sim.snapshot().pools.is_empty(),"Caduca el charco")

	start_case(key)
	if key in ["salto","embestida"]:
		advance(wind+.04)
		player.y+=7.
		advance(active)
	else:
		player.x+=12.
		advance(wind+active+.05)
	check(player.hp==100,key+" falla al salir del alcance o apartarse")
	if key in ["salto","embestida"]:
		place(player,sim._pos(enemy)+Vector2(.35,0))
		advance(.2)
		check(player.hp==100,key+" no golpea a quien se acerca durante la recuperación")

	start_case(key,30.)
	check(not sim._visible(enemy,player),key+" muro real entre atacante y blanco")
	advance(wind+active+.05)
	check(player.hp==100 and enemy.x<100.65,key+" no atraviesa la pared")
	if key in ["salto","embestida"]:
		check(enemy.stun_until>sim._clock,key+" queda vulnerable tras la colisión")

func check_interruptions(key):
	for lethal in [false,true]:
		start_case(key)
		var nearby=actor("rastrero",ORIGIN+Vector2(0,14))
		advance(CASES[key][1]-.1)
		sim._damage(enemy,player,500 if lethal else 20)
		advance(.25)
		check(enemy.alive!=lethal and player.hp==100 and nearby.alert<=sim._clock and sim.fauna.pools.is_empty(),
			key+(" cancelado por muerte" if lethal else " cancelado por aturdimiento"))
		if lethal:
			sim._spawn(enemy,false)
			check(enemy.alive and enemy.attack=="" and enemy.stun_until<=sim._clock,key+" sin ataque pendiente al reaparecer")
		else:check(enemy.stun_until>sim._clock and enemy.attack=="",key+" aturdimiento activo")

func check_scream():
	start_case("grito")
	var a=actor("rastrero",ORIGIN+Vector2(64,0))
	var b=actor("salobre",ORIGIN-Vector2(64,0))
	var far=actor("coraza",ORIGIN+Vector2(66,0))
	var hidden=actor("coraza",ORIGIN+Vector2(1.3,60))
	advance(1.25)
	check(a.alert<=sim._clock and b.alert<=sim._clock,"Grito con aviso sin alerta anticipada")
	advance(.15)
	check(a.alert>sim._clock and b.alert>sim._clock and player.hp==100,"Grito alerta a dos vecinos sin daño")
	check(a.goal.distance_to(sim._pos(player))<.1,"El aviso comunica la posición de la víctima")
	check(far.alert<=sim._clock and hidden.alert<=sim._clock,"El grito no cruza el muro ni alcanza 66 m")
	check(enemy.scream_until-sim._clock>24.5,"Espera de 25 segundos tras gritar")
	advance(3.5)
	check(enemy.attack=="" and not sim.fauna.start(sim,enemy,player,"grito"),"No vuelve a gritar tras la recuperación")

func check_angles():
	for key in ["golpe","barrido"]:
		start_case(key)
		var flank=sim._players[sim.add("Flanco")]
		var behind=sim._players[sim.add("Espalda")]
		place(flank,ORIGIN+Vector2.from_angle(deg_to_rad(49.))*1.4)
		place(behind,ORIGIN+Vector2.from_angle(deg_to_rad(51.))*1.4)
		advance(CASES[key][1]+.12)
		check(flank.hp<100 and (behind.hp<100)==(key=="barrido"),key+" distingue flanco a 49 y 51 grados")

func _initialize():run.call_deferred()

func run():
	var island=Island.new()
	root.add_child(island)
	var bridges=Bridges.new()
	bridges.name="Puentes"
	island.add_child(bridges)
	var wall=StaticBody3D.new()
	var collision=CollisionShape3D.new()
	collision.shape=BoxShape3D.new()
	collision.shape.size=Vector3(.1,3,8)
	wall.add_child(collision)
	wall.position=Vector3(100.65,1.5,130)
	island.add_child(wall)
	await physics_frame
	await physics_frame
	sim=preload("res://bahia/survival_local.gd").new({"island":island,"docks":[],"rooms":[],"regions":{"stops":[]},"spawns":[ORIGIN]})
	var barrier=Rect2(100.35,125.75,.6,8.5)
	for tile in sim.tiles(barrier):sim.grid[tile]=[barrier]
	var species={}
	for row in sim.snapshot().players:
		species[row.species]=true
		check(row.infected,"Solo enemigos infectados")
	for key in ["rastrero","vocero","salobre","coraza","caminante","corredor","pesado"]:
		check(species.has(key),"Población inicial incluye "+key)
	for key in CASES:
		var row=CASES[key]
		var timings=sim.fauna.ATTACKS[key]
		for i in 5:
			check(is_equal_approx(float(timings[i]),float(row[i+1])),key+" parámetro "+str(i))
		reset(row[0],minf(6.,row[4]-.17))
		advance(.05)
		check(enemy.attack==key,key+" seleccionado por IA")
		if key=="grito":check_scream()
		else:check_attack(key)
		check_interruptions(key)
	check_angles()
	for key in ["salto","embestida","escupitajo","mazazo","golpe"]:
		var spec=CASES[key]
		reset(spec[0],minf(6.,spec[4]-.17))
		advance(spec[1]*.78)
		check(enemy.attack==key,key+" prepara ataque")
		place(player,ORIGIN+Vector2.UP*1.5)
		advance(spec[1]*.22+spec[2]+.09)
		check(player.hp==100 and absf(enemy.angle)<.01,key+" permite esquivar al final del aviso")
	for kind in sim.fauna.ZOMBIES:
		reset(kind,8.)
		var rounds=enemy.guns.pistol.mag
		advance(.5)
		var pace={"caminante":.54,"corredor":1.,"pesado":.68}[kind]*2.9
		check(absf(enemy.x-ORIGIN.x-pace*.5)<.01,kind+" velocidad de persecución")
		check(enemy.guns.pistol.mag==rounds and player.hp==100,kind+" no dispara")
	reset("caminante",18.)
	player.angle=PI/2.
	enemy.route=PackedVector2Array([Vector2(99.,100.)])
	sim._fire(player)
	check(enemy.alert>sim._clock and enemy.route.is_empty() and enemy.goal.distance_to(sim._pos(player))<.01,"Disparo desvía una patrulla")
	var left=actor("corredor",ORIGIN+Vector2(1,2))
	var right=actor("pesado",ORIGIN+Vector2(3,2))
	var far=actor("rastrero",ORIGIN+Vector2(70,2))
	sim._gather(sim._pos(player))
	check(enemy.horde>0 and enemy.horde==left.horde and left.horde==right.horde,"Horda por ruido")
	check(not far.get("horde",0) and left.goal!=right.goal,"Radio y flancos de búsqueda")
	sim._clock+=11.
	sim.step(1./60.)
	check(not enemy.horde and not left.horde and not right.horde,"Dispersión al expirar la alerta")


	print("Combate de Bahía · semilla 1407 · 60 Hz · ",checks," comprobaciones, ",errors," fallos")
	quit(1 if errors else 0)
