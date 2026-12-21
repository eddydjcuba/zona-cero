extends SceneTree
## Godot 4.6.3 --headless --path . --script tests/gait_test.gd

const Actor = preload("res://survivor.gd")
var hits := []
var failed := 0
var checks := 0

func _initialize():
	call_deferred("_run")

func _check(ok: bool, label: String):
	checks+=1
	if not ok:
		push_error(label)
		failed+=1

func _run():
	for hz in [15,30,60]:
		var unit = Actor.new()
		root.add_child(unit)
		var p = {"id":1,"bot":false,"infected":false,"angle":0.0,"armor":0,"weapon":"rifle","reload":0.0}
		unit.setup(p,true)
		unit.footfall.connect(func(pt:Vector3,running:bool):hits.append([pt,running]))
		var dt:float = 1.0/hz
		for speed in [3.8,6.3]:
			hits.clear()
			var slip := 0.0
			var low := 1.0
			var high := -1.0
			var toe_height := 0.0
			var old := [Vector3.ZERO,Vector3.ZERO]
			var grounded := [false,false]
			for j in hz*4:
				unit.position.x+=speed*dt
				unit.pose(p,dt,speed,0.0,0.0)
				for i in 2:
					var shoe = unit._feet[i]
					var y := minf(shoe.to_global(Vector3(-0.107,-0.118,0)).y,shoe.to_global(Vector3(0.233,-0.118,0)).y)
					low=minf(low,y)
					high=maxf(high,y)
					if unit._planted[i]:
						toe_height=maxf(toe_height,y)
						if grounded[i] and j>hz:
							slip=maxf(slip,old[i].distance_to(shoe.global_position*Vector3(1,0,1)))
					grounded[i]=unit._planted[i]
					old[i]=shoe.global_position*Vector3(1,0,1)
			print(hz," Hz | ",speed," m/s | ",hits.size()," pasos en 4 s | deslizamiento máx. ",slip," m")
			_check(hits.size() in ([12,13,14] if speed==3.8 else [15,16,17]),"cadencia")
			_check(hits[-1][1]==(speed>5),"tipo de paso")
			_check(low>=-0.002 and toe_height<0.002 and high>0.10,"suela al ras y elevación")
			_check(slip<0.005,"apoyo fijo")
			_check(hits.all(func(pair):return pair[0].y==0.0),"señal al nivel del suelo")
		hits.clear()
		for j in hz:
			unit.position.x+=0.0001*(1 if j%2==0 else -1)
			unit.pose(p,dt,0.01,j*dt,0.0)
		unit.position=Vector3(65,0.12,51)
		unit.pose(p,dt,6,PI,0.0)
		_check(hits.is_empty(),"sin pisadas falsas al reaparecer o parar")
		for j in hz*2:
			var yaw:float = PI*j*dt
			unit.position.z+=3.8*dt
			unit.pose(p,dt,3.8,yaw,0.0)
			var gun = unit._arms.global_basis.x
			_check(absf(angle_difference(atan2(gun.z,gun.x),yaw))<0.001,"puntería independiente")
		p.armor=100
		p.weapon="shotgun"
		p.reload=0.5
		unit.pose(p,dt,0,0,0)
		_check(unit._last_armor and unit._gun=="shotgun" and unit._reload>0,"recarga y equipo")
		unit.free()
	print("Marcha: ",checks," comprobaciones, ",failed," fallos.")
	quit(1 if failed else 0)

