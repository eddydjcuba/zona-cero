extends SceneTree
## Ejecutar con --headless --path . --script res://tests/net_test.gd.
## Dos clientes ENet reales por loopback, servidor dedicado en puerto temporal.
const Net = preload("res://network.gd")
const Sim = preload("res://sim.gd")
const Hud = preload("res://hud.gd")
var server := Net.new()
var a := Net.new()
var b := Net.new()
var duplicate := Net.new()
var state := [{}, {}]
var failures := []
var denied := false
var tokens := ["tester-a".sha256_text(), "tester-b".sha256_text()]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	server.save_dir = "user://net-test-" + str(Time.get_ticks_usec())
	for node in [server, a, b, duplicate]:
		root.add_child(node)
	a.received.connect(_receive.bind(0))
	b.received.connect(_receive.bind(1))
	a.failed.connect(_error)
	b.failed.connect(_error)
	duplicate.failed.connect(func(reason): denied = reason.contains("conectado"))
	await _exercise()
	for node in [a, b, duplicate, server]:
		node.leave()
	for token in tokens:
		var path := server.save_dir.path_join(token.sha256_text() + ".dat")
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(server.save_dir.path_join("mapa.dat"))
	DirAccess.remove_absolute(server.save_dir)
	print("ENet: ", "PASS" if failures.is_empty() else "FAIL " + str(failures))
	quit(0 if failures.is_empty() else 1)


func _error(reason: String) -> void:
	failures.append(reason)
	push_error(reason)


func _receive(snapshot: Dictionary, id: int, slot: int) -> void:
	var all := {}
	for p in snapshot.players:
		all[p.id] = p
	if all.has(id):
		state[slot] = {"self": all[id], "players": all, "events": snapshot.events,"loot":snapshot.loot}


func _until(check: Callable, label: String, ms := 2500) -> bool:
	var deadline := Time.get_ticks_msec() + ms
	while not check.call():
		if Time.get_ticks_msec() > deadline:
			_error(label)
			return false
		await physics_frame
	print("PASS ", label)
	return true


