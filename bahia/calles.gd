extends "res://terrain.gd"
## Baldosas planas de 18 m. Reutilizan la calzada y el generador de hierbas de la alfa.
var surface = ShaderMaterial.new()
var patches = []
var frontages = []
var tiles = []

func _ready():
	rng.seed=583214
	compact=true
	var noise=FastNoiseLite.new()
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=0.195
	noise.fractal_octaves=3
	var tex=noise.get_seamless_image(256,256)
	tex.generate_mipmaps()
	surface.shader=Shader.new()
	# UV2 mantiene las dimensiones locales aunque se reutilicen las UV de la alfa.
	surface.shader.code=GROUND.replace("SPECULAR = .31;", """
	SPECULAR = .31;
	vec2 border_dist=min(UV2,1.-UV2)*vec2(18.,19.);
	float end_fade=min(mix(border_dist.x,2.,smoothstep(.65,.93,COLOR.r)),border_dist.y);
	ALPHA=smoothstep(0.05,1.1,end_fade+grit*.35);
	""")
	surface.set_shader_parameter("detail",ImageTexture.create_from_image(tex))
	var white=Image.create(4,4,false,Image.FORMAT_L8)
	white.fill(Color.WHITE)
	surface.set_shader_parameter("cover",ImageTexture.create_from_image(white))
	for scan in [["tar","worn_asphalt"],["turf","aerial_grass_rock"],["litter","forest_floor"]]:
		for channel in [["color","Diffuse"],["relief","nor_gl"],["arm","arm"]]:
			surface.set_shader_parameter(scan[0]+"_"+channel[0],load("res://public/materials/%s_%s.jpg"%[scan[1],channel[1]]))
	material.shader=Shader.new()
	material.shader.code=VEGETATION
	material.set_shader_parameter("aggregate",preload("res://public/materials/worn_asphalt_Diffuse.jpg"))
	# Las dos aceras de un pueblo se unen en el eje a 11 m, sin superponer calzadas.
	for i in 6:
		var paired=i>=3
		var plane=PlaneMesh.new()
		plane.size=Vector2(18,18 if paired else 19)
		var arr=plane.get_mesh_arrays()
		var uv=arr[Mesh.ARRAY_TEX_UV]
		arr[Mesh.ARRAY_TEX_UV2]=uv.duplicate()
		for j in uv.size():
			var v=arr[Mesh.ARRAY_VERTEX][j]
			if paired: arr[Mesh.ARRAY_TEX_UV2][j].y=0.5*uv[j].y
			uv[j]=(Vector2(20+(i%3)*12,55.0 if paired else 58.5)+Vector2(v.x,v.z)+Vector2.ONE*48)/224.0
		arr[Mesh.ARRAY_TEX_UV]=uv
		var patch=ArrayMesh.new()
		patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		patch.surface_set_material(0,surface)
		patches.append(patch)

func pavement(lot,index,paired=false):
	var axis=11 if paired else 8
	var v=lot.to_global(Vector3(0,0,axis))
	frontages.append(Vector2(v.x,v.z))
	var node=MeshInstance3D.new()
	node.mesh=patches[index%3+(3 if paired else 0)]
	node.position=Vector3(0,0.011,2.0 if paired else 2.5)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(node)
	tiles.append(node)
	for side in [-1,1]:
		if paired and side>0: continue
		for i in 52:
			var x=rng.randf_range(-8.8,8.8)
			if abs(x)<1.48:continue
			var at=Vector3(x,0.025,axis+side*rng.randf_range(3.08,3.93))
			_tuft(at,rng.randf_range(0.09,0.34),Color("798055"))
			if i%3==0:_fallen(at,5)
		for j in 24:
			_tuft(Vector3(side*rng.randf_range(6.8,8.9),0.02,rng.randf_range(-6,4)),rng.randf_range(0.13,0.38),Color("686d41"))
	_commit()
	get_child(-1).transform=lot.global_transform

func join_tiles():
	# Solo los extremos libres de una calle se difuminan hacia la hierba.
	for i in tiles.size():
		var node=tiles[i]
		var arrays=node.mesh.surface_get_arrays(0)
		var ends=PackedColorArray()
		for vertex in arrays[Mesh.ARRAY_VERTEX]:
			var dx=signf(vertex.x)*node.global_basis.x.x*18.0
			var connected=frontages.has(frontages[i]+Vector2(dx,0))
			ends.append(Color(1.0 if connected else 0.0,0,0))
		arrays[Mesh.ARRAY_COLOR]=ends
		node.mesh=ArrayMesh.new()
		node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		node.material_override=surface
