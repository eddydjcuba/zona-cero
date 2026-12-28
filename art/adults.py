"""Blender 4.5.3. Run from project root with the CC0 output directory as last argument."""
from pathlib import Path
import bpy,bmesh,json,sys,hashlib,zipfile
from mathutils.kdtree import KDTree
from mathutils import Vector
from math import sin,exp
src=Path(sys.argv[-1])
offsets=json.loads((src/'base_body.joints.json').read_text())['morphs']
files={}
def load(key):
    file=src/(key+'.glb')
    files[file.name]=hashlib.sha256(file.read_bytes()).hexdigest()
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(file),import_pack_images=True)
    return [o for o in set(bpy.data.objects)-before if o.type=='MESH' and o.data.shape_keys]
def surface(name,color):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=color
    m.diffuse_color=color
    return m
def cut(b,p,n):
    bmesh.ops.bisect_plane(b,geom=list(b.verts)+list(b.edges)+list(b.faces),dist=.00001,plane_co=p,plane_no=n)
def skin(obj):
    pack='skins01' if i%2 else 'skins02'
    filename=['young_lightskinned_male_diffuse_Freckles.png','young_eurasian_female_diffuse.png','skin_male_african_middleage.png','harvey_midtoned_female_diffuse.png'][i]
    archive=zipfile.ZipFile(src/(pack+'.zip'))
    entry=next(x for x in archive.namelist() if x.endswith('/'+filename))
    data=archive.read(entry)
    files[pack+'/'+entry]=hashlib.sha256(data).hexdigest()
    target=src/filename
    target.write_bytes(data)
    img=bpy.data.images.load(str(target))
    if img.size[0]>2048:img.scale(2048,2048)
    img.filepath_raw=str(src/(name+'_complexion.jpg'))
    img.file_format='JPEG'
    img.save()
    tex=bpy.data.images.load(img.filepath_raw)
    tex.name=name+'_complexion'
    mat=obj.data.materials[0]
    tree=mat.node_tree
    node=tree.nodes.new('ShaderNodeTexImage')
    node.image=tex
    tree.links.new(node.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])

def expressions(obj):
    # Transfer the original facial deltas after subdivision and the clothing seams.
    if obj.name not in ['Body','Eyelashes','Eyes','Eyebrows']:return
    keys=obj.data.shape_keys.key_blocks
    indices=[v.index for v in obj.data.vertices if v.co.z>1.43]
    values={}
    for label,controls in [('Blink',['blink_left','blink_right']),('LookL',['look_left']),('LookR',['look_right']),('LookUp',['look_up']),('LookDown',['look_down'])]:
        delta=[sum((keys[k].data[j].co-keys[0].data[j].co for k in controls),Vector()) for j in indices]
        if any(v.length>.0001 for v in delta):values[label]=delta
    if obj.name in ['Body','Eyebrows']:
        # Contract the inner brow, fading into the temples and forehead.
        strain=[]
        for j in indices:
            x,y,z=keys[0].data[j].co
            amount=exp(-((abs(x)-.022)/.025)**2-((z-1.566)/.012)**2)*max(0.,min(1.,(-y-.08)/.028))
            strain.append(Vector((-.057*x,-.00055,-.0024))*amount)
        values['Focus']=strain
    if obj.name=='Body':
        # Inhalation opens the nostrils slightly and relaxes the lower jaw.
        breath=[]
        for j in indices:
            x,y,z=keys[0].data[j].co
            front=max(0.,min(1.,(-y-.089)/.037))
            nose=exp(-((abs(x)-.014)/.009)**2-((z-1.522)/.009)**2)
            jaw=exp(-(x/.045)**4-((z-1.474)/.027)**2)*max(0.,min(1.,(1.494-z)/.008))
            breath.append(Vector((x*.065*nose,.0011*jaw,-.0038*jaw))*front)
        values['Inhale']=breath
    return indices,values

def add_face(obj,facial):
    if not facial:return
    co,values=facial
    if not values:return
    tree=KDTree(len(co))
    for k,pos in enumerate(co):tree.insert(pos,k)
    tree.balance()
    obj.shape_key_add(name='Basis')
    for label,deltas in values.items():
        key=obj.shape_key_add(name=label,from_mix=False)
        for v in obj.data.vertices:
            if v.co.z<1.437:continue
            nearest=tree.find_n(v.co,4)
            weights=[1./max(.00001,d)**2 for pt,j,d in nearest]
            key.data[v.index].co+=sum((deltas[j]*w for (pt,j,d),w in zip(nearest,weights)),Vector())/sum(weights)

