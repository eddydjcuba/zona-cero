extends SceneTree
## Cada caso usa un hijo de Godot y una carpeta sintética nueva.
const Net = preload("res://network.gd")
const Store = preload("res://save_store.gd")
const Sim = preload("res://sim.gd")
const POINTS = ["before","half","sealed_temp","published_data","published_seal","before_reply","after_reply","disk_full"]
const TARGET = "extra-0123456789abcdef0123456789abcdef"
var failures := 0
var symptoms := []
var responses := []


class Interrupted extends Store:
	var stage := ""
	var marker := ""

	func stop_at(point: String):
		if stage != point:
			return
		var file := FileAccess.open(marker,FileAccess.WRITE)
		file.store_string(point)
		file.close()
		# No ejecutar leave ni _exit_tree, el padre interrumpe solo este hijo.
		OS.delay_msec(15000)

	func _write(path: String, bytes: PackedByteArray) -> bool:
		if stage in ["half","disk_full"] and path.ends_with("write.tmp"):
			var file := FileAccess.open(path,FileAccess.WRITE)
			file.store_buffer(bytes.slice(0,bytes.size()/2))
			file.flush()
			file.close()
			stop_at("half")
			return _fail("Disco lleno simulado.")
		var ok := super(path,bytes)
		if ok and path.ends_with("seal.tmp"):
			stop_at("sealed_temp")
		return ok

	func _publish(temp: String, path: String) -> bool:
		var ok := super(temp,path)
		if ok:
			stop_at("published_data" if path.ends_with(".cut") else "published_seal")
		return ok


class Server extends Net:
	func _send(peer: int, data: PackedByteArray, reliable: bool) -> void:
		if data[0] == RESULT:
			storage.stop_at("before_reply")
		super(peer,data,reliable)


func _initialize():
	call_deferred("_run")


func _run():
	var args = OS.get_cmdline_user_args()
	if args.size()==3 and args[0]=="--case" and args[1] in POINTS:
		await _child(args[1],args[2])
		quit(1)
		return
	var folder = ProjectSettings.globalize_path("user://recovery-"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(folder)
	for point in POINTS:
		await _case(point,folder.path_join(point))
	print("Recuperación ",POINTS.size()," procesos. Fallos ",failures)
	if failures==0:
		DirAccess.remove_absolute(folder)
	else:
		print("Conservar ",folder)
	quit(int(failures>0))


func _child(point: String, folder: String):
	var host = Server.new()
	var disk = Interrupted.new()
	disk.marker=folder+".ready"
	host.storage=disk
	host.save_dir=folder
	root.add_child(host)
	var port=randi_range(35000,46000)
	if host.serve(port)!=OK:return
	host._game=Sim.new(0,0)
	var pair=[Net.new(),Net.new()]
	for i in 2:
		var client=pair[i]
		root.add_child(client)
		client.failed.connect(func(reason):symptoms.append(reason))
		client.resolved.connect(func(_action,reply):responses.append(reply))
		if client.join_server("127.0.0.1",str(i),str(i).sha256_text(),port)!=OK:return
	while pair[0]._life.is_empty() or pair[1]._life.is_empty():
		await physics_frame
	var item={"item_id":TARGET,"spawn_id":"","def_id":"water","type":"water","rev":1,
		"x":63.5,"y":65.0,"ready":0.0,"expires":host._game._clock+30.0}
	host._game._items.append(item)
	for actor in host._game._players.values():
		actor.x=63.0
		actor.y=65.0
	if not host.flush():return
	disk.stage=point
	disk.stop_at("before")
	pair[0].request_action("loot",item)
	if point=="disk_full":
		while symptoms.size()<2:
			await physics_frame
		if host.storage_failed and responses.is_empty() and symptoms.all(func(t):return t.contains("Guardado")):
			disk.stop_at(point)
		return
	while responses.is_empty():
		await physics_frame
	if responses[0].ok:disk.stop_at("after_reply")


func _case(point: String, folder: String):
	var args=["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/recovery.gd","--","--case",point,folder]
	var pid=OS.create_process(OS.get_executable_path(),args)
	var marker=folder+".ready"
	var deadline=Time.get_ticks_msec()+10000
	while pid>0 and OS.is_process_running(pid) and not FileAccess.file_exists(marker) and Time.get_ticks_msec()<deadline:
		await process_frame
	if pid>0 and OS.is_process_running(pid):
		OS.kill(pid)
		while OS.is_process_running(pid):
			await process_frame
	if not FileAccess.file_exists(marker) or FileAccess.get_file_as_string(marker)!=point:
		failures+=1
		push_error("No alcanzó "+point)
		return
	var storage=Store.new()
	var cut=storage.open(folder)
	if cut.is_empty() or cut.characters.size()!=2:
		failures+=1
		push_error(point+" "+storage.error)
		return
	var a=cut.characters["0".sha256_text().sha256_text()]
	var b=cut.characters["1".sha256_text().sha256_text()]
	var ground=cut.world.drops.filter(func(row):return row.item_id==TARGET).size()
	var expect=int(point in ["published_data","published_seal","before_reply","after_reply"])
	var held=a.carried.get("water",[]).filter(func(it):return it.item_id==TARGET).size()
	var ok=ground==1-expect and held==expect and a.water==1+expect and b.water==1 and a.last_op==expect
	if expect:
		var sim=Sim.new(0,0)
		var id=sim.add("A")
		ok=ok and sim.load_world(cut.world) and sim.load_character(id,a)
		var replay=sim.operation(id,{"life_id":a.life_id,"op_id":1,"action":"loot","item_id":TARGET,"rev":1})
		ok=ok and replay.ok and sim._players[id].water==2 and sim._events.is_empty()
	print("PASS " if ok else "FAIL ",point," gen=",cut.generation," A/B/suelo=",[a.water,b.water,ground]," IDs A/suelo=",[held,ground])
	if not ok:
		failures+=1
		return
	DirAccess.remove_absolute(marker)
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
