extends RefCounted
## Translatable labels; no item rules or resources live here.
const NAMES = {
	"ammo":"Munición", "armor":"Chaleco", "food":"Comida", "med":"Botiquín",
	"pistol":"Pistola", "rifle":"Fusil", "shotgun":"Escopeta", "water":"Agua",
}

static func upper(def_id:String)->String:
	return String(NAMES.get(def_id,"")).to_upper()
