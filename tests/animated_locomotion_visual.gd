extends SceneTree
## Godot --path . --script tests/animated_locomotion_visual.gd
const Survivor = preload("res://survivor_animated.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = Vector2i(1600, 900)
	await process_frame
	var studio = Node3D.new()
	root.add_child(studio)
	var camera = Camera3D.new()
	studio.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.1
	camera.position = Vector3(0, 1.5, 9)
	camera.look_at(Vector3(0, .82, 0))
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("202928")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce3ec")
	env.ambient_light_energy = .8
	camera.environment = env
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, -30, 0)
	sun.light_energy = 1.4
	studio.add_child(sun)
	var labels = CanvasLayer.new()
	root.add_child(labels)
	var poses = [
		["Caminar", "Walk", "", -2.1],
		["Correr", "Run", "", -.7],
		["Agachado en marcha", "Crouch walk (aiming)", "rifle", .7],
		["Agachado quieto", "Crouch aim idle", "rifle", 2.1],
	]
	for item in poses:
		var actor = Survivor.new()
		studio.add_child(actor)
		actor.position.x = item[3]
		actor.setup({"weapon": item[2], "stance": "crouched" if item[1].begins_with("Crouch") else "standing", "angle": 0.0}, true)
		actor.rotation.y = 0.0
		actor._animation.play(item[1], 0.0)
		actor._animation.seek(actor._animation.get_animation(item[1]).length * .45, true)
		actor._update_weapon()
		var label = Label.new()
		label.text = item[0]
		label.position = Vector2((item[3] + 2.7) / 5.4 * 1600 - 70, 775)
		label.add_theme_font_size_override("font_size", 26)
		labels.add_child(label)
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var output = OS.get_environment("TEMP").path_join("zona_cero_animaciones.png")
	root.get_texture().get_image().save_png(output)
	print("Animaciones renderizadas: ", output)
	quit()
