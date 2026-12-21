extends SceneTree
## Godot --headless --path . --script tests/loot_controls_test.gd

var checks:=0
var failures:=0

func _check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _key(code:int)->InputEventKey:
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	return event

func _initialize():call_deferred("_run")

func _run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.game=app.Simulation.new(0,0)
	app.id=app.game.add("Controles")
	app._receive(app.game.snapshot(),app.id)
	app._unhandled_input(_key(KEY_E))
	_check(app.pending=="loot","E prepara la acción en juego")
	app._unhandled_input(_key(KEY_M))
	_check(app.hud.show_map and app.pending.is_empty(),"abrir mapa cancela E")
	app._unhandled_input(_key(KEY_E))
	_check(app.pending.is_empty(),"E no recoge con el mapa abierto")
	app._unhandled_input(_key(KEY_ESCAPE))
	app._unhandled_input(_key(KEY_E))
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(app.pending.is_empty(),"pérdida de foco cancela E")
	app._resume()
	app._unhandled_input(_key(KEY_E))
	app.game._players[app.id].alive=false
	app._receive(app.game.snapshot(),app.id)
	_check(app.pending.is_empty() and app.menu.page=="dead","muerte cancela E pendiente")
	app._unhandled_input(_key(KEY_E))
	_check(app.pending.is_empty(),"E no recoge al morir")
	app.sound.shutdown()
	print("Controles saqueo: ",checks," comprobaciones, ",failures," fallos.")
	quit(1 if failures else 0)