func _exercise() -> void:
	var port := randi_range(34000, 47000)
	if server.serve(port) != OK:
		_error("No se pudo abrir el puerto de prueba")
		return
	# Prueba controlada sin IA, mismo mapa y físicas.
	server._game = Sim.new(0, 0)
	if a.join_server("127.0.0.1", "Ana", tokens[0], port) != OK or b.join_server("127.0.0.1", "Ben", tokens[1], port) != OK:
		_error("Inicio de los clientes")
		return
	if not await _until(func(): return state.all(func(s): return s.get("players", {}).size() == 2), "Ambos clientes ven el mismo mundo"):
		return
	var aid: int = state[0].self.id
	var bid: int = state[1].self.id
	if aid == bid or state[1].players[aid].name != "Ana" or state[0].players[bid].name != "Ben":
		_error("Asignación de identificadores")
		return
	a.send_transfer("pistol","hands","b24")
	if not await _until(func():return state[0].self.weapon=="" and state[1].players[aid].weapon=="","Arma guardada y manos libres"):
		return
	a.send_transfer("pistol","k0","hands")
	if not await _until(func():return state[0].self.weapon=="pistol" and state[0].self.mass_g==2800 and is_equal_approx(state[0].self.stamina_max,91.6),"Sacar arma desde cinturón"):
		return
	a.send_input({"aiming":true,"fire":false,"aim_distance":2.0})
	if not await _until(func():return state[0].self.aiming and state[1].players[aid].aiming and state[1].players[aid].pitch < -.3,"Apuntado replicado a ambos clientes"):
		return
	a.send_input({"aiming":false,"fire":false})
	if not await _until(func():return not state[0].self.aiming and not state[1].players[aid].aiming,"Descanso del arma replicado a ambos clientes"):
		return
	a.send_input({"action":"crouch"})
	if not await _until(func(): return state[0].self.stance == "crouched" and state[1].players[aid].stance == "crouched", "Postura agachada replicada a ambos clientes"):
		return
	a.send_input({"action":"crouch"})
	if not await _until(func(): return state[0].self.stance == "standing" and state[1].players[aid].stance == "standing", "Postura de pie replicada a ambos clientes"):
		return
	a.send_input({"lean":-1.0})
	if not await _until(func(): return state[0].self.lean == -1.0 and state[1].players[aid].lean == -1.0, "Inclinación replicada a ambos clientes"):
		return
	a.send_input({"action":"prone"})
	if not await _until(func(): return state[0].self.stance == "prone" and state[1].players[aid].stance == "prone", "Acostado replicado a ambos clientes"):
		return
	if not await _until(func(): return server._game._players[aid].posture_timer <= 0.0, "Transición al suelo finalizada"):
		return
	a.send_input({"action":"prone"})
	if not await _until(func(): return state[0].self.stance == "standing" and state[1].players[aid].stance == "standing", "Levantarse replicado a ambos clientes"):
		return
	if not await _until(func(): return server._game._players[aid].posture_timer <= 0.0, "Transición de pie finalizada"):
		return
	var jumper: Dictionary = server._game._players[aid]
	jumper.x = 70.0
	jumper.y = 71.3
	jumper.safe_ground = Vector2(jumper.x, jumper.y)
	a.send_input({"action":"jump","dx":0.0,"dy":-1.0,"angle":-PI/2})
	if not await _until(func(): return state[0].self.traversal == "vault" and state[1].players[aid].traversal == "vault", "Salto sobre valla replicado a ambos clientes"):
		return
	if not await _until(func(): return state[0].self.traversal == "" and state[1].players[aid].traversal == "", "Aterrizaje replicado a ambos clientes"):
		return
	duplicate.join_server("127.0.0.1", "Clon", tokens[0], port)
	if not await _until(func(): return denied and server._users.size() == 2, "Rechazo de identidad duplicada"):
		return
	# Dos clientes disputan una unidad. El servidor recalcula la selección.
	var first:Dictionary=server._game._players[aid]
	var second:Dictionary=server._game._players[bid]
	var old_items=server._game._items.duplicate(true)
	second.x=first.x
	second.y=first.y
	server._game._items=[{"x":first.x+0.5,"y":first.y,"type":"water","ready":0.0}]
	if not await _until(func(): return state[0].get("loot",[]).size()==1 and state[1].get("loot",[]).size()==1,
		"Ambos clientes reciben la misma unidad cercana"):
		return
	var hint_a=Hud.new()
	var hint_b=Hud.new()
	root.add_child(hint_a)
	root.add_child(hint_b)
	hint_a.refresh(state[0].self,{"players":state[0].players.values(),"loot":state[0].loot})
	hint_b.refresh(state[1].self,{"players":state[1].players.values(),"loot":state[1].loot})
	if hint_a._pickup!="Agua" or hint_b._pickup!="Agua":
		_error("Los avisos de ambos clientes no coinciden")
		return
	var source:=Sim.Pack.ground_key(state[0].loot[0])
	a.send_transfer("water",source,"b16")
	b.send_transfer("water",source,"b16")
	if not await _until(func(): return (state[0].get("loot",[1]).is_empty() and state[1].get("loot",[1]).is_empty() and
		state[0].self.water+state[1].self.water==3 and
		state[0].players[bid].water==state[1].self.water and state[1].players[aid].water==state[0].self.water),
		"Dos clientes disputan una unidad sin duplicarla"):
		return
	a.send_input({"action":"loot"})
	b.send_input({"action":"loot"})
	await create_timer(0.18).timeout
	if first.water+second.water!=3:
		_error("E repetida duplicó el suministro")
		return
	hint_a.refresh(state[0].self,{"players":state[0].players.values(),"loot":state[0].loot})
	hint_b.refresh(state[1].self,{"players":state[1].players.values(),"loot":state[1].loot})
	if not hint_a._pickup.is_empty() or not hint_b._pickup.is_empty():
		_error("Aviso persistió tras la disputa")
		return
	hint_a.free()
	hint_b.free()
	server._game._items=old_items

	# Situar a la víctima a un metro, en algún lado libre, sin escudo.
	var shooter: Dictionary = server._game._players[aid]
	var victim: Dictionary = server._game._players[bid]
	var origin := Vector2(shooter.x, shooter.y)
	var direction := Vector2.ZERO
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		if server._game._free(origin + d) and server._game._trace(origin, d, 1.0) >= 1.0:
			direction = d
			break
	if direction == Vector2.ZERO:
		_error("No hay línea de tiro para la prueba")
		return
	victim.x = origin.x + direction.x
	victim.y = origin.y + direction.y
	victim.shield = 0.0
	# Retrasar la recepción de Ben 150 ms. Solo el servidor decide el daño.
	b.set_physics_process(false)
	a.send_input({"id": bid, "hp": 9000, "x": -9, "angle": direction.angle(), "fire": true})
	await physics_frame
	a.send_input({"angle": direction.angle(), "fire": false})
	await create_timer(0.15).timeout
	b.set_physics_process(true)
	print("Estado servidor tras disparo: HP ",victim.hp," arma ",shooter.weapon," munición ",shooter.guns.pistol.mag)
	if not await _until(func(): return state[1].self.hp == 74 and state[0].players[bid].hp == 74 and state[0].self.mag == 11, "Daño PvP y munición replicados al tirador y la víctima"):
		return
	if shooter.hp != 100 or Vector2(shooter.x, shooter.y).distance_to(origin) > 0.01:
		_error("Autoridad del servidor")
		return
	var saved_mass:int=shooter.mass_g
	var saved_cap:float=shooter.stamina_max
	server.flush()
	b.leave()
	if not await _until(func(): return server._users.size() == 1 and state[0].players.size() == 1, "Salida del segundo cliente"):
		return
	a.leave()
	if not await _until(func(): return server._users.is_empty(), "Servidor activo sin clientes"):
		return
	server.leave()
	if server.serve(port) != OK:
		_error("Reinicio del servidor")
		return
	server._game = Sim.new(0, 0)
	state = [{}, {}]
	b.join_server("127.0.0.1", "Ben", tokens[1], port)
	a.join_server("127.0.0.1", "Ana", tokens[0], port)
	if not await _until(func(): return state[0].get("self", {}).get("mag") == 11 and state[1].get("self", {}).get("hp") == 74 and state[0].self.mass_g==saved_mass and is_equal_approx(state[0].self.stamina_max,saved_cap) and state[0].self.stamina<=saved_cap+.001, "Carga, estamina, salud y munición tras reinicio y reconexión"):
		return
	if Vector2(state[1].self.x, state[1].self.y).distance_to(origin + direction) > 0.01:
		_error("Posición tras reinicio")
		return
	for i in 3:
		await create_timer(0.35).timeout
		a.send_input({"angle": direction.angle(), "fire": true})
		await physics_frame
		a.send_input({"angle": direction.angle(), "fire": false})
	if not await _until(func(): return not state[1].self.alive and state[0].self.kills == 1, "Muerte y baja PvP replicadas"):
		return
	a.leave()
	b.leave()
	server.leave()
	if server.serve(port) != OK:
		_error("Reinicio con IA")
		return
	state = [{}, {}]
	b.join_server("127.0.0.1", "Ben", tokens[1], port)
	if not await _until(func(): return state[1].get("players", {}).size() > 2 and not state[1].self.alive, "Reconexión mantiene muerte y replica IA"):
		return
	b.send_input({"action": "respawn"})
	if not await _until(func(): return state[1].self.alive and state[1].self.hp == 100, "Reaparición por orden del cliente"):
		return
