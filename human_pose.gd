extends RefCounted
## Poses are solved in metres in the actor's coordinate system.
## The rest rig looks along +Z, the simulation aims along +X.
const ADAPT=Basis(Vector3.UP,PI*.5)
var sk:Skeleton3D
var scale_factor:float
var bone={}
var bind={}
var grip_error=0.0
var left_hand=Vector3.ZERO
var right_hand=Vector3.ZERO
var shoulders=[Vector3.ZERO,Vector3.ZERO]
var finger_joints=[]
var last_flex=Vector2(-1.,-1.)

func attach(model:Node3D,body_size:float):
	sk=model.find_children("*","Skeleton3D",true,false)[0]
	scale_factor=body_size
	model.scale=Vector3.ONE*body_size
	for i in sk.get_bone_count():
		var key=String(sk.get_bone_name(i))
		bone[key]=i
		bind[key]=sk.get_bone_global_rest(i)
	# Each phalanx bends about its local X axis. Cache the rest rotations once.
	for suffix in ["_l","_r"]:
		for digit in ["index","middle","ring","pinky","thumb"]:
			var strength={"index":.88,"middle":1.,"ring":1.04,"pinky":1.08,"thumb":.38}[digit]
			for segment in [1,2,3]:
				var idx=bone[digit+"_0"+str(segment)+suffix]
				var curl=[.76,1.16,.78][segment-1]*strength
				var trigger=digit=="index" and suffix=="_r"
				if trigger:curl*=.63
				if suffix=="_l" or trigger:
					finger_joints.append([idx,sk.get_bone_rest(idx).basis.get_rotation_quaternion(),curl,trigger])
				else:
					var rest=sk.get_bone_rest(idx).basis.get_rotation_quaternion()
					sk.set_bone_pose_rotation(idx,rest*Quaternion(Vector3.RIGHT,curl))

func _flex(support:float,trigger:float):
	var flex=Vector2(support,trigger)
	if last_flex.distance_squared_to(flex)<.00001:return
	last_flex=flex
	for joint in finger_joints:
		var angle=joint[2]*(trigger if joint[3] else support)
		sk.set_bone_pose_rotation(joint[0],joint[1]*Quaternion(Vector3.RIGHT,angle))

func _rest(key:String)->Vector3:
	return bind[key].origin*scale_factor

func _put(key:String,p:Vector3,delta:Basis):
	sk.set_bone_global_pose(bone[key],Transform3D((delta*bind[key].basis).orthonormalized(),p/scale_factor))

func _along(key:String,child:String,p:Vector3,end:Vector3,turn:Basis):
	var rest=turn*(_rest(child)-_rest(key)).normalized()
	var axis=p.direction_to(end)
	_put(key,p,Basis(Quaternion(rest,axis))*turn)

func legs(actor,pelvis:Vector3,twist:Basis,flat:float,crawl:float,facing:Basis):
	_put("pelvis",pelvis,twist)
	for i in 2:
		var side="_l" if i==0 else "_r"
		var root=actor._legs.transform*actor._hips[i].transform
		var knee=root*actor._knees[i].transform
		var ankle=knee*actor._feet[i].transform
		var hip=pelvis+twist*(_rest("thigh"+side)-_rest("pelvis"))
		# Translate the locomotion sole into the actual barefoot heel and toe.
		# Keep the ground contact fixed in XZ even during the heel roll.
		var roll=ankle.basis.x.y
		var sole=actor.SOLE*ankle.basis.y.y+absf(roll)*(.107 if roll>0 else .232)
		var height=_rest("foot"+side).y*ankle.basis.y.y+absf(roll)*(.034 if roll>0 else .175)*scale_factor
		var shoe=ankle.origin+Vector3.UP*(height-sole)
		var upright=hip.lerp(shoe,.49)+actor._legs.basis.x*.026
		# En reposo agachado, conservar la rodilla flexionada del IK.
		var lower=upright.lerp(knee.origin,maxf(actor._weight,actor._crouch))
		var yaw=actor._legs.basis*ADAPT
		var foot_turn=ankle.basis*ADAPT
		if flat>0.:
			var sign_side=-1. if i==0 else 1.
			var draw=maxf(0.,crawl*sign_side)
			var low=pelvis+facing*Vector3(-.81+.23*draw,0.,sign_side*(.144+.102*draw))
			low.y=.105+.044*draw
			shoe=shoe.lerp(low,flat)
			var bent=hip.lerp(shoe,.52)+facing*Vector3(.067*draw,-.043,sign_side*(.051+.24*draw))
			lower=lower.lerp(bent,flat)
			yaw=yaw.slerp(twist,flat)
			foot_turn=foot_turn.slerp(facing*Basis(Vector3.BACK,-1.24+.27*draw)*ADAPT,flat)
		_along("thigh"+side,"calf"+side,hip,lower,yaw)
		_along("calf"+side,"foot"+side,lower,shoe,yaw)
		_put("foot"+side,shoe,foot_turn)

