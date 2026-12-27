extends RefCounted

static func build(game,lot):
	var metal="rusty_painted_metal"
	for x in [-1,1]:
		for z in [-1,1]:
			var corner=Vector3(x*1.59,0,z*1.59)
			game.panel(lot,corner+Vector3.UP*.26,Vector3(.61,.52,.61),"b4afa0","concrete_moss")
			game.panel(lot,corner+Vector3.UP*3.13,Vector3(.19,6.15,.19),"746b56",metal)
			game.block(lot,corner,Vector3(.33,2,.33))
			game.panel(lot,corner+Vector3.UP*6.76,Vector3(.13,2.38,.13),"636453",metal)
	for level in [1.61,4.12]:
		for side in [-1,1]:
			for sign_y in [-1,1]:
				game.panel(lot,Vector3(0,level,side*1.59),Vector3(4.03,.12,.09),"716958",metal)
				lot.get_child(-1).rotation.z=sign_y*.665
				game.panel(lot,Vector3(side*1.59,level,0),Vector3(.09,.12,4.03),"716958",metal)
				lot.get_child(-1).rotation.x=sign_y*.665
			game.block(lot,Vector3(side*1.59,0,0),Vector3(.18,2,3.2))
			game.block(lot,Vector3(0,0,side*1.59),Vector3(3.2,2,.18))
	for side in [-1,1]:
		game.panel(lot,Vector3(0,6.16,side*1.63),Vector3(3.45,1.08,.13),"797c60","worn_corrugated_iron")
		game.panel(lot,Vector3(side*1.63,6.16,0),Vector3(.13,1.08,3.45),"797c60","worn_corrugated_iron")
		game.panel(lot,Vector3(side*.39,2.86,-1.84),Vector3(.085,5.72,.085),"756e62",metal)
	for i in 16:
		game.panel(lot,Vector3(0,.26+i*.34,-1.84),Vector3(.8,.061,.074),"999284",metal)
	game.block(lot,Vector3(0,0,-1.84),Vector3(.88,2,.16))
	game.panel(lot,Vector3.UP*5.56,Vector3(3.83,.25,3.83),"72604d","wood_planks_dirt")
	game.panel(lot,Vector3.UP*7.96,Vector3(4.2,.18,4.23),"717965","worn_corrugated_iron")
	game.panel(lot,Vector3(-1.52,8.87,-1.52),Vector3(.06,2.2,.06),"373a39")
	game.panel(lot,Vector3(-1.52,10,-1.52),Vector3(.18,.17,.18),"cd5134")
	game.art.materials.shadow(lot,Vector3.UP*.06,6,6,.7)
