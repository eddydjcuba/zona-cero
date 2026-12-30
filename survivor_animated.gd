extends Node3D
## Presentation adapter for the supplied animated character. Game rules stay in sim.gd.
signal footfall(point: Vector3, running: bool)

const CHARACTER = preload("res://models/supplied/athletic_man.glb")
const PROPS = {
	"pistol": preload("res://models/supplied/held_smg.glb"),
	"rifle": preload("res://models/supplied/held_rifle.glb"),
	"shotgun": preload("res://models/supplied/held_shotgun.glb")
}
const WeaponPose = preload("res://weapon_pose.gd")

var visual: Node3D
var ground_shadow: MeshInstance3D
var appearance := 0
var online := false
var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _held: Node3D
var _weapon_pose: WeaponPose
var _support_local := Vector3.ZERO
var _muzzle_marker: Node3D
var _aim_weight := 0.0
var _aiming := false
var _pitch := 0.0
var _aim_local := Vector3.BACK
var _kick := 0.0
const Catalog = preload("res://item_catalog.gd")
var _reload_phase := 0.0
var _hold_weapon := true
var _weapon_prone := false
var _gun := ""
var _last := Vector2.ZERO
var _step_clock := 0.0
var _move_hold := 0.0
var _motion_speed := 0.0
var _motion_heading := 0.0
var _leg_yaw := 0.0
var _direction_sector := 0
var _gait := "idle"
var _clip := ""
var _reverse := false
var _pelvis_bones: Array[int] = []
var _pelvis_rotations: Array[Quaternion] = []
var _spine := -1
var _spine_base := Quaternion.IDENTITY
var _lean := 0.0
var _previous_stance := "standing"
var _prone_transition := 0.0
var _traverse_kind := ""
var _traverse_phase := 0.0
var _height_correction := 0.0
const TRAVERSE_CLIPS = {"jump":"Jump", "vault":"Vault over obstacle", "climb":"Climb up ledge", "drop":"Jump (in air)"}
const TRAVERSE_DURATION = preload("res://traversal.gd").DURATION

func setup(p: Dictionary, _local: bool) -> void:
	visual = CHARACTER.instantiate()
	add_child(visual)
	_animation = visual.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = visual.find_children("*", "Skeleton3D", true, false)[0]
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_weapon_pose = WeaponPose.new()
	_weapon_pose.setup(_skeleton, _animation)
	for bone_name in ["pelvis.L", "pelvis.R"]:
		var bone := _skeleton.find_bone(bone_name)
		if bone >= 0:
			_pelvis_bones.append(bone)
			_pelvis_rotations.append(_skeleton.get_bone_pose_rotation(bone))
	_motion_heading = float(p.get("angle", 0.0))
	_spine = _skeleton.find_bone("spine05")
	if _spine >= 0: _spine_base = _skeleton.get_bone_pose_rotation(_spine)
	_previous_stance = str(p.get("stance", "standing"))
	_last = Vector2(position.x, position.z)
	_equip(str(p.get("weapon", "")))
	pose(p, 0.0, 0.0, float(p.get("angle", 0.0)), 0.0)

func _equip(gun: String) -> void:
	_gun = gun
	_muzzle_marker = null
	_support_local = Vector3.ZERO
	if is_instance_valid(_held):
		_held.queue_free()
		_held = null
	if not PROPS.has(gun): return
	_held = PROPS[gun].instantiate()
	add_child(_held)
	var support := _held.find_child("Support", true, false) as Node3D
	_muzzle_marker = _held.find_child("Muzzle", true, false) as Node3D
	_support_local = _held.to_local(support.global_position) if is_instance_valid(support) else Vector3.ZERO
	_update_weapon()

func _process(_delta: float) -> void:
	_update_weapon()

func _restore_leg_pose() -> void:
	_weapon_pose.restore()
	for i in _pelvis_bones.size():
		_skeleton.set_bone_pose_rotation(_pelvis_bones[i], _pelvis_rotations[i])
	if _spine >= 0: _skeleton.set_bone_pose_rotation(_spine, _spine_base)

