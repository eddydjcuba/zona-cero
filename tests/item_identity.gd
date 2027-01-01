extends SceneTree
const Sim = preload("res://sim.gd")
const Net = preload("res://network.gd")
var errors := 0


func check(ok, label):
	if not ok:
		errors += 1
		push_error(label)
	else:
		print("PASS ", label)


func _initialize():
	var game = Sim.new(0,0)
	var initial = game.snapshot().loot
	var point = game.world.loot[0]
	var v1 = {"version":1,"depleted":[{"x":point.x,"y":point.y,"type":point.type,"wait":13.5}],"drops":[]}
	for mag in [4,0]:
		v1.drops.append({"type":"rifle","gun":{"mag":mag,"reserve":0},"x":63.0,"y":65.0,"expires":23.0})
	var copy = v1.duplicate(true)
	check(game.load_world(copy) and v1 == copy,"Migración sin modificar el original")
	var v2 = game.save_world()
	check(v2.depleted[0].wait == 13.5 and v2.drops[0].expires == 23.0,"Tiempos restantes")
	var ids = {}
	for drop in v2.drops:
		ids[drop.item_id] = drop.gun.mag
	print("Antes ",ids)
	check(ids.size()==2 and ids.values().has(4) and ids.values().has(0),"Dos fusiles distintos")
	var extra = point.duplicate()
	extra.spawn_id = "otro-punto"
	game.world.loot.append(extra)
	check(not game.load_world(v1) and game.load_error.contains("ambiguo") and game.save_world()==v2,"Ambigüedad detiene la migración")
	v2.generations[extra.spawn_id] = 0
	game.world.loot.reverse()
	v2.drops.reverse()
	check(game.load_world(v2),"Reordenar puntos y ejemplares")
	game.step(13.6)
	var same = game.snapshot().loot.filter(func(it):return it.spawn_id in [point.spawn_id,extra.spawn_id])
	print("Reposición ",initial[0].item_id," -> ",same)
	check(same.size()==2 and same[0].item_id != same[1].item_id and same.all(func(it):return it.item_id != initial[0].item_id),"Dos puntos idénticos y nueva generación")
	var p = game._players[game.add("A")]
	p.x = 63.0
	p.y = 65.0
	game._loot(p)
	var keys = ids.keys()
	keys.sort()
	var after = game.save_world()
	print("Después ",after.drops)
	check(after.drops.size()==1 and after.drops[0].item_id==keys[1] and after.drops[0].gun.mag==ids[keys[1]],"Retirar solo el primero")
	var restored = Sim.new(0,0)
	restored.world.loot.append(extra)
	check(restored.load_world(bytes_to_var(var_to_bytes(after))),"Reinicio")
	var q = restored._players[restored.add("B")]
	restored.load_character(q.id,game.save_character(p.id))
	restored._drop(q,"rifle",Vector2.ZERO)
	var returned = restored._items.back()
	check(returned.item_id == keys[0] and returned.gun.mag == ids[keys[0]],"Conservar arma equipada al guardar y volver a soltar")
	var broken = after.duplicate(true)
	broken.drops.append(broken.drops[0])
	check(not restored.load_world(broken),"ID duplicado rechazado")
	var future = after.duplicate(true)
	future.drops[0].spawn_id = "start-west"
	future.drops[0].item_id = "start-west:1"
	check(not restored.load_world(future),"Rechazar generación futura")
	var missing = after.duplicate(true)
	missing.generations.erase(point.spawn_id)
	check(not restored.load_world(missing),"Rechazar generaciones ausentes")
	var net = Net.new()
	net.save_dir = "user://migration-" + str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(net.save_dir)
	var path = net.save_dir.path_join("mapa.dat")
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_var(v1)
	file.close()
	var original = FileAccess.get_sha256(path)
	check(net.serve(randi_range(35000,46000)) == OK,"Abrir copia v1")
	net.leave()
	check(FileAccess.get_sha256(path+".v1.bak") == original and FileAccess.get_sha256(path)==original and net.storage.read_latest().world.version == 2,"Respaldo íntegro y escritura v2")
	# Simular otra migración desde cero sin cambiar el respaldo original.
	for name in DirAccess.get_files_at(net.save_dir):
		if name.begins_with("zc-"):
			DirAccess.remove_absolute(net.save_dir.path_join(name))
	file = FileAccess.open(path,FileAccess.WRITE)
	v1.depleted[0].wait = 11.0
	file.store_var(v1)
	file.close()
	original = FileAccess.get_sha256(path)
	check(net.serve(randi_range(35000,46000)) == ERR_FILE_CORRUPT and FileAccess.get_sha256(path)==original,"Fallo sin sobrescritura")
	check(DirAccess.copy_absolute(path + ".v1.bak",path) == OK and FileAccess.open(path,FileAccess.READ).get_var() == copy,"Restaurar copia anterior byte a byte")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".v1.bak")
	DirAccess.remove_absolute(net.save_dir)
	net.free()
	quit(int(errors > 0))
