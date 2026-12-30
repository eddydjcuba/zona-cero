extends Node3D
## Animation only. The shared simulation owns travel, ammunition and hit detection.
signal footfall(point:Vector3,running:bool)
const People=preload("res://people.gd")
const CROUCH_CLIP=preload("res://models/crouch_animation.glb")
const CROUCH_STEPS=16
static var _crouch_samples:PackedVector2Array=PackedVector2Array()
static var _kneel_offsets_shared:PackedFloat32Array=PackedFloat32Array()
const THIGH=.414
const SHIN=.418
const SOLE=.118
var _human_player=false
var rig=preload("res://human_pose.gd").new()
var visual:Node3D
var appearance=-1
var wardrobe=preload("res://wardrobe.gd").new()
var actions=preload("res://player_actions.gd").new()
var fall_time=0.
var prop:Node3D
var wrap:MeshInstance3D
var drops:Array[MeshInstance3D]=[]
var _fall_start=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var _fall_age=[1.,1.,1.]
const ITEMS={"food":preload("res://models/held_food.glb"),"water":preload("res://models/held_water.glb")}
var online=false
var _legs:=Node3D.new()
var _hips=[Node3D.new(),Node3D.new()]
var _knees=[Node3D.new(),Node3D.new()]
var _feet=[Node3D.new(),Node3D.new()]
var _arms:=Node3D.new()
var _held:Node3D
var _support=[Vector3.ZERO,Vector3.ZERO]
var _planted=[false,false]
var _pace:=0.
var _weight:=0.
var _motion:=Vector2.ZERO
var _shoulder:=0.
var _reload:=0.
var _infected:=false
var _gun:=""
var _clock:=0.
var _stride:=0.
var _leg_dir:=0.
var _pivot_phase:=1.
var _pivot_delta:=0.
var _pivot_start:=0.
var _drive:=0.
var _turn_bank:=0.
var _last_aim:=0.
var _face_channels=[]
var _blink_time=0.
var _gaze=0.
var _vertical_gaze=0.
var _focus=0.
var _step_load=0.
var _head_load=0.
var _inhale=0.
var _shoulder_set=0.
var prone_mix:=0.
var aim_mix:=0.
var _crawl_cycle:=0.
var _crawl_drive:=0.
var _recoil_side:=0.
var _last:=Vector2.ZERO
var _last_armor=false
var _carrier:Node3D
var _since_shot=10.
var _last_flash=0.
var _kick=0.
var _crouch: float = 0.0
var _crouch_drop: float = 0.0
var _crouch_pitch: float = 0.0

func setup(p:Dictionary,local:bool):
	_infected=p.infected
	_clock=p.id*.937
	_last=Vector2(position.x,position.z)
	_motion=Vector2.from_angle(p.angle)
	if appearance<0:appearance=People.index_for(p,local,online)
	var player_body=not p.bot and not _infected
	_human_player=player_body
	visual=(People.PLAYERS if player_body else People.HIGH_DETAIL)[appearance].instantiate()
	add_child(visual)
	rig.attach(visual,People.HEIGHT[appearance] if player_body else 1.)
	if player_body:
		_blink_time=1.2+appearance*.67
		for mesh in visual.find_children("*","MeshInstance3D",true,false):
			for index in mesh.get_blend_shape_count():
				var channel=mesh.mesh.get_blend_shape_name(index)
				if channel in ["Blink","LookL","LookR","LookUp","LookDown","Focus","Inhale"]:_face_channels.append([mesh,index,channel])
	if _crouch_samples.is_empty():
		# Muestrear una vez el clip de Blender y liberar su rig auxiliar.
		var clip:Node3D=CROUCH_CLIP.instantiate()
		# La raíz aún está agregando la escena al arrancar con --training.
		add_child(clip)
		var player:AnimationPlayer=clip.find_children("*","AnimationPlayer",true,false)[0]
		var skeleton:Skeleton3D=clip.find_children("*","Skeleton3D",true,false)[0]
		var hip=skeleton.find_bone("pelvis")
		var spine=skeleton.find_bone("spine_03")
		var rest_hip=skeleton.get_bone_global_rest(hip).origin.y
		var rest_spine=skeleton.get_bone_global_rest(spine).basis.get_euler().x
		var duration=player.get_animation("Crouch").length
		player.play("Crouch")
		for frame in CROUCH_STEPS+1:
			player.seek(duration*frame/CROUCH_STEPS,true)
			_crouch_samples.append(Vector2(maxf(0.0,rest_hip-skeleton.get_bone_global_pose(hip).origin.y),
				maxf(0.0,skeleton.get_bone_global_pose(spine).basis.get_euler().x-rest_spine)))
		_kneel_offsets_shared=PackedFloat32Array([clip.find_child("KneelFront",true,false).position.z,
			clip.find_child("KneelRear",true,false).position.z])
		clip.free()
	People.dress(visual,_infected)
	wardrobe.bind(visual,People.IDS[appearance],rig.sk)
	add_child(_legs)
	add_child(_arms)
	for i in 2:
		_legs.add_child(_hips[i])
		_hips[i].position.z=(2*i-1)*.109
		_hips[i].add_child(_knees[i])
		_knees[i].position.y=-THIGH
		_knees[i].add_child(_feet[i])
		_feet[i].position.y=-SHIN
	_equip(p.weapon)
	_armor(p.armor>0)
	pose(p,0.,0.,p.angle,0.)

