"""Blender 4.5.3. Pass a directory containing the seven Grab3D source files."""
from pathlib import Path
import bpy, json, hashlib, sys, struct
from mathutils import Vector

src=Path(sys.argv[-1])
out=Path('models/fauna')
out.mkdir(parents=True,exist_ok=True)
roles={'vigilante':'soldier-rigged','saqueador':'mechanic-rigged','sanitario':'firefighter-rigged',
       'coraza':'werewolf-rigged','vocero':'horror-monster-light','rastrero':'dire-wolf-light','salobre':'crocodile-light'}

def rig(mesh,role):
    # Pivots in metres. Blender -Y is forward, Z up. Keep local axes aligned.
    data=bpy.data.armatures.new(role)
    obj=bpy.data.objects.new('Rig',data)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.mode_set(mode='EDIT')
    def joint(name,x,y,z,parent='Body'):
        b=data.edit_bones.new(name)
        b.head=(x,y,z)
        b.tail=(x,y+.08,z)
        if parent:b.parent=data.edit_bones[parent]
    upright=role=='vocero'
    wolf=role=='rastrero'
    joint('Body',0,0,1.03 if upright else (.79 if wolf else .25),None)
    if upright:
        joint('Chest',0,0,1.29)
        joint('Head',0,-.04,1.86,'Chest')
        for side,k in [('L',1),('R',-1)]:
            joint('Leg'+side,k*.14,0,1.06)
            joint('Knee'+side,k*.18,0,.54,'Leg'+side)
            joint('Arm'+side,k*.24,0,1.71,'Chest')
            joint('Claw'+side,k*.39,0,1.26,'Arm'+side)
    else:
        joint('Head',0,-.44 if wolf else -.76,.92 if wolf else .31)
        joint('Jaw',0,-.75 if wolf else -1.21,.77 if wolf else .22,'Head')
        joint('Tail',0,.6,.84 if wolf else .24)
        joint('Tip',0,.85 if wolf else 1.38,.69 if wolf else .16,'Tail')
        for side,k in [('L',1),('R',-1)]:
            for end,j in [('Front',-1),('Rear',1)]:
                joint(end+side,k*(.16 if wolf else .32),j*(.44 if wolf else .62),.68 if wolf else .24)
    bpy.ops.object.mode_set(mode='OBJECT')
    groups={b.name:mesh.vertex_groups.new(name=b.name) for b in data.bones}
    def ramp(v):return min(1.,max(0.,v))
    for v in mesh.data.vertices:
        x,y,z=v.co
        s='L' if x>0 else 'R'
        a=abs(x)
        weights={}
        if upright:
            arm=ramp((a-.24)/.105)*ramp((z-.6)/.17)*ramp((1.87-z)/.18)
            claw=ramp((1.36-z)/.2)
            leg=(1-arm)*ramp((1.16-z)/.22)
            knee=ramp((.64-z)/.18)
            weights['Arm'+s]=arm*(1-claw)
            weights['Claw'+s]=arm*claw
            weights['Leg'+s]=leg*(1-knee)
            weights['Knee'+s]=leg*knee
            head=ramp((z-1.8)/.15)
            weights['Head']=head
            weights['Chest']=max(0.,1-arm-leg-head)*ramp((z-1.12)/.29)
        else:
            tail=ramp((y-(.69 if wolf else .68))/(.22 if wolf else .57))
            tip=ramp((y-(.82 if wolf else 1.2))/(.19 if wolf else .48))
            weights['Tail']=tail*(1-tip)
            weights['Tip']=tail*tip
            leg=(1-tail)*(ramp((.76-z)/.34) if wolf else ramp((a-.29)/.19)*ramp((.36-z)/.17))
            weights[('Front' if y<0 else 'Rear')+s]=leg
            head=(1-leg)*ramp((-y-(.35 if wolf else .7))/(.34 if wolf else .52))
            jaw=ramp(((.78 if wolf else .2)-z)/(.09 if wolf else .045))*ramp((-y-(.78 if wolf else 1.35))/.19)
            weights['Jaw']=head*jaw
            weights['Head']=head*(1-jaw)
        weights['Body']=max(0.,1.-sum(weights.values()))
        for name,w in weights.items():
            if w>.0001:groups[name].add([v.index],w,'REPLACE')
    mesh.modifiers.new('Pose','ARMATURE').object=obj
    mesh.parent=obj

manifest={}
for role,key in roles.items():
    path=src/(key+'.glb')
    raw=path.read_bytes()
    g=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    assert g['nodes'][-1]['extras']['license']=='CC0-1.0'
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    mesh=next(o for o in bpy.data.objects if o.type=='MESH')
    bpy.context.view_layer.objects.active=mesh
    # Collapse the scanned mesh while preserving texture seams.
    mod=mesh.modifiers.new('Game','DECIMATE')
    mod.ratio=min(1.,48000/len(mesh.data.polygons))
    bpy.ops.object.modifier_apply(modifier=mod.name)
    if key.endswith('light'):rig(mesh,role)
    for i,img in enumerate(bpy.data.images):img.name=role+'_'+str(i)
    target=out/(role+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_animations=True,
        export_animation_mode='ACTIONS',export_image_format='AUTO',export_skins=True)
    slug=key.removesuffix('-light')
    category='animals' if role=='salobre' else ('characters' if role in ('saqueador','sanitario','vigilante') else 'creatures')
    manifest[role]=dict(author='Grab3D',license='CC0-1.0',page=f'https://grab3d.com/models/{category}/{key.rsplit("-",1)[0]}/',
        source=f'https://grab3d.com/dl/{slug}/{key}.glb',sha256=hashlib.sha256(raw).hexdigest(),
        output_sha256=hashlib.sha256(target.read_bytes()).hexdigest(),faces=len(mesh.data.polygons))
    print('READY',role,len(mesh.data.polygons),flush=True)
(out/'sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
