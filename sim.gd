extends RefCounted

# Only the host advances the match. Human input contains intentions, never state.
const Pack = preload("res://inventory_rules.gd")
const World = preload("res://world.gd")
const Loot = preload("res://loot_selector.gd")
const Catalog = preload("res://item_catalog.gd")
const ItemText = preload("res://item_text_es.gd")
const Traversal = preload("res://traversal.gd")
const reach = Loot.REACH
const RADIUS = 0.35
const REFILL_SECONDS = 45.0
const DROP_SECONDS = 40.0
const RESERVE_LIMIT = 9999
const weapons = Catalog.WEAPONS
const LABELS = ItemText.NAMES
const CONSUMABLES = Catalog.CONSUMABLES
const NAMES = ["Cuervo", "Lince", "Níquel", "Ceniza", "Hiena", "Bruma", "Lobo", "Víbora", "Eco", "Topo"]
const Sight = preload("res://sight.gd")
var world = World.new()
var sight = Sight.new(world.obstacles)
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
	assert(Catalog.validate_entries(Catalog.DEFINITIONS).is_empty(), "Revisar el contrato de inventario y el catálogo")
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
		_items.append({"x":it.x, "y":it.y, "type":it.type, "ready":0.0})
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
	return sight.sees(p,q)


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
		"aiming":false, "pitch":0.0,
		"intent":{}, "action":"", "tap":false, "target":0, "goal":point, "rethink":0.0,
		"route":PackedVector2Array(), "next_shot":0.0, "alert":0.0, "patrol":0.0
	}, true)
	Traversal.reset(p)
	Pack.reset(p)
	if p.bot and not p.infected and _rng.randf() < 0.5:
		_equip(p, "rifle" if _rng.randf() < 0.5 else "shotgun")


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
	var raised = is_same(data.get("aiming", data.get("fire", false)), true)
	var fire = is_same(data.get("fire"), true) and raised
	p.intent = {
		"dx":clampf(_number(data.get("dx")), -1, 1), "dy":clampf(_number(data.get("dy")), -1, 1),
		"aim_distance":clampf(_number(data.get("aim_distance")),0.0,40.0),
		"angle":fmod(_number(data.get("angle", p.intent.get("angle", p.angle))), TAU),
		"sprint":is_same(data.get("sprint"), true), "fire":fire, "aiming":raised, "lean":clampf(_number(data.get("lean")), -1.0, 1.0), "expires":_clock + 0.6
	}
	# A quick press and release between two ticks still fires once.
	if fire:
		p.tap = true
	if action is String and not action.is_empty() and action.length() <= 8:
		p.action = action


func _equip(p, kind):
	p.primary = kind
	p.weapon = kind
	var mag = weapons[kind].capacity
	p.guns[kind] = {"mag":mag, "reserve":mag * 2}
	p.reload = 0.0
	Pack.sync(p)
	if p.belt[1]==null and not p.belt.has(kind): p.belt[1]=kind


func _drop(p, kind: String, offset: Vector2):
	var point = _pos(p) + offset
	if not _free(point):
		point = _pos(p)
	var it = {"x":point.x, "y":point.y, "type":kind, "ready":_clock, "expires":_clock + DROP_SECONDS}
	if kind == "armor":
		it.armor = p.armor
	elif kind in ["rifle","shotgun"]:
		it.gun = p.guns[kind].duplicate()
	_items.append(it)


func _loot(p):
	var chosen=Loot.choose(_pos(p),_items,_clock,_loot_walls)
	if chosen.is_empty():
		_message(p, "Sin suministros al alcance")
		return
	var kind = chosen.type
	Pack.sync(p)
	if kind in CONSUMABLES and p[kind]==0 and Pack.free_cell(p.layout,kind)=="":
		_message(p,"Inventario lleno")
		return
	match kind:
		"ammo":
			for w in p.guns:
				p.guns[w].reserve = mini(RESERVE_LIMIT,p.guns[w].reserve + weapons[w].capacity * 2)
		"armor":
			if p.armor >= chosen.get("armor",100):
				_message(p, "Tu chaleco está en igual o mejor estado")
				return
			p.armor = chosen.get("armor",100)
		"rifle", "shotgun":
			if p.primary == kind:
				# A duplicate dropped weapon only contributes its remaining rounds.
				var extra = chosen.gun.mag + chosen.gun.reserve if chosen.has("gun") else weapons[kind].capacity * 2
				if extra == 0 or p.guns[kind].reserve >= RESERVE_LIMIT:
					_message(p, "Sin munición aprovechable")
					return
				p.guns[kind].reserve = mini(RESERVE_LIMIT, p.guns[kind].reserve + extra)
			else:
				if p.primary:
					_drop(p, p.primary, Vector2(-0.7,0))
					p.guns.erase(p.primary)
				_equip(p, kind)
				if chosen.has("gun"):
					p.guns[kind] = chosen.gun.duplicate()
		_:
			if p[kind] >= Catalog.definition(kind).max_stack:
				_message(p, "Inventario lleno")
				return
			p[kind] += 1
	if chosen.has("expires"):
		_items.erase(chosen)
	else:
		chosen.ready = _clock + REFILL_SECONDS
	Pack.sync(p)
	_message(p, "+ " + LABELS[kind])