const WEAPONS=preload("res://sim.gd").weapons

func _equip(gun:String):
	_gun=gun
	_reload=0.
	_since_shot=10.
	_last_flash=0.
	if is_instance_valid(_held):
		_held.queue_free()
		_held=null
	if not _infected and People.PROPS.has(gun):
		_held=People.PROPS[gun].instantiate()
		_arms.add_child(_held)

func _armor(equipped:bool):
	_last_armor=equipped
	if equipped and not _infected:
		if not is_instance_valid(_carrier):
			_carrier=People.EQUIPMENT.torso.instantiate()
			visual.add_child(_carrier)
	elif is_instance_valid(_carrier):
		_carrier.queue_free()
		_carrier=null

func muzzle()->Vector3:
	return _arms.to_global(Vector3(People.REACH.get(_gun,.4),.07,0.))

# Eje local Y hacia la articulación anterior. La rodilla flexiona hacia
# delante incluso durante una zancada lateral o al retroceder.
func _limb(direction: Vector3, side: Vector3) -> Basis:
	var up := -direction.normalized()
	return Basis(up.cross(side),up,side)

func _solve_leg(i: int, ankle: Vector3, roll: float) -> void:
	var vector: Vector3 = ankle - _hips[i].position
	var distance := clampf(vector.length(),0.08,THIGH+SHIN-0.0001)
	var span := vector.normalized()*distance
	var side := span.cross(Vector3.RIGHT).normalized()
	var reach := (THIGH*THIGH - SHIN*SHIN + distance*distance)/(2.0*distance)
	var knee := span.normalized()*reach + side.cross(span).normalized()*sqrt(maxf(0,THIGH*THIGH-reach*reach))
	var thigh := _limb(knee,side)
	var calf := _limb(span-knee,side)
	_hips[i].basis = thigh
	_knees[i].basis = thigh.transposed()*calf
	_feet[i].basis = calf.transposed()*Basis(Vector3.BACK,roll)

