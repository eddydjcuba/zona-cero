extends SceneTree
const Sim = preload("res://sim.gd")
const DT = 1.0 / 30
var failures = 0
var checks = 0


func _check(condition, title):
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", title)


func _ticks(game, count):
	for i in count:
		game.step(DT)


func _init():
	_combat()
	_crouch()
	_cover_and_loot()
	_world_loot()
	_survival()
	_ai()
	print("Simulación: ", checks, " comprobaciones, ", failures, " fallos.")
	quit(int(failures > 0))

func _crouch():
	var game = Sim.new(0,0)
	var id = game.add("Postura")
	var player = game._players[id]
	game.input(id, {"action":"crouch"})
	game.step(DT)
	_check(player.stance == "crouched" and game.snapshot().players[0].stance == "crouched", "agacharse y replicar postura")
	var start = game._pos(player)
	game.input(id, {"dx":1.0,"sprint":true})
	_ticks(game,30)
	_check(game._pos(player).distance_to(start) < 2.1 and player.stamina == 100, "avance agachado sin correr")
	var saved = game.save_character(id)
	var restored = Sim.new(0,0)
	var next_id = restored.add("Postura")
	restored.load_character(next_id, saved)
	_check(restored._players[next_id].stance == "crouched", "persistencia de postura")
	saved.erase("stance")
	restored.load_character(next_id, saved)
	_check(restored._players[next_id].stance == "standing", "guardado anterior de pie")
	game.input(id, {"action":"crouch"})
	game.step(DT)
	_check(player.stance == "standing", "levantarse")


func _combat():
	var g = Sim.new(0,0)
	var a = g.add("Ana")
	var b = g.add("Bruno")
	var p = g._players[a]
	var q = g._players[b]
	_check(p.x == g.world.spawns[0].x and q.x == g.world.spawns[1].x, "puntos de inicio")
	var shot = {"fire":true, "angle":Vector2(q.x-p.x,q.y-p.y).angle()}
	g.input(a, shot)
	g.input(a, {})
	g.step(DT)
	_check(q.hp == 100 and p.shield == 0 and p.guns.pistol.mag == 11, "un toque cancela protección")
	_ticks(g,125)
	for i in 4:
		g.input(a, shot)
		g.input(a, shot)
		g.input(a, {})
		_ticks(g,10)
	_check(not q.alive and p.kills == 1 and p.guns.pistol.mag == 7, "daño, cadencia y muerte")
	var snap = g.snapshot()
	_check(snap.events.back().victimId == b and snap.events.back().killerId == a, "autoría de baja")
	_check(snap.loot.size() == g.world.loot.size() + 2, "botín al morir")
	var saved = g.save_character(b)
	g.remove(b)
	var c = g.add("Otro")
	g.load_character(c, bytes_to_var(var_to_bytes(saved)))
	_check(not g._players[c].alive and g._players[c].name == "Otro", "persistencia de la muerte")
	g.input(c, {"action":"respawn"})
	g.input(c, {"action":"respawn"})
	g.step(DT)
	_check(g._players[c].alive and g._players[c].hp == 100, "reaparición manual")
	g.input(a, {"action":"reload"})
	_ticks(g,45)
	_check(p.guns.pistol.mag == 12 and p.guns.pistol.reserve == 31, "recarga limitada")


func _cover_and_loot():
	var g = Sim.new(0,0)
	var a = g.add("Ana")
	var b = g.add("Bruno")
	var p = g._players[a]
	var q = g._players[b]
	p.x = 58.0
	p.y = 56.0
	q.x = 58.0
	q.y = 54.0
	q.shield = 0.0
	g.input(a, {"fire":true, "angle":-PI/2, "dy":-1})
	_ticks(g,30)
	_check(q.hp == 100 and p.y >= 55.49 and p.y < 56, "pared bloquea movimiento y disparos")
	p.x = 64.2
	p.y = 65.6
	g.input(a, {"action":"loot"})
	g.step(DT)
	_check(p.weapon == "rifle", "recogida de fusil")
	g.input(a, {"fire":true})
	_ticks(g,16)
	_check(p.guns.rifle.mag < 29, "fuego automático")
	g.input(a, {"action":"reload"})
	g.step(DT)
	g.input(a, {"action":"1"})
	g.step(DT)
	_check(p.weapon == "pistol" and p.reload == 0, "cambio cancela recarga")
	g.input(a, {"action":"2"})
	g.step(DT)
	var saved = g.save_character(a)
	g.remove(a)
	var c = g.add("Otro")
	g.load_character(c, bytes_to_var(var_to_bytes(saved)))
	_check(g.save_character(c) == saved, "guardado íntegro con arma principal")
	saved.weapon = "inexistente"
	g.load_character(c, saved)
	_check(g._players[c].weapon == "rifle", "guardado corrupto rechazado")


