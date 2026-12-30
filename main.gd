extends Node
const Network=preload("res://network.gd")
const Simulation=preload("res://sim.gd")
const Arena=preload("res://arena.gd")
const Menu=preload("res://menu.gd")
const HUD=preload("res://hud.gd")
const Sound=preload("res://sound.gd")
const InventoryIntegration=preload("res://inventory_integration.gd")
var inventory_system
var mobile_controls
var mobile_lean := 0
var mobile := OS.has_feature("android") or OS.get_cmdline_user_args().has("--mobile-test")

const ACTIONS={KEY_F:"loot",KEY_R:"reload",KEY_1:"key0",KEY_2:"key1",KEY_3:"key2",KEY_4:"key3",KEY_5:"key4",KEY_6:"key5",KEY_7:"key6",KEY_8:"key7",KEY_9:"key8",KEY_0:"key9",KEY_SPACE:"jump"}
const POSTURE_HOLD_MS := 430
var _posture_pressed_at := -1
var _posture_hold_sent := false
var net=Network.new()
var config=ConfigFile.new()
var graphics
var closing=false
var sound
var menu
var hud
var arena
var game
var me:Dictionary={}
var state:Dictionary={}
var pending=""
var online=false
var dedicated=false
var firing=false
var aiming=false
var tap=false
var timer=0.0
var last_seq=-1
var toast_time=0.0
var id=0
var killer=""
var args=OS.get_cmdline_user_args()
var token=""
var local_key="principal"
var profile="user://ajustes.cfg"
var mouse_aim=0.0
var touch_move=Vector2.ZERO
var touch_aim=Vector2.ZERO
var sticks={}

func _ready():
	add_child(net)
	dedicated=args.has("--server")
	if dedicated:
		var err=net.serve()
		if err!=OK:
			printerr("No se pudo iniciar el servidor UDP 27740. ",error_string(err))
			get_tree().quit(1)
			return
		print("Zona Cero | Servidor dedicado activo | UDP 27740 | 16 plazas")
		for address in IP.get_local_addresses():
			if address.contains(".") and not address.begins_with("127."): print("Red local  ",address)
		return
	sound=Sound.new()
	add_child(sound)
	get_tree().auto_accept_quit=false
	get_window().close_requested.connect(_quit)
	graphics=preload("res://graphics.gd").new()
	var layer=CanvasLayer.new()
	layer.layer=20
	add_child(layer)
	hud=HUD.new()
	layer.add_child(hud)
	hud.hide()
	hud.toast=""
	menu=Menu.new()
	layer.add_child(menu)
	inventory_system=InventoryIntegration.new()
	add_child(inventory_system)
	inventory_system.move_requested.connect(_inventory_move)
	inventory_system.inventory_opened.connect(_reset_input)
	inventory_system.inventory_closed.connect(_reset_input)
	inventory_system.inventory_opened.connect(func(): hud.inventory_open = true)
	inventory_system.inventory_closed.connect(func(): hud.inventory_open = false)
	if mobile:
		var overlay := CanvasLayer.new()
		overlay.layer = 25
		add_child(overlay)
		mobile_controls = preload("res://mobile_controls.gd").new()
		mobile_controls.app = self
		overlay.add_child(mobile_controls)
	if args.has("--guest"):
		local_key="invitado"
		profile="user://invitado.cfg"
	config.load(profile)
	menu.nickname.text=config.get_value(local_key,"nombre","Nómada" if local_key=="principal" else "Invitado")
	menu.ip.text=config.get_value(local_key,"ip","127.0.0.1")
	graphics.restore(config)
	menu.graphics=graphics
	menu.volume=config.get_value("sonido","volumen",.65)
	sound.set_volume(menu.volume)
	sound.ambient("menu")
	menu.select.connect(_choose)
	menu.hover.connect(func():sound.play_sfx("hover"))
	net.received.connect(_receive)
	net.failed.connect(_failed)
	if args.has("--training"): _choose("offline")
	if args.has("--connect"): _choose("connect")