func _move_feet(delta: float, distance: float, run: float) -> void:
	# Una vuelta completa por cada dos pasos. A mayor velocidad aumenta
	# el tiempo de vuelo, no la longitud de la pierna de apoyo.
	var step := lerpf(0.68,1.14,smoothstep(0.0,3.8,_pace)) + run*0.42
	if _infected: step *= 0.89
	var advance := minf(0.495,distance/(2.0*step))
	_stride = fposmod(_stride+advance,1.0)
	var stance := minf(0.52,0.36/step)
	var bounce := cos((_stride-stance*0.45)*2*TAU)
	var sway := cos((_stride-stance*0.45)*TAU)
	var up := lerpf(0.902,0.825+0.012*bounce+run*(0.008+0.010*bounce),_weight) - _crouch_drop
	if _human_player:
		# Compression under load, rising between contacts at running pace.
		var load=cos((_stride-stance*.42)*2.*TAU)
		up-=run*.045*load*_weight*(1.-_crouch)
	var kneel := _crouch*(1.0-smoothstep(0.15,0.65,_pace))
	# Transfer weight over the planted foot, easing lateral motion at speed.
	var lean := -sway*lerpf(.025,.014,run)*_weight
	_legs.position = _legs.basis*Vector3(0,up,lean)
	if _human_player:
		var painful=actions.limp*_weight*(1.-prone_mix)*maxf(0.,-sway)
		_legs.position+=_legs.basis*Vector3(0.,-.024*painful,-.022*painful)
	var axis := Vector3(_motion.x,0,_motion.y)
	for i in 2:
		var phase := fposmod(_stride+0.5*i,1.0)
		var direction := -1.0 if i==0 else 1.0
		var neutral := position+_legs.basis*Vector3(-0.031*direction,0,0.117*direction)
		var target := neutral
		var turn_lift:=0.
		if _pivot_phase<1.:
			# The leading foot pivots first, then the trailing one catches up.
			var lead=(i==1)==(_pivot_delta>0.)
			var u=clampf(_pivot_phase*2.-(0. if lead else 1.),0.,1.)
			var turn=_pivot_start+_pivot_delta*smoothstep(0.,1.,u)
			neutral=position+Basis(Vector3.UP,-turn)*Vector3(-.031*direction,0,.117*direction)
			turn_lift=.054*sin(PI*u)*(1.-_crouch*.62)
		var roll := 0.0
		var swing := 0.0
		var contact := phase<advance and _weight>0.28 and _pace>0.45
		if phase<stance:
			if not _planted[i] or contact:
				_support[i] = neutral + axis*((stance-2.0*phase)*step*_weight)
			if _weight<0.98:
				_support[i] = _support[i].lerp(neutral,1.0-exp(-28.0*delta*(1.0-_weight)))
			_planted[i]=true
			target=_support[i]
			# De talón a punta, manteniendo una arista de la suela en el suelo.
			var u := phase/stance
			roll = (0.13*(1.0-smoothstep(0,0.26,u))-0.20*smoothstep(0.63,1,u))*_weight
		else:
			_planted[i]=false
			var u := (phase-stance)/(1.0-stance)
			swing = sin(PI*u)*(1.0+.27*cos(PI*u))*_weight
			var offset := lerpf(-1.,1.,smoothstep(.14,.91,u))-.24*sin(TAU*u)*run
			if _human_player:
				# Recover the heel behind the hip and bring the foot back under the body.
				offset-=.14*sin(PI*u)*cos(PI*u)*run
				var clearance=.024*sin(PI*u)*_weight*(1.-.62*run)
				target+=_legs.basis.z*direction*clearance
			target += axis*(step*stance*offset*_weight)
			roll = (-0.20+0.33*u)*_weight - swing*(0.32+run*0.27)*sin(u*PI*1.46)
		# Los apoyos de la rodilla vienen de los marcadores del clip de Blender.
		target += _legs.basis.x*_kneel_offsets_shared[i]*kneel
		var local := _legs.basis.transposed()*(target-position)-Vector3(0,up,lean)
		var joint: Vector3 = _hips[i].position
		# El apoyo no debe cruzar la pierna contraria al moverse de lado.
		local.z=direction*maxf(0.092,local.z*direction)
		# Al retroceder la punta llega primero. En lateral la suela cae plana.
		roll *= axis.dot(_legs.basis.x)
		var lift := swing*(.108+run*.136)*(1.-.38*_crouch)+turn_lift
		if i==1:lift*=1.-actions.limp*.27
		local.y=SOLE*cos(roll)+absf(sin(roll))*(0.107 if roll>0 else 0.232)+lift-up
		var horizontal := Vector2(local.x-joint.x,local.z-joint.z)
		var radius := sqrt(maxf(0.001,pow(THIGH+SHIN-0.002,2)-local.y*local.y))
		horizontal=horizontal.limit_length(radius)
		local.x=joint.x+horizontal.x
		local.z=joint.z+horizontal.y
		_solve_leg(i,local,roll)
		if contact and prone_mix<.15:
			var point: Vector3 = _feet[i].global_position
			point.y=global_position.y
			footfall.emit(point,run>0.45)

