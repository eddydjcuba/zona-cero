extends Node
## Solo presenta el gesto. La simulación confirma origen, destino y cantidad.
var hud
var inventory
const Pack=preload("res://inventory_rules.gd")
const Catalog=preload("res://item_catalog.gd")
var drag:Dictionary={}
var ghost:TextureRect
var marker:ColorRect
var hint_label:Label
var hint_until:=0

func setup(owner_hud,panel):
	hud=owner_hud
	inventory=panel
	marker=ColorRect.new()
	ghost=TextureRect.new()
	ghost.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hint_label=inventory._label("",14)
	hint_label.add_theme_constant_override("outline_size",5)
	hint_label.add_theme_color_override("font_outline_color",Color.BLACK)
	for node in [marker,ghost,hint_label]:
		inventory.add_child(node)
		node.mouse_filter=Control.MOUSE_FILTER_IGNORE
		node.hide()


func _process(_dt):
	if hint_label.visible and drag.is_empty() and Time.get_ticks_msec()>hint_until:hint_label.hide()

func _description(id:String,count:int) -> String:
	var rule:=Catalog.definition(id)
	if rule.is_empty(): return id
	return "%s   ·   %.2f kg   ·   %d × %d" % [inventory.NAMES[id],rule.mass_g*count/1000.0,rule.size[0],rule.size[1]]

func feedback(text:String):
	hint_label.text=text
	hint_label.size=Vector2(inventory.size.x,26)
	hint_label.position=Vector2(0,inventory.size.y-110)
	hint_label.show()
	hint_until=Time.get_ticks_msec()+2100

func cancel():
	drag.clear()
	ghost.hide()
	marker.hide()
	hint_label.hide()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not drag.is_empty(): cancel()

func _hit(pos:Vector2,source:bool) -> Array:
	var layout:Dictionary=hud._p.get("layout",{})
	var belt:Array=hud._p.get("belt",[])
	for i in hud.SLOT_COUNT:
		if hud.belt_rect(inventory.size,i).has_point(pos):
			return ["k"+str(i),belt[i] if i<belt.size() and belt[i]!=null else ""]
	if inventory.hands_panel.get_global_rect().has_point(pos):
		return ["hands",layout.get("hands","")]
	for loc in Pack.EQUIPMENT:
		if inventory.equipment_controls[loc].get_global_rect().has_point(pos):
			return [loc,layout.get(loc,"")]
	if inventory.vicinity_panel.get_global_rect().has_point(pos):
		if source and inventory.vicinity_items.get_parent().get_global_rect().has_point(pos):
			for tile in inventory.vicinity_items.get_child(0).get_child(0).get_children():
				if tile.get_global_rect().has_point(pos): return [tile.get_meta("source"),tile.get_meta("item")]
		return ["ground",""]
	var grid=inventory.bag_grid
	if is_instance_valid(grid) and grid.get_global_rect().has_point(pos) and inventory.cargo_sections.get_parent().get_global_rect().has_point(pos):
		var point:=Vector2i((pos-grid.global_position)/inventory.cell_size_px)
		if point.x>=Pack.WIDTH or point.y>=Pack.HEIGHT:return ["",""]
		if source:
			for loc in layout:
				if Pack.rect(layout[loc],loc).has_point(point): return [loc,layout[loc]]
		return [Pack.cell(point.x+point.y*Pack.WIDTH,drag.get("rotated",false)),""]
	return ["",""]

func handle(event:InputEvent) -> bool:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			if inventory.dragging_character: return false
			var hit:=_hit(event.position,true)
			if hit[1]=="": return false
			drag={"id":hit[1],"src":hit[0],"rotated":hit[0].begins_with("r"),"start":event.position}
			ghost.texture=inventory.item_icon(hit[1])
			ghost.show()
			_preview(event.position)
			return true
		if drag.is_empty(): return false
		var request:=drag.duplicate()
		var dst:String=_hit(event.position,false)[0]
		cancel()
		var rotated=request.rotated!=request.src.begins_with("r")
		if dst!="" and (event.position.distance_to(request.start)>4 or rotated):
			var result=hud.local_bay.inventory_move(request.id,request.src,dst)
			if result!="":feedback(result)
		elif dst=="" and event.position.distance_to(request.start)>4:
			feedback("Destino no válido. Para soltar usa Cercanía.")
		return true
	if drag.is_empty(): return false
	if event is InputEventMouseMotion:
		_preview(event.position)
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			cancel()
			return true
		if event.keycode in [KEY_R,KEY_SPACE]:
			drag.rotated=not drag.rotated
			_preview(drag.pos)
			return true
	return false

func _preview(pos:Vector2):
	drag.pos=pos
	var dst:String=_hit(pos,false)[0]
	var id:String=drag.id
	var dims:=Pack.dimensions(id)
	var unit:float=inventory.cell_size_px
	ghost.size=Vector2(dims)*unit*.84
	ghost.pivot_offset=ghost.size*.5
	ghost.rotation=PI*.5 if drag.rotated else 0.
	ghost.position=pos-ghost.size*.5
	marker.hide()
	var box:=Pack.rect(id,dst)
	if box.has_area():
		var trial:Dictionary=hud._p.get("layout",{}).duplicate()
		trial.erase(trial.find_key(id))
		marker.position=inventory.bag_grid.global_position+Vector2(box.position)*unit
		marker.size=Vector2(box.size)*unit
		var valid:=Pack.fits(trial,id,dst)
		if drag.src.begins_with("g"):
			var rule:=Catalog.definition(id)
			valid=valid and Pack.quantity(hud._p,id)<rule.max_stack
			if rule.family=="weapon" and id!="pistol" and hud._p.get("primary")!=null:valid=false
		marker.color=Color("#5add9188") if valid else Color("#ff493b99")
		marker.show()
		ghost.position=marker.position+(marker.size-ghost.size)*.5
	var count:=1 if drag.src.begins_with("g") else Pack.quantity(hud._p,id)
	var tip:="R para girar"
	if dst=="ground": tip="Quitar acceso" if Pack.shortcut(drag.src)>=0 else "Soltar una unidad"
	elif Pack.shortcut(dst)>=0: tip="Asignar acceso rápido"
	if dst=="hands":tip="Llevar a las manos"
	if Pack.EQUIPMENT.has(dst):tip="Equipar"
	feedback(_description(id,count)+"     ·     "+tip)