func _quit():
	if closing:return
	closing=true
	set_physics_process(false)
	set_process(false)
	net.leave()
	sound.shutdown()
	await get_tree().create_timer(.18).timeout
	get_tree().quit()

func _choose(key):
	if closing:return
	if key.begins_with("next:") or key.begins_with("prev:") or key=="reset_video":
		if key=="reset_video":graphics.apply_preset(2)
		else:graphics.adjust(key.get_slice(":",1),1 if key.begins_with("next:") else -1)
		sound.play_sfx("click")
		graphics.write(config)
		config.save(profile)
		return
	if key!="volume": sound.play_sfx("click")
	match key:
		"home":
			_leave()
			menu.set_page("home")
		"network","settings","help","video":menu.set_page(key)
		"exit":_quit()
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"volume":
			sound.set_volume(menu.volume)
			config.set_value("sonido","volumen",menu.volume)
			config.save(profile)
		"connect":
			var address=menu.ip.text.strip_edges()
			if not address.is_valid_ip_address() and address!="localhost":
				menu.status="Escribe la dirección IP de tu servidor."
				return
			var identity=local_key+"_"+address.sha256_text()
			token=config.get_value(identity,"id","")
			if token.length()!=64: token=Crypto.new().generate_random_bytes(32).hex_encode()
			config.set_value(identity,"id",token)
			config.set_value(local_key,"nombre",menu.nickname.text)
			config.set_value(local_key,"ip",address)
			config.save(profile)
			menu.set_page("connecting")
			online=true
			if net.join_server(address,menu.nickname.text,token)!=OK: _failed("No se pudo abrir la conexión.")
		"offline":
			game=Simulation.new()
			id=game.add(menu.nickname.text)
			_receive(game.snapshot(),id)
		"resume":
			_resume()
		"respawn":
			pending="respawn"

func _resume():
	menu.set_page("")
	hud.show_map=false
	hud.show()
	# Keep aiming available through the system pointer without drawing a HUD reticle.
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	_reset_input()
	killer=""

func _reset_input():
	tap=false
	firing=false
	aiming=false
	mobile_lean = 0
	if is_instance_valid(mobile_controls): mobile_controls.held.clear()
	sticks.clear()
	touch_move=Vector2.ZERO
	touch_aim=Vector2.ZERO
	pending=""
	_posture_pressed_at=-1
	_posture_hold_sent=false

func _leave():
	if is_instance_valid(inventory_system):inventory_system.set_enabled(false)
	net.leave()
	if arena:
		arena.queue_free()
		arena=null
	sound.ambient("menu")
	game=null
	me={}
	state={}
	last_seq=-1
	online=false
	timer=0
	hud.hide()
	hud.toast=""
	toast_time=0
	_reset_input()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _failed(reason):
	_leave()
	menu.set_page("network")
	menu.status=reason

func _receive(frame:Dictionary,who:int):
	var current={}
	for p in frame.players:
		if p.id==who:
			current=p
			break
	if current.is_empty():return
	id=who
	var old=me
	me=current
	state=frame
	if is_instance_valid(inventory_system):
		inventory_system.update_state(me,state)
	if not arena:
		arena=Arena.new()
		arena.online=online
		graphics.apply(get_viewport(),arena)
		add_child(arena)
		arena.footfall.connect(_walk)
		arena.danger.connect(_infected)
		hud.online=online
		sound.ambient("game")
		_resume()
		arena.render(state,me,.016,me.angle)
		print("Entrada al mapa. Jugador ",id,". Red ",online)
	if not old.is_empty():
		if me.hp<old.hp:
			sound.play_sfx("hurt")
		if me.reload>0 and old.reload==0:sound.play_sfx("reload")
		if me.alive and not old.alive:_resume()
	arena.sync_items(frame,me)
	var fresh=last_seq<0
	if fresh:last_seq=0
	for e in frame.events:
		if e.seq<=last_seq:continue
		last_seq=e.seq
		if not fresh:_event(e)
	if not me.alive and menu.page!="dead":
		if is_instance_valid(inventory_system):inventory_system.set_enabled(false)
		_reset_input()
		sound.play_sfx("death")
		menu.stats=("Te eliminó "+killer+"     /     " if killer!="" else "")+"Bajas  %d     /     Tiempo  %02d:%02d"%[me.kills,int(me.time)/60,int(me.time)%60]
		menu.set_page("dead")
		hud.hide()
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _pan(offset:Vector3):
	return clampf((offset.x-offset.z)*.106,-.94,.94)

