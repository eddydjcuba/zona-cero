extends Node
## ENet para red local de confianza. Un solo servidor decide el mundo, el inventario
## y el daño. El cliente solo transmite sus controles, nunca la posición ni el blanco.
signal received(snapshot: Dictionary, player_id: int)
signal failed(reason: String)

const Sim = preload("res://sim.gd")
const STEP := 1.0 / 30.0
const TIMEOUT_MS := 8500
const ACTIONS := ["", "loot", "reload", "med", "food", "water", "1", "2", "respawn", "crouch"]
enum { LEGACY_LOGIN = 1, CONTROL, FRAME, REJECT, LOGIN }
# El tipo nuevo evita que un host antiguo trate la cabecera como identidad.
const SESSION := "2|1|survival|arena|" # protocolo, catálogo, modo, mundo
const VISIBLE := ["id","name","bot","infected","x","y","angle","alive","weapon","reload","stance"]
var save_dir := "user://jugadores"
var _peer: ENetMultiplayerPeer
var _game
var _users := {}
var _pending := {}
var _time := 0.0
var _tick := 0
var _login := PackedByteArray()
var _deadline := 0
var _last_frame := -1
const CHUNK := 1120
var _partial_tick := -1
var _parts := PackedByteArray()
var _next_part := 0


func serve(port: int = 27740) -> Error:
	leave()
	var err := DirAccess.make_dir_recursive_absolute(save_dir)
	if err != OK:
		return err
	var host := ENetMultiplayerPeer.new()
	err = host.create_server(port, 16)
	if err != OK:
		return err
	_peer = host
	_peer.peer_connected.connect(_connected)
	_peer.peer_disconnected.connect(_departed)
	_game = Sim.new()
	var world_path = save_dir.path_join("mapa.dat")
	if FileAccess.file_exists(world_path):
		var file = FileAccess.open(world_path,FileAccess.READ)
		if file:
			var data = file.get_var(false)
			if data is Dictionary: _game.load_world(data)
	_time = 0.0
	_tick = 0
	return OK


func join_server(address: String, nickname: String, token: String, port: int = 27740) -> Error:
	leave()
	if address.strip_edges().is_empty() or token.length() != 64 or not token.is_valid_hex_number():
		return ERR_INVALID_PARAMETER
	var client := ENetMultiplayerPeer.new()
	var err := client.create_client(address.strip_edges(), port)
	if err != OK:
		return err
	_peer = client
	_last_frame = -1
	_partial_tick = -1
	_parts.clear()
	_login = PackedByteArray([LOGIN])
	_login.append_array(SESSION.to_ascii_buffer())
	_login.append_array(token.hex_decode())
	_login.append_array(nickname.left(18).to_utf8_buffer())
	_deadline = Time.get_ticks_msec() + TIMEOUT_MS
	return OK


func _connected(peer_id: int) -> void:
	_pending[peer_id] = Time.get_ticks_msec() + TIMEOUT_MS


func _departed(peer_id: int) -> void:
	_pending.erase(peer_id)
	if _users.has(peer_id):
		var user: Dictionary = _users[peer_id]
		_save(user)
		_store(save_dir.path_join("mapa.dat"), _game.save_world())
		_game.remove(user.id)
		_users.erase(peer_id)


func flush() -> void:
	if _game:
		_store(save_dir.path_join("mapa.dat"), _game.save_world())
		for user in _users.values():
			_save(user)


func leave() -> void:
	if not _peer:
		return
	flush()
	_peer.close()
	_peer = null
	_users.clear()
	_pending.clear()
	_game = null
	_login.clear()


func _exit_tree() -> void:
	leave()


func _error(reason: String) -> void:
	leave()
	failed.emit(reason)


