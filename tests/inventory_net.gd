extends SceneTree
## ZC-08. Autoridad y tres clientes ENet en bucle local, sobre una copia sintética.
const Net = preload("res://network.gd")
const PUBLIC_FIELDS := ["id","name","bot","infected","x","y","angle","alive","weapon","reload","stance","armor"]
var host := Net.new()
var clients := [Net.new(),Net.new(),Net.new()]
var views := [{},{},{}]
var replies := [{},{},{}]
var failures := []
var port := randi_range(35000,46000)
var observed := [0,0,0]
var completed := false


func _initialize():
	call_deferred("_run")


func _fail(label: String):
	if label not in failures:
		failures.append(label)
		push_error(label)


func _check(ok: bool, label: String):
	if ok:
		print("PASS ",label)
	else:
		_fail(label)
	return ok


func _until(condition: Callable, label: String) -> bool:
	var end := Time.get_ticks_msec()+4000
	while not condition.call():
		if not failures.is_empty() or Time.get_ticks_msec() >= end:
			_fail(label)
			return false
		await physics_frame
	return true


func _receive(frame: Dictionary, id: int, index: int):
	for actor in frame.players:
		if actor.id == id:
			if not actor.get("inventory") is Dictionary:
				_fail("Falta el inventario propio")
				return
			views[index] = {"me":actor,"ground":frame.loot,"count":frame.players.size()}
		else:
			observed[index] += 1
			for field in actor:
				if field not in PUBLIC_FIELDS:
					_fail("Campo privado ajeno en red: "+str(field))
	for row in frame.roster:
		if row.size()!=4 or not row.has_all(["id","name","alive","kills"]):
			_fail("Campo privado en el marcador")
	for event in frame.events:
		if event.type=="message" and event.id!=id:
			_fail("Mensaje de recogida de otro jugador")


func _resolved(action: String, result: Dictionary, index: int):
	if action!="loot" or replies[index].has(result.op_id):
		_fail("Resultado inesperado o duplicado")
	replies[index][result.op_id]=result


func _start() -> bool:
	views=[{},{},{}]
	if host.serve(port)!=OK:
		_fail("No se pudo abrir el mundo sintético")
		return false
	for actor in host._game._players.values():
		if actor.bot:
			host._game.remove(actor.id)
	for i in clients.size():
		var name_tag := "Inventario "+str(i)
		if clients[i].join_server("127.0.0.1",name_tag,name_tag.sha256_text(),port)!=OK:
			_fail("Conexión de "+name_tag)
			return false
	return await _until(func():return views.all(func(v):return v.get("count")==3),"Faltan tres clientes")


func _drop(condition: int) -> String:
	var game=host._game
	var item={"type":"water","x":64.5,"y":71.0,"condition":condition,
		"ready":game._clock,"expires":game._clock+game.DROP_SECONDS}
	game._identify(item)
	game._items.append(item)
	return item.item_id


func _target(i: int, id: String) -> Dictionary:
	for item in views[i].ground:
		if item.item_id==id:
			return item
	return {}


func _water_stacks(i: int) -> Array:
	return views[i].me.inventory.slots.filter(func(slot):return slot.get("def_id")=="water")


func _owners(id: String) -> int:
	var total := 0
	for i in 2:
		for stack in _water_stacks(i):
			total+=stack.item_ids.count(id)
	return total


func _water(i: int, quantity: int) -> bool:
	var row=views[i].me
	var actual=host._game._players[row.id]
	var bag=row.inventory
	var units=0
	for stack in _water_stacks(i):
		if not stack.quantity is int or stack.quantity<1 or stack.quantity>5 or stack.item_ids.size()!=stack.quantity:
			return false
		units+=stack.quantity
	var received := []
	for stack in _water_stacks(i):
		received.append_array(stack.item_ids)
	var owned = actual.carried.water.map(func(item):return item.item_id)
	received.sort()
	owned.sort()
	return (units==quantity and row.water==quantity and actual.water==quantity and received==owned
		and bag.mass_g is int and bag.mass_g==1800+quantity*1000
		and bag.capacity==6 and bag.max_mass_g==15000 and bag.slots.size()==6 and not bag.overloaded
		and bag.equipment.size()==1 and bag.equipment.hands.def_id=="pistol")


