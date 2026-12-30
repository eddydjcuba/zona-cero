extends RefCounted
## Physical locations and quick references. No nodes or client textures here.
const Catalog = preload("res://item_catalog.gd")
const WIDTH = 8
const HEIGHT = 6
const STAMINA_PER_KG := 3.0
const MIN_STAMINA_CAP := 25.0
const EQUIPMENT = {"belt":"holster","shoulder":"shoulder","secondary":"shoulder","vest":"torso"}

static func quantity(p: Dictionary, id: String) -> int:
	if id=="armor": return int(p.get("armor",0)>0)
	if Catalog.WEAPONS.has(id): return int(p.guns.has(id) if p.has("guns") else p.get("layout",{}).values().has(id))
	return int(p.get(id,0))

static func mass(p: Dictionary) -> int:
	var total := 0
	for rule in Catalog.DEFINITIONS:
		total += rule.mass_g * quantity(p,rule.def_id)
	return total

static func stamina_cap(grams:int) -> float:
	return clampf(100.0 - grams * STAMINA_PER_KG / 1000.0, MIN_STAMINA_CAP, 100.0)

static func update_load(p:Dictionary):
	p.mass_g = mass(p)
	p.stamina_max = stamina_cap(p.mass_g) if not p.bot else 100.0
	p.stamina = minf(p.stamina, p.stamina_max)

static func dimensions(id: String, rotated := false) -> Vector2i:
	var size = Catalog.definition(id).size
	return Vector2i(size[1],size[0]) if rotated else Vector2i(size[0],size[1])

static func cell(index:int,rotated:=false) -> String:
	return ("r" if rotated else "b")+str(index)

static func rect(id:String,location:String) -> Rect2i:
	var index := location.substr(1).to_int()
	if index<0 or index>=WIDTH*HEIGHT or location not in [cell(index),cell(index,true)]: return Rect2i()
	return Rect2i(Vector2i(index%WIDTH,floori(float(index)/WIDTH)),dimensions(id,location.begins_with("r")))

static func fits(layout:Dictionary,id:String,loc:String) -> bool:
	if loc=="hands": return not layout.has("hands") and "hands" in Catalog.definition(id).slots
	if EQUIPMENT.has(loc):
		return EQUIPMENT[loc] in Catalog.definition(id).slots and not layout.has(loc)
	var box := rect(id,loc)
	if not box.has_area() or box.end.x>WIDTH or box.end.y>HEIGHT: return false
	for key in layout:
		if box.intersects(rect(layout[key],key)): return false
	return true

static func free_cell(layout:Dictionary,id:String) -> String:
	for turn in [false,true]:
		for i in WIDTH*HEIGHT:
			if fits(layout,id,cell(i,turn)): return cell(i,turn)
	return ""

static func stow(layout:Dictionary,id:String) -> String:
	for loc in EQUIPMENT:
		if fits(layout,id,loc): return loc
	return free_cell(layout,id)

static func reset(p:Dictionary):
	p.layout = {}
	p.belt = ["pistol",p.primary,"med","food","water",null,null,null,null,null]
	p.ammo = 0
	sync(p)

static func sync(p:Dictionary):
	update_load(p)
	# Migrate legacy counts and reconcile quick pickup, use and damage.
	for loc in p.layout.keys():
		if quantity(p,p.layout[loc])<=0: p.layout.erase(loc)
	if p.guns.has(p.weapon) and p.layout.get("hands")!=p.weapon:
		p.layout.erase(p.layout.find_key(p.weapon))
		p.layout["hands"]=p.weapon
	for rule in Catalog.DEFINITIONS:
		var id:String=rule.def_id
		if quantity(p,id)>0 and not p.layout.values().has(id):
			var dst:=stow(p.layout,id)
			if dst!="": p.layout[dst]=id
	for i in p.belt.size():
		if p.belt[i]!=null and not p.layout.values().has(p.belt[i]): p.belt[i]=null


static func restore(p:Dictionary,data:Dictionary):
	reset(p)
	if not data.get("layout") is Dictionary or not data.get("belt") is Array or data.belt.size()!=10: return
	var checked:={}
	for loc in data.layout:
		var id=data.layout[loc]
		if not loc is String or loc.is_empty() or not id is String or Catalog.definition(id).is_empty() or checked.values().has(id): return
		if not fits(checked,id,loc): return
		checked[loc]=id
	var ammo=data.get("ammo",0)
	if not ammo is int or ammo<0 or ammo>1: return
	var expected:Dictionary=p.duplicate()
	expected.ammo=ammo
	for rule in Catalog.DEFINITIONS:
		if checked.values().has(rule.def_id)!=(quantity(expected,rule.def_id)>0): return
	var held=checked.get("hands","")
	if (held if Catalog.WEAPONS.has(held) else "")!=p.weapon: return
	var seen:=[]
	for id in data.belt:
		if id==null: continue
		if not checked.values().has(id) or seen.has(id): return
		seen.append(id)
	p.ammo=ammo
	update_load(p)
	p.layout=checked
	p.belt=data.belt.duplicate()

static func shortcut(loc:String) -> int:
	var i:=loc.substr(1).to_int()
	return i if i>=0 and i<10 and loc=="k"+str(i) else -1

static func assign(p:Dictionary,id:String,index:int):
	var old:int=p.belt.find(id)
	if old>=0: p.belt[old]=p.belt[index]
	p.belt[index]=id

static func move(p:Dictionary,id:String,dst:String) -> String:
	var trial:Dictionary=p.layout.duplicate()
	var old=trial.find_key(id)
	trial.erase(old)
	if dst=="hands" and trial.has("hands"):
		var other:String=trial.hands
		trial.erase("hands")
		var back:=stow(trial,other)
		if back=="": return "No hay espacio para liberar las manos"
		trial[back]=other
	if dst=="bag": dst=free_cell(trial,id)
	if not fits(trial,id,dst):
		return "Ranura incompatible u ocupada" if EQUIPMENT.has(dst) else "No cabe en esa posición"
	trial[dst]=id
	p.layout=trial
	var held=trial.get("hands","")
	var weapon:String=held if Catalog.WEAPONS.has(held) else ""
	if p.weapon!=weapon:
		p.reload=0.0
		p.aiming=false
		p.tap=false
	p.weapon=weapon
	return ""

static func ground_key(item:Dictionary) -> String:
	return "g%.5f,%.5f" % [item.x,item.y]