func pose(p: Dictionary,delta: float,speed: float,aim: float,flash: float) -> void:
	if not visible: return
	_arms.visible=true
	var here := Vector2(position.x,position.z)
	var travel := here-_last
	_last = here
	var distance := travel.length()
	if _gun != p.weapon: _equip(p.weapon)
	if _held:_held.visible=p.get("armed",p.get("held_item",p.weapon)==p.weapon)
	var wearing=p.armor>0 and (not p.has("layout") or p.layout.get("vest")=="armor")
	if wearing!=_last_armor:_armor(wearing)
	if delta<=0 or delta>0.46 or distance>maxf(0.58,delta*10.5):
		# Una reaparición no es un paso.
		_reset_gait(aim)
		prone_mix=1. if p.get("stance")=="prone" else 0.
		aim_mix=0.
		distance=0
		speed=0
	if not _infected:actions.update(p,delta,flash>0.)
	var bend=actions.weight if actions.current=="loot" else 0.
	var flinch=actions.weight if actions.current=="hurt" else 0.
	var occupied=actions.weight if actions.current in ["food","water","med","dress","loot","equip"] else 0.
	var moving := distance>0.00045 and speed>0.065
	_crouch=move_toward(_crouch,1.0 if p.get("stance","standing")=="crouched" else bend*.76,delta*4.0)
	var prone=p.get("stance")=="prone"
	prone_mix=move_toward(prone_mix,1. if prone else 0.,delta*(1.56 if prone else 1.31))
	var flat=smoothstep(0.,1.,prone_mix)
	var drop=sin(PI*flat)
	_crawl_cycle=fposmod(_crawl_cycle+distance*flat*TAU/.96,TAU)
	_crawl_drive=lerpf(_crawl_drive,clampf(speed/.8,0.,1.)*flat,1.-exp(-12.*delta))
	var crawl=sin(_crawl_cycle)*_crawl_drive
	var pull=sin(2.*_crawl_cycle-.55)*_crawl_drive if _human_player else 0.
	var sample=_crouch*CROUCH_STEPS
	var before=mini(int(sample),CROUCH_STEPS-1)
	var posture=_crouch_samples[before].lerp(_crouch_samples[before+1],sample-before)
	var ease=smoothstep(0.,1.,_crouch)
	_crouch_drop=lerpf(posture.x,_crouch_samples[-1].x*ease,.34)
	_crouch_pitch=posture.y
	if moving:
		_motion=travel.normalized()
	var prior_speed=_pace
	_pace=lerpf(_pace,clampf(speed,0,6.3) if moving else 0.0,1-exp(-delta*15.0))
	var run := smoothstep(4.05,5.65,_pace)
	_weight=lerpf(_weight,smoothstep(0.15,1.65,_pace),1-exp(-delta*20.0))
	var relative := angle_difference(aim,_motion.angle())
	# Mezclar hacia atrás sin dar media vuelta al cambiar de dirección.
	var split := relative * (1.0-smoothstep(1.05,PI,absf(relative)))
	var yaw := aim+split*_weight
	var angular=clampf(angle_difference(_last_aim,aim)/maxf(delta,.001),-4.,4.)
	_last_aim=aim
	_turn_bank=lerpf(_turn_bank,angular*.019*_weight,1.-exp(-delta*10.))
	_drive=lerpf(_drive,clampf((_pace-prior_speed)/maxf(delta,.001),-12.,12.)*.007,1.-exp(-delta*8.))
	if moving or _weight>.06 or _infected:
		_pivot_phase=1.
		_leg_dir=lerp_angle(_leg_dir,yaw,1-exp(-delta*16.0))
	else:
		var error=angle_difference(_leg_dir,aim)
		if _pivot_phase>=1. and absf(error)>.51:
			_pivot_start=_leg_dir
			_pivot_delta=clampf(error,-1.48,1.48)
			_pivot_phase=0.
		if _pivot_phase<1.:
			_pivot_phase=minf(1.,_pivot_phase+delta/(.29+.11*_crouch))
			_leg_dir=_pivot_start+_pivot_delta*smoothstep(0.,1.,_pivot_phase)
	_legs.rotation.y=-_leg_dir
	_move_feet(delta,distance if moving else 0.0,run)
	_clock+=delta
	_since_shot+=delta
	# A new shot can arrive on consecutive rendered frames on a slow client.
	if flash>0. and (flash>_last_flash or flash>=.119):
		_since_shot=0.
	_last_flash=flash
	var power=1.46 if _gun=="shotgun" else (.91 if _gun=="pistol" else 1.)
	# Short impulse, followed by the return spring and a small downward overshoot.
	power*=1.-.13*_crouch-.24*flat
	var age=_since_shot
	_kick=power*exp(-age*15.)*(.81*cos(age*25.)+.87*sin(age*25.))
	if _human_player:
		# The pistol pivots at the wrist. A braced stock transfers the impulse earlier.
		var decay=12.5 if _gun=="shotgun" else (17. if _gun=="rifle" else 14.)
		var frequency=20. if _gun=="shotgun" else (26. if _gun=="rifle" else 23.)
		_kick=power*(1.-.18*aim_mix)*exp(-age*decay)*(.61*cos(frequency*age)+1.13*sin(frequency*age))
	var ready=1.-smoothstep(.17,.52,age)
	var aim_target=1. if p.get("aiming",false) else 0.
	aim_mix=move_toward(aim_mix,aim_target,delta*(6.2 if aim_target>aim_mix else 3.7))
	var sight=maxf(smoothstep(0.,1.,aim_mix),ready)
	_shoulder_set=lerpf(_shoulder_set,sight,1.-exp(-delta*(23. if sight>_shoulder_set else 13.)))
	var relaxed=(1.-sight)*(1.-occupied)*(1.-flat)*(1.-.8*run)
	_recoil_side=power*.027*exp(-age*10.)*sin(age*34.)
	var cycle=_stride*TAU
	var sway=sin(cycle)*_weight*(1.-flat)
	var bob=cos(cycle*2.+.45)*_weight*(1.-flat)*(1.-.56*sight)
	sway*=1.-.52*sight
	var rest=(1.-_weight)*(1.-ready)
	var breath=sin(_clock*2.05+.21*sin(_clock*.73))*(.33+.67*rest)
	breath+=actions.fatigue*.85*sin(_clock*4.6)
	breath*=1.-.62*sight
	var balance=sin(_clock*1.09)*rest+actions.limp*_weight*maxf(0.,sway)*1.85
	var phase=0.
	if p.reload>0. and WEAPONS.has(_gun):
		phase=clampf(1.-p.reload/WEAPONS[_gun].reload,0.,1.)
	var reload_target=smoothstep(0.,.12,phase)-smoothstep(.81,1.,phase)
	_reload=lerpf(_reload,reload_target,1.-exp(-26.*delta))
	_shoulder=lerp_angle(_shoulder,aim,1.-exp(-delta*24.))
	var lag=clampf(angle_difference(aim,_shoulder),-.41,.41)
	if not _face_channels.is_empty():
		_blink_time-=delta
		if _blink_time<-.19:_blink_time=3.45+sin(_clock*1.35)*1.17
		var blink=smoothstep(0.,.067,-_blink_time)-smoothstep(.072,.185,-_blink_time)
		blink=maxf(blink,.65*flinch)
		# Eyes lead the head to the magazine or dressing, then return to the horizon.
		var task=maxf(_reload,occupied)
		var effort_breath=(.12+.43*run+.36*actions.fatigue)*(.54+.46*breath)
		_inhale=lerpf(_inhale,clampf(effort_breath,0.,1.)*(1.-.83*sight),1.-exp(-delta*8.))
		var scan=sin(_clock*1.65+appearance)*.12+sin(_clock*.83)*.07
		var gaze_target=clampf(lag*1.4+scan*rest*(1.-sight),-.52,.52)*(1.-task)
		var down=.53*task+.08*run-.095*flat+.035*sin(_clock*.96)*rest
		_vertical_gaze=lerpf(_vertical_gaze,down,1.-exp(-delta*19.))
		var effort=clampf(.58*sight+.35*run+.75*flinch+.32*actions.limp+.28*task,0.,1.)
		_focus=lerpf(_focus,effort,1.-exp(-delta*9.))
		blink=maxf(blink,.075*_focus+.11*exp(-age*17.))
		_gaze=lerpf(_gaze,gaze_target,1.-exp(-delta*24.))
		for c in _face_channels:
			var strength=0.
			match c[2]:
				"Blink":strength=blink
				"LookL":strength=maxf(0.,_gaze)
				"LookR":strength=maxf(0.,-_gaze)
				"LookDown":strength=maxf(0.,_vertical_gaze)
				"LookUp":strength=maxf(0.,-_vertical_gaze)
				"Focus":strength=_focus
				"Inhale":strength=_inhale
			c[0].set_blend_shape_value(c[1],strength)
	var facing=Basis(Vector3.UP,-aim)
	var lean=-.012-.032*_weight-.105*run+.025*_kick-_crouch_pitch
	lean-=_drive+.032*actions.limp*absf(sway)
	lean+=.12*flinch-.21*bend-.035*actions.fatigue
	if _infected:lean-=.19+.068*sway
	var pelvis=_legs.position+_legs.basis*Vector3(0,.037,.011*balance)
	var hips=_legs.basis*Basis(Vector3.UP,.122*sway+.013*balance)*Basis(Vector3.RIGHT,.038*sway)*rig.ADAPT
	var counter=(.079+.054*run)*sway
	if _human_player:
		counter+=.035*cos(cycle)*_weight*(1.-flat)*(1.-.75*sight)
		# Absorb each footfall at the shoulders before the head reacts.
		var contact=pow(maxf(0.,cos(2.*cycle-.58)),2.)*_weight*(1.-flat)
		_step_load=lerpf(_step_load,contact,1.-exp(-delta*27.))
		_head_load=lerpf(_head_load,_step_load,1.-exp(-delta*14.))
		lean-=.018*run*bob+(.014+.028*run)*_step_load
		counter+=.011*breath*(1.-sight)
	var absorb=power*exp(-age*11.)*sin(age*18.)
	var feed=sin(phase*PI)*_reload
	counter+=.13*feed-.048*occupied
	lean-=.055*feed+.027*occupied
	var dressing=actions.weight if actions.current=="med" else 0.
	lean-=.08*dressing
	var chest=facing*Basis(Vector3.UP,-lag-counter+.118+.044*absorb)*Basis(Vector3.BACK,lean+.012*breath+.046*absorb)*Basis(Vector3.RIGHT,.041*sway-.016*balance+_turn_bank)
	var head=facing*Basis(Vector3.UP,-.29*lag+.026*balance)*Basis(Vector3.BACK,-.02-.05*run-.24*_reload-.38*dressing+.027*absorb-.012*bob)
	head*=Basis(Vector3.BACK,-.37*bend+.14*flinch+(.17*occupied if actions.current=="water" else 0.))
	if _infected:head=chest*Basis(Vector3.RIGHT,.112+.074*sway)
	chest*=Basis(Vector3.UP,-.12*sight+.055*relaxed)
	head*=Basis(Vector3.BACK,-.085*relaxed-.033*sight)
	head*=Basis(Vector3.RIGHT,-.082*sight)
	if _human_player:
		head*=Basis(Vector3.BACK,(_step_load-_head_load)*.036-.009*breath)
		head*=Basis(Vector3.UP,-.045*_gaze*(1.-sight))
	if flat>0.:
		var low=facing*Basis(Vector3.BACK,-PI*.5)
		pelvis=pelvis.lerp(facing*Vector3(-.22+.024*pull,.158+.012*absf(crawl),.038*crawl),flat)
		pelvis.y-=drop*.096
		hips=hips.slerp(low*Basis(Vector3.UP,.119*crawl)*rig.ADAPT,flat)
		chest=chest.slerp(low*Basis(Vector3.BACK,.225+.06*sight+.027*breath)*Basis(Vector3.UP,-.125*crawl),flat)
		head=head.slerp(facing*Basis(Vector3.BACK,-.29-.165*absf(crawl)+.05*sight),flat)
	rig.legs(self,pelvis,hips,flat,crawl,facing)
	rig.torso(pelvis,hips,chest*rig.ADAPT,head*rig.ADAPT)
	if _carrier:
		_carrier.transform=rig.sk.get_bone_global_pose(rig.bone.spine_03)*rig.bind.spine_03.affine_inverse()
	var lowered=run*(1.-sight)*(1.-_reload)
	var pistol=_gun=="pistol"
	var shoulder_height=(rig.shoulders[0].y+rig.shoulders[1].y)*.5-pelvis.y
	var base=Vector3(.398 if pistol else .286,shoulder_height-(.085 if pistol else .052),.04 if pistol else .118)
	base.x+=-.043*_kick-.046*_reload-.043*lowered+.036*ready*float(pistol)
	base.y+=.004*breath-.013*bob-.077*lowered+.036*ready-.069*_reload
	base.y-=.17*occupied+.012*actions.fatigue
	base.y+=.009*sin(_clock*4.6)*actions.fatigue
	base.z+=.019*sway*run+.055*_turn_bank
	base.z+=.105*occupied
	base+=Vector3(.035,.104,-.128)*dressing
	base.y-=.022*actions.limp*maxf(0.,-sway)
	base.y+=.021*(smoothstep(.67,.72,phase)-smoothstep(.72,.8,phase))*_reload
	base.z+=.018*sway+.025*lowered-.023*_reload+.007*balance
	base+=Vector3((.018 if not pistol else -.046)*relaxed,.076*sight-.124*relaxed,-.028*sight+.043*relaxed)
	if _human_player:
		# The stock settles into the shoulder before the torso recovers.
		var follow=power*exp(-age*13.)*sin(22.*age)
		base.x-=.018*follow+.019*sight
		# Arm extension leads the cheek settling on the stock.
		var settle=sight-_shoulder_set
		base.x+=settle*(.052 if pistol else .024)
		base.y-=.042*settle
		base.z+=.018*settle
		base.z-=.013*sway*sight
		base.y+=.007*bob*sight
		base.y+=.016*sin(2.*cycle-.6)*run*_weight*(1.-sight)
		base.z+=.012*cos(cycle-.35)*_weight*(1.-.88*sight)
	base.y-=.014*_step_load*(1.-.78*sight)
	base.z+=_recoil_side
	base.x-=.02*power*exp(-age*20.)
	_arms.position=pelvis+facing*base
	if flat>0.:
		var support=Vector3(.725+.046*crawl-.018*pull-.04*_kick,.265+.062*sight-.03*absf(crawl),.159+.024*crawl)
		_arms.position=_arms.position.lerp(pelvis+facing*support,flat)
	var pitch=-.115*(1.-ready)-.39*lowered+.009*breath-.026*bob
	pitch-=.65*occupied+.39*relaxed
	pitch+=.12*aim_mix*(1.-ready)
	pitch=lerpf(pitch,-.075*(1.-sight)+.014*crawl,flat)
	pitch+=_kick*(.20 if pistol else .103)+_reload*(.29-.07*cos(phase*TAU))
	var cant=-.21*relaxed+_recoil_side+(-.38 if _gun=="shotgun" else -.58)*_reload+.033*sway-.24*lowered-.041*absorb
	cant=lerpf(cant,-.14+.09*sight,flat)
	_arms.basis=facing*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,cant)
	if _held:
		# Keep the equipped weapon on the body while both hands are busy.
		var stow=0.
		if actions.current=="med":
			stow=smoothstep(0.,.17,actions.phase)-smoothstep(.84,1.,actions.phase)
		if stow>0.:
			var holster=Transform3D(facing*Basis(Vector3.BACK,-1.42),pelvis+facing*Vector3(.04,-.055,.205))
			if not pistol:
				var back=chest*Basis(Vector3.UP,PI*.5)*Basis(Vector3.BACK,.89)
				holster=Transform3D(back,pelvis+chest*Vector3(-.18,.31,.025))
			_held.transform=_arms.transform.affine_inverse()*_arms.transform.interpolate_with(holster,stow)
		else:_held.transform=Transform3D.IDENTITY
	rig.hands(self,facing*rig.ADAPT,_reload,phase)
	_update_prop(facing,p.get("held_item",""))
	if _human_player:_medical_visuals()

