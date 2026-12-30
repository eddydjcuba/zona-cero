extends Control

const HUD = preload("res://hud.gd")
const KEYS = {"PAUSA":KEY_ESCAPE, "MAPA":KEY_M, "SALTAR":KEY_SPACE, "POSTURA":KEY_C, "RECOGER":KEY_F, "RECARGAR":KEY_R}
var app
var held := {}
var buttons := {}

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_dt):
	visible = is_instance_valid(app.arena) and not app.menu.visible
	if visible: queue_redraw()

func _layout():
	buttons.clear()
	var right := size.x - 176
	var bottom := size.y - 175
	if app.hud.show_map:
		buttons["MAPA"] = Rect2(right,18,126,60)
		return
	var opened:bool = app._inventory_is_open()
	var center := size.x * .5
	buttons["CERRAR" if opened else "MOCHILA"] = Rect2(center-64,10,128,58)
	buttons["+"] = Rect2(center+74,10,64,58)
	buttons["−"] = Rect2(center-138,10,64,58)
	if opened:
		if not app.inventory_system.drag.is_empty():
			buttons["GIRAR"] = Rect2(center+148,10,104,58)
		return
	buttons["PAUSA"] = Rect2(52,18,108,60)
	buttons["MAPA"] = Rect2(right,18,126,60)
	buttons["POSTURA"] = Rect2(right,bottom,128,64)
	buttons["SALTAR"] = Rect2(right-140,bottom,128,64)
	buttons["RECARGAR"] = Rect2(right,bottom-76,128,64)
	buttons["RECOGER"] = Rect2(right-140,bottom-76,128,64)
	buttons["IZQ"] = Rect2(54,bottom,88,64)
	buttons["DER"] = Rect2(154,bottom,88,64)

func _draw():
	_layout()
	for label in buttons:
		var r:Rect2 = buttons[label]
		var down := held.values().has(label)
		draw_rect(r, Color("976538ca") if down else Color("10181798"))
		draw_rect(r, Color("e4e8dc85"), false, 1.5)
		draw_string(HUD.FONT,r.position+Vector2(0,r.size.y*.5+8),label,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,24,Color.WHITE)
	if app.hud.show_map or app._inventory_is_open(): return
	for left in [true,false]:
		var origin := Vector2(205 if left else size.x-205,size.y*.51)
		var active := false
		for stick in app.sticks.values():
			if stick[1] == left:
				origin = stick[0]
				active = true
		var axis:Vector2 = app.touch_move if left else app.touch_aim
		draw_circle(origin,82,Color(0,0,0,.12))
		draw_arc(origin,82,0,TAU,48,Color(1,1,1,.42),2,true)
		if not left: draw_arc(origin,54,0,TAU,40,Color(1,.55,.3,.55),2,true)
		if active:
			draw_circle(origin+axis*82,23,Color(1,1,1,.5))
		else:
			draw_string(HUD.FONT,origin+Vector2(-80,7),"MOVER" if left else "APUNTAR",HORIZONTAL_ALIGNMENT_CENTER,160,21,Color(1,1,1,.75))

func _key(code:int, pressed:=true):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = pressed
	if app._inventory_is_open(): app.inventory_system._input(e)
	else: app._unhandled_input(e)

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(app):
		if app.menu.page == "home": app._quit()
		else: _key(KEY_ESCAPE)

func _action(label:String, pressed:bool):
	if label in ["IZQ","DER"]:
		app.mobile_lean = int(held.values().has("DER")) - int(held.values().has("IZQ"))
	elif KEYS.has(label):
		_key(KEYS[label],pressed)
	elif pressed:
		match label:
			"MOCHILA","CERRAR": app.inventory_system.toggle_inventory()
			"GIRAR": _key(KEY_SPACE)
			"+","−":
				if app._inventory_is_open():
					var inv = app.inventory_system.inventory
					var e := InputEventMouseButton.new()
					e.pressed = true
					e.position = inv.player_view.size*.5
					e.button_index = MOUSE_BUTTON_WHEEL_UP if label=="+" else MOUSE_BUTTON_WHEEL_DOWN
					inv._on_player_preview_input(e)
				else:
					app.arena.zoom = clampf(app.arena.zoom + (-1 if label=="+" else 1),3.5,24)
			_: app.pending = label

func _input(event):
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return
	if held.has(event.index):
		if event is InputEventScreenTouch and not event.pressed:
			var label = held[event.index]
			held.erase(event.index)
			_action(label,false)
		get_viewport().set_input_as_handled()
		return
	if not visible or app.menu.visible or not event is InputEventScreenTouch or not event.pressed: return
	_layout()
	var label := ""
	for name_key in buttons:
		if buttons[name_key].has_point(event.position):
			label = name_key
			break
	if label.is_empty() and not app.hud.show_map and not app._inventory_is_open():
		if app.hud.mobile_hint.has_point(event.position):
			label = "RECOGER"
		for i in HUD.SLOT_COUNT:
			if HUD.belt_rect(size,i).grow(2).has_point(event.position):
				label = "key"+str(i)
				break
	if label.is_empty(): return
	held[event.index] = label
	get_viewport().set_input_as_handled()
	_action(label,true)

