extends RefCounted
## WeaponR is the authored attachment of the right hand. The model origin is
## the centre of the pistol grip, with +Z along the barrel in every asset.
const REST = {"pistol":"Pistol idle (low ready)", "long":"Rifle idle (low ready)"}
const AIM = {"pistol":"Pistol aim", "long":"Rifle aim idle"}
const LEFT_PALM := Vector3(.017, .085, -.012)
const GRIP_ANGLE = {"pistol":-41.0, "long":-62.0}
const KICK = {"pistol":Vector2(.022, 4.0), "rifle":Vector2(.035, 5.5), "shotgun":Vector2(.060, 8.5)}
const STOCK = {"rifle":Vector2(.30, .080), "shotgun":Vector2(.27, .115)}
static var reload_frames: Array[Dictionary] = []
static var poses: Dictionary = {}
static var right_in_grip: Dictionary = {}
static var left_in_grip: Dictionary = {}

var skeleton: Skeleton3D
var socket := -1
var right := -1
var left := -1
var bones: Array[int] = []
var arm_bones: Array[int] = []
var original: Dictionary = {}
var chains: Dictionary = {}

func setup(rig: Skeleton3D, player: AnimationPlayer) -> void:
	skeleton = rig
	socket = rig.find_bone("WeaponR")
	right = rig.find_bone("wrist.R")
	left = rig.find_bone("wrist.L")
	for side in ["R", "L"]:
		chains[side] = [rig.find_bone("upperarm01." + side), rig.find_bone("lowerarm01." + side), rig.find_bone("wrist." + side)]
		for name in ["clavicle", "shoulder01", "upperarm01", "upperarm02", "lowerarm01", "lowerarm02", "wrist"]:
			arm_bones.append(rig.find_bone(name + "." + side))
	arm_bones.append(socket)
	for i in rig.get_bone_count():
		if i in arm_bones or rig.get_bone_name(i).begins_with("finger") or rig.get_bone_name(i).begins_with("metacarpal"):
			bones.append(i)
	if not poses.is_empty(): return
	# Sample the same supplied clips for all instances of this rig. The arms
	# use these poses independently of the eight-direction lower-body gait.
	for style in ["pistol", "long"]:
		for clip in [REST[style], AIM[style]]:
			player.play(clip, 0.0)
			player.seek(player.get_animation(clip).length * .2, true)
			var frame := {}
			for bone in bones:
				frame[bone] = rig.get_bone_pose_rotation(bone)
			poses[clip] = frame
			if clip == AIM[style]:
				var handle := grip_transform(style)
				right_in_grip[style] = handle.affine_inverse() * rig.get_bone_global_pose(right)
				left_in_grip[style] = handle.basis.inverse() * rig.get_bone_global_pose(left).basis
	# Sample the Blender-exported upper body independently of leg movement.
	var reload_clip := player.get_animation("Rifle reload")
	player.play("Rifle reload",0.0)
	for i in 49:
		player.seek(reload_clip.length * i / 48.0,true)
		var frame := {}
		for bone in bones:
			frame[bone] = rig.get_bone_pose_rotation(bone)
		reload_frames.append(frame)
	player.stop()

func style_for(gun: String) -> String:
	return "pistol" if gun == "pistol" else "long"

func grip_transform(style: String) -> Transform3D:
	var attachment := skeleton.get_bone_global_pose(socket)
	attachment.basis = attachment.basis.orthonormalized() * Basis(Vector3.RIGHT, deg_to_rad(GRIP_ANGLE[style]))
	return attachment

func restore() -> void:
	for bone in original:
		skeleton.set_bone_pose_rotation(bone, original[bone])
	original.clear()

func _set_rotation(bone: int, rotation: Quaternion) -> void:
	if not original.has(bone): original[bone] = skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, rotation)

