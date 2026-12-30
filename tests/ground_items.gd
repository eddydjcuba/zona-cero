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
			check(absf(node.position.y)<.001 and absf(node.get_meta("bottom"))<.002,"Apoyo exterior")
		check(arena.supplies.values().filter(func(n):return n.get_node("Acento").visible).size()==1,"Un acento")
		sim._loot(p)
		arena.sync_items(sim.snapshot(),p)
		await process_frame
		check(arena.supplies.size()==6,"Recoger libera un modelo")
		sim._items=[{"x":58.,"y":60.25,"type":"water","ready":0.}]
		p.x=58.
		p.y=61.6
		arena.sync_items(sim.snapshot(),p)
		check(arena.supplies.size()==1 and absf(arena.supplies.values()[0].position.y-.13)<.001,"Apoyo interior")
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
	app.sound.shutdown()
	print("ZC-03 ",profile," pruebas ",checks," errores ",errors)
	quit(int(errors>0))
