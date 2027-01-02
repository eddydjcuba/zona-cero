extends SceneTree
## Simulación sin transporte. El servidor llama en el orden en que recibió cada acción.
const Sim = preload("res://sim.gd")
var failures := 0
var checks := 0


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("PASS ",label)


func order(p, number: int, action: String, item: Dictionary = {}) -> Dictionary:
	return {"life_id":p.life_id,"op_id":number,"action":action,
		"item_id":item.get("item_id",""),"rev":item.get("rev",0)}


func _initialize():
	call_deferred("_run")


func _run():
	print("Paso Norte, semilla 445599, sin IA, 30 Hz")
	_dispute()
	_revision_and_lives()
	_rejections()
	_history_limit()
	print("Operaciones ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures > 0))


func _dispute():
	var g = Sim.new(0,0)
	var a = g._players[g.add("A")]
	var b = g._players[g.add("B")]
	b.x = a.x
	b.y = a.y
	g._drop({"x":a.x,"y":a.y,"carried":{}},"water",Vector2(0.6,0))
	g._drop({"x":b.x,"y":b.y,"carried":{}},"food",Vector2(0.1,0))
	var ground = g.snapshot().loot
	var bottle = ground[-2]
	var adjacent = ground[-1]
	var first = order(a,1,"loot",bottle)
	var second = order(b,1,"loot",bottle)
	var won = g.operation(a.id,first)
	var lost = g.operation(b.id,second)
	check(won.ok and won.text == "+ Agua" and not lost.ok and lost.text == "Ya se lo llevaron","Una sola botella bajo disputa")
	check(a.water == 2 and b.water == 1 and a.food == 1 and b.food == 1 and g.snapshot().loot.back() == adjacent,"Se conserva el objeto más cercano no solicitado")
	check(g._events.size() == 1 and g._events[0].id == a.id and g._events[0].type == "message","Un mensaje privado al ganador")
	b.x += 10.0
	check(g.operation(a.id,first) == won and g.operation(b.id,second) == lost and g._events.size() == 1,"Reintentar éxito y rechazo sin nuevos efectos")
	var changed = order(a,1,"loot",adjacent)
	check(not g.operation(a.id,changed).ok and a.food == 1,"Mismo número con otro destino rechazado")
	check(g.operation(a.id,order(a,2,"crouch")).ok and g.operation(a.id,order(a,3,"loot",adjacent)).ok and a.food == 2 and a.stance == "crouched","Dos acciones válidas consecutivas en el mismo paso")
	g.step(1.0/30)
	var saved = bytes_to_var(var_to_bytes(g.save_character(a.id)))
	g.remove(a.id)
	var again = g._players[g.add("A")]
	g.load_character(again.id,saved)
	var before = g._events.size()
	check(again.life_id == first.life_id and again.last_op == 3 and g.operation(again.id,first) == won and again.water == 2 and g._events.size() == before,"Reconectar y recuperar resultado sin volver a consumir")
	var row = g.snapshot().players.back()
	check(row.life_id == again.life_id and row.last_op == 3 and not row.has("operations"),"Solo vida y última secuencia en la fila propia")


func _revision_and_lives():
	var g = Sim.new(0,0)
	var a = g._players[g.add("A")]
	var b = g._players[g.add("B")]
	var rifle = g.snapshot().loot.filter(func(it):return it.spawn_id == "start-west")[0]
	check(rifle.rev == 1 and g.operation(a.id,order(a,1,"loot",rifle)).ok,"Revisión inicial y recogida")
	var stale = order(b,1,"loot",rifle)
	g._die(a)
	var returned = g.snapshot().loot.filter(func(it):return it.item_id == rifle.item_id)[0]
	check(returned.rev == 2 and returned.spawn_id == rifle.spawn_id,"El mismo fusil vuelve al suelo con otra revisión")
	var world = g.save_world()
	check(g.load_world(world) and g.snapshot().loot.any(func(it):return it.item_id == rifle.item_id and it.rev == 2),"Revisión persistida en mundo v2")
	b.x = returned.x
	b.y = returned.y
	var count = g._events.size()
	check(not g.operation(b.id,stale).ok and g._events.size() == count and b.primary == null,"Revisión desfasada sin efectos")
	check(g.operation(b.id,order(b,2,"loot",returned)).ok and b.primary == "rifle","Solicitud con revisión actual")
	var old = order(a,2,"crouch")
	check(not g.operation(a.id,old).ok,"Cancelación por muerte")
	var respawn = order(a,3,"respawn")
	check(g.operation(a.id,respawn).ok and a.life_id != old.life_id and a.last_op == 0 and a.alive,"Reaparición abre una vida distinta")
	check(not g.operation(a.id,old).ok and not g.operation(a.id,respawn).ok and a.stance == "standing" and a.last_op == 0,"Se descartan acciones y reaparición de otra vida")
	check(g.operation(a.id,order(a,1,"crouch")).ok and a.stance == "crouched","La vida nueva reutiliza el contador de forma segura")


func _rejections():
	var g = Sim.new(0,0)
	var a = g._players[g.add("A")]
	g._items.clear()
	g._drop({"x":a.x,"y":a.y,"carried":{}},"water",Vector2.ZERO)
	var it = g._items[0]
	var claim = order(a,1,"loot",it)
	var bad = claim.duplicate()
	bad.rev = "1"
	check(not g.operation(a.id,bad).ok and not g.operation(-1,claim).ok and a.last_op == 0,"Entrada inválida y actor desconocido")
	a.x += 2.01
	check(not g.operation(a.id,claim).ok,"Cancelar tras salir del radio")
	a.x = 55.0
	a.y = 61.6
	it.x = 55.0
	it.y = 60.25
	check(not g.operation(a.id,order(a,2,"loot",it)).ok,"Un muro impide recoger")
	a.x = 58.0
	it.x = 58.0
	a.water = 13
	a.carried.erase("water")
	Sim.Inventory.migrate(a)
	check(not g.operation(a.id,order(a,3,"loot",it)).ok and a.water == 13 and g._items.size() == 1,"Inventario lleno conserva la botella")
	a.water = 1
	a.carried.erase("water")
	Sim.Inventory.migrate(a)
	it.expires = g._clock
	check(not g.operation(a.id,order(a,4,"loot",it)).ok and a.water == 1 and g._events.is_empty(),"La caducidad prevalece y los rechazos no emiten éxito")


func _history_limit():
	var g = Sim.new(0,0)
	var a = g._players[g.add("A")]
	var first = order(a,1,"crouch")
	for n in range(1,Sim.OP_HISTORY + 3):
		g.operation(a.id,order(a,n,"crouch"))
	var saved = g.save_character(a.id)
	check(saved.operations.size() == Sim.OP_HISTORY and not saved.operations.has(1),"Historial de tamaño acotado")
	var b = g._players[g.add("B")]
	g.load_character(b.id,saved)
	var stance = b.stance
	check(b.life_id == first.life_id and not g.operation(b.id,first).ok and b.stance == stance and b.last_op == Sim.OP_HISTORY + 2,"Una operación expulsada no se vuelve a aplicar al cargar")
	var old = saved.duplicate(true)
	for field in ["operations","life_id","last_op"]:
		old.erase(field)
	var c = g._players[g.add("C")]
	g.load_character(c.id,old)
	check(c.life_id != a.life_id and c.last_op == 0 and c.operations.is_empty() and c.stance == stance,"Ficha anterior sin historial mantiene equipo y postura")