func _set_global_basis(bone: int, basis: Basis) -> void:
	var parent := skeleton.get_bone_parent(bone)
	var local := skeleton.get_bone_global_pose(parent).basis.inverse() * basis if parent >= 0 else basis
	_set_rotation(bone, local.orthonormalized().get_rotation_quaternion())

func _solve_arm(side: String, target: Transform3D) -> void:
	var chain: Array = chains[side]
	var shoulder := skeleton.get_bone_global_pose(chain[0])
	var elbow := skeleton.get_bone_global_pose(chain[1])
	var wrist := skeleton.get_bone_global_pose(chain[2])
	var upper := shoulder.origin.distance_to(elbow.origin)
	var lower := elbow.origin.distance_to(wrist.origin)
	var toward := target.origin - shoulder.origin
	if toward.length_squared() < .00001: return
	var axis := toward.normalized()
	var distance := clampf(toward.length(), absf(upper - lower) + .002, upper + lower - .003)
	var bend := elbow.origin - shoulder.origin
	bend -= axis * bend.dot(axis)
	if bend.length_squared() < .00001:
		bend = Vector3(1.0 if side == "L" else -1.0, -.7, 0.0)
		bend -= axis * bend.dot(axis)
	bend = bend.normalized()
	var reach := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
	var elbow_target := shoulder.origin + axis * reach + bend * sqrt(maxf(0.0, upper * upper - reach * reach))
	var upper_rotation := Quaternion((elbow.origin - shoulder.origin).normalized(), (elbow_target - shoulder.origin).normalized())
	_set_global_basis(chain[0], Basis(upper_rotation) * shoulder.basis)
	elbow = skeleton.get_bone_global_pose(chain[1])
	wrist = skeleton.get_bone_global_pose(chain[2])
	var endpoint := shoulder.origin + axis * distance
	var lower_rotation := Quaternion((wrist.origin - elbow.origin).normalized(), (endpoint - elbow.origin).normalized())
	_set_global_basis(chain[1], Basis(lower_rotation) * elbow.basis)
	_set_global_basis(chain[2], target.basis)

func _reach_correction(side: String, target: Vector3) -> Vector3:
	var chain: Array = chains[side]
	var shoulder := skeleton.get_bone_global_pose(chain[0]).origin
	var elbow := skeleton.get_bone_global_pose(chain[1]).origin
	var wrist := skeleton.get_bone_global_pose(chain[2]).origin
	var maximum := shoulder.distance_to(elbow) + elbow.distance_to(wrist) - .012
	var direction := target - shoulder
	return direction.limit_length(maximum) - direction

func _raise_prone(aim_weight: float) -> void:
	# With the weapon supported on the forearms, lift the chest and head
	# without lifting the pelvis or the legs from the prone animation.
	for row in [["spine05", -.15 - .07 * aim_weight], ["neck01", -.24 - .15 * aim_weight]]:
		var bone := skeleton.find_bone(row[0])
		var basis := skeleton.get_bone_global_pose(bone).basis
		_set_global_basis(bone, Basis(Vector3.RIGHT, row[1]) * basis)

