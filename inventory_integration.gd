extends Node

signal move_requested(item:String,source:String,destination:String)
const Pack=preload("res://inventory_rules.gd")
const Catalog=preload("res://item_catalog.gd")
const HUD=preload("res://hud.gd")
var drag:Dictionary={}
var ghost:TextureRect
var marker:ColorRect
var hint_label:Label
var hint_until:=0
var last_view: Array=[]
signal inventory_opened
signal inventory_closed

const SurvivorPreview = preload("res://survivor_animated.gd")
const Loot = preload("res://loot_selector.gd")
const World = preload("res://world.gd")
const INVENTORY_SCENE = preload("res://inventory.tscn")

const CHARACTER_COUNT = 1

const ITEM_NAMES = {
	"pistol": "Pistola",
	"rifle": "Rifle",
	"shotgun": "Escopeta",
	"med": "Botiquín",
	"food": "Comida",
	"water": "Agua",
	"ammo": "Munición",
	"armor": "Chaleco"
}

var inventory
var inventory_layer: CanvasLayer

var player_data: Dictionary = {}
var world_data: Dictionary = {}

var character_index: int = 0
var loaded_character_index: int = -1

var enabled: bool = false

var icon_cache: Dictionary = {}
var refresh_timer: float = 0.0

const REFRESH_INTERVAL: float = 0.25
const LOOT_RADIUS: float = Loot.REACH
var _walls: Array[AABB] = []


# =========================================================
# INITIALIZATION
# =========================================================

func _ready() -> void:
	for obstacle in World.new().obstacles:
		var extent=Vector3(obstacle.w,obstacle.h,1)
		_walls.append(AABB(Vector3(obstacle.x,obstacle.y,0)-extent*0.5,extent))
	inventory_layer = CanvasLayer.new()
	inventory_layer.name = "InventoryLayer"
	# World blur 18, inventory 19, original HUD 20.
	inventory_layer.layer = 19

	add_child(inventory_layer)

	inventory = INVENTORY_SCENE.instantiate()
	inventory_layer.add_child(inventory)

	inventory.closed.connect(_on_inventory_closed)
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

	inventory.hide()

# =========================================================
# GAME STATE
# =========================================================

func set_enabled(value: bool) -> void:
	enabled = value

	if not enabled:
		close_inventory()


func update_state(
	player: Dictionary,
	world: Dictionary,
	appearance: int = 0
) -> void:

	player_data = player.duplicate(true)
	world_data = world

	character_index = clampi(
		appearance,
		0,
		CHARACTER_COUNT - 1
	)

	if not player_data.get("alive", true):
		close_inventory()


func is_open() -> bool:
	if not is_instance_valid(inventory):
		return false

	return inventory.is_open()


# =========================================================
# INPUT
# =========================================================

func _input(event: InputEvent) -> void:
	if not enabled:
		return

	if is_open() and _drag_input(event):
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if event.keycode == KEY_TAB:
		toggle_inventory()

		get_viewport().set_input_as_handled()

	elif event.keycode == KEY_ESCAPE and is_open():
		close_inventory()

		get_viewport().set_input_as_handled()


func toggle_inventory() -> void:
	if is_open():
		close_inventory()
	else:
		open_inventory()


func open_inventory() -> void:
	if not enabled:
		return

	if player_data.is_empty():
		return

	if not player_data.get("alive", true):
		return

	_load_character()

	inventory.open_inventory(player_data)

	_refresh_inventory()

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	Input.set_default_cursor_shape(
		Input.CURSOR_ARROW
	)

	inventory_opened.emit()


func close_inventory() -> void:
	if not is_open():
		return

	inventory.close_inventory()


func _on_inventory_closed() -> void:
	_cancel_drag()
	last_view.clear()
	Input.set_default_cursor_shape(
		Input.CURSOR_CROSS
	)

	inventory_closed.emit()


# =========================================================
# REFRESH
# =========================================================

func _process(delta: float) -> void:
	if not is_open():
		return

	_load_character()
	if is_instance_valid(inventory.preview_model):
		inventory.preview_model.pose(_preview_state(), minf(delta, 0.1), 0.0, 1.15, 0.0)
	if not drag.is_empty(): return
	if Time.get_ticks_msec()>hint_until: hint_label.hide()
	refresh_timer += delta

	if refresh_timer < REFRESH_INTERVAL:
		return

	refresh_timer = 0.0

	_refresh_inventory()


func _refresh_inventory() -> void:
	if player_data.is_empty():
		return

	var view=[inventory.size,player_data.get("layout",{}),player_data.get("mass_g"),player_data.get("belt"),world_data.get("loot",[]),player_data.get("x"),player_data.get("y")]
	if view==last_view: return
	last_view=view.duplicate(true)
	_refresh_hands()
	_refresh_vicinity()
	_refresh_equipment()
	_refresh_cargo()


