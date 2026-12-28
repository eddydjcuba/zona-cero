extends RefCounted
## Animation envelope in seconds. The simulation has already accepted the action.
const LENGTH={"loot":.78,"food":1.4,"water":1.48,"med":1.5,"equip":.48,"hurt":.38,"dress":.84}
var current=""
var time=0.
var phase=0.
var weight=0.
var previous={}
var fatigue=0.
var limp=0.
var bleeding=0.
var wrapped=0.

func play(key:String):
	if not LENGTH.has(key):return
	current=key
	time=0.
	phase=0.
	weight=0.

func update(p:Dictionary,dt:float,fire:bool):
	var reset=previous.is_empty() or dt<=0. or not p.get("alive",true) or not previous.get("alive",true)
	if reset:
		bleeding=0.
		wrapped=0.
		limp=0.
		current=""
	bleeding=maxf(0.,bleeding-maxf(dt,0.))
	wrapped=maxf(0.,wrapped-maxf(dt,0.))
	if not reset:
		if p.weapon!=previous.weapon:play("equip")
		if p.armor>previous.armor:play("dress")
		for item in ["water","food","med"]:
			if p.get(item,0)<previous.get(item,0):play(item)
		if current=="med":bleeding=0.
		if p.get("hp",100)<previous.get("hp",100)-3.:
			play("hurt")
			bleeding=3.2
			wrapped=0.
	previous=p.duplicate()
	if p.has("treatment") and p.get("alive",true):
		if p.treatment>0.:
			current="med"
			time=LENGTH.med-p.treatment-dt
		elif current=="med":current=""
	elif dt<=0. or fire or p.reload>0. or not p.get("alive",true):
		current=""
	fatigue=move_toward(fatigue,1.-smoothstep(0.,42.,float(p.get("stamina",100))),dt*2.)
	limp=move_toward(limp,1.-smoothstep(15.,46.,float(p.get("hp",100))),dt*3.)
	weight=0.
	if current=="":return
	time+=dt
	phase=clampf(time/LENGTH[current],0.,1.)
	weight=smoothstep(0.,.28,phase)*(1.-smoothstep(.69,1.,phase))
	if current=="med" and phase>.68:wrapped=7.
	if phase>=1.:current=""

func reach(armature,forward:Basis,hand:Vector3)->Vector3:
	if weight<=0.:return hand
	var target=hand
	var chest=armature.shoulders[0]
	match current:
		"water","food":
			var mouth=armature.sk.get_bone_global_pose(armature.bone.head).origin*armature.scale_factor
			var tilt=.016*sin(phase*TAU*2.) if current=="food" else .048*phase
			target=mouth+forward*Vector3(.055,-.071+tilt,.19)
		"med":
			var axis=armature.forearm_axis()
			var radial=axis.cross(forward.z).normalized()
			var turn=TAU*2.*smoothstep(.18,.78,phase)
			target=armature.right_hand+axis*(.07+.062*phase)
			target+=radial.rotated(axis,turn)*(.101-.018*smoothstep(.73,.9,phase))
		"loot":
			target=chest+forward*Vector3(.04,-.455+.11*smoothstep(.43,.77,phase),.26+.08*sin(phase*PI))
		"dress":
			target=chest+forward*Vector3(-.14,-.17+.11*cos(phase*TAU),.21)
	return hand.lerp(target,weight)

## Sample optional full-body clips on a live rig after its regular pose.
## The future simulation supplies normalized time. No hit or inventory event here.
const CLIPS=["guard","jab","heavy","push","block","open","bandage","change","unarmed",
	"hit_front","hit_side","hit_back","prone","crawl","rise","unconscious","wake","fall"]

