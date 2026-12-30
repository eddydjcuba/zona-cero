extends SceneTree
## Godot --headless --path . --script tests/animated_locomotion_test.gd
const Survivor = preload("res://survivor_animated.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var actor = Survivor.new()
	root.add_child(actor)
	var state = {"weapon": "rifle", "stance": "standing", "angle": 0.0}
	actor.setup(state, true)
	var root_bone: int = actor._skeleton.find_bone("root")
	check(root_bone >= 0, "El esqueleto tiene hueso raiz")
	for clip in ["Walk", "Run", "Walk backwards", "Strafe left", "Strafe right", "Crouch walk (aiming)", "Pistol walk", "Pistol run", "Pistol sprint", "Pistol strafe left", "Pistol strafe right", "Rifle walk (aiming)", "Rifle run", "Rifle sprint", "Rifle walk back (aiming)", "Rifle strafe left (aiming)", "Rifle strafe right (aiming)"]:
		actor._animation.play(clip, 0.0)
		actor._animation.seek(0.0, true)
		var start: Vector3 = actor._skeleton.get_bone_global_pose(root_bone).origin
		actor._animation.seek(actor._animation.get_animation(clip).length * .8, true)
		var end: Vector3 = actor._skeleton.get_bone_global_pose(root_bone).origin
		check(Vector2(start.x, start.z).distance_to(Vector2(end.x, end.z)) < .025, clip + " sin desplazamiento doble")
	actor.free()
	for gun in ["rifle", "pistol", ""]:
		for gait in ["walk", "jog", "sprint", "crouch"]:
			var speed: float = {"walk": 1.6, "jog": 3.8, "sprint": 6.3, "crouch": 2.0}[gait]
			state = {"weapon": gun, "stance": "crouched" if gait == "crouch" else "standing", "angle": 0.0}
			actor = Survivor.new()
			root.add_child(actor)
			actor.setup(state, true)
			# WASD and their diagonals span these eight angles after the camera transform.
			for dir in range(8):
				var heading := dir * PI / 4.0
				var direction := Vector2.from_angle(heading)
				for frame in 15:
					actor.position += Vector3(direction.x, 0.0, direction.y) * speed / 30.0
					actor.pose(state, 1.0 / 30.0, speed, 0.0, 0.0)
				var expected := dir if dir <= 4 else dir - 8
				check(absi(actor._direction_sector) == 4 if dir == 4 else actor._direction_sector == expected, "%s %s sector %s" % [gun, gait, dir])
				check(actor._gait == gait and actor._animation.speed_scale <= 1.8, "%s %s cadencia estable %s" % [gun, gait, dir])
				check(absf(angle_difference(actor.rotation.y, PI * .5)) < .01, "Torso hacia el objetivo")
				if gait == "crouch" or gait == "sprint":
					check(actor._reverse == (absi(expected) >= 3), "Ciclo invertido cuando retrocede")
				elif absi(expected) == 2:
					check(actor._clip.contains("strafe") or actor._clip.contains("Strafe"), "Paso lateral real")
				elif absi(expected) >= 3:
					check(actor._clip.to_lower().contains("back"), "Paso hacia atrás real")
				if absi(expected) == 1 or absi(expected) == 3:
					check(absf(actor._leg_yaw) > .65 and absf(actor._leg_yaw) < .92, "Pelvis orientada en diagonal")
				var animation: String = actor._clip
				actor.pose(state, 1.0 / 30.0, 0.0, 0.0, 0.0)
				check(actor._clip == animation, "Una pausa de red conserva el ciclo")
			for frame in 9:
				actor.pose(state, 1.0 / 30.0, 0.0, 0.0, 0.0)
			check(actor._gait == "idle" and absf(actor._leg_yaw) < .1, "Reposo después de parar")
			actor.free()
	print("Locomocion animada: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
