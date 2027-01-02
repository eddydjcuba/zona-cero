extends RefCounted

# Only the host advances the match. Human input contains intentions, never state.
const World = preload("res://world.gd")
const Loot = preload("res://loot_selector.gd")
const Inventory = preload("res://inventory.gd")
const Catalog = preload("res://item_catalog.gd")
const ItemText = preload("res://item_text_es.gd")
const reach = Loot.REACH
const RADIUS = 0.35
const REFILL_SECONDS = 45.0
const DROP_SECONDS = 40.0
const RESERVE_LIMIT = 9999
const OP_HISTORY := 32
const DISCRETE := ["loot","reload","med","food","water","1","2","respawn","crouch","unload"]
const weapons = Catalog.WEAPONS
const LABELS = ItemText.NAMES
const CONSUMABLES = Catalog.CONSUMABLES
const NAMES = ["Cuervo", "Lince", "Níquel", "Ceniza", "Hiena", "Bruma", "Lobo", "Víbora", "Eco", "Topo"]
var world = World.new()
var _players = {}
var _items = []
var _events = []
var _clock = 0.0
var _uid = 0
var _seq = 0
var _walls: Array[Rect2] = []
var _loot_walls:Array[AABB] = []
var _nearby = {}
const CELL = 6.0
const EMPTY = []
var _bounds: Rect2
var _nav = AStarGrid2D.new()
var _rng = RandomNumberGenerator.new()


func _init(bot_count: int = 10, infected_count: int = 12):
	_bounds = Rect2(0, 0, world.size, world.size).grow(-RADIUS)
	_nav.region = Rect2i(0, 0, world.size, world.size)
	_nav.offset = Vector2(0.5, 0.5)
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.update()
	for b in world.obstacles:
		var size = Vector2(b.w, b.h)
		var rect = Rect2(_pos(b) - size * 0.5, size)
		_walls.append(rect)
		_loot_walls.append(AABB(Vector3(rect.position.x,rect.position.y,-0.5),Vector3(rect.size.x,rect.size.y,1)))
		var expanded = rect.grow(RADIUS)
		for x in range(floori(expanded.position.x / CELL), floori(expanded.end.x / CELL) + 1):
			for y in range(floori(expanded.position.y / CELL), floori(expanded.end.y / CELL) + 1):
				var key = Vector2i(x,y)
				if not _nearby.has(key):
					_nearby[key] = []
				_nearby[key].append(expanded)
		for x in range(maxi(0, floori(expanded.position.x)), mini(world.size, ceili(expanded.end.x))):
			for y in range(maxi(0, floori(expanded.position.y)), mini(world.size, ceili(expanded.end.y))):
				if expanded.has_point(Vector2(x + 0.5, y + 0.5)):
					_nav.set_point_solid(Vector2i(x,y))
	for it in world.loot:
		_items.append(_slot(it, 0, 0.0))
	for i in bot_count:
		_add(NAMES[i % NAMES.size()], true, false)
	for i in infected_count:
		_add("Infectado", true, true)


func add(player_name: String) -> int:
	var nick = player_name.strip_edges().left(16).replace("\n"," ").replace("\r"," ").replace("\t"," ")
	return _add(nick if not nick.is_empty() else "Nómada", false, false)


func _add(nick: String, bot: bool, infected: bool) -> int:
	_uid += 1
	var p = {"id":_uid, "name":nick, "bot":bot, "infected":infected}
	_spawn(p, not bot)
	_players[p.id] = p
	return p.id


func remove(id):
	_players.erase(id)


func _emit(kind: String, data: Dictionary):
	_seq += 1
	data.seq = _seq
	data.type = kind
	_events.append(data)
	if _events.size() > 20:
		_events.pop_front()


func _message(p, text):
	if not p.bot:
		_emit("message", {"id":p.id, "text":text})


func _pos(item) -> Vector2:
	return Vector2(item.x, item.y)


func _random_pos() -> Vector2:
	return Vector2(_rng.randf_range(1, world.size - 1), _rng.randf_range(1, world.size - 1))


func _free(point: Vector2) -> bool:
	if not _bounds.has_point(point):
		return false
	for box in _nearby.get(Vector2i(point / CELL), EMPTY):
		if box.has_point(point):
			return false
	return true


# Parametric line clipping. Return the distance to the closest obstacle along a ray.
func _trace(origin: Vector2, direction: Vector2, limit: float) -> float:
	var ix = 1.0 / (direction.x if direction.x != 0 else 0.00000001)
	var iy = 1.0 / (direction.y if direction.y != 0 else 0.00000001)
	for box in _walls:
		var x1 = (box.position.x - origin.x) * ix
		var x2 = (box.end.x - origin.x) * ix
		var near = maxf(0, minf(x1, x2))
		if near >= limit or maxf(x1, x2) < 0:
			continue
		var y1 = (box.position.y - origin.y) * iy
		var y2 = (box.end.y - origin.y) * iy
		near = maxf(near, minf(y1, y2))
		if near < limit and near <= minf(maxf(x1, x2), maxf(y1, y2)):
			limit = near
	return limit


func _visible(p, q) -> bool:
	return _trace(_pos(p), _pos(q) - _pos(p), 1) == 1


