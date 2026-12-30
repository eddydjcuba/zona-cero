extends SceneTree
const Sim=preload("res://sim.gd")
const Traversal=preload("res://traversal.gd")
const Survivor=preload("res://survivor_animated.gd")
const DT=1.0/30.0
var checks:=0
var failures:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():call_deferred("run")
func place(game, p, at:Vector2):
	p.x=at.x
	p.y=at.y
	p.stance="standing"
	p.stamina=100.0
	p.intent={}
	p.action=""
	Traversal.reset(p)
	check(game._free(at),"Punto de prueba libre: "+str(at))
func command(game,p,action:String,dir:=Vector2.ZERO,lean:=0.0):
	game.input(p.id,{"action":action,"dx":dir.x,"dy":dir.y,"angle":dir.angle(),"lean":lean})
	game.step(DT)
func finish(game,p):
	for i in 120:
		if p.traversal=="":break
		game.step(DT)
func run():
	var game=Sim.new(0,0)
	var id=game.add("Posturas")
	var p=game._players[id]
	place(game,p,Vector2(64,71))
	command(game,p,"posture")
	check(p.stance=="crouched","C corta agacha")
	command(game,p,"posture")
	check(p.stance=="standing","C corta levanta de agachado")
	command(game,p,"prone")
	check(p.stance=="prone","C larga acuesta")
	for i in 40:game.step(DT)
	command(game,p,"posture")
	check(p.stance=="prone","C corta no levanta del suelo")
	var old=Vector2(p.x,p.y)
	for i in 30:command(game,p,"",Vector2.RIGHT)
	check(Vector2(p.x,p.y).distance_to(old)>.7 and Vector2(p.x,p.y).distance_to(old)<.9 and p.movement=="crawl","Arrastre de 0,8 m/s")
	command(game,p,"prone")
	check(p.stance=="standing","C larga se levanta del suelo")
	for i in 40:game.step(DT)
	command(game,p,"",Vector2.ZERO,-1)
	check(p.lean==-1.0,"Inclinación izquierda")
	command(game,p,"",Vector2.ZERO,1)
	check(p.lean==1.0,"Inclinación derecha")
	command(game,p,"",Vector2.ZERO,0)
	check(p.lean==0.0,"Soltar vuelve al centro")
	for row in [[Vector2(64,71),Vector2.RIGHT,"jump",0.0],[Vector2(70,71.3),Vector2.UP,"vault",0.0],[Vector2(52,63),Vector2.RIGHT,"vault",0.0],[Vector2(67.4,57.4),Vector2.RIGHT,"climb",1.84],[Vector2(58,66.8),Vector2.DOWN,"climb",.46]]:
		place(game,p,row[0])
		command(game,p,"jump",row[1])
		check(p.traversal==row[2],"Acción "+str(row[2])+" en "+str(row[0])+" ("+str(p.traversal)+")")
		var max_height=0.0
		for i in 120:
			if p.traversal=="":break
			game.step(DT)
			max_height=maxf(max_height,p.elevation)
		check(p.traversal=="" and max_height>.27,"Finaliza y eleva al personaje")
		check(absf(p.elevation-row[3])<.02,"Altura final exacta "+str(row[3]))
		if row[2]=="climb":
			check(p.platform>=0,"Permanece encima")
			var saved=game.save_character(id)
			check(game._free(Vector2(saved.x,saved.y)),"Guardado mantiene posición en suelo seguro")
			command(game,p,"jump",-row[1])
			check(p.traversal=="drop","Desciende de la plataforma")
			finish(game,p)
			check(p.platform==-1 and p.elevation==0.0 and game._free(Vector2(p.x,p.y)),"Aterriza fuera del objeto")
		else:
			check(game._free(Vector2(p.x,p.y)),"Aterriza en espacio libre")
	place(game,p,Vector2(53.25,58))
	command(game,p,"jump",Vector2.RIGHT)
	check(p.traversal=="","Pared de casa no se puede franquear")
	var actor=Survivor.new()
	root.add_child(actor)
	actor.setup({"weapon":"rifle","stance":"standing","angle":0.0},true)
	var state={"weapon":"rifle","stance":"prone","angle":0.0}
	for i in 45:actor.pose(state,DT,0.0,0.0,0.0)
	check(actor._clip=="Prone idle","Animación de reposo boca abajo")
	var bone=actor._skeleton.find_bone("root")
	check(actor._skeleton.get_bone_global_pose(bone).origin.y<.3,"Pelvis cerca del piso")
	for i in 30:
		actor.position.x+=.8*DT
		actor.pose(state,DT,.8,0.0,0.0)
	check(actor._clip=="Prone crawl","Animación de arrastre")
	state.stance="standing"
	state.lean=1.0
	for i in 60:actor.pose(state,DT,0.0,0.0,0.0)
	check(actor._lean>.95 and actor._clip=="Rifle idle (low ready)","Levantarse e inclinar torso")
	state.lean=-1.0
	for i in 30:actor.pose(state,DT,0.0,0.0,0.0)
	check(actor._lean<-.95,"Inclinar al otro lado")
	for kind in ["jump","vault","climb","drop"]:
		state.traversal=kind
		state.traverse_progress=.5
		state.traverse_angle=0.0
		actor.pose(state,DT,0.0,0.0,0.0)
		check(actor._clip==actor.TRAVERSE_CLIPS[kind] and not actor._held.visible,"Clip de "+kind+" con manos libres")
	actor.free()
	print("Posturas y obstáculos: ",checks," comprobaciones, ",failures," fallos")
	quit(1 if failures else 0)
