extends Node3D

# Centro y semiejes en metros. Incluyen margen para las copas.
const RESERVAS := {
	"Aeródromo": Vector4(1650,1750,600,780),
	"Búnker": Vector4(4050,950,260,220),
	"Base militar": Vector4(6550,1950,690,550),
	"Ciudad": Vector4(1550,4050,820,860),
	"Paso Norte": Vector4(4000,4050,340,240),
	"Cantera": Vector4(6750,4200,420,330),
	"Puente": Vector4(4100,5850,190,150),
	"Puerto Viejo": Vector4(1450,6850,520,420),
	"Cuarentena": Vector4(4100,6470,320,215),
	"Santa Bruma": Vector4(4050,7510,520,195),
	"Astillero": Vector4(6750,7050,580,510),
}
const TILE := 100
var cells := {}
var surfaces := preload("res://materials.gd").new()
var active := {}
var distant := MultiMeshInstance3D.new()
var forest := preload("res://forest.gd").new()
var field := preload("res://field.gd").new()
var last_cell := Vector2i(-1,-1)
var radius := -1


func populate(island, mask: Image) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71384
	var crowns := []
	var parcels := []
	for site in RESERVAS.values():
		var extent := Vector2(site.z,site.w) + Vector2.ONE*7
		parcels.append(Rect2(Vector2(site.x,site.y)-extent,extent*2))
	# Una muestra por celda de 10 m. El ruido crea claros y bosques continuos.
	for z in range(12,7990,10):
		for x in range(12,7990,10):
			var p := Vector2(x+rng.randf_range(-3.3,3.3),z+rng.randf_range(-3.3,3.3))
			var density: float = island.noise.get_noise_2dv(p*0.32) + 0.35*island.noise.get_noise_2dv(p)
			density += 0.32*(1.0-smoothstep(900,3000,p.y))
			if rng.randf() > 0.07 + 0.89*smoothstep(-0.13,0.36,density):
				continue
			if island.shore_distance(p.x,p.y) < 24 or blocked(p,mask,parcels):
				continue
			var key := Vector2i(p/TILE)
			if not cells.has(key):
				cells[key] = []
			var size := rng.randf_range(0.85,1.85)
			var origin := Vector3(p.x,0,p.y)
			var tree := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),origin)
			cells[key].append(tree)
			crowns.append(tree.translated_local(Vector3.UP*4.2))
	var crown := SphereMesh.new()
	crown.radial_segments = 5
	crown.rings = 2
	crown.radius = 2.15
	crown.height = 6.4
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color("315435")
	crown.material = leaves
	add_child(distant)
	batch(distant,crown,crowns)
	field.setup(self,2)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46,-32,0)
	sun.light_energy = 2.2
	add_child(sun)


func blocked(p: Vector2, mask: Image, parcels: Array) -> bool:
	for area in parcels:
		if area.has_point(p):
			return true
	# Comprobar el centro y un anillo de 8 m sobre el trazado real.
	var pixel := Vector2i(p*(mask.get_width()/8000.0))
	for offset in [Vector2i.ZERO,Vector2i(4,0),Vector2i(-4,0),Vector2i(0,4),Vector2i(0,-4),
			Vector2i(3,3),Vector2i(3,-3),Vector2i(-3,3),Vector2i(-3,-3)]:
		if mask.get_pixelv(pixel+offset).v > 0.02:
			return true
	return false


func batch(node: MultiMeshInstance3D, mesh: Mesh, transforms: Array) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i in transforms.size():
		instances.set_instance_transform(i,transforms[i])
	node.multimesh = instances


func update_view(center: Vector3, camera: Camera3D) -> void:
	var key := Vector2i(center.x/TILE,center.z/TILE)
	var aspect := camera.get_viewport().get_visible_rect().size.aspect()
	var reach := ceili(camera.size * (aspect+1.75)*0.5/TILE)+1 if camera.size <= 180 else 0
	if last_cell == key and radius == reach:
		return
	last_cell = key
	radius = reach
	distant.visible = reach == 0
	var area := Rect2i(key-Vector2i.ONE*reach,Vector2i.ONE*(2*reach+1))
	for tile in active.keys():
		if reach == 0 or not area.has_point(tile):
			active[tile].queue_free()
			active.erase(tile)
	if reach == 0:
		return
	for x in range(area.position.x,area.end.x):
		for z in range(area.position.y,area.end.y):
			var tile := Vector2i(x,z)
			if cells.has(tile) and not active.has(tile):
				detail(tile)


func detail(tile: Vector2i) -> void:
	var group := Node3D.new()
	add_child(group)
	active[tile] = group
	var shade = surfaces.shadow(group,Vector3.ZERO,1,1,0.39)
	var shadows := []
	var canopies := [[],[]]
	var stems := [[],[]]
	var plants := [[],[]]
	for tree in cells[tile]:
		var k := int(tree.origin.x*31) % 2
		canopies[k].append(tree)
		stems[k].append(tree.translated_local(Vector3.UP*3.44))
		var width: float = tree.basis.x.length()*7
		shadows.append(Transform3D(Basis.from_scale(Vector3(width,1,width)),tree.origin+Vector3.UP*0.08))
		for offset in [Vector3(1,0,0),Vector3(-0.6,0,1.2),Vector3(0,0,-1.5),Vector3(1.7,0,1.5)]:
			plants[k].append(tree.translated_local(offset).scaled_local(Vector3.ONE*1.55))
	add_batch(group,shade.mesh,shadows)
	shade.free()
	for k in 2:
		var plant := "fern" + str(tile.x%4) if k == 0 else "nettle" + str(tile.x%6)
		add_batch(group,forest.branches[k],canopies[k])
		add_batch(group,forest.trunks[k],stems[k])
		add_batch(group,field.meshes[plant],plants[k])


func add_batch(group: Node3D, mesh: Mesh, transforms: Array) -> void:
	if transforms.is_empty():
		return
	var node := MultiMeshInstance3D.new()
	group.add_child(node)
	batch(node,mesh,transforms)