func _exercise():
	if not await _start():return
	for i in 2:
		var p=host._game._players[views[i].me.id]
		p.x=64.0
		p.y=71.0
		if not _check(_water(i,1),"Equipo y provisiones iniciales de "+str(i)+" suman 2800 g"):return
	var ids := []
	for n in range(2,8):
		var condition=100 if n<=6 else 30
		var id=_drop(condition)
		ids.append(id)
		if not await _until(func():return not _target(0,id).is_empty() and not _target(1,id).is_empty(),"Falta botella en el suelo"):return
		var rev=views[0].me.inventory.rev
		var op=clients[0].request_action("loot",_target(0,id))
		if not await _until(func():return replies[0].has(op) and _target(0,id).is_empty() and _target(1,id).is_empty(),"No se replicó la recogida"):return
		if not _check(replies[0][op].ok and views[0].me.inventory.rev>rev and _water(0,n)
				and _water(1,1) and _owners(id)==1,"A lleva %d aguas, B conserva 1"%n):return
		if n==5 or n==6:
			var quantities=_water_stacks(0).map(func(s):return s.quantity)
			if not _check(quantities==([5] if n==5 else [5,1]),"Pilas observadas "+str(quantities)):return
	var stacks=_water_stacks(0)
	if not _check(stacks.size()==3 and stacks[0].condition==100 and stacks[1].condition==100
			and stacks[2].condition==30 and stacks[2].item_ids==[ids.back()],
			"Botella deteriorada separada de ambas pilas sanas"):return

	var contested=_drop(100)
	ids.append(contested)
	if not await _until(func():return not _target(0,contested).is_empty() and not _target(1,contested).is_empty(),"Falta botella disputada"):return
	var stale=_target(1,contested).duplicate()
	stale.rev+=1
	var prior=views[1].me.inventory.rev
	var invalid=clients[1].request_action("loot",stale)
	if not await _until(func():return replies[1].has(invalid) and views[1].me.last_op==invalid,"Rechazo de revisión no confirmado"):return
	if not _check(not replies[1][invalid].ok and views[1].me.inventory.rev==prior and _water(1,1)
			and not _target(1,contested).is_empty(),"Revisión inválida no altera inventario ni suelo"):return
	var a=clients[0].request_action("loot",_target(0,contested))
	var b=clients[1].request_action("loot",_target(1,contested))
	clients[1].set_physics_process(false)
	await create_timer(0.16).timeout
	clients[1].set_physics_process(true)
	if not await _until(func():return (replies[0].has(a) and replies[1].has(b)
			and _target(0,contested).is_empty() and _target(1,contested).is_empty()),
			"Falta resolución de disputa"):return
	var won_a=replies[0][a].ok
	var loser=replies[1][b] if won_a else replies[0][a]
	var counts=[7+int(won_a),1+int(not won_a)]
	if not _check(won_a!=replies[1][b].ok and loser.text=="Ya se lo llevaron" and _owners(contested)==1
			and _water(0,counts[0]) and _water(1,counts[1]),"Un dueño bajo disputa con lectura de B retrasada 160 ms"):return
	var saved=[views[0].me.inventory.duplicate(true),views[1].me.inventory.duplicate(true)]
	for client in clients:client.leave()
	if not await _until(func():return host._users.is_empty(),"Servidor no tramitó ambas desconexiones"):return
	host.leave()
	if not await _start():return
	for i in 2:
		_check(views[i].me.inventory==saved[i] and _water(i,counts[i]),"Inventario exacto tras reinicio de "+str(i))
	_check(ids.all(func(id):return _owners(id)==1 and _target(0,id).is_empty() and _target(1,id).is_empty()),
		"Siete ejemplares sin pérdidas ni duplicaciones")
	_check(observed[0]>0 and observed[1]>0 and observed[2]>0,"Sin datos ajenos en "+str(observed)+" filas observadas")
	completed=true


func _run():
	host.save_dir="user://inventory-net-"+str(Time.get_ticks_usec())
	root.add_child(host)
	host.failed.connect(_fail)
	for i in clients.size():
		var c=clients[i]
		root.add_child(c)
		c.received.connect(_receive.bind(i))
		c.resolved.connect(_resolved.bind(i))
		c.failed.connect(_fail)
	await _exercise()
	if not completed:_fail("Prueba de red interrumpida")
	for client in clients:client.leave()
	host.leave()
	if failures.is_empty():
		for file in DirAccess.get_files_at(host.save_dir):
			DirAccess.remove_absolute(host.save_dir.path_join(file))
		DirAccess.remove_absolute(host.save_dir)
	else:
		print("Conservar caso sintético ",host.save_dir)
	print("Inventario ENet, fallos ",failures.size())
	quit(int(not failures.is_empty()))
