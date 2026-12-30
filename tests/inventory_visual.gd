extends SceneTree
## Godot --path . --script tests/inventory_visual.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.menu.set_process(false)
	app.graphics.apply_preset(0)
	app.game = app.Simulation.new(0, 0)
	app.id = app.game.add("Inventario")
	app._receive(app.game.snapshot(), app.id)
	var weapon = OS.get_environment("ZC_TEST_WEAPON")
	if weapon in ["pistol", "rifle", "shotgun"]:
		if weapon != "pistol":
			app.game._equip(app.game._players[app.id],weapon)
		app._receive(app.game.snapshot(),app.id)
	app.inventory_system.set_enabled(true)
	app.inventory_system.open_inventory()
	for frame in 15:
		await process_frame
		await RenderingServer.frame_post_draw
	if app.menu.page == "pause":
		app._resume()
		app.inventory_system.set_enabled(true)
		app.inventory_system.open_inventory()
		for frame in 5:
			await process_frame
			await RenderingServer.frame_post_draw
	if not app.inventory_system.is_open():
		push_error("El inventario no se abrió en entrenamiento")
		app.sound.shutdown()
		quit(1)
		return
	app.hud.refresh(app.me,app.state)
	if not app.hud.inventory_open or app.hud.get_parent().layer <= app.inventory_system.inventory_layer.layer:
		push_error("HUD oculto por el inventario")
		quit(1)
		return
	await RenderingServer.frame_post_draw
	var output = "res://capturas/inventario_%s.png" % weapon if weapon in ["rifle", "shotgun"] else "res://capturas/inventario_entrenamiento.png"
	if OS.get_environment("ZC_INVENTORY_CAPTURE") != "":
		output = OS.get_environment("ZC_INVENTORY_CAPTURE")
	root.get_texture().get_image().save_png(output)
	app.inventory_system.close_inventory()
	if app.hud.inventory_open:
		quit(1)
		return
	print("Inventario visible en entrenamiento: ", output)
	app.sound.shutdown()
	quit()