func _walk(surface:String,running:bool,offset:Vector3):
	if not menu.visible:sound.play_step(surface,running,offset.length(),_pan(offset))

func _infected(offset:Vector3):
	if not menu.visible:sound.play_sfx("infected",offset.length(),_pan(offset))

func _event(e):
	match e.type:
		"shot":
			var relative=Vector2(e.x-me.x,e.y-me.y)
			if relative.length()<36:
				sound.play_sfx(e.weapon,relative.length(),clampf((relative.x-relative.y)*.07,-1,1))
				arena.tracer(e)
			if e.hit==null and Vector2(e.x-e.tx,e.y-e.ty).length()<Simulation.weapons[e.weapon].range-.02:
				var contact=Vector3(e.tx-me.x,0,e.ty-me.y)
				if contact.length()<17:sound.play_sfx("impact",contact.length(),_pan(contact))
			if e.id==id and e.hit!=null:
				sound.play_sfx("hit")
		"message":
			if e.id==id:
				if e.text.contains("+"):sound.play_sfx("loot")
				if _inventory_is_open(): inventory_system.feedback(e.text)
				else: _notify(e.text)
		"kill":
			if e.victimId==id:killer=e.killer
			if e.killerId==id:
				sound.play_sfx("kill")

func _notify(message:String):
	hud.toast=message
	toast_time=1.6

func _pause():
	if is_instance_valid(inventory_system):inventory_system.set_enabled(false)
	_reset_input()
	menu.stats="El mundo sigue activo mientras estás en el menú." if online else "Entrenamiento en pausa"
	menu.set_page("pause")
	hud.hide()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and arena:
		_reset_input()
		if not online and menu.page=="":_pause()

func _unhandled_input(event):
	if dedicated or _inventory_is_open():return
	if event is InputEventKey and event.keycode == KEY_C and arena and not menu.visible and not hud.show_map:
		if event.pressed and not event.echo:
			_posture_pressed_at = Time.get_ticks_msec()
			_posture_hold_sent = false
		elif not event.pressed and _posture_pressed_at >= 0:
			if not _posture_hold_sent:
				pending = "prone" if Time.get_ticks_msec() - _posture_pressed_at >= POSTURE_HOLD_MS else "posture"
			_posture_pressed_at = -1
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F11:
			_choose("fullscreen")
			return
		if event.keycode==KEY_ESCAPE:
			if menu.page=="video":_choose("settings")
			elif menu.page=="pause":_resume()
			elif menu.page!="home" and menu.page!="":_choose("home")
			elif arena:
				if hud.show_map:hud.show_map=false
				else:_pause()
			return
		if menu.page=="dead" and event.keycode==KEY_ENTER:_choose("respawn")
		elif menu.page=="home" and event.keycode==KEY_ENTER:_choose("network")
		elif menu.page=="network" and event.keycode==KEY_ENTER:_choose("connect")
		elif menu.page=="":
			if event.keycode==KEY_M:
				hud.show_map=not hud.show_map
				_reset_input()
			elif not hud.show_map and ACTIONS.has(event.keycode):pending=ACTIONS[event.keycode]
	if not arena or menu.visible or hud.show_map:return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			aiming=event.pressed
			if not aiming:firing=false
		if event.button_index==MOUSE_BUTTON_LEFT:
			firing=event.pressed and aiming
			tap=tap or firing
		if event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:arena.zoom=maxf(3.5,arena.zoom-1)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:arena.zoom=minf(24,arena.zoom+1)
	if event is InputEventScreenTouch:
		var side=event.position.x<get_viewport().get_visible_rect().size.x*.5
		if event.pressed:
			sticks[event.index]=[event.position,side]
		elif sticks.has(event.index):
			if sticks[event.index][1]:touch_move=Vector2.ZERO
			else:touch_aim=Vector2.ZERO
			sticks.erase(event.index)
	if event is InputEventScreenDrag and sticks.has(event.index):
		var stick=sticks[event.index]
		var delta=(event.position-stick[0])/82
		if stick[1]:touch_move=delta.limit_length()
		else:touch_aim=delta.limit_length()

