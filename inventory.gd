extends Control

signal closed
signal item_selected(item_id: String)
signal item_transfer_requested(item_id: String, destination: String)

const HEADER_COLOR = Color("#909090cc")
const HEADER_TEXT = Color("#101010")
const PANEL_COLOR = Color("#00000070")
const SLOT_COLOR = Color("#80808045")
const GRID_BORDER = Color("#ffffff20")
const ICON_COLOR = Color("#bcbcbcdd")
const TEXT_COLOR = Color("#eeeeee")
const BLUR_SHADER = preload("res://inventory_blur.gdshader")
const EQUIPMENT_SLOTS = [
	["shoulder", "Hombro izquierdo"], ["secondary", "Hombro derecho"],
	["vest", "Chaleco"], ["body", "Torso"], ["belt", "Cinturón"],
	["legs", "Pantalones"], ["back", "Mochila"], ["head", "Cabeza"],
	["mask", "Máscara"], ["eyes", "Gafas"], ["hands", "Guantes"], ["feet", "Calzado"],
	["ghillie", "Traje ghillie"], ["dogtag", "Dogtag"], ["watch", "Reloj"], ["nbq", "Bolsa NBQ"]
]
const Pack = preload("res://inventory_rules.gd")
const Catalog = preload("res://item_catalog.gd")
const NAMES=preload("res://item_text_es.gd").NAMES
const Loot=preload("res://loot_selector.gd")
var previous_view=[]
var preview_state={}
var slot_icons={}
var bag_grid:Control
var cell_size_px := 40.0
var opened = false
var background: ColorRect
var blur_layer: CanvasLayer
var vicinity_panel: VBoxContainer
var equipment_panel: VBoxContainer
var hands_panel: VBoxContainer
var vicinity_items: VBoxContainer
var cargo_sections: VBoxContainer
var equipment_grid: GridContainer
var hands_content: VBoxContainer
var player_view: SubViewportContainer
var player_viewport: SubViewport
var preview_world: Node3D
var preview_camera: Camera3D
var preview_model: Node3D
var equipment_controls: Dictionary = {}
var dragging_character = false
var character_rotation := 0.0
var preview_size := 2.0
var preview_center := Vector3.UP
var player_data: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_background()
	_build_player_preview()
	_build_vicinity()
	_build_equipment()
	_build_hands()
	resized.connect(_update_layout)
	_update_layout()
	hide()

func open_inventory(data: Dictionary = {}) -> void:
	player_data = data
	opened = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	show()
	blur_layer.show()
	_update_layout()
	player_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func close_inventory() -> void:
	previous_view.clear()
	preview_state.clear()
	if is_instance_valid(preview_model):
		preview_model.queue_free()
		preview_model=null
	opened = false
	dragging_character = false
	player_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	hide()
	blur_layer.hide()
	closed.emit()

func toggle_inventory(data: Dictionary = {}) -> void:
	if opened: close_inventory()
	else: open_inventory(data)

func is_open() -> bool:
	return opened

func _build_background() -> void:
	background = ColorRect.new()
	background.name = "WorldBlur"
	blur_layer = CanvasLayer.new()
	blur_layer.layer = 18
	add_child(blur_layer)
	blur_layer.add_child(background)
	blur_layer.hide()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat = ShaderMaterial.new()
	mat.shader = BLUR_SHADER
	mat.set_shader_parameter("blur_radius", 2.0)
	mat.set_shader_parameter("darkness", 0.15)
	mat.set_shader_parameter("desaturation", 0.15)
	background.material = mat

func _update_layout() -> void:
	if not is_instance_valid(vicinity_panel): return
	var w = size.x
	var h = size.y
	_place(vicinity_panel, w*.055, h*.07, w*.275, h*.80)
	_place(player_view, w*.33, h*.015, w*.34, h*.97)
	_place(equipment_panel, w*.67, h*.07, w*.275, h*.80)
	_place(hands_panel, w*.365, h*.47, w*.27, h*.30)
	var equipment_slot_size = maxf(16.0, (w*.275)/8.0)
	for slot in equipment_controls.values():
		slot.custom_minimum_size = Vector2.ONE * equipment_slot_size

