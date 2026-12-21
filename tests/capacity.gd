extends SceneTree
const Network=preload("res://network.gd")
var server=Network.new()
var clients=[]
var seen={}
var frames=0
var failures=[]
func _initialize():
	call_deferred("_test")
func _received(frame,id,slot):
	var humans=frame.players.filter(func(p):return not p.bot)
	if humans.size()==16:
		seen[slot]=id
		frames+=1
func _test():
	var port=randi_range(37000,46000)
	root.add_child(server)
	server.save_dir="user://capacity-"+str(Time.get_ticks_usec())
	if server.serve(port)!=OK:
		quit(1)
		return
	for i in 16:
		var c=Network.new()
		root.add_child(c)
		clients.append(c)
		c.received.connect(_received.bind(i))
		c.failed.connect(func(msg):failures.append(msg))
		if c.join_server("127.0.0.1","Jugador %d"%i,str(i).sha256_text(),port)!=OK:
			failures.append("Conexión %d"%i)
	var started=Time.get_ticks_msec()
	while Time.get_ticks_msec()-started<3500:
		await create_timer(.07).timeout
		for i in clients.size():
			clients[i].send_input({"dx":cos(i),"dy":sin(i),"angle":i*.3,"fire":true})
	print("Sesiones simultáneas ",seen.size()," de 16. Estados recibidos ",frames,". Errores ",failures)
	for c in clients:c.leave()
	server.leave()
	for i in 16:DirAccess.remove_absolute(server.save_dir.path_join(str(i).sha256_text().sha256_text()+".dat"))
	DirAccess.remove_absolute(server.save_dir.path_join("mapa.dat"))
	DirAccess.remove_absolute(server.save_dir)
	quit(0 if failures.is_empty() and seen.size()==16 and frames>200 else 1)

