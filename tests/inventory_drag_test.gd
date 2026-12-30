extends SceneTree
var app
var ui
var failed:=false

func _initialize():
	call_deferred("run")

func drag(start:Vector2,end:Vector2,rotate:=false):
	var down:=InputEventMouseButton.new()
	down.position=start
	down.button_index=MOUSE_BUTTON_LEFT
	down.pressed=true
	root.push_input(down,true)
	var motion:=InputEventMouseMotion.new()
	motion.position=end
	motion.relative=end-start
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	if rotate:
		var key:=InputEventKey.new()
		key.pressed=true
		key.keycode=KEY_SPACE
		root.push_input(key,true)
	await process_frame
	down.position=end
	down.pressed=false
	root.push_input(down,true)
	app.inventory_system._refresh_inventory()
	for i in 4: await process_frame
	print(app.me.layout," ",app.me.belt)

func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		failed=true

func cell(x:int,y:int)->Vector2:
	return ui.bag_grid.global_position+Vector2(x+.5,y+.5)*ui.cell_size_px

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size=Vector2i(1280,720)
	await process_frame
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.menu.set_process(false)
	app.graphics.apply_preset(0)
	app.game=app.Simulation.new(0,0)
	app.id=app.game.add("Prueba")
	app._receive(app.game.snapshot(),app.id)
	var system=app.inventory_system
	system.set_enabled(true)
	system.open_inventory()
	ui=system.inventory
	for i in 8: await process_frame
	var hands=ui.hands_panel.get_global_rect().get_center()
	var belt=app.HUD.belt_rect(ui.size,0).get_center()
	var key=app.HUD.belt_rect(ui.size,7).get_center()
	var holster=ui.equipment_controls.belt.get_global_rect().get_center()
	await drag(hands,cell(6,0),true)
	check(app.me.layout.get("r6")=="pistol","girar y guardar")
	await drag(cell(6,1),holster)
	check(app.me.layout.get("belt")=="pistol","equipar en funda")
	await drag(belt,key)
	check(app.me.belt[7]=="pistol","reordenar cinturón")
	await drag(key,hands)
	check(app.me.weapon=="pistol","cinturón a manos")
	var tiles=ui.vicinity_items.get_child(0).get_child(0)
	for tile in tiles.get_children():
		if tile.get_meta("item")=="rifle":
			await drag(tile.get_global_rect().get_center(),cell(0,3))
			break
	check(app.me.layout.get("b24")=="rifle","recogida desde cercanía")
	app.hud.refresh(app.me,app.state)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("zc-inventory-drag.png"))
	print("Arrastre en entrenamiento: ", "FAIL" if failed else "PASS")
	app.sound.shutdown()
	quit(int(failed))

