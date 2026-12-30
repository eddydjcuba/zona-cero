extends SceneTree
## Visual verification in the actual training arena.
const Traversal=preload("res://traversal.gd")
const DT=1.0/30.0
var app
var player
var output=OS.get_environment("TEMP").path_join("zc_posturas")
func _initialize():call_deferred("run")
func update():
	app.game.step(DT)
	app._receive(app.game.snapshot(),app.id)
	app.arena.render(app.state,app.me,DT,player.angle)
	app.hud.refresh(app.me,app.state)
	await process_frame
func capture(name:String):
	if app.menu.page == "pause": app._resume()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(name+".png"))
func input(action:String,dir:=Vector2.ZERO,lean:=0.0):
	app.game.input(app.id,{"action":action,"dx":dir.x,"dy":dir.y,"angle":player.angle,"lean":lean})
func place(at:Vector2,aim:float):
	player.x=at.x;player.y=at.y;player.angle=aim;player.stance="standing";player.stamina=100.0;player.intent={};player.action=""
	Traversal.reset(player)
	for i in 12:await update()
func run():
	DirAccess.make_dir_recursive_absolute(output)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size=Vector2i(1440,810)
	await process_frame
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false);app.set_physics_process(false);app.menu.set_process(false)
	app.graphics.apply_preset(0)
	app.game=app.Simulation.new(0,0);app.id=app.game.add("Posturas")
	player=app.game._players[app.id]
	app.game._equip(player,"rifle")
	app._receive(app.game.snapshot(),app.id)
	app.arena.zoom=3.8;app.arena.smooth_zoom=3.8
	await place(Vector2(64,71),0.0)
	input("",Vector2.ZERO,-1.0)
	for i in 12:await update()
	await capture("01_izquierda")
	input("",Vector2.ZERO,1.0)
	for i in 12:await update()
	await capture("02_derecha")
	input("posture")
	for i in 12:await update()
	input("",Vector2.ZERO,1.0)
	for i in 12:await update()
	await capture("03_agachado_inclinado")
	input("prone")
	for i in 43:await update()
	await capture("04_acostado")
	for i in 22:
		input("",Vector2.RIGHT)
		await update()
	await capture("05_arrastre")
	input("prone")
	for i in 43:await update()
	await capture("06_de_pie")
	for row in [["07_salto",Vector2(64,71),Vector2.RIGHT], ["08_valla",Vector2(70,71.3),Vector2.UP], ["09_vehiculo",Vector2(67.4,57.4),Vector2.RIGHT], ["10_caja",Vector2(58,66.8),Vector2.DOWN]]:
		await place(row[1],row[2].angle())
		input("jump",row[2])
		await update()
		var count:=0
		var captured:=false
		while player.traversal!="" and count<120:
			await update()
			if player.traverse_progress>=.52 and not captured:
				await capture(row[0]+"_en_movimiento")
				captured=true
			count+=1
		for i in 10:await update()
		await capture(row[0]+"_final")
		print(row[0]," final altura ",player.elevation," plataforma ",player.platform)
	app.sound.shutdown()
	print("Capturas del mapa: ",output)
	quit()
