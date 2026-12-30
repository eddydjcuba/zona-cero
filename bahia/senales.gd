extends RefCounted
## Las distancias empiezan en el eje del ramal frente al cartel.
var views=[]
var selected=-1
var held=false
var limits=0
var junctions=0

func lettering(parent,words,at,width,height):
	var label=Label3D.new()
	label.text=words
	label.font_size=80
	label.outline_size=3
	label.outline_modulate=Color("122321")
	label.modulate=Color("fff9da")
	var measured=ThemeDB.fallback_font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,80)
	label.pixel_size=minf(width/measured.x,height/80.)
	label.position=at
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(label)
	return label

func limit(game,pole,speed):
	var plate=Node3D.new()
	pole.add_child(plate)
	plate.position.y=2.13
	plate.rotation=Vector3(-.24,PI/4,0)
	game.panel(pole,Vector3(0,1,0),Vector3(.08,2,.08),"a7aaa4","worn_corrugated_iron")
	for i in 2:
		var disc=MeshInstance3D.new()
		var shape=CylinderMesh.new()
		shape.top_radius=.55 if i==0 else .45
		shape.bottom_radius=shape.top_radius
		shape.height=.045
		shape.radial_segments=32
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("ae3021" if i==0 else "e2dfcd")
		mat.roughness=.55
		shape.material=mat
		disc.mesh=shape
		disc.rotation.x=PI/2
		disc.position.z=i*.038
		plate.add_child(disc)
	var text=lettering(plate,str(speed),Vector3(0,0,.075),.72,.53)
	text.modulate=Color("171c20")
	text.outline_size=0
	limits+=1

func board(game,at,name,metres,direction,urban):
	var lot=StaticBody3D.new()
	game.island.add_child(lot)
	lot.position=at
	lot.rotation.y=PI/4
	for side in [-1,1]:
		var foot=Vector3(1.63*side,0,0)
		game.panel(lot,foot+Vector3.UP*1.28,Vector3(.115,2.56,.12),"a5a49b","worn_corrugated_iron")
		game.panel(lot,foot+Vector3.UP*.16,Vector3(.34,.32,.34),"babab2","concrete_moss")
		game.block(lot,foot,Vector3(.28,2,.28))
		game.art.field.verge(lot.to_global(foot),2)
	var face=Node3D.new()
	lot.add_child(face)
	face.position.y=2.47
	face.rotation.x=-.32
	game.panel(face,Vector3.ZERO,Vector3(5.42,1.82,.13),"b5b9ac","worn_corrugated_iron")
	game.panel(face,Vector3(0,0,.072),Vector3(5.33,1.73,.03),"e2dcca")
	game.panel(face,Vector3(0,0,.096),Vector3(5.24,1.64,.025),"224960" if urban else "205343")
	lettering(face,name,Vector3(0,.34,.13),4.98,.54)
	lettering(face,str(metres)+" m",Vector3(0,-.39,.13),2.8,.53)
	# Proyectar el sentido de la marcha en el plano de la cámara ortográfica.
	var v=Vector2(direction.x-direction.z,-(direction.x+direction.z)/sqrt(3.)).normalized()
	var pointer=Node3D.new()
	face.add_child(pointer)
	pointer.position=Vector3(1.94*signf(v.x if absf(v.x)>.01 else 1.),-.35,.135)
	pointer.rotation.z=v.angle()
	game.panel(pointer,Vector3.ZERO,Vector3(.69,.09,.03),"fff3c8")
	for side in [-1,1]:
		game.panel(pointer,Vector3(.2,.108*side,0),Vector3(.37,.09,.03),"fff3c8")
		pointer.get_child(-1).rotation.z=-.69*side

func crossing(game,p,dir):
	var fork=StaticBody3D.new()
	game.island.add_child(fork)
	fork.position=p
	fork.rotation.y=atan2(dir.x,dir.z)
	# Sentido de salida hacia la carretera, en la mitad derecha.
	game.panel(fork,Vector3(-1.16,.093,-1.6),Vector3(2.24,.012,.32),"e6dfbd","concrete_moss")
	for j in 3:
		game.panel(fork,Vector3(0,.093,-.8+j*1.5),Vector3(.11,.012,.89),"e6dfbd","concrete_moss")
	var post=Vector3(-3.2,.04,-1.66)
	game.asset(fork,"red-octagonal-stop-sign",post,1.06,0,false)
	game.block(fork,post,Vector3(.18,2,.18))
	for j in 3:
		var base=Vector3(3.08,0,-2+j*2.6)
		game.panel(fork,base+Vector3.UP*.48,Vector3(.15,.96,.15),"dedbc8")
		game.panel(fork,base+Vector3.UP*.76,Vector3(.16,.21,.16),"282d2d")
		game.panel(fork,base+Vector3.UP*.76,Vector3(.17,.085,.17),"f3ae43")
	junctions+=1

func build(game):
	for i in game.regions.stops.size():
		var stop=game.regions.stops[i]
		if stop.kind not in ["pueblo","avenida"]: continue
		var route=game.regions.approaches[i]
		var placed=false
		for segment in 2:
			var a=route[segment]
			var b=route[segment+1]
			var dir=a.direction_to(b)
			var normal=Vector3(-dir.z,0,dir.x)
			for d in range(10,int(a.distance_to(b))-3,2):
				var p=a+dir*d
				if not off_road(game,p,4.7): continue
				var sign_at=p+normal*5.9
				if not clear(game,sign_at,route): sign_at=p-normal*5.9
				if not clear(game,sign_at,route): continue
				var distance=p.distance_to(b)
				for j in range(segment+1,route.size()-1):
					distance+=route[j].distance_to(route[j+1])
				# Estrecha franja entre el rótulo y la cámara isométrica.
				for step in range(0,12,2):
					game.regions.clear_trees(Rect2(Vector2(sign_at.x,sign_at.z)+Vector2.ONE*(step-3.8),Vector2.ONE*7.6))
				board(game,sign_at,stop.name,roundi(distance),dir,stop.kind=="avenida")
				if d>=10 and game.island.shore_distance(p.x,p.z)>7: crossing(game,p,dir)
				views.append([p,stop.name,roundi(distance)])
				placed=true
				break
			if placed: break
		if not placed: push_error("Falta cartel para "+stop.name)
	print("Carteles de destino ",views.size()," cruces ",junctions)

func off_road(game,p,radius):
	var scale_px=game.mask.get_width()/8000.
	for x in [-radius,0,radius]:
		for z in [-radius,0,radius]:
			var pixel=Vector2i(Vector2(p.x+x,p.z+z)*scale_px)
			if game.mask.get_pixelv(pixel).v>.01: return false
	return true

func clear(game,p,route):
	if not off_road(game,p,2.6): return false
	if game.island.shore_distance(p.x,p.z)<4: return false
	var q=Vector2(p.x,p.z)
	for link in game.links:
		if Geometry2D.get_closest_point_to_segment(q,link[0],link[1]).distance_to(q)<5.45: return false
	for point in game.plots:
		if point.distance_to(q)<10: return false
	for j in range(1,route.size()):
		if Geometry3D.get_closest_point_to_segment(p,route[j-1],route[j]).distance_to(p)<5.45: return false
	return true
