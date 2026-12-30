extends SceneTree
# Run in a focused desktop window with --script res://tests/mobile_controls_test.gd -- --mobile-test
func _initialize(): call_deferred("test")
func test():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.graphics.apply_preset(0)
	app.game=app.Simulation.new(0,0)
	app.id=app.game.add("Touch")
	app._receive(app.game.snapshot(),app.id)
	await process_frame
	app._process(.033)
	await process_frame
	await process_frame
	var start=Vector2(app.me.x,app.me.y)
	var mag=app.me.mag
	var w=root.get_visible_rect().size.x
	for i in 2:
		var touch=InputEventScreenTouch.new()
		touch.index=i
		touch.pressed=true
		touch.position=Vector2(w*(.2 if i==0 else .8),360)
		root.push_input(touch,true)
		var motion=InputEventScreenDrag.new()
		motion.index=i
		if i==1:
			motion.position=touch.position+Vector2(38,0)
			root.push_input(motion,true)
			app._physics_process(1./30.)
			print("AIM ONLY ",app.me.aiming," ",app.me.mag==mag)
			assert(app.me.aiming and app.me.mag==mag)
		motion.position=touch.position+Vector2(86,0)
		root.push_input(motion,true)
	for i in 5: app._physics_process(1./30.)
	var dist=start.distance_to(Vector2(app.me.x,app.me.y))
	var hit=mag>app.me.mag and app.me.aiming
	for i in 2:
		var release=InputEventScreenTouch.new()
		release.index=i
		release.pressed=false
		root.push_input(release,true)
	app._physics_process(1./30.)
	var released=not app.me.aiming and app.touch_move.is_zero_approx() and app.touch_aim.is_zero_approx()
	print("SIM TOUCH: focus=",root.has_focus()," distance=",dist," mag=",mag," -> ",app.me.mag," aim_fire=",hit," released=",released)
	var pad = app.mobile_controls
	var ok = true
	for label in ["RECARGAR","SALTAR","IZQ","POSTURA","MOCHILA","+","CERRAR","MAPA","MAPA"]:
		pad._layout()
		if not pad.buttons.has(label) or not root.has_focus():
			push_error("Control no disponible o foco perdido: "+label)
			ok=false
			break
		var event=InputEventScreenTouch.new()
		event.position=pad.buttons[label].get_center()
		event.index=3
		if label=="MOCHILA":
			app.touch_move=Vector2.RIGHT
			app.touch_aim=Vector2.LEFT
		event.pressed=true
		root.push_input(event,true)
		if label=="IZQ": ok=ok and app.mobile_lean==-1
		event.pressed=false
		root.push_input(event,true)
		print(label," ",app.pending," inv=",app._inventory_is_open()," map=",app.hud.show_map)
		if label=="MOCHILA": ok=ok and app._inventory_is_open() and app.touch_move==Vector2.ZERO and app.touch_aim==Vector2.ZERO
		if label=="POSTURA": ok=ok and app.pending=="posture"
		if label=="SALTAR": ok=ok and app.pending=="jump"
		if label=="RECARGAR": ok=ok and app.pending=="reload"
		await process_frame
	ok=ok and not app._inventory_is_open() and not app.hud.show_map and app.mobile_lean==0
	print("MOBILE BUTTONS ",ok)
	app.sound.shutdown()
	quit(0 if ok and dist>.05 and hit and released else 1)

