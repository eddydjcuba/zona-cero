extends RefCounted
## Parcela de 18 m. Orientaci?n local, con la fachada hacia +Z.
const WHITE="white-picket-fence-section"
const OAK="wooden-fence"
const BED="raised-wooden-planter-box"
const CART="steel-wheelbarrow"
const CAN="weathered-metal-watering-can"
const BENCH="wooden-garden-bench"
const MODELS=[WHITE,OAK,BED,CART,CAN,BENCH]
var lanes=[]

func build(game,lot,key):
	var seed_id=posmod(roundi(lot.position.x*7+lot.position.z*13),17)
	var style=seed_id%4
	if key in ["old-farmhouse","mountain-chalet"]: style=0
	if key.begins_with("abandoned"): style=2
	if key.ends_with("store-building") or key.contains("apartment"): style=3
	var fence=WHITE if style in [0,1] else OAK
	# Dos tramos bajos. Se dejan libres el extremo delantero y el paso entre parcelas.
	for j in 2:
		var at=Vector3(7.82,.04,-2.01+1.93*j)
		game.asset(lot,fence,at,1.92,PI/2)
		game.art.field.verge(lot.to_global(at+Vector3(.16,0,.26)),2)
	var base=Vector3(6.65,.105,-.36)
	if style==0:
		for j in [-1,1]:
			var pos=base+Vector3(0,0,j*.94)
			var top=game.asset(lot,BED,pos,1.54)
			if top!=null:
				for i in [-1,0,1]:
					var leaf=Vector3(pos.x+i*.1,top-.13,pos.z+i*.41)
					game.art.field.put("fern"+str((seed_id+i+4)%4),lot.to_global(leaf),i*2.1,Vector3.ONE*.77)
		game.asset(lot,CAN,base+Vector3(.42,0,2.19),.62,.42,false)
	elif style==1:
		game.asset(lot,BENCH,base+Vector3(.43,0,-.93),1.66,-PI/2)
		game.asset(lot,"round-coffee-table",base+Vector3(-.39,0,.11),.81)
		game.asset(lot,"potted-snake-plant",base+Vector3(.41,0,1.16),.89,-.28,false)
	elif style==2:
		game.asset(lot,CART,base+Vector3(0,0,.58),1.66,.19)
		game.asset(lot,"wooden-crate",base+Vector3(.24,0,-1.19),.91,.12)
		game.asset(lot,"unlit-campfire-log-pile",base+Vector3(.17,0,2.23),.95,.21,false)
	else:
		game.asset(lot,BENCH,base+Vector3(.37,0,-.28),1.84,-PI/2)
		for side in [-1,1]:
			game.asset(lot,"potted-snake-plant",base+Vector3(.22,0,side*1.71),.91,side*.42,false)
	if style!=0:
		var paving=["","terracotta_floor_tiles","cobblestone_floor_08","concrete_pavement"][style]
		game.finish_mesh(lot,Vector3(6.69,.036,-.38),Vector3(2.22,.06,4.62),paving,"b1a68f",2.7)
	else:
		game.panel(lot,Vector3(6.68,.035,-.38),Vector3(2.17,.05,4.24),"624b37","concrete_moss")
	for j in 3:
		game.finish_mesh(lot,Vector3(6.97+.07*sin(j+seed_id),.044,2.28+j*.54),Vector3(.76,.047,.44),"concrete_pavement","afa89a",1.4)
	game.art.materials.shadow(lot,Vector3(6.83,.079,-.69),2.84,5.24,.51)
	lanes.append(lot.to_global(Vector3(8.61,0,-3.1)))
	lanes.append(lot.to_global(Vector3(8.61,0,3.1)))

func verify(actor):
	var passed=0
	for i in range(0,lanes.size(),2):
		if actor.test_move(Transform3D(Basis.IDENTITY,lanes[i]),lanes[i+1]-lanes[i]):
			push_error(str("Paso de patio bloqueado ",lanes[i]))
		else: passed+=1
	print("Pasos de patio ",passed," / ",lanes.size()/2)
	return passed>0 and passed*2==lanes.size()