func _physics_process(delta: float) -> void:
	if not _peer:
		return
	_peer.poll()
	if _game:
		for id in _pending.keys():
			if Time.get_ticks_msec() > absi(_pending[id]):
				_peer.disconnect_peer(id, true)
				_pending.erase(id)
	else:
		var status := _peer.get_connection_status()
		if status == MultiplayerPeer.CONNECTION_DISCONNECTED or Time.get_ticks_msec() > _deadline:
			_error("Sin conexión. Comprueba que el servidor está activo y revisa la IP.")
			return
		if status == MultiplayerPeer.CONNECTION_CONNECTED and not _login.is_empty():
			_send(1, _login, true)
			_login.clear()
	while _peer and _peer.get_available_packet_count() > 0:
		var sender := _peer.get_packet_peer()
		var data := _peer.get_packet()
		if data.is_empty():
			continue
		if _game:
			_command(sender, data)
		elif sender == 1:
			_read_frame(data)
	if _game:
		_time += delta
		while _time >= STEP:
			_time -= STEP
			_advance()


func _send(id: int, data: PackedByteArray, reliable: bool) -> void:
	_peer.set_target_peer(id)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	_peer.put_packet(data)


func send_input(data: Dictionary) -> void:
	if not _peer or _game or _last_frame < 0 or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	var action := maxi(ACTIONS.find(data.get("action", "")), 0)
	var packet := PackedByteArray([CONTROL, action, int(data.get("fire", false)), int(data.get("sprint", false))])
	packet.resize(16)
	packet.encode_float(4, data.get("dx", 0.0))
	packet.encode_float(8, data.get("dy", 0.0))
	packet.encode_float(12, data.get("angle", 0.0))
	_send(1, packet, action != 0)


func _command(sender: int, packet: PackedByteArray) -> void:
	if packet[0] in [LOGIN, LEGACY_LOGIN] and _pending.get(sender, 0) > 0:
		var header := SESSION.to_ascii_buffer()
		if packet[0] != LOGIN or packet.size() < 33 + header.size() or packet.size() > 105 + header.size() or packet.slice(1, 1 + header.size()) != header:
			_send(sender, PackedByteArray([REJECT, 1]), true)
			# Plazo negativo fijo hasta desconectar. Solo se admite otra conexión.
			_pending[sender] = -(Time.get_ticks_msec() + 2000)
			return
		_register(sender, packet)
		return
	if not _users.has(sender) or packet[0] != CONTROL or packet.size() != 16 or packet[1] >= ACTIONS.size():
		return
	var direction := Vector2(packet.decode_float(4), packet.decode_float(8))
	var angle := packet.decode_float(12)
	if not direction.is_finite() or not is_finite(angle):
		return
	direction = direction.limit_length()
	var user: Dictionary = _users[sender]
	# Dos paquetes en el mismo paso no deben perder un clic breve ni duplicar disparos.
	var previous: Dictionary = user.input
	user.input = {
		"dx": direction.x, "dy": direction.y, "angle": wrapf(angle, -PI, PI),
		"fire": packet[2] != 0 or previous.get("fire", false), "sprint": packet[3] != 0,
		"action": ACTIONS[packet[1]] if packet[1] else previous.get("action", "")
	}


func _register(sender: int, packet: PackedByteArray) -> void:
	var start := 1 + SESSION.length()
	var key := packet.slice(start, start + 32).hex_encode().sha256_text()
	for user in _users.values():
		if user.key == key:
			_send(sender, PackedByteArray([REJECT]), true)
			_pending[sender] = -(Time.get_ticks_msec() + 2000)
			return
	var nickname := packet.slice(start + 32).get_string_from_utf8().strip_escapes().strip_edges().left(18)
	var id: int = _game.add("Superviviente" if nickname.is_empty() else nickname)
	var path := save_dir.path_join(key + ".dat")
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file:
			var saved: Variant = file.get_var(false)
			if saved is Dictionary and saved.get("v") == 1 and saved.get("character") is Dictionary:
				_game.load_character(id, saved.character)
	_pending.erase(sender)
	_users[sender] = {"id": id, "key": key, "input": {}}


