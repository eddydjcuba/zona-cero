extends SceneTree
const Survivor=preload("res://survivor.gd")
const People=preload("res://people.gd")
var checks=0
var failures=0
func check(ok:bool,description:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(description)
func _initialize():call_deferred("run")
func run():
	for i in 4:
		var unit=Survivor.new()
		unit.appearance=i
		root.add_child(unit)
		var p={"id":i+1,"bot":false,"infected":false,"angle":0.,"armor":0,
			"reload":0.,"weapon":["rifle","pistol","shotgun","rifle"][i]}
		unit.setup(p,i==0)
		check(unit.visual!=null,"Malla de alta resolución "+str(i))
		check(unit.visual.scene_file_path=="res://models/athlete_"+People.IDS[i]+".glb","Base modular "+str(i))
		check(unit.find_children("*","Skeleton3D",true,false).size()==1,"Un único esqueleto")
		var clavicle=unit.rig.sk.find_bone("clavicle_l")
		check(unit.rig.sk.get_bone_global_pose(clavicle).origin.y>1.25,"Clavícula conserva pose de reposo "+str(i))
		var sk=unit.rig.sk
		check(sk.get_bone_count()==53,"Esqueleto de cuerpo y dedos "+str(i))
		var neck=sk.find_bone("neck_01")
		var foot=sk.find_bone("foot_l")
		var finger=sk.find_bone("index_02_r")
		var resting=sk.get_bone_pose_rotation(finger)
		var knee=sk.get_bone_global_pose(sk.find_bone("calf_l")).origin
		var hip=sk.get_bone_global_pose(sk.find_bone("thigh_l")).origin
		var heel=sk.get_bone_global_pose(foot).origin
		check((knee-hip).angle_to(heel-knee)<.20,"Rodilla extendida en reposo")
		for j in 20:
			unit.position.x+=.126
			unit.pose(p,1./30.,3.8,.2,.12 if j==3 else 0.)
			var n=sk.get_bone_global_pose(neck).origin
			var f=sk.get_bone_global_pose(foot).origin
			if j==3:check(sk.get_bone_pose_rotation(finger).angle_to(resting)>.1,"Gatillo articulado")
			check(n.is_finite() and f.is_finite(),"Pose finita "+str(i))
			check(n.y>1.2 and n.y<1.8 and f.y>-.3 and f.y<.6,"Articulaciones en rango "+str(i))
		var support=unit.rig.left_hand
		for j in 15:
			p.reload=unit.WEAPONS[p.weapon].reload*(1.-j/30.)
			unit.pose(p,1./30.,0.,.2,0.)
		check(support.y-unit.rig.left_hand.y>.13,"La mano de apoyo baja a la cintura")
		check(unit._carrier==null,"Empieza sin chaleco")
		p.armor=75
		p.reload=0.
		unit.pose(p,.033,0.,.2,0.)
		var carrier=unit._carrier
		check(carrier and carrier.get_parent()==unit.visual,"Chaleco independiente")
		var start=carrier.transform
		unit.pose(p,.033,0.,1.4,0.)
		check(unit._carrier==carrier and not carrier.transform.is_equal_approx(start),"El mismo chaleco gira con el torso")
		p.armor=0
		unit.pose(p,.033,0.,1.4,0.)
		check(unit._carrier==null and carrier.is_queued_for_deletion(),"Se retira al agotarse la protección")
		unit.free()
	var infected=Survivor.new()
	root.add_child(infected)
	infected.setup({"id":99,"bot":true,"infected":true,"angle":0.,"armor":0,
		"reload":0.,"weapon":""},false)
	check(infected.visual!=null,"Infectado usa modelo nuevo")
	infected.free()
	print("Detalle humano: ",checks," comprobaciones, ",failures," fallos.")
	quit(1 if failures else 0)
