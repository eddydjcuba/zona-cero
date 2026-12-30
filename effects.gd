extends Node3D
## Local presentation only. All points passed by the arena use world coordinates.
## Two bounded batches, independent of player count and automatic fire rate.
const World = preload("res://world.gd")
const Sim = preload("res://sim.gd")
const WIND := Vector3(0.84,0,-0.43)
const VIEW := Vector3(0.56472,0.601815,0.56472)
var _face := Basis.from_euler(Vector3(deg_to_rad(-37),PI/4,0))
const LEAVES := [Color("d39240"),Color("b75c26"),Color("f3b45a"),Color("997737")]
const MUZZLE := {"pistol":0.89,"shotgun":1.5,"rifle":1.36}
const MAX_BURSTS := 28
const MATERIAL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
varying float shape;
void vertex() { shape = INSTANCE_CUSTOM.x; }
void fragment(){
	vec2 p = UV*2.0-1.0;
	float f = max(0., 1.0-dot(p,p));
	vec3 tint = COLOR.rgb;
	if (shape > 0.8) {
		// Folded, pointed leaf with a darker midrib.
		p.y += 0.2*p.x*p.x;
		f = 1.0 - smoothstep(.72,1.,abs(p.y)+p.x*p.x);
		tint *= mix(.68,1.,smoothstep(-.01,.04,p.y));
	} else if (shape > 0.4) {
		// Fine tracer with a dim, longer tail at the left.
		f = (1.0-abs(p.y)) * smoothstep(-1.,.67,p.x) * (1.0-smoothstep(.86,1.,p.x));
	} else {
		f = f*f*f;
	}
	ALBEDO = tint;
	ALPHA = f * COLOR.a;
}
"""

var _solid: MultiMesh
var _light: MultiMesh
var _bursts: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _seeds: Array[Vector3] = []
var _near_houses: Array[Vector2] = []
var _anchor := Vector2.INF

func _ready() -> void:
	_solid = _batch(false,160)
	_light = _batch(true,192)
	_rng.seed = 7071
	for i in 88:
		_seeds.append(Vector3(_rng.randf_range(-20,20),_rng.randf_range(0,5),_rng.randf_range(-20,20)))

func _batch(additive: bool, count: int) -> MultiMesh:
	var shader := Shader.new()
	shader.code = MATERIAL.replace("unshaded,", "blend_add, unshaded,") if additive else MATERIAL
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = 3 if additive else 2
	var mesh := QuadMesh.new()
	mesh.material = material
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = true
	pool.use_custom_data = true
	pool.mesh = mesh
	pool.instance_count = count
	pool.visible_instance_count = 0
	pool.custom_aabb = AABB(Vector3(-40,-2,-40),Vector3(World.size+80,12,World.size+80))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = pool
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	return pool

func _sprite(pool: MultiMesh, pos: Vector3, axes: Basis, color: Color, shape := 0.0) -> void:
	var index := pool.visible_instance_count
	if index >= pool.instance_count: return
	pool.set_instance_transform(index,Transform3D(axes,pos))
	pool.set_instance_color(index,color)
	pool.set_instance_custom_data(index,Color(shape,0,0,0))
	pool.visible_instance_count = index+1

func _puff(pool: MultiMesh, pos: Vector3, radius: float, tint: Color, opacity: float) -> void:
	_sprite(pool,pos,_face.scaled(Vector3.ONE*radius),Color(tint,opacity))

func _streak(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var axis := b-a
	if axis.length_squared() < .00001: return
	var side := VIEW.cross(axis).normalized()*width
	_sprite(_light,(a+b)*.5,Basis(axis,side,VIEW),color,.6)

func fire(e: Dictionary, tip=null) -> void:
	var start := Vector3(e.x,e.get("height",1.39),e.y)
	var target := Vector3(e.tx,e.get("end_height",1.39),e.ty)
	var distance := start.distance_to(target)
	if distance < .04: return
	var dir := start.direction_to(target)
	var muzzle := start + dir*minf(distance*.86,MUZZLE[e.weapon])
	if tip is Vector3 and (target-tip).dot(dir)>.02:
		muzzle=tip
		dir=muzzle.direction_to(target)
	var contact: bool = e.hit != null or distance < Sim.weapons[e.weapon].range-.01
	if _bursts.size() >= MAX_BURSTS: _bursts.pop_front()
	_bursts.append({"a":muzzle,"b":target,"dir":dir,"hit":e.hit!=null,"contact":contact,
		"power":1.34 if e.weapon=="shotgun" else (.84 if e.weapon=="pistol" else 1.0),
		"fall":e.get("fall",0.0),"travel":maxf(.042,e.get("travel",distance/160.0)),"age":0.0,"seed":_rng.randf()*TAU})

func step(point: Vector3, surface: String, running: bool) -> void:
	if surface=="wood" or not running: return
	var color := Color("dcc8a2")
	if surface=="asphalt": color=Color("b9b7a8")
	elif surface=="grass": color=Color("b1a064")
	if _dust.size() >= 8: _dust.pop_front()
	_dust.append({"at":point,"color":color,"age":0.0,"thin":surface=="asphalt"})

func _draw_burst(b: Dictionary) -> void:
	var age: float = b.age
	var a: Vector3 = b.a
	var target: Vector3 = b.b
	var dir: Vector3 = b.dir
	var f := age / float(b.travel)
	if f < 1.22:
		var front := minf(1.,f+.045)
		var back := maxf(0.,f-.22)
		var tail := a.lerp(target,back) + Vector3.UP * float(b.fall) * back * (1.-back)
		for i in range(1,4):
			var u := lerpf(back,front,i/3.0)
			var tip := a.lerp(target,u) + Vector3.UP * float(b.fall) * u * (1.-u)
			_streak(tail,tip,.13,Color(1,.51,.14,.56))
			_streak(tail,tip,.046,Color(1,.92,.62,.98))
			tail = tip
	if age < .09:
		var flash := 1.-age/.09
		_puff(_light,a,1.36*b.power,Color("ff790f"),flash*.7)
		_puff(_light,a,.54*b.power,Color("ffe195"),flash)
		_streak(a-dir*.12,a+dir*.22,.125,Color(1,.87,.45,flash))
	var wisp := a + dir*age*.86 + (WIND*.39+Vector3.UP*.58)*age
	_puff(_solid,wisp,.25+age,Color("d7d3bc"),maxf(0.,.31-age*.54))
	var t := age-float(b.travel)
	if t < 0 or not b.contact: return
	var fade := maxf(0.,1.-t/.27)
	var shade := Color("803526") if b.hit else Color("ded3b6")
	_puff(_solid,target-dir*.14+Vector3.UP*t*.74,.34+1.95*t,shade,maxf(0.,.58-t*1.35))
	if fade <= 0: return
	if not b.hit: _puff(_light,target-dir*.12,.72,Color("ffbd6c"),fade*fade)
	for j in 6:
		var angle: float = b.seed+j*2.4
		var speed := Vector3(cos(angle),sin(angle*2.1)+.75,sin(angle))*1.5-dir*1.42
		var pos := target+speed*t-Vector3.UP*5.8*t*t-dir*.06
		if b.hit:
			_puff(_solid,pos,.16,Color("862b1c"),fade)
		else:
			_streak(pos-(speed-Vector3.UP*t*11.6)*.063,pos,.035,Color(1,.71,.32,fade))

func _wind(here: Vector3) -> void:
	var origin := Vector2(here.x,here.z)
	if origin.distance_squared_to(_anchor)>36.:
		_anchor = origin
		_near_houses.clear()
		for s in World.sites:
			var center := Vector2(s[0]-6,s[1]-6)
			if center.distance_squared_to(origin)<1024.: _near_houses.append(center)
	var gust := _time + .53*sin(_time*.72)
	for i in _seeds.size():
		var leaf := i<30
		var seed := _seeds[i]
		var phase := i*4.27 + _time*(1.84 if leaf else .82)
		var p := seed+WIND*gust*(1.26 if leaf else .39)
		p.x = wrapf(p.x+.54*sin(phase)-here.x,-20,20)+here.x
		p.z = wrapf(p.z+.36*cos(phase)-here.z,-20,20)+here.z
		p.y = fposmod(seed.y - .69*_time,5.) if leaf else seed.y+sin(phase)*.25
		var xz := Vector2(p.x,p.z)
		var dist := origin.distance_squared_to(xz)
		if dist>400. or dist<2.: continue
		var occluded := false
		for c in _near_houses:
			if absf(c.x-p.x)<4.15 and absf(c.y-p.z)<3.15:
				occluded=true
				break
		if occluded: continue
		var fade := smoothstep(2.,15.,dist)*(1.-smoothstep(260.,400.,dist))
		fade *= smoothstep(0.,.65,p.y)*(1.-smoothstep(4.1,5.,p.y))
		if leaf:
			var roll := phase + sin(phase)
			var axes := _face*Basis(Vector3.BACK,roll)*Basis.from_scale(Vector3(.17,.02+.083*absf(cos(phase*1.4)),1))
			_sprite(_solid,p,axes,Color(LEAVES[i%4],fade*.94),1.)
		else:
			_puff(_light,p,.105,Color("ffcb70"),fade*(.46+.31*sin(phase)))

func track(here: Vector3, dt: float) -> void:
	_solid.visible_instance_count = 0
	_light.visible_instance_count = 0
	_time += dt
	_wind(here)
	for i in range(_bursts.size()-1,-1,-1):
		var burst := _bursts[i]
		_draw_burst(burst)
		burst.age += dt
		if burst.age>.61: _bursts.remove_at(i)
	for i in range(_dust.size()-1,-1,-1):
		var dust := _dust[i]
		dust.age += dt
		var u: float = dust.age/.42
		if u>=1.:
			_dust.remove_at(i)
			continue
		var pos: Vector3 = dust.at + Vector3.UP*(.09+.2*u)+WIND*.33*u
		_puff(_solid,pos,.29+.53*u,dust.color,(.24 if dust.thin else .51)*(1.-u))