func apply(gun: String, aim_weight: float, aim_dir: Vector3, support: Vector3, kick: float, prone: bool, lean: float, reload_phase := 0.0) -> void:
	var reload_weight := smoothstep(0.0,.14,reload_phase) * (1.0-smoothstep(.85,1.,reload_phase))
	var style := style_for(gun)
	var rest: Dictionary = poses[REST[style]]
	var aiming: Dictionary = poses[AIM[style]]
	for bone in bones if prone else arm_bones:
		# In prone keep shoulders and elbows in the ground-level authored pose;
		# IK takes the hands to the grips. The fist still uses the weapon pose.
		if prone and bone in arm_bones: continue
		var rotation: Quaternion = rest[bone].slerp(aiming[bone], aim_weight)
		_set_rotation(bone, rotation)
	if prone:
		_set_rotation(socket, aiming[socket])
		_raise_prone(aim_weight)
	elif kick > .001:
		# The upper body absorbs part of the impulse while the gait continues.
		var spine := skeleton.find_bone("spine05")
		var recoil_amount: Vector2 = KICK[gun]
		_set_global_basis(spine, Basis(Vector3.RIGHT, -deg_to_rad(recoil_amount.y * .23) * kick) * skeleton.get_bone_global_pose(spine).basis)
	if reload_weight > 0.0:
		var sample := reload_phase * (reload_frames.size()-1)
		var index := mini(floori(sample),reload_frames.size()-2)
		for bone in bones:
			if bone in arm_bones: continue
			var rotation: Quaternion = reload_frames[index][bone].slerp(reload_frames[index+1][bone],sample-index)
			_set_rotation(bone,skeleton.get_bone_pose_rotation(bone).slerp(rotation,reload_weight))
	var initial := grip_transform(style)
	var left_basis := initial.basis.inverse() * skeleton.get_bone_global_pose(left).basis if not prone else left_in_grip[style] as Basis
	var desired := initial
	var forward := aim_dir.normalized()
	var side := Vector3.UP.cross(forward).normalized()
	var upright := Basis(side, forward.cross(side).normalized(), forward) * Basis(Vector3.BACK, lean * .12)
	desired.basis = upright if prone else initial.basis.slerp(upright, aim_weight)
	if gun in STOCK:
		# Seat the butt against the actual shoulder. Different stock lengths
		# require different grip positions even when the same rig is used.
		var stock: Vector2 = STOCK[gun]
		var shoulder := skeleton.get_bone_global_pose(chains.R[0]).origin
		var aimed_origin := shoulder + upright.z * (stock.x + .055) + upright.x * .025 + upright.y * ((.018 if prone else .060) - stock.y)
		var rest_origin := initial.origin + initial.basis.z * .045 - initial.basis.x * .018 + Vector3.UP * .025
		desired.origin = aimed_origin if prone else rest_origin.lerp(aimed_origin, aim_weight)
	elif prone:
		desired.origin = Vector3(-.07, .17, .66)
	else:
		desired.origin += Vector3.UP * .075 * aim_weight
	if reload_weight > 0:
		var lift := .08 if prone else .19
		desired.origin += Vector3.UP * lift * reload_weight
		var tilt := -.18 if prone else -.64
		desired.basis *= Basis(Vector3.RIGHT,tilt*reload_weight) * Basis(Vector3.BACK,.52*reload_weight)
	var recoil: Vector2 = KICK[gun]
	desired.origin -= desired.basis.z * recoil.x * kick
	desired.basis *= Basis(Vector3.RIGHT, -deg_to_rad(recoil.y) * kick)
	var support_point := support + (Vector3(.023, -.01, -.01) if gun == "pistol" else Vector3.ZERO)
	var support_basis := desired.basis * left_basis
	var support_wrist := desired * support_point - support_basis * LEFT_PALM
	# Keep both hands within the character's reach, even with a longer stock.
	desired.origin += _reach_correction("L", support_wrist)
	desired.origin += _reach_correction("R", (desired * (right_in_grip[style] as Transform3D)).origin)
	# Moving the socket alone would detach the gun. Reposition the actual
	# right wrist first, then read WeaponR again as the final rigid grip.
	_solve_arm("R", desired * (right_in_grip[style] as Transform3D))
	var actual := grip_transform(style)
	support_basis = actual.basis * left_basis
	support_wrist = actual * support_point - support_basis * LEFT_PALM
	if reload_weight > 0:
		var mag := Vector3(.035,-.07,.01 if gun=="pistol" else .105)
		var belt := smoothstep(.21,.40,reload_phase)*(1.-smoothstep(.45,.65,reload_phase))
		var reach := actual * mag
		reach += (side*.16 - forward*.11 - Vector3.UP*(.10 if prone else .29))*belt
		support_wrist = support_wrist.lerp(reach-support_basis*LEFT_PALM,reload_weight)
	_solve_arm("L", Transform3D(support_basis, support_wrist))
