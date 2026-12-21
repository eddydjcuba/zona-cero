extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var scene = preload("res://bahia/isla.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await physics_frame
	var bridges = scene.get_node("Puentes")
	if bridges.get_child_count() != 5:
		quit(1)
		return
	for bridge in bridges.get_children():
		for edge in bridge.get_children():
			if not edge is CollisionShape3D:
				continue
			var p: Vector3 = edge.global_position
			var side := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP)
			var contact: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(side)
			if contact.get("collider") != bridge:
				push_error("Falta lateral en " + str(p))
				quit(1)
				return
	for p in [Vector3(3860,0,4050),Vector3(3550,0,5390),Vector3(4100,0,5900),Vector3(4050,0,7050),Vector3(4050,0,1260)]:
		var down := PhysicsRayQueryParameters3D.create(p+Vector3.UP*6,p-Vector3.UP)
		var deck: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(down)
		if deck.is_empty() or deck.collider.get_parent().name != "Asfalto" or absf(deck.position.y)>0.001:
			push_error("Tablero interrumpido en " + str(p))
			quit(1)
			return
	print("Cinco tableros a nivel y laterales comprobados")
	for kind in ["Asfalto","Tierra"]:
		var road = scene.get_node_or_null(kind)
		if road == null or road.get_child_count() == 0:
			quit(1)
			return
		var vertices: PackedVector3Array = road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,vertices.size(),2):
			var width := vertices[i].distance_to(vertices[i+1])
			if absf(width-(12 if kind == "Asfalto" else 6)) > 0.005:
				quit(1)
				return
		var mid := (vertices[100]+vertices[101])*0.5
		var ray := PhysicsRayQueryParameters3D.create(mid+Vector3.UP,mid-Vector3.UP)
		var hit: Dictionary = road.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or hit.collider.get_parent() != road:
			push_error(kind)
			quit(1)
			return
		print(kind, " secciones ",vertices.size()/2)
	var points: PackedVector3Array = scene.get_node("Relieve").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var zones: PackedVector2Array = scene.get_node("Relieve").mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	for point in points:
		if point.y != 0.0:
			push_error("Desnivel en " + str(point))
			quit(1)
			return
	var material = scene.get_node("Relieve").mesh.surface_get_material(0)
	var mask: Image = material.get_shader_parameter("routes").get_image()
	var trees = scene.vegetation
	if not is_instance_valid(trees) or trees.cells.is_empty():
		quit(1)
		return
	var sample := Vector2i.ZERO
	var total := 0
	for key in trees.cells:
		if trees.cells[key].size() > trees.cells.get(sample,[]).size():
			sample = key
		for tree in trees.cells[key]:
			var p := Vector2(tree.origin.x,tree.origin.z)
			for site in trees.RESERVAS.values():
				if abs(p.x-site.x) < site.z and abs(p.y-site.y) < site.w:
					push_error("Árbol en reserva")
					quit(1)
					return
			if mask.get_pixelv(Vector2i(p*0.512)).v > 0 or scene.shore_distance(p.x,p.y) < 24:
				push_error("Árbol sobre vía u orilla")
				quit(1)
				return
			total += 1
	print("Árboles ", total, " muestra ",sample)
	if not connected(mask):
		quit(1)
		return
	var stride := 513
	var seen := {}
	var sizes := []
	for i in points.size():
		if zones[i].x <= 0 or seen.has(i):
			continue
		var pending := [i]
		var count := 0
		while pending.size():
			var k: int = pending.pop_back()
			if seen.has(k) or zones[k].x <= 0:
				continue
			if k % stride in [0,512] or k < stride or k >= stride * 512:
				push_error("Tierra en el borde")
				quit(1)
				return
			seen[k] = true
			count += 1
			for offset in [1,-1,stride,-stride,stride-1,1-stride]:
				pending.append(k + offset)
		sizes.append(count)
	sizes.sort()
	sizes.reverse()
	print("Masas de tierra por vértices ", sizes.slice(0,10))
	if sizes.size() < 6 or sizes[1] < 50000 or sizes[5] < 50:
		quit(1)
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://capturas/Isla.png") != OK:
			quit(1)
			return
		scene.center = Vector3(4050,0,6880)
		scene.camera.size = 45
		scene.update_view()
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://capturas/PuenteIsla.png") != OK:
			quit(1)
			return
		scene.center = Vector3(1550,0,4050)
		scene.camera.size = 55
		scene.update_view()
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://capturas/CruceIsla.png") != OK:
			quit(1)
			return
		scene.center = trees.cells[sample][15].origin
		scene.camera.size = 42
		scene.update_view()
		await process_frame
		await RenderingServer.frame_post_draw
		quit(root.get_texture().get_image().save_png("res://capturas/BosqueIsla.png"))
	else:
		quit()


func connected(mask: Image) -> bool:
	# Recorrer la máscara real a unos dos metros por píxel.
	var destinations := [Vector2(1450,6850), Vector2(1550,4050), Vector2(1650,1750),
		Vector2(4050,950), Vector2(6550,1950), Vector2(4000,4050), Vector2(6750,4200),
		Vector2(6750,7050), Vector2(4100,5850), Vector2(4100,6470), Vector2(4050,7510)]
	var scale_factor := mask.get_width() / 8000.0
	var pending := [Vector2i(destinations[0] * scale_factor)]
	var seen := {}
	while not pending.is_empty():
		var p: Vector2i = pending.pop_back()
		if seen.has(p) or mask.get_pixelv(p).v < 0.3:
			continue
		seen[p] = true
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			pending.append(p + offset)
	for place in destinations:
		if not seen.has(Vector2i(place * scale_factor)):
			push_error("Sin conexión en " + str(place))
			return false
	print("Red visual conectada en 11 destinos")
	return true