func _place(control: Control, x: float, y: float, width: float, height: float) -> void:
	control.position = Vector2(x,y)
	control.size = Vector2(width,height)

func _style(color: Color, border: Color = Color.TRANSPARENT, border_width: int = 0) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(0)
	return style

func _panel(color: Color = PANEL_COLOR) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(color))
	return panel

func _label(text: String, font_size: int = 14, color: Color = TEXT_COLOR) -> Label:
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _header(text: String) -> PanelContainer:
	var panel = _panel(HEADER_COLOR)
	panel.custom_minimum_size.y = 36
	panel.add_child(_label(text.to_upper(), 20, HEADER_TEXT))
	return panel

func _column() -> VBoxContainer:
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	return column

func _scroll(parent: Control) -> VBoxContainer:
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 5)
	scroll.add_child(content)
	return content

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _texture(texture: Texture2D = null) -> TextureRect:
	var icon = TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _build_vicinity() -> void:
	vicinity_panel = _column()
	vicinity_panel.add_child(_header("Cercanía  ·  Soltar aquí"))
	vicinity_items = _scroll(vicinity_panel)

func set_vicinity(items: Array) -> void:
	_clear_children(vicinity_items)
	var panel = _panel()
	vicinity_items.add_child(panel)
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	panel.add_child(grid)
	var cell_size = maxf(24.0, floorf((vicinity_panel.size.x - 24.0) / 4.0))
	for item in items:
		var item_name = str(item.get("name", "Objeto"))
		var texture: Texture2D = item.get("texture")
		if texture == null: texture = _fallback_icon(item_name)
		var tile = _panel(Color("#ffffff0c"))
		tile.custom_minimum_size = Vector2.ONE * cell_size
		tile.tooltip_text = item.get("tooltip",item_name)
		tile.set_meta("source",item.get("source",""))
		tile.set_meta("item",item.get("id",""))
		grid.add_child(tile)
		if texture != null:
			var icon = _texture(texture)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(icon)
		else:
			var label = _label(item_name, 12)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tile.add_child(label)
	if items.is_empty():
		panel.custom_minimum_size.y = 48

func _build_player_preview() -> void:
	player_view = SubViewportContainer.new()
	player_view.name = "PlayerPreview"
	player_view.stretch = true
	player_view.mouse_filter = Control.MOUSE_FILTER_STOP
	player_view.mouse_force_pass_scroll_events = false
	player_view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	add_child(player_view)
	player_viewport = SubViewport.new()
	player_viewport.transparent_bg = true
	player_viewport.own_world_3d = true
	player_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	player_viewport.msaa_3d = Viewport.MSAA_2X
	player_view.add_child(player_viewport)
	preview_world = Node3D.new()
	player_viewport.add_child(preview_world)
	var environment = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d9dce0")
	env.ambient_light_energy = .55
	environment.environment = env
	preview_world.add_child(environment)
	var key_light = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-35,-35,0)
	key_light.light_energy = .85
	key_light.light_color = Color("#fff4e7")
	preview_world.add_child(key_light)
	var fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-20,145,0)
	fill_light.light_energy = .35
	preview_world.add_child(fill_light)
	preview_camera = Camera3D.new()
	preview_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	preview_camera.size = 2.0
	preview_world.add_child(preview_camera)
	preview_camera.position = Vector3(0,1,4)
	preview_camera.look_at(Vector3(0,1,0))
	preview_camera.current = true
	player_view.gui_input.connect(_on_player_preview_input)

func set_character(scene: PackedScene) -> void:
	if is_instance_valid(preview_model):
		preview_world.remove_child(preview_model)
		preview_model.queue_free()
	preview_model = scene.instantiate()
	preview_world.add_child(preview_model)
	preview_model.position = Vector3.ZERO
	character_rotation = 0.0
	_frame_character()

