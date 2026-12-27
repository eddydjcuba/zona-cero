extends Node3D

const Routes = preload("res://bahia/rutas.gd")
const BARRIER := preload("res://models/bahia/concrete_road_barrier_02/concrete_road_barrier_02_2k.gltf")
var steel := StandardMaterial3D.new()
var concrete := StandardMaterial3D.new()
var batches := {}
var spans=[]
var amber=StandardMaterial3D.new()

func build(island):
	steel.albedo_texture = preload("res://public/materials/rusty_painted_metal_Diffuse.jpg")
	steel.albedo_color = Color("b99178")
	steel.metallic = 0.32
	steel.normal_texture=preload("res://public/materials/rusty_painted_metal_nor_gl.jpg")
	concrete.normal_texture=preload("res://public/materials/concrete_moss_nor_gl.jpg")
	amber.albedo_color=Color("ffa938")
	amber.emission_enabled=true
	amber.emission=Color("633205")
	concrete.albedo_texture = preload("res://public/materials/concrete_moss_Diffuse.jpg")
	for mat in [steel,concrete]:
		mat.normal_enabled=true
		mat.normal_scale=.78
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE * 0.35
	for path in Routes.ROADS:
		var line := Routes.curve(path)
		var start := -1
		for d in ceili(line.get_baked_length()):
			var p := line.sample_baked(d)
			if island.shore_distance(p.x,p.y) <= 0:
				if start < 0:
					start = d
			elif start >= 0:
				span(line,start-10,d+10)
				start = -1


func span(line: Curve2D, start: float, finish: float):
	var bridge := StaticBody3D.new()
	bridge.name = "Puente_%02d" % (get_child_count()+1)
	add_child(bridge)
	spans.append([line,start,finish])
	batches = {steel: [], concrete: [], amber: []}
	var count := ceili((finish-start)/5.0)
	var high := 4.5 if finish-start > 200 else 2.8
	for side in [-1,1]:
		var previous := Vector3.ZERO
		for i in count+1:
			var d := lerpf(start,finish,float(i)/count)
			var p := line.sample_baked(d)
			var dir := (line.sample_baked(d+3)-line.sample_baked(d-3)).normalized()
			var lateral := Vector3(-dir.y,0,dir.x)*float(side)
			var point := Vector3(p.x,0,p.y)+lateral*5.8
			var top := point+Vector3.UP*high
			beam(point,top,0.29,0.29,steel)
			if i%5 == 0 or i == count:
				beam(point-Vector3.UP*2,point+Vector3.UP*0.08,1.2,1.2,concrete)
			if i == 0 or i == count:
				var barrier := BARRIER.instantiate()
				barrier.position = point+Vector3(dir.x,0,dir.y)*(-0.78 if i == 0 else 0.78)
				barrier.rotation.y = -dir.angle()
				bridge.add_child(barrier)
				var end_stop := CollisionShape3D.new()
				var block := BoxShape3D.new()
				block.size = Vector3(1.57,1.1,0.46)
				end_stop.shape = block
				end_stop.position = barrier.position + Vector3.UP*0.55
				end_stop.rotation = barrier.rotation
				bridge.add_child(end_stop)
			if i > 0:
				var up := Vector3.UP*high
				beam(previous+up*0.94,top-0.06*up,0.46,0.07,steel)
				beam(previous+Vector3.UP*0.52,point+Vector3.UP*0.52,0.12,0.12,steel)
				beam(previous+up,top,0.36,0.27,steel)
				beam(previous,point,0.85,0.48,concrete)
				beam(previous+Vector3.UP,point+Vector3.UP,0.16,0.15,steel)
				beam(previous+up if i%2 else previous,point if i%2 else top,0.18,0.2,steel)
				for j in range(1,4):
					var upright=previous.lerp(point,j*.25)
					beam(upright+Vector3.UP*.22,upright+Vector3.UP*1.04,.074,.074,steel)
				beam(previous+Vector3.UP*1.23,point+Vector3.UP*1.23,.12,.10,steel)
				beam(point+Vector3.UP*1.16,point+Vector3.UP*1.42,.32,.32,amber)
				# El tablero usa la malla y la colisión continuas de Asfalto.
				var edge := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(0.85,1.1,previous.distance_to(point)+0.04)
				edge.shape = box
				edge.position = (previous+point)*0.5 + Vector3.UP*0.55
				edge.basis = Basis.looking_at(point-previous)
				bridge.add_child(edge)
			previous = point
	for mat in batches:
		var mesh := BoxMesh.new()
		mesh.material = mat
		var parts := MultiMesh.new()
		parts.transform_format = MultiMesh.TRANSFORM_3D
		parts.mesh = mesh
		parts.instance_count = batches[mat].size()
		for i in parts.instance_count:
			parts.set_instance_transform(i,batches[mat][i])
		var model := MultiMeshInstance3D.new()
		model.multimesh = parts
		bridge.add_child(model)
	batches.clear()


func beam(a: Vector3,b: Vector3,w: float,h: float,mat: Material):
	var axis := b-a
	var basis := Basis.looking_at(axis,Vector3.RIGHT if axis.is_equal_approx(Vector3.UP*axis.y) else Vector3.UP)
	basis = basis * Basis.from_scale(Vector3(w,h,axis.length()+0.03))
	batches[mat].append(Transform3D(basis,(a+b)/2))