func _medical_visuals():
	var applying=actions.current=="med" and actions.phase>.18
	if applying or actions.wrapped>0.:
		if not wrap:
			wrap=MeshInstance3D.new()
			var cloth=CylinderMesh.new()
			cloth.top_radius=.043
			cloth.bottom_radius=.034
			cloth.height=.09
			cloth.radial_segments=20
			var fabric=StandardMaterial3D.new()
			fabric.albedo_color=Color("ded8c5")
			fabric.normal_enabled=true
			fabric.normal_texture=preload("res://public/materials/cloth_nor_gl.jpg")
			fabric.uv1_scale=Vector3(3,1,1)
			cloth.material=fabric
			wrap.mesh=cloth
			add_child(wrap)
		var axis=rig.forearm_axis()
		var amount=smoothstep(.18,.68,actions.phase) if applying else 1.
		wrap.visible=true
		wrap.transform=Transform3D(Basis(Quaternion(Vector3.UP,axis)).scaled_local(Vector3(1,maxf(.01,amount),1)),rig.right_hand+axis*(.066+.045*amount))
	elif wrap:wrap.visible=false
	if actions.bleeding>0. and drops.is_empty():
		var bead=SphereMesh.new()
		bead.radius=.013
		bead.height=.043
		bead.radial_segments=8
		bead.rings=4
		var blood=StandardMaterial3D.new()
		blood.albedo_color=Color("87171b")
		bead.material=blood
		for i in 3:
			var drop=MeshInstance3D.new()
			drop.mesh=bead
			add_child(drop)
			drops.append(drop)
	for i in drops.size():
		var drop=drops[i]
		drop.visible=actions.bleeding>0.
		if not drop.visible:
			_fall_age[i]=1.
			continue
		var elapsed=3.2-actions.bleeding-i*.14
		var t=fposmod(elapsed,.78)
		if elapsed<0.:
			_fall_age[i]=1.
			drop.visible=false
			continue
		if t<_fall_age[i]:_fall_start[i]=position+rig.shoulders[1]
		_fall_age[i]=t
		drop.position=_fall_start[i]-position+Vector3(.08*t,-.085-4.9*t*t,.05*i*t)
		drop.visible=drop.position.y>.022

