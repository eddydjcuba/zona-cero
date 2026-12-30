extends SceneTree

class Bay:
	var map={"zones":[]}
	func walls_at(_point)->Array[AABB]:
		return [AABB(Vector3(.4,-1,-1),Vector3(.1,2,2))]

func _initialize():run.call_deferred()

func run():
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
