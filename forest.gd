extends RefCounted
## Curved sprays of needles in irregular whorls. The same wind field crosses all trees.
const NEEDLES="""
shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D leaves : source_color,filter_linear_mipmap;
uniform sampler2D mask : filter_linear_mipmap;
uniform vec3 survivor_pos;
uniform bool indoors=false;
varying vec3 offset;
void vertex(){
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float bend=sin(TIME*1.15+wp.z*.51+wp.x*.31);
	VERTEX.x+=(.011+.038*COLOR.a)*bend*VERTEX.y*.19;
	VERTEX.z+=.022*COLOR.a*cos(.79*TIME+wp.x*.33);
	offset=wp-survivor_pos;
}
void fragment(){
	vec2 v=vec2(.707*(offset.x-offset.z),.426*(offset.x+offset.z)-.799*(offset.y-.95));
	if(offset.x+offset.z>.1 && dot(v,v)<(indoors ? 100.0 : 1.82))discard;
	float alpha=texture(mask,UV).r;
	if(alpha<.265)discard;
	vec3 leaf=texture(leaves,UV).rgb;
	ALBEDO=mix(leaf,vec3(dot(leaf,vec3(.24,.63,.13))),.26)*COLOR.rgb*1.32;
	ROUGHNESS=.9;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	if(dot(NORMAL,VIEW_MATRIX[1].xyz)<0.)NORMAL=-NORMAL;
	EMISSION=leaf*COLOR.rgb*.074;
}
"""
var compact=false
var rng=RandomNumberGenerator.new()
var shader=Shader.new()
var branches=[]
var trunks=[]
var materials=[]
var verts=PackedVector3Array()
var uv=PackedVector2Array()
var norms=PackedVector3Array()
var tint=PackedColorArray()
func _init():
	rng.seed=82723
	shader.code=NEEDLES
	for k in 3:
		var path="res://public/materials/"+("pine_tree_01" if k==1 else "fir_tree_01")
		var leaves=ShaderMaterial.new()
		leaves.shader=shader
		leaves.set_shader_parameter("leaves",load(path+"_twig_diff.jpg"))
		leaves.set_shader_parameter("mask",load(path+"_twig_alpha.jpg"))
		materials.append(leaves)
		branches.append(_make(k,leaves))
		var bark=StandardMaterial3D.new()
		bark.albedo_texture=load(path+"_bark_diff.jpg")
		bark.uv1_scale=Vector3(.58,3.3,1.)
		bark.roughness=1.0
		var trunk=CylinderMesh.new()
		trunk.height=6.9
		trunk.top_radius=.044
		trunk.bottom_radius=.245
		trunk.radial_segments=11
		trunk.material=bark
		trunks.append(trunk)

func _fan(p:Vector3,d:Vector3,w:float,col:Color,pine:bool):
	var right=d.cross(Vector3.UP).normalized().rotated(d.normalized(),rng.randf_range(-.55,.55))*w
	var face=(Vector3.UP*1.6+d.normalized()).normalized()
	var a=Vector2(.30,.404) if not pine else Vector2(.022,.039)
	var size=Vector2(.35,.378) if not pine else Vector2(.204,.404)
	for s in [0,1,2,2,3,0]:
		var tip=1.0 if s>1 else 0.0
		var edge=1.0 if s==1 or s==2 else -1.0
		verts.append(p+right*edge+d*tip)
		uv.append(a+size*Vector2(.5+.5*edge,1.0-tip))
		norms.append(face)
		var color=col*(.71+tip*.47)
		color.a=tip
		tint.append(color)
func _make(k:int,mat:ShaderMaterial):
	verts.clear()
	norms.clear()
	uv.clear()
	tint.clear()
	var pine=k==1
	for layer in 13:
		var f=layer/13.
		var rad=(1.0-f*.82)*rng.randf_range(1.75,2.05)
		var z=1.52+f*5.61
		var n=7 if f<.66 else 6
		for j in n:
			var angle=TAU*j/n+layer*.754+rng.randf_range(-.21,.21)
			var dir=Vector3(cos(angle),0,sin(angle))
			var side=dir.cross(Vector3.UP)
			var length=rad*rng.randf_range(.84,1.18)
			var down=rng.randf_range(-.43,-.114)+f*.5
			var origin=Vector3.UP*(z+rng.randf_range(-.14,.14))
			var bough=(dir+Vector3.UP*down)*length
			var color=[Color(.61,.75,.83),Color(.86,.99,.97),Color(1.15,.76,.5)][k]*rng.randf_range(.72,1.16)*(.54+f*.59)
			_fan(origin,bough,length*(.29 if pine else .36),color,pine)
			for q in [-1,1]:
				for m in [0,1]:
					var base=origin+bough*(.21+.278*m)
					var twig=(dir*.52+side*q*rng.randf_range(.19,.4)+Vector3.UP*(down*.52+.028))*length
					_fan(base,twig,length*(.14 if pine else .214),color,pine)
			_fan(origin+bough*.145,(dir*.55+Vector3.UP*(down+.36))*length,.23*length,color,pine)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=tint
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,mat)
	return mesh
func plant(parent:Node3D,at:Vector3,k:int,height:float,angle:float):
	var foliage=MeshInstance3D.new()
	foliage.mesh=branches[k]
	foliage.position=at
	foliage.scale=Vector3(height,height,height)
	foliage.rotation.y=angle
	parent.add_child(foliage)
	var stem=MeshInstance3D.new()
	stem.mesh=trunks[k]
	if compact:foliage.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stem.position=Vector3.UP*3.44
	foliage.add_child(stem)
	return foliage

func locate(pos:Vector3,indoors:=false):
	for mat in materials:
		mat.set_shader_parameter("survivor_pos",pos)
		mat.set_shader_parameter("indoors",indoors)