func _update_prop(facing:Basis,equipped:String):
	var active=actions.weight>=.05
	var key=actions.current if active else equipped
	if prop and prop.name!=key:
		prop.free()
		prop=null
	if not ITEMS.has(key):return
	if not prop:
		prop=ITEMS[key].instantiate()
		prop.name=key
		add_child(prop)
	var lift=actions.weight if active else 0.
	var angle=(1.18+.14*sin(actions.phase*PI) if key=="water" else .52)*lift
	var held=Basis(Vector3.BACK,angle)
	var offset=Vector3(.056,.026,.043)
	prop.transform=Transform3D(facing*held,rig.left_hand+facing*offset)

func _reset_gait(aim:float):
	actions.bleeding=0.
	actions.wrapped=0.
	actions.limp=0.
	_planted.fill(false)
	_stride=0.
	_pace=0.
	_weight=0.
	_leg_dir=aim
	_pivot_phase=1.
	_crawl_drive=0.
	_crawl_cycle=0.
	_turn_bank=0.
	_drive=0.
	_step_load=0.
	_head_load=0.
	_inhale=0.
	_shoulder_set=0.
	_focus=0.
	_vertical_gaze=0.
	_gaze=0.
	_last_aim=aim
	_shoulder=aim
	_reload=0.
	_since_shot=10.
	_last_flash=0.
