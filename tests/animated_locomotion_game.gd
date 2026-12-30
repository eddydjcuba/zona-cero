extends SceneTree
## Run the same movement sequence on the real isometric training map.
var app
var player
var failed := 0
func _initialize(): call_deferred("run")
func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.menu.set_process(false)
	app.graphics.apply_preset(0)
	app.game = app.Simulation.new(0, 0)
	app.id = app.game.add("Prueba 8 direcciones")
	player = app.game._players[app.id]
	app.game._equip(player, "rifle")
	player.x = 64.0
	player.y = 71.0
	app._receive(app.game.snapshot(), app.id)
	app.arena.zoom = 3.8
	app.arena.smooth_zoom = 3.8
	var path = OS.get_environment("TEMP").path_join("zc_8direcciones")
	DirAccess.make_dir_recursive_absolute(path)
	var aim := 0.0
	for mode in ["jog", "sprint", "crouch"]:
		player.stance = "crouched" if mode == "crouch" else "standing"
		for direction in [0, 4, 1, 5, 2, 6, 3, 7]:
			# Same mapping of WASD to world as main.gd, including diagonals.
			var move := Vector2.from_angle(direction * PI / 4.0).rotated(-PI / 4.0)
			var before := Vector2(float(player.x), float(player.y))
			for frame in 18:
				app.game.input(app.id, {"dx":move.x, "dy":move.y, "angle":aim, "sprint":mode == "sprint"})
				app.game.step(1.0 / 30.0)
				app._receive(app.game.snapshot(), app.id)
				app.arena.render(app.state, app.me, 1.0 / 30.0, aim)
				await process_frame
			var actor = app.arena.actors[app.id]
			var travel := Vector2(float(player.x), float(player.y)) - before
			var dot := travel.normalized().dot(move)
			var expected := clampi(roundi(angle_difference(aim, move.angle()) / (PI / 4.0)), -4, 4)
			var actual: int = actor._direction_sector
			var same_sector := actual == expected or (absi(actual) == 4 and absi(expected) == 4)
			if dot < .9 or travel.length() < .5 or actor._gait != mode or not same_sector:
				failed += 1
			print(mode, " screen direction ", direction, " displacement ", snappedf(travel.length(), .01), " sector ", actual, " clip ", actor._clip, " rate ", snappedf(actor._animation.speed_scale, .01))
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.path_join("%s_%d.png" % [mode, direction]))
	app.sound.shutdown()
	print("Isometrico real: 24 recorridos, ", failed, " fallos. Capturas: ", path)
	quit(1 if failed else 0)
