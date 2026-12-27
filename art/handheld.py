"""Extract single handheld items from the existing paired supplies using Blender."""
import bpy,bmesh
from pathlib import Path
from mathutils import Vector
for item,x,y,z,scale in [('food',-.124,.04,.18,.36),('water',-.113,.031,.22,.35)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(Path.cwd()/'models'/('drop_'+item+'.glb')))
    obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    todo=set(bm.verts)
    discard=[]
    while todo:
        group={todo.pop()}
        queue=list(group)
        while queue:
            v=queue.pop()
            for e in v.link_edges:
                u=e.other_vert(v)
                if u in todo:
                    todo.remove(u)
                    queue.append(u)
                    group.add(u)
        if sum(v.co.x for v in group)>0:discard.extend(group)
    bmesh.ops.delete(bm,geom=discard,context='VERTS')
    for v in bm.verts:v.co=(v.co-Vector((x,y,z)))*scale
    bm.to_mesh(obj.data)
    bm.free()
    obj.name='held_'+item
    bpy.ops.export_scene.gltf(filepath=str(Path.cwd()/'models'/(obj.name+'.glb')),export_format='GLB')
