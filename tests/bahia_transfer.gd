extends SceneTree
const Pack=preload("res://inventory_rules.gd")
class Island extends Node3D:
	func shore_distance(_x,_z):return 1.
class Bridges extends Node:
	var spans=[]

var errors=0
var checks=0
var game
var p

func expect(ok,label):
	checks+=1
	if not ok:
		errors+=1
		push_error(label)

func move(item,src,dst):
	var result=game.inventory_move(item,src,dst)
	expect(result=="",str([item,src,dst,result]))

func _initialize():run.call_deferred()

func run():
	var island=Island.new()
	root.add_child(island)
	var bridges=Bridges.new()
	bridges.name="Puentes"
	island.add_child(bridges)
	var world={"island":island,"docks":[],"rooms":[],"regions":{"stops":[]},"spawns":[Vector2(100,100)]}
	game=preload("res://bahia/survival_local.gd").new(world)
	game._players.clear()
	game._items.clear()
	p=game._players[game.add("Prueba")]
	p.shield=0.
	var initial=p.layout.duplicate()
	expect(game.inventory_move("water",initial.find_key("water"),"vest")!="" and p.layout==initial,"Rechazar ranura incompatible")
	move("water",initial.find_key("water"),"r46")
	expect(game.inventory_move("food",initial.find_key("food"),"b47")!="","Rechazar solapamiento")
	move("water","r46","k9")
	p.thirst=40.
	game.input(p.id,{"action":"k9"})
	game.step(.033)
	expect(p.water==0 and p.belt[9]==null and not p.layout.has("r46"),"Consumir desde tecla 0")
	p.guns.pistol.mag=4
	p.reload=.4
	move("pistol","hands","belt")
	game.input(p.id,{"fire":true,"action":"reload","aim":true})
	game.step(.1)
	expect(p.reload==0. and p.guns.pistol.mag==4 and not p.aiming,"Manos libres sin disparo")
	move("pistol","belt","ground")
	var key=Pack.ground_key(game._items.back())
	expect(game.snapshot().players[0].held_item=="" and p.guns.is_empty(),"Sin arma fantasma")
	move("pistol",key,"hands")
	expect(p.guns.pistol.mag==4 and p.guns.pistol.reserve==36,"Conservar cargador y reserva")
	expect(game.inventory_move("pistol",key,"hands")!="","Rechazar petición repetida")
	game.supply(game._pos(p)+Vector2.RIGHT,"armor")
	key=Pack.ground_key(game._items.back())
	game.boxes[Vector2i(game._pos(p)/16)]=[AABB(Vector3(p.x+.4,p.y-.5,-1),Vector3(.1,1,2))]
	expect(game.inventory_move("armor",key,"vest")!="" and not p.armor,"Pared impide recoger")
	game.boxes.clear()
	move("armor",key,"vest")
	game._damage(p,null,20)
	expect(p.armor==89,"Chaleco equipado absorbe daño")
	move("armor","vest","bag")
	game._damage(p,null,20)
	expect(p.armor==89 and p.hp==71,"Chaleco guardado no protege")
	move("armor",p.layout.find_key("armor"),"ground")
	move("armor",Pack.ground_key(game._items.back()),"vest")
	expect(p.armor==89,"Conservar desgaste")
	game.supply(game._pos(p),"rifle")
	key=Pack.ground_key(game._items.back())
	expect(game.inventory_move("rifle",key,"b47")!="" and not p.primary,"Sin pérdida por falta de espacio")
	move("rifle",key,"hands")
	expect(p.layout.belt=="pistol" and p.weapon=="rifle","Guardar arma desplazada")
	move("rifle","hands","shoulder")
	move("rifle","shoulder","k8")
	game.input(p.id,{"action":"k8"})
	game.step(.033)
	expect(p.weapon=="rifle","Equipar desde tecla 9")
	p.use_delay=0.
	p.hunger=50.
	move("food",p.layout.find_key("food"),"hands")
	game.input(p.id,{"action":"use_hand"})
	game.step(.033)
	expect(p.food==0 and p.hunger>50. and not p.layout.has("hands"),"Usar comida en manos")
	move("rifle",p.layout.find_key("rifle"),"hands")
	p.bandaging=true
	p.use_delay=1.
	expect(game.inventory_move("rifle","hands","ground")!="","Bloquear durante vendaje")
	p.alive=false
	expect(game.inventory_move("rifle","hands","ground")!="","Bloquear tras muerte")
	print("Transferencias en Bahía ",checks," pruebas, ",errors," fallos")
	quit(int(errors>0))
