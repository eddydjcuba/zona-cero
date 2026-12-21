extends SceneTree
## ZC-02 seven existing ground models at a fixed camera. Set ZC02_SHOT to a PNG path.
var app

func _initialize():call_deferred("_run")

func _run():
	var target=OS.get_environment("ZC02_SHOT")
	if target.is_empty():
		push_error("Set ZC02_SHOT")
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
	app.graphics.apply_preset(3)
	app.game=app.Simulation.new(0,0)
	app.id=app.game.add("Catálogo")
	var p=app.game._players[app.id]
	p.x=63.0
	p.y=65.0
	var kinds=["med","rifle","shotgun","ammo","water","armor","food"]
	app.game._items.clear()
	for i in kinds.size():
		app.game._items.append({"x":59.0+i*1.35,"y":66.0,"type":kinds[i],"ready":0.0})
	app._receive(app.game.snapshot(),app.id)
	app.arena.zoom=13.0
	for i in 12:
		app._process(1.0/30.0)
		await process_frame
	await RenderingServer.frame_post_draw
	var ok=root.get_texture().get_image().save_png(target)
	print("VISTA catálogo: ",kinds," imagen=",target," error=",ok)
	app.sound.shutdown()
	quit(1 if ok!=OK else 0)
