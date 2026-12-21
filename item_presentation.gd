extends RefCounted
## Client-only art bindings. The authoritative simulation does not preload this file.
const ITEMS = {
	"ammo":{"ground_model":"res://models/drop_ammo.glb","held_model":"","scale":1.0,"icon":-1,"color":"e8d48a","sound":"loot"},
	"armor":{"ground_model":"res://models/drop_armor.glb","held_model":"","scale":1.0,"icon":-1,"color":"89aed1","sound":"loot"},
	"food":{"ground_model":"res://models/drop_food.glb","held_model":"","scale":1.0,"icon":4,"color":"a8d46d","sound":"loot"},
	"med":{"ground_model":"res://models/drop_med.glb","held_model":"","scale":1.0,"icon":3,"color":"eb4639","sound":"loot"},
	"pistol":{"ground_model":"","held_model":"res://models/held_pistol.glb","scale":1.0,"icon":0,"color":"ffa637","sound":"loot","fire_sound":"pistol"},
	"rifle":{"ground_model":"res://models/drop_rifle.glb","held_model":"res://models/held_rifle.glb","scale":1.0,"icon":1,"color":"ffa637","sound":"loot","fire_sound":"rifle"},
	"shotgun":{"ground_model":"res://models/drop_shotgun.glb","held_model":"res://models/held_shotgun.glb","scale":1.0,"icon":2,"color":"ffa637","sound":"loot","fire_sound":"shotgun"},
	"water":{"ground_model":"res://models/drop_water.glb","held_model":"","scale":1.0,"icon":5,"color":"56c9f9","sound":"loot"},
}
const ICON_COUNT=6 # Cells in public/icons/belt.png.

static func item(def_id:String)->Dictionary:
	return ITEMS.get(def_id,{}).duplicate(true)

static func validate(entries:Array,bindings:Dictionary,check_files:bool=true)->Array[String]:
	var errors:Array[String]=[]
	for rule in entries:
		if not rule is Dictionary or not rule.get("def_id") is String:continue
		var id:String=rule.def_id
		if not bindings.has(id):
			errors.append("presentación ausente: "+id)
			continue
		var art=bindings[id]
		if not art is Dictionary:
			errors.append("presentación inválida: "+id)
			continue
		if not art.get("scale") is float or art.scale<=0.0:errors.append("escala inválida: "+id)
		if not art.get("icon") is int or (id in ["pistol","rifle","shotgun","med","food","water"] and (art.icon<0 or art.icon>=ICON_COUNT)):
			errors.append("icono ausente: "+id)
		if not art.get("color") is String or not Color.html_is_valid(art.color):errors.append("color inválido: "+id)
		if not art.get("sound") is String or art.sound.is_empty():errors.append("sonido ausente: "+id)
		for key in ["ground_model","held_model"]:
			var required=(key=="ground_model" and rule.get("ground",false)) or (key=="held_model" and rule.get("family")=="weapon")
			var path=art.get(key,"")
			if required and (not path is String or path.is_empty() or (check_files and not ResourceLoader.exists(path))):
				errors.append("modelo ausente: "+id+"/"+key)
	return errors