func sample(actor,key:String,t:float,yaw:float):
	if key not in CLIPS:return false
	t=clampf(t,0.,1.)
	var rig=actor.rig
	var facing=Basis(Vector3.UP,-yaw)
	var cycle=sin(TAU*t)
	var impact=smoothstep(.24,.48,t)*(1.-smoothstep(.52,.88,t))
	var prep=sin(PI*smoothstep(0.,.43,t))
	var down=0.
	var reach=0.
	var twist=0.
	var tilt=0.
	var flat=0.
	var crawl=0.
	var back=key in ["unconscious","wake","fall"]
	match key:
		"jab":
			reach=impact
			twist=.36*impact
		"heavy":
			reach=impact
			twist=.63*impact-.54*prep
			tilt=-.2*impact
		"push":
			reach=impact
			tilt=-.19*impact
		"open":
			down=.32*impact
			tilt=-.55*impact
		"hit_front":tilt=.26*impact
		"hit_back":tilt=-.34*impact
		"hit_side":twist=-.62*impact
		"fall":
			flat=smoothstep(.12,.89,t)
			down=.18*sin(PI*smoothstep(0.,.69,t))
			tilt=-.23*sin(PI*smoothstep(0.,.62,t))+.085*sin(PI*smoothstep(.74,1.,t))
			twist=.18*sin(PI*t)
		"prone","unconscious":flat=smoothstep(.04,.94,t)
		"crawl":
			flat=1.
			crawl=cycle
		"rise","wake":flat=1.-smoothstep(.06,.96,t)
	actor._arms.visible=false
	var stand=actor._legs.position.y+.037
	var sign_dir=1. if back else -1.
	var pitch=sign_dir*flat*PI*.5
	var pelvis=Vector3.UP*(lerpf(stand,.165,flat)-down)
	var hips=facing*Basis(Vector3.BACK,pitch)
	var chest=hips*Basis(Vector3.UP,twist)*Basis(Vector3.BACK,tilt)
	var head=hips*Basis(Vector3.BACK,.42*flat if not back else -.07*flat)
	rig._put("pelvis",pelvis,hips*rig.ADAPT)
	rig.torso(pelvis,hips*rig.ADAPT,chest*rig.ADAPT,head*rig.ADAPT)
	if actor._carrier:
		actor._carrier.transform=rig.sk.get_bone_global_pose(rig.bone.spine_03)*rig.bind.spine_03.affine_inverse()
	var grip=lerpf(.86,.25,flat) if back else .86
	rig._flex(grip,grip)
	for i in 2:
		var suffix="_l" if i==0 else "_r"
		var side=-1. if i==0 else 1.
		var hip=pelvis+hips*rig.ADAPT*(rig._rest("thigh"+suffix)-rig._rest("pelvis"))
		var foot=pelvis+hips*Vector3(0,-stand+.12,.116*side)
		foot.y=lerpf(rig._rest("foot"+suffix).y,.126,flat)
		foot+=facing*Vector3(.12*maxf(0.,side*crawl),.046*absf(crawl),.045*side*flat)
		var knee=hip.lerp(foot,.5)+facing*Vector3(.035+down*.84,.035*flat,side*(.035*flat+.14*maxf(0.,side*crawl)))
		if key=="fall":
			knee+=facing*Vector3(.08*down,.16*sin(PI*flat)+.039*flat,side*.053*flat)
		rig._along("thigh"+suffix,"calf"+suffix,hip,knee,hips*rig.ADAPT)
		rig._along("calf"+suffix,"foot"+suffix,knee,foot,hips*rig.ADAPT)
		rig._put("foot"+suffix,foot,facing*Basis(Vector3.BACK,pitch*.76)*rig.ADAPT)
		var offset=Vector3(.21,.028,side*.056)
		if i==1 or key=="push":offset+=Vector3(.29*reach,-.06*reach,-side*.071*reach)
		if key=="heavy" and i==1:offset+=Vector3(-.16,.19,.08)*prep
		if key=="block":offset=Vector3(.18,.105,-side*.085)
		if key=="unarmed":offset=Vector3(.065*cycle*side,-.465,side*.042)
		if key=="open":offset=Vector3(.23,-.38+.13*smoothstep(.4,.75,t),side*.028)
		if key=="change":offset=Vector3(.13,-.18+.22*cycle,-side*.16)
		if key=="bandage":offset=Vector3(.23,-.15+.035*cycle,-side*.18)
		if key=="guard":offset+=Vector3(.02*cycle,.023*cos(TAU*t),0.)
		if key=="block":offset=Vector3(.2,.04,0.).lerp(offset,impact)
		if key=="jab" and i==1:offset.z-=.04*impact
		if key=="push":offset.y-=.055*impact
		if flat>0.:
			var ground=Vector3(.25+.16*crawl*side,-.075,side*.14)
			if back:
				ground=Vector3(.32,-.065,side*.22)
				if key=="fall":ground+=Vector3(-.075*side,.23*sin(PI*flat),side*.12)
			offset=offset.lerp(ground,flat)
		var target=rig.shoulders[i]+facing*offset
		rig._arm(i,target,facing*rig.ADAPT,facing*rig._palm(suffix,Vector3(1,.1,0),Vector3.UP))
	return true
