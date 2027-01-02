extends SceneTree
## ZC-07. Ejecutar cada rol en un proceso. Usar solo copias sintéticas.
## -- <seed|host|A|B> <ruta absoluta de rollback07> <pre|previous|migrated|restored> <puerto>
## Para exportar la prueba antigua, una escena aislada llama a run_probe(get_tree()).
const Network = preload("res://network.gd")
const Sim = preload("res://sim.gd")
const WATER := "paso-house:0"
const GUN := "start-east:0"


func _initialize():
	call_deferred("_run")


func _run():
	quit(await run_probe(self))


static func _token(role: String) -> String:
	return ("zc07-synthetic-" + role).sha256_text()


static func _write(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		return false
	file.store_var(data,false)
	file.close()
	var reader := FileAccess.open(path,FileAccess.READ)
	return reader != null and reader.get_var(false) == data


static func _seed(folder: String) -> int:
	if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_absolute(folder) != OK:
		return 1
	var game = Sim.new(0,0)
	for role in ["A","B"]:
		var id = game.add(role)
		var actor = game._players[id]
		var item_id = WATER if role == "A" else GUN
		var matches = game._items.filter(func(it): return it.item_id == item_id)
		if matches.size() != 1:
			return 1
		actor.x = matches[0].x
		actor.y = matches[0].y
		var result = game.operation(id,{"life_id":actor.life_id,"op_id":1,
			"action":"loot","item_id":item_id,"rev":1})
		if not result.ok:
			return 1
		if role == "B":
			actor.guns.shotgun.mag = 1
			actor.guns.shotgun.reserve = 3
		var path = folder.path_join(_token(role).sha256_text()+".dat")
		if not _write(path,{"v":1,"character":game.save_character(id)}):
			return 1
	if not _write(folder.path_join("mapa.dat"),game.save_world()):
		return 1
	print("PASS partida sintética con dos fichas y mapa previo")
	return 0


static func _reference(base: String, role: String) -> Dictionary:
	var path = base.path_join("pre").path_join(_token(role).sha256_text()+".dat")
	var source := FileAccess.open(path,FileAccess.READ)
	return source.get_var(false).character if source else {}


static func _matches(player: Dictionary, record: Dictionary) -> bool:
	if record.is_empty():
		return false
	var gun = record.guns[record.weapon]
	return player.life_id == record.life_id and player.last_op == 1 and player.water == record.water \
		and player.weapon == record.weapon and player.mag == gun.mag and player.reserve == gun.reserve


static func _check_host(server, base: String) -> bool:
	var found := {}
	for user in server._users.values():
		var actor = server._game._players[user.id]
		if actor.name not in ["A","B"] or found.has(actor.name):
			return false
		var record := _reference(base,actor.name)
		if record.is_empty() or actor.operations != record.operations:
			return false
		var item = WATER if actor.name == "A" else GUN
		var kind = "water" if actor.name == "A" else "shotgun"
		var carried = actor.carried.get(kind,[])
		var original = record.carried.get(kind,[]).filter(func(unit): return unit.item_id==item)
		if original.size()!=1 or original[0].item_id!=item:
			return false
		if carried.filter(func(unit): return unit.item_id==item and unit.rev==original[0].rev).size()!=1:
			return false
		found[actor.name] = item
	var state = server._game.snapshot()
	if state.loot.any(func(it): return it.item_id in [WATER,GUN]):
		return false
	print("Servidor, ejemplares por dueño ",found,". Ninguno duplicado en suelo.")
	return found.size() == 2


static func run_probe(tree: SceneTree) -> int:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4:
		return 2
	var role := args[0]
	var base := args[1].replace("\\","/").simplify_path()
	var name := args[2]
	var port := args[3].to_int()
	if not base.is_absolute_path() or base.get_file() != "rollback07" or not FileAccess.file_exists(base.path_join("SYNTHETIC")):
		return 2
	if role == "seed" and name == "pre":
		return _seed(base.path_join(name))
	if name not in ["previous","migrated","restored"] or role not in ["host","A","B"] or port < 34000 or port > 49000:
		return 2
	var folder := base.path_join(name)
	if not FileAccess.file_exists(folder.path_join("mapa.dat")):
		return 2
	var net := Network.new()
	net.save_dir = folder
	tree.root.add_child(net)
	var status = {"connected":false,"failed":false}
	net.failed.connect(func(reason):
		printerr(reason)
		status.failed = true)
	var deadline := Time.get_ticks_msec()+14000
	if role == "host":
		if net.serve(port) != OK:
			return 1
		print("Servidor de ensayo activo ",name," UDP ",port)
		while Time.get_ticks_msec() < deadline and not status.failed:
			if not status.connected and net._users.size() == 2:
				status.connected = _check_host(net,base)
				status.failed = not status.connected
			if status.connected and net._users.is_empty():
				break
			await tree.physics_frame
		status.failed = status.failed or not net._users.is_empty()
	else:
		var reference := _reference(base,role)
		net.received.connect(func(frame,id):
			if frame.roster.size()!=2 or status.connected:
				return
			for row in frame.players:
				if row.id == id:
					status.connected = _matches(row,reference)
					status.failed = not status.connected
					print(role," vida y revisión conservadas=",status.connected," agua=",row.water,
						" arma=",row.weapon," mag=",row.mag," reserva=",row.reserve))
		if net.join_server("127.0.0.1",role,_token(role),port) != OK:
			return 1
		while Time.get_ticks_msec() < deadline and not status.failed and not status.connected:
			await tree.physics_frame
		await tree.create_timer(0.35).timeout
	net.leave()
	var ok = status.connected and not status.failed
	print("PASS " if ok else "FAIL ",name," ",role)
	return 0 if ok else 1
