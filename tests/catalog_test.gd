extends SceneTree
## ZC-02 SIM/DATOS: old effective values, invalid content, legacy saves.
const Catalog=preload("res://item_catalog.gd")
const Texts=preload("res://item_text_es.gd")
const Art=preload("res://item_presentation.gd")
const Sim=preload("res://sim.gd")
var checks:=0
var failures:=0

func _check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():call_deferred("_run")

func _run():
	var expected={
		"ammo":["Munición","ammunition",true,1],
		"armor":["Chaleco","equipment",true,1],
		"food":["Comida","consumable",true,5],
		"med":["Botiquín","consumable",true,5],
		"pistol":["Pistola","weapon",false,1],
		"rifle":["Fusil","weapon",true,1],
		"shotgun":["Escopeta","weapon",true,1],
		"water":["Agua","consumable",true,5],
	}
	_check(Catalog.DEFINITIONS.size()==8 and Art.ITEMS.size()==8 and Texts.NAMES.size()==8,"ocho IDs exactos")
	_check(Catalog.validate_entries(Catalog.DEFINITIONS).is_empty(),"reglas válidas")
	_check(Art.validate(Catalog.DEFINITIONS,Art.ITEMS).is_empty(),"presentación y archivos existentes")
	for id in expected:
		var rule=Catalog.definition(id)
		var art=Art.item(id)
		var row=expected[id]
		_check(Texts.NAMES[id]==row[0] and rule.family==row[1] and rule.ground==row[2] and rule.max_stack==row[3],"matriz "+id)
		_check(rule.mass_g>=0 and not rule.slots.is_empty() and not rule.actions.is_empty() and art.scale==1.0,"metadatos "+id)
		_check(art.sound=="loot" and (art.get("fire_sound",id)==id if rule.family=="weapon" else not art.has("fire_sound")),"sonido "+id)
	_check(Catalog.GROUND_ORDER.size()==7 and not Catalog.GROUND_ORDER.has("pistol"),"pistola no aparece en suelo")
	_check(Art.item("pistol").ground_model.is_empty() and not ResourceLoader.exists("res://models/drop_pistol.glb"),"sin modelo de pistola en suelo")
	_check(Sim.weapons=={"pistol":{"capacity":12,"damage":26,"range":25,"delay":0.29,"reload":1.35},
		"rifle":{"capacity":30,"damage":22,"range":36,"delay":0.10,"reload":1.9},
		"shotgun":{"capacity":6,"damage":72,"range":13,"delay":0.76,"reload":2.2}},"munición, daño, alcance y recarga de alfa")
	_check(Sim.CONSUMABLES=={"med":["hp",45],"water":["thirst",55],"food":["hunger",50]},"curación y consumo de alfa")
	_alpha_actions()
	var game=Sim.new(0,0)
	var ground={}
	for it in game.world.loot:ground[it.type]=true
	_check(ground.size()==7 and ground.keys().all(func(id):return Catalog.is_ground(id)),"mundo usa siete tipos conocidos")
	_check(Catalog.validate_ground_ids(ground.keys()).is_empty(),"referencias de suelo válidas")
	_check(Catalog.validate_ground_ids(["desconocido"])==["def_id de suelo desconocido: desconocido"],"ID desconocido identificable")
	_check(not Catalog.validate_ground_ids(["pistol"]).is_empty(),"pistola no se valida como objeto de suelo")
	var player_id=game.add("Guardado")
	var player=game._players[player_id]
	game._equip(player,"rifle")
	player.food=3
	player.water=4
	player.med=2
	player.hp=55.0
	game._items[0].ready=game._clock+10.0
	game._drop(player,"rifle",Vector2(1,0))
	Sim.Inventory.migrate(player)
	var old_character=game.save_character(player_id)
	var old_world=game.save_world()
	var restored=Sim.new(0,0)
	var restored_id=restored.add("Guardado")
	restored.load_character(restored_id,old_character)
	restored.load_world(old_world)
	_check(restored.save_character(restored_id)==old_character,"guardado de personaje anterior se conserva")
	_check(restored.save_world()==old_world,"guardado de mundo anterior se conserva")
	var before=restored.save_world()
	var unknown=old_world.duplicate(true)
	unknown.drops.append({"type":"desconocido","x":50.0,"y":50.0,"expires":20.0})
	restored.load_world(unknown)
	_check(restored.save_world()==before and Catalog.definition("desconocido").is_empty(),"ID desconocido rechazado sin mutar partida")
	var malformed=old_world.duplicate(true)
	malformed.drops.append({"type":7,"x":50.0,"y":50.0,"expires":20.0})
	restored.load_world(malformed)
	_check(restored.save_world()==before and Catalog.definition(7).is_empty(),"tipo numérico rechazado sin mutar partida")
	var duplicate=Catalog.DEFINITIONS.duplicate(true)
	duplicate.append(duplicate[0].duplicate(true))
	_check(not Catalog.validate_entries(duplicate).is_empty(),"ID repetido rechazado")
	for bad_field in ["family","mass_g","max_stack"]:
		var broken=Catalog.DEFINITIONS.duplicate(true)
		broken[0][bad_field]={"family":"imposible","mass_g":-1,"max_stack":0}[bad_field]
		_check(not Catalog.validate_entries(broken).is_empty(),"campo inválido "+bad_field)
	var missing=Art.ITEMS.duplicate(true)
	missing["water"].ground_model="res://models/no_existe.glb"
	_check(Art.validate(Catalog.DEFINITIONS,missing).any(func(error):return error.contains("modelo ausente: water/ground_model")),"modelo ausente identificable")
	var bad_icon=Art.ITEMS.duplicate(true)
	bad_icon["water"].icon=Art.ICON_COUNT
	_check(Art.validate(Catalog.DEFINITIONS,bad_icon).any(func(error):return error.contains("icono ausente: water")),"icono fuera del atlas rechazado")
	_check(restored.save_world()==before,"validación de arte no muta partida")
	print("Catálogo: ",checks," comprobaciones, ",failures," fallos.")
	quit(1 if failures else 0)

func _alpha_actions():
	var starting=Sim.new(0,0)
	var initial=starting._players[starting.add("Inicial")]
	_check(initial.weapon=="pistol" and initial.guns.pistol=={"mag":12,"reserve":36},"pistola inicial")
	for id in Catalog.GROUND_ORDER:
		var game=Sim.new(0,0)
		var p=game._players[game.add("Objeto")]
		game._items=[{"x":p.x+0.5,"y":p.y,"type":id,"ready":0.0}]
		if id in ["food","water","med"]:
			p[Catalog.CONSUMABLES[id][0]]=40.0
		game._loot(p)
		match id:
			"ammo":_check(p.guns.pistol.reserve==60,"munición añade dos cargadores")
			"armor":_check(p.armor==100,"chaleco mantiene protección")
			"rifle":_check(p.primary==id and p.guns[id]=={"mag":30,"reserve":60},"fusil mantiene carga")
			"shotgun":_check(p.primary==id and p.guns[id]=={"mag":6,"reserve":12},"escopeta mantiene carga")
			_:
				_check(p[id]==2,"recogida de "+id)
				game._perform(p,id)
				_check(p[id]==1 and p[Catalog.CONSUMABLES[id][0]]==40.0+Catalog.CONSUMABLES[id][1],"uso de "+id)