def fit(obj,morph):
    facial=expressions(obj)
    for k in obj.data.shape_keys.key_blocks:k.value=morph.get(k.name,0.)
    mix=obj.shape_key_add(name='Adult',from_mix=True)
    coords=[v.co.copy() for v in mix.data]
    obj.shape_key_clear()
    shifts=[]
    for g in obj.vertex_groups:
        x,y,z=sum((Vector(offsets.get(k,{}).get(g.name,[0,0,0]))*w for k,w in morph.items()),Vector())
        shifts.append(Vector((x,-z,y)))
    for v,p in zip(obj.data.vertices,coords):
        v.co=p-sum((shifts[g.group]*g.weight for g in v.groups),Vector())
    obj.modifiers.clear()
    obj.parent=rig
    obj.data.update()
    if facial:return [obj.data.vertices[j].co.copy() for j in facial[0]],facial[1]
def refine(obj):
    bpy.context.view_layer.objects.active=obj
    sub=obj.modifiers.new('Smooth','SUBSURF')
    sub.levels=1
    bpy.ops.object.modifier_apply(modifier=sub.name)
def base(obj,female):
    b=bmesh.new()
    b.from_mesh(obj.data)
    bmesh.ops.remove_doubles(b,verts=list(b.verts),dist=.00001)
    # Bridge anatomical detail with opaque fabric before subdivision.
    covered=[v for v in b.verts if abs(v.co.x)<.167 and (.70<v.co.z<.915 or (female and 1.066<v.co.z<1.31))]
    for _ in range(14):
        bmesh.ops.smooth_vert(b,verts=covered,factor=.62,use_axis_x=False,use_axis_y=True,use_axis_z=False)
    b.to_mesh(obj.data)
    b.free()
    refine(obj)
    b=bmesh.new()
    b.from_mesh(obj.data)
    for z in [.098,.693,.702,.889,.897,.921,.946,1.415]+([1.059,1.083,1.095,1.26,1.274,1.406] if female else []):
        cut(b,(0,0,z),(0,0,1))
    for x in [-.392,.392]+([-.175,-.127,-.088,.088,.127,.175] if female else []):
        cut(b,(x,0,0),(1,0,0))
    mat=obj.data.materials[0]
    mat.name='upper_'+name
    for slot in ['lower','hands','boots','head']:
        m=mat.copy()
        m.name=slot+'_'+name
        obj.data.materials.append(m)
    obj.data.materials.append(surface('Briefs_'+name,colors[i]))
    obj.data.materials.append(surface('Binding_'+name,(.018,.022,.024,1)))
    obj.data.materials.append(surface('Stitch_'+name,(.16,.17,.148,1)))
    b.normal_update()
    for f in b.faces:
        x,y,z=f.calc_center_median()
        x=abs(x)
        region=0
        if z>1.415:region=4
        elif x>.392 and z>.68:region=2
        elif z<.098:region=3
        elif z<.946 and x<.225:
            region=1
            if .693<z<.921:
                region=6 if z<.702 or z>.897 else (7 if z>.889 else 5)
        elif female and x<.175 and 1.059<z<1.406:
            if z<1.274 or (.088<x<.127):
                region=6 if z<1.083 or (1.26<z<1.274) else (7 if z<1.095 else 5)
        f.material_index=region
        f.smooth=True
    for v in b.verts:
        ids={f.material_index for f in v.link_faces}
        if ids & {5,6,7}:
            x,y,z=v.co
            v.co+=v.normal*(.006+(.002 if 6 in ids else 0)+.0013*sin(103*z+17*x))
    b.to_mesh(obj.data)
    b.free()
colors=[(.042,.061,.073,1),(.068,.092,.084,1),(.045,.041,.038,1),(.088,.052,.057,1)]
cast=[
 ('bruno','short02',dict(gender_male=1.,muscle_max=.62,weight_max=.22,age_old=.16,face_jaw_width_incr=.34,face_nose_length_incr=.25)),
 ('ines','ponytail01',dict(gender_female=1.,muscle_max=.36,weight_max=.18,age_old=.13,face_cheekbones_incr=.3,face_eye_size_decr=.16)),
 ('dario','short04',dict(gender_male=1.,muscle_max=.38,weight_max=.42,age_old=.53,face_nose_width_incr=.36,face_chin_incr=.23)),
 ('vera','braid01',dict(gender_female=1.,muscle_max=.26,weight_max=.28,age_old=.26,face_jaw_width_decr=.21,face_nose_length_incr=.23))]
