extends RefCounted
## Capa visual de los bípedos de Bahía. El simulador decide el contacto y el daño.
var model:Node3D
var sk:Skeleton3D
var role:String
var to_model:Transform3D
var to_rig:Transform3D
var clips:Dictionary={}
var tracks:Dictionary={}
var stride:=0.
var motion:=0.
var elapsed:=0.
func setup(root:Node3D,species:String)->void:
	model=root
	role=species
	sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	to_model=model.global_transform.affine_inverse()*sk.global_transform
	to_rig=to_model.affine_inverse()
	# Sample the imported resources directly; never change shared clip loop modes.
	for node in model.find_children("*","AnimationPlayer",true,false):
		var player:=node as AnimationPlayer
		player.stop()
		player.active=false
		for key in player.get_animation_list():
			for gait in ["walk","run"]:
				if not key.to_lower().contains(gait):continue
				var clip:=player.get_animation(key)
				var ids:Dictionary={}
				for i in clip.get_track_count():
					var path:=clip.track_get_path(i)
					if path.get_subname_count()==0:continue
					var bone:=sk.find_bone(path.get_subname(0))
					if bone<0:continue
					if clip.track_get_type(i)==Animation.TYPE_ROTATION_3D:
						ids[bone]=i
					elif clip.track_get_type(i)==Animation.TYPE_POSITION_3D and sk.get_bone_name(bone)=="Hips":
						ids[-1]=i
				if not ids.is_empty():
					tracks[gait]=ids
					clips[gait]=clip
	if role!="coraza":
		for m in model.find_children("*","MeshInstance3D",true,false):
			for surface in m.mesh.get_surface_count():
				var src=m.get_active_material(surface)
				if not src is StandardMaterial3D:continue
				var mat=ShaderMaterial.new()
				mat.shader=preload("res://bahia/infectado.gdshader")
				mat.set_shader_parameter("pigment",src.albedo_texture)
				mat.set_shader_parameter("relief",src.normal_texture)
				mat.set_shader_parameter("variant",float(["caminante","corredor","pesado"].find(role)))
				m.set_surface_override_material(surface,mat)

func _sample(gait:String,weight:float)->void:
	if weight<=.001 or not clips.has(gait):return
	var clip:Animation=clips[gait]
	var t:=stride*clip.length
	for id:int in tracks[gait]:
		var track:int=tracks[gait][id]
		if id<0:
			# Preserve hip bounce without moving the actor or accumulating root motion.
			var hips:=sk.find_bone("Hips")
			var at:=sk.get_bone_pose_position(hips)
			var pos:=clip.position_track_interpolate(track,t)
			at.y=lerpf(at.y,pos.y,weight)
			sk.set_bone_pose_position(hips,at)
		else:
			var rot:=clip.rotation_track_interpolate(track,t)
			sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id).slerp(rot,weight))

func _point(name:String)->Vector3:
	return to_model*sk.get_bone_global_pose(sk.find_bone(name)).origin

func _turn(name:String,turn:Basis)->void:
	var id:=sk.find_bone(name)
	var pose_now:=sk.get_bone_global_pose(id)
	pose_now.basis=to_rig.basis*turn*to_model.basis*pose_now.basis
	sk.set_bone_global_pose(id,pose_now)

func _reach(side:String,goal:Vector3,blend:float)->void:
	if blend<=.001:return
	var arm:=side+"Arm"
	var lower:=side+"ForeArm"
	var hand:=side+"Hand"
	var start:=_point(arm)
	var elbow:=_point(lower)
	var wrist:=_point(hand)
	var a:=elbow.distance_to(start)
	var b:=elbow.distance_to(wrist)
	var target:=wrist.lerp(goal,blend)
	var axis:=start.direction_to(target)
	var d:=clampf(start.distance_to(target),absf(a-b)+.001,a+b-.001)
	var along:=(a*a-b*b+d*d)/(2.*d)
	var pole:=Vector3(.58 if side=="Left" else -.58,-1.,-.35).slide(axis).normalized()
	var middle:=start+axis*along+pole*sqrt(maxf(0.,a*a-along*along))
	_turn(arm,Basis(Quaternion(start.direction_to(elbow),start.direction_to(middle))))
	_turn(lower,Basis(Quaternion(middle.direction_to(_point(hand)),middle.direction_to(start+axis*d))))