func set_survivor_preview(actor: Node3D, data: Dictionary) -> void:
	if is_instance_valid(preview_model):
		preview_world.remove_child(preview_model)
		preview_model.queue_free()
	preview_model = actor
	preview_world.add_child(actor)
	actor.position = Vector3.ZERO
	actor.setup(data, true)
	character_rotation = 0.0
	_frame_character(actor.visual)

func _frame_character(model: Node3D = preview_model) -> void:
	if not is_instance_valid(model): return
	var bounds = _get_model_bounds(model)
	preview_size = maxf(0.1, bounds.size.y * 1.08)
	preview_center = Vector3(0, bounds.get_center().y, 0)
	preview_camera.size = preview_size
	preview_camera.rotation = Vector3.ZERO
	preview_camera.position = preview_center + Vector3.BACK * 4.0

func _get_model_bounds(root: Node3D) -> AABB:
	var result = AABB()
	var found = false
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh = node as MeshInstance3D
		if mesh.mesh == null: continue
		var bounds = mesh.global_transform * mesh.get_aabb()
		if not found:
			result = bounds
			found = true
		else: result = result.merge(bounds)
	return result

func _on_player_preview_input(event: InputEvent) -> void:
	if not opened or not is_instance_valid(preview_model): return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				dragging_character = event.pressed
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if not event.pressed: return
				var direction := -1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				var old_size := preview_camera.size
				var scale_step := pow(1.15, direction * (event.factor if event.factor > 0 else 1.0))
				preview_camera.size = clampf(old_size * scale_step, preview_size * .32, preview_size * 1.35)
				# Keep the inspected body part under the cursor vertically.
				var shift: float = (0.5 - event.position.y / player_view.size.y) * (old_size - preview_camera.size)
				var limit := maxf(0.0, (preview_size - preview_camera.size) * .5)
				preview_camera.position.y = clampf(preview_camera.position.y + shift, preview_center.y-limit, preview_center.y+limit)
			_:
				return
	elif event is InputEventMouseMotion and dragging_character:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			dragging_character = false
			return
		# Orbit independently of the actor's animated facing.
		character_rotation = wrapf(character_rotation - event.relative.x * .008, -PI, PI)
		preview_camera.rotation.y = character_rotation
		preview_camera.position = Vector3.UP * preview_camera.position.y + preview_camera.basis.z * 4.0
	else:
		return
	player_view.accept_event()

func _build_equipment() -> void:
	equipment_panel = _column()
	equipment_panel.add_child(_header("Equipo"))
	equipment_grid = GridContainer.new()
	equipment_grid.columns = 8
	equipment_grid.add_theme_constant_override("h_separation", 0)
	equipment_grid.add_theme_constant_override("v_separation", 0)
	var equipment_background = _panel(Color("#77777780"))
	equipment_panel.add_child(equipment_background)
	equipment_background.add_child(equipment_grid)
	for definition in EQUIPMENT_SLOTS:
		var slot = _create_equipment_slot(definition[0], definition[1])
		equipment_grid.add_child(slot)
		equipment_controls[definition[0]] = slot
	equipment_panel.add_child(_header("Inventario"))
	cargo_sections = _scroll(equipment_panel)

func _create_equipment_slot(slot_id: String, slot_name: String) -> PanelContainer:
	var slot = _panel(Color.TRANSPARENT)
	slot.custom_minimum_size = Vector2(48,48)
	slot.tooltip_text = slot_name
	slot.add_theme_stylebox_override("panel", _style(Color.TRANSPARENT))
	var icon = _texture()
	icon.name = "Icon"
	icon.modulate = ICON_COLOR
	icon.texture = _slot_icon(slot_id)
	slot.add_child(icon)
	slot.mouse_entered.connect(func(): slot.add_theme_stylebox_override("panel", _style(Color("#ffffff18"))))
	slot.mouse_exited.connect(func(): slot.add_theme_stylebox_override("panel", _style(Color.TRANSPARENT)))
	return slot

