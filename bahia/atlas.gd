extends RefCounted
## El mapa usa las mismas muestras costeras que la malla visible.
var atlas: ImageTexture

func draw(game,target=null):
	var chart=game.chart if target==null else target
	if atlas==null:
		var n=game.island.N+1
		var samples=game.island.get_node("Relieve").mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var surface=Image.create(n,n,false,Image.FORMAT_RGB8)
		for i in samples.size():
			var v=samples[i]
			var c=Color("112e40").lerp(Color("286070"),smoothstep(-160,0,v.x))
			if v.x>0:
				var soil=Color("767654").lerp(Color("273e30"),smoothstep(-0.48,0.42,v.y))
				c=Color("b49f78").lerp(soil,smoothstep(0,43,v.x))
			surface.set_pixel(i%n,floori(float(i)/n),c)
		atlas=ImageTexture.create_from_image(surface)
	var span=minf(chart.size.y-76,chart.size.x-302)
	var origin=Vector2((chart.size.x-span-268)/2,38)
	var scale=span/8000.0
	var font=ThemeDB.fallback_font
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color("10181c"))
	chart.draw_texture_rect(atlas,Rect2(origin,Vector2.ONE*span),false)
	chart.draw_set_transform(origin,0,Vector2.ONE*scale)
	for line in game.roads:
		chart.draw_polyline(line,Color("cfbc94"),1.25/scale)
	chart.draw_polyline(game.rail.line,Color("ee9d42"),1.7/scale)
	for point in game.regions.stops:
		var center=Vector2(point.x,point.z)
		if point.kind=="avenida":
			chart.draw_rect(Rect2(center-Vector2.ONE*4.5/scale,Vector2.ONE*9/scale),Color("7bcbef"))
		elif point.kind=="guarnicion":
			chart.draw_circle(center,5.0/scale,Color("ff7458"))
			chart.draw_circle(center,2.2/scale,Color("38261d"))
		else:
			chart.draw_rect(Rect2(center-Vector2.ONE*2.7/scale,Vector2.ONE*5.4/scale),Color("f4d48a"))
	for p in game.spawns: chart.draw_circle(p,2.6/scale,Color.AQUAMARINE)
	chart.draw_set_transform(Vector2.ZERO)
	for i in 9:
		var offset=span*i/8
		chart.draw_line(origin+Vector2(offset,0),origin+Vector2(offset,span),Color(1,1,1,0.18))
		chart.draw_line(origin+Vector2(0,offset),origin+Vector2(span,offset),Color(1,1,1,0.18))
		if i<8:
			chart.draw_string(font,origin+Vector2(offset+span/16-4,-10),"ABCDEFGH"[i])
			chart.draw_string(font,origin+Vector2(-22,offset+span/16+4),str(i+1))
	var right=origin+Vector2(span+32,25)
	chart.draw_string(font,right,"BAHÍA DEL VIGÍA",0,-1,25,Color("f1e3c5"))
	chart.draw_string(font,right+Vector2(0,29),"N ↑    8 × 8 km    ·    1 km por celda")
	for i in game.sites.size():
		var v=game.starts[i]
		var dot=origin+Vector2(v.x,v.z)*scale
		var shortcut="1234567890B"[i]
		chart.draw_circle(dot,11,Color("1a1917"))
		chart.draw_arc(dot,11,0,TAU,24,Color("f9c673"),1.5)
		chart.draw_string(font,dot+Vector2(-4.7,5),shortcut)
		var row=right+Vector2(0,79+i*32)
		chart.draw_string(font,row,shortcut,0,-1,17,Color("f9c673"))
		chart.draw_string(font,row+Vector2(30,0),game.sites[i])
	chart.draw_string(font,right+Vector2(0,466),"━  Vía férrea",0,-1,16,Color("ee9d42"))
	chart.draw_string(font,right+Vector2(0,496),"●  Apariciones",0,-1,16,Color.AQUAMARINE)
	chart.draw_string(font,right+Vector2(0,526),"○  Tu posición")
	chart.draw_string(font,right+Vector2(0,590),"●  Bases 45–50",0,-1,16,Color("ff7458"))
	chart.draw_string(font,right+Vector2(0,620),"■  Comercios 51–56",0,-1,16,Color("7bcbef"))
	chart.draw_string(font,right+Vector2(0,650),"M   Cerrar mapa" if game.integrated else "J/K   Recorrer lugares")
	chart.draw_string(font,right+Vector2(0,560),"■  Lugares secundarios",0,-1,16,Color("f4d48a"))
	var here=game.body.position
	chart.draw_arc(origin+Vector2(here.x,here.z)*scale,15,0,TAU,32,Color.WHITE,2.5)
