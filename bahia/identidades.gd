extends RefCounted
## Clave de la parada. Las dos filas usan el mismo repertorio local.
const EXTRA=["mountain-chalet","german-half-timbered-house","red-brick-cottage","craftsman-bungalow-house"]
const CHALET="mountain-chalet"
const TIMBER="german-half-timbered-house"
const BRICK="red-brick-cottage"
const PORCH="craftsman-bungalow-house"
const SEA="blue-seaside-cottage"
const FARM="old-farmhouse"
const STONE="english-stone-cottage"
const CAPE="cape-cod-house"
const RUIN="abandoned-brick-house"
const LOW="brick-bungalow-house"
const EURO="european-house"
const EMPTY="abandoned-house"
const CABIN="abandoned-cabin"
const HOMES={
	21:[LOW,PORCH,EMPTY,BRICK,"beta",RUIN],
	22:[TIMBER,STONE,BRICK,EURO,PORCH],
	23:[FARM,STONE,TIMBER,"beta",FARM,LOW],
	24:[CHALET,CABIN,STONE,CHALET,TIMBER,"beta"],
	25:[PORCH,SEA,CHALET,CAPE,CABIN],
	26:[SEA,CABIN,CAPE,EMPTY,SEA,"beta"],
	27:[RUIN,BRICK,LOW,"beta",BRICK,EMPTY],
	28:[RUIN,SEA,LOW,EMPTY,CAPE],
	29:[CAPE,PORCH,SEA,EURO,STONE],
	42:[EURO,BRICK,STONE,TIMBER,LOW],
	51:[BRICK,EURO,LOW,STONE],
	52:[RUIN,LOW,BRICK,EMPTY],
	53:[EURO,PORCH,LOW,CAPE],
	54:[SEA,RUIN,CAPE,PORCH],
	55:[PORCH,STONE,SEA,CAPE],
	56:[FARM,TIMBER,BRICK,STONE]
}
const PAVING="concrete_pavement"
const STONE_ROAD="cobblestone_floor_08"
const CLAY="terracotta_floor_tiles"
## Suelo, tinte, hito, actividad enfrente, detalle de esquina.
const SQUARES={
	21:[PAVING,"a7a397","rusty-old-pickup-truck","wooden-workbench","orange-traffic-cone"],
	22:[STONE_ROAD,"d2c2ad","stone-garden-fountain","wooden-garden-gazebo","potted-basil-herb-plant"],
	23:[CLAY,"c0ae8b","medieval-stone-well","green-farm-tractor","rectangular-hay-bale"],
	24:[STONE_ROAD,"a29e97","wooden-garden-gazebo","medieval-stone-well","unlit-campfire-log-pile"],
	25:[PAVING,"a8b6b0","wooden-canoe","wooden-garden-gazebo","wooden-canoe"],
	26:[STONE_ROAD,"aaa99a","wooden-rowboat","wooden-workbench","wicker-laundry-basket"],
	27:[PAVING,"998e84","railroad-crossing-signal","bus-stop-shelter","worn-cardboard-box"],
	28:[PAVING,"909b9f","forklift","shipping-container","worn-cardboard-box"],
	29:[CLAY,"d3bca6","wooden-garden-gazebo","dining-table-set","potted-snake-plant"],
	42:[STONE_ROAD,"beb4a8","stone-garden-fountain","distressed-wooden-shelf","wooden-park-bench"],
	51:[CLAY,"c3a790","wooden-workbench","supermarket-shelf-unit","worn-cardboard-box"],
	52:[PAVING,"acafb0","bus-stop-shelter","railroad-crossing-signal","wooden-park-bench"],
	53:[PAVING,"d0cebf","stone-garden-fountain","dining-table-set","potted-snake-plant"],
	54:[STONE_ROAD,"96a8ac","ship-anchor","wooden-rowboat","wicker-laundry-basket"],
	55:[CLAY,"dec8a9","dining-table-set","wooden-garden-gazebo","potted-basil-herb-plant"],
	56:[STONE_ROAD,"b9a585","green-farm-tractor","wooden-workbench","rectangular-hay-bale"]
}
const WIDTH={
	"wooden-garden-gazebo":4.4,"stone-garden-fountain":2.95,"wooden-canoe":3.1,
	"wooden-rowboat":3.9,"ship-anchor":2.6,"medieval-stone-well":2.35,
	"forklift":3.1,"shipping-container":4.3,"green-farm-tractor":3.8,
	"rusty-old-pickup-truck":4.3,"railroad-crossing-signal":1.65,
	"bus-stop-shelter":3.65,"dining-table-set":2.2,"wooden-workbench":1.95,
	"distressed-wooden-shelf":1.6,"supermarket-shelf-unit":2.1,
	"wooden-park-bench":1.9,"rectangular-hay-bale":1.45,"orange-traffic-cone":.44,
	"unlit-campfire-log-pile":1.2
}

static func landmark(game,lot,key,at,edge):
	if key=="wooden-garden-gazebo":
		game.asset(lot,key,at,4.4,0,false)
		for dx in [-1,1]:
			for dz in [-1,1]: game.block(lot,at+Vector3(dx*1.7,0,dz*1.7),Vector3(.18,2,.18))
		return
	var yaw=-edge*PI/2
	if key in ["wooden-canoe","wooden-rowboat","green-farm-tractor","forklift","rusty-old-pickup-truck"]:
		yaw=.14*edge
	var width=WIDTH.get(key,.72)
	game.asset(lot,key,at,width,yaw,width>1)
	if key in ["wooden-workbench","supermarket-shelf-unit","distressed-wooden-shelf"]:
		for i in 3:
			var pos=at+Vector3(-edge*.38,0,1.56+i*.54)
			game.asset(lot,"stack-of-books" if key=="distressed-wooden-shelf" else "worn-cardboard-box",pos,.46,i*.69,false)
