extends SceneTree
const Sim = preload("res://sim.gd")
const Bag = Sim.Inventory
const Store = preload("res://save_store.gd")
var failures := 0


func check(ok: bool, label: String):
	if not ok:
		failures+=1
		push_error(label)
	else:
		print("PASS ",label)


func bottle(index: int, state:=100) -> Dictionary:
	var item := Bag._synthetic("test","water",index)
	item.type="water"
	item.condition=state
	return item


func _initialize():
	var game = Sim.new(0,0)
	var id = game.add("Carga")
	var p = game._players[id]
	p.carried={}
	p.food=0
	p.med=0
	p.water=4
	Bag.migrate(p)
	check(Bag.add_all(p,[bottle(5)],2)=="" and Bag.view(p,2).slots[0].quantity==5,"Quinta completa pila")
	var before = p.duplicate(true)
	check(Bag.add_all(p,[bottle(6)],2,6899)=="Exceso de peso" and before==p,"Un gramo de exceso")
	check(Bag.add_all(p,[bottle(6)],2,6900)=="" and Bag.view(p,2).slots[1].quantity==1,"Sexta ocupa segundo hueco a 6900 g exactos")
	before=p.duplicate(true)
	check(Bag.add_all(p,[bottle(7),bottle(8,30)],2)=="Inventario lleno" and before==p,"Lote rechazado entero")
	check(Bag.add_all(p,[bottle(7),bottle(7)],2)!="" and before==p,"Unidad repetida en lote")
	check(Bag.add(p,bottle(8,30))=="" and Bag.view(p).slots[2].condition==30,"Botella deteriorada separada")
	p.carried.water=p.carried.water.slice(5)
	Bag.recount(p)
	check(Bag.add(p,bottle(9))=="" and Bag.view(p).slots[0].is_empty() and Bag.view(p).slots[1].quantity==2,"Prioridad sobre hueco anterior")
	var legacy=game.save_character(id)
	legacy.erase("bag_rev")
	legacy.carried={}
	legacy.food=5
	legacy.med=5
	legacy.water=5
	legacy.armor=100
	legacy.primary="rifle"
	legacy.weapon="rifle"
	legacy.guns.rifle={"mag":4,"reserve":0}
	var key="prueba".sha256_text()
	var folder="user://bag-"+Crypto.new().generate_random_bytes(12).hex_encode()
	DirAccess.make_dir_absolute(folder)
	var store=Store.new()
	store.open(folder)
	var bytes=var_to_bytes({"format":1,"protocol":5,"catalog":1,"mode":"survival","world_id":"arena",
		"generation":1,"world":game.save_world(),"characters":{key:legacy}})
	var path=store._name(1)
	store._write(path+".cut",bytes)
	store._write(path+".commit",store._digest(bytes))
	var migrated=store.open(folder)
	check(migrated.get("generation")==2 and FileAccess.get_file_as_bytes(path+".cut")==bytes,"Formato 1 conservado y migrado "+store.error)
	if not migrated.is_empty():
		check(game.load_character(id,migrated.characters[key]) and Bag.view(p).mass_g==17700,"17 700 g con chaleco, rifle y pistola")
		check(Bag.add(p,bottle(10))=="Descarga el excedente","Recogida bloqueada")
		for op in range(1,5):
			var result=game.operation(id,{"life_id":p.life_id,"op_id":op,"action":"unload","item_id":"","rev":0})
			check(result.ok==(op<4),"Descarga "+str(op))
		check(Bag.view(p).mass_g==14700 and p.water==2 and game.save_world().drops.size()==3,"14 700 g tras descargar")
		check(store.commit(game.save_world(),{key:game.save_character(id)}),"Guardar "+store.error)
		var restart=Store.new().open(folder)
		check(restart.get("generation")==3 and restart.characters[key]==game.save_character(id) and restart.world.drops.size()==3,"Reinicio con mismas unidades")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Bolsa, fallos ",failures)
	quit(int(failures>0))
