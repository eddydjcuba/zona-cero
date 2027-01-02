extends SceneTree
## Dos clientes ENet. Congelar solo el reloj del host permite ordenar ambas
## llegadas antes del mismo paso, sin depender del orden de sockets de Windows.
const Net = preload("res://network.gd")

class Client extends Net:
	var lose := false
	var view := {}
	var results := []
	var replies := []
	func _read_result(packet: PackedByteArray) -> void:
		replies.append(bytes_to_var(packet.slice(1)))
		if lose:
			lose = false
			return
		super(packet)

var host = Net.new()
var clients = [Client.new(),Client.new()]
var failures := 0
var wins := [0,0]
var commit_us := []
var ack_us := []
var port := randi_range(35000,46000)


func _initialize():
	call_deferred("_run")


func fail(label):
	failures += 1
	push_error(label)


func until(condition: Callable, label: String) -> bool:
	var deadline = Time.get_ticks_msec()+3000
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			fail(label)
			return false
		await physics_frame
		if not host.is_physics_processing():
			host._physics_process(0.0)
	return true


func _run():
	host.save_dir="user://claims-"+str(Time.get_ticks_usec())
	root.add_child(host)
	if host.serve(port) != OK:
		quit(1)
		return
	for actor in host._game._players.values():
		if actor.bot:
			host._game.remove(actor.id)
	for i in 2:
		var c=clients[i]
		root.add_child(c)
		c.received.connect(func(snapshot,id):
			c.view=snapshot
			c.view.me=snapshot.players.filter(func(p):return p.id==id)[0])
		c.resolved.connect(func(action,result): c.results.append(result))
		c.failed.connect(fail)
		c.join_server("127.0.0.1",str(i),str(i).sha256_text(),port)
	await exercise()
	for c in clients:
		c.leave()
	host.leave()
	for name in DirAccess.get_files_at(host.save_dir):
		DirAccess.remove_absolute(host.save_dir.path_join(name))
	DirAccess.remove_absolute(host.save_dir)
	print("Disputas ganadas A/B ",wins," fallos ",failures)
	quit(0 if failures==0 and wins==[50,50] else 1)


func water_drop(game, x: float) -> Dictionary:
	var item={"x":x,"y":65.0,"type":"water","ready":game._clock,"expires":game._clock+game.DROP_SECONDS}
	game._identify(item)
	game._items.append(item)
	return item


func bottles(frame, ids: Array) -> Array:
	return frame.loot.filter(func(it):return it.item_id in ids)


