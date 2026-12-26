extends RefCounted
## Trazado cerrado. Una superficie de grava y traviesas con dos rieles.
const PATH = "M980 4000 L980 2100 Q980 1020 2070 1020 L3010 1020 Q3290 1020 3660 1140 H4730 Q5330 1140 6000 1080 Q7080 990 7080 2130 L7080 5000 Q7080 6180 6240 6040 Q5200 5600 4350 5590 H3280 Q2210 5580 1750 6220 Q980 6610 980 5520 L980 4000"
var line = PackedVector2Array()

func build(island):
	var curve = preload("res://bahia/rutas.gd").curve(PATH)
	var vertices = PackedVector3Array()
	var uvs = PackedVector2Array()
	var indices = PackedInt32Array()
	var occupied = {}
	var concrete = StandardMaterial3D.new()
	concrete.albedo_texture=preload("res://public/materials/concrete_moss_Diffuse.jpg")
	concrete.uv1_triplanar=true
	concrete.albedo_color=Color("8c8a81")
	var beam=BoxMesh.new()
	beam.size=Vector3(3.2,0.66,4.24)
	beam.material=concrete
	var steps = ceili(curve.get_baked_length()/3.0)
	for i in steps+1:
		var t = curve.get_baked_length()*i/steps
		var p = curve.sample_baked(t)
		var tangent = (curve.sample_baked(t+1)-curve.sample_baked(t-1)).normalized()
		var side = Vector2(-tangent.y,tangent.x)
		if island.shore_distance(p.x,p.y)<3:
			var support=MeshInstance3D.new()
			support.mesh=beam
			support.position=Vector3(p.x,-0.33,p.y)
			support.rotation.y=-tangent.angle()
			island.add_child(support)
		line.append(p)
		occupied[Vector2i(p/4)] = true
		for sign_x in [-1,1]:
			var v = p+side*2.15*sign_x
			vertices.append(Vector3(v.x,0.013,v.y))
			uvs.append(Vector2(sign_x*2.15,t))
		if i:
			for a in [-2,0,-1,-1,0,1]: indices.append(i*2+a)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	var track=MeshInstance3D.new()
	track.mesh=ArrayMesh.new()
	track.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D gravel:source_color,repeat_enable;
uniform sampler2D plank:source_color,repeat_enable;
void fragment(){
	float x=abs(UV.x);
	float sleeper=step(abs(fract(UV.y/0.69)-0.5),0.17)*step(x,1.31);
	float rail=1.-smoothstep(0.035,0.065,abs(x-0.718));
	vec3 stone=texture(gravel,UV/3.).rgb*.44;
	vec3 timber=texture(plank,UV.yx/1.9).rgb*vec3(.46,.33,.23);
	ALBEDO=mix(mix(stone,timber,sleeper),vec3(.5,.46,.41),rail);
	METALLIC=rail*.75;
	ROUGHNESS=.89-rail*.56;
}
"""
	mat.set_shader_parameter("gravel",preload("res://bahia/gravel_road.jpg"))
	mat.set_shader_parameter("plank",preload("res://public/materials/wood_planks_dirt_Diffuse.jpg"))
	track.material_override=mat
	island.add_child(track)
	track.create_trimesh_collision()
	# Retirar únicamente árboles en el corredor. El recorrido nunca usa las copas lejanas.
	for cell in island.vegetation.cells.values():
		for i in range(cell.size()-1,-1,-1):
			var v = cell[i].origin
			var k = Vector2i(v.x/4,v.z/4)
			for offset in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if occupied.has(k+offset):
					cell.remove_at(i)
					break