func pose(p:Dictionary,delta:float,speed:float,flash:float)->void:
	var alive:bool=p.get("alive",true)
	var stunned:bool=p.get("stunned",false)
	var brain:String=p.get("brain","patrulla")
	var action:String=p.get("attack","") if alive and not stunned else ""
	var phase:float=p.get("attack_phase",0.)
	var wind:=smoothstep(0.,.35,phase)-smoothstep(.36,.49,phase)
	var hit:=smoothstep(.36,.48,phase)-smoothstep(.58,1.,phase)
	var recoil:=sin(PI*smoothstep(.57,.9,phase))
	var dt:=clampf(delta,0.,.10)
	elapsed+=dt
	var pace:=minf(speed,6.3) if alive and not stunned else 0.
	var running:=smoothstep(1.6,2.85,pace)
	motion=lerpf(motion,smoothstep(.04,.75,pace),1.-exp(-dt*16.))
	stride=fposmod(stride+dt*pace/lerpf(1.43,2.49,running),1.)
	sk.reset_bone_poses()
	_sample("walk",motion)
	_sample("run",running*motion)
	var breath:=sin(elapsed*2.65+int(p.get("id",0)))*.018
	var lean:=breath+.09*running
	var twist:=.03*sin(elapsed*1.35)*(1.-motion)
	if role=="coraza":
		lean+=.19
		if action=="embestida":
			lean+=.56*wind+.39*hit
			twist-=.47*(wind+hit)
		elif action=="golpe":lean+=-.32*wind+.57*hit
	elif role=="caminante":
		lean+=.21+.08*sin(stride*TAU)-.15*wind+.49*hit
		twist+=.13*sin(elapsed*2.2)
	elif role=="corredor":
		lean+=.19+.16*hit
		twist+=.54*wind-.69*hit
	else:
		lean+=.12-.43*wind+.64*hit
		twist+=.08*sin(stride*TAU)
	lean-=recoil*(.19 if role in ["pesado","coraza"] else .1)
	twist+=recoil*(.26 if role=="corredor" else .08)
	if not alive or stunned:lean=-.30
	_turn("Spine",Basis(Vector3.UP,twist)*Basis(Vector3.RIGHT,lean))
	var scan:=.38 if brain=="busca" else .12*(1.-motion)
	if brain=="alerta" or brain=="ataque":scan=0.
	_turn("Head",Basis(Vector3.RIGHT,-.43*lean)*Basis(Vector3.UP,-.6*twist+scan*sin(elapsed*1.81)))
	if role!="coraza":_turn("Head",Basis(Vector3.BACK,.18*sin(elapsed*1.63)+.12)*Basis(Vector3.RIGHT,.16*hit))
	if stunned or not alive:return
	var chest:=_point("Spine02")
	if role=="coraza":
		for sign_x:float in [-1.,1.]:
			var target:=Vector3(.41*sign_x,-.52,.48)
			if action=="golpe":
				target+=wind*Vector3(-.18*sign_x,1.24,-.29)+hit*Vector3(-.25*sign_x,.31,.36)
			elif action=="embestida":target.z-=.61*(wind+hit)
			_reach("Left" if sign_x>0. else "Right",chest+target,.66+.34*(wind+hit))
	else:
		for side in ["Left","Right"]:
			var sign_x=1. if side=="Left" else -1.
			var wave=sin(stride*TAU+sign_x*.8)+.45*sign_x*sin(elapsed*3.1)
			var hand=Vector3(.21*sign_x,-.16+.065*wave,.42)
			if role=="caminante":
				hand+=Vector3(.14*wind*sign_x,.14*wind+.15*hit,.27*hit)
			elif role=="corredor":
				hand.y-=.15
				if side=="Right":hand+=Vector3(-.32*wind+.51*hit,.56*wind+.2*hit,.39*hit)
				else:hand.z-=.42*hit
			else:
				hand=Vector3(sign_x*(.36-.26*wind-.22*hit),-.48+1.08*wind+.41*hit,.21+.55*hit)
			hand+=Vector3(.08*sign_x,-.13,-.09)*recoil
			_reach(side,chest+hand,.78+.22*minf(1.,wind+hit))
