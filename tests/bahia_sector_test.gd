extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://bahia/puerto_viejo_b7.tscn")
	var sector: Node3D = packed.instantiate()
	root.add_child(sector)
	await process_frame
	await process_frame
	await physics_frame
	var failures := 0
	if sector.call("coast_distance", 1450.0, 6850.0) <= 0.0:
		push_error("El centro de Puerto Viejo debe estar en tierra")
		failures += 1
	if sector.call("coast_distance", 1950.0, 6850.0) >= 0.0:
		push_error("El extremo oriental de B7 debe ser mar")
		failures += 1
	if sector.get_node_or_null("B7_TerrainCollision") == null:
		push_error("Falta la colisión del terreno")
		failures += 1
	var ray := PhysicsRayQueryParameters3D.create(Vector3(1450.0, 100.0, 6850.0), Vector3(1450.0, -30.0, 6850.0))
	var hit := sector.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.collider.name != "B7_TerrainCollision":
		push_error("Un rayo desde arriba no encuentra el suelo de Puerto Viejo")
		failures += 1
	for name in ["B7_Terrain", "B7_Sea", "CoastalCliff_00", "CoastalCliff_01", "CoastalCliff_02", "CoastalSaplings_00", "CameraAnchor/IsometricCamera"]:
		if sector.get_node_or_null(name) == null:
			push_error("Falta %s" % name)
			failures += 1
	var capture_path := OS.get_environment("ZC_BAHIA_CAPTURE")
	if capture_path != "" and failures == 0:
		if OS.get_environment("ZC_BAHIA_DETAIL") == "1":
			sector.get_node("CameraAnchor").position = Vector3(1760.0, 0.0, 6860.0)
			sector.get_node("CameraAnchor/IsometricCamera").size = 95.0
		await process_frame
		await process_frame
		var capture_error := root.get_texture().get_image().save_png(capture_path)
		if capture_error != OK:
			push_error("No se pudo guardar la captura: %d" % capture_error)
			failures += 1
	print("BAHIA B7: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	quit(0 if failures == 0 else 1)
