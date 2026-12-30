extends Node3D
## Actor visual de Bahía. Solo consume estados de la simulación local.
signal footfall(point:Vector3,running:bool)
var visual:Node3D
var species:String
var sk:Skeleton3D
var motion
var rest={}
var cycle=0.
var clock=0.
var fall=0.
var stride=0.
var size_factor=1.
var rest_yaw=0.
var warning:MeshInstance3D

func setup(p):
	species=p.species
	clock=p.id*.73
	var asset={"caminante":"saqueador","corredor":"vigilante","pesado":"sanitario"}.get(species,species)
	visual=load("res://models/fauna/"+asset+".glb").instantiate()
	add_child(visual)
	size_factor={"salobre":.69,"rastrero":.84}.get(species,1.)
	sk=visual.find_children("*","Skeleton3D",true,false)[0]
	if species in ["caminante","corredor","pesado","coraza"]:
		motion=preload("res://bahia/biped_motion.gd").new()
		motion.setup(visual,species)
	else:
		for i in sk.get_bone_count():
			rest[String(sk.get_bone_name(i))]=[i,sk.get_bone_rest(i).basis.get_rotation_quaternion()]
	rotation.y=PI*.5-p.angle
	if p.infected:
		warning=MeshInstance3D.new()
		var decal=PlaneMesh.new()
		decal.size=Vector2.ONE
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(1.,.38,.06,.31)
		decal.material=mat
		warning.mesh=decal
		warning.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		warning.visible=false
		add_child(warning)

func muzzle()->Vector3:
	return global_position+Vector3.UP

func _turn(key:String,pitch:float,yaw:=0.,roll:=0.):
	var entry=rest[key]
	# Blender aligned the children to -Z. Rotate around the anatomical axes.
	var axes=Vector3(pitch,yaw,roll) if key=="Body" else Vector3(pitch,-roll,yaw)
	sk.set_bone_pose_rotation(entry[0],Quaternion.from_euler(axes)*entry[1])

func pose(p,dt:float,speed:float,flash:float):
	clock+=dt
	fall=0. if p.alive else minf(fall+dt,1.4)
	visible=fall<1.35
	if not visible:return
	var heading=PI*.5-p.angle
	rotation.y=lerp_angle(rotation.y,heading,1.-exp(-dt*(28. if p.attack!="" else 13.)))
	var dying=smoothstep(.0,.84,fall)
	var walking=p.alive and not p.stunned and p.attack.is_empty()
	stride=lerpf(stride,clampf(speed/1.6,0.,1.) if walking else 0.,1.-exp(-14.*dt))
	var previous=cycle
	cycle=fposmod(cycle+minf(5.,speed)*dt*TAU/(1.2 if species=="salobre" else 1.75),TAU)
	if walking and stride>.45 and (cycle<previous or (cycle>=PI and previous<PI)):
		footfall.emit(global_position,speed>2.6)
	var phase=float(p.attack_phase)
	var wind=smoothstep(.0,.43,phase)*(1.-smoothstep(.43,.54,phase))
	var strike=smoothstep(.41,.54,phase)*(1.-smoothstep(.6,.97,phase))
	var hit=1. if p.stunned else 0.
	var breath=sin(clock*2.9+p.id*1.73)
	var rebound=sin(PI*smoothstep(.6,.88,phase))
	var quad=species in ["rastrero","salobre"]
	var lift=.0
	if warning:
		warning.visible=p.alive and not p.stunned and not p.attack.is_empty() and phase<.45
		var length=float({"salto":4.,"embestida":6.,"escupitajo":9.}.get(p.attack,0.))
		warning.visible=warning.visible and length>0.
		warning.scale=Vector3(.18+.28*wind,1.,maxf(.01,length))
		warning.position=Vector3(0,.034,length*.5)
	if motion:
		motion.pose(p,dt,speed,flash)
	elif quad:
		var wolf=species=="rastrero"
		var sway=sin(cycle)*stride
		var attack=p.attack
		var sweep=strike if attack=="barrido" else 0.
		var jump=attack=="salto"
		var spit=attack=="escupitajo"
		if jump:
			var flight=clampf((phase-.45)/.15,0.,1.)
			lift=1.92*flight*(1.-flight)-.085*rebound
		_turn("Body",.023*breath-.105*wind+.11*strike+.14*hit,(.045 if wolf else .18)*sway+.43*sweep,.035*sway)
		_turn("Head",-.035*breath+.34*wind-.32*strike+.13*absf(sway),-.068*sway-.2*sweep,.08*hit)
		_turn("Jaw",.04+.06*stride+(.52 if spit else .36)*(wind+.27*strike))
		_turn("Tail",.04*breath,.24*sway+.11*sin(clock*1.8)-.64*wind+1.04*sweep)
		_turn("Tip",.06*breath,.32*sin(cycle-.65)*stride+.48*sweep)
		for side in ["L","R"]:
			var sign_side=1. if side=="L" else -1.
			var leg=sign_side*sway*(.66 if wolf else .48)
			_turn("Front"+side,leg-.92*lift+.21*rebound,0.,sign_side*.19*wind)
			_turn("Rear"+side,-sign_side*sin(cycle-.52)*stride*(.66 if wolf else .48)+.9*lift,0.,sign_side*.12*wind)
		lift+=.012*absf(sway)-(.11 if wolf else .04)*wind
	else:
		var step=sin(cycle)*stride
		var scream=p.attack=="grito"
		var claw=0. if scream else strike
		var shout=strike if scream else 0.
		_turn("Body",.04*stride+.17*rebound,.12*step-.16*claw)
		_turn("Chest",.09+.04*breath-.26*wind+.33*claw-.31*hit,.32*wind-.55*claw-.18*step)
		_turn("Head",-.09-.04*breath-.51*shout-.14*wind,.13*sin(clock)*float(p.brain=="busca"),.1*hit)
		var neck=rest.Head[0]
		sk.set_bone_pose_scale(neck,Vector3.ONE+Vector3(.16,.04,.16)*(wind+shout)*float(scream))
		for side in ["L","R"]:
			var sign_side=1. if side=="L" else -1.
			var swing=step*sign_side
			var high=wind if side=="R" else .26*wind
			_turn("Leg"+side,-.48*swing)
			_turn("Knee"+side,.58*maxf(0.,swing))
			_turn("Arm"+side,.27*swing-1.58*high-.82*claw,-sign_side*.28*claw,sign_side*(.29*wind+.44*shout))
			_turn("Claw"+side,-.25-.29*high+.26*claw,sign_side*.23*strike)
		lift=.018*absf(step)
	var tilt=Basis(Vector3.BACK,dying*1.53)
	if quad:tilt=Basis(Vector3.BACK,dying*1.68)
	visual.transform=Transform3D(tilt.scaled(Vector3.ONE*size_factor),Vector3(0,lift+dying*(.37 if quad else .22),0))
