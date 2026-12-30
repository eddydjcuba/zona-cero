extends SceneTree
# Prueba gráfica reproducible, ejecutarla con una ventana activa y sin --headless.
var app
var output=OS.get_environment("TEMP").path_join("zc_")
func _initialize():
	call_deferred("_run")
func shot(id):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+id+".png")
func press(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	Input.parse_input_event(e)
	await process_frame
	await process_frame
	e.pressed=false
	Input.parse_input_event(e)
	await process_frame
func click(pos):
	for flag in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=pos
		e.pressed=flag
		e.button_index=MOUSE_BUTTON_LEFT
		app.menu._gui_input(e) if app.menu.visible else app._unhandled_input(e)
		await process_frame
func _run():
	# Stable PC reference frame even when the host desktop is in portrait mode.
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(1440,810)
	await process_frame
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	for i in 5:await process_frame
	await shot("menu")
	await click(Vector2(182,394))
	await shot("net")
	print("Network menu ",app.menu.page)
	app._choose("home")
	await process_frame
	await process_frame
	await click(Vector2(186,477))
	if not app.arena:
		printerr("No training")
		quit(1)
		return
	for i in 6: await process_frame
	print("Focus ",root.has_focus()," mode ",app.menu.page)
	await shot("game")
	await press(KEY_F)
	await create_timer(.2).timeout
	print("Weapon ",app.me.weapon," mag ",app.me.mag)
	var aim_click=InputEventMouseButton.new()
	aim_click.button_index=MOUSE_BUTTON_RIGHT
	aim_click.pressed=true
	app._unhandled_input(aim_click)
	await process_frame
	await click(Vector2(956,400))
	await create_timer(.15).timeout
	print("Shot mag ",app.me.mag)
	aim_click.pressed=false
	app._unhandled_input(aim_click)
	await press(KEY_R)
	await shot("reload")
	await press(KEY_M)
	await shot("map")
	await press(KEY_M)
	var old=Vector2(app.me.x,app.me.y)
	var evt=InputEventKey.new()
	evt.keycode=KEY_D
	evt.physical_keycode=KEY_D
	evt.pressed=true
	Input.parse_input_event(evt)
	await create_timer(.75).timeout
	evt.pressed=false
	Input.parse_input_event(evt)
	print("Displacement ",old.distance_to(Vector2(app.me.x,app.me.y)), " FPS ",Engine.get_frames_per_second())
	await shot("moved")
	await press(KEY_ESCAPE)
	await shot("pause")
	await press(KEY_ESCAPE)
	if app.menu.page=="pause":app._resume()
	var p=app.game._players[app.id]
	app.game._die(p)
	await create_timer(.18).timeout
	print("death ",app.menu.page)
	if app.me.alive or app.menu.page!="dead":
		quit(1)
		return
	await shot("death")
	for option in app.menu.options:
		if option[0]=="respawn":
			await click(option[1].get_center())
			break
	await create_timer(.24).timeout
	print("Reaparecer con clic ",app.me.alive)
	if not app.me.alive or app.menu.visible:
		quit(1)
		return
	app.game._die(app.game._players[app.id])
	await create_timer(.2).timeout
	await press(KEY_ENTER)
	await create_timer(.22).timeout
	print("reentry ",app.me.alive," ",app.menu.page)
	if not app.me.alive or app.menu.visible:
		push_error("No reapareció desde el menú de muerte")
		quit(1)
		return
	await shot("forest")
	app._choose("home")
	root.close_requested.emit()
	if not app.closing:
		printerr("El cierre del menú no activó la limpieza")
		quit(1)
		return
	print("Cierre normal solicitado")
	create_timer(3.0).timeout.connect(func():
		printerr("No se completó el cierre")
		quit(1))
