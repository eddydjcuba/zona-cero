extends SceneTree
const Actor=preload("res://bahia/fauna_actor.gd")
const Rules=preload("res://bahia/fauna_combat.gd")
var rows=[]
var cast=[]
var failed=false
var camera=Camera3D.new()
func _initialize():run.call_deferred()

func check(ok,msg):
	if not ok:
		failed=true
		push_error(msg)

func capture(label):
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://Fauna"+label+".png")==OK,label)

func run():
	root.content_scale_size=Vector2i(1440,810)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.msaa_3d=Viewport.MSAA_2X
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=5.95
	camera.position=Vector3(0,3.8,12)
	camera.look_at(Vector3(0,1.,0))
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("242e32")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.52
	camera.environment=env
	for i in 2:
		var sun=DirectionalLight3D.new()
		root.add_child(sun)
		sun.rotation_degrees=Vector3(-38,-35+180*i,0)
		sun.light_color=Color("ffe6cf") if i==0 else Color("b4daff")
		sun.light_energy=1.1 if i==0 else 1.6
		sun.shadow_enabled=i==0
	var floor_node=MeshInstance3D.new()
	floor_node.mesh=PlaneMesh.new()
	floor_node.mesh.size=Vector2(26,24)
	var material=StandardMaterial3D.new()
	material.albedo_color=Color("404644")
	floor_node.material_override=material
	root.add_child(floor_node)
	for species in Rules.MUTANTS+Rules.ZOMBIES:
		var i=cast.size()
		var p={"species":species,"id":i,"alive":true,"angle":1.1,"attack":"","attack_phase":0.,"stunned":false,"reload":0.,"brain":"patrulla","infected":true}
		var actor=Actor.new()
		root.add_child(actor)
		actor.position=Vector3((i-1.5)*2.45,0,-2.1) if i<4 else Vector3((i-5)*2.35,0,2.65)
		actor.setup(p)
		cast.append(actor)
		rows.append(p)
		if actor.motion:check(actor.motion.clips.size()==2,"Clips "+species)
		print(species," ",actor.sk.get_bone_count()," huesos ",actor.sk.get_bone_global_rest(0))
	if "--demo" in OS.get_cmdline_user_args():
		await demo()
		quit(1 if failed else 0)
		return
	for stage in 5:
		for frame in 24:
			for i in cast.size():
				var p=rows[i]
				var a=cast[i]
				var attacks=Rules.CHOICES[p.species]
				p.attack=attacks[mini(stage-1,attacks.size()-1)] if stage in [1,2] else ""
				p.attack_phase=(frame+1)*.54/24. if stage in [1,2] else 0.
				p.stunned=stage==3
				p.alive=stage!=4
				a.pose(p,1./30.,1.9 if stage==0 else 0.,0.)
				check(a.visual.transform.is_finite(),"Pose "+p.species)
		await capture(["Marcha","Cerca","Distancia","Impacto","Caida"][stage])
	print("Fauna visual ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

# Vista de estudio. Reproduce las fases con las duraciones del combate local.
func demo():
	var overlay=CanvasLayer.new()
	root.add_child(overlay)
	var title=Label.new()
	title.position=Vector2(42,28)
	title.add_theme_font_override("font",preload("res://public/BarlowCondensed-SemiBold.ttf"))
	title.add_theme_font_size_override("font_size",34)
	title.add_theme_color_override("font_color",Color("f2c088"))
	overlay.add_child(title)
	var rules=Rules.new()
	for section in 4:
		var center=Vector3(0,1.,-2.1 if section<2 else 2.65)
		camera.size=5.88 if section<2 else 4.42
		camera.position=center+Vector3(0,2.7,10)
		camera.look_at(center)
		title.text=["RASTRERO     /     VOCERO     /     CORAZA     /     SALOBRE","SALTO     /     GRITO     /     EMBESTIDA     /     ESCUPITAJO","CAMINANTE     /     CORREDOR     /     PESADO","DENTELLADA     /     ARAÑAZO     /     MAZAZO"][section]
		for frame in 84:
			var t=frame/24.
			for i in cast.size():
				var actor=cast[i]
				actor.visible=(i<4)==(section<2)
				if not actor.visible:continue
				var row=rows[i]
				var choices=Rules.CHOICES[row.species]
				var key=choices[0] if section in [0,3] else choices[-1]
				var spec=Rules.ATTACKS[key]
				var elapsed=t-(4. if section==2 else .86)
				row.attack=key if elapsed>=0. and elapsed<spec[0]+spec[1]+spec[2] else ""
				row.began=0.
				row.attack_phase=rules.phase(row,elapsed)
				row.angle=1.03+.26*sin(t*.9+i*.2)
				actor.pose(row,1./24.,1.75 if elapsed<0. else 0.,0.)
			await process_frame