func _reload(p):
	if p.weapon=="": return
	var gun = p.guns[p.weapon]
	var w = weapons[p.weapon]
	if gun.reserve > 0 and gun.mag < w.capacity and p.reload <= 0:
		p.reload = w.reload


func _perform(p, action):
	if action.begins_with("key"):
		var slot:=Pack.shortcut("k"+action.substr(3))
		if slot<0 or p.belt[slot]==null: return
		var id:String=p.belt[slot]
		if Catalog.WEAPONS.has(id):
			var dst:=Pack.stow(p.layout,id) if p.weapon==id else "hands"
			var reason:=Pack.move(p,id,dst)
			if reason!="": _message(p,reason)
			return
		if id=="armor":
			var reason:=Pack.move(p,id,"bag" if p.layout.has("vest") else "vest")
			if reason!="": _message(p,reason)
			return
		if id=="ammo" and p.ammo>0:
			for w in p.guns:
				p.guns[w].reserve=mini(RESERVE_LIMIT,p.guns[w].reserve+weapons[w].capacity*2)
			p.ammo-=1
			Pack.sync(p)
			return
		action=id
	match action:
		"crouch":
			p.stance = "standing" if p.stance == "crouched" else "crouched"
		"posture":
			if p.stance != "prone":
				p.stance = "standing" if p.stance == "crouched" else "crouched"
		"prone":
			p.stance = "standing" if p.stance == "prone" else "prone"
			p.posture_timer = 1.18
		"jump":
			Traversal.try_start(self, p, p.intent)
		"loot":
			_loot(p)
		"reload":
			_reload(p)
		"1", "2":
			var next = "pistol" if action == "1" else p.primary
			if not next:
				_message(p, "Busca un arma principal")
			elif next != p.weapon:
				p.reload = 0.0
				p.weapon = next
				Pack.sync(p)
		"water", "med", "food":
			if p.use_delay > 0:
				return
			var stat = CONSUMABLES[action][0]
			if p[action] <= 0:
				_message(p, "Sin existencias")
			elif p[stat] >= 100:
				_message(p, "No lo necesitas")
			else:
				var amount = minf(CONSUMABLES[action][1], 100 - p[stat])
				p[stat] += amount
				p[action] -= 1
				Pack.sync(p)
				p.use_delay = 1.5
				_message(p, LABELS[action] + " +" + str(roundi(amount)))


func _die(p, killer = null):
	if not p.alive:
		return
	p.alive = false
	p.aiming = false
	if p.platform >= 0 or p.traversal != "":
		p.x = p.safe_ground.x
		p.y = p.safe_ground.y
		Traversal.reset(p)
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
	p.ammo=0
	Pack.sync(p)


func _damage(victim, attacker, power: int):
	var blocked = mini(victim.armor, floori(power * 0.55)) if victim.layout.get("vest")=="armor" else 0
	victim.armor -= blocked
	if blocked>0 and victim.armor==0: Pack.sync(victim)
	victim.hp -= power - blocked
	if victim.hp <= 0:
		_die(victim, attacker)


