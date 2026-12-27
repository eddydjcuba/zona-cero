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
		var trousers=w.denim_sample()
		verify(not w.wear("lower","otro",trousers),"Rechaza talla incorrecta")
		verify(not w.wear("lower",w.body_id,ArrayMesh.new()),"Rechaza malla vacía")
		var r=w.regions.lower
		for cycle in 20:
			verify(w.wear("lower",w.body_id,trousers),"Equipar")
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
			w.remove("lower")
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
