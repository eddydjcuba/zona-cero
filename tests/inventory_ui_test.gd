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
	_check(system.inventory.hotbar_controls.size() == 4, "Cuatro accesos rápidos visibles")
	_check(system.inventory.cargo_sections.get_child_count() == 1, "Se muestra el contenedor de objetos")
	var nearby_grid = system.inventory.vicinity_items.get_child(0).get_child(0)
	_check(nearby_grid.get_child_count() == 1, "Solo aparece el objeto alcanzable")
	_check(system.inventory.player_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Vista del jugador activa")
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