func _spawn(p, first: bool):
	var point = Vector2.ZERO
	var best = -1.0
	var choices = world.spawns.size() if first else 0
	for i in range(choices + 80):
		var candidate = _pos(world.spawns[i]) if i < choices else _random_pos()
		if not _free(candidate):
			continue
		var score = float(world.size * 2)
		for q in _players.values():
			if q.alive and q.id != p.id:
				score = minf(score, candidate.distance_to(_pos(q)))
		if p.bot:
			for start in world.spawns.slice(0, 2):
				score = minf(score, candidate.distance_to(_pos(start)) * 0.5)
		if score > best:
			best = score
			point = candidate
		if best >= (4 if first else 9):
			break
	p.merge({
		"x":point.x, "y":point.y, "angle":0.0, "alive":true, "kills":0, "time":0.0,
		"hp":60.0 if p.infected else 100.0, "armor":0, "stamina":100.0, "hunger":100.0, "thirst":100.0,
		"food":1, "water":1, "med":1, "shield":0.0 if p.bot else 4.0,
		"weapon":"pistol", "primary":null, "guns":{"pistol":{"mag":12, "reserve":36}},
		"reload":0.0, "cooldown":0.0, "use_delay":0.0, "exhausted":false,
		"stance":"standing",
		"life_id":Crypto.new().generate_random_bytes(16).hex_encode() if not p.bot else "",
		"last_op":0, "operations":{},
		"carried":{}, "intent":{}, "action":"", "tap":false, "target":0, "goal":point, "rethink":0.0,
		"route":PackedVector2Array(), "next_shot":0.0, "alert":0.0, "patrol":0.0
	}, true)
	if p.bot and not p.infected and _rng.randf() < 0.5:
		_equip(p, "rifle" if _rng.randf() < 0.5 else "shotgun")
	Inventory.migrate(p)


func _number(value) -> float:
	if (value is float or value is int) and is_finite(value):
		return value
	return 0.0


func input(id, data: Dictionary):
	var p = _players.get(id)
	if not p or p.bot:
		return
	var action = data.get("action")
	if not p.alive:
		if action is String and action == "respawn":
			_spawn(p, false)
		return
	var fire = is_same(data.get("fire"), true)
	p.intent = {
		"dx":clampf(_number(data.get("dx")), -1, 1), "dy":clampf(_number(data.get("dy")), -1, 1),
		"angle":fmod(_number(data.get("angle", p.intent.get("angle", p.angle))), TAU),
		"sprint":is_same(data.get("sprint"), true), "fire":fire, "expires":_clock + 0.6
	}
	# A quick press and release between two ticks still fires once.
	if fire:
		p.tap = true
	if action is String and not action.is_empty() and action.length() <= 8:
		p.action = action


func _valid_request(request: Dictionary) -> bool:
	if request.size() != 5 or not request.get("life_id") is String or request.life_id.length() != 32:
		return false
	if not request.get("op_id") is int or request.op_id <= 0 or request.op_id >= 9223372036854775807:
		return false
	if not request.get("action") is String or request.action not in DISCRETE:
		return false
	if not request.get("item_id") is String or not request.get("rev") is int:
		return false
	if request.action == "loot":
		return not request.item_id.is_empty() and request.item_id.length() <= 96 and request.rev > 0
	return request.item_id.is_empty() and request.rev == 0


# El servidor entrega intenciones fiables en orden y decide el actor por conexión.
# La marca last_op sobrevive al descarte de entradas y a una reconexión normal.
func operation(id: int, request: Dictionary) -> Dictionary:
	var result := {"life_id":"", "op_id":0, "ok":false, "text":"Solicitud inválida"}
	var p = _players.get(id)
	if not p or p.bot:
		return result
	if request.get("life_id") is String and request.life_id.length() == 32:
		result.life_id = request.life_id
	if request.get("op_id") is int:
		result.op_id = request.op_id
	if not _valid_request(request):
		return result
	if request.life_id != p.life_id:
		result.text = "Vida anterior"
		return result
	var op: int = request.op_id
	if p.operations.has(op):
		var entry: Dictionary = p.operations[op]
		if entry.request == request:
			return entry.result.duplicate()
		result.text = "Operación reutilizada con otros datos"
		return result
	if op <= p.last_op:
		result.text = "Operación antigua. Actualiza el estado"
		return result

	var error := ""
	result.text = ""
	if request.action == "respawn":
		if not p.alive:
			_spawn(p, false)
			result.ok = true
			return result # La vida nueva comienza sin reclamos pendientes.
		error = "Sigues con vida"
	elif not p.alive:
		error = "Has muerto"
	elif request.action == "loot":
		error = _requested_loot(p, request, result)
	else:
		error = _apply_action(p, request.action)
	if not error.is_empty():
		result.text = error
	result.ok = error.is_empty()
	p.last_op = op
	p.operations[op] = {"request":request.duplicate(), "result":result.duplicate()}
	if p.operations.size() > OP_HISTORY:
		p.operations.erase(p.operations.keys().front())
	return result


func _requested_loot(p, request: Dictionary, result: Dictionary) -> String:
	for it in _items:
		if it.get("item_id") != request.item_id:
			continue
		if it.ready > _clock or it.get("expires", INF) <= _clock:
			break
		if it.get("rev",1) != request.rev:
			return "El objeto cambió. Actualiza el estado"
		# Aplicar la misma regla de distancia y obstáculos a ese único ejemplar.
		if Loot.choose(_pos(p),[it],_clock,_loot_walls).is_empty():
			return "Objeto fuera de alcance o bloqueado"
		var reason := _collect(p,it)
		if reason.is_empty():
			result.text = "+ " + LABELS[it.type]
			_message(p,result.text)
		return reason
	return "Ya se lo llevaron"