func _physics_process(dt):
	if dedicated or not arena or (not online and menu.page=="pause"):return
	timer+=dt
	if timer<1.0/30:return
	timer-=1.0/30
	var control=not menu.visible and not hud.show_map and not _inventory_is_open() and get_window().has_focus()
	if control and _posture_pressed_at >= 0 and not _posture_hold_sent and Time.get_ticks_msec() - _posture_pressed_at >= POSTURE_HOLD_MS:
		pending = "prone"
		_posture_hold_sent = true
	elif not control:
		_posture_pressed_at = -1
		_posture_hold_sent = false
	var move=Vector2.ZERO
	if control:
		if not mobile or touch_aim.length()>.1:
			mouse_aim=arena.aim_at(_cursor(),me)
		move=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		move=(move+touch_move).limit_length().rotated(-PI/4)
	if mobile and move.length()>.1 and touch_aim.length()<=.1: mouse_aim=move.angle()
	var raised=control and (aiming or tap or touch_aim.length()>.1)
	var sprint=control and not raised and (Input.is_key_pressed(KEY_SHIFT) or touch_move.length()>.96)
	var lean = clampf(mobile_lean + float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q)), -1, 1) if control else 0.0
	var respawning: bool = pending=="respawn" and menu.page=="dead" and not me.alive
	var cmd={"dx":move.x,"dy":move.y,"angle":mouse_aim,"aim_distance":arena.cursor_distance if raised and touch_aim.length()<=.1 else 0.0,"sprint":sprint,"lean":lean,"aiming":raised,"fire":raised and (firing or tap or touch_aim.length()>(.66 if mobile else .35)),"action":pending if control or respawning else ""}
	tap=false
	pending=""
	if online:
		net.send_input(cmd)
	else:
		game.input(id,cmd)
		game.step(1.0/30)
		_receive(game.snapshot(),id)

func _cursor():
	var cursor=get_viewport().get_mouse_position()
	if touch_aim.length()>.1:cursor=get_viewport().get_visible_rect().size*.5+touch_aim*310
	return cursor

func _inventory_move(item:String,source:String,destination:String):
	if not _inventory_is_open(): return
	if online:
		net.send_transfer(item,source,destination)
	elif game:
		game.transfer(id,item,source,destination)
		_receive(game.snapshot(),id)

func _inventory_is_open() -> bool:
	return is_instance_valid(inventory_system) and inventory_system.is_open()

func _process(delta):
	if is_instance_valid(inventory_system):
		inventory_system.set_enabled(is_instance_valid(arena) and not menu.visible and not hud.show_map and bool(me.get("alive",false)))
	if dedicated or not arena or (not online and menu.page=="pause"):return
	var cursor=_cursor()
	if not menu.visible and not _inventory_is_open() and (not mobile or touch_aim.length()>.1):mouse_aim=arena.aim_at(cursor,me)
	arena.render(state,me,delta,mouse_aim)
	toast_time-=delta
	if toast_time<=0:hud.toast=""
	if not menu.visible:
		hud.refresh(me,state)
