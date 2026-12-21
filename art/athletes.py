"""Build the four adult survivors with permanent opaque base garments.
Blender -b -P art/athletes.py -- CHARACTER_CREATOR_OUTPUT_DIR [index]
The existing Grab3D sources supply the heads. Export only the fitted game meshes.
"""
import bpy, bmesh, sys, json
from pathlib import Path
from mathutils import Vector
from math import sin, exp

project = Path.cwd()
args = sys.argv[sys.argv.index('--')+1:]
source = Path(args[0])
shifts = json.loads((source/'base_body.joints.json').read_text())['morphs']
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
# Name, musculature, body mass, base fabric, inserts, trim, skin tint.
cast = [
    ('bruno', .87,.36,'263139','35454b','d06b41','ffdbc7'),
    ('ines', .42,.09,'354344','4d6060','adc6bf','ffe6cc'),
    ('dario', .74,.14,'2d303b','404656','b4b8ba','edbd9d'),
    ('vera', .66,.22,'3d382f','524d3d','d4a15b','edb292')]
# Centre in the source file, chin height, scale, back of collar removal.
heads = [(-.073,1.546,.907,1.616),(.019,1.469,.925,1.518),
         (.009,1.508,.866,1.525),(.029,1.432,.927,1.452)]
def rgb(code):
    return [pow(i/255,2.2) for i in bytes.fromhex(code)]+[1.]
def fabric(name,col):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=rgb(col)
    p.inputs['Roughness'].default_value=.81
    m.diffuse_color=rgb(col)
    return m
def load(path):
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path),import_pack_images=True)
    bpy.context.view_layer.update()
    objects=set(bpy.data.objects)-before
    return objects,max((o for o in objects if o.type=='MESH'),key=lambda o:len(o.data.vertices))