func _fire(p):
	if p.weapon=="": return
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
	var origin = _pos(p)
	var direction = Vector2.from_angle(p.angle)
	if absf(p.lean) > .05:
		var side: Vector2 = direction.rotated(PI / 2.0) * signf(p.lean)
		var reach_side := absf(p.lean) * .25
		var clear_side: float = _trace(origin, side, reach_side)
		origin += side * (reach_side if clear_side >= reach_side else maxf(0.0, clear_side - .03))
	var h := Sight.height(p,false)
	var slope: float = p.pitch
	var nearest: float = w.range
	var candidates := []
	# Bots and legacy controls supply only a bearing.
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
		if along < 0 or along >= w.range or absf(offset.cross(direction)) >= width: continue
		candidates.append([along,q])
		if p.intent.get("aim_distance",0.0) <= 0 and along < nearest and along > .01 and _visible(p,q):
			nearest = along
			slope = (Sight.height(q,false)-h)/along
	var limit: float = sight.trace(origin,direction,w.range,h,slope,p.weapon)
	for candidate in candidates:
		var along: float = candidate[0]
		if along >= limit: continue
		var q: Dictionary = candidate[1]
		var y := h + slope*along - Sight.drop_at(along,p.weapon)
		if y >= q.elevation and y <= Sight.height(q)+.12:
			limit = along
			target = q
	var end = origin + direction * limit
	var fall := Sight.drop_at(limit,p.weapon)
	_emit("shot", {"id":p.id, "weapon":p.weapon, "x":origin.x, "y":origin.y, "tx":end.x, "ty":end.y,
		"height":h, "end_height":maxf(0,h+slope*limit-fall), "fall":fall, "travel":limit/Sight.SPEED[p.weapon],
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
	if p.traversal != "":
		Traversal.advance(p, dt)
		_survival_step(p, dt, false)
		return
	if p.posture_timer > 0.0:
		p.posture_timer = maxf(0.0, p.posture_timer - dt)
		p.lean = 0.0
		p.movement = "idle"
		_survival_step(p, dt, false)
		return
	var direction = Vector2(intent.get("dx",0), intent.get("dy",0)).limit_length()
	p.lean = float(intent.get("lean", 0.0)) if p.stance != "prone" and not p.bot else 0.0
	var sprint = direction != Vector2.ZERO and intent.get("sprint",false) and not p.aiming and not p.exhausted and p.stance == "standing" and absf(p.lean) <= .05
	p.stamina = clampf(p.stamina + dt * (-19.0 if sprint else 12.0), 0, p.stamina_max)
	if p.stamina <= 0:
		p.exhausted = true
	elif p.stamina >= minf(25.0, p.stamina_max):
		p.exhausted = false
	var speed = 6.3 if sprint else 3.8
	if p.stance == "crouched":
		speed = 2.0
	elif p.stance == "prone":
		speed = .8
	if absf(p.lean) > .05:
		speed = minf(speed, 1.8)
	if p.aiming and not p.bot:
		speed = minf(speed, 2.1)
	if p.bot:
		speed = (2.9 if p.target else 1.2) if p.infected else 2.35
	var delta = direction * speed * dt
	var previous := _pos(p)
	if p.platform >= 0:
		Traversal.move_on_platform(self, p, delta)
	else:
		if delta.x and _free(Vector2(p.x + delta.x, p.y)):
			p.x += delta.x
		if delta.y and _free(Vector2(p.x, p.y + delta.y)):
			p.y += delta.y
		p.safe_ground = _pos(p)
	var moving := _pos(p).distance_squared_to(previous) > .000001
	p.movement = "idle" if not moving else ("crawl" if p.stance == "prone" else ("crouch_walk" if p.stance == "crouched" else ("sprint" if sprint else "walk")))
	_survival_step(p, dt, sprint)


func _survival_step(p: Dictionary, dt: float, sprint: bool) -> void:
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
				gun.reserve -= amount
		var intent = _ai(p) if p.bot else p.intent
		if intent.get("expires",INF) < _clock:
			intent = {}
		p.angle = intent.get("angle",p.angle)
		p.pitch = Sight.pitch(p,intent.get("aim_distance",0.0))
		p.aiming = p.weapon!="" and (bool(intent.get("aiming", intent.get("fire", false))) or p.tap) and p.traversal == "" and p.posture_timer <= 0.0
		_move(p, intent, dt)
		if not p.alive:
			continue
		if p.traversal != "" or p.posture_timer > 0.0:
			p.action = ""
			p.tap = false
			continue
		if p.action:
			_perform(p, p.action)
			p.action = ""
		if p.traversal == "" and p.posture_timer <= 0.0 and p.movement != "crawl" and p.aiming and (intent.get("fire",false) or p.tap):
			_fire(p)
		p.tap = false


const PUBLIC = ["id","name","bot","infected","x","y","angle","alive","hp","armor","hunger",
	"thirst","stamina","kills","time","weapon","primary","med","food","water","reload","shield","stance",
	"movement","lean","elevation","traversal","traverse_progress","traverse_angle","aiming","pitch"]


func snapshot() -> Dictionary:
	var state = {"players":[], "loot":[], "events":_events.duplicate(true)}
	for p in _players.values():
		var gun:Dictionary=p.guns.get(p.weapon,{})
		var row = {"mag":gun.get("mag",0), "reserve":gun.get("reserve",0)}
		if not p.bot:
			row.layout=p.layout.duplicate()
			row.belt=p.belt.duplicate()
			row.held_item=p.layout.get("hands","")
			row.ammo=p.ammo
			row.mass_g=p.mass_g
			row.stamina_max=p.stamina_max
		for field in PUBLIC:
			row[field] = p[field]
		state.players.append(row)
	for it in _items:
		if it.ready <= _clock:
			state.loot.append({"x":it.x, "y":it.y, "type":it.type})
	return state


# Store seconds remaining, independent of the previous process clock. Static loot
# is rebuilt from the current map. Only spent slots and genuine drops need disk.
func save_world() -> Dictionary:
	var depleted = []
	var drops = []
	for it in _items:
		if it.has("expires"):
			var copy = it.duplicate(true)
			copy.erase("ready")
			copy.expires -= _clock
			drops.append(copy)
		elif it.ready > _clock:
			depleted.append({"x":it.x,"y":it.y,"type":it.type,"wait":it.ready - _clock})
	return {"version":1,"depleted":depleted,"drops":drops}


func _valid_gun(kind, gun) -> bool:
	return gun is Dictionary and gun.get("mag") is int and gun.get("reserve") is int \
		and gun.mag >= 0 and gun.mag <= weapons[kind].capacity \
		and gun.reserve >= 0 and gun.reserve <= RESERVE_LIMIT


func _valid_item(it, timer: String, limit: float) -> bool:
	return it is Dictionary and Catalog.is_ground(it.get("type","")) \
		and it.get("x") is float and it.get("y") is float and _pos(it).is_finite() \
		and it.get(timer) is float and it[timer] > 0.0 and it[timer] <= limit + 0.001


func load_world(data: Dictionary) -> void:
	if data.get("version") != 1 or not data.get("depleted") is Array or not data.get("drops") is Array:
		return
	if data.drops.size() > 4096 or data.depleted.size() > 4096:
		return
	var rebuilt = []
	var delays = {}
	for it in data.depleted:
		if not _valid_item(it,"wait",REFILL_SECONDS):
			return
		delays[[_pos(it),it.type]] = it.wait
	for it in world.loot:
		var wait_time = delays.get([_pos(it),it.type],0.0)
		rebuilt.append({"x":it.x,"y":it.y,"type":it.type,"ready":_clock + wait_time})
	for it in data.drops:
		if not _valid_item(it,"expires",DROP_SECONDS):
			return
		if not _free(_pos(it)):
			continue
		var drop = {"type":it.type,"x":it.x,"y":it.y,"ready":_clock,"expires":_clock + it.expires}
		if it.type == "armor":
			if not it.get("armor") is int or it.armor <= 0 or it.armor > 100:
				return
			drop.armor = it.armor
		elif it.type in ["rifle","shotgun"]:
			if not _valid_gun(it.type,it.get("gun")):
				return
			drop.gun = {"mag":it.gun.mag,"reserve":it.gun.reserve}
		rebuilt.append(drop)
	_items = rebuilt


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
		data.stamina = minf(p.stamina,Pack.stamina_cap(Pack.mass(p)))
		data.stance = p.stance
		data.layout=p.layout
		data.belt=p.belt
		data.ammo=p.ammo
		if p.platform >= 0 or p.traversal != "":
			data.x = p.safe_ground.x
			data.y = p.safe_ground.y
	return data.duplicate(true)


func load_character(id: int, data: Dictionary) -> void:
	var p = _players.get(id)
	if not p or p.bot or not data.has_all(SAVE):
		return
	for field in SAVE:
		var value = data[field]
		if field == "primary":
			if value != null and (not value is String or value not in ["rifle", "shotgun"]):
				return
		elif typeof(value) != typeof(p[field]) or (value is float and not is_finite(value)):
			return
	if data.has("stance") and data.stance not in ["standing", "crouched", "prone"]:
		return
	for kind in CONSUMABLES:
		if data[kind]<0 or data[kind]>Catalog.definition(kind).max_stack: return
	if data.weapon not in ["","pistol"] and data.weapon != data.primary:
		return
	for field in ["hp", "armor", "hunger", "thirst", "stamina"]:
		if data[field] < 0 or data[field] > 100:
			return
	if data.alive != (data.hp > 0):
		return
	var slots = ["pistol"]
	if data.primary:
		slots.append(data.primary)
	if not data.guns.has_all(slots) or data.guns.size() != slots.size():
		return
	for w in slots:
		var gun = data.guns[w]
		if not _valid_gun(w,gun):
			return
	var spawn_position = _pos(p)
	for field in SAVE:
		p[field] = data[field]
	p.stance = data.get("stance", "standing")
	p.guns = data.guns.duplicate(true)
	Pack.restore(p,data)
	if p.weapon=="": p.reload=0.0
	if not _free(_pos(p)):
		p.x = spawn_position.x
		p.y = spawn_position.y
	Traversal.reset(p)
	p.tap = false
	p.aiming = false
	p.intent = {}
	p.action = ""


# Inventory requests name the source and destination, never a client-owned quantity.
func transfer(player_id:int,id:String,src:String,dst:String) -> String:
	var p=_players.get(player_id)
	if not p or not p.alive or p.bot or p.traversal!="" or p.posture_timer>0: return "Acción no disponible"
	var reason:=_transfer(p,id,src,dst)
	if reason!="": _message(p,reason)
	return reason

func _transfer(p:Dictionary,id:String,src:String,dst:String) -> String:
	var rule:=Catalog.definition(id)
	if rule.is_empty() or src.is_empty() or dst.is_empty(): return "Objeto desconocido"
	var from_key:=Pack.shortcut(src)
	var to_key:=Pack.shortcut(dst)
	var ground:={}
	if src.begins_with("g"):
		for it in _items:
			if it.type==id and it.ready<=_clock and Pack.ground_key(it)==src:
				ground=Loot.choose(_pos(p),[it],_clock,_loot_walls)
				if not ground.is_empty(): break
		if ground.is_empty(): return "Objeto fuera de alcance"
	elif (p.belt[from_key] if from_key>=0 else p.layout.get(src))!=id or Pack.quantity(p,id)<=0:
		return "El objeto ya no está ahí"
	if dst=="ground":
		if not ground.is_empty(): return "Ya está en el suelo"
		if from_key>=0:
			p.belt[from_key]=null
			return ""
		if not rule.ground: return "La pistola inicial solo se puede guardar"
		_drop(p,id,Vector2.ZERO)
		if id==p.primary:
			p.primary=null
			p.guns.erase(id)
		elif id=="armor": p.armor=0
		else: p[id]-=1
		if id==p.weapon:
			p.weapon=""
			p.reload=0.0
			p.aiming=false
		Pack.sync(p)
		return ""
	if ground.is_empty():
		if to_key>=0:
			Pack.assign(p,id,to_key)
			return ""
		return Pack.move(p,id,dst)
	if Pack.quantity(p,id)>=rule.max_stack: return "Pila completa"
	if rule.family=="weapon" and p.primary!=null: return "Ya llevas un arma larga"
	var trial:=p.duplicate()
	trial.layout=p.layout.duplicate()
	trial.guns=p.guns.duplicate()
	trial.belt=p.belt.duplicate()
	if rule.family=="weapon":
		trial.primary=id
		var cap:int=weapons[id].capacity
		trial.guns[id]=ground.get("gun",{"mag":cap,"reserve":cap*2}).duplicate()
	elif id=="armor": trial.armor=ground.get("armor",100)
	else: trial[id]+=1
	if to_key>=0:
		Pack.assign(trial,id,to_key)
		dst=trial.layout.find_key(id) if trial.layout.values().has(id) else Pack.stow(trial.layout,id)
	var error:=Pack.move(trial,id,dst)
	if error!="": return error
	Pack.sync(trial)
	if rule.family=="weapon" and to_key<0 and trial.belt[1]==null: trial.belt[1]=id
	p.merge(trial,true)
	if ground.has("expires"): _items.erase(ground)
	else: ground.ready=_clock+REFILL_SECONDS
	return ""
