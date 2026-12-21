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
	app.inventory_system.set_enabled(true)
	app.inventory_system.open_inventory()
	for frame in 15:
		await process_frame
		await RenderingServer.frame_post_draw
	if not app.inventory_system.is_open():
		push_error("El inventario no se abrió en entrenamiento")
		app.sound.shutdown()
		quit(1)
		return
	root.get_texture().get_image().save_png("res://capturas/inventario_entrenamiento.png")
	print("Inventario visible en entrenamiento: capturas/inventario_entrenamiento.png")
	app.sound.shutdown()
	quit()