func set_equipment_item(slot_id: String, texture: Texture2D, item_name: String) -> void:
	if not equipment_controls.has(slot_id): return
	var slot = equipment_controls[slot_id]
	var icon = slot.get_node("Icon") as TextureRect
	icon.texture = texture
	icon.modulate = Color.WHITE
	slot.tooltip_text = item_name

func clear_cargo() -> void:
	_clear_children(cargo_sections)

func show_cargo(title:String,items:Array):
	clear_cargo()
	var section:=VBoxContainer.new()
	cargo_sections.add_child(section)
	var header:=_panel(Color("#000000b0"))
	header.custom_minimum_size.y=28
	header.add_child(_label(title,13))
	section.add_child(header)
	bag_grid=Control.new()
	section.add_child(bag_grid)
	cell_size_px=maxf(16,floorf((size.x*.275-18.0)/Pack.WIDTH))
	bag_grid.custom_minimum_size=Vector2(Pack.WIDTH,Pack.HEIGHT)*cell_size_px
	for i in Pack.WIDTH*Pack.HEIGHT:
		var cell:=_panel()
		cell.add_theme_stylebox_override("panel",_style(Color("#00000070"),GRID_BORDER,1))
		bag_grid.add_child(cell)
		cell.position=Vector2(i%Pack.WIDTH,floori(float(i)/Pack.WIDTH))*cell_size_px
		cell.size=Vector2.ONE*cell_size_px
	for item in items:
		var box:=Pack.rect(item.id,item.loc)
		var tile:=Panel.new()
		tile.add_theme_stylebox_override("panel",_style(Color("#87968a32"),Color("#c9dace88"),1))
		tile.tooltip_text=item.tooltip
		bag_grid.add_child(tile)
		tile.position=Vector2(box.position)*cell_size_px
		tile.size=Vector2(box.size)*cell_size_px
		var icon:=_texture(item.texture)
		tile.add_child(icon)
		icon.size=Vector2(tile.size.y,tile.size.x) if item.loc.begins_with("r") else tile.size
		icon.pivot_offset=icon.size*.5
		icon.position=(tile.size-icon.size)*.5
		if item.loc.begins_with("r"): icon.rotation=PI*.5
		if item.count>1:
			var count:=_label("×"+str(item.count),13)
			tile.add_child(count)
			count.position=tile.size-Vector2(23,21)
			count.add_theme_constant_override("outline_size",4)
			count.add_theme_color_override("font_outline_color",Color.BLACK)

func _build_hands() -> void:
	hands_panel = _column()
	hands_panel.add_child(_header("Manos"))
	var panel = _panel()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hands_panel.add_child(panel)
	hands_content = VBoxContainer.new()
	hands_content.add_theme_constant_override("separation", 3)
	panel.add_child(hands_content)
	set_hands_item("", null)

func set_hands_item(item_name: String, texture: Texture2D, attachments: Array = []) -> void:
	if texture == null: texture = _fallback_icon(item_name)
	_clear_children(hands_content)
	if not item_name.is_empty(): hands_content.add_child(_label(item_name.to_upper(),13))
	var item_preview = _texture(texture)
	item_preview.custom_minimum_size.y = 85
	item_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hands_content.add_child(item_preview)
	if attachments.is_empty(): return
	var attachment_row = HBoxContainer.new()
	attachment_row.alignment = BoxContainer.ALIGNMENT_CENTER
	attachment_row.add_theme_constant_override("separation",4)
	hands_content.add_child(attachment_row)
	for index in range(attachments.size()):
		var slot = _panel(SLOT_COLOR)
		slot.custom_minimum_size = Vector2(38,38)
		slot.add_theme_stylebox_override("panel", _style(SLOT_COLOR,GRID_BORDER,1))
		attachment_row.add_child(slot)
		if index < attachments.size(): slot.add_child(_texture(attachments[index]))

