extends SceneTree
const Sim=preload("res://sim.gd")
const Pack=preload("res://inventory_rules.gd")
var failures:=0
var checks:=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():
	var g=Sim.new(0,0)
	var id=g.add("Bolsa")
	var p=g._players[id]
	var invalid=Sim.Catalog.DEFINITIONS.duplicate(true)
	invalid[0].erase("size")
	check(not Sim.Catalog.validate_entries(invalid).is_empty(),"alta sin dimensiones")
	check(Pack.mass(p)==2800,"peso inicial")
	check(g.transfer(id,"pistol","hands","b16")=="" and p.weapon=="","guardar arma")
	g.input(id,{"fire":true,"aiming":true,"action":"reload"})
	g.step(.034)
	check(p.guns.pistol.mag==12 and not p.aiming and p.reload==0,"manos libres")
	check(g.transfer(id,"pistol","b16","b7")!="" and p.layout.b16=="pistol","borde")
	check(g.transfer(id,"water",p.layout.find_key("water"),"b17")!="","solapamiento")
	check(g.transfer(id,"pistol","b16","vest")!="","equipo incorrecto")
	check(g.transfer(id,"pistol","b16","r16")=="" and Pack.rect("pistol","r16").size==Vector2i(2,3),"giro")
	check(g.transfer(id,"pistol","r16","belt")=="" and p.weapon=="","funda")
	check(g.transfer(id,"pistol","k0","k9")=="" and p.belt[9]=="pistol" and Pack.mass(p)==2800,"atajo")
	g._perform(p,"key9")
	check(p.weapon=="pistol" and not p.layout.has("belt"),"sacar arma")
	var rifle=Sim.Loot.choose(g._pos(p),g._items,g._clock,g._loot_walls)
	var key=Pack.ground_key(rifle)
	check(g.transfer(id,"rifle",key,"shoulder")=="" and p.primary=="rifle","recoger del suelo")
	check(g.transfer(id,"rifle",key,"hands")!="","doble recogida")
	check(g.transfer(id,"rifle","shoulder","hands")=="" and p.layout.belt=="pistol","relevo")
	p.guns.rifle.mag=7
	check(g.transfer(id,"rifle","k1","b24")=="" and p.weapon=="" and p.guns.rifle.mag==7,"guardar desde cinturón")
	g.transfer(id,"rifle","k1","ground")
	Pack.sync(p)
	check(p.belt[1]==null,"no restaurar acceso eliminado")
	g.transfer(id,"rifle","b24","k1")
	var saved=g.save_character(id)
	var c=g.add("Restaurado")
	g.load_character(c,saved)
	check(g.save_character(c)==saved,"restaurar bolsa con manos vacías")
	check(g.transfer(id,"rifle","b24","ground")=="" and g._items.back().gun.mag==7 and p.belt[1]==null,"soltar sin duplicar")
	var armor={"type":"armor","x":p.x,"y":p.y,"ready":0.0}
	g._items.append(armor)
	check(g.transfer(id,"armor",Pack.ground_key(armor),"b16")=="","chaleco en bolsa")
	g._damage(p,null,10)
	check(p.hp==90 and p.armor==100,"chaleco guardado no protege")
	check(g.transfer(id,"armor","b16","vest")=="","equipar chaleco")
	g._damage(p,null,10)
	check(p.hp==85 and p.armor==95,"chaleco equipado protege")
	check(g.transfer(id,"food",p.layout.find_key("food"),"hands")=="" and p.weapon=="","comida en manos")
	g._perform(p,"key3")
	check(not p.layout.has("hands") and p.belt[3]==null,"consumo retira acceso")
	check(g.transfer(id,"water","k4","ground")=="" and p.water==1 and p.belt[4]==null,"desvincular")
	var heavy=g._players[c]
	heavy.food=5
	heavy.med=5
	heavy.water=2
	heavy.armor=100
	Pack.sync(heavy)
	var ammo={"type":"ammo","x":heavy.x,"y":heavy.y,"ready":0.0}
	g._items.append(ammo)
	check(Pack.mass(heavy)==14700,"peso previo")
	check(g.transfer(c,"ammo",Pack.ground_key(ammo),"bag")=="" and Pack.mass(heavy)==15000,"peso exacto")
	heavy.food=4
	var water={"type":"water","x":heavy.x,"y":heavy.y,"ready":0.0}
	g._items.append(water)
	check(g.transfer(c,"water",Pack.ground_key(water),"bag")=="" and water.ready>0.0 and heavy.mass_g==15600,"recoger sobre 15 kg")
	check(is_equal_approx(heavy.stamina_max,53.2) and heavy.stamina==heavy.stamina_max,"carga reduce máximo")
	var limit:float=heavy.stamina_max
	g._move(heavy,{"dx":1.0,"sprint":true},.5)
	check(is_equal_approx(heavy.stamina,limit-9.5),"correr consume estamina")
	var before:float=heavy.stamina
	check(g.transfer(c,"water",heavy.layout.find_key("water"),"ground")=="" and heavy.stamina==before and heavy.stamina_max>limit,"soltar no regala energía")
	for i in 50: g._move(heavy,{},.033)
	check(heavy.stamina==heavy.stamina_max,"regenera hasta el nuevo máximo")
	var ticks:=[]
	for runner in [heavy,p]:
		runner.stamina=runner.stamina_max
		var n:=0
		while not runner.exhausted and n<200:
			g._move(runner,{"dx":1.0,"sprint":true},1.0/30)
			n+=1
		ticks.append(n)
	check(ticks[0]<ticks[1] and ticks[1]<200,"más carga acorta la carrera")
	check(Pack.stamina_cap(90000)==25.0,"mínimo jugable")
	print("Pasos de carrera a 30 Hz (pesado, ligero): ",ticks)
	print("Inventario: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))

