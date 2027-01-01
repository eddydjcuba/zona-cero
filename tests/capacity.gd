extends SceneTree
const Network=preload("res://network.gd")
class Meter extends Network:
	var samples = [[],[],[],[],[],[],[]]
	var total := 0
	var parts := 0

	func _send(id: int, data: PackedByteArray, reliable: bool) -> void:
		if data[0] == FRAME:
			total += data.size()
			parts += 1
		super(id, data, reliable)

	func _advance():
		total = 0
		parts = 0
		var started = Time.get_ticks_usec()
		super()
		if _tick % 2 or _users.size() != 16:
			return
		var elapsed = Time.get_ticks_usec()-started
		samples[0].append(elapsed)
		if _tick % 240 == 0 or elapsed > 15000:
			print("tick ",_tick," us ",elapsed)
		var state = _game.snapshot()
		var old = var_to_bytes(state).compress(FileAccess.COMPRESSION_ZSTD).size()
		var previous = ceili(float(old)/CHUNK)*16
		samples[1].append(old*16 + previous*15)
		samples[2].append(total)
		samples[3].append(previous)
		samples[4].append(parts)
		samples[5].append(OS.get_static_memory_usage())
		samples[6].append(_users.size())

	func report():
		var keys = ["step_us","old_bytes","new_bytes","old_parts","new_parts","memory","clients"]
		for i in keys.size():
			var s = samples[i]
			s.sort()
			if s.size():
				print(keys[i]," n/p50/p95/p99/max ",[s.size(),s[int(s.size()*.5)],s[int(s.size()*.95)],s[int(s.size()*.99)],s[-1]])

var server=Meter.new()
var clients=[]
var seen={}
var frames=0
var failures=[]
func _initialize():
	call_deferred("_test")
func _received(frame,id,slot):
	var humans=frame.roster
	if humans.size()==16 and humans.any(func(p):return p.id==id) and frame.players.any(func(p):return p.id==id and p.has("hp")):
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
	while Time.get_ticks_msec()-started<10500:
		await create_timer(.07).timeout
		for i in clients.size():
			clients[i].send_input({"dx":cos(i),"dy":sin(i),"angle":i*.3,"fire":true})
	server.report()
	print("ms ",Time.get_ticks_msec()-started)
	print("Sesiones simultáneas ",seen.size()," de 16. Estados recibidos ",frames,". Errores ",failures)
	for c in clients:c.leave()
	server.leave()
	for i in 16:DirAccess.remove_absolute(server.save_dir.path_join(str(i).sha256_text().sha256_text()+".dat"))
	DirAccess.remove_absolute(server.save_dir.path_join("mapa.dat"))
	DirAccess.remove_absolute(server.save_dir)
	quit(0 if failures.is_empty() and seen.size()==16 and server.samples[0].size() > 0 and frames>200 else 1)

