extends SceneTree
## Cortes sintéticos en memoria. El mundo real y las fichas del usuario no se abren.
const Sim = preload("res://sim.gd")
var validator = Sim.new(0,0)
var checks := 0
var failures := 0
var alice := "alpha".sha256_text()
var bob := "bravo".sha256_text()
var world_data: Dictionary
var players: Dictionary


func _initialize():
	call_deferred("_run")


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label + " " + validator.load_error)


func reject(world: Dictionary, people: Dictionary, label: String):
	check(not validator.validate_cut(world,people) and not validator.load_error.is_empty(),label)


func _run():
	var game = Sim.new(0,0)
	var a = game._players[game.add("A")]
	var b = game._players[game.add("B")]
	var gun = game.snapshot().loot.filter(func(it): return it.spawn_id == "start-west")[0]
	var request = {"life_id":a.life_id,"op_id":1,"action":"loot","item_id":gun.item_id,"rev":gun.rev}
	check(game.operation(a.id,request).ok,"Recoger el fusil inicial")
	game._drop(b,"water",Vector2.ZERO)
	b.water -= 1
	world_data = game.save_world()
	players = {alice:game.save_character(a.id),bob:game.save_character(b.id)}
	var before = var_to_bytes([world_data,players])
	var baseline = validator.save_world()
	check(validator.validate_cut(world_data,players),"Corte nativo con dos dueños y una recogida")
	check(validator.validate_cut(world_data,{}) and validator._players.is_empty(),"La validación no crea jugadores")
	_world_errors()
	_character_errors()
	_cross_checks()
	check(var_to_bytes([world_data,players]) == before and validator.save_world() == baseline,"No mutar el corte de entrada ni el mundo al validar")
	check(validator.validate_cut(world_data,players) and validator.load_error.is_empty(),"Reutilizar tras fallos sin arrastrar errores")
	_legacy()
	_measure()
	print("Validación de cortes ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures > 0))


func _world_errors():
	for version in [1,3,2.0,"2",false,{}]:
		var invalid = world_data.duplicate(true)
		invalid.version = version
		reject(invalid,players,"Versión de mundo inválida")
	var bad = world_data.duplicate(true)
	bad.depleted[0].wait = NAN
	reject(bad,players,"Reposición no finita")
	bad = world_data.duplicate(true)
	bad.depleted.append(bad.depleted[0])
	reject(bad,players,"Punto agotado repetido")
	bad = world_data.duplicate(true)
	bad.generations.erase("start-west")
	reject(bad,players,"Falta un punto")
	bad = world_data.duplicate(true)
	bad.drops[0].erase("rev")
	reject(bad,players,"Corte nativo sin revisión")
	bad = world_data.duplicate(true)
	bad.drops.append(bad.drops[0])
	reject(bad,players,"Duplicado en suelo")
	bad = world_data.duplicate(true)
	bad.drops.resize(4097)
	reject(bad,players,"Exceso de objetos soltados")
	for field in ["rev","item_id","spawn_id","def_id","x","expires"]:
		for value in [null, [], {}, -1, INF]:
			bad = world_data.duplicate(true)
			bad.drops[0][field] = value
			reject(bad,players,"Dato de suelo inválido " + field)


func _character_errors():
	var invalid = players.duplicate(true)
	invalid[alice].version = 999
	reject(world_data,invalid,"Ficha de otra versión")
	invalid = players.duplicate(true)
	invalid[alice].erase("life_id")
	reject(world_data,invalid,"Falta vida")
	invalid = players.duplicate(true)
	invalid[alice].guns.rifle.reserve = Sim.RESERVE_LIMIT + 1
	reject(world_data,invalid,"Reserva excesiva")
	invalid = players.duplicate(true)
	invalid[alice].guns.rifle.mag = 0.5
	reject(world_data,invalid,"Cartucho fraccionado")
	invalid = players.duplicate(true)
	invalid[alice].guns.pistol.injected = {}
	reject(world_data,invalid,"Atributo de arma desconocido")
	invalid = players.duplicate(true)
	invalid[alice].carried.rifle[0].rev = 0
	reject(world_data,invalid,"Revisión inválida en mochila")
	invalid = players.duplicate(true)
	invalid[alice].carried.rifle[0].def_id = "shotgun"
	reject(world_data,invalid,"Definición incoherente")
	var cases = {
		"x":[INF,-1.0,{},false],"y":[999.0],"angle":[NAN,777.0],
		"med":[-1,6,1.5],"food":[-1,"3"],"water":[6,true],"armor":[-1,110],
		"hp":[0.0,101.0,100],"stamina":[INF,-0.1],"thirst":[-1.0],"hunger":[110.0],
		"shield":[-1.0,5.0],"reload":[99.0],"cooldown":[-0.1],"use_delay":[2.0],
		"kills":[-1,0.5],"time":[-0.1,INF],"alive":[false,1],"exhausted":[1],
		"weapon":["shotgun",null],"primary":[null,17],"guns":[[],null],"carried":[[]],
		"life_id":["","-"+"a".repeat(31)],"stance":["invalid"],"operations":[[],null],"last_op":[2,-1],
	}
	for field in cases:
		for value in cases[field]:
			invalid = players.duplicate(true)
			invalid[alice][field] = value
			reject(world_data,invalid,"Ficha inválida " + field)
	var id = validator.add("Control")
	var before = validator.save_character(id)
	check(not validator.load_character(id,invalid[alice]) and validator.save_character(id) == before,"No aplicar parcialmente una ficha inválida")
	validator.remove(id)


func _cross_checks():
	reject(world_data,{"alias":players[bob]},"Clave de servidor inválida")
	var invalid = players.duplicate(true)
	invalid[bob].life_id = invalid[alice].life_id
	reject(world_data,invalid,"Vida repetida")
	invalid = players.duplicate(true)
	invalid[bob].primary = "rifle"
	invalid[bob].guns.rifle = invalid[alice].guns.rifle.duplicate()
	invalid[bob].carried.rifle = invalid[alice].carried.rifle.duplicate(true)
	reject(world_data,invalid,"Mismo ejemplar en dos fichas")
	invalid[bob].carried.rifle[0].rev += 1
	reject(world_data,invalid,"Cambiar la revisión no permite dos dueños")
	invalid = players.duplicate(true)
	var drop = world_data.drops[0]
	invalid[alice].carried.water = [{"item_id":drop.item_id,"spawn_id":"","def_id":"water","rev":drop.rev}]
	reject(world_data,invalid,"Mismo ejemplar en suelo y mochila")
	invalid = players.duplicate(true)
	invalid[alice].carried.rifle[0].item_id = "start-west:1"
	reject(world_data,invalid,"Generación futura en mochila")
	invalid = players.duplicate(true)
	var replay = invalid[alice].operations[1].duplicate(true)
	replay.request.life_id = invalid[bob].life_id
	replay.result.life_id = invalid[bob].life_id
	invalid[bob].operations[1] = replay
	invalid[bob].last_op = 1
	reject(world_data,invalid,"Dos confirmaciones de una revisión")
	replay.result.ok = false
	replay.result.text = "Ya se lo llevaron"
	check(validator.validate_cut(world_data,invalid),"Un ganador y un rechazo pueden referirse al mismo objeto")
	invalid = players.duplicate(true)
	invalid[alice].operations[1].request.rev = 2
	reject(world_data,invalid,"Revisión actual anterior al último éxito")
	invalid = players.duplicate(true)
	invalid[alice].operations[1].result.op_id = 2
	reject(world_data,invalid,"Respuesta de otra operación")
	invalid = players.duplicate(true)
	invalid[alice].operations[1].request.item_id = "inexistente:1"
	reject(world_data,invalid,"Éxito sin punto de origen")
	invalid = players.duplicate(true)
	invalid[alice].operations[1].result.text = "x".repeat(300)
	reject(world_data,invalid,"Respuesta de tamaño excesivo")
	var many = {}
	for i in Sim.MAX_CHARACTERS + 1:
		many[i] = {}
	reject(world_data,many,"Límite de fichas")


func _legacy():
	var old = {"version":1,"depleted":[],"drops":[]}
	for mag in [0,4,0]:
		old.drops.append({"type":"rifle","x":63.0,"y":65.0,"expires":13.1,"gun":{"mag":mag,"reserve":0}})
	check(validator.load_world(old),"Mapa v1 migrable")
	var first = validator.save_world()
	check(first.drops[0].item_id != first.drops[2].item_id,"Dos copias idénticas reciben identidades distintas")
	old.drops.push_front(old.drops.pop_back())
	validator.step(0.3)
	check(validator.load_world(old),"Migración repetida con otro orden y reloj")
	var second = validator.save_world()
	var original = {}
	var current = {}
	for it in first.drops:
		original[it.item_id] = it.gun.mag
	for it in second.drops:
		current[it.item_id] = it.gun.mag
	check(original == current and original.size() == 3,"Reintentar la migración conserva IDs y munición")
	check(validator.validate_cut(second,{}),"Mapa migrado aceptado como corte nativo")
	var v2 = world_data.duplicate(true)
	v2.drops[0].erase("rev")
	check(validator.load_world(v2) and validator.save_world().drops[0].rev == 1,"Mapa anterior a las revisiones")
	var data = players[alice].duplicate(true)
	for field in ["life_id","operations","last_op","stance","bag_rev"]:
		data.erase(field)
	for field in Sim.Inventory.KINDS:
		data.carried.erase(field)
	data.carried.rifle[0].erase("rev")
	var id = validator.add("Anterior")
	check(validator.load_character(id,data),"Ficha sin vida ni revisión previa")
	var native = validator.save_character(id)
	check(native.carried.rifle[0].rev == 1 and validator.validate_cut(world_data,{alice:native}),"Migrar a ficha nativa sin perder objeto")
	validator.remove(id)


func _measure():
	var people = {}
	for i in 16:
		var sample = players[bob].duplicate(true)
		sample.life_id = str(i).sha256_text().left(32)
		sample.carried.clear()
		Sim.Inventory.migrate(sample)
		people[str(i).sha256_text()] = sample
	for count in [0,Sim.OP_HISTORY]:
		for sample in people.values():
			for n in range(1,count+1):
				sample.last_op = n
				var request = {"action":"crouch","life_id":sample.life_id,"op_id":n,"item_id":"","rev":0}
				var result = {"life_id":sample.life_id,"op_id":n,"ok":true,"text":""}
				sample.operations[n] = {"request":request,"result":result}
		var times = []
		for i in 100:
			var start = Time.get_ticks_usec()
			if not validator.validate_cut(world_data,people):
				check(false,"Muestra de 16 fichas inválida")
				return
			times.append(Time.get_ticks_usec()-start)
		times.sort()
		print("16 fichas, historial ",count,", 100 validaciones, µs p50/p95/p99/max ",[times[49],times[94],times[98],times[99]])
