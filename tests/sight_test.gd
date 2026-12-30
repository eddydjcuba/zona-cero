extends SceneTree
const Sight = preload("res://sight.gd")
const Sim = preload("res://sim.gd")
var failures := 0
var checks := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize():
	var p := {"x":0.0,"y":0.0,"stance":"standing"}
	var q := {"x":10.0,"y":0.0,"stance":"standing"}
	for kind in ["wall","pine","car","fence","crate","barrel"]:
		var sight := Sight.new([{"x":5.0,"y":0.0,"w":1.0,"h":1.0,"type":kind}])
		for stance in ["standing","crouched","prone"]:
			p.stance = stance
			q.stance = stance
			var visible: bool = kind=="crate" and stance!="prone" or (kind in ["fence","barrel"] and stance=="standing")
			check(sight.sees(p,q)==visible,kind+" "+stance)
		q.y = 4.0
		check(sight.sees(p,q),kind+" lateral")
		q.y = 0.0
	var empty := Sight.new([])
	for gun in Sight.SPEED:
		check(is_equal_approx(Sight.drop_at(10,gun),4*Sight.drop_at(5,gun)),gun)
		var ground := empty.trace(Vector2.ZERO,Vector2.RIGHT,100,.32,0,gun)
		check(is_equal_approx(Sight.drop_at(ground,gun),.32),"suelo "+gun)
	p.stance = "standing"
	check(Sight.pitch(p,2)<Sight.pitch(p,5) and Sight.pitch(p,5)<Sight.pitch(p,12),"altura por cursor")
	check(empty.trace(Vector2.ZERO,Vector2.RIGHT,25,1.39,Sight.pitch(p,2),"pistol")<3,"suelo cercano")
	check(empty.trace(Vector2.ZERO,Vector2.RIGHT,25,1.39,Sight.pitch(p,12),"pistol")==25,"alcance lejano")
	var game := Sim.new(0,0)
	var a = game._players[game.add("A")]
	var b = game._players[game.add("B")]
	a.x = 2.0
	a.y = 2.0
	a.angle = 0.0
	b.y = a.y
	b.x = 24.0
	b.shield = 0.0
	game.sight = Sight.new([{"x":20.0,"y":2.0,"w":1.0,"h":1.0,"type":"barrier"}])
	a.intent.aim_distance = 7.0
	a.pitch = -.017
	game._fire(a)
	check(b.hp==100 and game._events.back().tx<21,"caida contra barrera")
	a.cooldown = 0.0
	game.sight = empty
	game._fire(a)
	check(b.hp<100 and game._events.back().end_height<1.1,"impacto bajo")
	print("Vision y trayectoria: ",checks," pruebas, ",failures," fallos")
	quit(int(failures>0))
