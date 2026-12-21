"""Create the editable high detail survivor scene from four CC0 rigged GLBs.

blender -b -P art/hd_sources.py -- INPUT_FOLDER
Expected names are hiker.glb, pilot.glb, jeans.glb, jungle.glb.
"""
import bpy
import sys
from pathlib import Path

source = Path(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
for index, (person, filename) in enumerate([
    ("Bruno", "hiker.glb"),
    ("Ines", "pilot.glb"),
    ("Dario", "jeans.glb"),
    ("Vera", "jungle.glb"),
]):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(source / filename))
    members = set(bpy.data.objects) - before
    group = bpy.data.collections.new(person)
    bpy.context.scene.collection.children.link(group)
    for obj in members:
        for collection in list(obj.users_collection):
            collection.objects.unlink(obj)
        group.objects.link(obj)
        if obj.parent is None:
            obj.location.x += (index - 1.5) * 1.12
    print(person, len(members), "objects")
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(Path.cwd() / "art" / "SurvivorsHD.blend"))
