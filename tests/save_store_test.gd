extends SceneTree
## Fallos de archivos y coste de publicación real. No abre partidas del usuario.
const Store = preload("res://save_store.gd")
const Sim = preload("res://sim.gd")
const Net = preload("res://network.gd")
class Admission extends Net:
	var denied := []
	func _send(peer: int, bytes: PackedByteArray, _reliable: bool) -> void:
		if bytes==PackedByteArray([REJECT,2]):
			denied.append(peer)

	func login(peer: int, token: String):
		_pending[peer] = Time.get_ticks_msec()+1000
		_command(peer,PackedByteArray([LOGIN])+SESSION.to_ascii_buffer()+token.hex_decode())


var root_path = "user://store-test-"+str(Time.get_ticks_usec())
var errors := 0


func check(ok: bool, context: String):
	if not ok:
		errors+=1
		push_error(context)
	else:
		print("PASS ",context)


func _initialize():
	call_deferred("_run")


func _run():
	DirAccess.make_dir_recursive_absolute(root_path)
	for fault in ["truncate","missing","seal","schema","catalog","world","gear","duplicate","blocked"]:
		_case(fault)
	_limit()
	_cost()
	if not errors:
		DirAccess.remove_absolute(root_path)
	print("Almacenamiento, fallos ",errors)
	quit(int(errors>0))


func _case(fault):
	var folder = root_path.path_join(fault)
	DirAccess.make_dir_recursive_absolute(folder)
	var sim = Sim.new(0,0)
	var store = Store.new()
	store.open(folder)
	var id = sim.add("A")
	var key = "dummy".sha256_text()
	var people = {key:sim.save_character(id)}
	for i in 3:
		if not store.commit(sim.save_world(),people):
			check(false,store.error)
			return
	check(DirAccess.get_files_at(folder).size()==4 and store.generation==3,"Dos generaciones "+fault)
	var current = store._name(3)
	var previous = store._name(2)
	var backup = FileAccess.get_sha256(previous+".cut")
	var path = current+".cut"
	var seal = current+".commit"
	var data = store.read_latest()
	match fault:
		"truncate":
			store._write(path,PackedByteArray([1,2,3]))
		"missing":
			DirAccess.remove_absolute(path)
		"seal":
			DirAccess.remove_absolute(seal)
		"blocked":
			var blocked = folder.path_join("zc-write.tmp")
			DirAccess.make_dir_recursive_absolute(blocked)
			check(not store.commit(sim.save_world(),people) and store.generation==3 and not store.error.is_empty(),"Escritura imposible sin nueva generación")
			DirAccess.remove_absolute(blocked)
		_:
			match fault:
				"schema":data.format=9999
				"catalog":data.catalog=9999
				"world":data.world_id="otro"
				"gear":data.characters[key].guns.pistol.mag=99999
				"duplicate":data.characters["second".sha256_text()]=data.characters[key]
			var bytes=var_to_bytes(data)
			store._write(path,bytes)
			store._write(seal,store._digest(bytes))
	if fault!="blocked":
		var before=FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
		var host = Net.new()
		host.save_dir=folder
		check(host.serve(randi_range(35000,46000))==ERR_FILE_CORRUPT and not host._peer and not host.storage.error.is_empty(),"Bloquear apertura "+fault)
		host.free()
		var after=FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
		check(before==after and FileAccess.get_sha256(previous+".cut")==backup,"Sin sobrescritura "+fault)
	# Restauración manual en la copia de ensayo tras retirar ambas partes rotas.
	for file in [path,seal]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	var restore=Store.new().open(folder)
	check(restore.get("generation")==2 and restore.characters==people,"Generación anterior íntegra "+fault)
	_clean(folder)


func _limit():
	var host=Admission.new()
	host._game=Sim.new(0,0)
	var sample=Sim.new(0,0)
	var data=sample.save_character(sample.add("S"))
	for i in Sim.MAX_CHARACTERS-1:
		host._characters[str(i).sha256_text().sha256_text()]=data
	host.login(2,"A".sha256_text())
	host.login(3,"B".sha256_text())
	host.login(4,"0".sha256_text())
	check(host.denied==[3] and host._characters.size()==Sim.MAX_CHARACTERS and host._users.has(2) and host._users.has(4) and not host.storage_failed,"Admisión simultánea y reingreso al límite")
	host.free()


func _cost():
	var folder=root_path.path_join("cost")
	DirAccess.make_dir_recursive_absolute(folder)
	var sim=Sim.new(0,0)
	var people={}
	var store=Store.new()
	store.open(folder)
	for i in 16:
		var id=sim.add(str(i))
		var p=sim._players[id]
		for seq in range(1,33):
			sim.operation(id,{"op_id":seq,"action":"crouch","life_id":p.life_id,"rev":0,"item_id":""})
		people[str(i).sha256_text()]=sim.save_character(id)
	var samples=[]
	for n in 60:
		var started=Time.get_ticks_usec()
		if not store.commit(sim.save_world(),people.duplicate(true)):
			check(false,store.error)
			return
		samples.append(Time.get_ticks_usec()-started)
	samples.sort()
	print("Corte 16 jugadores x 32 acciones, 60 muestras µs p50/95/99/max ",[samples[29],samples[56],samples[59],samples[-1]]," bytes ",FileAccess.open(store._name(60)+".cut",FileAccess.READ).get_length())
	check(store.read_latest().characters==people,"Conservación de las 16 fichas")
	_clean(folder)


func _clean(folder):
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
