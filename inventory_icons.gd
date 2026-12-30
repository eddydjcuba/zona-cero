@tool
extends EditorScript

const OUTPUT = "res://inventory_icons/"

const ICONS = {
	"head": """
		<path d="M12 37V29C12 7 52 7 52 29V37H57V43H7V37Z"/>
		<path d="M17 46H47V50H17Z"/>
	""",

	"mask": """
		<path d="M10 22L23 15H41L54 22L50 45L32 55L14 45Z"/>
		<path fill="#303030" d="M18 27H46V32H18Z"/>
		<circle fill="#303030" cx="32" cy="43" r="7"/>
	""",

	"eyes": """
		<path d="M5 24H26L30 29H34L38 24H59V37L52 44H39L32 36L25 44H12L5 37Z"/>
		<path fill="#303030" d="M10 29H23V37H14L10 34Z"/>
		<path fill="#303030" d="M41 29H54V34L50 37H41Z"/>
	""",

	"body": """
		<path d="M20 8L8 15L2 30L15 36L19 28V57H45V28L49 36L62 30L56 15L44 8L38 15H26Z"/>
		<path fill="#303030" d="M30 18H34V57H30Z"/>
	""",

	"vest": """
		<path d="M17 7H25L32 17L39 7H47L55 25V57H9V25Z"/>
		<path fill="#303030" d="M27 20H37V36H27Z"/>
		<path fill="#303030" d="M14 40H24V52H14ZM27 40H37V52H27ZM40 40H50V52H40Z"/>
	""",

	"legs": """
		<path d="M15 5H49L53 59H36L32 28L28 59H11Z"/>
		<path fill="#303030" d="M15 12H49V15H15Z"/>
		<path fill="#303030" d="M30 15H34V26H30Z"/>
	""",

	"feet": """
		<path d="M8 8H23V34L31 43V56H3V45L8 38Z"/>
		<path d="M40 8H55V38L61 45V56H33V43L40 34Z"/>
		<path fill="#303030" d="M3 51H31V54H3ZM33 51H61V54H33Z"/>
	""",

	"back": """
		<path d="M23 8V4H41V8H46L53 18V56L47 61H17L11 56V18L18 8Z"/>
		<rect fill="#303030" x="18" y="31" width="28" height="21" rx="3"/>
		<path fill="#303030" d="M18 15H46V19H18Z"/>
	""",

	"hands": """
		<path d="M8 27V12Q11 8 14 12V25H17V7Q20 3 23 7V25H26V10Q29 6 32 10V34L27 46V58H9V43L3 32Q1 25 8 27Z"/>
		<path d="M39 28V13Q42 9 45 13V26H48V8Q51 4 54 8V27H57V14Q60 10 62 14V36L56 46V58H39V44L34 33Q32 26 39 28Z"/>
	""",

	"belt": """
		<rect x="3" y="23" width="58" height="18" rx="3"/>
		<rect fill="#303030" x="24" y="20" width="18" height="24" rx="2"/>
		<rect x="28" y="24" width="10" height="16" rx="1"/>
		<circle fill="#303030" cx="10" cy="32" r="2"/>
		<circle fill="#303030" cx="17" cy="32" r="2"/>
		<circle fill="#303030" cx="49" cy="32" r="2"/>
		<circle fill="#303030" cx="56" cy="32" r="2"/>
	""",

	"shoulder": """
		<path d="M8 5L15 5L56 59H48Z"/>
		<path d="M17 16L25 10L35 23L27 29Z"/>
		<path d="M34 38L42 32L52 45L44 51Z"/>
	""",

	"holster": """
		<path d="M16 5H44V15L50 23L40 59H21L13 31Z"/>
		<path fill="#303030" d="M21 12H39V17H21Z"/>
		<path fill="#303030" d="M18 28H44V33H18Z"/>
	""",

	"radio": """
		<rect x="17" y="17" width="30" height="43" rx="3"/>
		<rect x="20" y="2" width="5" height="20" rx="2"/>
		<rect x="36" y="11" width="7" height="7"/>
		<rect fill="#303030" x="22" y="23" width="20" height="12"/>
		<path fill="#303030" d="M23 41H41V44H23ZM23 47H41V50H23ZM23 53H41V56H23Z"/>
	""",

	"watch": """
		<rect x="25" y="2" width="14" height="60" rx="3"/>
		<circle cx="32" cy="32" r="19"/>
		<circle fill="#303030" cx="32" cy="32" r="14"/>
		<path d="M30 21H34V32L41 37L39 40L30 34Z"/>
	""",

	"melee": """
		<path d="M12 47L41 8L58 3L53 20L24 49Z"/>
		<path d="M8 39L30 56L26 61L4 44Z"/>
		<path d="M12 48L19 54L9 63L2 57Z"/>
	""",

	"secondary": """
		<path d="M5 18H59V29H34L29 34L25 57H12L17 29H5Z"/>
		<path d="M30 29H44V41H29V37H39V29Z"/>
		<path fill="#303030" d="M10 21H54V24H10Z"/>
	"""
}


func _run() -> void:
	var absolute_path = ProjectSettings.globalize_path(OUTPUT)

	var directory_error = DirAccess.make_dir_recursive_absolute(
		absolute_path
	)

	if directory_error != OK:
		push_error("No se pudo crear inventory_icons.")
		return

	var generated: int = 0

	for icon_id in ICONS.keys():
		var svg = _create_svg(ICONS[icon_id])

		var file_path = OUTPUT + str(icon_id) + ".svg"

		var file = FileAccess.open(
			file_path,
			FileAccess.WRITE
		)

		if file == null:
			push_error("Error creando: " + file_path)
			continue

		file.store_string(svg)
		file.close()

		generated += 1

		print("Icono generado: ", file_path)

	get_editor_interface().get_resource_filesystem().scan()

	print("--------------------------------")
	print("ZONA CERO - INVENTORY V3")
	print("Iconos generados: ", generated)
	print("--------------------------------")


func _create_svg(content: String) -> String:
	return """
<svg xmlns="http://www.w3.org/2000/svg"
	width="128"
	height="128"
	viewBox="0 0 64 64">

	<g fill="#d4d4d4"
		transform="translate(5 5) scale(0.84)">
		%s
	</g>

</svg>
""" % content
