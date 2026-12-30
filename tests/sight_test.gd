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
	var arena=preload("res://arena.gd").new()
	arena.lens_mat=ShaderMaterial.new()
	arena.lens_mat.shader=preload("res://optics.gdshader")
	arena.sight=Sight.new([{"type":"wall","x":5.,"y":0.,"w":1.,"h":2.}])
	arena._update_visibility(Vector3(0.,1.62,0.))
	check(absf(arena.distances.get_pixel(0,0).r*27.-4.5)<.01,"borde frontal")
	check(arena.distances.get_pixel(767,0).r<.2,"continuidad angular")
	check(arena.distances.get_pixel(384,0).r==1.,"espalda despejada")
	arena._update_visibility(Vector3(0.,1.62,5.))
	check(arena.distances.get_pixel(0,0).r==1.,"salir de cobertura")
	arena.camera.free()
	arena.sun.free()
	arena.effects.free()
	arena.free()
	print("Visión ",checks," pruebas, ",failures," fallos")
	quit(int(failures>0))
