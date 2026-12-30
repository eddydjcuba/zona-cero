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
	run.call_deferred()

func run():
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
	var island=Node3D.new()
	root.add_child(island)
	var body=StaticBody3D.new()
	island.add_child(body)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(.2,1.4,3.)
	body.add_child(shape)
	body.position=Vector3(3.,.7,0.)
	body.rotation.y=PI/4.
	await physics_frame
	await physics_frame
	arena.local_bay={"map":{"island":island}}
	arena._update_visibility(Vector3(0.,1.62,0.))
	check(arena.distances.get_pixel(0,0).r==1.,"de pie sobre cobertura baja")
	arena._update_visibility(Vector3(0.,1.08,0.))
	check(absf(arena.distances.get_pixel(0,0).r*27.-(3.-.1*sqrt(2.)))<.01,"pared girada al agacharse")
	check(arena.distances.get_pixel(767,0).r<.2,"continuidad física angular")
	arena._update_visibility(Vector3(0.,.42,0.))
	check(arena.distances.get_pixel(0,0).r<.2 and arena.distances.get_pixel(192,0).r==1.,"tumbado y lateral despejado")
	arena.camera.free()
	arena.sun.free()
	arena.effects.free()
	arena.free()
	if DisplayServer.get_name()!="headless":await check_render(island,body)
	print("Visión ",checks," pruebas, ",failures," fallos")
	quit(int(failures>0))

func check_render(island,body):
	var arena=preload("res://arena.gd").new()
	arena.local_bay={"map":{"island":island}}
	arena.quality.lighting=0
	root.add_child(arena)
	arena.camera.position=arena.DIR*49
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(50,50)
	var surf=StandardMaterial3D.new()
	surf.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	surf.albedo_color=Color.RED
	ground.material_override=surf
	island.add_child(ground)
	var glass=MeshInstance3D.new()
	glass.mesh=SphereMesh.new()
	var blue=surf.duplicate()
	blue.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
	blue.albedo_color=Color(0.,0.,1.,.9)
	glass.material_override=blue
	glass.position=Vector3(5.,.5,0.)
	island.add_child(glass)
	body.rotation.y=0.
	await physics_frame
	await physics_frame
	arena._update_visibility(Vector3(0.,1.08,0.))
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var scale=Vector2(img.get_size())/root.get_visible_rect().size
	var front=img.get_pixelv(Vector2i(arena.camera.unproject_position(Vector3.ZERO)*scale))
	var behind=img.get_pixelv(Vector2i(arena.camera.unproject_position(glass.position)*scale))
	check(front.r>.55,"color del suelo visible")
	check(behind.v>.06 and behind.v<.55 and behind.s<.69,"atenuar el paisaje sin ennegrecerlo")
