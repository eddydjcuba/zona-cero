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
	var left_click:=InputEventMouseButton.new()
	left_click.button_index=MOUSE_BUTTON_LEFT
	left_click.pressed=true
	app._unhandled_input(left_click)
	_check(not app.firing and not app.tap,"Clic izquierdo con arma baja no dispara")
	var right_click:=InputEventMouseButton.new()
	right_click.button_index=MOUSE_BUTTON_RIGHT
	right_click.pressed=true
	app._unhandled_input(right_click)
	_check(app.aiming,"Mantener clic derecho apunta")
	app._unhandled_input(left_click)
	_check(app.firing and app.tap,"Clic izquierdo apuntando dispara")
	right_click.pressed=false
	app._unhandled_input(right_click)
	_check(not app.aiming and not app.firing,"Soltar clic derecho baja el arma")
	app._reset_input()
	app._unhandled_input(_key(KEY_C))
	_check(app.pending.is_empty(),"C inicia la pulsación sin cambiar postura")
	var release_c := _key(KEY_C)
	release_c.pressed = false
	app._unhandled_input(release_c)
	_check(app.pending=="posture","C corta alterna agachado")
	app.pending=""
	app._unhandled_input(_key(KEY_C))
	app._posture_pressed_at = Time.get_ticks_msec() - app.POSTURE_HOLD_MS - 1
	app._unhandled_input(release_c)
	_check(app.pending=="prone","C larga alterna acostado")
	app.pending=""
	app._unhandled_input(_key(KEY_F))
	_check(app.pending=="loot","F prepara la acción en juego")
	app._unhandled_input(_key(KEY_M))
	_check(app.hud.show_map and app.pending.is_empty(),"abrir mapa cancela F")
	app._unhandled_input(_key(KEY_F))
	_check(app.pending.is_empty(),"F no recoge con el mapa abierto")
	app._unhandled_input(_key(KEY_ESCAPE))
	app._unhandled_input(_key(KEY_F))
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(app.pending.is_empty(),"pérdida de foco cancela F")
	app._resume()
	app._unhandled_input(_key(KEY_F))
	app.game._players[app.id].alive=false
	app._receive(app.game.snapshot(),app.id)
	_check(app.pending.is_empty() and app.menu.page=="dead","muerte cancela F pendiente")
	app._unhandled_input(_key(KEY_F))
	_check(app.pending.is_empty(),"F no recoge al morir")
	app.sound.shutdown()
	print("Controles saqueo: ",checks," comprobaciones, ",failures," fallos.")
	quit(1 if failures else 0)