func _world_loot():
	var g = Sim.new(0,0)
	var p = g._players[g.add("A")]
	g._loot(p)
	_check(p.primary == "rifle", "fusil inicial")
	p.guns.rifle = {"mag":4,"reserve":7}
	p.x = 68.0
	p.y = 62.0
	g._loot(p)
	_check(p.primary == "shotgun" and g._items.back().gun == {"mag":4,"reserve":7}, "intercambio conserva fusil")
	p.guns.shotgun = {"mag":1,"reserve":0}
	p.armor = 23
	p.med = 0
	p.water = 0
	g._die(p)
	g._die(p)
	_ticks(g,300)
	var saved = bytes_to_var(var_to_bytes(g.save_world()))
	_check(saved.drops.size() == 4 and saved.drops[3].type == "food", "solo deja bienes reales una vez")
	_check(saved.depleted.size() == 2 and is_equal_approx(saved.depleted[0].wait,35.0), "tiempos restantes")
	var h = Sim.new(0,0)
	_ticks(h,90)
	h.load_world(saved)
	_check(h.snapshot().loot == g.snapshot().loot, "restaurar botín y huecos agotados")
	var bad = saved.duplicate(true)
	bad.drops[0].gun.reserve = -1
	h.load_world(bad)
	_check(h.save_world().drops[0].gun.reserve == 7, "munición negativa rechazada")
	bad.drops[0].gun.reserve = 9999999999
	h.load_world(bad)
	_check(h.save_world().drops[0].gun.reserve == 7, "munición excesiva rechazada")
	var scavenger = h._players[h.add("B")]
	for item in saved.drops.slice(0,3):
		scavenger.x = item.x
		scavenger.y = item.y
		h._loot(scavenger)
		if item.has("gun"):
			_check(scavenger.guns[item.type] == item.gun, "munición real " + item.type)
	_check(scavenger.armor == 23, "chaleco recuperado con desgaste")
	_ticks(h,931)
	_check(h.save_world().drops.size() == 1 and h.save_world().depleted.size() == 2, "caducidad de objetos anteriores")
	_ticks(h,150)
	_check(h.save_world().depleted.is_empty(), "reposición tras reinicio")
	_ticks(h,180)
	_check(h.snapshot().loot == h.world.loot, "caducidad de último intercambio")
	scavenger.med = 0
	scavenger.water = 0
	scavenger.food = 0
	scavenger.armor = 0
	scavenger.guns.shotgun = {"mag":0,"reserve":0}
	h._die(scavenger)
	var drops = h.save_world().drops
	_check(drops.size() == 1 and drops[0].type == "shotgun", "sin munición ni consumibles inventados")
	var other = h._players[h.add("C")]
	other.x = drops[0].x
	other.y = drops[0].y
	h._loot(other)
	_check(other.guns.shotgun == {"mag":0,"reserve":0}, "escopeta vacía sigue vacía")


func _survival():
	var g = Sim.new(0,0)
	var id = g.add("Sola")
	var p = g._players[id]
	var initial = g._pos(p)
	g.input(id, {"dx":9999,"dy":9999,"angle":NAN,"sprint":true})
	_ticks(g,30)
	_check(initial.distance_to(g._pos(p)) < 4.2 and is_finite(p.angle), "normalización y caducidad de entrada")
	_ticks(g,3000)
	var hunger = p.hunger
	var thirst = p.thirst
	g.input(id, {"action":"food"})
	_ticks(g,60)
	g.input(id, {"action":"water"})
	g.step(DT)
	_check(p.hunger > hunger and p.thirst > thirst and p.food == 0 and p.water == 0, "comida y agua")
	_ticks(g,6600)
	_check(not p.alive and g.snapshot().events.back().killerId == null, "muerte por deshidratación")


func _ai():
	var g = Sim.new(0,1)
	var human = g._players[g.add("Sol")]
	var zombie = g._players[1]
	zombie.x = human.x + 0.8
	zombie.y = human.y
	human.shield = 0.0
	_ticks(g,50)
	_check(human.hp == 85 and zombie.guns.pistol.mag == 12, "infectado ataca cuerpo a cuerpo")
	g = Sim.new()
	var id = g.add("Sol")
	var before = g.snapshot()
	var start = Time.get_ticks_usec()
	for i in 900:
		g.step(DT)
		if i % 2 == 0:
			g.snapshot()
	var cost = (Time.get_ticks_usec() - start)/900.0
	var after = g.snapshot()
	var moved = 0
	for i in before.players.size():
		if g._pos(before.players[i]).distance_to(g._pos(after.players[i])) > 1:
			moved += 1
	_check(g._players.has(id) and moved >= 12, "patrullas de IA")
	print("30 segundos simulados, movimiento: ", moved, ", µs/paso: ", snappedf(cost, 0.1))
