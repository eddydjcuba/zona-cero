extends SceneTree
## Recorrido visual de desarrollo. No modifica las partidas guardadas.
var app
var actor
var preview=false
var started
var pic_prefix=OS.get_environment("TEMP").path_join("zc15_")
func _initialize():call_deferred("_setup")
func _setup():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(1440,810)
	await process_frame
	preview=OS.get_cmdline_user_args().has("--movie")
	if OS.get_cmdline_user_args().has("--old"):pic_prefix+="old_"
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.menu.set_process(false)
	var preset=0 if OS.get_cmdline_user_args().has("--light") else (3 if OS.get_cmdline_user_args().has("--ultra") else 2)
	app.graphics.apply_preset(preset)
	if preset==0:pic_prefix+="light_"
	if preset==3:pic_prefix+="ultra_"
	app.game=app.Simulation.new(0,0)
	app.id=app.game.add("Nómada")
	actor=app.game._players[app.id]
	app._receive(app.game.snapshot(),app.id)
	app.game.input(app.id,{"action":"loot"})
	app.game.step(1.0/30)
	started=Time.get_ticks_msec()
	if OS.get_cmdline_user_args().has("--carrier"):
		if not await _carrier():
			push_error("Fallo de equipamiento durante la partida")
			quit(1)
			return
	elif OS.get_cmdline_user_args().has("--detail"):await _detail()
	elif preview:await _movie()
	else:await _stills()
	app.sound.shutdown()
	for i in 5:await process_frame
	quit()
func _update(dt:float,aim:float):
	app._receive(app.game.snapshot(),app.id)
	app.arena.render(app.state,app.me,dt,aim)
	var screen=root.get_visible_rect().size
	app.hud.cursor=screen*.5+Vector2(cos(aim+PI/4),sin(aim+PI/4)*.602)*268.0
	app.hud.refresh(app.me,app.state)
	app.hud.hit=maxf(0,app.hud.hit-dt*4)
	app.toast_time-=dt
	if app.toast_time<=0:app.hud.toast=""
func _movie():
	var frames=OS.get_environment("ZC_MOVIE_FRAMES")
	app.arena.zoom=3.75
	app.arena.smooth_zoom=3.75
	actor.x=63.9
	actor.y=71
	for i in range(330):
		var aim=-PI/2
		var move=Vector2.ZERO
		var action=""
		var sprint=false
		if i>16 and i<79:move=Vector2.UP
		if i>=79 and i<105:move=Vector2.RIGHT
		if i>=79:aim=lerp_angle(-PI/2,0,clampf((i-79)/26.0,0,1))
		if i==36:app.arena.zoom=8.6
		if i==91:
			# Place a normal infected down the unobstructed lane for the range test.
			var enemy=app.game._players[app.game._add("Infectado",true,true)]
			enemy.x=73.
			enemy.y=actor.y
			enemy.rethink=0.
		if i>=112 and i<120:aim=0.
		if i==124:action="reload"
		if i>=125 and i<172:move=Vector2.LEFT
		if i>=171 and i<188:aim=lerp_angle(0,PI,clampf((i-171)/17.0,0,1))
		if i>=188:aim=PI
		if i==192:app.arena.zoom=6.6
		if i==251:app.arena.zoom=3.8
		if i>=192 and i<252:
			sprint=true
			move=Vector2.LEFT
		if i>=252:aim=lerp_angle(PI,PI/2,clampf((i-252)/18.0,0,1))
		if i>=269 and i<317:move=Vector2.DOWN
		app.game.input(app.id,{"dx":move.x,"dy":move.y,"angle":aim,"sprint":sprint,"action":action,"fire":i>=112 and i<120})
		app.game.step(1.0/30)
		_update(1.0/30,aim)
		await process_frame
		if not frames.is_empty():
			root.get_texture().get_image().save_jpg(frames.path_join("cam%04d.jpg"%i),.98)
	print("Recorrido 11 s. Bajas ",actor.kills," munición ",app.me.mag," salud ",actor.hp)
func _stills():
	for row in [[63,65,16,"cross"],[61.4,63.5,11,"cabin"],[58,58.5,12,"inside"],[52,70,15,"woods"],[36,33,17,"valley"],[65,20,16,"clinic"]]:
		actor.x=float(row[0])
		actor.y=float(row[1])
		app.arena.zoom=row[2]
		app.arena.smooth_zoom=row[2]
		for i in 5:
			_update(.033,-.58)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pic_prefix+row[3]+".png")
	for i in 72:
		actor.x=63.0
		actor.y=65-i*.1
		_update(.033,-PI*.5)
		if i==10:started=Time.get_ticks_msec()
		await process_frame
	print("Route FPS ",61000.0/(Time.get_ticks_msec()-started)," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func _carrier()->bool:
	app.hud.hide()
	var gear=app.game._items.filter(func(item):return item.type=="armor")
	if gear.is_empty():return false
	actor.x=gear[0].x
	actor.y=gear[0].y
	app.arena.zoom=3.1
	app.arena.smooth_zoom=3.1
	for state in ["base","armor","spent"]:
		if state=="armor":
			app.game.input(app.id,{"action":"loot"})
			app.game.step(1./30)
		elif state=="spent":
			actor.armor=0
		for i in 5:
			_update(.067,.41)
			await process_frame
		var unit=app.arena.actors[app.id]
		print(state," | ",unit.visual.scene_file_path," | ",actor.armor," | ",unit._carrier!=null)
		if (actor.armor>0)!=(state=="armor") or (unit._carrier!=null)!=(state=="armor"):return false
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pic_prefix+state+".png")
	return true

func _detail():
	app.hud.hide()
	for row in [[63,65,14.8,"site",-.7],[68.28,60.51,5.6,"truck",.22],[67.51,60.88,3.15,"pilot",.27],[66.83,60.76,3.9,"pack",3.56],[60.86,63.15,10,"cabin",.28],[58,58.5,9,"room",-.1],[53,67,9,"cache",.2],[52,70,12,"woods",1.6],[65,20,16,"clinic",.42]]:
		actor.x=float(row[0])
		actor.y=float(row[1])
		app.arena.zoom=row[2]
		app.arena.smooth_zoom=row[2]
		for i in 3:
			_update(.13,row[4])
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pic_prefix+row[3]+".png")
		print("Detalle ",row[3])