func _orient_legs() -> void:
	# Each leg branches separately from root, leaving the torso aimed.
	for i in _pelvis_bones.size():
		var bone := _pelvis_bones[i]
		var base := _skeleton.get_bone_pose_rotation(bone)
		_pelvis_rotations[i] = base
		var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.orthonormalized()
		var correction := parent.inverse() * Basis(Vector3.UP, _leg_yaw) * parent
		_skeleton.set_bone_pose_rotation(bone, correction.get_rotation_quaternion() * base)

func _orient_spine() -> void:
	if _spine < 0: return
	_spine_base = _skeleton.get_bone_pose_rotation(_spine)
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(_spine)).basis.orthonormalized()
	var correction := parent.inverse() * Basis(Vector3.BACK, _lean * .36) * parent
	_skeleton.set_bone_pose_rotation(_spine, correction.get_rotation_quaternion() * _spine_base)

func _correct_height() -> void:
	var root := _skeleton.find_bone("root")
	if root < 0: return
	visual.position.y = -maxf(0.0, _skeleton.get_bone_global_pose(root).origin.y - .85) * _height_correction

func _select_clip(armed: bool, crouched: bool, moving: bool) -> String:
	if crouched:
		return "Crouch walk (aiming)" if moving else ("Crouch aim idle" if armed else "Crouch idle")
	if not moving:
		if _gun == "pistol" and armed: return "Pistol aim" if _aiming else "Pistol idle (low ready)"
		return ("Rifle aim idle" if _aiming else "Rifle idle (low ready)") if armed else "Idle"
	if _gait == "sprint":
		if _gun == "pistol" and armed: return "Pistol sprint"
		return "Rifle sprint" if armed else "Run"
	if absi(_direction_sector) == 2:
		var side := "right" if _direction_sector > 0 else "left"
		if _gun == "pistol" and armed: return "Pistol strafe " + side
		return "Rifle strafe " + side + " (aiming)" if armed else "Strafe " + side
	if absi(_direction_sector) >= 3:
		return "Rifle walk back (aiming)" if armed else "Walk backwards"
	if _gait == "jog":
		if _gun == "pistol" and armed: return "Pistol run"
		return "Rifle run" if armed else "Run"
	if _gun == "pistol" and armed: return "Pistol walk"
	return "Rifle walk (aiming)" if armed else "Walk"

func _play_pose(clip: String, reverse: bool, rate: float, delta: float, moving: bool) -> void:
	_restore_leg_pose()
	if _clip != clip or _reverse != reverse or not _animation.is_playing():
		var phase := 0.0
		if moving and _animation.is_playing() and _animation.has_animation(_clip):
			var previous := _animation.get_animation(_clip)
			if previous.loop_mode != Animation.LOOP_NONE:
				phase = fposmod(_animation.current_animation_position / previous.length, 1.0)
		_animation.play(clip, .18, -1.0 if reverse else 1.0, reverse)
		if moving:
			_animation.seek(phase * _animation.get_animation(clip).length)
		_clip = clip
		_reverse = reverse
	_animation.speed_scale = rate
	_animation.advance(delta)
	_orient_legs()
	_orient_spine()
	_correct_height()
	if _hold_weapon and is_instance_valid(_held):
		_weapon_pose.apply(_gun, _aim_weight, _aim_local, _support_local, _kick, _weapon_prone, _lean, _reload_phase)
	_update_weapon()