# =========================================================
# CHARACTER
# =========================================================

func _load_character() -> void:
	if loaded_character_index == character_index and is_instance_valid(inventory.preview_model):
		return
	var actor = SurvivorPreview.new()
	actor.appearance = character_index
	inventory.set_survivor_preview(actor, _preview_state())
	loaded_character_index = character_index


func _preview_state() -> Dictionary:
	var data = player_data.duplicate(true)
	data["infected"] = false
	data["id"] = int(data.get("id", 1))
	data["angle"] = 1.15
	data["weapon"] = str(data.get("weapon", "pistol"))
	data["armor"] = float(data.get("armor", 0))
	data["reload"] = 0.0
	data["stance"] = "standing"
	data["aiming"] = false
	return data


# =========================================================
# ITEM ICONS
# =========================================================

func get_item_icon(item_id: String) -> Texture2D:
	if icon_cache.has(item_id):
		return icon_cache[item_id]

	var custom_path = (
		"res://inventory_icons/items/%s.png"
		% item_id
	)

	if ResourceLoader.exists(custom_path):
		var custom_texture = load(custom_path)

		icon_cache[item_id] = custom_texture

		return custom_texture

	var icon = inventory.item_icon(item_id)
	if icon != null:
		icon_cache[item_id] = icon
	return icon


func get_item_name(item_id: String) -> String:
	return ITEM_NAMES.get(
		item_id,
		item_id.capitalize()
	)


# =========================================================
# HANDS
# =========================================================

func _refresh_hands() -> void:
	var held_item = str(
		player_data.get(
			"held_item",
			player_data.get("weapon", "")
		)
	)

	if held_item.is_empty():
		inventory.set_hands_item("", null)
		return

	inventory.set_hands_item(
		get_item_name(held_item),
		get_item_icon(held_item)
	)


# =========================================================
# VICINITY
# =========================================================

func _refresh_vicinity() -> void:
	var items: Array = []

	var player_position = Vector2(
		float(player_data.get("x", 0.0)),
		float(player_data.get("y", 0.0))
	)

	var loot = world_data.get("loot", [])

	for item in loot:
		if not item is Dictionary:
			continue

		var item_position = Vector2(
			float(item.get("x", 0.0)),
			float(item.get("y", 0.0))
		)

		var distance = player_position.distance_to(
			item_position
		)

		if distance > LOOT_RADIUS:
			continue
		if not Loot._clear(player_position,item_position,_walls):
			continue

		var item_id = str(
			item.get("type", "")
		)

		items.append({
			"id": item_id,
			"source": Pack.ground_key(item),
			"tooltip": _description(item_id,1),
			"name": get_item_name(item_id),
			"texture": get_item_icon(item_id),
			"distance": distance
		})

	items.sort_custom(
		func(a, b):
			return a["distance"] < b["distance"]
	)

	inventory.set_vicinity(items)


# =========================================================
# EQUIPMENT
# =========================================================

func _refresh_equipment() -> void:
	var layout:Dictionary=player_data.get("layout",{})
	for loc in Pack.EQUIPMENT:
		var id:String=layout.get(loc,"")
		if id!="":
			inventory.set_equipment_item(loc,get_item_icon(id),_description(id,1))
		else:
			_reset_equipment_slot(loc,{"vest":"Chaleco","belt":"Funda de pistola","shoulder":"Hombro izquierdo","secondary":"Hombro derecho"}[loc])


func _reset_equipment_slot(
	slot_id: String,
	slot_name: String
) -> void:

	if not inventory.equipment_controls.has(slot_id):
		return

	var slot = inventory.equipment_controls[slot_id]
	var icon = slot.get_node("Icon")

	var path = (
		"res://inventory_icons/%s.svg" % slot_id
	)

	if ResourceLoader.exists(path):
		icon.texture = load(path)
	else:
		icon.texture = null

	icon.modulate = Color("#c5c5c5aa")

	slot.tooltip_text = slot_name


# =========================================================
# INVENTORY CONTENT
# =========================================================

func _refresh_cargo() -> void:
	var layout:Dictionary=player_data.get("layout",{})
	var items:=[]
	var used:=0
	for loc in layout:
		var id:String=layout[loc]
		var box:=Pack.rect(id,loc)
		if not box.has_area(): continue
		used+=box.get_area()
		var count:=Pack.quantity(player_data,id)
		items.append({"id":id,"loc":loc,"texture":get_item_icon(id),"count":count,"tooltip":_description(id,count)})
	var kg:=float(player_data.get("mass_g",0))/1000
	inventory.show_cargo("%.1f kg   ·   Estamina máx. %.0f%%   ·   %d/%d casillas" % [kg,player_data.get("stamina_max",100.0),used,Pack.WIDTH*Pack.HEIGHT],items)

