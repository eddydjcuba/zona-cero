extends SceneTree
## Reference turntable. Models use gameplay transforms, never baked impostors.
const Unit=preload("res://survivor.gd")
var out=OS.get_environment("TEMP").path_join("zc15")
var cam=Camera3D.new()
var crowd=[]
var studio=Node3D.new()
var labels=CanvasLayer.new()
var cards=[]
var failures=0
func _initialize():call_deferred("run")
func light(angle,c,gain,shadow=false):
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=angle
	sun.light_color=Color(c)
	sun.light_energy=gain
	sun.shadow_enabled=shadow
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=15.
	sun.shadow_bias=.062
	studio.add_child(sun)
func tag(title,x,y,font_size,colour):
	var item=Label.new()
	item.text=title
	item.position=Vector2(x,y)
	item.add_theme_font_override("font",preload("res://public/BarlowCondensed-SemiBold.ttf"))
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",Color(colour))
	labels.add_child(item)
	return item
func shot(key):
	for i in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(key+".png"))
func run():
	DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(1600,900)
	root.msaa_3d=Viewport.MSAA_4X
	await process_frame
	root.add_child(studio)
	studio.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.92
	cam.position=Vector3(0,1.58,9)
	cam.look_at(Vector3(0,.97,0))
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("202928")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c6d2e2")
	env.ambient_light_energy=.42
	cam.environment=env
	light(Vector3(-38,-36,0),"ffebdb",.73)
	light(Vector3(-24,153,0),"a2cedf",.82)
	light(Vector3(-12,62,0),"ffd4a1",.16)
	var floor_node=MeshInstance3D.new()
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://public/materials/worn_asphalt_Diffuse.jpg")
	mat.albedo_color=Color("282f32")
	mat.uv1_scale=Vector3(7,7,7)
	mat.roughness=1.
	floor_node.mesh=PlaneMesh.new()
	floor_node.mesh.size=Vector2(22,22)
	floor_node.material_override=mat
	studio.add_child(floor_node)
	root.add_child(labels)
	tag("///   ZONA CERO    /    SUPERVIVIENTES",60,31,33,"f4eadc")
	tag("ALFA    1.5",1435,32,30,"ef8a45")
	var mats=preload("res://materials.gd").new()
	for i in 4:
		var a=Unit.new()
		a.appearance=i
		studio.add_child(a)
		a.position.x=(i-1.5)*1.196
		var p={"id":i+1,"bot":false,"infected":false,"angle":1.13,"armor":0,"reload":0.,"weapon":["rifle","pistol","shotgun","rifle"][i]}
		a.setup(p,i==0)
		mats.shadow(a,Vector3.ZERO,1.4,1.08,.79)
		crowd.append(a)
		cards.append(p)
		var x=137+i*368
		tag("0"+str(i+1),x,770,32,"ec844a")
		tag(["BRUNO","INÉS","DARÍO","VERA"][i],x+55,752,56,"efe6d2")
	await shot("lineup")
	labels.visible=false
	for state in ["aim","crouch","prone","crawl","rise"]:
		for frame in 24:
			for i in 4:
				var a=crowd[i]
				var p=cards[i]
				p.aiming=state in ["aim","prone"]
				p.stance="prone" if state in ["prone","crawl"] else ("crouched" if state=="crouch" else "standing")
				var speed=.9 if state=="crawl" else 0.
				a.position.z+=speed/30.
				a.pose(p,1./30.,speed,1.15,0.)
		if state in ["prone","crawl"]:
			cam.position=Vector3(2.7,5.,6.)
			cam.look_at(Vector3(0,.19,.18))
			cam.size=3.55
		await shot(state)
	cam.position=Vector3(0,1.58,9)
	cam.look_at(Vector3(0,.97,0))
	cam.size=2.92
	for a in crowd:a.position.z=0.
	for i in 4:
		cards[i].armor=100
		crowd[i].pose(cards[i],.033,0.,1.13,0.)
	await shot("armor")
	for i in 4:cards[i].armor=0
	for k in 4:
		var angle=[4.12,.03,.03,1.31][k]
		var speed=[0.,3.8,6.3,0.][k]
		for j in 16:
			for i in 4:
				var unit=crowd[i]
				unit.position.x+=speed/30.
				unit.pose(cards[i],1./30,speed,angle,.12 if k==3 and j==15 else 0.)
			cam.position.x+=speed/30.
		print("Pose ",k," error ",crowd[0].rig.grip_error)
		await shot(["rear","walk","run","shot"][k])
	for i in 4:
		crowd[i].position=Vector3((i-1.5)*.67,0,0)
		for j in 23:crowd[i].pose(cards[i],.04,0.,1.47,0.)
	cam.position=Vector3(0,1.68,9)
	cam.look_at(Vector3(0,1.36,0))
	cam.size=1.48
	await shot("faces")
	for i in 4:
		crowd[i].position.x=(i-1.5)*.39
		crowd[i].actions.sample(crowd[i],"unarmed",.5,1.47)
		crowd[i]._arms.visible=false
	cam.size=.89
	cam.look_at(Vector3(0,1.63,0))
	await shot("portraits")
	cam.size=1.48
	cam.look_at(Vector3(0,1.36,0))
	for i in 4:
		crowd[i].position.x=(i-1.5)*.67
		crowd[i]._arms.visible=true
	for j in 16:
		for i in 4:
			var card=cards[i]
			card.reload=crowd[i].WEAPONS[card.weapon].reload*(1.-j/30.)
			crowd[i].pose(card,.033,0.,1.47,0.)
	await shot("reload")
	var sim=preload("res://sim.gd").new(0,0)
	var id=sim.add("Retrato")
	var user=sim._players[id]
	user.guns.pistol.mag=3
	sim._perform(user,"reload")
	sim.step(.45)
	var state=sim.snapshot()
	var panel=preload("res://hud.gd").new()
	root.add_child(panel)
	panel.refresh(state.players[0],state)
	await shot("reload_hud")
	panel.free()
	for i in 4:
		cards[i].reload=0.
		crowd[i].actions.play(["water","food","med","dress"][i])
		for frame in 18:crowd[i].pose(cards[i],.03,0.,1.47,0.)
	await shot("actions")
	for i in 4:
		cards[i].hp=32.
		cards[i].med=1
		crowd[i].pose(cards[i],.03,0.,1.47,0.)
		if i>0:
			cards[i].med=0
			cards[i].hp=68.
		for frame in [6,17,26,37][i]:crowd[i].pose(cards[i],.03,0.,1.47,0.)
	await shot("treatment")
	for i in 4:
		var w=crowd[i].wardrobe
		if not w.equip_fitted("lower") or not w.equip_fitted("upper"):failures+=1
		for frame in 30:crowd[i].pose(cards[i],.04,0.,1.47,0.)
	cam.size=2.89
	cam.look_at(Vector3(0,.96,0))
	await shot("wardrobe")
	for i in 4:
		cards[i].stance="crouched"
		for j in 12:crowd[i].pose(cards[i],.033,0.,1.17,0.)
	await shot("outfit_crouch")
	for i in 4:
		cards[i].stance="standing"
		for j in 15:crowd[i].pose(cards[i],.033,0.,1.17,0.)
	for unit in crowd:
		unit.wardrobe.remove("lower")
		unit.wardrobe.remove("upper")
	cam.size=3.1
	cam.position=Vector3(3.8,4,6)
	cam.look_at(Vector3(0,.8,0))
	for i in 4:
		crowd[i].position.x=(i-1.5)*1.4
		crowd[i].actions.sample(crowd[i],["jab","block","open","crawl"][i],.55,1.5)
	await shot("preview")
	for i in 4:
		var actor=crowd[i]
		actor.actions.sample(actor,"fall",.15+i*.28,1.5)
	await shot("fall")
	print("Fallos vestuario ",failures)
	quit(1 if failures else 0)
