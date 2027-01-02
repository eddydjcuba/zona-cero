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
	app.game._die(app.game._players[app.id])
	app._receive(app.game.snapshot(),app.id)
	_check(app.pending.is_empty() and app.menu.page=="dead","muerte cancela E pendiente")
	app._unhandled_input(_key(KEY_E))
	_check(app.pending.is_empty(),"E no recoge al morir")
	var prior=app.me.life_id
	app._choose("respawn")
	app._physics_process(1.0/30)
	_check(app.me.alive and app.me.life_id!=prior and not app.menu.visible,"Reaparecer desde menú local")
	app._leave()
	await process_frame
	var host=app.Network.new()
	root.add_child(host)
	var port=randi_range(37000,46000)
	var folder="user://menu-life-"+str(Time.get_ticks_usec())
	host.save_dir=folder
	_check(host.serve(port)==OK,"Servidor de prueba")
	host._game=app.Simulation.new(0,0)
	app.online=true
	app.net.join_server("127.0.0.1","Menu","test-menu".sha256_text(),port)
	var end=Time.get_ticks_msec()+4000
	while app.me.is_empty() and Time.get_ticks_msec()<end:
		await physics_frame
	if not app.me.is_empty():
		prior=app.me.life_id
		var actor=host._game._players[app.id]
		actor.water=14
		app.Simulation.Inventory.migrate(actor)
		while not app.me.inventory.overloaded and Time.get_ticks_msec()<end:
			await physics_frame
		_check(app.me.inventory.mass_g==15800,"Excedente recibido del servidor")
		app._unhandled_input(_key(KEY_G))
		app._physics_process(1.0/30)
		while app.me.inventory.overloaded and Time.get_ticks_msec()<end:
			await physics_frame
		_check(actor.water==13 and app.me.inventory.mass_g==14800,"G descarga una sola botella en red")
		host._game._die(actor)
		while app.me.alive and Time.get_ticks_msec()<end:
			await physics_frame
		_check(app.menu.page=="dead","Menú de muerte en red")
		app._choose("respawn")
		app._physics_process(1.0/30)
		while not app.me.alive and Time.get_ticks_msec()<end:
			await physics_frame
		_check(app.me.alive and app.me.life_id!=prior and not app.menu.visible,"Reaparecer desde menú en red")
	else:
		_check(false,"Conexión de menú")
	app._leave()
	host.leave()
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	app.sound.shutdown()
	await create_timer(0.18).timeout
	print("Controles saqueo: ",checks," comprobaciones, ",failures," fallos.")
	quit(1 if failures else 0)