func _equip(p, kind):
	p.primary = kind
	p.weapon = kind
	var mag = weapons[kind].capacity
	p.guns[kind] = {"mag":mag, "reserve":mag * 2}
	p.reload = 0.0


func _slot(point: Dictionary, generation: int, ready: float) -> Dictionary:
	var row := point.duplicate()
	row.generation = generation
	row.rev = 1
	row.ready = ready
	row.item_id = "%s:%d" % [point.spawn_id, generation]
	return row


func _identify(it: Dictionary) -> void:
	if not it.has("rev"):
		it.rev = 1
	if not it.has("item_id"):
		it.item_id = "extra-" + Crypto.new().generate_random_bytes(16).hex_encode()
		it.spawn_id = ""
		it.def_id = it.type


func _remember(p, it):
	_identify(it)
	if it.type in ["armor", "rifle", "shotgun"] or not p.carried.has(it.type):
		p.carried[it.type] = []
	p.carried[it.type].append({"item_id":it.item_id,"spawn_id":it.spawn_id,"def_id":it.type,"rev":it.rev})


func _take_origin(p, kind):
	var stack = p.carried.get(kind, [])
	if stack.is_empty():
		return {}
	var origin = stack.pop_back()
	if stack.is_empty():
		p.carried.erase(kind)
	return origin


func _drop(p, kind: String, offset: Vector2):
	var point = _pos(p) + offset
	if not _free(point):
		point = _pos(p)
	var it = {"x":point.x, "y":point.y, "type":kind, "ready":_clock, "expires":_clock + DROP_SECONDS}
	if kind == "armor":
		it.armor = p.armor
	elif kind in ["rifle","shotgun"]:
		it.gun = p.guns[kind].duplicate()
	var origin = _take_origin(p,kind)
	if not origin.is_empty():
		origin.erase("slot")
		it.merge(origin)
		it.rev = origin.get("rev",1) + 1
	_identify(it)
	_items.append(it)


func _loot(p):
	var chosen=Loot.choose(_pos(p),_items,_clock,_loot_walls)
	if chosen.is_empty():
		_message(p, "Sin suministros al alcance")
		return
	var reason := _collect(p,chosen)
	_message(p,reason if not reason.is_empty() else "+ " + LABELS[chosen.type])


# Una negativa no consume el punto ni produce un aviso positivo.
func _collect(p, chosen: Dictionary) -> String:
	var kind = chosen.type
	var denied := Inventory.pickup_reason(Inventory.view(p),chosen)
	if not denied.is_empty():
		return denied
	match kind:
		"ammo":
			if p.guns.values().all(func(gun): return gun.reserve >= RESERVE_LIMIT):
				return "Sin munición aprovechable"
			for w in p.guns:
				p.guns[w].reserve = mini(RESERVE_LIMIT,p.guns[w].reserve + weapons[w].capacity * 2)
		"armor":
			if p.armor >= chosen.get("armor",100):
				return "Tu chaleco está en igual o mejor estado"
			if p.armor>0:
				_drop(p,"armor",Vector2.ZERO)
			p.armor = chosen.get("armor",100)
			_remember(p, chosen)
		"rifle", "shotgun":
			if p.primary == kind:
				# A duplicate dropped weapon only contributes its remaining rounds.
				var extra = chosen.gun.mag + chosen.gun.reserve if chosen.has("gun") else weapons[kind].capacity * 2
				if extra == 0 or p.guns[kind].reserve >= RESERVE_LIMIT:
					return "Sin munición aprovechable"
				p.guns[kind].reserve = mini(RESERVE_LIMIT, p.guns[kind].reserve + extra)
			else:
				if p.primary:
					_drop(p, p.primary, Vector2(-0.7,0))
					p.guns.erase(p.primary)
				_equip(p, kind)
				_remember(p, chosen)
				if chosen.has("gun"):
					p.guns[kind] = chosen.gun.duplicate()
		_:
			_identify(chosen)
			var reason := Inventory.add(p,chosen)
			if not reason.is_empty():
				return reason
	if kind not in CONSUMABLES:
		p.bag_rev+=1
	if chosen.has("expires"):
		_items.erase(chosen)
	else:
		chosen.ready = _clock + REFILL_SECONDS
		if chosen.has("generation"):
			chosen.generation += 1
			chosen.item_id = "%s:%d" % [chosen.spawn_id, chosen.generation]
		else:
			chosen.erase("item_id")
	return ""


func _reload(p):
	var gun = p.guns[p.weapon]
	var w = weapons[p.weapon]
	if gun.reserve > 0 and gun.mag < w.capacity and p.reload <= 0:
		p.reload = w.reload


func _perform(p, action):
	if action == "loot":
		_loot(p)
		return
	var reason := _apply_action(p,action)
	if not reason.is_empty() and action != "reload":
		_message(p,reason)


