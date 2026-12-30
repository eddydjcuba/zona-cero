extends SceneTree

const Survivor=preload("res://survivor.gd")
var errors=0
var count=0
func verify(ok,label):
	count+=1
	if not ok:
		errors+=1
		push_error(label)

func _initialize():run.call_deferred()

func run():
	for i in 4:
		var p={"id":i+1,"angle":0.,"infected":false,"bot":false,"weapon":"pistol","reload":0.,"armor":0,"food":2,"water":2,"med":2,"hp":100,"alive":true}
		var actor=Survivor.new()
		actor.appearance=i
		root.add_child(actor)
		actor.setup(p,true)
		var w=actor.wardrobe
		verify(w.regions.size()==5,"Cinco regiones")
		verify(w.worn.is_empty() and w.fitted.size()==2,"Inicio en ropa interior")
		verify(actor._face_channels.size()>=3,"Expresiones faciales")
		actor._blink_time=.01
		actor.pose(p,.08,0.,0.,0.)
		var closed=false
		for c in actor._face_channels:
			if c[2]=="Blink" and c[0].get_blend_shape_value(c[1])>.8:closed=true
		verify(closed,"Parpadeo")
		var highest=0.
		for tick in 35:
			actor.pose(p,1./30.,0.,PI*.5,0.)
			for foot in actor._feet:highest=maxf(highest,foot.global_position.y)
		verify(highest>.15 and absf(angle_difference(actor._leg_dir,PI*.5))<.15,"Giro con paso")
		for gun in ["rifle","pistol","shotgun"]:
			p.weapon=gun
			p.aiming=false
			for frame in 30:actor.pose(p,.033,0.,0.,0.)
			var low=actor._arms.position.y
			p.aiming=true
			for frame in 15:actor.pose(p,.033,0.,0.,0.)
			verify(actor._arms.position.y>low+.1,"Elevar arma")
			p.stance="prone"
			for frame in 30:actor.pose(p,.033,0.,0.,0.)
			verify(actor.prone_mix==1. and actor.muzzle().y>.18,"Apuntar tumbado")
			p.aiming=false
			var hand=actor.rig.left_hand
			for frame in 16:
				actor.position.x+=.032
				actor.pose(p,.033,.97,0.,0.)
			verify(actor.rig.left_hand.distance_to(hand)>.06,"Brazada")
			p.stance="standing"
			for frame in 32:actor.pose(p,.033,0.,0.,0.)
			verify(actor.prone_mix==0.,"Incorporarse")
		p.weapon="pistol"
		actor.pose(p,0.,0.,0.,0.)
		var trousers=w.denim_sample()
		verify(not w.wear("lower","otro",trousers),"Rechaza talla incorrecta")
		verify(not w.wear("lower",w.body_id,ArrayMesh.new()),"Rechaza malla vacía")
		var r=w.regions.lower
		for cycle in 20:
			verify(w.wear("lower",w.body_id,trousers),"Equipar")
			verify(w.equip_fitted("upper"),"Equipar chaqueta")
			var garment=w.worn.lower
			verify(garment.get_node(garment.skeleton)==actor.rig.sk and garment.skin==r[0].skin,"Usa los mismos huesos")
			p.stance="crouched" if cycle%2 else "standing"
			for key in ["food","water","med","loot","dress","hurt","equip"]:
				match key:
					"food","water","med":p[key]-=1
					"hurt":p.hp-=2
					"dress":p.armor+=1
					"equip":p.weapon="rifle" if p.weapon=="pistol" else "pistol"
					"loot":actor.actions.play("loot")
				for frame in 20:
					var dt=actor.actions.LENGTH[key]/19.
					actor.pose(p,dt,0.,.21*cycle,0.)
					if frame==8:
						verify(actor.actions.current==key and actor.actions.weight>.9,key)
						verify(actor.rig.left_hand.is_finite() and actor.rig.right_hand.is_finite(),"Manos")
						if key in ["food","water","med"]:verify(is_instance_valid(actor.prop),"Objeto visible")
				verify(actor.actions.current=="" and not actor.prop,"Finaliza sin objeto")
			w.remove("upper")
			w.remove("lower")
			verify(w.worn.is_empty(),"Retirar las dos prendas")
			verify(not is_instance_valid(garment) and r[0].get_active_material(r[1])==r[2],"Restaura material")
			for item in ["food","water","med"]:p[item]=2
			actor.pose(p,.03,0.,0.,0.)
		actor.actions.play("water")
		actor.pose(p,.22,0.,0.,0.)
		actor.pose(p,.01,0.,0.,.12)
		verify(actor.actions.current=="" and not actor.prop,"Disparo interrumpe")
		for key in actor.actions.CLIPS:
			for j in 21:
				verify(actor.actions.sample(actor,key,j/20.,.5),key)
				if key=="crawl":
					verify(actor.rig.sk.get_bone_global_pose(actor.rig.bone.pelvis).origin.y<.24,"Pelvis al suelo")
				verify(actor.rig.left_hand.is_finite() and actor.rig.right_hand.is_finite(),key)
		actor.free()
	print("Acciones y ropa ",count," comprobaciones, ",errors," fallos")
	quit(1 if errors else 0)
