extends RefCounted
## Disposiciones por parada. Los cuatro extremos quedan fuera del eje peatonal.
const STALL="wooden-market-stall"
const TENT="pop-up-canopy-tent"
const CART="street-food-cart"
const SHADE="patio-umbrella"
const CRATE="wooden-crate"
const FRUIT="wicker-fruit-basket"
const MODELS=[STALL,TENT,CART,SHADE,CRATE,FRUIT]
const LAYOUT={
	21:[CART,TENT],22:[SHADE,CART],23:[STALL,TENT],24:[STALL,CART],
	25:[CART,SHADE],26:[TENT,STALL],27:[CART,TENT],28:[TENT,CART],
	29:[SHADE,SHADE],42:[CART,SHADE],51:[TENT,STALL,STALL,CART],
	52:[CART,STALL],53:[SHADE,CART],54:[STALL,TENT],55:[CART,SHADE],
	56:[STALL,TENT,CART,STALL]
}

static func produce(game,lot,at,angle):
	var top=game.asset(lot,CRATE,at,.78,angle,false)
	if top!=null:
		game.asset(lot,FRUIT,Vector3(at.x,top+.028,at.z),.53,angle+.31,false)

static func stand(game,lot,number,edge,k,side,spot):
	var types=LAYOUT[number]
	if types.size()==2 and k!=edge*side: return false
	var slot=(0 if edge<0 else 1)+(2 if k!=edge*side else 0)
	var key=types[slot]
	var center=spot-Vector3(0,0,k*1.32)
	var inward=Vector3(-edge,0,0)
	var flank=Vector3(0,0,k)
	var yaw=-edge*PI*.5
	game.art.materials.shadow(lot,center-Vector3.UP*.018,4.1,3.7,.67)
	match key:
		TENT:
			game.asset(lot,TENT,center,2.95,0,false)
			for dx in [-1,1]:
				for dz in [-1,1]:
					game.block(lot,center+Vector3(dx*1.34,0,dz*1.34),Vector3(.12,2,.12))
			for j in [-1,0,1]:
				var at=center+inward*.63+flank*j*.8
				if j==0: game.asset(lot,CRATE,at,.77,.04,false)
				else: produce(game,lot,at,j*.035)
			game.block(lot,center+inward*.63,Vector3(.76,1.9,2.36))
		SHADE:
			game.asset(lot,SHADE,center-inward*.78,2.58,0,false)
			game.block(lot,center-inward*.78,Vector3(.18,2,.18))
			game.asset(lot,"dining-table-set",center+inward*.69,2.03,.09*edge)
		STALL:
			game.asset(lot,STALL,center,2.84,yaw)
			produce(game,lot,center+inward*1.84+flank*.74,.14*edge)
		CART:
			game.asset(lot,CART,center,2.15,0)
			game.asset(lot,"wicker-laundry-basket",center+flank*1.58,.66,.17,false)
	var stock=center+flank*2.13-inward*.74
	game.asset(lot,CRATE,stock,.77,edge*.21,false)
	if key in [TENT,STALL]:
		game.asset(lot,"worn-cardboard-box",stock+inward*.81,.59,k*.22,false)
	else:
		game.asset(lot,"potted-snake-plant",stock+inward*.83,.71,k*.23,false)
	return true

static func curb(game,lot,at,index,j,side):
	var p=at+Vector3(-2.42,0,side*.31)
	if (index+j+side)%3==0:
		produce(game,lot,p,.17*side)
		game.asset(lot,CRATE,p+Vector3(-.94,0,.08),.71,-.14,false)
	elif (index+j)%2==0:
		game.asset(lot,"potted-snake-plant",p,.78,.37*j,false)
		game.asset(lot,"potted-basil-herb-plant",p+Vector3(-.72,0,0),.55,.32,false)
