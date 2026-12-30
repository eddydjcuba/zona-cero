extends SceneTree
const Survivor=preload("res://survivor_animated.gd")
const Sim=preload("res://sim.gd")
const DT=1.0/30.0
var checks:=0
var failures:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():call_deferred("run")
func verify_grips(actor,gun:String,label:String):
	var grip=actor._held.find_child("Grip",true,false)
	var support=actor._held.find_child("Support",true,false)
	var muzzle=actor._held.find_child("Muzzle",true,false)
	check(grip!=null and support!=null and muzzle!=null,"Puntos exportados: "+gun)
	var socket=actor._skeleton.to_global(actor._skeleton.get_bone_global_pose(actor._skeleton.find_bone("WeaponR")).origin)
	var palm=actor._skeleton.to_global(actor._skeleton.get_bone_global_pose(actor._skeleton.find_bone("wrist.L"))*actor._weapon_pose.LEFT_PALM)
	var support_target=support.global_position+actor._held.global_transform.basis*(Vector3(.023,-.01,-.01) if gun=="pistol" else Vector3.ZERO)
	check(grip.global_position.distance_to(socket)<.002,label+" empuñadura coincide con WeaponR")
	check(palm.distance_to(support_target)<.045,label+" mano de apoyo en el arma, distancia "+str(palm.distance_to(support_target)))
	check(actor.muzzle().distance_to(muzzle.global_position)<.001,label+" boca de cañón exacta")
func run():
	var actor=Survivor.new();root.add_child(actor)
	var p={"weapon":"pistol","stance":"standing","angle":0.0,"aiming":false,"lean":0.0}
	actor.setup(p,true)
	for gun in ["pistol","rifle","shotgun"]:
		p.weapon=gun;p.stance="standing";p.aiming=false;p.lean=0.0
		for i in 22:actor.pose(p,DT,0.0,0.0,0.0)
		verify_grips(actor,gun,gun+" descanso")
		check(actor._held.global_transform.basis.z.y<-.1,gun+" cañón bajo en descanso")
		p.aiming=true
		for i in 22:actor.pose(p,DT,0.0,0.0,0.0)
		verify_grips(actor,gun,gun+" apuntado")
		check(actor._held.global_transform.basis.z.dot(Vector3.RIGHT)>.995,gun+" apunta en dirección del cursor")
		var before:Vector3=actor._held.global_transform.basis.z
		actor.shot_recoil();actor.pose(p,1.0/60.0,0.0,0.0,0.0)
		check(actor._held.global_transform.basis.z.y>before.y+.025,gun+" retroceso eleva el cañón")
		verify_grips(actor,gun,gun+" retroceso")
		for i in 32:actor.pose(p,DT,0.0,0.0,0.0)
		check(actor._held.global_transform.basis.z.dot(Vector3.RIGHT)>.999,gun+" retorna al apuntado tras disparar")
		for stance in ["standing","crouched"]:
			p.stance=stance
			for i in range(8):
				var movement=Vector2.from_angle(i*PI/4.0)
				for f in 16:
					actor.position+=Vector3(movement.x,0,movement.y)*2.0*DT
					actor.pose(p,DT,2.0,0.0,0.0)
				verify_grips(actor,gun,gun+" "+stance+" dirección "+str(i))
		p.stance="standing";p.lean=-1.0
		for i in 18:actor.pose(p,DT,0.0,0.0,0.0)
		verify_grips(actor,gun,gun+" inclinado")
		p.lean=0.0;p.stance="prone"
		for i in 58:actor.pose(p,DT,0.0,0.0,0.0)
		verify_grips(actor,gun,gun+" acostado")
		p.stance="standing"
		for i in 50:actor.pose(p,DT,0.0,0.0,0.0)
		p.aiming=false
		for i in 22:actor.pose(p,DT,0.0,0.0,0.0)
		check(actor._held.global_transform.basis.z.y<-.10,gun+" soltar RMB baja arma")
	actor.free()
	var game=Sim.new(0,0);var id=game.add("disparo");var player=game._players[id]
	var mag:int=player.guns.pistol.mag
	game.input(id,{"aiming":false,"fire":true})
	game.step(DT)
	check(player.guns.pistol.mag==mag and not player.aiming,"Sin RMB no dispara")
	game.input(id,{"aiming":true,"fire":false})
	game.step(DT)
	check(player.aiming and player.guns.pistol.mag==mag,"RMB apunta sin gastar munición")
	game.input(id,{"aiming":true,"fire":true})
	game.step(DT)
	check(player.guns.pistol.mag==mag-1,"LMB apuntando realiza disparo")
	game.input(id,{"aiming":false,"fire":false})
	game.step(DT)
	check(not player.aiming,"RMB liberado retorna a descanso")
	print("Armas y apuntado: ",checks," comprobaciones, ",failures," fallos")
	quit(1 if failures else 0)
