extends SceneTree
## Godot --headless --path . --script tests/inventory_ui_test.gd

const InventoryIntegration = preload("res://inventory_integration.gd")
var checks := 0
var failures := 0

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("_run")

func mouse_button(at: Vector2, button: MouseButton, pressed := true):
	var e := InputEventMouseButton.new()
	e.position = at
	e.button_index = button
	e.pressed = pressed
	root.push_input(e,true)

func _run() -> void:
	var system = InventoryIntegration.new()
	root.add_child(system)
	system._walls.clear()
	var player = {"id": 1, "alive": true, "x": 10.0, "y": 10.0, "weapon": "pistol", "primary": "rifle", "med": 1, "food": 1, "water": 1, "armor": 50.0}
	var world = {"loot": [
		{"x": 11.0, "y": 10.0, "type": "water"},
		{"x": 13.0, "y": 10.0, "type": "food"}
	]}
	system.set_enabled(true)
	system.update_state(player, world)
	system.open_inventory()
	await process_frame
	_check(system.is_open(), "Tab abre el inventario habilitado")
	_check(system.inventory.blur_layer.layer < system.inventory_layer.layer and system.inventory_layer.layer < 20, "HUD sobre el inventario y desenfoque")
	_check(system.inventory.cargo_sections.get_child_count() == 1, "Se muestra el contenedor de objetos")
	var nearby_grid = system.inventory.vicinity_items.get_child(0).get_child(0)
	_check(nearby_grid.get_child_count() == 1, "Solo aparece el objeto alcanzable")
	_check(system.inventory.player_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Vista del jugador activa")
	var ui = system.inventory
	var at: Vector2 = ui.player_view.get_global_rect().get_center() - Vector2.DOWN * ui.player_view.size.y*.25
	var initial: float = ui.preview_camera.size
	mouse_button(at,MOUSE_BUTTON_WHEEL_UP)
	_check(ui.preview_camera.size < initial, "Zoom in")
	mouse_button(at,MOUSE_BUTTON_WHEEL_DOWN)
	_check(is_equal_approx(ui.preview_camera.size,initial), "Zoom out")
	mouse_button(at,MOUSE_BUTTON_LEFT)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(80,0)
	motion.position = at + motion.relative
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	mouse_button(motion.position,MOUSE_BUTTON_LEFT,false)
	for i in 6: await process_frame
	_check(absf(ui.preview_camera.rotation.y) > .5 and not ui.dragging_character, "Giro persistente")
	mouse_button(ui.equipment_panel.get_global_rect().get_center(),MOUSE_BUTTON_WHEEL_UP)
	_check(is_equal_approx(ui.preview_camera.size,initial), "Equipo no controla zoom")
	var art = preload("res://item_presentation.gd")
	var seen := []
	for id in art.ITEMS:
		var icon = system.get_item_icon(id)
		_check(icon is AtlasTexture and icon.atlas.get_width()==art.ICON_COUNT*icon.atlas.get_height() and icon.region.position.x == art.ITEMS[id].icon*icon.region.size.x and not seen.has(icon.region), "Modelo en atlas: "+id)
		seen.append(icon.region)
	system._walls.append(AABB(Vector3(10.4, 9.5, -0.5), Vector3(0.2, 1.0, 1.0)))
	system._refresh_vicinity()
	nearby_grid = system.inventory.vicinity_items.get_child(0).get_child(0)
	_check(nearby_grid.get_child_count() == 0, "No muestra saqueo a través de muros")
	system.close_inventory()
	_check(not system.is_open(), "Escape cierra el inventario")
	system._walls.clear()
	system.open_inventory()
	system.set_enabled(false)
	_check(not system.is_open(), "Menú o muerte cancelan el inventario")
	print("Inventario UI: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