func _apply_action(p, action) -> String:
	match action:
		"unload":
			if not Inventory.view(p).overloaded:
				return "No hay excedente"
			for kind in ["water","med","food"]:
				if p[kind]>0:
					_drop(p,kind,Vector2.ZERO)
					Inventory.recount(p)
					p.bag_rev+=1
					_message(p,"Has dejado " + LABELS[kind].to_lower())
					return ""
			return "No hay consumibles que soltar"
		"crouch":
			p.stance = "standing" if p.stance == "crouched" else "crouched"
		"reload":
			if p.reload > 0:
				return "Ya estás recargando"
			_reload(p)
			if p.reload <= 0:
				return "No se puede recargar"
		"1", "2":
			var next = "pistol" if action == "1" else p.primary
			if not next:
				return "Busca un arma principal"
			elif next != p.weapon:
				p.reload = 0.0
				p.weapon = next
				p.bag_rev+=1
		"water", "med", "food":
			if p.use_delay > 0:
				return "Espera antes de usar otro objeto"
			var stat = CONSUMABLES[action][0]
			if p[action] <= 0:
				return "Sin existencias"
			elif p[stat] >= 100:
				return "No lo necesitas"
			else:
				var amount = minf(CONSUMABLES[action][1], 100 - p[stat])
				p[stat] += amount
				_take_origin(p,action)
				Inventory.recount(p)
				p.bag_rev+=1
				p.use_delay = 1.5
				_emit("use", {"id":p.id, "action":action})
				_message(p, LABELS[action] + " +" + str(roundi(amount)))
	return ""


func _die(p, killer = null):
	if not p.alive:
		return
	p.alive = false
	p.hp = 0.0
	p.reload = 0.0
	p.shield = 0.0
	p.return_at = _clock + (23 if p.infected else 10)
	if killer:
		killer.kills += 1
	var cause = "Deshidratación" if p.thirst <= 0 else "Hambre"
	_emit("kill", {"killer":killer.name if killer else cause, "killerId":killer.id if killer else null,
		"victim":p.name, "victimId":p.id})
	if p.infected:
		return
	if p.primary:
		_drop(p, p.primary, Vector2(-0.55,0))
		p.guns.erase(p.primary)
		p.weapon = "pistol"
		p.primary = null
	if p.armor > 0:
		_drop(p, "armor", Vector2(0.55,0))
		p.armor = 0
	# At most two single-use items survive death. The pistol is never duplicated.
	var count = 0
	for kind in ["med","water","food"]:
		if p[kind] > 0 and count < 2:
			_drop(p, kind, Vector2(0,0.63 if count else -0.63))
			count += 1
		p[kind] = 0
	p.carried.clear()
	p.bag_rev+=1


func _damage(victim, attacker, power: int):
	var blocked = mini(victim.armor, floori(power * 0.55))
	victim.armor -= blocked
	if blocked>0:
		victim.bag_rev+=1
	if victim.armor == 0:
		victim.carried.erase("armor")
	victim.hp -= power - blocked
	if victim.hp <= 0:
		_die(victim, attacker)


func _fire(p):
	var gun = p.guns[p.weapon]
	var w = weapons[p.weapon]
	if p.cooldown > 0 or p.reload > 0:
		return
	if not gun.mag:
		if gun.reserve:
			_reload(p)
		elif p.bot and p.weapon != "pistol":
			_perform(p, "1")
		else:
			_message(p, "Sin munición")
			p.cooldown = 0.8
		return
	p.shield = 0.0
	p.cooldown = w.delay
	gun.mag -= 1
	p.bag_rev+=1
	var origin = _pos(p)
	var direction = Vector2.from_angle(p.angle)
	var limit = _trace(origin, direction, w.range)
	var target = null
	for q in _players.values():
		if q.id == p.id or not q.alive or q.shield > 0:
			continue
		var offset = _pos(q) - origin
		if q.infected and offset.length() < 24:
			q.goal = origin
			q.alert = _clock + 6.0
		var along = offset.dot(direction)
		var width = 0.46 + (0.06 * along if p.weapon == "shotgun" else 0.0)
		if along >= 0 and along < limit and absf(offset.cross(direction)) < width and _visible(p, q):
			limit = along
			target = q
	var end = origin + direction * limit
	_emit("shot", {"id":p.id, "weapon":p.weapon, "x":p.x, "y":p.y, "tx":end.x, "ty":end.y,
		"hit":target.id if target else null})
	if target:
		_damage(target, p, roundi(w.damage - 3 * limit) if p.weapon == "shotgun" else w.damage)


func _think(p, origin: Vector2):
	# Stagger vision checks. Reuse the patrol path until the goal changes.
	p.rethink = _clock + _rng.randf_range(0.24, 0.40)
	var nearest = 11.0 if p.infected else (12.0 if p.weapon == "shotgun" else 17.0)
	var target = null
	for q in _players.values():
		if q.id == p.id or not q.alive or q.shield > 0 or (p.infected and q.infected):
			continue
		var d = origin.distance_to(_pos(q))
		if d < nearest and _visible(p, q):
			nearest = d
			target = q
	if target:
		if target.id != p.target:
			p.next_shot = _clock + _rng.randf_range(0.65, 1.1)
		p.target = target.id
		p.patrol = 0.0
		p.route.clear()
		return
	p.target = 0
	if p.alert <= _clock and (p.patrol < _clock or origin.distance_to(p.goal) < 1.0):
		p.patrol = _clock + _rng.randf_range(9, 17)
		p.goal = _random_pos()
		# A few scavengers head toward the settlement instead of the forest.
		if not p.infected and p.id % 3 == 0 and not world.spawns.is_empty():
			p.goal = _pos(world.spawns[0]) + Vector2.from_angle(_rng.randf() * TAU) * 12
		p.route.clear()
	if p.route.is_empty() and _bounds.has_point(p.goal):
		p.route = _nav.get_point_path(Vector2i(origin), Vector2i(p.goal), true)