func item_icon(item_id: String) -> Texture2D:
	var index: int = preload("res://item_presentation.gd").item(item_id).get("icon",-1)
	if item_id=="ammo":return _slot_icon("ammo")
	if item_id=="armor":return _slot_icon("vest")
	if index < 0: return null
	var icon := AtlasTexture.new()
	icon.atlas = preload("res://public/icons/belt.png")
	var cell := icon.atlas.get_height()
	icon.region = Rect2(index*cell,0,cell,cell)
	icon.filter_clip = true
	return icon

func _fallback_icon(item_name: String) -> Texture2D:
	var names = preload("res://item_text_es.gd").NAMES
	for id in names:
		if item_name.to_lower() in [id, names[id].to_lower()]:
			return item_icon(id)
	return item_icon("ammo") if item_name.to_lower()=="municion" else null

func _slot_icon(key:String) -> Texture2D:
	if not slot_icons.has(key):
		var path="res://inventory_icons/%s.svg"%key
		if FileAccess.file_exists(path):
			var img=Image.new()
			if img.load_svg_from_string(FileAccess.get_file_as_string(path))==OK:
				slot_icons[key]=ImageTexture.create_from_image(img)
		elif ResourceLoader.exists(path):slot_icons[key]=load(path)
	return slot_icons.get(key)

func _process(delta:float):
	if opened and is_instance_valid(preview_model) and not preview_state.is_empty():
		preview_model.pose(preview_state,minf(.1,delta),0.,1.15,0.)

func sync_bay(p:Dictionary,loot:Array,walls:Array[AABB],body:int):
	var origin=Vector2(p.x,p.y)
	var nearby=[]
	var visible_loot=[]
	for drop in loot:
		if origin.distance_squared_to(Vector2(drop.x,drop.y))>Loot.REACH*Loot.REACH:continue
		if Loot.choose(origin,[drop],0.,walls).is_empty():continue
		var id=drop.type
		nearby.append(id)
		visible_loot.append({"id":id,"source":Pack.ground_key(drop),"name":NAMES[id]})
	var held="" if p.get("treatment",0.)>0. else p.get("held_item",p.weapon)
	var layout=p.get("layout",{})
	var view=[size,nearby,p.primary,p.weapon,held,p.med,p.water,p.food,p.armor,p.reserve,p.mag,body,visible_loot,layout,p.get("ammo",0)]
	if previous_view==view:return
	previous_view=view.duplicate(true)
	preview_state=p.duplicate()
	preview_state.merge({"angle":1.15,"stance":"standing","reload":0.,"aiming":false},true)
	if not is_instance_valid(preview_model):
		var actor=preload("res://survivor.gd").new()
		actor.appearance=body
		set_survivor_preview(actor,preview_state)
	for item in visible_loot:item.texture=item_icon(item.id)
	set_vicinity(visible_loot)
	for slot in Pack.EQUIPMENT:
		var id=layout.get(slot,"")
		if id:
			set_equipment_item(slot,item_icon(id),NAMES[id])
		else:
			set_equipment_item(slot,_slot_icon(slot),EQUIPMENT_SLOTS[equipment_controls.keys().find(slot)][1])
			equipment_controls[slot].get_node("Icon").modulate=ICON_COLOR
	var title=NAMES.get(held,"")
	if Catalog.WEAPONS.has(held):title+="  %d / %d"%[p.mag,p.reserve]
	set_hands_item(title,item_icon(held) if held else null)
	var items=[]
	for loc in layout:
		var id=layout[loc]
		if not Pack.rect(id,loc).has_area():continue
		items.append({"id":id,"loc":loc,"tooltip":NAMES[id],"texture":item_icon(id),"count":Pack.quantity(p,id)})
	show_cargo("R  Girar    ·    Esc  Cancelar    ·    Tab  Cerrar",items)
