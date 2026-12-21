extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var scene = preload("res://bahia/isla.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var points: PackedVector3Array = scene.get_node("Relieve").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var stride := 513
	var seen := {}
	var sizes := []
	for i in points.size():
		if points[i].y <= 0 or seen.has(i):
			continue
		var pending := [i]
		var count := 0
		while pending.size():
			var k: int = pending.pop_back()
			if seen.has(k) or points[k].y <= 0:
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
		quit(root.get_texture().get_image().save_png("res://capturas/Isla.png"))
	else:
		quit()
