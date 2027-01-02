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
var incompatible := false
var delivered := 0

class Capture extends Net:
	var packets := []

	func rejection_test(token: String) -> bool:
		_pending[2] = Time.get_ticks_msec() + TIMEOUT_MS
		_game = Sim.new(0, 0)
		_command(2, PackedByteArray([LEGACY_LOGIN]))
		var deadline = _pending[2]
		_command(2, PackedByteArray([LEGACY_LOGIN]))
		_command(2, PackedByteArray([LOGIN]) + SESSION.to_ascii_buffer() + token.hex_decode())
		return packets.size() == 1 and _users.is_empty() and _pending.get(2) == deadline and deadline < 0
	func _send(_id: int, data: PackedByteArray, _reliable: bool) -> void:
		packets.append(data)


func _loss_test() -> void:
	var refused := Capture.new()
	if not refused.rejection_test(tokens[0]):
		_error("Reintento en el mismo canal rechazado")
	refused.free()
	var writer := Capture.new()
	var reader := Net.new()
	reader.received.connect(func(_s, _id): delivered += 1)
	var game = Sim.new()
	var owner = game.add("Test")
	var snapshot = game.snapshot()
	var shared = writer._pack(writer._public_view(snapshot))
	var personal = writer._pack(writer._personal_view(snapshot, game.snapshot().players.back()))
	writer._tick = 2
	writer._send_frame(1, owner, shared, personal)
	if writer.packets.size() < 2:
		_error("La muestra debe ocupar varios fragmentos")
	else:
		for i in writer.packets.size():
			if i != 1:
				reader._read_frame(writer.packets[i])
		if delivered != 0:
			_error("Se aceptó un cuadro incompleto")
		writer.packets.clear()
		writer._tick = 4
		writer._send_frame(1, owner, shared, personal)
		for packet in writer.packets:
			reader._read_frame(packet)
		if delivered != 1 or reader._last_frame != 4:
			_error("No se recuperó el cuadro completo")
		else:
			print("PASS Descarte y recuperación de fragmentos")
	writer.free()
	reader.free()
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
	duplicate.failed.connect(func(reason):
		denied = reason.contains("conectado")
		incompatible = reason.contains("incompatible"))
	_loss_test()
	await _exercise()
	for node in [a, b, duplicate, server]:
		node.leave()
	for name in DirAccess.get_files_at(server.save_dir):
		DirAccess.remove_absolute(server.save_dir.path_join(name))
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
		if p.id != id:
			for key in p:
				if key not in Net.VISIBLE and key != "armor":
					_error("Dato ajeno " + key)
	for row in snapshot.roster:
		if row.size() != 4 or not row.has_all(["id","name","alive","kills"]):
			_error("Marcador incorrecto")
	for event in snapshot.events:
		if event.type == "shot" and event.id != id and event.hit != null and event.hit is not bool:
			_error("Identificador de blanco ajeno")
		if event.type == "message" and event.id != id:
			_error("Mensaje ajeno")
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


func _without_bots() -> void:
	# Conservar el mapa y la generación recuperada por serve().
	for actor in server._game._players.values():
		if actor.bot:
			server._game.remove(actor.id)


func _matching(frame: Dictionary, ids: Array) -> Array:
	return frame.get("loot",[]).filter(func(it):return it.item_id in ids)