func _ai(p) -> Dictionary:
	var origin = _pos(p)
	if _clock >= p.rethink:
		_think(p, origin)
	var q = _players.get(p.target)
	var move = Vector2.ZERO
	var aim = p.angle
	var fire = false
	if q and q.alive and not q.shield:
		var offset = _pos(q) - origin
		aim = offset.angle()
		if p.infected:
			if offset.length() > 0.90:
				move = offset.normalized()
			elif _clock >= p.next_shot and _visible(p, q):
				p.next_shot = _clock + 1.2
				_damage(q, p, 15)
		else:
			if offset.length() > 9:
				move = offset.normalized()
			elif offset.length() < 4:
				move = -offset.normalized()
			else:
				move = offset.normalized().orthogonal() * sin(_clock * 1.4 + p.id)
			if _clock >= p.next_shot:
				aim += _rng.randf_range(-0.115, 0.115)
				fire = true
				p.next_shot = _clock + _rng.randf_range(0.95, 1.45)
	else:
		while not p.route.is_empty() and origin.distance_to(p.route[0]) < 0.21:
			p.route.remove_at(0)
		if not p.route.is_empty():
			move = origin.direction_to(p.route[0])
			aim = move.angle()
	if not p.infected and p.use_delay <= 0:
		if p.hp < 46 and p.med:
			_perform(p, "med")
		elif p.hunger < 42 and p.food:
			_perform(p, "food")
		elif p.thirst < 42 and p.water:
			_perform(p, "water")
	return {"dx":move.x, "dy":move.y, "angle":aim, "fire":fire}


func _move(p, intent, dt):
	var direction = Vector2(intent.get("dx",0), intent.get("dy",0)).limit_length()
	var sprint = direction != Vector2.ZERO and intent.get("sprint",false) and not p.exhausted and p.stance == "standing"
	p.stamina = clampf(p.stamina + dt * (-19.0 if sprint else 12.0), 0, 100)
	if p.stamina <= 0:
		p.exhausted = true
	elif p.stamina >= 25:
		p.exhausted = false
	var speed = 6.3 if sprint else 3.8
	if p.stance == "crouched":
		speed = 2.0
	if p.bot:
		speed = (2.9 if p.target else 1.2) if p.infected else 2.35
	var delta = direction * speed * dt
	if delta.x and _free(Vector2(p.x + delta.x, p.y)):
		p.x += delta.x
	if delta.y and _free(Vector2(p.x, p.y + delta.y)):
		p.y += delta.y
	if not p.infected:
		var effort = dt * (1.5 if sprint else 1.0)
		p.thirst = maxf(0, p.thirst - effort * 0.6)
		p.hunger = maxf(0, p.hunger - effort * 0.5)
		if p.hunger <= 0 or p.thirst <= 0:
			p.hp -= dt * 4
			if p.hp <= 0:
				_die(p)


func step(dt: float):
	_clock += dt
	for i in range(_items.size() - 1, -1, -1):
		if _items[i].get("expires", INF) <= _clock:
			_items.remove_at(i)
	for p in _players.values():
		if not p.alive:
			if p.bot and _clock >= p.return_at:
				_spawn(p, false)
			continue
		p.time += dt
		p.shield = maxf(0, p.shield - dt)
		p.cooldown = maxf(0, p.cooldown - dt)
		p.use_delay = maxf(0, p.use_delay - dt)
		if p.reload > 0:
			p.reload = maxf(0, p.reload - dt)
			if p.reload <= 0:
				var gun = p.guns[p.weapon]
				var amount = mini(weapons[p.weapon].capacity - gun.mag, gun.reserve)
				gun.mag += amount
				p.bag_rev+=1
				gun.reserve -= amount
		var intent = _ai(p) if p.bot else p.intent
		if intent.get("expires",INF) < _clock:
			intent = {}
		p.angle = intent.get("angle",p.angle)
		_move(p, intent, dt)
		if not p.alive:
			continue
		if p.action:
			_perform(p, p.action)
			p.action = ""
		if intent.get("fire",false) or p.tap:
			_fire(p)
		p.tap = false


const PUBLIC = ["id","name","bot","infected","x","y","angle","alive","hp","armor","hunger",
	"thirst","stamina","kills","time","weapon","primary","med","food","water","reload","shield","stance"]


func snapshot() -> Dictionary:
	var state = {"players":[], "loot":[], "events":_events.duplicate(true)}
	for p in _players.values():
		var row = {"mag":p.guns[p.weapon].mag, "reserve":p.guns[p.weapon].reserve}
		if not p.bot:
			row.life_id = p.life_id
			row.last_op = p.last_op
			row.inventory = Inventory.view(p)
		for field in PUBLIC:
			row[field] = p[field]
		state.players.append(row)
	for it in _items:
		if it.ready <= _clock:
			_identify(it)
			state.loot.append({"x":it.x, "y":it.y, "type":it.type, "def_id":it.def_id,
				"spawn_id":it.spawn_id, "item_id":it.item_id, "rev":it.rev,"condition":it.get("condition",100)})
	return state