func _traverse_pose(p: Dictionary, kind: String, delta: float) -> void:
	_hold_weapon = false
	var clip: String = TRAVERSE_CLIPS[kind]
	var target_phase := clampf(float(p.get("traverse_progress", 0.0)), 0.0, 1.0)
	if _traverse_kind != kind:
		_traverse_kind = kind
		_traverse_phase = target_phase
		_clip = clip
		_reverse = false
		_animation.play(clip, 0.0)
	else:
		_traverse_phase = minf(target_phase + .065, maxf(target_phase, _traverse_phase + delta / float(TRAVERSE_DURATION[kind])))
	_move_hold = 0.0
	_motion_speed = 0.0
	_leg_yaw = 0.0
	_lean = 0.0
	_prone_transition = 0.0
	_previous_stance = "standing"
	rotation.y = lerp_angle(rotation.y, PI * .5 - float(p.get("traverse_angle", 0.0)), 1.0 - exp(-delta * 26.0))
	_restore_leg_pose()
	_animation.speed_scale = 1.0
	_animation.seek(minf(.9999, _traverse_phase) * _animation.get_animation(clip).length, true)
	_orient_legs()
	_orient_spine()
	# The simulation provides elevation and horizontal travel. The imported
	# climb clip also raises the pelvis by almost two metres, so compensate it.
	_height_correction = 1.0 if kind in ["climb", "jump", "drop"] else 0.0
	_correct_height()
	if is_instance_valid(_held): _held.hide()
	_update_weapon()

func _prone_pose(prone: bool, moving: bool, delta: float, aim: float) -> void:
	_lean = 0.0
	_leg_yaw = 0.0
	_gait = "crawl" if prone and moving else "idle"
	var facing := _motion_heading if prone and moving else aim
	rotation.y = lerp_angle(rotation.y, PI * .5 - facing, 1.0 - exp(-delta * 16.0))
	_aim_local = global_transform.basis.inverse() * Vector3(cos(aim), _pitch, sin(aim))
	_weapon_prone = prone
	_hold_weapon = prone and _prone_transition <= 0.0 and not moving
	if _prone_transition > 0.0:
		_prone_transition = maxf(0.0, _prone_transition - delta)
		_play_pose("Get up (from front)", prone, 1.85, delta, false)
	elif prone:
		_play_pose("Prone crawl" if moving else "Prone idle", false, 1.32 if moving else 1.0, delta, moving)
	if is_instance_valid(_held): _held.visible = _hold_weapon

func _update_weapon() -> void:
	if not is_instance_valid(_held) or not is_instance_valid(_skeleton): return
	_held.global_transform = _skeleton.global_transform * _weapon_pose.grip_transform(_weapon_pose.style_for(_gun))

func shot_recoil() -> void:
	_kick = minf(1.65, _kick + 1.0)

func muzzle() -> Vector3:
	if is_instance_valid(_muzzle_marker): return _muzzle_marker.global_position
	return to_global(Vector3(0, 1.2, -.3))

