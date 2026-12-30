extends RefCounted
## Stable, server-safe item rules. Mass is per unit. Size is the footprint of one stack.

const GROUND_ORDER = ["med", "rifle", "shotgun", "ammo", "water", "armor", "food"]
const DEFINITIONS = [
	{"def_id":"ammo", "size":[2,1], "family":"ammunition", "actions":["loot"], "unit":"box", "max_stack":1, "mass_g":300, "slots":["hands","bag"], "ground":true},
	{"def_id":"armor", "size":[3,3], "family":"equipment", "actions":["loot","equip"], "unit":"piece", "max_stack":1, "mass_g":3500, "slots":["torso","bag"], "ground":true},
	{"def_id":"food", "size":[1,1], "family":"consumable", "actions":["loot","use"], "unit":"portion", "max_stack":5, "mass_g":400, "slots":["hands","bag"], "ground":true},
	{"def_id":"med", "size":[2,2], "family":"consumable", "actions":["loot","use"], "unit":"kit", "max_stack":5, "mass_g":500, "slots":["hands","bag"], "ground":true},
	{"def_id":"pistol", "size":[3,2], "family":"weapon", "actions":["equip","fire","reload"], "unit":"piece", "max_stack":1, "mass_g":900, "slots":["hands","holster","bag"], "ground":false},
	{"def_id":"rifle", "size":[6,2], "family":"weapon", "actions":["loot","equip","fire","reload"], "unit":"piece", "max_stack":1, "mass_g":3800, "slots":["hands","shoulder","bag"], "ground":true},
	{"def_id":"shotgun", "size":[5,2], "family":"weapon", "actions":["loot","equip","fire","reload"], "unit":"piece", "max_stack":1, "mass_g":3200, "slots":["hands","shoulder","bag"], "ground":true},
	{"def_id":"water", "size":[1,2], "family":"consumable", "actions":["loot","use"], "unit":"bottle", "max_stack":5, "mass_g":1000, "slots":["hands","bag"], "ground":true},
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
		if not item.get("mass_g") is int or item.mass_g<=0:errors.append("masa inválida: "+id)
		var dims = item.get("size")
		if not dims is Array or dims.size()!=2 or not dims[0] is int or not dims[1] is int or dims[0]<1 or dims[1]<1 or dims[0]>8 or dims[1]>6:
			errors.append("tamaño inválido: "+id)
		if not item.get("max_stack") is int or item.max_stack<1:errors.append("pila vacía: "+id)
		if not item.get("actions") is Array or item.actions.is_empty():errors.append("acciones ausentes: "+id)
		if not item.get("slots") is Array or item.slots.is_empty():errors.append("ranuras ausentes: "+id)
		if not item.get("unit") is String or item.unit.is_empty():errors.append("unidad ausente: "+id)
		if not item.get("ground") is bool:errors.append("origen de suelo inválido: "+id)
	return errors
