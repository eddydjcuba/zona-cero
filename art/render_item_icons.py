"""Render the HUD and inventory atlas in Blender from the game meshes."""
from pathlib import Path
import math
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
MODELS = ["supplied/held_smg", "supplied/held_rifle", "supplied/held_shotgun",
          "drop_med", "drop_food", "drop_water", "drop_ammo", "drop_armor"]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 6
scene.cycles.max_bounces = 2
scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.resolution_x = 256 * len(MODELS)
scene.render.resolution_y = 256
scene.render.resolution_percentage = 100
scene.render.image_settings.color_mode = "RGBA"
scene.world = bpy.data.worlds.new("Studio")
scene.world.color = (.65,.7,.8)
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.view_settings.exposure = .6
bpy.ops.object.camera_add(location=(0,-12,0), rotation=(math.pi/2,0,0))
scene.camera = bpy.context.object
scene.camera.data.type = "ORTHO"
scene.camera.data.ortho_scale = len(MODELS)
for direction, energy in [((-.4,-1,1),3), ((.3,1,.65),4), ((1,-1,.2),1.1)]:
    bpy.ops.object.light_add(type="SUN")
    light = bpy.context.object
    light.rotation_euler = Vector(direction).to_track_quat('Z','Y').to_euler()
    light.data.energy = energy
    light.data.angle = .45

def rot(axis, degrees):
    return Matrix.Rotation(math.radians(degrees),4,axis)

for i, name in enumerate(MODELS):
    old = set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / "models" / (name + ".glb")))
    bpy.context.view_layer.update()
    meshes = [obj for obj in scene.objects if obj not in old and obj.type == "MESH"]
    rotation = (rot('Y',-21) @ rot('X',8) @ rot('Z',86) if i<3
                else rot('X',24) @ rot('Z',-18))
    transforms = {obj: rotation @ obj.matrix_world for obj in meshes}
    points = [matrix @ v.co for obj,matrix in transforms.items() for v in obj.data.vertices]
    low, high = [Vector(fn(p[j] for p in points) for j in range(3)) for fn in (min,max)]
    scale = .92 / max(high.x-low.x,high.z-low.z)
    center = Vector((i-(len(MODELS)-1)/2,0,0))
    fit = Matrix.Translation(center) @ Matrix.Scale(scale,4) @ Matrix.Translation(-(low+high)/2)
    for obj,matrix in transforms.items():
        obj.parent = None
        obj.matrix_world = fit @ matrix
scene.render.filepath = str(ROOT / "public/icons/belt.png")
bpy.ops.render.render(write_still=True)