func torso(pelvis:Vector3,hips:Basis,chest:Basis,head:Basis):
	var prev="pelvis"
	var rot=hips
	var origin=pelvis
	for name in ["spine_01","spine_02","spine_03","neck_01","head"]:
		origin+=rot*(_rest(name)-_rest(prev))
		match name:
			"spine_01":rot=hips.slerp(chest,.32)
			"spine_02":rot=hips.slerp(chest,.72)
			"spine_03":rot=chest
			"neck_01":rot=chest.slerp(head,.59)
			"head":rot=head
		_put(name,origin,rot)
		if name=="spine_03":
			for i in 2:
				var suffix="_l" if i==0 else "_r"
				shoulders[i]=origin+rot*(_rest("upperarm"+suffix)-_rest(name))
		prev=name

func _arm(i:int,wrist:Vector3,forward:Basis,hand_basis:Basis):
	var suffix="_l" if i==0 else "_r"
	var a="upperarm"+suffix
	var b="lowerarm"+suffix
	var c="hand"+suffix
	var shoulder=shoulders[i]
	var axis=shoulder.direction_to(wrist)
	var length=shoulder.distance_to(wrist)
	var upper=_rest(a).distance_to(_rest(b))
	var lower=_rest(b).distance_to(_rest(c))
	# Share a long reach with the shoulder. Keep the elbow pole below the barrel.
	var reach=clampf(length-upper-lower+.018,0.,.084)
	shoulder+=axis*reach
	var clav="clavicle"+suffix
	var pivot=sk.get_bone_global_pose(bone[clav]).origin*scale_factor
	_along(clav,a,pivot,shoulder,forward)
	var d=clampf(length-reach,.045,upper+lower-.002)
	var line=(upper*upper-lower*lower+d*d)/(2.*d)
	var pole=forward*Vector3(.55 if i==0 else -.65,-1.,-.23)
	var brace=1.-smoothstep(.24,.64,shoulder.y)
	pole=pole.lerp(forward*Vector3(.86 if i==0 else -.86,-.57,-.26),brace)
	var bend=pole.slide(axis).normalized()
	var elbow=shoulder+axis*line+bend*sqrt(maxf(.0,upper*upper-line*line))
	_along(a,b,shoulder,elbow,forward)
	_along(b,c,elbow,wrist,forward)
	_put(c,wrist,hand_basis)
	grip_error=maxf(grip_error,absf(wrist.distance_to(elbow)-lower))
	if i==0:left_hand=wrist
	else:right_hand=wrist

func _palm(side:String,line:Vector3,edge:Vector3)->Basis:
	var knuckles=(_rest("middle_01"+side)-_rest("hand"+side)).normalized()
	var across=(_rest("index_01"+side)-_rest("pinky_01"+side)).slide(knuckles).normalized()
	var rest=Basis(knuckles,across,knuckles.cross(across))
	var x=line.normalized()
	var y=edge.slide(x).normalized()
	return Basis(x,y,x.cross(y))*rest.transposed()

func forearm_axis()->Vector3:
	var elbow=sk.get_bone_global_pose(bone.lowerarm_r).origin*scale_factor
	return right_hand.direction_to(elbow)

