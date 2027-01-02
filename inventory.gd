extends RefCounted
## El servidor guarda cada unidad una sola vez en carried. El HUD recibe
## una proyección por casillas y referencias, sin duplicar el objeto.
const Catalog = preload("res://item_catalog.gd")
const CAPACITY := 6
const MAX_MASS_G := 15000
const MAX_UNITS := 30
const KINDS := ["water","food","med"]


static func _empty(size: int) -> Array:
	var slots := []
	for i in size:
		slots.append({})
	return slots


static func _next_slot(slots: Array, kind: String, condition: int) -> int:
	var empty := -1
	var limit: int = Catalog.definition(kind).max_stack
	for index in slots.size():
		var slot = slots[index]
		if slot.is_empty():
			if empty < 0:
				empty = index
		elif slot.def_id == kind and slot.condition == condition and slot.quantity < limit:
			return index
	return empty


static func _stack(slots: Array, index: int, kind: String, state: int, id: String):
	if slots[index].is_empty():
		slots[index] = {"def_id":kind,"quantity":0,"condition":state,"item_ids":[]}
	slots[index].quantity += 1
	slots[index].item_ids.append(id)


static func _synthetic(life: String, kind: String, index: int) -> Dictionary:
	var key = "extra-" + ("%s/%s/%d" % [life,kind,index]).sha256_text().left(32)
	return {"item_id":key,"def_id":kind,"rev":1,"spawn_id":""}


static func migrate(p: Dictionary):
	# Solo al nacer o importar una ficha anterior. Las existencias antiguas sin
	# procedencia reciben una clave determinista por vida, tipo y unidad.
	var seed: String = p.life_id if not p.life_id.is_empty() else Crypto.new().generate_random_bytes(16).hex_encode()
	var slots := _empty(CAPACITY)
	p.bag_rev = 1
	for kind in KINDS:
		var entries: Array = p.carried.get(kind,[])
		var used := {}
		for unit in entries:
			used[unit.item_id]=true
		var index := 0
		while entries.size()<p[kind]:
			var origin := _synthetic(seed,kind,index)
			index+=1
			if not used.has(origin.item_id):
				entries.push_front(origin)
		for item in entries:
			item.condition = item.get("condition",100)
			item.slot = _next_slot(slots,kind,item.condition)
			_stack(slots,item.slot,kind,item.condition,item.item_id)
		if not entries.is_empty():
			p.carried[kind] = entries
	if p.primary and not p.carried.has(p.primary):
		p.carried[p.primary] = [_synthetic(seed,p.primary,0)]
	if p.armor > 0 and not p.carried.has("armor"):
		p.carried["armor"] = [_synthetic(seed,"armor",0)]
	recount(p)


static func recount(p: Dictionary):
	for kind in KINDS:
		p[kind] = p.carried.get(kind,[]).size()


static func valid(p: Dictionary) -> bool:
	if not p.get("bag_rev") is int or p.bag_rev < 1 or p.bag_rev >= 9223372036854775807:
		return false
	var slots := _empty(CAPACITY)
	for kind in KINDS:
		var entries: Array = p.carried.get(kind,[])
		if entries.size()!=p[kind]:
			return false
		var limit: int = Catalog.definition(kind).max_stack
		for item in entries:
			if not item.get("condition") is int or item.condition<0 or item.condition>100:
				return false
			if not item.get("slot") is int or item.slot<0 or item.slot>=CAPACITY:
				return false
			var slot = slots[item.slot]
			if not slot.is_empty() and (slot.def_id!=kind or slot.condition!=item.condition or slot.quantity>=limit):
				return false
			_stack(slots,item.slot,kind,item.condition,item.item_id)
	return (not p.primary or p.carried.has(p.primary)) and (p.armor==0 or p.carried.has("armor"))


