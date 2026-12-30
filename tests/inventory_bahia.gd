extends SceneTree

class Bay:
	var map={"zones":[]}
	var moves=[]
	func inventory_move(id,src,dst):
		moves.append([id,src,dst])
		return "Incompatible" if dst=="vest" else ""
	func walls_at(_point)->Array[AABB]:
		return [AABB(Vector3(.4,-1,-1),Vector3(.1,2,2))]

func _initialize():run.call_deferred()

func drag(src,dst,keycode=0):
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=src
	ev.pressed=true
	root.push_input(ev,true)
	var motion=InputEventMouseMotion.new()
	motion.position=dst
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	if keycode:
		var key=InputEventKey.new()
		key.keycode=keycode
		key.pressed=true
		root.push_input(key,true)
	ev.position=dst
	ev.pressed=false
	root.push_input(ev,true)

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size=Vector2i(1280,720)
	var hud=preload("res://hud.gd").new()
	var layer=CanvasLayer.new()
	layer.layer=20
	root.add_child(layer)
	layer.add_child(hud)
	hud.local_bay=Bay.new()
	var sim=preload("res://sim.gd").new(0,0)
	sim.add("Control")
	var p=sim.snapshot().players[0]
	p.x=0.
	p.y=0.
	p.layout={"hands":"pistol","b0":"food"}
	p.held_item="pistol"
	p.belt=["pistol"]
	var state={"loot":[{"type":"water","x":1.,"y":0.},{"type":"food","x":-1.,"y":0.}]}
	hud.refresh(p,state)
	var tab=InputEventKey.new()
	tab.keycode=KEY_TAB
	tab.pressed=true
	hud._input(tab)
	await process_frame
	var inv=hud.inventory
	assert(inv.is_open() and inv.preview_model!=null)
	assert(inv.previous_view[1]==["food"])
	assert(inv._slot_icon("vest")!=null)
	p.food=3
	hud.refresh(p,state)
	assert(inv.previous_view[7]==3)
	for frame in 5:await process_frame
	var hands=inv.hands_panel.get_global_rect().get_center()
	var holster=inv.equipment_controls.belt.get_global_rect().get_center()
	var ground=inv.vicinity_panel.get_global_rect().get_center()
	var food=inv.bag_grid.global_position+Vector2(.5,.5)*inv.cell_size_px
	var tile=inv.vicinity_items.get_child(0).get_child(0).get_child(0)
	var moves=hud.local_bay.moves
	drag(hands,holster)
	drag(hands,food+Vector2(6,0)*inv.cell_size_px,KEY_R)
	drag(food,ground)
	drag(hud.belt_rect(inv.size,0).get_center(),hud.belt_rect(inv.size,8).get_center())
	drag(tile.get_global_rect().get_center(),hands)
	drag(hands,ground,KEY_ESCAPE)
	assert(hud.inventory_open and hud.transfer.drag.is_empty())
	assert(moves==[["pistol","hands","belt"],["pistol","hands","r6"],["food","b0","ground"],
		["pistol","k0","k8"],["food",inv.Pack.ground_key(state.loot[1]),"hands"]],str(moves))
	drag(hands,inv.equipment_controls.vest.get_global_rect().get_center())
	assert(hud.transfer.hint_label.text=="Incompatible")
	hud.transfer.cancel()
	if DisplayServer.get_name()!="headless":
		for i in 5:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://InventarioBahia.png")
	tab.keycode=KEY_ESCAPE
	hud._input(tab)
	assert(not inv.is_open() and not hud.inventory_open)
	tab.keycode=KEY_TAB
	hud._input(tab)
	p.alive=false
	hud.refresh(p,state)
	assert(not hud.inventory_open and not inv.blur_layer.visible)
	await process_frame
	print("Inventario Bahía PASS")
	quit()
