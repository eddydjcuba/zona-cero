"""Run blender -b -P art/fieldkit.py -- PATH_TO_POLY_HAVEN_GLTF_FOLDERS.
Each local 1k glTF file lives in a folder of the same name. See PC/licencias.
"""
import bpy, sys
from mathutils import Vector, Matrix
from pathlib import Path
src = Path(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
names = {
 'concrete_road_barrier':'bollard','wooden_military_crate':'locker',
 'wooden_crate_01':'box','old_tyre':'tyre','metal_jerrycan_green':'fuel',
 'barrel_03':'drum','trashbag':'bag','rock_moss_set_01':'stone',
 'tree_stump_02':'stump','dead_tree_trunk':'log','fern_02':'fern','nettle_plant':'nettle'
}
objects = []
for key, name in names.items():
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.import_scene.gltf(filepath=str(src/key/(key+'.gltf')))
    pieces = sorted([o for o in bpy.context.selected_objects if o.type=='MESH'],key=lambda ob:ob.name)
    bpy.ops.object.select_all(action='DESELECT')
    for o in pieces:
        o.select_set(True)
        o.data = o.data.copy()
        world = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = world
    if len(pieces)>1 and name not in ('stone','fern','nettle'):
        bpy.context.view_layer.objects.active=pieces[0]
        bpy.ops.object.join()
        pieces = [pieces[0]]
    for i,o in enumerate(pieces):
        o.name = name + (str(i) if len(pieces)>1 else '')
        o.data.name = 'field_' + o.name
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active=o
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        if name=='tyre':
            o.rotation_euler.x=1.570796326794897
            bpy.ops.object.transform_apply(location=False,rotation=True,scale=False)
        low=Vector([min(v[j] for v in o.bound_box) for j in range(3)])
        high=Vector([max(v[j] for v in o.bound_box) for j in range(3)])
        o.data.transform(Matrix.Translation((-0.5*(low.x+high.x),-0.5*(low.y+high.y),-low.z)))
        tris=sum(len(f.vertices)-2 for f in o.data.polygons)
        budget={'stone':8200,'log':11500,'stump':12000,'bollard':14500,'nettle':2900}.get(name,25000)
        if tris > budget*1.2:
            dec=o.modifiers.new('Silhouette','DECIMATE')
            dec.ratio=budget/tris
            bpy.ops.object.modifier_apply(modifier=dec.name)
        print("FIELD",o.name,tuple(round(v,3) for v in o.dimensions),tris)
        objects.append(o)
bpy.ops.object.select_all(action='DESELECT')
for o in objects:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(Path.cwd()/'models/field.glb'),use_selection=True,export_image_format='AUTO',export_yup=True)
for i,o in enumerate(objects):o.location=(i%5*4,i//5*4,0)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(Path.cwd()/'art/Field.blend'))
