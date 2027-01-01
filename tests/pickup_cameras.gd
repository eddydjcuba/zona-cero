extends SceneTree
## ZC-06. Solo captura de desarrollo. ZC06_FRAMES indica la carpeta de destino.
## godot --resolution 1280x720 --audio-driver Dummy --script tests/pickup_cameras.gd -- --ultra
const Loot = preload("res://loot_selector.gd")
const BOTTLE := "paso-prueba:0"
const EYE_HEIGHT := 1.62
const FRAME_SIZE := Vector2i(1280,720)
var folder := OS.get_environment("ZC06_FRAMES")
var profile := "Ultra" if OS.get_cmdline_user_args().has("--ultra") else "Bajo"
var failures := 0
var app
var rival_id: int
var eyes: Camera3D


func _initialize():
	call_deferred("_run")


func _check(ok, label):
	if not ok:
		failures += 1
		push_error(label)


func _run():
	if DisplayServer.get_name() == "headless" or folder.is_empty() or DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Hace falta una ventana y una carpeta de capturas ZC06_FRAMES")
		quit(1)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = FRAME_SIZE
	await process_frame
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.menu.set_process(false)
	app.graphics.apply_preset(3 if profile=="Ultra" else 0)
	# El mundo no avanza entre ambas vistas.
	await _compare("calle",Vector2(64.1,65.4),Vector2(65.3,64.2),Vector2(67.8,62.7),true,true)
	await _compare("puerta",Vector2(58,62),Vector2(58,60),Vector2(58,58.8),true,true)
	await _compare("muro",Vector2(60.4,62),Vector2(60.4,60),Vector2(60.4,58.8),false,false)
	await _compare("lejos",Vector2(58,62.1),Vector2(58,60),Vector2(58,58.8),true,false)
	app.sound.shutdown()
	print("ZC-06 VISTA ",profile," errores ",failures)
	quit(int(failures>0))


func _compare(label:String, origin:Vector2, target:Vector2, rival:Vector2, clear:bool, in_reach:bool):
	# Cada par de cámaras comparte un mundo de prueba nuevo.
	app.game = app.Simulation.new(0,0)
	app.id = app.game.add("Observador")
	rival_id = app.game.add("Rival")
	var sim = app.game
	var p = sim._players[app.id]
	p.x = origin.x
	p.y = origin.y
	p.angle = (target-origin).angle()
	var q = sim._players[rival_id]
	q.x = rival.x
	q.y = rival.y
	q.angle = (origin-rival).angle()
	_check(sim._free(origin) and sim._free(rival), label+" posiciones transitables")
	sim._items = [sim._slot({"spawn_id":"paso-prueba","type":"water","def_id":"water","x":target.x,"y":target.y},0,0.0)]
	var frame = sim.snapshot()
	app._receive(frame,app.id)
	var arena = app.arena
	if not eyes:
		eyes = Camera3D.new()
		eyes.environment = arena.camera.environment
		eyes.near = 0.08
		eyes.far = 81.0
		eyes.fov = 70.0
		arena.add_child(eyes)
	arena.camera.show()
	arena.camera.make_current()
	arena.zoom = 8.0
	arena.smooth_zoom = 8.0
	for id in [app.id,rival_id]:
		var row = sim._players[id]
		arena.actors[id].position = Vector3(row.x,0,row.y)
	for i in 4:
		arena.render(frame,app.me,1.0/30,p.angle)
	arena.sync_items(frame,app.me)
	var expected = BOTTLE if in_reach else ""
	var selected = Loot.choose(origin,sim._items,sim._clock,sim._loot_walls)
	_check(selected.get("item_id","")==expected,label+" selección de la simulación")
	_check(Loot._clear(origin,rival,sim._loot_walls)==clear,label+" línea de visión hacia rival")
	_check(arena.supplies.has(BOTTLE)==clear,label+" modelo de botella")
	print(label," origen=",origin," objeto=",target," rival=",rival," distancia=",origin.distance_to(target)," m alcance=",Loot.REACH," m despejado=",clear)
	var iso_request = await _capture(label,"iso",arena.camera,expected)
	# El posprocesado del objetivo ortográfico no es válido en perspectiva.
	# Ocultar el cuerpo propio evita ver la cara desde dentro. No se crea un arma falsa.
	arena.camera.hide()
	arena.actors[app.id].hide()
	eyes.position = arena.actors[app.id].position + Vector3.UP*EYE_HEIGHT
	eyes.rotation = Vector3(deg_to_rad(-26.0),-p.angle-PI/2.0,0.0)
	eyes.make_current()
	var eye_request = await _capture(label,"ojos",eyes,expected)
	_check(iso_request == eye_request,label+" misma intención")
	# Probar la intención capturada en la regla local. Si falta el aviso, forzar
	# la misma petición a la simulación para verificar que tampoco la acepta.
	var before = p.water
	var source = eye_request if in_reach else frame.loot[0]
	var result = sim.operation(p.id,{"life_id":p.life_id,"op_id":p.last_op+1,"action":"loot",
		"item_id":source.get("item_id",""),"rev":source.get("rev",0)})
	_check(result.ok==in_reach and p.water==before+int(in_reach),label+" resultado y cantidad")
	print(label," resultado=",result.text," agua=",before," -> ",p.water)
	arena.actors[app.id].show()
	arena.camera.show()
	arena.camera.make_current()


