extends SceneTree
## Godot --headless --path . --script tests/loot_hud_test.gd
## Con ventana, ZC08_HUD_FRAMES permite guardar los avisos para revisión visual.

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
	await _check_inventory(hud,game.snapshot().players[0],food)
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


func _check_inventory(hud, player:Dictionary, food:Dictionary):
	var view = player.duplicate(true)
	var slots = [{"def_id":"food", "quantity":5, "condition":100, "item_ids":["1","2","3","4","5"]},{}]
	var bag = {"slots":slots, "equipment":{}, "capacity":2, "mass_g":2000,
		"max_mass_g":15000, "rev":1, "overloaded":false}
	view.inventory = bag
	view.food = 5
	var nearby = {"loot":[food]}
	hud.refresh(view,nearby)
	_check(hud._pickup=="Comida" and hud._pickup_note.is_empty(),"Una sexta unidad cabe en la segunda ranura")
	slots[1] = {"def_id":"water","quantity":1,"condition":100,"item_ids":["6"]}
	bag.mass_g=3000
	hud.refresh(view,nearby)
	_check(hud._pickup_note=="MOCHILA LLENA","El HUD avisa cuando faltan huecos")
	await _capture("llena")
	slots[1]={}
	bag.mass_g=14600
	hud.refresh(view,nearby)
	_check(hud._pickup_note.is_empty(),"El peso exacto admite una porción de 400 g")
	bag.mass_g+=1
	hud.refresh(view,nearby)
	_check(hud._pickup_note=="EXCESO DE PESO","Un gramo de exceso impide recoger")
	await _capture("exceso")
	bag.overloaded=true
	bag.mass_g=15001
	hud.refresh(view,{})
	_check(hud.pickup_target.is_empty() and hud._load_warning.contains("15,001 / 15 kg"),"Sobrecarga precisa sin candidato")
	await _capture("descarga")
	hud.refresh(view,nearby)
	_check(not hud._load_warning.is_empty() and hud._pickup_note=="DESCARGA EL EXCEDENTE","Sobrecarga con candidato")
	bag.overloaded=false
	bag.mass_g=14500
	hud.refresh(view,nearby)
	_check(hud._load_warning.is_empty() and hud._pickup_note.is_empty(),"Retirar el aviso tras descargar")
	bag.overloaded=true
	bag.mass_g=15001
	view.alive=false
	hud.refresh(view,nearby)
	_check(hud.pickup_target.is_empty() and hud._load_warning.is_empty(),"La muerte limpia objetivo y aviso de carga")
	view.alive=true
	view.erase("inventory")
	hud.refresh(view,nearby)
	_check(hud._load_warning.is_empty() and hud._pickup=="Comida","Vista anterior sin inventario")


func _capture(label:String):
	var folder=OS.get_environment("ZC08_HUD_FRAMES")
	if folder.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,"Captura "+label)
