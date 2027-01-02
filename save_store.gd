extends RefCounted
## Un solo escritor por mundo. Cada confirmación es un corte completo.
## La marca se publica después de cerrar y releer el contenido desde disco.
const Sim = preload("res://sim.gd")
const FORMAT := 2
const CATALOG := 1
const MAX_BYTES := 128 * 1024 * 1024
const MAX_CHARACTERS := Sim.MAX_CHARACTERS
const MAX_GENERATION := 999999999999
var directory := ""
var generation := 0
var error := ""
var validator
var _previous := 0


func _fail(reason: String) -> bool:
	error = reason
	return false


func _name(number: int) -> String:
	return directory.path_join("zc-%012d" % number)


func _read_file(path: String, maximum: int) -> PackedByteArray:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return PackedByteArray()
	var length := file.get_length()
	if length < 1 or length > maximum:
		return PackedByteArray()
	var bytes := file.get_buffer(length)
	file.close()
	return bytes if bytes.size()==length else PackedByteArray()


func _decode(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty():
		return {}
	var value: Variant = bytes_to_var(bytes)
	return value if value is Dictionary else {}


func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish()


func _valid(cut: Dictionary, number: int) -> bool:
	for field in ["generation","format","catalog","protocol"]:
		if not cut.get(field) is int:
			return _fail("Falta una versión del guardado.")
	if cut.size()!=8 or cut.format not in [1,FORMAT] or cut.generation!=number or cut.catalog!=CATALOG:
		return _fail("Versión o generación de datos incompatible.")
	if cut.protocol != (5 if cut.format==1 else 6) or cut.get("mode") != "survival" or cut.get("world_id") != "arena":
		return _fail("La partida no corresponde a este servidor.")
	if not cut.get("world") is Dictionary or not cut.get("characters") is Dictionary:
		return _fail("Faltan componentes del guardado.")
	for character in cut.characters.values():
		if not character is Dictionary or character.has("bag_rev")!=(cut.format==FORMAT):
			return _fail("Versión de inventario incompatible con el corte.")
	if not validator.validate_cut(cut.world,cut.characters):
		return _fail("Corte rechazado. " + validator.load_error)
	return true


func _read_cut(number: int) -> Dictionary:
	var base := _name(number)
	var bytes := _read_file(base+".cut",MAX_BYTES)
	var seal := _read_file(base+".commit",32)
	if bytes.is_empty() or seal.size()!=32 or seal!=_digest(bytes):
		_fail("La generación %d está incompleta o dañada. Se conserva la anterior." % number)
		return {}
	var cut := _decode(bytes)
	return cut if _valid(cut,number) else {}


func read_latest() -> Dictionary:
	return _read_cut(generation) if generation else {}


func open(folder: String) -> Dictionary:
	if not validator:
		validator = Sim.new(0,0)
	directory = folder
	generation = 0
	_previous = 0
	error = ""
	var dir := DirAccess.open(folder)
	if not dir:
		_fail("No se puede leer el directorio del mundo.")
		return {}
	var numbers := {}
	var files := dir.get_files()
	for name in files:
		if not name.begins_with("zc-"):
			continue
		if name in ["zc-write.tmp","zc-seal.tmp"]:
			continue
		var number := name.get_basename().substr(3).to_int()
		if number < 1 or number > MAX_GENERATION or name.get_basename()!=_name(number).get_file() or name.get_extension() not in ["commit","cut"]:
			_fail("Nombre de generación no reconocido.")
			return {}
		numbers[number] = true
	if numbers.is_empty():
		return _import_legacy(files)
	var keys := numbers.keys()
	keys.sort()
	generation = keys.back()
	if keys.size()>1:
		_previous = keys[-2]
	# Caída tras renombrar el bloque, antes de publicar la marca ya verificada.
	# Solo terminar el lote si la marca temporal corresponde exactamente.
	var base := _name(generation)
	var seal := directory.path_join("zc-seal.tmp")
	if not FileAccess.file_exists(base+".commit") and FileAccess.file_exists(seal):
		var bytes := _read_file(base+".cut",MAX_BYTES)
		if not bytes.is_empty() and _read_file(seal,32)==_digest(bytes) and _valid(_decode(bytes),generation):
			if not _publish(seal,base+".commit"):
				return {}
	var cut := read_latest()
	if cut.is_empty() or cut.format==FORMAT:
		return cut
	# Migrar todas las fichas, incluidas las desconectadas, en un solo corte.
	var migrated := {}
	for key in cut.characters:
		var id: int = validator.add("Migración")
		var loaded: bool = validator.load_character(id,cut.characters[key])
		if loaded:
			migrated[key] = validator.save_character(id)
		validator.remove(id)
		if not loaded:
			_fail("No se pudo migrar el inventario.")
			return {}
	if not commit(cut.world,migrated):
		return {}
	return read_latest()


func _legacy_dict(path: String, limit: int) -> Dictionary:
	# FileAccess.store_var antepone el tamaño de la variante.
	var data := _read_file(path,limit)
	if data.size()<8 or data.decode_u32(0)!=data.size()-4:
		return {}
	return _decode(data.slice(4))


func _import_legacy(files: PackedStringArray) -> Dictionary:
	var keys := []
	for name in files:
		if name in ["zc-write.tmp","zc-seal.tmp","mapa.dat","mapa.dat.v1.bak"]:
			continue
		var key := name.get_basename()
		if name.get_extension()!="dat" or key.length()!=64 or not key.is_valid_hex_number() or key.to_lower()!=key or keys.size()>=MAX_CHARACTERS:
			_fail("Archivos desconocidos o demasiadas fichas en el directorio anterior.")
			return {}
		keys.append(key)
	if "mapa.dat" not in files:
		if not keys.is_empty() or "mapa.dat.v1.bak" in files:
			_fail("Falta el mapa anterior. No se crea una partida vacía.")
		return {}
	var path := directory.path_join("mapa.dat")
	var world := _legacy_dict(path,MAX_BYTES)
	if not validator.load_world(world):
		_fail("No se puede migrar el mundo. " + validator.load_error)
		return {}
	if world.version == 1:
		var backup := path+".v1.bak"
		if not FileAccess.file_exists(backup) and DirAccess.copy_absolute(path,backup)!=OK:
			_fail("No se pudo conservar el mapa v1.")
			return {}
		var fingerprint := FileAccess.get_sha256(path)
		if fingerprint.is_empty() or fingerprint!=FileAccess.get_sha256(backup):
			_fail("La copia anterior no coincide con el mapa v1.")
			return {}
	var characters := {}
	for key in keys:
		var record := _legacy_dict(directory.path_join(key+".dat"),1024*1024)
		if record.get("v")!=1 or not record.get("character") is Dictionary:
			_fail("Ficha de versión desconocida o incompleta.")
			return {}
		var id: int = validator.add("Migración")
		var loaded: bool = validator.load_character(id,record.character)
		if loaded:
			characters[key] = validator.save_character(id)
		validator.remove(id)
		if not loaded:
			_fail("Ficha anterior inválida.")
			return {}
	var normalized: Dictionary = validator.save_world()
	if not commit(normalized,characters):
		return {}
	return read_latest()


func _write(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		return _fail("No se pudo abrir el archivo temporal.")
	file.store_buffer(bytes)
	file.flush()
	var ok := file.get_error()==OK and file.get_length()==bytes.size()
	file.close()
	if not ok:
		return _fail("Escritura incompleta. Comprueba el espacio disponible.")
	return true


func _publish(temp: String, path: String) -> bool:
	if FileAccess.file_exists(path) or DirAccess.rename_absolute(temp,path)!=OK:
		return _fail("No se pudo publicar la generación.")
	return true


func commit(world: Dictionary, characters: Dictionary) -> bool:
	if not error.is_empty():
		return false
	var number := generation+1
	if number>MAX_GENERATION:
		return _fail("Se agotó la numeración de generaciones.")
	var cut := {"format":FORMAT,"catalog":CATALOG,"protocol":6,"world_id":"arena","mode":"survival",
		"generation":number,"world":world,"characters":characters}
	if not _valid(cut,number):
		return false
	var bytes := var_to_bytes(cut)
	if bytes.is_empty() or bytes.size()>MAX_BYTES:
		return _fail("La partida supera el límite de almacenamiento.")
	var temp := directory.path_join("zc-write.tmp")
	var seal := directory.path_join("zc-seal.tmp")
	var base := _name(number)
	var digest := _digest(bytes)
	if not _write(temp,bytes) or not _write(seal,digest):
		return false
	if not _publish(temp,base+".cut") or not _publish(seal,base+".commit"):
		return false
	# Comparar con los bytes del corte validado evita reconstruir cada ficha
	# por segunda vez. Al abrir de nuevo se verifica también la estructura.
	if _read_file(base+".cut",MAX_BYTES)!=bytes or _read_file(base+".commit",32)!=digest:
		return _fail("La generación publicada no coincide con el guardado.")
	var obsolete := _previous
	_previous = generation
	generation = number
	if obsolete>0:
		# Solo borrar la generación propia que ya tiene dos sucesoras completas.
		for ext in [".commit",".cut"]:
			var path: String = _name(obsolete)+ext
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK:
				push_warning("No se pudo retirar una generación antigua.")
	return true
