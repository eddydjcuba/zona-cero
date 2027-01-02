extends RefCounted
## Stable, server-safe item rules. Masa en gramos. Una casilla por pila o pieza de equipo.

const GROUND_ORDER = ["med", "rifle", "shotgun", "ammo", "water", "armor", "food"]
const DEFINITIONS = [
	{"def_id":"ammo", "family":"ammunition", "actions":["loot"], "unit":"box", "max_stack":1, "mass_g":300, "slots":["bag"], "ground":true},
	{"def_id":"armor", "family":"equipment", "actions":["loot","equip"], "unit":"piece", "max_stack":1, "mass_g":3500, "slots":["torso","bag"], "ground":true},
	{"def_id":"food", "family":"consumable", "actions":["loot","use"], "unit":"portion", "max_stack":5, "mass_g":400, "slots":["belt","bag"], "ground":true},
	{"def_id":"med", "family":"consumable", "actions":["loot","use"], "unit":"kit", "max_stack":5, "mass_g":500, "slots":["belt","bag"], "ground":true},
	{"def_id":"pistol", "family":"weapon", "actions":["equip","fire","reload"], "unit":"piece", "max_stack":1, "mass_g":900, "slots":["hands","holster","bag"], "ground":false},
	{"def_id":"rifle", "family":"weapon", "actions":["loot","equip","fire","reload"], "unit":"piece", "max_stack":1, "mass_g":3800, "slots":["hands","shoulder","bag"], "ground":true},
	{"def_id":"shotgun", "family":"weapon", "actions":["loot","equip","fire","reload"], "unit":"piece", "max_stack":1, "mass_g":3200, "slots":["hands","shoulder","bag"], "ground":true},
	{"def_id":"water", "family":"consumable", "actions":["loot","use"], "unit":"bottle", "max_stack":5, "mass_g":1000, "slots":["belt","bag"], "ground":true},
]
const WEAPONS = {
	"pistol": {"capacity":12, "damage":26, "range":25, "delay":0.29, "reload":1.35},
	"rifle": {"capacity":30, "damage":22, "range":36, "delay":0.10, "reload":1.9},
	"shotgun": {"capacity":6, "damage":72, "range":13, "delay":0.76, "reload":2.2},
}
const CONSUMABLES = {"med":["hp",45], "water":["thirst",55], "food":["hunger",50]}

static func definition(def_id)->Dictionary:
	if not def_id is String:return {}
	for item in DEFINITIONS:
		if item.def_id==def_id:return item.duplicate(true)
	return {}

static func is_ground(def_id)->bool:
	return definition(def_id).get("ground",false)

static func validate_ground_ids(ids:Array)->Array[String]:
	var errors:Array[String]=[]
	for id in ids:
		if not id is String or not is_ground(id):errors.append("def_id de suelo desconocido: "+str(id))
	return errors

static func validate_entries(entries:Array)->Array[String]:
	var errors:Array[String]=[]
	var seen={}
	const FAMILIES=["ammunition","consumable","equipment","weapon"]
	for item in entries:
		if not item is Dictionary or not item.get("def_id") is String or item.def_id.is_empty():
			errors.append("def_id ausente")
			continue
		var id:String=item.def_id
		if seen.has(id):errors.append("def_id repetido: "+id)
		seen[id]=true
		if item.get("family") not in FAMILIES:errors.append("familia inválida: "+id)
		if not item.get("mass_g") is int or item.mass_g<0:errors.append("masa inválida: "+id)
		if not item.get("max_stack") is int or item.max_stack<1:errors.append("pila vacía: "+id)
		if not item.get("actions") is Array or item.actions.is_empty():errors.append("acciones ausentes: "+id)
		if not item.get("slots") is Array or item.slots.is_empty():errors.append("ranuras ausentes: "+id)
		if not item.get("unit") is String or item.unit.is_empty():errors.append("unidad ausente: "+id)
		if not item.get("ground") is bool:errors.append("origen de suelo inválido: "+id)
	return errors
