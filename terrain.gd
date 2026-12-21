extends Node3D
## Decoration only. The server uses the flat XZ collision map in world.gd.
const World = preload("res://world.gd")
const TILE := 16
var compact=false
var rich=false
const GROUND := """
shader_type spatial;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform sampler2D cover : repeat_disable, filter_linear_mipmap;
uniform sampler2D tar_color : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tar_relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D tar_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D turf_color : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D turf_relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D turf_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D litter_color : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D litter_relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D litter_arm : repeat_enable, filter_linear_mipmap;

// The palette below is authored in sRGB. Compatibility renders in sRGB already.
vec3 palette(vec3 c){
	return OUTPUT_IS_SRGB ? c : pow(max(c,vec3(0.)),vec3(.454545));
}

void fragment() {
	vec2 p = UV * 224.0 - 48.0;
	vec2 axes = abs(p - 64.0);
	float road = min(axes.x, axes.y);
	float along = max(axes.x, axes.y);
	// Scales run from whole clearings down to a few centimetres of aggregate.
	float slope = texture(detail, p*.0065).r;
	float root = texture(detail, p*.027 + .34).r;
	float stone = texture(detail, p*.105).r;
	float grain = texture(detail, p*.44).r;
	float grit = (grain-.5)*.62 + (stone-.5)*.38;
	float shoulder = road + (root-.5)*.77 + grit*.75;
	float apron = smoothstep(2.44,3.32,shoulder);
	float moss = slope*.54 + root*.32 + stone*.14;
	// Two worn tracks lead from outpost to outpost.
	vec2 tracks = abs(abs(axes - 42.0) - .84);
	float track = min(tracks.x,tracks.y);
	float yard = max(abs(axes.x - 42.0),abs(axes.y - 42.0));
	float worn = max((1.0-smoothstep(.08,.65,track+grit*.44))*.82,
			1.0-smoothstep(2.75,9.5,yard+root*3.2));
	// Use gradients from the undistorted surface. Only the narrow road margin
	// samples both tar and meadow, and a small UV drift hides repeating stones.
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	// Orthographic projection gives one common mip footprint. Constants below
	// are log2 of the UV scales and account for the 256px noise tile.
	float lod = log2(1024.0*max(length(dx),length(dy)))-.47;
	float bank = smoothstep(2.76,3.04,shoulder);
	vec3 soil = vec3(0.);
	vec2 soil_normal = vec2(.5);
	float soil_rough = .9;
	if (bank>0.) {
		vec2 g = (p + vec2(slope,root)*.23)*.103;
		vec2 l = (p + vec2(root,slope)*.075)*.28;
		vec3 grass = palette(textureLod(turf_color,g,lod-3.28).rgb);
		vec3 leaves = palette(textureLod(litter_color,l,lod-1.84).rgb);
		vec2 grass_arm = textureLod(turf_arm,g,lod-3.28).rg;
		vec2 leaf_arm = textureLod(litter_arm,l,lod-1.84).rg;
		float erosion = max(worn,1.0-smoothstep(3.14,4.63,shoulder+grit+.82*(slope-.4)));
		float mulch = smoothstep(.41,.68,root*.71+stone*.29+grit*.25+erosion*.49);
		float warmth = smoothstep(.25,.7,moss);
		vec3 pigment = mix(vec3(.37,.54,.45),vec3(.91,1.07,.66),warmth);
		grass = grass*pigment + vec3(.013,.045,.061);
		grass = mix(grass,vec3(dot(grass,vec3(.24,.65,.11))),.19);
		leaves *= mix(vec3(.49,.58,.58),vec3(.8,.83,.75),warmth*.77+.23*erosion);
		vec2 arm = mix(grass_arm,leaf_arm,mulch);
		soil = mix(grass,leaves,mulch)*(.80+.29*arm.r)+grit*.097;
		soil *= .82 + slope*.34;
		soil_normal = mix(textureLod(turf_relief,g,lod-3.28).rg,
			textureLod(litter_relief,l,lod-1.84).rg,mulch);
		soil_rough = arm.g;
	}

	// Cold tar, eroded aggregate, and compacted tyre paths.
	vec3 asphalt = vec3(0.);
	vec2 asphalt_normal = vec2(.5);
	float asphalt_rough = .9;
	if (bank<1.) {
		vec2 t = p*.175 + vec2(root,slope)*.005;
		vec3 sample_tar = palette(textureLod(tar_color,t,lod-2.51).rgb);
		vec2 arm = textureLod(tar_arm,t,lod-2.51).rg;
		float wheels = abs(abs(road-1.46)-.69);
		asphalt = sample_tar*vec3(.89,1.085,1.23)*(.79+.31*arm.r);
		asphalt += grit*.074 + (slope-.5)*.111 - (1.0-smoothstep(.0,.29,wheels))*.028;
		asphalt *= 1.0-.16*smoothstep(.57,.77,stone*.49+root*.51);
		asphalt += vec3(.139,.081,.022)*apron;
		float weather = smoothstep(.37,.66,stone*.27 + grain*.37 + root*.17 + arm.r*.19);
		float side = (1.0-smoothstep(.037,.068,abs(road-2.6)+grit*.074))*step(3.07,along);
		float center = (1.0-smoothstep(.049,.094,abs(road)+grit*.059))*step(4.0,along)*step(1.19+grit*.3,mod(along,3.05));
		float stop = (1.0-smoothstep(.081,.116,abs(axes.x-3.35)+grit*.067))*step(.06,road)*step(axes.y,2.6)*step(0.,(p.x-64.)*(p.y-64.));
		asphalt = mix(asphalt,vec3(.793,.777,.664),weather*max(side,stop)*.93);
		asphalt = mix(asphalt,vec3(.97,.672,.238),weather*center);

		// Opaque sky reflection, broken banks and a thin bright lip. No screen copy.
		float basin = textureLod(detail,p*.005 + vec2(.503,.139),0.0).r;
		float water = basin*.82+.017 + root*.134 + stone*.046 + grit*.022 - apron*.14 + (arm.r-.64)*.026;
		float rim = 1.0-smoothstep(.0,.012,abs(water-.665));
		float wet = smoothstep(.526,.667,water);
		float pool = smoothstep(.662,.685,water);
		vec3 sky = mix(vec3(.205,.305,.35),vec3(.471,.566,.595),smoothstep(.35,.75,root*.46+slope*.38+stone*.16));
		float glint = textureLod(detail,vec2(p.x-p.y, p.x+p.y)*vec2(.023,.42) + TIME*.034,lod-3.69).r;
		sky += (smoothstep(.637,.75,glint)*.19+rim*.11)*vec3(.86,.94,1.);
		asphalt *= 1.0 - wet*.36;
		asphalt = mix(asphalt,sky,pool*.55) + rim*.054;
		asphalt_normal = mix(textureLod(tar_relief,t,lod-2.51).rg,vec2(.5),pool);
		asphalt_rough = mix(arm.g,.18,wet);
	}
	vec3 col = mix(asphalt, soil, bank);
	// Baked, single-channel occlusion around the densest brush.
	col *= texture(cover,p/128.0).r;
	float edge = 64.0-along;
	col = mix(col,vec3(.89,.516,.139),step(abs(edge-.24),.073)*step(.6,mod(road,1.8)));
	col = mix(col,vec3(.075,.100,.10),smoothstep(-.25,4.,-edge)*.92);
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col,vec3(0.0)),vec3(2.2));
	NORMAL_MAP = vec3(mix(asphalt_normal,soil_normal,bank),1.);
	NORMAL_MAP_DEPTH = .78;
	ROUGHNESS = mix(asphalt_rough,soil_rough,bank);
	SPECULAR = .31;
}
"""