func _description(id:String,count:int) -> String:
	var rule:=Catalog.definition(id)
	if rule.is_empty(): return id
	return "%s   ·   %.2f kg   ·   %d × %d" % [get_item_name(id),rule.mass_g*count/1000.0,rule.size[0],rule.size[1]]

func feedback(text:String):
	hint_label.text=text
	hint_label.size=Vector2(inventory.size.x,26)
	hint_label.position=Vector2(0,inventory.size.y-110)
	hint_label.show()
	hint_until=Time.get_ticks_msec()+2100

func _cancel_drag():
	drag.clear()
	ghost.hide()
	marker.hide()
	hint_label.hide()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not drag.is_empty(): _cancel_drag()

func _hit(pos:Vector2,source:bool) -> Array:
	var layout:Dictionary=player_data.get("layout",{})
	var belt:Array=player_data.get("belt",[])
	for i in HUD.SLOT_COUNT:
		if HUD.belt_rect(inventory.size,i).has_point(pos):
			return ["k"+str(i),belt[i] if i<belt.size() and belt[i]!=null else ""]
	if inventory.hands_panel.get_global_rect().has_point(pos):
		return ["hands",layout.get("hands","")]
	for loc in Pack.EQUIPMENT:
		if inventory.equipment_controls[loc].get_global_rect().has_point(pos):
			return [loc,layout.get(loc,"")]
	if inventory.vicinity_panel.get_global_rect().has_point(pos):
		if source:
			for tile in inventory.vicinity_items.get_child(0).get_child(0).get_children():
				if tile.get_global_rect().has_point(pos): return [tile.get_meta("source"),tile.get_meta("item")]
		return ["ground",""]
	var grid=inventory.bag_grid
	if is_instance_valid(grid) and grid.get_global_rect().has_point(pos) and inventory.cargo_sections.get_parent().get_global_rect().has_point(pos):
		var point:=Vector2i((pos-grid.global_position)/inventory.cell_size_px)
		if source:
			for loc in layout:
				if Pack.rect(layout[loc],loc).has_point(point): return [loc,layout[loc]]
		return [Pack.cell(point.x+point.y*Pack.WIDTH,drag.get("rotated",false)),""]
	return ["",""]

func _drag_input(event:InputEvent) -> bool:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			if inventory.dragging_character: return false
			var hit:=_hit(event.position,true)
			if hit[1]=="": return false
			drag={"id":hit[1],"src":hit[0],"rotated":hit[0].begins_with("r"),"start":event.position}
			ghost.texture=get_item_icon(hit[1])
			ghost.show()
			_preview(event.position)
			return true
		if drag.is_empty(): return false
		var request:=drag.duplicate()
		var dst:String=_hit(event.position,false)[0]
		_cancel_drag()
		if dst!="" and event.position.distance_to(request.start)>4:
			move_requested.emit(request.id,request.src,dst)
		return true
	if drag.is_empty(): return false
	if event is InputEventMouseMotion:
		_preview(event.position)
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			_cancel_drag()
			return true
		if event.keycode==KEY_SPACE:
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
		var trial:Dictionary=player_data.get("layout",{}).duplicate()
		trial.erase(trial.find_key(id))
		marker.position=inventory.bag_grid.global_position+Vector2(box.position)*unit
		marker.size=Vector2(box.size)*unit
		var valid:=Pack.fits(trial,id,dst)
		if drag.src.begins_with("g"):
			var rule:=Catalog.definition(id)
			valid=valid and Pack.quantity(player_data,id)<rule.max_stack
			if rule.family=="weapon" and player_data.get("primary")!=null: valid=false
		marker.color=Color("#5add9188") if valid else Color("#ff493b99")
		marker.show()
		ghost.position=marker.position+(marker.size-ghost.size)*.5
	var count:=1 if drag.src.begins_with("g") else Pack.quantity(player_data,id)
	var tip:="Espacio para girar"
	if dst=="ground": tip="Quitar acceso" if Pack.shortcut(drag.src)>=0 else "Soltar una unidad"
	elif Pack.shortcut(dst)>=0: tip="Asignar acceso rápido"
	if drag.src.begins_with("g") and dst!="" and dst!="ground":
		var after:=Pack.stamina_cap(player_data.get("mass_g",0)+Catalog.definition(id).mass_g)
		tip+="   ·   Estamina máx. %.1f%%" % after
	feedback(_description(id,count)+"     ·     "+tip)
