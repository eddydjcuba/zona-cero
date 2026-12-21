extends SceneTree
## Visible proof of ZC-01. Set ZC01_FRAMES to an existing output folder.
## Godot --path . --script tests/loot_visual.gd -- --ultra

var app

func _initialize():call_deferred("_run")

func _run():
	var folder=OS.get_environment("ZC01_FRAMES")
	if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
		push_error("ZC01_FRAMES must name an existing directory")
		quit(1)
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size=Vector2i(1280,720)
	await process_frame
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.menu.set_process(false)
	app.graphics.apply_preset(3 if OS.get_cmdline_user_args().has("--ultra") else 0)
	app.game=app.Simulation.new(0,0)
	app.id=app.game.add("ZC01")
	app._receive(app.game.snapshot(),app.id)
	app.arena.zoom=6.5
	for frame in 43:
		if frame==12:
			var key=InputEventKey.new()
			key.keycode=KEY_E
			key.pressed=true
			app._unhandled_input(key)
			app._physics_process(1.0/30.0)
			app._physics_process(1.0/30.0)
			if app.me.primary!="rifle":
				push_error("E did not pick up the rifle")
				app.sound.shutdown()
				quit(1)
				return
		if frame==27:
			app.game._items.clear()
			app._receive(app.game.snapshot(),app.id)
		if frame==29:
			var empty_key=InputEventKey.new()
			empty_key.keycode=KEY_E
			empty_key.pressed=true
			app._unhandled_input(empty_key)
			app._physics_process(1.0/30.0)
			app._physics_process(1.0/30.0)
			if app.hud.toast!="Sin suministros al alcance":
				push_error("The empty-world rejection was not shown")
				app.sound.shutdown()
				quit(1)
				return
		app._process(1.0/30.0)
		await process_frame
		await RenderingServer.frame_post_draw
		if frame in [10,22,36]:
			var name="antes.png" if frame==10 else ("despues.png" if frame==22 else "rechazo.png")
			root.get_texture().get_image().save_png(folder.path_join(name))
		root.get_texture().get_image().save_png(folder.path_join("frame_%03d.png"%frame))
	print("VISTA ",app.me.primary," aviso=",app.hud._pickup," rechazo=",app.hud.toast," frames=43")
	app.sound.shutdown()
	quit()
