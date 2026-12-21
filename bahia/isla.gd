extends Node3D

const WIDTH := 8000.0
const N := 512
const STEP := WIDTH / N
var noise := FastNoiseLite.new()
@onready var camera: Camera3D = $Vista
var center := Vector3(4000, 0, 4000)
var tilted := true
var vegetation := preload("res://bahia/vegetacion.gd").new()


func river(z: float) -> float:
	return 3830 + 240 * sin(z / 475) + 118 * sin(z / 173) + 52 * sin(z / 82)


func shore_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var relief := noise.get_noise_2dv(p)
	var jagged := relief * 195 + noise.get_noise_2dv(p * 3.7) * 64
	var corner := (p - Vector2(4000, 3910)).abs() - Vector2(2450, 2350)
	var land := 1220 - corner.max(Vector2.ZERO).length()
	var bay := (p - Vector2(4040, 7520)) * Vector2(0.83, 1)
	land = minf(land, bay.length() - 1840)
	var islands := maxf(610 - ((p - Vector2(3920, 6470)) * Vector2(0.79, 1.52)).length(),
			490 - ((p - Vector2(3900, 7510)) * Vector2(0.38, 1.85)).length())
	islands = maxf(islands, 196 - p.distance_to(Vector2(5010, 6900)))
	islands = maxf(islands, 152 - p.distance_to(Vector2(2770, 6640)))
	var shore := maxf(land, islands) + jagged
	if z < 6000:
		var half_width := 67 + 25 * relief + 160 * smoothstep(4970, 5850, z)
		shore = minf(shore, absf(x - river(z)) - half_width)
	return shore


func _ready() -> void:
	noise.seed = 36417
	noise.frequency = 0.0023
	noise.fractal_octaves = 5
	var points := PackedVector3Array()
	var zones := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in N + 1:
		for col in N + 1:
			var x := col * STEP
			var z := row * STEP
			points.append(Vector3(x, 0, z))
			# Distancia a la orilla y mezcla de biomas, independientes de la altura.
			var region := noise.get_noise_2d(x * 0.32, z * 0.32)
			zones.append(Vector2(shore_distance(x,z), region + 0.35 * noise.get_noise_2d(x,z)))
			if row < N and col < N:
				var a := row * (N + 1) + col
				var b := a + N + 1
				indices.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = zones
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://bahia/relieve.gdshader")
	for surface in ["aerial_grass_rock", "forest_floor", "mossy_rock", "worn_asphalt"]:
		mat.set_shader_parameter(surface, load("res://public/materials/%s_Diffuse.jpg" % surface))
	preload("res://bahia/rutas.gd").install(mat)
	mesh.surface_set_material(0, mat)
	$Relieve.mesh = mesh
	preload("res://bahia/rutas.gd").build(self)
	var bridges := preload("res://bahia/puentes.gd").new()
	bridges.name = "Puentes"
	add_child(bridges)
	bridges.build(self)
	add_child(vegetation)
	vegetation.populate(self,mat.get_shader_parameter("routes").get_image())
	update_view()


func update_view() -> void:
	camera.position = center + (Vector3(8000, 8000, 8000) if tilted else Vector3(0, 10000, 0))
	camera.look_at(center, Vector3.FORWARD if not tilted else Vector3.UP)
	vegetation.update_view(center,camera)


func _process(delta: float) -> void:
	var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if move != Vector2.ZERO:
		center += Vector3(move.x, 0, move.y) * camera.size * delta * 0.6
		center = center.clamp(Vector3.ZERO, Vector3(WIDTH, 0, WIDTH))
		update_view()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		tilted = not tilted
		if camera.size >= 7100:
			camera.size = 7100 if tilted else 8350
		update_view()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(35, camera.size / 1.2)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(9000, camera.size * 1.2)
		update_view()
