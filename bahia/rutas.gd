extends RefCounted

# Metros X,Z. Las curvas comparten sus cruces con los ramales rurales.
const ROADS := [
	"M1450 6850 Q1190 6400 1390 6040 T1530 5320 Q1390 4890 1550 4050 C1750 3460 1240 3070 1490 2480 L1650 1750",
	"M1550 4050 C2120 4270 2490 3780 3010 4020 Q3250 4160 3650 4050 H4200 C4720 4250 5110 3830 5550 3950 S6310 4440 6750 4200",
	"M6750 4200 C7000 3780 6220 3400 6480 2890 Q6690 2540 6550 1950",
	"M6750 4200 Q6420 4710 6680 5160 T6540 6020 Q6380 6570 6750 7050",
	"M1450 6850 Q1860 6680 1980 6080 C2070 5650 2480 5460 2850 5480 Q3060 5500 3260 5390 H4020 Q4570 5110 5090 5410 T5980 5660 L6540 6020",
	"M4200 4050 C4000 4510 4280 4800 4020 5390 L4100 5850 V6470 L4050 6640 V7510",
	"M1650 1750 Q2070 1970 2420 1720 C2690 1500 2940 1560 3210 1360 L3500 1260 H4260 Q4770 1530 5220 1440 T6550 1950",
	"M4260 1260 Q4390 1110 4050 950",
	"M4200 4050 Q4620 3700 4510 3210 C4390 2770 4720 2380 5220 1440",
]
const TRACKS := [
	"M1450 6850 Q910 6870 880 6200 T1060 5180 Q860 4660 1550 4050",
	"M1390 6040 L1980 6080 Q2420 6240 2850 5480",
	"M1530 5320 Q2200 4900 2480 4790 T3010 4020",
	"M2480 4790 Q3030 4810 3260 5390",
	"M1550 4050 Q2120 3610 2330 3130 T2420 1720",
	"M1490 2480 Q1830 2320 2330 3130 C2660 3490 2790 3090 3010 4020",
	"M1650 1750 Q830 1830 920 2700 T1550 4050",
	"M3210 1360 Q2910 1920 3060 2370 T3010 4020",
	"M4260 1260 Q4490 1780 4320 2210 T4510 3210",
	"M4510 3210 Q4950 3480 5310 2880 T6550 1950",
	"M5310 2880 Q5760 3160 5550 3950 L5090 5410",
	"M6480 2890 Q6990 2850 7120 3480 T6750 4200",
	"M5550 3950 Q6040 4590 5980 5660 L6680 5160",
	"M6750 4200 Q7310 4780 7090 5560 T6750 7050",
	"M4020 5390 Q4550 4830 5090 5410",
	"M4100 6470 Q3810 6270 3490 6480 Q3810 6660 4050 6640",
	"M3070 7510 Q3540 7360 4050 7510 T4720 7500",
]


static func install(material: ShaderMaterial) -> void:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="4096" height="4096" viewBox="0 0 8000 8000"><rect width="8000" height="8000" fill="black"/>'
	for network in [TRACKS, ROADS]:
		var paved: bool = network == ROADS
		svg += '<path fill="none" stroke="%s" stroke-width="%d" stroke-linecap="round" stroke-linejoin="round" d="%s"/>' % [
			"red" if paved else "lime", 12 if paved else 6, " ".join(network)]
	var mask := Image.new()
	if mask.load_svg_from_string(svg + "</svg>") != OK:
		push_error("No se pudo generar el trazado de Bahía")
		return
	mask.generate_mipmaps()
	material.set_shader_parameter("routes", ImageTexture.create_from_image(mask))


# Subconjunto absoluto de SVG usado por ROADS y TRACKS.
static func curve(path: String) -> Curve2D:
	var line := Curve2D.new()
	line.bake_interval = 4.0
	var pos := Vector2.ZERO
	var control := Vector2.ZERO
	var parser := RegEx.new()
	parser.compile("([MLHVQCTS])([0-9 ]+)")
	for item in parser.search_all(path):
		var op := item.get_string(1)
		var v := item.get_string(2).strip_edges().split_floats(" ")
		var end := Vector2(v[0],pos.y) if op == "H" else Vector2(pos.x,v[0]) if op == "V" else Vector2(v[-2],v[-1])
		var outgoing := Vector2.ZERO
		var incoming := Vector2.ZERO
		if op in ["Q","T"]:
			control = Vector2(v[0],v[1]) if op == "Q" else 2*pos-control
			outgoing = (control-pos)*2/3
			incoming = (control-end)*2/3
		elif op in ["C","S"]:
			outgoing = Vector2(v[0],v[1])-pos if op == "C" else pos-control
			control = Vector2(v[-4],v[-3])
			incoming = control-end
		if line.point_count:
			line.set_point_out(line.point_count-1,outgoing)
		line.add_point(end,incoming)
		pos = end
	return line


static func build(parent: Node3D) -> void:
	var junctions := PackedVector2Array()
	for path in ROADS + TRACKS:
		var branch := curve(path)
		junctions.append(branch.get_point_position(0))
		junctions.append(branch.get_point_position(branch.point_count-1))
	for paved in [true,false]:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var index := 0
		var width := 12.0 if paved else 6.0
		for path in (ROADS if paved else TRACKS):
			var line := curve(path)
			var length := line.get_baked_length()
			var steps := ceili(length/5.0)
			for i in steps+1:
				var d := length*i/steps
				var p := line.sample_baked(d)
				var tangent := line.sample_baked(minf(length,d+3))-line.sample_baked(maxf(0,d-3))
				var across := Vector2(-tangent.y,tangent.x).normalized()
				var nearest := 30.0
				for junction in junctions:
					nearest = minf(nearest,p.distance_to(junction))
				for side in [-1,1]:
					var edge: Vector2 = p + across*side*width*0.5
					surface.set_uv(Vector2(side*width*0.5,d))
					surface.set_uv2(Vector2(nearest,0))
					surface.set_normal(Vector3.UP)
					surface.add_vertex(Vector3(edge.x,0,edge.y))
				if i:
					for offset in [-2,0,-1,-1,0,1]:
						surface.add_index(index+offset)
				index += 2
		var road := MeshInstance3D.new()
		road.name = "Asfalto" if paved else "Tierra"
		road.mesh = surface.commit()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://bahia/calzada.gdshader")
		mat.set_shader_parameter("paved",paved)
		mat.set_shader_parameter("asphalt",preload("res://bahia/asphalt_02.jpg"))
		mat.set_shader_parameter("gravel",preload("res://bahia/gravel_road.jpg"))
		mat.set_shader_parameter("relief",preload("res://public/materials/worn_asphalt_nor_gl.jpg") if paved else preload("res://public/materials/mossy_rock_nor_gl.jpg"))
		road.material_override = mat
		parent.add_child(road)
		road.create_trimesh_collision()
