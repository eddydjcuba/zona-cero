extends SceneTree
## Godot --headless --path . --script tests/supplied_assets_test.gd
const Survivor = preload("res://survivor_animated.gd")
var checks := 0
var failures := 0

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var actor = Survivor.new()
	root.add_child(actor)
	var p = {"id": 1, "infected": false, "angle": 0.0, "weapon": "pistol", "armor": 0.0, "stance": "standing", "reload": 0.0}
	actor.setup(p, true)
	_check(actor._skeleton.get_bone_count() == 164, "Esqueleto nuevo cargado")
	_check(actor._held != null, "Subfusil equipado")
	_check(actor._animation.current_animation == "Pistol idle (low ready)", "Animación de arma en reposo")
	actor._animation.advance(.2)
	actor._update_weapon()
	var right_wrist = actor._skeleton.to_global(actor._skeleton.get_bone_global_pose(actor._skeleton.find_bone("wrist.R")).origin)
	_check(actor._held.global_position.distance_to(right_wrist) < .17, "Arma corta sigue la muñeca")
	p.stance = "crouched"
	actor.pose(p, .033, 0.0, 0.0, 0.0)
	_check(actor._animation.current_animation == "Crouch aim idle", "Agachado quieto y armado usa su animación")
	actor._animation.advance(.2)
	actor._update_weapon()
	right_wrist = actor._skeleton.to_global(actor._skeleton.get_bone_global_pose(actor._skeleton.find_bone("wrist.R")).origin)
	_check(actor._held.global_position.distance_to(right_wrist) < .17, "Arma sigue la mano al agacharse")
	actor.position.x = .066
	actor.pose(p, .033, 2.0, 0.0, 0.0)
	_check(actor._animation.current_animation == "Crouch walk (aiming)", "Agachado andando usa su animación")
	p.stance = "standing"
	p.weapon = "rifle"
	for i in 6:
		actor.pose(p, .033, 0.0, 0.0, 0.0)
	_check(actor._held != null and actor._gun == "rifle", "Cambio de arma reemplaza el modelo")
	_check(actor._animation.current_animation == "Rifle idle (low ready)", "Rifle quieto usa su animación")
	_check(actor.muzzle().is_finite(), "Salida de disparo válida")
	for path in ["res://models/supplied/held_rifle.glb", "res://models/supplied/held_shotgun.glb", "res://models/supplied/military_crate.glb"]:
		_check(ResourceLoader.exists(path), "Modelo disponible: " + path)
	print("Modelos nuevos: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