# Keep eyes, brows and the hairline on the same morph as the skull.
portraits={
 'bruno':dict(face_cheekbones_incr=.32,face_mouth_width_incr=.24,face_chin_incr=.31,face_eye_tilt_decr=.12,face_nose_height_incr=.21),
 'ines':dict(face_lips_incr=.34,face_nose_width_incr=.19,face_eye_tilt_incr=.24,face_chin_decr=.14,face_forehead_incr=.16),
 'dario':dict(face_lips_incr=.39,face_mouth_width_incr=.32,face_cheekbones_incr=.39,face_ear_size_incr=.18,face_eye_spacing_incr=.15),
 'vera':dict(face_eye_size_decr=.18,face_chin_incr=.19,face_nose_width_decr=.15,face_eye_tilt_decr=.14,face_lips_incr=.21)}
for i,(name,hair,morph) in enumerate(cast):
    morph.update(portraits[name])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts=load('base_body')
    body=next(o for o in parts if o.name=='Body')
    rig=body.find_armature()
    rig.name='Skeleton_'+name
    rig.animation_data_clear()
    for key in body.data.shape_keys.key_blocks:
        if key.name.startswith('corr_'):
            a,b=key.name[5:].split('__')
            if a in morph and b in morph:morph[key.name]=morph[a]*morph[b]
    locks=load('hair_'+hair)
    parts+=locks
    for key in ['clothing_jeans','clothing_jacket']:parts+=load(key)
    for o in sorted(parts,key=lambda item:item.name):
        facial=fit(o,morph)
        if o.name=='Eyebrows':
            for v in o.data.vertices:
                x=abs(v.co.x)
                v.co.z+=.0016+.0018*exp(-((x-.041)/.013)**2)
                v.co.y+=.0005
        if o in locks:
            # Weld position duplicates at UV seams before Catmull-Clark.
            hair_mesh=bmesh.new()
            hair_mesh.from_mesh(o.data)
            bmesh.ops.remove_doubles(hair_mesh,verts=list(hair_mesh.verts),dist=.000005)
            hair_mesh.to_mesh(o.data)
            hair_mesh.free()
            refine(o)
            # Cache undeformed normals before displacing the strands.
            normals=[v.normal.copy() for v in o.data.vertices]
            for v,normal in zip(o.data.vertices,normals):
                x,y,z=v.co
                crown=max(0.,min(1.,(z-1.52)/.12))
                tuft=sin(157*x+43*z+1.7*sin(32*y+i))*sin(77*y+26*z)
                v.co+=normal*(crown*(.002+.0012*sin(85*x+23*z+i)*sin(55*y+17*z)+.0011*tuft))
            o.data.update()
        if o==body:
            skin(o)
            base(o,i%2)
        add_face(o,facial)
        if o.name.startswith('Cloth_'):
            o.data.update()
            normals=[v.normal.copy() for v in o.data.vertices]
            for v,normal in zip(o.data.vertices,normals):v.co+=normal*.009
            o.data.materials.clear()
            o.data.materials.append(surface(o.name,(.084,.102,.067,1)))
            refine(o)
        o.modifiers.new('Pose','ARMATURE').object=rig
    for pb in rig.pose.bones:pb.matrix_basis.identity()
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts+[rig]:o.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=str(Path.cwd()/'models'/('adult_'+name+'.glb')),use_selection=True,export_format='GLB',export_animations=False,export_morph=True,export_morph_normal=False,export_skins=True,export_def_bones=False)
    print('READY',name,flush=True)
files['base_body.joints.json']=hashlib.sha256((src/'base_body.joints.json').read_bytes()).hexdigest()
Path('art/adults.json').write_text(json.dumps(dict(base='https://raw.githubusercontent.com/kblood/CharacterCreator/e41b9b4368fe923ea2d83e4e635b898ce233d815/output/',license='CC0-1.0',skin_packs='https://files.makehumancommunity.org/asset_packs/{pack}/{pack}_cc0.zip',sha256=files),indent=2)+'\n')