func _exercise() -> void:
	var port := randi_range(34000, 47000)
	if server.serve(port) != OK:
		_error("No se pudo abrir el puerto de prueba")
		return
	# Prueba controlada sin IA, mismo mapa y físicas.
	_without_bots()
	for offset in [0, 1, 3, 5, 14]:
		incompatible = false
		duplicate.join_server("127.0.0.1", "Viejo", tokens[0], port)
		if offset == 0:
			duplicate._login = PackedByteArray([Net.LEGACY_LOGIN]) + tokens[0].hex_decode()
		else:
			duplicate._login[offset] ^= 1
		if not await _until(func(): return incompatible and server._users.is_empty() and server._game._players.is_empty() and DirAccess.get_files_at(server.save_dir).is_empty(), "Rechazo sin escritura " + str(offset)):
			return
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
	a.send_input({"action":"crouch"})
	if not await _until(func(): return state[0].self.stance == "crouched" and state[1].players[aid].stance == "crouched", "Postura agachada replicada a ambos clientes"):
		return
	a.send_input({"action":"crouch"})
	if not await _until(func(): return state[0].self.stance == "standing" and state[1].players[aid].stance == "standing", "Postura de pie replicada a ambos clientes"):
		return
	incompatible = false
	var last_tick = b._last_frame
	duplicate.join_server("127.0.0.1", "Antiguo", tokens[1], port)
	duplicate._login[1] ^= 1
	if not await _until(func(): return incompatible and server._users.size() == 2 and b._last_frame > last_tick, "Validación antes de identidad y continuidad"):
		return
	duplicate.join_server("127.0.0.1", "Clon", tokens[0], port)
	if not await _until(func(): return denied and server._users.size() == 2, "Rechazo de identidad duplicada"):
		return
	# Dos clientes disputan una unidad. El servidor recalcula la selección.
	var first:Dictionary=server._game._players[aid]
	var second:Dictionary=server._game._players[bid]
	# Zona sin puntos estáticos al alcance, para probar desaparición del aviso.
	first.x=64.0
	first.y=71.0
	second.x=first.x
	second.y=first.y
	var water={"x":first.x+0.5,"y":first.y,"type":"water","ready":server._game._clock,
		"expires":server._game._clock + 20.0}
	server._game._identify(water)
	server._game._items.append(water)
	if not await _until(func(): return state.all(func(s):return _matching(s,[water.item_id]).size()==1),
		"Ambos clientes reciben la misma unidad cercana"):
		return
	var hint_a=Hud.new()
	var hint_b=Hud.new()
	root.add_child(hint_a)
	root.add_child(hint_b)
	hint_a.refresh(state[0].self,{"players":state[0].players.values(),"loot":state[0].loot})
	hint_b.refresh(state[1].self,{"players":state[1].players.values(),"loot":state[1].loot})
	if hint_a._pickup!="Agua" or hint_b._pickup!="Agua" or hint_a.pickup_target.item_id!=water.item_id or hint_b.pickup_target.item_id!=water.item_id:
		_error("Los avisos de ambos clientes no coinciden")
		return
	a.request_action("loot",hint_a.pickup_target)
	b.request_action("loot",hint_b.pickup_target)
	if not await _until(func(): return (state.all(func(s):return _matching(s,[water.item_id]).is_empty()) and
		state[0].self.water+state[1].self.water==3 and
		second.water==state[1].self.water and first.water==state[0].self.water),
		"Dos clientes disputan una unidad sin duplicarla"):
		return
	a.request_action("loot",hint_a.pickup_target)
	b.request_action("loot",hint_b.pickup_target)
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
	var ids := []
	for rounds in [4,0]:
		var gun = {"x":first.x,"y":first.y,"type":"rifle","gun":{"mag":rounds,"reserve":0},
			"ready":0.0,"expires":server._game._clock + 20.0}
		server._game._identify(gun)
		server._game._items.append(gun)
		ids.append(gun.item_id)
	if not await _until(func(): return state.all(func(s): return _matching(s,ids).size() == 2), "Dos fusiles superpuestos en ambos clientes"):
		return
	ids.sort()
	if ids[0] == ids[1] or state.any(func(s):return _matching(s,[ids[0]]).size()!=1 or _matching(s,[ids[1]]).size()!=1 or s.loot.any(func(it):return it.has("gun"))):
		_error("Identificadores o privacidad de fusiles")
		return
	a.request_action("loot",_matching(state[0],[ids[0]])[0])
	if not await _until(func(): return state.all(func(s): return _matching(s,ids).size()==1 and _matching(s,ids)[0].item_id==ids[1]), "Solo queda el segundo ID en ambos clientes"):
		return
	print("RED ",ids," -> ",_matching(state[1],ids)[0].item_id)
	a.send_input({"action":"1"})
	if not await _until(func(): return state[0].self.weapon == "pistol", "Volver al arma inicial"):
		return
	first.hp = 95.0
	a.send_input({"action":"med"})
	if not await _until(func(): return first.hp == 100 and state[0].self.hp == 100 and state[0].self.med == 0 and state[0].events.any(func(e): return e.type == "message" and e.text.contains("+5")) and state[1].events.any(func(e): return e.type == "use" and e.id == aid and e.action == "med"), "Cura visible, mensaje y cantidades privados"):
		return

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
	if not await _until(func(): return state[1].self.hp == 74 and victim.hp == 74 and state[0].events.any(func(e): return e.type == "shot" and e.hit == bid) and state[0].self.mag == 11, "Daño exacto en servidor y víctima, impacto y cargador en tirador"):
		return
	if shooter.hp != 100 or Vector2(shooter.x, shooter.y).distance_to(origin) > 0.01:
		_error("Autoridad del servidor")
		return
	server._schedule_save()
	server._finish_save()
	var saved = server.storage.read_latest()
	if saved.get("characters",{}).get(tokens[1].sha256_text(),{}).get("hp") != 74:
		_error("Guardado automático de víctima")
		return
	# La salida debe prevalecer sobre una instantánea anterior aún en escritura.
	victim.hp = 73.0
	server._schedule_save()
	victim.hp = 74.0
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
	_without_bots()
	state = [{}, {}]
	b.join_server("127.0.0.1", "Ben", tokens[1], port)
	a.join_server("127.0.0.1", "Ana", tokens[0], port)
	if not await _until(func(): return state[0].get("self", {}).get("mag") == 11 and state[0].self.med == 0 and state[0].self.water == first.water and state[1].get("self", {}).get("water") == second.water and state[1].get("self", {}).get("hp") == 74, "Identidad, salud y munición tras reinicio y reconexión"):
		return
	for frame in state:
		var remaining = _matching(frame, ids)
		if remaining.size()!=1 or remaining[0].item_id!=ids[1] or not _matching(frame,[water.item_id]).is_empty():
			_error("El mapa recuperado duplicó o perdió un objeto")
			return
	if server._game._players[state[0].self.id].carried.get("rifle",[{}])[0].get("item_id") != ids[0]:
		_error("Fusil equipado perdido al reiniciar")
		return
	print("PASS Reinicio conserva fusiles de suelo y equipado por ID")
	if Vector2(state[1].self.x, state[1].self.y).distance_to(origin + direction) > 0.01:
		_error("Posición tras reinicio")
		return
	var again = server._game._players[state[0].self.id]
	again.use_delay = 0.0
	again.hp = 95.0
	again.med = 1
	Sim.Inventory.migrate(again)
	a.send_input({"action":"med"})
	if not await _until(func(): return again.med == 0 and state[0].self.hp == 100 and state[1].events.any(func(e): return e.type == "use" and e.action == "med" and e.id == again.id), "Cura privada tras reinicio"):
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