# COLOR.a holds bend weight, never transparency. Terrain batches remain opaque.
const VEGETATION := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D aggregate : source_color,repeat_enable,filter_linear_mipmap;
void vertex(){
	float w = COLOR.a;
	vec2 pos = VERTEX.xz;
	float gust = sin(dot(pos,vec2(.9,.41)) - TIME*2.7)*.68 + sin(dot(pos,vec2(.54,1.78)) - TIME*4.1)*.32;
	VERTEX.xz += vec2(.084,.037)*w*gust;
	VERTEX.y -= .018*w*abs(gust);
}
void fragment(){
	NORMAL = VIEW_MATRIX[1].xyz;
	vec3 col=COLOR.rgb;
	if(COLOR.a<.03){
		vec2 ground=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
		float grain=texture(aggregate,ground*.63).r;
		col*=clamp(.43+grain*2.75,.44,1.77);
	}
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col,vec3(2.2));
	ROUGHNESS = 1.0;
}
"""
var rng := RandomNumberGenerator.new()
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var material := ShaderMaterial.new()
const MASK_SIZE := 512
var cover := PackedByteArray()
var floors: Array[Rect2] = []

func _ready() -> void:
	rng.seed = 583214
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = .195
	noise.fractal_octaves = 3
	var image := noise.get_seamless_image(256,256)
	image.generate_mipmaps()
	var shader := Shader.new()
	shader.code = GROUND.replace("NORMAL_MAP_DEPTH = .78;", "NORMAL_MAP_DEPTH = 0.;").replace("SPECULAR = .31;", "SPECULAR = 0.;") if compact else GROUND
	var ground_material := ShaderMaterial.new()
	ground_material.shader = shader
	ground_material.set_shader_parameter("detail", ImageTexture.create_from_image(image))
	for scan in [["tar","worn_asphalt"],["turf","aerial_grass_rock"],["litter","forest_floor"]]:
		for channel in [["color","Diffuse"],["relief","nor_gl"],["arm","arm"]]:
			var source := "res://public/materials/%s_%s.jpg" % [scan[1],channel[1]]
			ground_material.set_shader_parameter(scan[0]+"_"+channel[0],load(source))
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(224,224)
	floor_mesh.material = ground_material
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.position = Vector3(64,0,64)
	floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_node)
	material.shader = Shader.new()
	material.shader.code = VEGETATION
	material.set_shader_parameter("aggregate",load("res://public/materials/worn_asphalt_Diffuse.jpg"))
	cover.resize(MASK_SIZE*MASK_SIZE)
	cover.fill(255)
	for s in World.sites:
		floors.append(Rect2(s[0]-10.18,s[1]-9.18,8.36,6.36))
	# One visible draw per sector, including all blades, litter and pavement damage.
	for x in range(0,World.size,TILE):
		for z in range(0,World.size,TILE):
			_populate(x,z)
			_commit()
	var shadows := Image.create_from_data(MASK_SIZE,MASK_SIZE,false,Image.FORMAT_L8,cover)
	shadows.generate_mipmaps()
	ground_material.set_shader_parameter("cover", ImageTexture.create_from_image(shadows))
	cover.clear()

func _shade(p:Vector3, weight:float) -> void:
	var center := Vector2(p.x,p.z)*4.0
	for z in range(maxi(0,int(center.y)-3),mini(MASK_SIZE,int(center.y)+4)):
		for x in range(maxi(0,int(center.x)-3),mini(MASK_SIZE,int(center.x)+4)):
			var t := maxf(0.0,1.0-center.distance_squared_to(Vector2(x+.5,z+.5))*.085)
			var i := x+z*MASK_SIZE
			cover[i] = mini(cover[i],int(255.0-weight*t*t))

func _inside(p:Vector3) -> bool:
	var pos := Vector2(p.x,p.z)
	for house in floors:
		if house.has_point(pos):return true
	return false

func _commit() -> void:
	if vertices.is_empty(): return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,material)
	var batch := MeshInstance3D.new()
	batch.mesh = mesh
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	vertices = PackedVector3Array()
	colors = PackedColorArray()

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,tip:Color, bend:=0.0, root_weight:=0.0, mid_weight:=-1.0) -> void:
	col.a=root_weight
	tip.a=bend
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	colors.append(col)
	if mid_weight>=0.0:col.a=mid_weight
	colors.append(col)
	colors.append(tip)

func _stripe(a:Vector3,b:Vector3,w:float,col:Color) -> void:
	var t := (b-a).cross(Vector3.UP).normalized()*w
	_tri(a+t,a-t,b+t,col,col)
	_tri(b+t,a-t,b-t,col,col)

func _tuft(p:Vector3,h:float,col:Color) -> void:
	var dark := col.darkened(.62)
	for i in (7 if compact else 14):
		var v := Vector3(rng.randf()-.5,0,rng.randf()-.5)*h
		var q := p+v*.63
		var across := v.cross(Vector3.UP)*(.112 if compact else .068)
		var tip := q+v+Vector3.UP*h*rng.randf_range(.52,1.25)
		var blade:=col.lerp(Color("8e845e"),rng.randf()*.51)
		var mid:=q.lerp(tip,.54)+Vector3.UP*h*.23-v*.18
		_tri(q-across,q+across,mid+across*.72,dark,blade,.31)
		_tri(q-across,mid+across*.72,mid-across*.72,dark,blade,.31,.0,.31)
		_tri(mid-across*.72,mid+across*.72,tip,blade,blade.lightened(.08),.75,.31)

func _fern(p:Vector3,h:float,col:Color) -> void:
	# Folded spear leaves arch away from a dark crown.
	var phase := rng.randf()*TAU
	for i in 12:
		var theta := phase+i*2.4
		var dir := Vector3(sin(theta),0,cos(theta))
		var r := rng.randf_range(.55,1.2)*h
		var v := dir*r
		var side := v.cross(Vector3.UP)*.043
		var base := p+v*.06
		var mid := p+v*.52+Vector3.UP*(1.15-.03*i)*r
		var tip := p+v+Vector3.UP*(1.52-.097*i)*r
		var a := mid+side-Vector3.UP*.08*r
		var b := mid-side-Vector3.UP*.08*r
		var bright := col.lightened(rng.randf()*.165)
		_tri(base,a,mid,col.darkened(.54),bright,.4,0,.4)
		_tri(base,mid,b,col.darkened(.45),col,.4,0,.4)
		_tri(mid,a,tip,bright.darkened(.17),bright,.80,.4)
		_tri(b,mid,tip,col.darkened(.29),col,.80,.4)

func _grass_seed(p:Vector3,h:float) -> void:
	for i in 4:
		var q := p+Vector3(rng.randf()-.5,0,rng.randf()-.5)*.45
		if _inside(q):continue
		var head := q+Vector3(rng.randf_range(-.21,.32),h*rng.randf_range(.8,1.31),rng.randf_range(-.15,.21))
		var side := Vector3(.005,0,-.005)
		var col := Color("cd944f").lerp(Color("f3da98"),rng.randf())
		_tri(q+side,q-side,head,Color("564629"),col,.87)
		_tri(head+side*2.,head-side*2.,head+(head-q)*.26,col.darkened(.24),col,1.0,.87)

func _brush(p:Vector3) -> void:
	if _inside(p):return
	_shade(p,113.0)
	var color := Color("3f5f33").lerp(Color("98923c"),rng.randf()*.82)
	if rng.randf()<.14: color=Color("976838")
	var main := rng.randf_range(.28,.47)
	_fern(p,main,color)
	for i in 6:
		var q := p+Vector3(rng.randf()-.5,0,rng.randf()-.5)*1.17
		if _inside(q):continue
		var h := rng.randf_range(.23,.42)
		var shade := color.darkened(rng.randf()*.27)
		_tuft(q,h,shade)
		if i==1:_fern(q,h,shade)
		if i==2 and rng.randf()>.35:_grass_seed(q,h*1.43)

func _fallen(p:Vector3,n:int) -> void:
	# Amber leaves washed to the sides of the road.
	for i in n:
		var q := p+Vector3(rng.randf()-.5,0,rng.randf()-.5)*1.25
		q.y=.018+rng.randf()*.012
		var v := Vector3(rng.randf()-.5,0,rng.randf()-.5)*.156
		var col := Color("673f28").lerp(Color("ae713b"),rng.randf())
		var width := v.cross(Vector3.UP)*.465
		_tri(q-v,q+width,q+v,col.darkened(.14),col.lightened(.045),.09)
		_tri(q-width,q-v,q+v,col.darkened(.36),col,.09)

func _edge_detail(x:int,z:int) -> void:
	# Add strips of growth only to the shoulders and the bases of the walls.
	for axis in 2:
		for side in [-1,1]:
			var fixed:float = 64+side*3.35
			var start := z if axis==0 else x
			if fixed<start or fixed>=start+TILE:continue
			for k in 10:
				var u := (x if axis==0 else z)+rng.randf()*TILE
				if absf(u-64)<3.2:continue
				var q := Vector3(u,.005,fixed) if axis==0 else Vector3(fixed,.005,u)
				q+=Vector3(rng.randf()-.5,0,rng.randf()-.5)*.55
				if k%2==0:_brush(q)
				elif not _inside(q):_tuft(q,.37,Color("b49851"))
				var inward := (Vector3.BACK if axis==0 else Vector3.RIGHT)*float(side)
				_fallen(q-inward*.53,9)
				for n in 4:
					var center := q-inward*rng.randf_range(.31,.72)
					_stone(center+Vector3(rng.randf()-.5,0,rng.randf()-.5)*.55,rng.randf_range(.035,.09))
	for s in World.sites:
		var base := Vector3(s[0]-6,.006,s[1]-6)
		if base.x<x or base.x>=x+TILE or base.z<z or base.z>=z+TILE:continue
		for side in [-1,1]:
			for j in 7:
				var d := (j-3)*1.36
				if absf(d)<1.55:continue
				var q := base+Vector3(d,0,side*3.39)
				_brush(q)
				_fallen(q,16)
			for j in [-2.75,-1.67,1.67,2.75]:
				var q := base+Vector3(side*4.36,0,j)
				_brush(q)
				_fallen(q,12)

func _meadow(x:int,z:int) -> void:
	# Low ribbons of tufted grass beyond the gravel edge.
	for axis in 2:
		for side in [-1,1]:
			var fixed:float = 64+side*4.04
			var start := z if axis==0 else x
			if fixed<start or fixed>=start+TILE:continue
			for j in 9:
				var u := (x if axis==0 else z)+rng.randf()*TILE
				if absf(u-64)<3.62:continue
				var base := Vector3(u,.008,fixed) if axis==0 else Vector3(fixed,.008,u)
				var col := Color("68803d").lerp(Color("b3a25a"),rng.randf()*.72)
				for i in 15:
					var q := base+Vector3(rng.randf()-.5,0,rng.randf()-.5)*1.34
					if _inside(q):continue
					var h := rng.randf_range(.16,.38)
					_tuft(q,h,col)
					if i==0:_grass_seed(q,.33)
					if i==1:_shade(q,76)

func _skids() -> void:
	for offset in [-.72,.72]:
		var start := Vector3(64.8+offset,.007,67.5)
		for i in 42:
			var progress := float(i+1)/42.
			var target := Vector3(64.8+offset+2.73*progress*progress,.007,67.5-7.4*progress)
			if i%9!=5:
				var wear := rng.randf()
				var tint := Color("464341").darkened(.21*progress+wear*.28)
				var normal := (target-start).cross(Vector3.UP).normalized()
				var outer := normal*.064
				var half_width := .008+.008*wear
				# Separate tread ribs leave the wet surface visible between them.
				_stripe(start,target,half_width,tint)
				_stripe(start+outer,target+outer,half_width*.91,tint)
				_stripe(start-outer,target-outer,half_width*.91,tint)
				var lip := normal*.097
				_stripe(start+lip,start.lerp(target,.68)+lip,.009,tint.lightened(.04))
			start=target

func _stone(p:Vector3,r:float) -> void:
	var a := p-Vector3(r,0,r*.33)
	var b := p+Vector3(r*.73,0,-r*.52)
	var c := p+Vector3(r*.5,0,r*.67)
	var d := p+Vector3(-r*.57,0,r*.68)
	var tip := p+Vector3(-.21,.59,.14)*r
	var base := Color("797362").darkened(rng.randf()*.33)
	_tri(a,b,tip,base,base)
	_tri(b,c,tip,base.darkened(.2),base)
	_tri(c,d,tip,base.lightened(.17),base.lightened(.1))
	_tri(d,a,tip,base,base)

func _crack(p:Vector3) -> void:
	var dir := Vector3(rng.randf()-.5,0,rng.randf()-.5)
	for i in 8:
		var end := p+dir*rng.randf_range(.25,.65)+Vector3(rng.randf()-.5,0,rng.randf()-.5)*.27
		_stripe(p,end,.027-i*.0027,Color("1e2428"))
		if i==3:
			_stripe(p,p+dir.cross(Vector3.UP)*.72,.009,Color("242a30"))
		p=end

func _populate(x:int,z:int) -> void:
	if x==64 and z==64: _skids()
	_edge_detail(x,z)
	for i in (10 if compact else 19):
		var q := Vector3(x+rng.randf()*TILE,.005,z+rng.randf()*TILE)
		if minf(absf(q.x-64),absf(q.z-64))<3.4: continue
		_brush(q)
	for n in (151 if compact else (364 if rich else 248)):
		var p := Vector3(x+rng.randf()*TILE,.009,z+rng.randf()*TILE)
		if _inside(p):continue
		var d := minf(absf(p.x-64),absf(p.z-64))
		var shoulder := d>2.68 and d<3.9
		var k := rng.randf()
		if d < 2.68:
			if k<.097: _crack(p)
			elif k<.117:
				var dir := Vector3(rng.randf()-.5,0,rng.randf()-.5)*.45
				_stripe(p,p+dir,.076,Color("88846c"))
			elif k<.25: _stone(p,rng.randf_range(.02,.062))
		elif shoulder and k<.45:
			for j in 4:
				_stone(p+Vector3(rng.randf()-.5,0,rng.randf()-.5)*.53,rng.randf_range(.025,.119))
		elif k<.12:
			_stone(p,rng.randf_range(.055,.21))
		else:
			var h := rng.randf_range(.10,.32)
			var tone := Color("496137").lerp(Color("a99843"),rng.randf())
			_tuft(p,h,tone)
			if k>.8:
				_tuft(p+Vector3(.15,0,.07),h*.85,tone)
				_tuft(p+Vector3(-.17,0,.06),h*.69,tone)
		if k>.89 and d>2.45: _fallen(p,5)
	var prev := rng.state
	if not compact:_meadow(x,z)
	rng.state=prev
	# Roadside drainage slots and the corresponding sunken steel frame.
	for flip in 2:
		for side in [-1,1]:
			var p := Vector3(x+8,.011,z+8)
			var axis := Vector3.RIGHT
			if flip==0: p.z=64+side*2.31
			else:
				p.x=64+side*2.31
				axis=Vector3.BACK
			if p.x<x or p.x>=x+TILE or p.z<z or p.z>=z+TILE: continue
			_stripe(p-axis*.39,p+axis*.39,.169,Color("252822"))
			var across := axis.cross(Vector3.UP)*.162
			for j in 10:
				var q := p+axis*(j-4.5)*.08+Vector3.UP*.006
				_stripe(q-across,q+across,.019,Color("676354"))
