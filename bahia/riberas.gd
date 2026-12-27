extends RefCounted
const Street=preload("res://bahia/abandono.gd")
var views=[]
var selected=-1
var held=false
var street=Street.new()
var routes=[]

func build(game):
	var rng=RandomNumberGenerator.new()
	rng.seed=45673
	for span in game.island.get_node("Puentes").spans:
		var curve=span[0]
		var length=span[2]-span[1]
		var path=[]
		for d in range(int(span[1])-6,int(span[2])+7,3):
			path.append(game.flat(curve.sample_baked(d)))
		routes.append(path)
		for end in [1,-1]:
			var start=span[1] if end==1 else span[2]
			var a=curve.sample_baked(start)
			var dir=a.direction_to(curve.sample_baked(start+end*3.))
			var right=Vector2(-dir.y,dir.x)
			var site=StaticBody3D.new()
			game.island.add_child(site)
			site.position=game.flat(a)
			site.rotation.y=atan2(dir.x,dir.y)
			var index=views.size()
			views.append(game.flat(curve.sample_baked(start+end*6.)))
			# La cara de la señal mira al conductor que entra en el puente.
			var post=Vector3(-6.85,.035,-4.2)
			game.asset(site,Street.WARNING,post,1.03,PI,false)
			game.block(site,post,Vector3(.2,2,.2))
			for side in [-1,1]:
				var marker=Vector3(side*5.69,0,-1.95)
				game.panel(site,marker+Vector3.UP*.81,Vector3(.43,1.62,.16),"272826")
				for j in 4:
					game.panel(site,marker+Vector3(0,.32+.34*j,-.09),Vector3(.44,.143,.035),"edb642")
					site.get_child(-1).rotation.z=side*.39
				game.block(site,marker,Vector3(.42,2,.19))
				for j in 3:
					game.panel(site,Vector3(side*4.79,.078,-2.7-j*1.6),Vector3(.64,.018,.19),"e1d7b6","concrete_moss")
					site.get_child(-1).rotation.y=side*.61
			var offset=minf(length*.24,8.+index%4*1.7)
			var car=Street.TRUCK if index%3==0 else Street.CAR
			var side=-1 if index%3==1 else 1
			var center=curve.sample_baked(start+end*offset)
			var along=curve.sample_baked(start+end*(offset+1.))-center
			var normal=Vector2(-along.y,along.x).normalized()
			var wreck=StaticBody3D.new()
			game.island.add_child(wreck)
			wreck.position=game.flat(center+normal*side*3.55)
			wreck.rotation.y=atan2(along.x,along.y)+rng.randf_range(-.14,.14)
			street._vehicle(game,wreck,Vector3.UP*.092,car,4.42,PI if index%2 else 0.)
			for j in 2:
				street._small(game,wreck,Street.CONE if index%2 else Street.BOX,Vector3(side*j*.49,.06,-3.-j*.73),.41,j*.6)
			# Escollera irregular y vegetación entre las piedras, siempre fuera de la calzada.
			for bank in [-1,1]:
				for j in 26:
					var p=a+right*bank*rng.randf_range(7.6,24.)+dir*rng.randf_range(-4.,18.)
					var depth=game.island.shore_distance(p.x,p.y)
					if depth<.5 or depth>12 or game.mask.get_pixelv(Vector2i(p*game.mask.get_width()/8000.)).v>.01: continue
					if depth>4.5 and j%3:
						game.art.field.woods(game.flat(p))
					else:
						var rock=MeshInstance3D.new()
						rock.mesh=game.art.field.meshes["stone"+str(rng.randi_range(0,5))]
						var box=rock.mesh.get_aabb()
						var width=rng.randf_range(.81,2.28)
						rock.rotation.y=rng.randf()*TAU
						rock.scale=Vector3(width,width*.68,width*.78)/box.size
						rock.position=game.flat(p)-rock.basis*box.get_center()
						game.island.add_child(rock)

func verify(game):
	if routes.size()!=5 or views.size()!=10: return false
	for path in routes:
		for j in range(1,path.size()):
			var a=path[j-1]
			var b=path[j]
			var lateral=a.direction_to(b).cross(Vector3.UP)
			for lane in [-1,0,1]:
				if game.body.test_move(Transform3D(Basis.IDENTITY,a+lateral*lane*1.25),b-a):
					push_error(str("Puente bloqueado en ",a))
					return false
	print("Puentes con tres recorridos libres ",routes.size()," · accesos ",views.size())
	return true
