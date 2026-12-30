"""Author the survivor crouch clip in Blender.

From the project root:
  blender -b -t 2 -P art/crouch_animation.py

The small skinned proxy keeps the shared 53-bone rig in the glTF animation.
It is an animation source, not a second visible character model.
"""
import bpy
from pathlib import Path
from math import radians
from mathutils import Vector

project = Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(project / "art" / "CrouchRig.blend"))
rig = bpy.data.objects["Rig_bruno"]
for obj in list(bpy.data.objects):
    if obj != rig:
        bpy.data.objects.remove(obj, do_unlink=True)
rig.location = (0, 0, 0)
rig.rotation_euler = (0, 0, 0)
rig.scale = (1, 1, 1)
rig.animation_data_clear()
for bone in rig.pose.bones:
    bone.matrix_basis.identity()

# A hidden proxy is enough for Blender's glTF exporter to retain the skeleton.
mesh = bpy.data.meshes.new("Crouch_proxy")
mesh.from_pydata([(0, 0, .87), (.003, 0, .87), (0, .003, .87)], [], [(0, 1, 2)])
proxy = bpy.data.objects.new("Crouch_proxy", mesh)
bpy.context.collection.objects.link(proxy)
group = proxy.vertex_groups.new(name="pelvis")
group.add([0, 1, 2], 1.0, "REPLACE")
mod = proxy.modifiers.new("Skin", "ARMATURE")
mod.object = rig
proxy.parent = rig

# Author the asymmetrical idle kneel in Blender. Godot blends these forward
# foot offsets out as soon as the survivor starts walking.
markers = []
for name, forward in (("KneelFront", .18), ("KneelRear", -.22)):
    marker = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(marker)
    marker.empty_display_type = "ARROWS"
    marker.location = (0, -forward, 0)
    markers.append(marker)

scene = bpy.context.scene
scene.render.fps = 30
scene.frame_start = 1
scene.frame_end = 13
pelvis = rig.pose.bones["pelvis"]
spine = rig.pose.bones["spine_03"]
spine.rotation_mode = "XYZ"
for frame, drop, pitch in ((1, 0.0, 0.0), (4, .08, 5),
                           (9, .28, 12), (13, .36, 18)):
    scene.frame_set(frame)
    # Pose location is in bone space; move the hips vertically in world space.
    pelvis.location = pelvis.bone.matrix_local.to_3x3().inverted() @ Vector((0, 0, -drop))
    pelvis.keyframe_insert(data_path="location", frame=frame, group="Crouch")
    spine.rotation_euler = (radians(pitch), 0, 0)
    spine.keyframe_insert(data_path="rotation_euler", frame=frame, group="Crouch")

action = rig.animation_data.action
action.name = "Crouch"
scene.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
proxy.select_set(True)
for marker in markers:
    marker.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=str(project / "models" / "crouch_animation.glb"),
                          use_selection=True, export_format="GLB", export_animations=True,
                          export_morph=False, export_skins=True, export_yup=True,
                          export_def_bones=False, export_nla_strips=False)
bpy.ops.wm.save_as_mainfile(filepath=str(project / "art" / "Crouch.blend"))
print("EXPORTED CROUCH", len(rig.data.bones), flush=True)
