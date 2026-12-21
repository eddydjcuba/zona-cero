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


static func install(parent: Node3D, material: ShaderMaterial) -> void:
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
	var deck := StandardMaterial3D.new()
	deck.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	deck.albedo_color = Color("92938b")
	for span in [Vector4(3500,1260,4260,1260), Vector4(3650,4050,4200,4050),
			Vector4(3260,5390,4020,5390), Vector4(4100,5630,4100,6280),
			Vector4(4050,6640,4050,7510)]:
		var bridge := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(maxf(14,span.z-span.x),1.5,maxf(14,span.w-span.y))
		bridge.position = Vector3((span.x+span.z)/2,3.25,(span.y+span.w)/2)
		bridge.mesh = box
		bridge.material_override = deck
		parent.add_child(bridge)