func hands(actor,aim:Basis,reload_weight:float,phase:float):
	grip_error=0.
	var gun=actor._arms.transform
	var pistol=actor._gun=="pistol"
	if actor._infected:
		_flex(.26,.47)
		for i in 2:
			var dir=1. if i==0 else -1.
			var arc=sin(actor._clock*6.8+i*PI)
			var pt=shoulders[i]+aim*Vector3(-.034*dir,-.245+.12*arc,.36+.065*arc)
			_arm(i,pt,aim,aim*Basis(Vector3.RIGHT,.28-arc*.35))
		return
	var pump=actor._gun=="shotgun"
	var support=(.265 if pump else .235)
	support-=.062*(1.-actor.aim_mix)*actor._weight
	if pistol:support=.02
	var age=actor._since_shot
	if pump:
		support-=.076*(smoothstep(.13,.27,age)-smoothstep(.30,.45,age))
	var left=gun*Vector3(support-.064,-.026 if not pistol else -.038,-.052)
	var right=gun*Vector3(-.076,-.022,.035)
	var primary=_palm("_r",Vector3(1.,.22,-.05),Vector3.UP)
	var secondary=_palm("_l",Vector3(.7,.13,.73),Vector3.RIGHT)
	if pistol:secondary=_palm("_l",Vector3(1.,.15,.24),Vector3.UP)
	# The off hand moves from the fore-end to the magazine and belt, then
	# seats the new magazine. Timings are fractions of the server's reload.
	var release=0.
	if reload_weight>.001:
		var transfer=smoothstep(.06,.22,phase)-smoothstep(.77,.97,phase)
		var reach=smoothstep(.24,.44,phase)-smoothstep(.49,.69,phase)
		var seat=smoothstep(.63,.71,phase)-smoothstep(.71,.77,phase)
		var mag=gun*Vector3(-.052 if pistol else .047,(-.112 if pistol else -.149)+.026*seat,-.049)
		var belt=actor._legs.position+aim*Vector3(.21,.048,.14)
		if pump:
			# Trace the loading port instead of grabbing a rifle magazine.
			mag=gun*Vector3(.103,-.075+.024*seat,-.033)
			belt+=aim*Vector3(-.05,-.012,.06)
		# Follow the forearm on the way down, then rotate towards the magazine well.
		var path=Vector3(.65,.60,.55).lerp(Vector3(.15,-.94,.29),reach)
		# A short push seats the magazine before the wrist returns.
		var lock=smoothstep(.68,.735,phase)-smoothstep(.735,.83,phase)
		mag+=gun.basis*Vector3(.012*lock,.022*lock,.0)
		path.z+=.23*lock
		var roll=.26*sin(PI*reach)-.14*lock
		var loading=_palm("_l",path,Vector3.RIGHT.rotated(path.normalized(),roll))
		var arc=mag.lerp(belt,reach)+aim*Vector3(.071,.026,.051)*sin(reach*PI)
		if pump:arc+=gun.basis*Vector3(.035*seat,.012*seat,0.)
		left=left.lerp(arc,transfer*reload_weight)
		secondary=secondary.slerp(loading,transfer*reload_weight)
		release=reload_weight*4.*transfer*(1.-transfer)*.65
	var wrap_weight=actor.actions.weight if actor.actions.current=="med" else 0.
	if wrap_weight>0.:
		var middle=shoulders[0].lerp(shoulders[1],.5)
		var wrist=middle+aim*Vector3(.073,-.215,.32)
		wrist.y=maxf(.18,wrist.y)
		right=right.lerp(wrist,wrap_weight)
		primary=primary.slerp(gun.basis.inverse()*aim*_palm("_r",Vector3(.84,.08,.44),Vector3.UP),wrap_weight)
	_flex((.82 if not pistol else .89)-release-.39*wrap_weight,lerpf(1.-.91*smoothstep(.08,.38,age),.94,wrap_weight))
	_arm(1,right,aim,gun.basis*primary)
	if actor.prone_mix>.01:
		var plant=actor._crawl_drive*(1.-actor.aim_mix)*(1.-reload_weight)*smoothstep(.12,.35,age)
		var support_point=shoulders[0]+aim*Vector3(.14,-.207,.29+.14*sin(actor._crawl_cycle))
		if actor._human_player:
			# Lift on the reach and keep the wrist low during the pull.
			var reach=smoothstep(-.22,.76,cos(actor._crawl_cycle))
			var lift=pow(reach,1.45)
			support_point.y=.078+.102*lift
			support_point.z+=.033*lift*sin(actor._crawl_cycle+.8)
			support_point+=aim*Vector3(.046*reach,0.,.035*sin(actor._crawl_cycle))
		left=left.lerp(support_point,plant)
	left=actor.actions.reach(self,aim,left)
	if wrap_weight>0.:
		var to_wrap=(right_hand+.10*forearm_axis()-left).normalized()
		var edge=Vector3.UP if absf(to_wrap.y)<.94 else Vector3.RIGHT
		secondary=secondary.slerp(gun.basis.inverse()*_palm("_l",to_wrap,edge),wrap_weight)
	elif actor.actions.current in ["food","water","dress","loot"]:
		secondary=secondary.slerp(_palm("_l",Vector3(.7,.65,.2),Vector3.RIGHT),actor.actions.weight)
	_arm(0,left,aim,gun.basis*secondary)
