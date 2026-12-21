extends SceneTree
## Godot 4.6.3 --headless --path . --script tests/crouch_asset_test.gd

var failed := 0
var checks := 0

func _check(ok: bool, label: String):
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func _initialize():
	call_deferred("_run")

func _run():
	var clip = load("res://models/crouch_animation.glb").instantiate()
	root.add_child(clip)
	var front = clip.find_child("KneelFront", true, false)
	var rear = clip.find_child("KneelRear", true, false)
	_check(front != null and rear != null, "Blender clip defines kneel foot markers")
	if front and rear:
		_check(front.position.z > 0.15 and rear.position.z < -0.19,
			"Idle kneel uses opposite foot placements")
	var players = clip.find_children("*", "AnimationPlayer", true, false)
	var rigs = clip.find_children("*", "Skeleton3D", true, false)
	_check(players.size() == 1, "Blender clip has one AnimationPlayer")
	_check(rigs.size() == 1, "Blender clip has one skeleton")
	if players.is_empty() or rigs.is_empty():
		quit(1)
		return
	var player: AnimationPlayer = players[0]
	var rig: Skeleton3D = rigs[0]
	_check(player.has_animation("Crouch"), "Crouch action imported")
	_check(rig.get_bone_count() == 53, "Animation uses the character skeleton")
	if not player.has_animation("Crouch"):
		quit(1)
		return
	var pelvis = rig.find_bone("pelvis")
	var spine = rig.find_bone("spine_03")
	player.play("Crouch")
	player.seek(0.0, true)
	var high = rig.get_bone_global_pose(pelvis).origin.y
	var pitch = rig.get_bone_global_pose(spine).basis.get_euler().x
	player.pause()
	player.seek(player.get_animation("Crouch").length, true)
	_check(absf((high - rig.get_bone_global_pose(pelvis).origin.y) - 0.36) < 0.01,
		"Blender clip lowers hips by 36 cm")
	_check(rig.get_bone_global_pose(spine).basis.get_euler().x > pitch + 0.25,
		"Blender clip bends the chest")
	var actor_script = load("res://survivor.gd")
	for appearance in 4:
		var actor = actor_script.new()
		actor.appearance = appearance
		root.add_child(actor)
		var state = {"id":appearance+1,"bot":false,"infected":false,"angle":0.0,
			"armor":0,"weapon":"pistol","reload":0.0,"stance":"crouched"}
		actor.setup(state,true)
		for frame in 15:
			actor.position.x += 2.0/30.0
			actor.pose(state,1.0/30.0,2.0,0.0,0.0)
		_check(absf(actor._crouch_drop-0.36) < 0.01,
			"Blender clip drives appearance " + str(appearance))
		actor.free()
	print("Agacharse Blender: ", checks, " comprobaciones, ", failed, " fallos.")
	quit(1 if failed else 0)
