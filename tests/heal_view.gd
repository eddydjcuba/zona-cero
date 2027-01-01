extends SceneTree
# Lanzar con -- <rol> <puerto> <directorio temporal vacío>, roles host, A y B.
const Net = preload("res://network.gd")
var args = OS.get_cmdline_user_args()
var role = args[0]
var port = int(args[1])
var folder = args[2]
var app
var done := false


func _initialize():
	call_deferred("_run")


func _run():
	create_timer(120).timeout.connect(func(): quit(1))
	if role == "host":
		var server = Net.new()
		root.add_child(server)
		server.save_dir = folder.path_join("data")
		if server.serve(port) != OK:
			quit(1)
			return
		for actor in server._game._players.values():
			if actor.bot:
				server._game.remove(actor.id)
		while server._users.size() < 2:
			await physics_frame
		var players = server._game._players.values()
		var a = players[0] if players[0].name == "A" else players[1]
		var b = players[1] if a == players[0] else players[0]
		a.hp = 95.0
		b.x = a.x - 1.2
		b.y = a.y - 1.2
		while a.med != 0:
			await physics_frame
		print("host hp=", a.hp, " med=", a.med)
		await create_timer(5).timeout
		quit(0 if a.hp == 100 else 1)
		return
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.online = true
	app.menu.set_page("connecting")
	if app.net.join_server("127.0.0.1", role, role.sha256_text(), port) != OK:
		quit(1)
		return
	while not app.arena or app.arena.actors.size() != 2:
		await process_frame
	for i in 5:
		await RenderingServer.frame_post_draw
	var ready = folder.path_join("ready")
	if role == "B":
		FileAccess.open(ready, FileAccess.WRITE).close()
	else:
		while not FileAccess.file_exists(ready) or app.me.hp != 95:
			await process_frame
		app.net.send_input({"action":"med"})
	while not done:
		await process_frame
		if role == "B":
			for p in app.state.players:
				if p.id == app.id:
					continue
				if p.has("hp") or p.has("med") or app.state.events.any(func(e): return e.type == "message" and e.id != app.id):
					quit(1)
					return
				for child in app.arena.actors[p.id].get_children():
					if child is Label3D and child.text == "Curándose":
						done = true
		else:
			done = app.me.hp == 100 and app.me.med == 0 and app.state.events.any(func(e): return e.type == "message" and e.id == app.id)
	await RenderingServer.frame_post_draw
	var err = root.get_texture().get_image().save_png(folder.path_join(role + ".png"))
	print("PASS ",role," capture=",err)
	await create_timer(2).timeout
	quit(0 if err == OK else 1)
