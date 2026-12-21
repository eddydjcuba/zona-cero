extends RefCounted
## Copies the existing gameplay pose to a higher resolution 24-bone humanoid.
## Both skeletons face +Z and are measured in metres after their scene scales.
const MAP={
	"Hips":"pelvis",
	"LeftUpLeg":"thigh_l","LeftLeg":"calf_l","LeftFoot":"foot_l",
	"RightUpLeg":"thigh_r","RightLeg":"calf_r","RightFoot":"foot_r",
	"Spine02":"spine_01","Spine01":"spine_02","Spine":"spine_03",
	"neck":"neck_01","Head":"head"}
var source:Skeleton3D
var target:Skeleton3D
var source_scale=1.0
var target_scale=.01
var pairs=[]

func attach(driver:Skeleton3D,visual:Node3D,scale:float)->void:
	source=driver
	target=visual.find_children("*","Skeleton3D",true,false)[0]
	source_scale=scale
	target_scale=visual.scale.x*target.get_parent().scale.x
	for name in MAP:
		var from=source.find_bone(MAP[name])
		var to=target.find_bone(name)
		if from>=0 and to>=0:pairs.append([from,to])

func update()->void:
	for pair in pairs:
		var old=source.get_bone_global_pose(pair[0])
		var old_rest=source.get_bone_global_rest(pair[0])
		var hd_rest=target.get_bone_global_rest(pair[1])
		var turn=old.basis*old_rest.basis.inverse()
		var source_origin=old.origin*source_scale
		var offset=(hd_rest.origin*target_scale-old_rest.origin*source_scale)
		var goal=source_origin+turn*offset
		target.set_bone_global_pose(pair[1],Transform3D(turn*hd_rest.basis,goal/target_scale))
	_arm("Left","_l")
	_arm("Right","_r")

func _position(key:String)->Vector3:
	return source.get_bone_global_pose(source.find_bone(key)).origin*source_scale

func _rest(key:String)->Vector3:
	return target.get_bone_global_rest(target.find_bone(key)).origin*target_scale

func _point(key:String,child:String,at:Vector3,to:Vector3)->Basis:
	var index=target.find_bone(key)
	var base=target.get_bone_global_rest(index)
	var original=(_rest(child)-_rest(key)).normalized()
	var desired=at.direction_to(to)
	var orientation=Basis(Quaternion(original,desired))*base.basis
	target.set_bone_global_pose(index,Transform3D(orientation,at/target_scale))
	return orientation

func _arm(prefix:String,suffix:String)->void:
	var clav=prefix+"Shoulder"
	var upper=prefix+"Arm"
	var fore=prefix+"ForeArm"
	var hand=prefix+"Hand"
	var pivot=_position("clavicle"+suffix)
	var shoulder=_position("upperarm"+suffix)
	var wrist=_position("hand"+suffix)
	_point(clav,upper,pivot,shoulder)
	var upper_length=_rest(upper).distance_to(_rest(fore))
	var lower_length=_rest(fore).distance_to(_rest(hand))
	var axis=shoulder.direction_to(wrist)
	var distance=clampf(shoulder.distance_to(wrist),.02,upper_length+lower_length-.002)
	var along=(upper_length*upper_length-lower_length*lower_length+distance*distance)/(2.*distance)
	var old_elbow=_position("lowerarm"+suffix)
	var pole=(old_elbow-shoulder).slide(axis)
	if pole.length_squared()<.0001:pole=Vector3.DOWN.slide(axis)
	var elbow=shoulder+axis*along+pole.normalized()*sqrt(maxf(0.,upper_length*upper_length-along*along))
	_point(upper,fore,shoulder,elbow)
	var fore_basis=_point(fore,hand,elbow,wrist)
	var rest_fore=target.get_bone_global_rest(target.find_bone(fore)).basis
	var rest_hand=target.get_bone_global_rest(target.find_bone(hand)).basis
	var hand_basis=fore_basis*rest_fore.inverse()*rest_hand
	target.set_bone_global_pose(target.find_bone(hand),Transform3D(hand_basis,wrist/target_scale))