# Store seconds remaining, independent of the previous process clock. Static loot
# is rebuilt from the current map. Only spent slots and genuine drops need disk.
func save_world() -> Dictionary:
	var generations = {}
	var depleted = []
	var drops = []
	for it in _items:
		if it.has("expires"):
			var copy = it.duplicate(true)
			copy.erase("ready")
			copy.expires -= _clock
			drops.append(copy)
		elif it.has("generation"):
			generations[it.spawn_id] = it.generation
			if it.ready > _clock:
				depleted.append({"spawn_id":it.spawn_id,"type":it.type,"wait":it.ready - _clock})
	return {"version":2,"generations":generations,"depleted":depleted,"drops":drops}


func _valid_gun(kind, gun) -> bool:
	return gun is Dictionary and gun.size() == 2 and gun.get("mag") is int and gun.get("reserve") is int \
		and gun.mag >= 0 and gun.mag <= weapons[kind].capacity \
		and gun.reserve >= 0 and gun.reserve <= RESERVE_LIMIT


func _valid_item(it, timer: String, limit: float) -> bool:
	return it is Dictionary and Catalog.is_ground(it.get("type","")) \
		and it.get("x") is float and it.get("y") is float and _pos(it).is_finite() \
		and it.get(timer) is float and it[timer] > 0.0 and it[timer] <= limit + 0.001


const MAX_CHARACTERS := 4096
const MAX_REVISION := 2147483647


func _hex_id(value, length: int) -> bool:
	return value is String and value.length() == length and value.is_valid_hex_number() \
		and value == value.to_lower() and not value.begins_with("-") and not value.begins_with("+")


# La generación del punto ya debe haber avanzado al retirar un ejemplar estático.
func _origin_ok(item_id: String, spawn_id: String, kind: String, points: Dictionary, generations: Dictionary) -> bool:
	if spawn_id.is_empty():
		return item_id.begins_with("extra-") and _hex_id(item_id.substr(6),32)
	if not points.has(spawn_id) or points[spawn_id].type != kind:
		return false
	var suffix = item_id.get_slice(":",1)
	if suffix.length() > 10 or not suffix.is_valid_int():
		return false
	var index = suffix.to_int()
	return index >= 0 and index < generations[spawn_id] and item_id == "%s:%d" % [spawn_id,index]


func _identity_ok(it, kind, used: Dictionary) -> bool:
	if not it is Dictionary or not it.get("def_id") is String or it.def_id != kind or not it.get("spawn_id") is String:
		return false
	var key = it.get("item_id")
	var rev = it.get("rev",1)
	if not rev is int or rev < 1 or rev >= MAX_REVISION:
		return false
	if not key is String or key.is_empty() or key.length() > 96 or it.spawn_id.length() > 80 or used.has(key):
		return false
	used[key] = true
	return true


var load_error := ""


# Sin índice de fila. Solo dos copias indistinguibles comparten la misma firma.
func _legacy_drop_id(drop: Dictionary, counts: Dictionary) -> String:
	var gun = drop.get("gun",{})
	var signature = var_to_bytes([drop.type, drop.x, drop.y, drop.expires,
		drop.get("armor",0), gun.get("mag",0), gun.get("reserve",0)]).hex_encode()
	var copy = counts.get(signature,0)
	counts[signature] = copy + 1
	return "extra-" + (signature + ":" + str(copy)).sha256_text().left(32)


func load_world(data: Dictionary) -> bool:
	return _read_world(data,false,{})


