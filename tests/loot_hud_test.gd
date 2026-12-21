extends SceneTree
## Godot --headless --path . --script tests/loot_hud_test.gd

const Sim=preload("res://sim.gd")
const Hud=preload("res://hud.gd")
var checks:=0
var failures:=0

func _check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():call_deferred("_run")

func _run():
	var game=Sim.new(0,0)
	var id=game.add("Vista")
	var p=game._players[id]
	p.x=50.0
	p.y=50.0
	game._loot_walls.clear()
	var hud=Hud.new()
	root.add_child(hud)
	hud._walls.clear()
	var water={"x":49.0,"y":50.0,"type":"water","ready":0.0}
	var food={"x":51.0,"y":50.0,"type":"food","ready":0.0}
	for order in [[water,food],[food,water]]:
		game._items=order.duplicate(true)
		hud.refresh(game.snapshot().players[0],game.snapshot())
		_check(hud._pickup=="Agua","HUD desempata igual que servidor en ambos órdenes")
	game._loot(p)
	hud.refresh(game.snapshot().players[0],game.snapshot())
	_check(hud._pickup=="Comida","HUD retira el objeto ya recogido")
	p.food=5
	hud.refresh(game.snapshot().players[0],game.snapshot())
	_check(hud._pickup_note=="MOCHILA LLENA","HUD avisa inventario lleno")
	game._loot_walls.append(AABB(Vector3(50.4,49.5,-0.5),Vector3(0.2,1.0,1.0)))
	hud._walls=game._loot_walls.duplicate()
	hud.refresh(game.snapshot().players[0],game.snapshot())
	_check(hud._pickup.is_empty(),"HUD no anuncia tras muro")
	hud._walls.clear()
	game._items.clear()
	hud.refresh(game.snapshot().players[0],game.snapshot())
	_check(hud._pickup.is_empty(),"HUD limpia sugerencia sin candidato")
	game._items=[food.duplicate(true)]
	p.alive=false
	hud.refresh(game.snapshot().players[0],game.snapshot())
	_check(hud._pickup.is_empty(),"HUD limpia sugerencia al morir")
	print("HUD saqueo: ",checks," comprobaciones, ",failures," fallos.")
	quit(1 if failures else 0)
