"""Blender 4.5 (bpy). Run from project root with the Grab3D source folder as last argument."""
import bpy, sys, hashlib, json
from mathutils import Vector
from pathlib import Path

roster = dict(bruno='man', ines='female-mechanic', dario='mechanic', vera='woman-in-sweater')
sources = Path(sys.argv[-1])
manifest = {}
for name, source in roster.items():
    file = sources / (source+'.glb')
    manifest[name] = {'source':f'https://grab3d.com/models/characters/{source}/',
                      'download':f'https://grab3d.com/dl/{source}-rigged/{source}-rigged.glb',
                      'sha256':hashlib.sha256(file.read_bytes()).hexdigest(), 'license':'CC0-1.0'}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(file),import_pack_images=True)
    scene = bpy.context.scene
    arm = next(o for o in scene.objects if o.type=='ARMATURE')
    mesh = max((o for o in scene.objects if o.type=='MESH'),key=lambda o:len(o.data.vertices))
    arm.animation_data_clear()
    arm.data.pose_position='REST'
    bpy.context.view_layer.update()
    transform = mesh.matrix_world.copy()
    mesh.parent=None
    mesh.modifiers.clear()
    mesh.matrix_world.identity()
    mesh.data.transform(transform)
    mesh.name='Civil_'+name
    mesh.data.name=mesh.name
    floor = min(v.co.z for v in mesh.data.vertices)
    height = max(v.co.z for v in mesh.data.vertices)-floor
    scale = dict(bruno=1.82,ines=1.71,dario=1.84,vera=1.74)[name]/height
    def norm(p):return (p-Vector((0,0,floor)))*scale
    for v in mesh.data.vertices:v.co=norm(v.co)
    old={b.name:norm(arm.matrix_world@b.head_local) for b in arm.data.bones}
    table={'Hips':'pelvis','Spine02':'spine_01','Spine01':'spine_02','Spine':'spine_03','neck':'neck_01','Head':'head'}
    digits=['Index','Middle','Ring','Pinky','Thumb']
    for prefix,suffix in [('Left','_l'),('Right','_r')]:
        for a,b in zip(['UpLeg','Leg','Foot','ToeBase','Shoulder','Arm','ForeArm','Hand'],
                       ['thigh','calf','foot','ball','clavicle','upperarm','lowerarm','hand']):
            table[prefix+a]=b+suffix
        for digit in digits:
            for j in range(1,4):table[prefix+'Hand'+digit+str(j)]=digit.lower()+'_0'+str(j)+suffix
    for group in mesh.vertex_groups:
        if group.name in table:group.name=table[group.name]
    # Preserve the original deformation weights. Build a unit-scale skeleton free of FBX corrections.
    rig=bpy.data.objects.new('Body_'+name,bpy.data.armatures.new('Human'))
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    bones=rig.data.edit_bones
    def joint(key,point,parent=None,axis=Vector((0,0,.035))):
        b=bones.new(key)
        b.head=point
        b.tail=point+axis
        if parent:b.parent=bones[parent]
    joint('root',Vector())
    for chain,parent in [(['Hips','Spine02','Spine01','Spine','neck','Head'],'root')]:
        for key in chain:
            joint(table[key],old[key],parent)
            parent=table[key]
    for prefix,suffix,sign in [('Left','_l',1),('Right','_r',-1)]:
        for chain,parent in [(['UpLeg','Leg','Foot','ToeBase'],'pelvis'),(['Shoulder','Arm','ForeArm','Hand'],'spine_03')]:
            for part in chain:
                key=prefix+part
                joint(table[key],old[key],parent)
                parent=table[key]
        wrist=old[prefix+'Hand']
        along=Vector((sign*.48,0,-.88)).normalized()
        side=Vector((sign*.88,0,.48)).normalized()
        for i,digit in enumerate(digits):
            parent='hand'+suffix
            for j in range(1,4):
                key=prefix+'Hand'+digit+str(j)
                pos=old.get(key,wrist+along*((.052 if i==4 else .093)+(j-1)*.024)+side*[.032,.011,-.011,-.031,.048][i])
                joint(table[key],pos,parent,along*.022)
                bones[table[key]].align_roll(Vector((0,-1,0)))
                parent=table[key]
        if prefix+'HandIndex1' not in old:
            # Partition the original single hand weight between the new phalanges.
            hand=mesh.vertex_groups['hand'+suffix]
            joints=[[mesh.vertex_groups.new(name=table[prefix+'Hand'+d+str(j)]) for j in (1,2,3)] for d in digits]
            for v in mesh.data.vertices:
                weight=next((g.weight for g in v.groups if g.group==hand.index),0)
                if weight<.6:continue
                delta=v.co-wrist
                t=delta.dot(along)
                u=delta.dot(side)
                finger=4 if u>.043 and t<.115 else max(0,min(3,int((.044-u)/.022)))
                t-=.052 if finger==4 else .093
                if t<=0:continue
                blend=min(1,t/.02)*weight
                hand.add([v.index],weight-blend,'REPLACE')
                joints[finger][min(2,int(t/.025))].add([v.index],blend,'REPLACE')
    bpy.ops.object.mode_set(mode='OBJECT')
    assert len(rig.data.bones)==53
    mesh.parent=rig
    mesh.modifiers.new('Skin','ARMATURE').object=rig
    mat=mesh.data.materials[0]
    for node in mat.node_tree.nodes:
        if node.type=='TEX_IMAGE' and node.image:node.image.name=name+'_'+node.image.name
    # Stable surface boundaries let the wardrobe replace whole skinned regions.
    slots=['upper','lower','boots','head','hands']
    for slot in slots[1:]:mesh.data.materials.append(mat.copy())
    for i,slot in enumerate(slots):mesh.data.materials[i].name=slot+'_'+name
    regions=[]
    for vg in mesh.vertex_groups:
        regions.append(vg.name.startswith(('hand','lowerarm','upperarm','index','thumb','pinky','middle','ring')))
    for f in mesh.data.polygons:
        x,y,z=f.center
        arm_zone=abs(x)>.19 and any(regions[w.group] and w.weight>.25 for w in mesh.data.vertices[f.vertices[0]].groups)
        if arm_zone:
            wrist=old['LeftHand' if x>0 else 'RightHand']
            k=4 if z<wrist.z+.01 else 0
        elif z>old['neck'].z+.012:k=3
        elif z<old['LeftFoot'].z+.015:k=2
        elif z<old['Hips'].z:k=1
        else:k=0
        f.material_index=k
    bpy.ops.object.select_all(action='DESELECT')
    mesh.select_set(True)
    rig.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(Path.cwd()/'models'/('civil_'+name+'.glb')),use_selection=True,
        export_format='GLB',export_animations=False,export_morph=False,export_skins=True,export_def_bones=False)
    print('EXPORT',name,height,scale,flush=True)
Path('art/civilians.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf8')
