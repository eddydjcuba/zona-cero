extends SceneTree
const DT=1.0/30.0
var app
var player
var folder=OS.get_environment("TEMP").path_join("zc_agarres_juego")
func _initialize():call_deferred("run")
func frame(aiming:bool,fire:=false):
	app.game.input(app.id,{"aiming":aiming,"fire":fire,"angle":0.0})
	app.game.step(DT)
	app._receive(app.game.snapshot(),app.id)
	app.arena.render(app.state,app.me,DT,0.0)
	app.hud.refresh(app.me,app.state)
	await process_frame
func capture(name:String):
	if app.menu.page=="pause":app._resume()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func run():
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size=Vector2i(1440,810)
	await process_frame
	app=load("res://main.tscn").instantiate();root.add_child(app)
	app.set_process(false);app.set_physics_process(false);app.menu.set_process(false)
	app.graphics.apply_preset(0)
	app.game=app.Simulation.new(0,0);app.id=app.game.add("Agarres")
	player=app.game._players[app.id]
	player.x=64.0;player.y=71.0
	app._receive(app.game.snapshot(),app.id)
	app.arena.zoom=4.0;app.arena.smooth_zoom=4.0
	for gun in ["pistol","rifle","shotgun"]:
		if gun != "pistol":app.game._equip(player,gun)
		for i in 16:await frame(false)
		await capture(gun+"_descanso")
		for i in 16:await frame(true)
		await capture(gun+"_apuntando")
		var before:int=player.guns[gun].mag
		await frame(true,true)
		await frame(true)
		await capture(gun+"_retroceso")
		print(gun," munición ",before," -> ",player.guns[gun].mag," retroceso ",app.arena.actors[app.id]._kick)
		app.game._reload(player)
		for i in 4:
			for j in roundi(app.game.weapons[gun].reload*6):await frame(false)
			await capture(gun+"_recarga_"+str(i))
		for i in 20:await frame(false)
	app.game._equip(player,"rifle")
	await frame(false)
	app.inventory_system.set_enabled(true);app.inventory_system.open_inventory()
	for i in 18:await process_frame
	if app.menu.page=="pause":
		app._resume();app.inventory_system.set_enabled(true);app.inventory_system.open_inventory()
		for i in 8:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("inventario_rifle.png"))
	print("Capturas del juego: ",folder)
	app.inventory_system.set_enabled(false)
	var other = app.game.add("Cobertura")
	var target = app.game._players[other]
	app.arena.zoom=18.0;app.arena.smooth_zoom=18.0
	player.x=58.0
	player.y=56.0
	target.x=58.0
	var passed := true
	for y in [54.0,57.0]:
		target.y=y
		await frame(false)
		await capture("vision_"+str(y))
		var expected: bool = y>55.0
		var actor_visible: bool = app.arena.actors[other].visible
		app.arena.sync_items({"loot":[{"x":58.0,"y":y,"type":"food"}]},app.me)
		var item_visible: bool = not app.arena.supplies.is_empty()
		print("Pared y=",y," personaje=",actor_visible," objeto=",item_visible)
		passed = passed and actor_visible==expected and item_visible==expected
	app.sound.shutdown();quit(0 if passed else 1)