func pose(p: Dictionary, delta: float, speed: float, aim: float, _flash: float) -> void:
	if not visible: return
	var gun = str(p.get("weapon", ""))
	if gun != _gun: _equip(gun)
	var remaining := float(p.get("reload",0.0))
	_reload_phase = 0.0
	if remaining > 0.0 and Catalog.WEAPONS.has(gun):
		_reload_phase = clampf(1.0-remaining/Catalog.WEAPONS[gun].reload,0.0,1.0)
	_aiming = bool(p.get("aiming", false)) and remaining <= 0.0
	_aim_weight = float(_aiming) if delta <= 0.0 else lerpf(_aim_weight, float(_aiming), 1.0 - exp(-delta * 13.0))
	_pitch = lerpf(_pitch,float(p.get("pitch",0.0)) if _aiming else 0.0,1.0-exp(-delta*20.0))
	_kick *= exp(-delta * 13.0)
	_aim_local = global_transform.basis.inverse() * Vector3(cos(aim), _pitch, sin(aim))
	var here := Vector2(position.x, position.z)
	var travel := here - _last
	var distance := travel.length()
	_last = here
	var traverse: String = str(p.get("traversal", ""))
	if TRAVERSE_CLIPS.has(traverse):
		_traverse_pose(p, traverse, delta)
		return
	if _traverse_kind != "":
		_traverse_kind = ""
		_height_correction = 1.0
		_move_hold = 0.0
	else:
		_height_correction = move_toward(_height_correction, 0.0, delta * 4.0)
	var observed_motion := speed > .25 and distance > .0004 and distance < maxf(.58, delta * 10.5) and delta > 0.0 and delta < .46
	if observed_motion:
		var starting := _move_hold <= 0.0
		_move_hold = .16
		_motion_heading = travel.angle() if starting else lerp_angle(_motion_heading, travel.angle(), 1.0 - exp(-delta * 18.0))
		_motion_speed = speed if starting else lerpf(_motion_speed, speed, 1.0 - exp(-delta * 12.0))
	else:
		_move_hold = maxf(0.0, _move_hold - delta)
	var moving := _move_hold > 0.0
	var stance := str(p.get("stance", "standing"))
	var prone := stance == "prone"
	if stance != _previous_stance and (prone or _previous_stance == "prone"):
		_prone_transition = _animation.get_animation("Get up (from front)").length / 1.85
	_previous_stance = stance
	if prone or _prone_transition > 0.0:
		_prone_pose(prone, moving, delta, aim)
		return
	_hold_weapon = not bool(p.get("infected", false))
	_weapon_prone = false
	if is_instance_valid(_held): _held.visible = _hold_weapon
	_lean = lerpf(_lean, float(p.get("lean", 0.0)), 1.0 - exp(-delta * 12.0))
	var crouched := stance == "crouched"
	if not moving:
		_gait = "idle"
		_motion_speed = 0.0
	elif crouched:
		_gait = "crouch"
	elif _motion_speed > (4.5 if _gait == "sprint" else 5.0):
		_gait = "sprint"
	elif _motion_speed > (2.0 if _gait == "jog" else 2.4):
		_gait = "jog"
	else:
		_gait = "walk"
	rotation.y = PI * .5 - aim if delta <= 0.0 else lerp_angle(rotation.y, PI * .5 - aim, 1.0 - exp(-delta * 22.0))
	_aim_local = global_transform.basis.inverse() * Vector3(cos(aim), _pitch, sin(aim))
	var relative := angle_difference(PI * .5 - rotation.y, _motion_heading)
	if not moving:
		_direction_sector = 0
	elif absf(angle_difference(_direction_sector * PI / 4.0, relative)) > PI / 8.0 + .07:
		_direction_sector = clampi(roundi(relative / (PI / 4.0)), -4, 4)
	var reference := 0.0
	var directional_cycle := crouched or _gait == "sprint"
	var reverse := directional_cycle and moving and absi(_direction_sector) >= 3
	if moving:
		if absi(_direction_sector) >= 3:
			reference = PI * signf(relative)
		elif absi(_direction_sector) == 2 and not directional_cycle:
			reference = PI * .5 * signf(relative)
	var yaw := -angle_difference(reference, relative) if moving else 0.0
	_leg_yaw = lerp_angle(_leg_yaw, yaw, 1.0 - exp(-maxf(delta, .001) * 14.0))
	var armed := gun in PROPS and not bool(p.get("infected", false))
	var clip := _select_clip(armed, crouched, moving)
	var rate := 1.0
	if moving:
		# Use continuous jogging at the game's 3.8 m/s pace. Short lateral,
		# backward and crouched steps have a separate cadence.
		var authored_speed := 1.23
		if crouched: authored_speed = 1.35
		elif _gait == "sprint": authored_speed = 3.86 if armed else 3.01
		elif absi(_direction_sector) == 2: authored_speed = 2.4
		elif absi(_direction_sector) >= 3: authored_speed = 2.1
		elif _gait == "jog": authored_speed = 3.01
		rate = clampf(_motion_speed / authored_speed, .7, 1.8)
	var running := moving and _gait == "sprint"
	_play_pose(clip, reverse, rate, maxf(delta, 0.0), moving)
	if moving:
		_step_clock += delta
		var period := _animation.get_animation(clip).length / (2.0 * rate)
		if _step_clock >= period:
			_step_clock = fmod(_step_clock, period)
			footfall.emit(global_position, running)
	else:
		_step_clock = 0.0