func _save(user: Dictionary) -> void:
	var path := save_dir.path_join(user.key + ".dat")
	_store(path, {"v": 1, "character": _game.save_character(user.id)})


func _store(path: String, data: Dictionary) -> void:
	# Publicar solo la versión completa en disco si se interrumpe una escritura.
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		push_error("No se puede guardar el personaje.")
		return
	file.store_var(data, false)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(temp, path) != OK:
		push_error("No se pudo actualizar el personaje.")


func _advance() -> void:
	_tick += 1
	for user in _users.values():
		if not user.input.is_empty():
			_game.input(user.id, user.input)
			user.input = {}
	_game.step(STEP)
	if _tick % 240 == 0:
		flush()
	if _tick % 2 or _users.is_empty():
		return
	var state: Dictionary = _game.snapshot()
	var common := _public_view(state)
	for peer in _users:
		var owner: int = _users[peer].id
		_send_frame(peer, owner, _personal_view(state, common, owner))


func _public_view(state: Dictionary) -> Dictionary:
	var common := {"players":[], "roster":[], "loot":state.loot}
	for p in state.players:
		var row := {"armor":int(p.armor > 0)}
		for field in VISIBLE:
			row[field] = p[field]
		common.players.append(row)
		if not p.bot:
			common.roster.append({"id":p.id, "name":p.name, "alive":p.alive, "kills":p.kills})
	return common


func _personal_view(state: Dictionary, common: Dictionary, owner: int) -> Dictionary:
	var view := common.duplicate()
	view.players = common.players.duplicate()
	for i in state.players.size():
		if state.players[i].id == owner:
			view.players[i] = state.players[i]
			break
	view.events = []
	for event in state.events:
		match event.type:
			"message":
				if event.id == owner:
					view.events.append(event)
			"shot":
				var shot: Dictionary = event.duplicate()
				if shot.id != owner:
					shot.hit = true if event.hit != null else null
				view.events.append(shot)
			"use", "kill":
				view.events.append(event)
	return view


func _send_frame(peer: int, owner: int, view: Dictionary) -> void:
	var raw := var_to_bytes(view)
	var compressed = raw.compress(FileAccess.COMPRESSION_ZSTD)
	var total = ceili(float(compressed.size()) / CHUNK)
	for part in total:
		var packet := PackedByteArray([FRAME])
		packet.resize(15)
		packet.encode_u32(1, _tick)
		packet.encode_u32(5, raw.size())
		packet[13] = part
		packet[14] = total
		packet.append_array(compressed.slice(part*CHUNK,(part+1)*CHUNK))
		packet.encode_u32(9, owner)
		_send(peer, packet, false)


func _read_frame(data: PackedByteArray) -> void:
	if data[0] == REJECT:
		_error("Sesión incompatible. Revisa versión, catálogo, modo y mundo." if data.size() > 1 else "Este personaje ya está conectado al servidor.")
		return
	if data[0] != FRAME or data.size() <= 15 or data.size()>CHUNK+15:
		return
	var tick := data.decode_u32(1)
	var size := data.decode_u32(5)
	if tick <= _last_frame or size < 1 or size > 1048576:
		return
	# El canal no fiable ordenado descarta los fragmentos tardíos.
	# Si falta uno, se espera el siguiente estado completo.
	if tick != _partial_tick:
		_partial_tick=tick
		_next_part=0
		_parts.clear()
	if data[13] != _next_part or data[13] >= data[14]:
		return
	_parts.append_array(data.slice(15))
	_next_part+=1
	if _next_part < data[14]:return
	var raw := _parts.decompress(size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != size:
		return
	var state: Variant = bytes_to_var(raw)
	if state is Dictionary and state.get("players") is Array and state.get("loot") is Array and state.get("events") is Array:
		_last_frame = tick
		_deadline = Time.get_ticks_msec() + TIMEOUT_MS
		received.emit(state, data.decode_u32(9))
