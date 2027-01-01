extends RefCounted

const size := 128
const sites := [
	[64,64,"Paso Norte"],[22,22,"Aserradero"],[66,19,"La Clínica"],
	[108,22,"El Arsenal"],[21,66,"El Depósito"],[106,63,"Estación 9"],
	[25,106,"Refugio Sur"],[64,108,"Antena"],[107,107,"Cantera"]
]
var obstacles: Array = []
var loot: Array = []
# Clave del asentamiento independiente del texto y del orden de las filas.
const SITE_KEYS = {Vector2i(64,64):"paso", Vector2i(22,22):"aserradero",
	Vector2i(66,19):"clinica", Vector2i(108,22):"arsenal", Vector2i(21,66):"deposito",
	Vector2i(106,63):"estacion", Vector2i(25,106):"refugio", Vector2i(64,108):"antena",
	Vector2i(107,107):"cantera"}
var spawns: Array = []
var houses: Array = []

func _init():
	var rng := RandomNumberGenerator.new()
	rng.seed = 445599
	for p in [[63,65],[68,63],[13,25],[70,22],[116,25],[14,62],[106,69],[30,106],[64,114],[108,100],[43,39],[85,37],[89,84],[41,91],[15,92],[57,13],[117,76],[51,83],[82,58],[34,55],[66,38],[96,47],[40,110],[96,115],[56,99],[14,10],[114,14],[16,115]]:
		spawns.append({"x":float(p[0]),"y":float(p[1])})
	for i in sites.size():
		var s = sites[i]
		var x = s[0]
		var y = s[1]
		var site = SITE_KEYS[Vector2i(x,y)]
		_house(x-6,y-6,i)
		_add(x+5,y-6,2.1,4.3,"car")
		_add(x-6,y+4,2.2,1.4,"crate")
		_add(x+6,y+6,5.5,0.55,"barrier")
		_add(x+9,y+5,1.25,1.25,"barrel")
		_add(x-11,y-1,0.5,4,"fence")
		_add(x-8,y+8,5.5,0.5,"fence")
		_item(site + "-house", x-6,y-6,["water","shotgun","med","rifle","armor","med","food","rifle","shotgun"][i])
		_item(site + "-shelf", x-8,y-5,"med" if i==2 else "ammo")
		_item(site + "-car", x+3,y-5,"food" if i%2 else "water")
		_item(site + "-crate", x-4,y+4,"armor" if i%2 else "med")
		_item(site + "-barrier", x+6,y+4,"rifle" if i%3==0 else "shotgun")
		_item(site + "-barrel", x+9,y+2,"ammo")
		_item(site + "-yard", x-2,y+1,"food")
		# Each settlement has different firing lanes and resources.
		match i:
			1:
				for n in 3:_add(x+2+n*2.4,y+9,2.2,1.4,"crate")
				_item(site + "-pantry", x+4,y+10,"food")
			2:
				_add(x+9,y-6,2.1,4.3,"car")
				_item(site + "-aid", x+7,y-8,"med")
				_item(site + "-aid2", x+9,y-2,"med")
			3:
				for n in 3:_add(x+3+n*2.4,y-10,2.2,1.4,"crate")
				_add(x-5,y+8,5.5,.55,"barrier")
				_item(site + "-vest", x+4,y-8,"armor")
				_item(site + "-fence", x-6,y+7,"ammo")
			4,5:
				for n in 3:_add(x-10+n*1.55,y+6,1.25,1.25,"barrel")
				_item(site + "-well", x-9,y+5,"water")
				_add(x+10,y-6,2.1,4.3,"car")
			6:
				_add(x-4,y+9,2.2,1.4,"crate")
				_item(site + "-camp", x-2,y+9,"food")
				_item(site + "-tank", x-2,y+8,"water")
			7:
				_add(x+7,y-9,1.6,1.6,"tower")
				_item(site + "-tower", x+8,y-8,"armor")
			8:
				for n in 4:_add(x-9+n*2.4,y+9,1.9,1.55,"rock")
				_item(site + "-rock", x-6,y+7,"rifle")
	_item("start-west", 63.75,65.48,"rifle")
	_item("start-east", 68,62,"shotgun")
	for i in 295:
		var x := rng.randf_range(1,127)
		var y := rng.randf_range(1,127)
		if absf(x-64)<4 or absf(y-64)<4: continue
		var ok := true
		for s in sites:
			if absf(x-s[0])<12 and absf(y-s[1])<10: ok=false
		for p in spawns:
			if Vector2(x-p.x,y-p.y).length_squared()<9: ok=false
		for p in obstacles:
			if Vector2(x-p.x,y-p.y).length_squared()<6: ok=false
		if ok:
			if i%5==0: _add(x,y,1.9,1.55,"rock")
			else: _add(x,y,0.65,0.65,"pine")
			if i%11==0: _item("forest-%d" % i, x+1.1,y,["food","ammo","water"][i%3])

func _add(x,y,w,h,type):
	obstacles.append({"x":float(x),"y":float(y),"w":float(w),"h":float(h),"type":type})

func _item(key,x,y,type):
	loot.append({"spawn_id":key,"def_id":type,"x":float(x),"y":float(y),"type":type})

func _house(x,y,i):
	houses.append({"x":x,"y":y,"index":i})
	_add(x,y-3,8.3,0.3,"wall")
	_add(x-4,y,0.3,6.0,"wall")
	_add(x-2.6,y+3,2.8,0.3,"wall")
	_add(x+2.6,y+3,2.8,0.3,"wall")
	_add(x+4,y-2,0.3,2.0,"wall")
	_add(x+4,y+2,0.3,2.0,"wall")



