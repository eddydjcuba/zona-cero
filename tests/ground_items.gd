extends SceneTree
## ZC-03. Carpeta de capturas en ZC03_FRAMES. Usar -- --ultra y --baseline.
var app
var errors=0
var checks=0
var args=OS.get_cmdline_user_args()
var before="--baseline" in args
var profile="Ultra" if "--ultra" in args else "Bajo"

func check(ok,label):
	checks+=1
	if not ok:
		errors+=1
		push_error(label)

func _initialize():run.call_deferred()

func floor_y(node):
	var model=node.get_child(0)
	var parts=model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D:parts.append(model)
	var y=INF
	for part in parts:
		for surface in part.mesh.get_surface_count():
			for vertex in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				y=minf(y,(part.global_transform*vertex).y)
	return y

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(1280,720)
	await process_frame
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.menu.set_process(false)
	app.graphics.apply_preset(3 if profile=="Ultra" else 0)
	app.game=app.Simulation.new(0,0)
	app.id=app.game.add("Paso Norte")
	var sim=app.game
	var p=sim._players[app.id]
	p.x=64.
	p.y=65.4
	var kinds=["med","rifle","shotgun","ammo","water","armor","food"]
	sim._items.clear()
	for i in kinds.size():
		var at=Vector2(65.,66.4)+Vector2(1,-1)*(i-3)*.99
		sim._items.append({"x":at.x,"y":at.y,"type":kinds[i],"ready":0.})
	app._receive(sim.snapshot(),app.id)
	var arena=app.arena
	var frame=app.state
	var folder=OS.get_environment("ZC03_FRAMES")
	for zoom in [7,14]:
		arena.zoom=float(zoom)
		arena.smooth_zoom=float(zoom)
		for i in 4:
			app._process(1./30.)
			await process_frame
		check(arena.supplies.size()==7,"Siete modelos")
		if not folder.is_empty() and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var file=("Antes" if before else "Despues")+profile+str(zoom)+".png"
			check(root.get_texture().get_image().save_png(folder.path_join(file))==OK,file)
	var samples=[]
	var start=Time.get_ticks_usec()
	var far={"x":120.,"y":119.,"stance":"standing"}
	var count=arena.get_child_count()
	for n in 10:
		var tick=Time.get_ticks_usec()
		arena.sync_items(frame,far)
		await process_frame
		check(arena.supplies.is_empty() and arena.get_child_count()==count-7,"Salir "+str(n))
		arena.sync_items(frame,p)
		arena.sync_items(frame,p)
		await process_frame
		check(arena.supplies.size()==7 and arena.get_child_count()==count,"Volver "+str(n))
		samples.append((Time.get_ticks_usec()-tick)*.001)
	var elapsed=(Time.get_ticks_usec()-start)*.001
	samples.sort()
	print(profile," nodos ",count," -> ",arena.get_child_count()," ms ",elapsed," muestras ",samples," pico RAM Godot ",OS.get_static_memory_peak_usage())
	if not before:
		for node in arena.supplies.values():
			check(absf(floor_y(node))<.002,"Apoyo exterior")
		check(arena.supplies.values().filter(func(n):return n.get_node("Acento").visible).size()==1,"Un acento")
		sim._loot(p)
		arena.sync_items(sim.snapshot(),p)
		await process_frame
		check(arena.supplies.size()==6,"Recoger libera un modelo")
		sim._items=[{"x":58.,"y":60.25,"type":"water","ready":0.}]
		p.x=58.
		p.y=61.6
		arena.sync_items(sim.snapshot(),p)
		check(arena.supplies.size()==1 and absf(floor_y(arena.supplies.values()[0])-.13)<.002,"Apoyo interior")
		p.x=55.
		sim._items[0].x=55.
		arena.sync_items(sim.snapshot(),p)
		check(arena.supplies.is_empty(),"Ocultar tras muro")
		var water=p.water
		sim._loot(p)
		check(p.water==water,"Muro impide recoger")
		p.x=58.
		sim._items[0].x=58.
		sim._loot(p)
		check(p.water==water+1,"Recoger por puerta")
		p.y=60.25
		sim._items=[{"x":58.,"y":61.6,"type":"water","ready":0.}]
		arena.sync_items(sim.snapshot(),p)
		check(arena.supplies.size()==1 and arena.supplies.values()[0].get_node("Acento").visible,"Selección desde dentro")
		sim._loot(p)
		check(p.water==water+2,"Recoger desde dentro")
		sim._items.clear()
		p.x = 63.0
		p.y = 65.0
		sim._equip(p,"rifle")
		for rounds in [4,0]:
			p.guns.rifle = {"mag":rounds,"reserve":0}
			sim._drop(p,"rifle",Vector2(1.2,0))
		app.hud.toast=""
		var pair = sim.snapshot()
		app._receive(pair,app.id)
		arena.zoom=7.
		arena.smooth_zoom=7.
		for i in 6:
			app._process(1./30.)
			await process_frame
		if not folder.is_empty() and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(folder.path_join("Par"+profile+".png"))==OK,"Captura de fusiles")
		arena.sync_items(pair,p)
		await process_frame
		var ids = arena.supplies.keys()
		ids.sort()
		print("Fusiles ",ids)
		check(ids.size()==2 and arena.supplies[ids[0]].get_node("Acento").visible,"Dos nodos, menor ID elegido")
		check(is_equal_approx(floor_y(arena.supplies[ids[0]]),arena.supply_bounds.rifle.size.y),"Estuche superior apoyado")
		arena.sync_items(pair,far)
		await process_frame
		pair.loot.reverse()
		arena.sync_items(pair,p)
		check(arena.supplies.has_all(ids) and arena.supplies.size()==2,"Mismos IDs tras volver")
		pair.loot = pair.loot.filter(func(it):return it.item_id == ids[1])
		arena.sync_items(pair,p)
		check(arena.supplies.keys()==[ids[1]],"Retirar solo un nodo")
		pair.loot[0].x += 0.5
		arena.sync_items(pair,p)
		check(is_equal_approx(arena.supplies[ids[1]].position.x,64.7),"Traslado sin cuadro intermedio")
	app.sound.shutdown()
	print("ZC-05 ",profile," pruebas ",checks," errores ",errors)
	quit(int(errors>0))
