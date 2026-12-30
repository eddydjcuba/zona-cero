extends Node3D
## Vista aislada del primer sector de Bahía del Vigía. No modifica Survival.

const ORIGIN := Vector2(1000.0, 6000.0)
const SIZE := 1000.0
const GRID := 128
const CLIFF := preload("res://models/bahia/coastal_cliff_01/coastal_cliff_01_2k.gltf")
const SAPLINGS := preload("res://models/bahia/pine_sapling_small/pine_sapling_small_1k.gltf")
const LAND_TEXTURE := preload("res://public/materials/aerial_grass_rock_Diffuse.jpg")
const ROCK_TEXTURE := preload("res://public/materials/mossy_rock_Diffuse.jpg")
const ROCK_NORMAL := preload("res://public/materials/mossy_rock_nor_gl.jpg")

var camera_anchor: Node3D
var camera: Camera3D
var noise := FastNoiseLite.new()


func _ready() -> void:
	noise.seed = 36417
	noise.frequency = 0.006
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 3
	_add_environment()
	_add_sea()
	_add_ground()
	_add_scans()
	_add_saplings()
	_add_camera()
	_add_caption()


func _process(delta: float) -> void:
	var motion := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		motion.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		motion.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		motion.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		motion.x += 1.0
	if motion != Vector3.ZERO:
		camera_anchor.position += motion.normalized() * 260.0 * delta
		camera_anchor.position.x = clampf(camera_anchor.position.x, 1000.0, 2000.0)
		camera_anchor.position.z = clampf(camera_anchor.position.z, 6000.0, 7000.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(320.0, camera.size * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(1550.0, camera.size * 1.1)


func coast_distance(x: float, z: float) -> float:
	# Positivo en tierra. Ambos trazados comparten la esquina sudeste de B7.
	var east_shore := _line(x, z, true)
	var south_shore := _line(x, z, false)
	return minf(east_shore - x, south_shore - z)


func terrain_height(x: float, z: float) -> float:
	var distance := coast_distance(x, z)
	if distance <= 0.0:
		return maxf(-8.0, distance * 0.065 - 0.3)
	var large_form := noise.get_noise_2d(x, z) * 3.2
	var small_form := noise.get_noise_2d(x * 3.1, z * 3.1) * 0.55
	var rise := minf(distance * 0.085, 27.0)
	return 0.25 + rise + (large_form + small_form) * smoothstep(8.0, 65.0, distance)


func _line(x: float, z: float, east: bool) -> float:
	var coordinates: Array[Vector2]
	var sample: float
	if east:
		coordinates = [Vector2(6000, 1960), Vector2(6300, 1920), Vector2(6600, 1870), Vector2(7000, 1780)]
		sample = z
	else:
		coordinates = [Vector2(1000, 7100), Vector2(1400, 7050), Vector2(1700, 6900), Vector2(2000, 6700)]
		sample = x
	for i in range(coordinates.size() - 1):
		if sample <= coordinates[i + 1].x:
			return lerpf(coordinates[i].y, coordinates[i + 1].y, clampf((sample - coordinates[i].x) / (coordinates[i + 1].x - coordinates[i].x), 0.0, 1.0))
	return coordinates[-1].y


func _add_ground() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var step := SIZE / float(GRID)
	for row in range(GRID + 1):
		for column in range(GRID + 1):
			var x := ORIGIN.x + column * step
			var z := ORIGIN.y + row * step
			var y := terrain_height(x, z)
			vertices.append(Vector3(x, y, z))
			var normal := Vector3(terrain_height(x - step, z) - terrain_height(x + step, z), 2.0 * step, terrain_height(x, z - step) - terrain_height(x, z + step)).normalized()
			normals.append(normal)
			uvs.append(Vector2(x / 7.0, z / 7.0))
			colors.append(Color(1.0 - smoothstep(3.0, 30.0, coast_distance(x, z)), 0.0, 0.0))
	for row in range(GRID):
		for column in range(GRID):
			var a := row * (GRID + 1) + column
			var b := a + 1
			var c := a + GRID + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://bahia/shore.gdshader")
	material.set_shader_parameter("grass_albedo", LAND_TEXTURE)
	material.set_shader_parameter("rock_albedo", ROCK_TEXTURE)
	material.set_shader_parameter("rock_normal", ROCK_NORMAL)
	mesh.surface_set_material(0, material)
	var ground := MeshInstance3D.new()
	ground.name = "B7_Terrain"
	ground.mesh = mesh
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(ground)
	var body := StaticBody3D.new()
	body.name = "B7_TerrainCollision"
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)


func _add_sea() -> void:
	var sea := MeshInstance3D.new()
	sea.name = "B7_Sea"
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000.0, 4000.0)
	sea.mesh = plane
	sea.position = Vector3(1500.0, -0.05, 6500.0)
	sea.material_override = preload("res://bahia/sea.tres")
	add_child(sea)


func _add_scans() -> void:
	var anchors := [Vector3(1670.0, 0.0, 6925.0), Vector3(1755.0, 0.0, 6865.0), Vector3(1830.0, 0.0, 6800.0)]
	for i in range(anchors.size()):
		var scan := CLIFF.instantiate()
		scan.name = "CoastalCliff_%02d" % i
		scan.position = anchors[i]
		scan.position.y = terrain_height(scan.position.x, scan.position.z) - 0.7
		scan.rotation.y = deg_to_rad(33.0)
		add_child(scan)


func _add_saplings() -> void:
	var locations := [Vector2(1545.0, 6770.0), Vector2(1595.0, 6815.0), Vector2(1640.0, 6755.0), Vector2(1610.0, 6890.0), Vector2(1680.0, 6815.0), Vector2(1510.0, 6870.0)]
	for i in range(locations.size()):
		var location: Vector2 = locations[i]
		var saplings := SAPLINGS.instantiate()
		saplings.name = "CoastalSaplings_%02d" % i
		saplings.position = Vector3(location.x, terrain_height(location.x, location.y), location.y)
		saplings.rotation.y = deg_to_rad(float(i) * 47.0)
		saplings.scale = Vector3.ONE * 5.0
		add_child(saplings)


func _add_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.54, 0.63, 0.68)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.83, 0.87)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-57.0, -37.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.76)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)


func _add_camera() -> void:
	camera_anchor = Node3D.new()
	camera_anchor.name = "CameraAnchor"
	camera_anchor.position = Vector3(1640.0, 0.0, 6810.0)
	add_child(camera_anchor)
	camera = Camera3D.new()
	camera.name = "IsometricCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 300.0
	camera.far = 5000.0
	camera.position = Vector3(-310.0, 500.0, 420.0)
	camera_anchor.add_child(camera)
	camera.look_at(camera_anchor.global_position)
	camera.current = true


func _add_caption() -> void:
	var overlay := CanvasLayer.new()
	add_child(overlay)
	var caption := Label.new()
	caption.text = "BAHÍA DEL VIGÍA  /  B7 PUERTO VIEJO  /  costa piloto\nWASD: mover vista    Rueda: zoom"
	caption.position = Vector2(24.0, 20.0)
	caption.add_theme_color_override("font_color", Color.WHITE)
	caption.add_theme_color_override("font_shadow_color", Color.BLACK)
	caption.add_theme_constant_override("shadow_offset_x", 2)
	caption.add_theme_constant_override("shadow_offset_y", 2)
	overlay.add_child(caption)