func _read_world(data: Dictionary, native: bool, points: Dictionary) -> bool:
	load_error = "Datos de mundo inválidos"
	if not data.get("version") is int or (native and data.version != 2):
		load_error = "Versión de mapa incompatible"
		return false
	if data.get("version") not in [1,2] or not data.get("depleted") is Array or not data.get("drops") is Array:
		return false
	if data.drops.size() > 4096 or data.depleted.size() > 4096:
		return false
	var legacy = data.version == 1
	var generations = {} if legacy else data.get("generations")
	if data.size() != (3 if legacy else 4) or not generations is Dictionary or generations.size() > world.loot.size():
		return false
	if data.depleted.size() > world.loot.size():
		return false
	var delays = {}
	var rebuilt = []
	var used = {}
	for point in world.loot:
		if points.has(point.spawn_id):
			load_error = "spawn_id repetido: " + point.spawn_id
			return false
		points[point.spawn_id] = point
	if not legacy and not generations.has_all(points.keys()):
		load_error = "Faltan generaciones de puntos"
		return false
	for key in generations:
		if not key is String or not points.has(key) or not generations[key] is int or generations[key] < 0 or generations[key] >= MAX_REVISION:
			return false
	for it in data.depleted:
		if not it is Dictionary or not it.get("wait") is float or not (it.wait > 0 and it.wait <= REFILL_SECONDS + 0.001):
			return false
		if it.size() != (4 if legacy else 3) or not it.get("type") is String:
			return false
		var key = it.get("spawn_id")
		if legacy:
			if not _valid_item(it,"wait",REFILL_SECONDS):
				return false
			var matches = world.loot.filter(func(point): return point.type == it.type and _pos(point) == _pos(it))
			if matches.size() != 1:
				load_error = "Origen v1 ambiguo o ausente: %s %s" % [it.type, _pos(it)]
				return false
			key = matches[0].spawn_id
			generations[key] = 1
		if not key is String or not points.has(key) or delays.has(key) or points[key].type != it.type:
			return false
		delays[key] = it.wait
	# La comprobación de cortes ya excluye las generaciones activas en _origin_ok.
	# Solo reconstruir la lista de juego al cargar, nunca en cada confirmación.
	if not native:
		for point in world.loot:
			var row = _slot(point, generations.get(point.spawn_id,0), _clock + delays.get(point.spawn_id,0.0))
			rebuilt.append(row)
	var counts = {}
	for it in data.drops:
		if not _valid_item(it,"expires",DROP_SECONDS) or it.type == "ammo" or not _free(_pos(it)):
			return false
		var drop = {"type":it.type,"x":it.x,"y":it.y,"ready":_clock,"expires":_clock + it.expires}
		var expected = 4 + int(it.type in ["armor","rifle","shotgun"])
		if not legacy:
			expected += 3 + int(it.has("rev"))
			if native and not it.has("rev"):
				return false
		if it.has("condition"):
			if legacy or it.type not in CONSUMABLES or not it.condition is int or it.condition<0 or it.condition>100:
				return false
			drop.condition = it.condition
			expected+=1
		if it.size() != expected:
			return false
		if not legacy:
			if not _identity_ok(it,it.type,used):
				return false
			if not _origin_ok(it.item_id,it.spawn_id,it.type,points,generations):
				load_error = "Generación inválida de objeto soltado"
				return false
			drop.rev = it.get("rev",1)
			for field in ["def_id","spawn_id","item_id"]:
				drop[field] = it[field]
		if it.type == "armor":
			if not it.get("armor") is int or it.armor <= 0 or it.armor > 100:
				return false
			drop.armor = it.armor
		elif it.type in ["rifle","shotgun"]:
			if not _valid_gun(it.type,it.get("gun")):
				return false
			drop.gun = {"mag":it.gun.mag,"reserve":it.gun.reserve}
		if legacy:
			drop.item_id = _legacy_drop_id(it, counts)
			drop.spawn_id = ""
			drop.def_id = drop.type
			drop.rev = 1
		if not native:
			rebuilt.append(drop)
	if not native:
		_items = rebuilt
	load_error = ""
	return true


# Server-owned saves. Reconnecting must not reset cooldowns, add protection,
# revive a dead character, or replay old controls.
const SAVE = ["x","y","angle","alive","hp","armor","hunger","thirst","stamina","kills",
	"time","weapon","primary","med","food","water","reload","shield","guns",
	"cooldown","use_delay","exhausted"]


func save_character(id: int) -> Dictionary:
	var p = _players.get(id)
	var data = {}
	if p and not p.bot:
		for field in SAVE:
			data[field] = p[field]
		data.stance = p.stance
		data.bag_rev = p.bag_rev
		data.carried = p.carried
		data.life_id = p.life_id
		data.last_op = p.last_op
		data.operations = p.operations
	return data.duplicate(true)


func _valid_history(data: Dictionary) -> bool:
	# Una ficha anterior a ZC-06 se incorpora sin aceptar reclamos anteriores.
	if not data.has("life_id"):
		return not data.has("last_op") and not data.has("operations")
	if not _hex_id(data.life_id,32):
		return false
	if not data.get("last_op") is int or data.last_op < 0:
		return false
	if not data.get("operations") is Dictionary or data.operations.size() > OP_HISTORY:
		return false
	var last := 0
	for op in data.operations:
		var entry = data.operations[op]
		if not op is int or op <= last or not entry is Dictionary:
			return false
		if entry.size() != 2 or not entry.get("request") is Dictionary or not _valid_request(entry.request):
			return false
		if entry.request.op_id != op or entry.request.life_id != data.life_id:
			return false
		var result = entry.get("result")
		if not result is Dictionary or not result.get("op_id") is int or not result.get("life_id") is String:
			return false
		if result.op_id != op or result.life_id != data.life_id:
			return false
		if not result.get("ok") is bool or not result.get("text") is String or result.text.length() > 256 or result.size() != 4:
			return false
		last = op
	return last == data.last_op