func exercise():
	if not await until(func():return clients.all(func(c):return c.view.has("me")),"Conexiones"):return
	var game=host._game
	var actors=clients.map(func(c):return game._players[c.view.me.id])
	var a=clients[0]
	var b=clients[1]
	host.set_physics_process(false)
	for actor in actors:
		actor.x=63.0
		actor.y=65.0
	print("ronda,primero,ganador,agua_A,agua_B,agua_suelo,avisos_A,avisos_B")
	var neighbor := {}
	for n in 100:
		var first=n%2
		for actor in actors:
			actor.water=1
			actor.carried.clear()
			game.Inventory.migrate(actor)
		game._events.clear()
		if not neighbor.is_empty():
			game._items.erase(neighbor)
		var objective = water_drop(game,63.5)
		neighbor = water_drop(game,63.2)
		var ids = [objective.item_id,neighbor.item_id]
		host._advance()
		host._advance()
		if not await until(func():return clients.all(func(c):return bottles(c.view,ids).size()==2),"Dos botellas"):return
		for i in 2:
			var c=clients[(first+i)%2]
			c.request_action("loot",bottles(c.view,[objective.item_id])[0])
			if not await until(func():return host._orders.size()==i+1,"Llegada de ambas acciones"):return
		var started = Time.get_ticks_usec()
		host._advance()
		commit_us.append(Time.get_ticks_usec()-started)
		host._advance()
		if not await until(func():return clients.all(func(c):return c.results.size()==n+1 and bottles(c.view,ids).size()==1),"Resultado y estado"):return
		ack_us.append(Time.get_ticks_usec()-started)
		if not clients[first].results[n].ok or clients[1-first].results[n].text!="Ya se lo llevaron":
			fail("Orden o motivo de rechazo")
			return
		wins[first]+=1
		var notices=[]
		for i in 2:
			var frame=clients[i].view
			notices.append(frame.events.filter(func(e):return e.type=="message").size())
			if frame.me.water != actors[i].water or frame.me.water != 1+int(i==first) or notices[i]!=int(i==first):
				fail("Estado o aviso privado")
			var remaining = bottles(frame,ids)
			if remaining[0].item_id != neighbor.item_id or frame.me.water+clients[1-i].view.me.water+remaining.size()!=4:
				fail("Se sustituyó la botella o cambió el total")
		print("%d,%d,%d,%d,%d,1,%d,%d"%[n+1,first,first,actors[0].water,actors[1].water,notices[0],notices[1]])
	commit_us.sort()
	ack_us.sort()
	print("Dos resultados y cuadro recibidos µs p50/p95/p99/máx ",[ack_us[49],ack_us[94],ack_us[98],ack_us[99]])
	print("Cola 2 órdenes/paso, 100 pasos con captura µs p50/p95/p99/máx ",[commit_us[49],commit_us[94],commit_us[98],commit_us[99]])
	# Descartar una respuesta real y dejar que el cliente reenvíe la misma intención.
	host.set_physics_process(true)
	a.lose=true
	a.request_action("loot",bottles(a.view,[neighbor.item_id])[0])
	if not await until(func():return a.results.size()==101 and bottles(a.view,[neighbor.item_id]).is_empty(),"Reintento automático"):return
	if a.replies[-1]!=a.replies[-2] or not a.results[-1].ok or actors[0].water!=2 or game._events.size()!=2:
		fail("Se duplicó el efecto o el aviso")
	print("PASS pérdida de respuesta y reintento")
	var life=a.view.me.life_id
	var op=a.view.me.last_op
	a.leave()
	if not await until(func():return host._users.size()==1,"Salida normal"):return
	a.view={}
	a.join_server("127.0.0.1","0","0".sha256_text(),port)
	if not await until(func():return a.view.has("me"),"Reconexión"):return
	if a.view.me.life_id!=life or a.view.me.last_op!=op or a.view.me.water!=2:
		fail("Vida, contador o inventario tras reconexión")
	host.set_physics_process(false)
	var actor=game._players[a.view.me.id]
	actor.guns.pistol.mag=8
	a.request_action("crouch")
	a.request_action("reload")
	if not await until(func():return host._orders.size()==2,"Dos acciones fiables"):return
	host._advance()
	host._advance()
	if not await until(func():return a.results.size()==103 and a.view.me.last_op==op+2,"Dos resultados del mismo paso"):return
	if a.view.me.stance!="crouched" or a.view.me.reload<=0 or not a.results[-1].ok or not a.results[-2].ok:
		fail("Se perdió la segunda acción")
	print("PASS reconexión y dos acciones distintas en un paso")
	# Un impacto letal y la solicitud llegan antes del mismo paso.
	var shooter=game._players[b.view.me.id]
	shooter.x=63.0
	shooter.y=65.0
	actor.x=64.0
	actor.y=65.0
	actor.hp=1.0
	actor.shield=0.0
	var target=water_drop(game,64.3)
	var target_id=target.item_id
	a.request_action("loot",target)
	b.send_input({"fire":true,"angle":0.0})
	if not await until(func():return host._orders.size()==1 and host._users.values().any(func(u):return u.input.get("fire",false)),"Disparo y recogida"):return
	host._advance()
	if not await until(func():return a.results.size()==104,"Rechazo por muerte"):return
	if actor.alive or a.results[-1].ok or target not in game._items or target.item_id!=target_id or target.ready>game._clock:
		fail("Daño letal debe impedir la recogida")
		return
	print("PASS prioridad letal")
	a.request_action("respawn")
	if not await until(func():return host._orders.size()==1,"Acción pendiente al cerrar"):return
	a.leave()
	if not await until(func():return host._users.size()==1 and host._orders.is_empty(),"Cierre descarta la cola"):return
	if not a._waiting.is_empty():
		fail("Se mantuvo el reintento al cerrar")
