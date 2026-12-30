"""Create a local Blender handoff scene. Run: blender -b -P art/create_actor_workbench.py"""
import bpy
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = Path("G:/JuegoMiniDayz/modelos/AthleticMan_Ajuste_v2.blend")
ACTOR = ROOT / "models/supplied/athletic_man.glb"
WEAPONS = {
    "01_SUBFUSIL": ROOT / "models/supplied/held_smg.glb",
    "02_RIFLE": ROOT / "models/supplied/held_rifle.glb",
    "03_ESCOPETA": ROOT / "models/supplied/held_shotgun.glb",
}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(ACTOR))
for collection in list(bpy.data.collections):
    if collection.name == "glTF_not_exported":
        for obj in list(collection.objects): bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.collections.remove(collection)
armature = next(obj for obj in bpy.data.objects if obj.type == "ARMATURE")
armature.show_in_front = True
armature.data.display_type = 'STICK'
for track in armature.animation_data.nla_tracks:
    track.mute = True
clip = bpy.data.actions.get("Pistol idle (low ready)-loop")
if clip is None:
    raise RuntimeError("Missing Pistol idle reference pose")
armature.animation_data.action = clip
bpy.context.scene.frame_end = 60
bpy.context.scene.frame_set(1)
right_hand = armature.matrix_world @ armature.pose.bones["wrist.R"].matrix.translation

for name, path in WEAPONS.items():
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    new_objects = set(bpy.data.objects) - before
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    for obj in new_objects:
        for old in list(obj.users_collection): old.objects.unlink(obj)
        collection.objects.link(obj)
    for obj in new_objects:
        if obj.parent is not None: continue
        obj.location = right_hand
        world = obj.matrix_world.copy()
        obj.parent = armature
        obj.parent_type = 'BONE'
        obj.parent_bone = "wrist.R"
        obj.matrix_world = world
    if name != "01_SUBFUSIL":
        collection.hide_viewport = True
        collection.hide_render = True

for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.region_3d.view_distance = 3.3
        area.spaces.active.region_3d.view_location = (0, 0, .9)
        area.spaces.active.shading.type = 'MATERIAL'

bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT))
print("WORKBENCH", OUTPUT)