# Validación pura. No se crea un personaje ni se reconstruye navegación por ficha.
func _valid_character(data: Dictionary, native: bool) -> bool:
	if not data.has_all(SAVE):
		return false
	var has_bag := data.has("bag_rev")
	var extra := int(has_bag)
	for key in ["stance","carried","life_id","last_op","operations"]:
		extra += int(data.has(key))
	if data.size() != SAVE.size() + extra or (native and extra != 5+int(has_bag)):
		return false
	for field in ["x","y","angle","hp","hunger","thirst","stamina","time","reload","shield","cooldown","use_delay"]:
		if not data[field] is float or not is_finite(data[field]):
			return false
	if not _free(_pos(data)) or absf(data.angle) > TAU + 0.001 or data.time < 0 or data.time > 315360000.0:
		return false
	if not data.alive is bool or not data.exhausted is bool or not data.armor is int:
		return false
	if not data.kills is int or data.kills < 0 or data.kills > 2147483647:
		return false
	for field in ["hp","armor","hunger","thirst","stamina"]:
		if data[field] < 0 or data[field] > 100:
			return false
	if data.alive != (data.hp > 0):
		return false
	if not data.get("stance","standing") is String or data.get("stance","standing") not in ["standing","crouched"]:
		return false
	if data.primary != null and (not data.primary is String or data.primary not in ["rifle","shotgun"]):
		return false
	if not data.weapon is String or (data.weapon != "pistol" and data.weapon != data.primary):
		return false
	if data.reload < 0 or data.reload > weapons[data.weapon].reload + 0.001 or data.shield < 0 or data.shield > 4.0:
		return false
	if data.cooldown < 0 or data.cooldown > 0.801 or data.use_delay < 0 or data.use_delay > 1.5:
		return false
	if not data.alive and (data.primary != null or data.armor or data.reload or data.shield):
		return false
	for kind in CONSUMABLES:
		var amount = data[kind]
		var ceiling = Inventory.MAX_UNITS if has_bag else Catalog.definition(kind).max_stack
		if not amount is int or amount < 0 or amount > ceiling or (not data.alive and amount):
			return false
	if not data.guns is Dictionary or data.guns.size() != 1 + int(data.primary != null):
		return false
	if not _valid_gun("pistol",data.guns.get("pistol")):
		return false
	if data.primary != null and not _valid_gun(data.primary,data.guns.get(data.primary)):
		return false
	var carried = data.get("carried",{})
	if not carried is Dictionary or carried.size() > 6:
		return false
	var used = {}
	for kind in carried:
		if not kind is String or kind not in ["med","food","water","rifle","shotgun","armor"] or not carried[kind] is Array:
			return false
		var limit = data[kind] if kind in CONSUMABLES else int(data.primary == kind or (kind == "armor" and data.armor > 0))
		if carried[kind].is_empty() or carried[kind].size() > limit:
			return false
		for origin in carried[kind]:
			if not _identity_ok(origin,kind,used):
				return false
			var count = 3 + int(origin.has("rev")) + (2 if has_bag and kind in CONSUMABLES else 0)
			if ((native or has_bag) and not origin.has("rev")) or origin.size() != count:
				return false
	if has_bag and not Inventory.valid(data):
		return false
	return _valid_history(data)


func load_character(id: int, data: Dictionary) -> bool:
	var p = _players.get(id)
	if not p or p.bot or not _valid_character(data,false):
		load_error = "Ficha de personaje inválida"
		return false
	var carried = data.get("carried",{})
	p.life_id = data.get("life_id",p.life_id)
	p.last_op = data.get("last_op",0)
	p.operations = data.get("operations",{}).duplicate(true)
	p.carried = carried.duplicate(true)
	for stack in p.carried.values():
		for origin in stack:
			origin.rev = origin.get("rev",1)
	for field in SAVE:
		p[field] = data[field]
	p.stance = data.get("stance","standing")
	p.guns = data.guns.duplicate(true)
	if data.has("bag_rev"):
		p.bag_rev = data.bag_rev
	else:
		Inventory.migrate(p)
	p.tap = false
	p.intent = {}
	p.action = ""
	load_error = ""
	return true


# Usar sobre una instancia aislada. Un manifiesto solo se acepta en conjunto.
func validate_cut(world_data: Dictionary, characters: Dictionary) -> bool:
	if characters.size() > MAX_CHARACTERS:
		load_error = "Demasiadas fichas en el corte"
		return false
	var points = {}
	if not _read_world(world_data,true,points):
		return false
	var owners = {}
	for drop in world_data.drops:
		owners[drop.item_id] = {"life":"","rev":drop.rev}
	var lives = {}
	var claims = {}
	for key in characters:
		if not _hex_id(key,64) or not characters[key] is Dictionary or not _valid_character(characters[key],true):
			load_error = "Ficha o identificador de personaje inválido"
			return false
		var data = characters[key]
		if lives.has(data.life_id):
			load_error = "Vida duplicada entre fichas"
			return false
		lives[data.life_id] = true
		for stack in data.carried.values():
			for item in stack:
				if owners.has(item.item_id) or not _origin_ok(item.item_id,item.spawn_id,item.def_id,points,world_data.generations):
					load_error = "Ejemplar repetido o de origen inválido"
					return false
				owners[item.item_id] = {"life":data.life_id,"rev":item.rev}
		for entry in data.operations.values():
			var request = entry.request
			if not entry.result.ok or request.action != "loot":
				continue
			var item_id = request.item_id
			var spawn_id = "" if item_id.begins_with("extra-") else item_id.get_slice(":",0)
			var kind = points.get(spawn_id,{}).get("type","")
			if not _origin_ok(item_id,spawn_id,kind,points,world_data.generations) or request.rev >= MAX_REVISION:
				load_error = "Recogida confirmada sin origen válido"
				return false
			var claim = [item_id,request.rev]
			if claims.has(claim):
				load_error = "Recogida repetida de la misma revisión"
				return false
			claims[claim] = data.life_id
	for claim in claims:
		var owner = owners.get(claim[0])
		if owner and (owner.rev < claim[1] or (owner.rev == claim[1] and owner.life != claims[claim])):
			load_error = "La revisión actual contradice el historial"
			return false
	load_error = ""
	return true
