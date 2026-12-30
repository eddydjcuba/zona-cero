extends SceneTree
var failed=false
func _initialize():
	check.call_deferred()

func expect(ok,label):
	if not ok:
		failed=true
		push_error(label)
	else: print("PASS ",label)

func transfer(main,source,destination):
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	mouse.position=source.get_global_rect().get_center()
	main.hud._input(mouse)
	mouse.pressed=false
	mouse.position=destination.get_global_rect().get_center()
	main.hud._input(mouse)
	main._receive(main.game.snapshot(),main.id)
	main.hud.refresh(main.me,main.state)

func capture(label):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	expect(img.save_png("user://BahiaLocal"+label+".png")==OK,label)

func check():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(1280,720)
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._choose("local")
	main._choose("body")
	expect(main.menu.local_body==1,"Selector local")
	await capture("Menu")
	await main._choose("bahia")
	await physics_frame
	if not main.game or not main.arena:
		push_error("No inició Bahía")
		quit(1)
		return
	main.set_physics_process(false)
	var sim=main.game
	var map=main.bay_map
	var p=sim._players[main.id]
	expect(sim._players.size()==23 and not main.online and map.integrated,"Partida local")
	expect(main.arena.actors[main.id].appearance==1,"Modelo elegido en partida")
	expect(map.rooms.size()==388 and sim._free(sim._pos(p)),"Aparición libre")
	await process_frame
	if main.menu.page=="pause": main._resume()
	expect(main.hud.visible and not main.menu.visible,"HUD activo")
	var actor=main.arena.actors[main.id]
	var outfit=actor.wardrobe
	expect(actor.visual.scene_file_path.ends_with("adult_ines.glb") and outfit.worn.is_empty(),"Base adulta sin equipo")
	await capture("Inicio")
	main.hud.refresh(main.me,main.state)
	var panel_event=InputEventKey.new()
	panel_event.keycode=KEY_TAB
	panel_event.pressed=true
	main.firing=true
	main.hud._input(panel_event)
	expect(main.hud.inventory_open and not main.firing,"Tab abre el inventario y corta el disparo")
	await process_frame
	await capture("Inventario")
	var panel=main.hud.inventory
	transfer(main,panel.hands_panel,panel.equipment_controls.belt)
	expect(p.layout.get("belt")=="pistol" and p.weapon=="","Guardar pistola desde las manos")
	await process_frame
	await capture("Cinturon")
	transfer(main,panel.equipment_controls.belt,panel.vicinity_panel)
	expect(not p.guns.has("pistol"),"Soltar al mundo real")
	await process_frame
	await capture("Suelo")
	var tiles=panel.vicinity_items.get_child(0).get_child(0)
	for tile in tiles.get_children():
		if tile.get_meta("item")=="pistol":
			transfer(main,tile,panel.hands_panel)
			break
	expect(p.weapon=="pistol" and p.guns.has("pistol"),"Recuperar arma por arrastre")
	panel_event.keycode=KEY_ESCAPE
	main.hud._input(panel_event)
	expect(not main.hud.inventory_open and not main.menu.visible,"Esc vuelve a la partida")
	# Place a snapshot of each live role in view without changing simulation spawns.
	var roster=sim.snapshot()
	var seen={}
	for row in roster.players:
		if not row.bot or seen.has(row.species):continue
		var offset=Vector2.from_angle(seen.size()*TAU/7.)*4.
		row.x=p.x+offset.x
		row.y=p.y+offset.y
		row.angle=(-offset).angle()
		seen[row.species]=row.id
	roster.pools=[{"x":p.x+1.7,"y":p.y,"radius":1.15}]
	main.set_process(false)
	for tick in 6:main.arena.render(roster,main.me,.033,0.)
	expect(seen.size()==7 and seen.values().all(func(id):return main.arena.actors[id].get_script()==preload("res://bahia/fauna_actor.gd")),"Siete roles en Bahía")
	expect(main.arena.pools.size()==1,"Charco en el mapa")
	await capture("Fauna")
	main.arena.render(main.state,main.me,.033,0.)
	main.set_process(true)
	expect(main.arena.pools.is_empty(),"Retirar charco")
	expect(outfit.equip_fitted("upper") and outfit.equip_fitted("lower"),"Dos prendas en partida")
	await capture("Prendas")
	outfit.remove("lower")
	outfit.remove("upper")
	expect(outfit.worn.is_empty(),"Retorno a ropa interior")
	main.hud.show_map=true
	main.hud.queue_redraw()
	await process_frame
	await capture("Atlas")
	main.hud.show_map=false
	var water=p.water
	var start=sim._pos(p)
	sim.input(p.id,{"dx":1,"action":"loot","fire":true,"angle":0})
	sim.step(1./30.)
	expect(p.water==water+1,"Recogida")
	expect(p.guns.pistol.mag==11,"Disparo")
	expect(p.x>start.x and p.thirst<100,"Movimiento y desgaste")
	var z=InputEventKey.new()
	z.keycode=KEY_Z
	z.pressed=true
	main._unhandled_input(z)
	expect(main.pending=="prone","Tecla Z")
	var right=InputEventMouseButton.new()
	right.button_index=MOUSE_BUTTON_RIGHT
	right.pressed=true
	main._unhandled_input(right)
	expect(main.aiming,"Apuntado sostenido")
	sim.input(p.id,{"action":main.pending,"aim":main.aiming})
	main._reset_input()
	sim.step(1./30.)
	expect(not main.aiming and p.stance=="prone" and p.aiming,"Tumbarse y cancelar entrada")
	var begin=p.x
	for tick in 15:
		sim.input(p.id,{"dx":1,"sprint":true})
		sim.step(1./30.)
	expect(absf(p.x-begin-.485)<.002 and not p.aiming,"Arrastre sin sprint")
	sim.input(p.id,{"aim":true,"fire":true})
	sim.step(1./30.)
	expect(p.guns.pistol.mag==10 and p.aiming,"Disparo tumbado")
	main._receive(sim.snapshot(),p.id)
	for frame in 24:actor.pose(main.me,.033,0.,.25,0.)
	expect(actor.prone_mix>.99 and actor.aim_mix>.99,"Postura y arma")
	await capture("Tumbado")
	for key in ["crouch","crouch","prone","prone"]:
		sim.input(p.id,{"action":key})
		sim.step(1./30.)
	expect(p.stance=="standing","Volver a pie")
	sim.input(p.id,{"action":"reload"})
	for tick in 16:
		sim.step(1./30.)
		main._receive(sim.snapshot(),p.id)
		actor.pose(main.me,1./30.,0.,p.angle,0.)
	main.hud.refresh(main.me,main.state)
	expect(main.hud._p.reload>0. and is_equal_approx(main.hud._p.reload,p.reload) and actor._reload>.8,"Recarga en HUD y manos")
	await capture("Recarga")
	for tick in 27:sim.step(1./30.)
	main._receive(sim.snapshot(),p.id)
	main.hud.refresh(main.me,main.state)
	expect(main.hud._p.reload==0. and p.guns.pistol.mag==12,"Contador y cargador al terminar")
	p.shield=0.
	sim._damage(p,null,70)
	main._receive(sim.snapshot(),p.id)
	for frame in 14:actor.pose(main.me,.033,0.,p.angle,0.)
	expect(actor.actions.bleeding>0. and actor.actions.limp>0.,"Herida y cojera")
	sim.input(p.id,{"action":"med"})
	sim.step(1./30.)
	main._receive(sim.snapshot(),p.id)
	for frame in 23:
		sim.step(1./30.)
		main._receive(sim.snapshot(),p.id)
		actor.pose(main.me,.033,0.,p.angle,0.)
	expect(not actor._held.transform.is_equal_approx(Transform3D.IDENTITY),"Arma guardada durante la cura")
	expect(actor.wrap!=null and actor.wrap.visible and actor.actions.bleeding==0.,"Venda tras consumir botiquin")
	await capture("Vendaje")
	var room=map.rooms[0]
	var dir=-room.room.global_basis.z
	var inside=room.door+dir*(room.z+1.55)
	var blocked=room.door+dir*(room.z*2+1.55)
	expect(not sim._free(Vector2(blocked.x,blocked.z)),"Pared sólida")
	map.cutaway(inside)
	expect(room.room.visible and not room.shell.visible,"Recorte interior")
	p.x=inside.x
	p.y=inside.z
	main._receive(sim.snapshot(),p.id)
	for tick in 6:await process_frame
	await capture("Interior")
	if DisplayServer.get_name()!="headless":
		var room_image=root.get_texture().get_image()
		var dims=room_image.get_size()
		var shadow=room_image.get_pixel(dims.x/2,dims.y/8)
		expect(shadow.v>.04 and shadow.s<.55,"Exterior atenuado conserva paisaje")
		expect(room_image.get_pixel(dims.x/2,dims.y/2).v>.1,"Centro del interior visible")
		var occluded=sim.snapshot()
		var hidden=occluded.players.filter(func(row):return row.bot)[0]
		var outside=blocked+dir*1.5
		hidden.x=outside.x
		hidden.y=outside.z
		hidden.alive=true
		main.arena.render(occluded,main.me,.033,p.angle)
		expect(not main.arena.actors[hidden.id].visible,"Enemigo tras la fachada oculto")
		main.arena.sync_items({"loot":[{"x":outside.x,"y":outside.z,"type":"med"}]},main.me)
		expect(main.arena.supplies.is_empty(),"Sin loot tras la fachada")
	sim._damage(p,null,200)
	main._receive(sim.snapshot(),p.id)
	main.arena.render(main.state,main.me,.35,p.angle)
	expect(main.arena.actors[p.id].fall_time>0,"Caída")
	sim.input(p.id,{"action":"respawn"})
	expect(p.alive and sim._free(sim._pos(p)),"Reaparición")
	main._choose("home")
	await process_frame
	expect(not main.arena and not main.game and not main.bay_map and not main.hud.local_bay,"Salida")
	main._choose("offline")
	expect(main.game.world.size==128 and not main.arena.local_bay,"Entrenamiento original")
	expect(main.arena.camera.environment.sky==null,"Sin panorama antes de dibujar el entrenamiento")
	main._leave()
	main.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