def active(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active=o
def apply(o,kind,**params):
    active(o)
    m=o.modifiers.new(kind,kind)
    for k,v in params.items():setattr(m,k,v)
    bpy.ops.object.modifier_apply(modifier=m.name)
def cut(b,co,no):
    bmesh.ops.bisect_plane(b,geom=list(b.verts)+list(b.edges)+list(b.faces),dist=.00001,plane_co=co,plane_no=no)

def athlete(index):
    name,muscle,mass,main,insert,trim,tint=cast[index]
    objs,body=load(source/'base_body.glb')
    rig=body.find_armature()
    for o in objs-{body,rig}:bpy.data.objects.remove(o,do_unlink=True)
    rig.name='Rig_'+name
    rig.animation_data_clear()
    rig.data.pose_position='REST'
    body.name='Anatomy_'+name
    body.modifiers.clear()
    keys=body.data.shape_keys.key_blocks
    morph={'gender_female' if index%2 else 'gender_male':.87,'muscle_max':muscle,'weight_max':mass}
    for key in keys:
        if key.name.startswith('corr_'):
            a,b=key.name[5:].split('__')
            if a in morph and b in morph:morph[key.name]=morph[a]*morph[b]
    # glTF has nonzero defaults even for mutually exclusive morphs.
    for key in keys:key.value=morph.get(key.name,0.)
    active(body)
    mix_key=body.shape_key_add(name="Athlete",from_mix=True)
    coords=[pt.co.copy() for pt in mix_key.data]
    body.shape_key_clear()
    for v,p in zip(body.data.vertices,coords):v.co=p
    offsets=[]
    for g in body.vertex_groups:
        x,y,z=sum((Vector(shifts.get(k,{}).get(g.name,[0,0,0]))*w for k,w in morph.items()),Vector())
        offsets.append(Vector((x,-z,y)))
    # Preserve the gameplay joint centres, using only the volume component of each morph.
    for v in body.data.vertices:
        v.co-=sum((offsets[g.group]*g.weight for g in v.groups),Vector())
        x,y,z=v.co
        if abs(x)<.17 and .97<z<1.32:
            v.co.x*=1.+.041*sin((z-.97)*9)
        if z<.08:v.co.z=max(0,z)
    skin=body.data.materials[0]
    skin.name='Dermis_'+name
    graph=skin.node_tree
    socket=graph.nodes['Principled BSDF'].inputs['Base Color']
    mix=graph.nodes.new('ShaderNodeMixRGB')
    mix.blend_type='MULTIPLY'
    mix.inputs[0].default_value=1.
    mix.inputs[2].default_value=rgb(tint)
    graph.links.new(socket.links[0].from_socket,mix.inputs[1])
    graph.links.new(mix.outputs[0],socket)
    b=bmesh.new()
    b.from_mesh(body.data)
    bmesh.ops.remove_doubles(b,verts=list(b.verts),dist=.00001)
    # A tensioned knit bridges the gaps between muscle groups.
    chest=[v for v in b.verts if v.co.y<-.052 and abs(v.co.x)<.15 and 1.06<v.co.z<1.34]
    for _ in range(18):
        bmesh.ops.smooth_vert(b,verts=chest,factor=.68,use_axis_x=False,use_axis_y=True,use_axis_z=False)
    for v in chest:
        x,y,z=v.co
        panel=-.142+.058*(x/.15)**2+.023*((z-1.2)/.14)**2
        tension=min(1.,(z-1.06)*16,(1.34-z)*16,(.15-abs(x))*25,(-.052-y)*25)
        v.co.y+=min(0.,panel-y)*tension
    # Keep a neck socket below the new jaw.
    bmesh.ops.bisect_plane(b,geom=list(b.verts)+list(b.edges)+list(b.faces),plane_co=(0,0,1.426),plane_no=(0,0,1),clear_outer=True,dist=.00001)
    for v in b.verts:
        x,y,z=v.co
        if z>1.396:v.co.z+=(z-1.396)*2.85
    b.to_mesh(body.data)
    b.free()
    apply(body,'SUBSURF',levels=1,render_levels=1)
    # Cut material seams through the mesh, so garment boundaries share all weights.
    b=bmesh.new()
    b.from_mesh(body.data)
    for z in [.104,.674,.684,.69,.909,.915,.946,.952,1.395,1.405,1.415,1.43,1.45,1.47,1.49]:
        cut(b,(0,0,z),(0,0,1))
    for side in [-1,1]:
        cut(b,(side*.198,0,0),(side,0,0))
        for s in [.247,.251,.26]:
            cut(b,(side*s,0,1.30),(side,0,-.67))
        for s in [.107,.113]:
            cut(b,(side*s,0,1.),(side,0,-.20))
    for slot,c in [('Vest',main),('Vent',insert),('Binding','181f24'),('Tape',trim),('Shorts','20272d'),('Panel',main),('Elastic','11191e'),('Piping',trim),('Feet',None),('Arms',None),('Thighs',None)]:
        m=fabric(slot+'_'+name,c) if c else skin.copy()
        m.name=slot+'_'+name
        body.data.materials.append(m)
    # Ease the shoulder slope into a neck section inside the jaw.
    for v in b.verts:
        x,y,z=v.co
        if z<=1.39:continue
        t=min(1,(z-1.39)/.052)
        radius=.049 if index%2 else .059
        centre=-.017-.024*min(1,(z-1.39)/.1)
        r=max(.001,(x*x+(y+.016)**2)**.5)
        v.co.x=x*(1-t)+radius*(x/r)*t
        v.co.y=y*(1-t)+(centre+radius*1.06*(y+.016)/r)*t
    for f in b.faces:
        x,y,z=f.calc_center_median()
        arm=abs(x)-.67*(z-1.30)
        seam=abs(x)-.20*(z-1.)
        k=0
        if abs(x)>.27 and z>.77:k=10
        elif .674<=z<.952:
            k=6 if seam>.113 else 5
            if .684<z<.69 or .909<z<.915:k=8
            elif z>.915 or z<.684:k=7
        elif .952<=z<1.415:
            k=1 if seam<.107 else (4 if seam<.113 else 2)
            if z>=1.405:k=3
            if abs(x)>.198 and arm>.247:
                k=10 if arm>.26 else (3 if arm>.251 else 4)
        elif z<.104:k=9
        elif z<.674:k=11
        f.material_index=k
        f.smooth=True
    b.normal_update()
    for v in b.verts:
        x,y,z=v.co
        slots={f.material_index for f in v.link_faces}
        if slots & set(range(1,9)):
            puff=.004+.0012*sin(112*z+11*x+2*sin(34*x))*exp(-((z-1.01)/.09)**2)
            if slots & {3,7}:puff+=.0016
            v.co+=v.normal*puff
    b.to_mesh(body.data)
    b.free()
    body.data.update()
    body.modifiers.new('Pose','ARMATURE').object=rig
    head_objs,face=load(project/'art'/'vera_source.glb' if index==3 else project/'models'/('hd_'+name+'.glb'))
    mat=face.matrix_world.copy()
    face.parent=None
    face.matrix_world.identity()
    face.modifiers.clear()
    face.animation_data_clear()
    face.vertex_groups.clear()
    face.name='Portrait_'+name
    for o in head_objs-{face}:bpy.data.objects.remove(o,do_unlink=True)
    face.data.transform(mat)
    centre,chin,factor,back=heads[index]
    b=bmesh.new()
    b.from_mesh(face.data)
    def discard(v):
        x,y,z=v.co
        d=y-centre
        if index==0 and d>.056 and z<1.638:return True
        if index==1 and d>.058 and z<1.521:return True
        if index==3:return z<1.431
        # The rear hairline sits above the original coat collar.
        edge=min(1.,max(0.,(d+.064)/.102))
        if z<chin-.004+(back-chin+.004)*edge:return True
        if z<back and d>.10:return True
        if z<back and abs(x)>.105:return True
        if z<back and abs(x)>.068 and d>-.028:return True
        return False
    bmesh.ops.delete(b,geom=[v for v in b.verts if discard(v)],context='VERTS')
    for v in b.verts:
        x,y,z=v.co
        v.co=((x-(.007 if index==3 else 0))*factor,(y-centre)*factor-.045,(z-chin)*factor+1.447)
    for f in b.faces:f.smooth=True
    b.to_mesh(face.data)
    b.free()
    face.data.update()
    face.vertex_groups.new(name='head').add(list(range(len(face.data.vertices))),1.,'REPLACE')
    face.parent=rig
    face.modifiers.new('Pose','ARMATURE').object=rig
    face.data.materials[0].name='Face_'+name
    rig.data.pose_position='POSE'
    active(rig)
    for pb in rig.pose.bones:pb.matrix_basis.identity()
    for o in (body,face):o.select_set(True)
    bpy.context.view_layer.update()
    print('BUILT',name,body.matrix_world,face.matrix_world,len(face.data.vertices),flush=True)
    bpy.ops.export_scene.gltf(filepath=str(project/'models'/('athlete_'+name+'.glb')),use_selection=True,export_format='GLB',export_animations=False,export_morph=False,export_skins=True,export_yup=True,export_def_bones=False)
    rig.location.x=(index-1.5)*1.24
if len(args)>1:athlete(int(args[1]))
else:
    for i in range(4):athlete(i)
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(project/'art'/'Athletes.blend'))