func _capture(label:String, view:String, camera:Camera3D, expected:String):
	app.hud.refresh(app.me,app.state)
	app._queue_action("loot")
	var order = app.queued_actions.pop_front()
	var request = order.target if order else {}
	app.pending = ""
	var key = profile+"_"+label+"_"+view
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_check(root.get_camera_3d()==camera,key+" cámara activa")
	_check(app.hud.pickup_target.get("item_id","")==expected,key+" objetivo del cliente")
	_check(app.hud._pickup==("Agua" if expected==BOTTLE else ""),key+" aviso del HUD")
	_check(request.get("item_id","")==expected and request.get("rev",0)==int(expected==BOTTLE),key+" petición y revisión")
	var pixels = 0.0
	if app.arena.supplies.has(BOTTLE):
		var node = app.arena.supplies[BOTTLE]
		var at = node.global_position
		var height = app.arena.supply_bounds.water.size.y
		var projected = camera.unproject_position(at+Vector3.UP*height)
		pixels = projected.distance_to(camera.unproject_position(at))
		_check(node.get_node("Acento").visible==(expected==BOTTLE),key+" indicador")
		_check(camera.is_position_in_frustum(at) and pixels>1.0,key+" encuadre de la botella")
	var image = root.get_texture().get_image()
	_check(image.get_size()==FRAME_SIZE,key+" resolución")
	_check(image.save_png(folder.path_join(key+".png"))==OK,key+" guardado PNG")
	var rival = app.arena.actors[rival_id]
	var torso = camera.unproject_position(rival.global_position + Vector3.UP*1.15)
	rival.hide()
	await RenderingServer.frame_post_draw
	var empty = root.get_texture().get_image()
	rival.show()
	# Diferencias de luminancia grandes en el torso, para excluir los cambios
	# sutiles del posprocesado animado entre fotogramas consecutivos.
	var changed := 0
	for y in range(int(torso.y)-14,int(torso.y)+14):
		for x in range(int(torso.x)-14,int(torso.x)+14):
			if Rect2i(Vector2i.ZERO,FRAME_SIZE).has_point(Vector2i(x,y)):
				if absf(image.get_pixel(x,y).get_luminance()-empty.get_pixel(x,y).get_luminance())>0.065:
					changed+=1
	if label == "calle":
		_check(changed>30,key+" rival a la vista")
	elif label == "muro":
		_check(changed<20,key+" muro opaco")
	print(key," objetivo=",request.get("item_id","")," altura proyectada px=",snappedf(pixels,0.1),
		" altura cámara m=",camera.position.y," píxeles distintos de torso=",changed,"/784")
	return request
