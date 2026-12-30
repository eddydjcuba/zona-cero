extends SceneTree
## Smoke test of actual menu, isolated settings and all four render profiles.
const Settings=preload("res://graphics.gd")
var app
var checks=0
var failures=0
var prefix=OS.get_environment("TEMP").path_join("zc15_")
func _initialize():call_deferred("_run")
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func shot(title):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(prefix+title+".png")
func _run():
	# Stable PC reference frame even when the host desktop is in portrait mode.
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(1440,810)
	await process_frame
	var s=Settings.new()
	check(s.preset()==2,"Alto predeterminado")
	var cfg=ConfigFile.new()
	for i in 4:
		s.apply_preset(i)
		check(s.label("preset")==Settings.LEVELS[i],"Perfil")
		for key in Settings.VALUES:
			s.adjust(key,1)
			s.write(cfg)
			var copy=Settings.new()
			copy.restore(cfg)
			check(s.values==copy.values and copy.preset()==-1,"Personalizado "+key)
			s.adjust(key,-1)
			check(s.preset()==i,"Revertir "+key)
	var legacy=ConfigFile.new()
	legacy.set_value("video","sombras",false)
	s.restore(legacy)
	check(s.values.shadows==0,"Mantener ajustes existentes")
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.profile="user://test_profiles_"+str(Time.get_ticks_usec())+".cfg"
	app.config=ConfigFile.new()
	app._choose("settings")
	app._choose("video")
	app._choose("reset_video")
	await shot("settings")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=Vector2(app.menu.x+526,app.menu.y+144)
	app.menu._gui_input(click)
	check(app.graphics.preset()==3,"Flecha derecha selecciona Ultra")
	await shot("ultra_settings")
	var saved=ConfigFile.new()
	check(saved.load(app.profile)==OK,"Archivo de perfil")
	s.restore(saved)
	check(s.preset()==3,"Persistencia de Ultra")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(app.profile))
	var locations=[]
	var cover=[]
	for k in [3,0,1,2]:
		app.graphics.apply_preset(k)
		app.game=app.Simulation.new(0,0)
		app.id=app.game.add("Prueba")
		app._receive(app.game.snapshot(),app.id)
		app.set_physics_process(false)
		await shot("preset_"+str(k))
		var sky=app.arena.camera.environment.sky
		check((sky!=null)==(k!=0),"Cielo reflectante segun perfil "+str(k))
		if sky:check(sky.sky_material is PanoramaSkyMaterial and sky.sky_material.panorama!=null,"Panorama cargado")
		check(app.arena.actors[app.id].visual.scene_file_path.begins_with("res://models/adult_"),"Base modular en el perfil "+str(k))
		var trees=[]
		for n in app.arena.get_children():
			if n is MeshInstance3D and n.mesh in app.arena.trees.branches and n.scale.y>.7:
				trees.append(n.transform)
		var objects=[]
		for child in app.arena.get_children():
			if child is MeshInstance3D:
				var name=app.arena.field.meshes.find_key(child.mesh)
				if name!=null and (name.begins_with("stone") or name in ["locker","drum","bollard"]):
					objects.append([name,child.transform])
		if cover.is_empty():cover=objects
		check(not objects.is_empty() and objects==cover,"Coberturas PvP estables")
		if locations.is_empty():locations=trees
		check(trees==locations and not trees.is_empty(),"Árboles estables entre perfiles")
		check(app.arena.sun.shadow_enabled==(k!=0),"Sombras según perfil")
		check(is_equal_approx(root.scaling_3d_scale,Settings.RESOLUTION[app.graphics.values.scale]),"Escala 3D")
		check(root.msaa_3d==Settings.MSAA[app.graphics.values.aa],"Antialiasing")
		print("Perfil ",k," | escala ",root.scaling_3d_scale," | MSAA ",root.msaa_3d)
		if k==2:await check_tower()
		app._choose("home")
		await process_frame
		await process_frame
	app.sound.shutdown()
	await create_timer(.18).timeout
	print("Gráficos ",checks," comprobaciones, ",failures," fallos")
	quit(1 if failures else 0)

func check_tower():
	var towers=app.arena.obscurers.filter(func(ob):return not ob[3])
	check(towers.size()==1,"Torre de Antena")
	if towers.is_empty():return
	var mast=towers[0][0]
	var actor=app.game._players[app.id]
	for behind in [true,false]:
		actor.x=mast.position.x+(-3.0 if behind else 3.0)
		actor.y=mast.position.z-3.0
		app._receive(app.game.snapshot(),app.id)
		await shot("tower_behind" if behind else "tower_side")
		var lower=true
		var upper=true
		for piece in mast.get_children():
			var hidden=piece.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if piece.position.y<1.3:lower=lower and not hidden
			else:upper=upper and hidden==behind
		check(lower,"Conservar la base de la torre")
		check(upper,"Ocultar el mástil solo al tapar al jugador")