static func view(p: Dictionary, capacity:=CAPACITY, max_mass_g:=MAX_MASS_G) -> Dictionary:
	var slots := _empty(capacity)
	var mass := 0
	for kind in KINDS:
		var units: Array = p.carried.get(kind,[])
		mass += units.size()*int(Catalog.definition(kind).mass_g)
		for item in units:
			_stack(slots,item.slot,kind,item.condition,item.item_id)
	var equipment := {}
	if p.alive:
		var worn := {"hands":p.weapon}
		if p.weapon!="pistol":
			worn.holster="pistol"
		elif p.primary:
			worn.shoulder=p.primary
		if p.armor>0:
			worn.torso="armor"
		for slot in worn:
			var kind: String = worn[slot]
			var entry = p.carried[kind][0] if p.carried.has(kind) else _synthetic(p.life_id,kind,0)
			equipment[slot] = {"def_id":kind,"item_id":entry.item_id,"rev":entry.rev,
				"condition":p.armor if kind=="armor" else 100}
			if p.guns.has(kind):
				equipment[slot].gun = p.guns[kind].duplicate()
			mass += int(Catalog.definition(kind).mass_g)
	return {"capacity":capacity,"max_mass_g":max_mass_g,"mass_g":mass,"slots":slots,
		"equipment":equipment,"overloaded":mass>max_mass_g,"rev":p.bag_rev}


static func pickup_reason(bag: Dictionary, item: Dictionary) -> String:
	if bag.overloaded:
		return "Descarga el excedente"
	var kind: String = item.get("def_id",item.get("type",""))
	var definition := Catalog.definition(kind)
	if definition.is_empty() or not definition.ground:
		return "Objeto desconocido"
	var grams: int = definition.mass_g
	var condition = item.get("condition",100)
	if not condition is int or condition<0 or condition>100:
		return "Estado inválido"
	if kind in KINDS:
		if _next_slot(bag.slots,kind,condition)<0:
			return "Inventario lleno"
	elif kind=="ammo":
		# La caja se consume al transferir cartuchos al arma actual.
		grams=0
	else:
		for gear in bag.equipment.values():
			if gear.is_empty():
				continue
			if gear.def_id==kind or (kind in ["rifle","shotgun"] and gear.def_id in ["rifle","shotgun"]):
				grams-=int(Catalog.definition(gear.def_id).mass_g)
	if bag.mass_g+grams>bag.max_mass_g:
		return "Exceso de peso"
	return ""


static func add(p: Dictionary, item: Dictionary) -> String:
	return add_all(p,[item])


static func add_all(p: Dictionary, items: Array, capacity:=CAPACITY, max_mass_g:=MAX_MASS_G) -> String:
	if items.is_empty():
		return "Operación vacía"
	var bag := view(p,capacity,max_mass_g)
	var pending := []
	var seen := {}
	for stack in p.carried.values():
		for unit in stack:
			seen[unit.item_id] = true
	for item in items:
		if not item is Dictionary or not item.has_all(["item_id","type","spawn_id","rev"]):
			return "Objeto inválido"
		if not item.item_id is String or item.item_id.is_empty() or item.item_id.length()>96:
			return "Identidad inválida"
		if not item.spawn_id is String or item.spawn_id.length()>80 or not item.rev is int or item.rev<1 or item.rev>=2147483647:
			return "Procedencia inválida"
		if item.type not in KINDS or item.get("def_id",item.type)!=item.type or seen.has(item.item_id):
			return "Objeto inválido"
		var reason := pickup_reason(bag,item)
		if not reason.is_empty():
			return reason
		var condition: int = item.get("condition",100)
		var index := _next_slot(bag.slots,item.type,condition)
		_stack(bag.slots,index,item.type,condition,item.item_id)
		bag.mass_g+=int(Catalog.definition(item.type).mass_g)
		seen[item.item_id] = true
		pending.append({"slot":index,"condition":condition,"item_id":item.item_id,
			"def_id":item.type,"rev":item.rev,"spawn_id":item.spawn_id})
	for origin in pending:
		if not p.carried.has(origin.def_id):
			p.carried[origin.def_id]=[]
		p.carried[origin.def_id].append(origin)
	p.bag_rev+=1
	recount(p)
	return ""
